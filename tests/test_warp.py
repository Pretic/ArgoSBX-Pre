#!/usr/bin/env python3
"""Isolated literal-credential, route and config-rendering tests; no installer runs."""
import base64
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SOURCES = {
    "main": (ROOT / "argosbx.sh").read_text(),
    "container": (ROOT / "container/nodejs/start.sh").read_text(),
}
KEY = base64.b64encode(bytes(range(32))).decode()
VALID = f"PrivateKey = {KEY}\nAddress = 172.16.0.2/32, 2606:4700:110::1/128\nReserved = [0, 127, 255]\n"
ALL = '"::/0", "0.0.0.0/0"'
V4 = '"0.0.0.0/0"'
V6 = '"::/0"'
# s1, s2, x1, x2, xip, sip: the original fifteen routing choices.
ROUTES = {
    "sx": ("warp-out", "warp-out", "warp-out", "warp-out", ALL, ALL),
    "s": ("warp-out", "warp-out", "direct", "direct", ALL, ALL),
    "s4": ("warp-out", "direct", "direct", "direct", ALL, V4),
    "s6": ("warp-out", "direct", "direct", "direct", ALL, V6),
    "x": ("direct", "direct", "warp-out", "warp-out", ALL, ALL),
    "x4": ("direct", "direct", "warp-out", "direct", V4, ALL),
    "x6": ("direct", "direct", "warp-out", "direct", V6, ALL),
    "s4x4": ("warp-out", "direct", "warp-out", "direct", V4, V4),
    "s4x6": ("warp-out", "direct", "warp-out", "direct", V6, V4),
    "s6x4": ("warp-out", "direct", "warp-out", "direct", V4, V6),
    "s6x6": ("warp-out", "direct", "warp-out", "direct", V6, V6),
    "sx4": ("warp-out", "warp-out", "warp-out", "direct", V4, ALL),
    "sx6": ("warp-out", "warp-out", "warp-out", "direct", V6, ALL),
    "xs4": ("warp-out", "direct", "warp-out", "warp-out", ALL, V4),
    "xs6": ("warp-out", "direct", "warp-out", "warp-out", ALL, V6),
}
ALIASES = {"xs": "sx", "": "sx", "x4s4": "s4x4", "x6s4": "s4x6", "x4s6": "s6x4", "x6s6": "s6x6", "x4s": "sx4", "x6s": "sx6", "s4x": "xs4", "s6x": "xs6"}


class WarpConfig(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="argosbx-warp-test-")
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name)
        self.install = self.path / "home" / "agsbx"
        self.install.mkdir(parents=True)
        self.bin = self.path / "bin"
        self.bin.mkdir()
        self.input = self.path / "input.conf"
        self.input.write_text(VALID)
        self.functions = self.path / "functions.sh"
        self.log = self.path / "network.log"
        self.env = dict(os.environ, PATH=str(self.bin) + os.pathsep + os.environ["PATH"],
                        AGS_TEST_HOME=str(self.path / "home"), AGS_TEST_FUNCTIONS=str(self.functions),
                        AGS_TEST_INPUT=str(self.input), AGS_TEST_LOG=str(self.log),
                        AGS_TEST_PROBES=str(self.path / "probes.log"),
                        AGS_TEST_METADATA=str(self.path / "metadata.log"))
        downloader = self.bin / "curl"
        downloader.write_text(f"#!{sys.executable}\n" + '''import json, os, pathlib, sys
args=sys.argv[1:]; url=args[-1]
if url != 'https://warp.xijp.eu.org':
    with open(os.environ['AGS_TEST_PROBES'],'a') as f: f.write(json.dumps(args)+'\\n')
    ipv6 = '-s6m5' in args or '-6' in args
    print(os.environ.get('AGS_TEST_IPV6' if ipv6 else 'AGS_TEST_IPV4', '2001:db8::1' if ipv6 else '203.0.113.1'))
    sys.exit(0)
with open(os.environ['AGS_TEST_LOG'],'a') as f: f.write(json.dumps(args)+'\\n')
if os.environ.get('AGS_TEST_PROVIDER_FAIL') == 'yes': sys.exit(22)
flag='-o' if pathlib.Path(sys.argv[0]).name == 'curl' else '-O'
pathlib.Path(args[args.index(flag)+1]).write_bytes(pathlib.Path(os.environ['AGS_TEST_INPUT']).read_bytes())
''')
        downloader.chmod(0o755)
        (self.bin / "wget").symlink_to(downloader)

    def run_shell(self, body, script="main", extra=None):
        source = SOURCES[script]
        funcs = source[source.index("agsbx_parse_warp(){"):source.index("agsbx_fetch_verified(){")]
        funcs = funcs.replace("$HOME", "$AGS_TEST_HOME")
        self.functions.write_text(funcs)
        env = dict(self.env)
        if extra:
            env.update(extra)
        shell = "bash" if script == "main" else "sh"
        return subprocess.run([shell, "-c", '''. "$AGS_TEST_FUNCTIONS"
v46url=https://icanhazip.com
v4v6(){
printf 'metadata lookup\\n' >> "$AGS_TEST_METADATA"
v4=${AGS_TEST_IPV4:-203.0.113.1}; v6=${AGS_TEST_IPV6:-2001:db8::1}
}
''' + body], env=env, capture_output=True, text=True, timeout=15)

    def provider_requests(self):
        return [json.loads(x) for x in self.log.read_text().splitlines()] if self.log.exists() else []

    def test_literal_parser_accepts_provider_and_wireguard_forms(self):
        formats = [VALID,
                   f"Private_key：{KEY}\nIPV6：2606:4700:110::1\nreserved：[0,127,255]\n",
                   f"Private_key: {KEY}\nIPV6: 2606:4700:110::1/128\nReserved: 0,127,255\n",
                   '[Interface]\n' + VALID.replace("\n", "\r\n")]
        for script in SOURCES:
            for value in formats:
                with self.subTest(script=script, form=value.splitlines()[0].split("=")[0]):
                    self.input.write_text(value)
                    result = self.run_shell('agsbx_parse_warp "$AGS_TEST_INPUT"', script)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual(result.stdout.splitlines(), [KEY, "2606:4700:110::1", "[0, 127, 255]"])

    def test_invalid_and_executable_text_is_never_used(self):
        marker = self.path / "executed"
        bad_values = [VALID.replace(KEY, "bad"), VALID.replace(KEY, KEY[:-2] + "B="),
                      VALID.replace("0, 127, 255", "0, 127, 256"), VALID.replace("0, 127, 255", "-1, 0, 1"),
                      VALID.replace("0, 127, 255", "0, 1"), VALID.replace("0, 127, 255", "0, 1.5, 2"),
                      VALID.replace("2606:4700:110::1", "2606:4700:::1"),
                      VALID.replace("2606:4700:110::1", "1:2:3:4:5:6:7:8:9"),
                      VALID.replace("/128", "/129"), VALID.replace(KEY, f"$(touch {marker})"),
                      VALID.replace("2606:4700:110::1", f'2606::1\";touch {marker};#'),
                      VALID + f"PrivateKey = {KEY}\n"]
        for value in bad_values:
            self.input.write_text(value)
            result = self.run_shell('agsbx_parse_warp "$AGS_TEST_INPUT"')
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")
            self.assertFalse(marker.exists())
        self.input.write_text(VALID + f"$(touch {marker})\n")
        result = self.run_shell('warpfile=$AGS_TEST_INPUT; agsbx_load_warp')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(marker.exists())

    def test_import_and_reuse_private_cache_without_contacting_provider(self):
        for script in SOURCES:
            with self.subTest(script=script):
                result = self.run_shell('warpfile=$AGS_TEST_INPUT; agsbx_load_warp', script)
                self.assertEqual(result.returncode, 0, result.stderr)
                cache = self.install / "warp.conf"
                self.assertEqual(cache.stat().st_mode & 0o777, 0o600)
                self.assertEqual(cache.stat().st_uid, os.getuid())
                self.assertIn("Address = 2606:4700:110::1/128", cache.read_text())
                result = self.run_shell('unset warpfile; agsbx_load_warp', script, {"AGS_TEST_PROVIDER_FAIL": "yes"})
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.provider_requests(), [])

    def test_provider_tls_download_is_validated_and_cached(self):
        result = self.run_shell("agsbx_load_warp")
        self.assertEqual(result.returncode, 0, result.stderr)
        args = self.provider_requests()[0]
        self.assertIn("-fLsS", args)
        self.assertIn("--connect-timeout", args)
        self.assertIn("--max-time", args)
        self.assertNotIn("-k", args)
        cache = self.install / "warp.conf"
        self.assertEqual(cache.stat().st_mode & 0o777, 0o600)
        cache.unlink()
        self.input.write_text("<html>error page</html>")
        result = self.run_shell("agsbx_load_warp")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(cache.exists())
        self.assertFalse(list(self.install.glob(".warp-*")))
        result = self.run_shell("agsbx_load_warp", extra={"AGS_TEST_PROVIDER_FAIL": "yes", "warp_values": VALID})
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(cache.exists())

    def test_disabled_and_invalid_option_never_fetch_credentials(self):
        for script in SOURCES:
            for setup in ("unset wap; warp=", "wap=yes; warp=unknown"):
                with self.subTest(script=script, setup=setup):
                    (self.path / "probes.log").unlink(missing_ok=True)
                    result = self.run_shell(setup + '''
warpsx || exit 1
printf '%s|%s|%s|%s' "$s1outtag" "$s2outtag" "$x1outtag" "$x2outtag"
''', script, {"AGS_TEST_PROVIDER_FAIL": "yes"})
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertTrue(result.stdout.endswith("direct|direct|direct|direct"))
                    self.assertEqual(self.provider_requests(), [])
                    self.assertFalse((self.install / "warp.conf").exists())
                    self.assertEqual(len((self.path / "probes.log").read_text().splitlines()), 2)
                    self.assertFalse((self.path / "metadata.log").exists())

    def test_ip_prefixes_do_not_override_explicit_warp_choices(self):
        (self.install / "warp.conf").write_text(VALID)
        for script in SOURCES:
            for ipv4, ipv6 in (("104.28.1.1", "2001:db8::1"), ("203.0.113.1", "2a09:abcd::1")):
                for option in ("sx", "x6"):
                    with self.subTest(script=script, ipv4=ipv4, ipv6=ipv6, option=option):
                        (self.path / "probes.log").unlink(missing_ok=True)
                        result = self.run_shell('''wap=yes; warp=$AGS_TEST_ROUTE
v4=$AGS_TEST_IPV4; v6=$AGS_TEST_IPV6
warpsx || exit 1
printf '%s|%s|%s|%s' "$s1outtag" "$s2outtag" "$x1outtag" "$x2outtag"
''', script, {"AGS_TEST_ROUTE": option, "AGS_TEST_IPV4": ipv4, "AGS_TEST_IPV6": ipv6})
                        self.assertEqual(result.returncode, 0, result.stderr)
                        self.assertEqual(tuple(result.stdout.split("|")), ROUTES[option][:4])
                        self.assertEqual(len((self.path / "probes.log").read_text().splitlines()), 2)
                        self.assertFalse((self.path / "metadata.log").exists())

    def test_container_blank_option_stays_disabled_and_main_empty_is_explicit(self):
        for script, source in SOURCES.items():
            activation = next(line for line in source.splitlines() if "|| wap=yes" in line)
            for value in (None, "", "sx"):
                with self.subTest(script=script, value=value):
                    setup = "unset warp wap" if value is None else "unset wap; warp=$AGS_TEST_ROUTE"
                    result = self.run_shell(setup + "\n" + activation + '\nprintf %s "${wap:-no}"',
                                            script, {"AGS_TEST_ROUTE": value or ""})
                    enabled = value == "sx" or (script == "main" and value == "")
                    self.assertEqual(result.stdout, "yes" if enabled else "no")

    def test_all_fifteen_routes_and_aliases_are_preserved(self):
        (self.install / "warp.conf").write_text(VALID)
        for script in SOURCES:
            options = dict(ROUTES)
            options.update({alias: ROUTES[target] for alias, target in ALIASES.items()})
            for option, expected in options.items():
                with self.subTest(script=script, option=option):
                    result = self.run_shell('''wap=yes; warp=$AGS_TEST_ROUTE
warpsx || exit 1
printf '%s|%s|%s|%s|%s|%s' "$s1outtag" "$s2outtag" "$x1outtag" "$x2outtag" "$xip" "$sip"
''', script, {"AGS_TEST_ROUTE": option, "AGS_TEST_PROVIDER_FAIL": "yes"})
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual(tuple(result.stdout.split("|")), expected)
        self.assertEqual(self.provider_requests(), [])

    def test_failure_precedes_rep_cleanup(self):
        old = self.install / "xr.json"
        old.write_text("existing configuration")
        source = SOURCES["main"]
        start = source.index('elif [ "$1" = "rep" ]; then')
        end = source.index('elif [ "$1" = "list" ]; then', start)
        dispatch = "if" + source[start + 4:end] + "fi\n"
        body = '''wap=yes; warp=sx
cleandel(){ printf called > "$AGS_TEST_HOME/cleanup"; }
set -- rep
''' + dispatch.replace("$HOME", "$AGS_TEST_HOME")
        result = self.run_shell(body, extra={"AGS_TEST_PROVIDER_FAIL": "yes"})
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(old.read_text(), "existing configuration")
        self.assertFalse((self.path / "home" / "cleanup").exists())
        for script, source in SOURCES.items():
            guard = '[ "${warp_prepared:-}" = yes ] || warpsx || exit 1'
            self.assertLess(source.index(guard), source.rindex('ins || exit 1'))

    def test_rendered_configs_only_include_referenced_warp_objects(self):
        (self.install / "warp.conf").write_text(VALID)
        for script, source in SOURCES.items():
            renderer = source[source.index("xrsbout(){"):source.index("\nins(){")]
            # Keep the production renderer, omitting the two host-service installation blocks.
            renderer = re.sub(r'if pidof systemd >/dev/null 2>&1 && \[ "\$EUID" -eq 0 \]; then\n.*?\nfi\n(?=fi\n)', '', renderer, flags=re.S)
            self.assertNotIn("/etc/", renderer)
            renderer = renderer.replace("$HOME", "$AGS_TEST_HOME")
            for option in (None, "s", "x", "sx", "s4x6"):
                with self.subTest(script=script, option=option):
                    for core in ("xr", "sb"):
                        (self.install / f"{core}.json").write_text('{"inbounds": [\n')
                    setup = "unset wap; warp=" if option is None else f"wap=yes; warp={option}"
                    body = renderer + '''
nohup(){ :; }
agsbx_runtime(){ :; }
sendip=162.159.192.1; xendip=162.159.192.1; xsdns=1.1.1.1; sbdnsyx=ipv4_only
''' + setup + "\nwarpsx || exit 1\nxrsbout\n"
                    result = self.run_shell(body, script)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    xr = json.loads((self.install / "xr.json").read_text())
                    sb = json.loads((self.install / "sb.json").read_text())
                    x_warp = any(x["outboundTag"] == "warp-out" for x in xr["routing"]["rules"])
                    s_warp = sb["route"]["final"] == "warp-out" or any(x.get("outbound") == "warp-out" for x in sb["route"]["rules"])
                    self.assertEqual(any(x["protocol"] == "wireguard" for x in xr["outbounds"]), x_warp)
                    self.assertEqual(bool(sb.get("endpoints")), s_warp)
                    if not x_warp:
                        self.assertNotIn("secretKey", json.dumps(xr))
                    if not s_warp:
                        self.assertNotIn("private_key", json.dumps(sb))


if __name__ == "__main__":
    unittest.main(verbosity=2)
