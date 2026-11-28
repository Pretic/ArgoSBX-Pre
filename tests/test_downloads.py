#!/usr/bin/env python3
"""Offline download/rollback tests; never source or run an installer or a core."""
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest
import zipfile


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "argosbx.sh").read_text()
CONTAINER = (ROOT / "container/nodejs/start.sh").read_text()
COMMON = MAIN[MAIN.index("agsbx_fetch_verified(){"):MAIN.index("agsbx_update_core(){")]
UPDATE = MAIN[MAIN.index("agsbx_update_core(){"):MAIN.index("upxray(){")]
PINS = {
    ("xray", "amd64"): ("e87bce586acdb9136aa5b1f1d9c8db9f1ea1d145b6d86368c7f6f662f9f6a66d", "b651f7e1d9966ee2c1b1ee1bf8b52c72771824d3065dce96bbc8bcc19ed95f82"),
    ("xray", "arm64"): ("c2d1e66a130556d32089adcf38202fcb6f9027e41fb456cc2cda9a5fabdc093a", "64ed6858982a7f5eb85d88b811089063bd4f17561f4c8f44e0f1dc8e6f6430be"),
    ("sing-box", "amd64"): ("c90cb751197910feabc43026491e451b8ed1800ef7d493d1e31cd32a0b6a4383", "ca57e405be6b7dc79a0efa91823a0cc4d81138cbe4a9aacbfd749c65e6fca3b2"),
    ("sing-box", "arm64"): ("488fd6d94750ee902cb654cf6dd49b10b5d51f9e39c16dc4882bc55ea371fe20", "1bd0560b1afd4695fb29a28f86131f8426f6cd3ac5f6e844cafae0ab6f493023"),
    ("cloudflared", "amd64"): ("56f13335143ec0e22772963290683a84a04114a35ec64cbc794a4d39ff9bb8cf", None),
    ("cloudflared", "arm64"): ("04a7b7f08bce85d56b26ffe1fdbfbb21a074495a363d16f0783c40e25b5c5281", None),
}


def sha(data):
    return hashlib.sha256(data).hexdigest()


class VerifiedDownloads(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="argosbx-download-test-")
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name)
        self.bin = self.path / "bin"
        self.bin.mkdir()
        self.install = self.path / "home" / "agsbx"
        self.install.mkdir(parents=True)
        self.fixtures = self.path / "fixtures"
        self.fixtures.mkdir()
        self.functions = self.path / "functions.sh"
        self.payloads = {}
        self.archive_bytes = {}
        self.make_fixtures()
        # Only these extracted definitions run, and HOME references point at a test tree.
        self.write_functions()
        downloader = self.bin / "curl"
        downloader.write_text(f"#!{sys.executable}\n" + '''import json, os, pathlib, sys
args = sys.argv[1:]
tool = pathlib.Path(sys.argv[0]).name
out = pathlib.Path(args[args.index('-o' if tool == 'curl' else '-O') + 1])
url = args[-1]
with open(os.environ['AGS_TEST_LOG'], 'a') as f:
    f.write(json.dumps([tool, url, args]) + '\\n')
mode = os.environ.get('AGS_TEST_MODE', 'good')
if mode == 'all_fail' or (mode == 'curl_fail' and tool == 'curl'):
    out.write_bytes(b'partial download')
    sys.exit(22)
raw = '/yonggekkk/' in url
if (raw and mode in ('fallback', 'archive_bad', 'member_bad')) or mode == 'bad_hash':
    out.write_bytes(b'not the pinned binary')
elif not raw and mode == 'archive_bad':
    out.write_bytes(b'not the pinned archive')
else:
    out.write_bytes((pathlib.Path(os.environ['AGS_TEST_FIXTURES']) / url.rsplit('/', 1)[-1]).read_bytes())
''')
        downloader.chmod(0o755)
        (self.bin / "wget").symlink_to(downloader)
        self.env = os.environ.copy()
        self.env.update({
            "PATH": str(self.bin) + os.pathsep + os.environ["PATH"],
            "AGS_TEST_HOME": str(self.path / "home"),
            "AGS_TEST_FIXTURES": str(self.fixtures),
            "AGS_TEST_FUNCTIONS": str(self.functions),
            "AGS_TEST_LOG": str(self.path / "downloads.log"),
            "AGS_TEST_RUNTIME_LOG": str(self.path / "runtime.log"),
        })

    def make_fixtures(self, bad_member=False):
        for core, arch in PINS:
            payload = f"verified fixture {core} {arch}\n".encode()
            self.payloads[(core, arch)] = payload
            name = f"cloudflared-linux-{arch}" if core == "cloudflared" else f"{core}-{arch}"
            (self.fixtures / name).write_bytes(payload)
            member = b"wrong binary despite a valid archive" if bad_member else payload
            if core == "xray":
                name = f"Xray-linux-{'64' if arch == 'amd64' else 'arm64-v8a'}.zip"
                with zipfile.ZipFile(self.fixtures / name, "w") as z:
                    z.writestr("xray", member)
                    z.writestr("unrelated.txt", "do not extract")
                self.archive_bytes[(core, arch)] = (self.fixtures / name).read_bytes()
            elif core == "sing-box":
                name = f"sing-box-1.14.5-linux-{arch}.tar.gz"
                with tarfile.open(self.fixtures / name, "w:gz") as t:
                    info = tarfile.TarInfo(f"sing-box-1.14.5-linux-{arch}/sing-box")
                    info.size = len(member)
                    t.addfile(info, io.BytesIO(member))
                self.archive_bytes[(core, arch)] = (self.fixtures / name).read_bytes()

    def write_functions(self):
        functions = COMMON + UPDATE
        for key, (binary_sha, archive_sha) in PINS.items():
            self.assertIn(binary_sha, COMMON)
            functions = functions.replace(binary_sha, sha(self.payloads[key]))
            if archive_sha:
                self.assertIn(archive_sha, COMMON)
                functions = functions.replace(archive_sha, sha(self.archive_bytes[key]))
        self.functions.write_text(functions.replace("$HOME", "$AGS_TEST_HOME"))

    def run_shell(self, command, *, shell="bash", mode="good", extra_env=None):
        env = dict(self.env, AGS_TEST_MODE=mode)
        if extra_env:
            env.update(extra_env)
        return subprocess.run([shell, "-c", '. "$AGS_TEST_FUNCTIONS"\n' + command],
                              env=env, text=True, capture_output=True, timeout=15)

    def download(self, core, arch="amd64", **kwargs):
        return self.run_shell(f'cpu={arch}; agsbx_download_core {core} "$AGS_TEST_HOME/agsbx/{core}"', **kwargs)

    def events(self, name="downloads.log"):
        path = self.path / name
        return path.read_text().splitlines() if path.exists() else []

    def assert_clean(self):
        self.assertFalse(list(self.install.glob(".download-*")))
        self.assertFalse(list(self.install.glob(".update-*")))

    def test_both_scripts_and_shells_install_all_architectures(self):
        container_common = CONTAINER[CONTAINER.index("agsbx_fetch_verified(){"):CONTAINER.index("insuuid(){")]
        self.assertEqual(COMMON, container_common)
        for shell in ("bash", "sh"):
            for core, arch in PINS:
                with self.subTest(shell=shell, core=core, arch=arch):
                    result = self.download(core, arch, shell=shell)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    out = self.install / core
                    self.assertEqual(out.read_bytes(), self.payloads[(core, arch)])
                    self.assertEqual(out.stat().st_mode & 0o777, 0o755)
                    self.assert_clean()
        for event in self.events():
            tool, url, args = json.loads(event)
            self.assertEqual(tool, "curl")
            self.assertIn("-fLsS", args)
            self.assertIn("--max-time", args)
            self.assertIn("--connect-timeout", args)
            self.assertNotIn("/latest/", url)

    def test_curl_failure_uses_wget_and_total_failure_keeps_old_binary(self):
        result = self.download("xray", mode="curl_fail")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([json.loads(x)[0] for x in self.events()], ["curl", "wget"])
        old = self.install / "xray"
        old.write_bytes(b"old working binary")
        old.chmod(0o700)
        for mode in ("all_fail", "bad_hash"):
            with self.subTest(mode=mode):
                result = self.download("xray", mode=mode)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(old.read_bytes(), b"old working binary")
                self.assertEqual(old.stat().st_mode & 0o777, 0o700)
                self.assert_clean()

    def test_changed_mirror_falls_back_to_pinned_official_archives(self):
        for core in ("xray", "sing-box"):
            for arch in ("amd64", "arm64"):
                with self.subTest(core=core, arch=arch):
                    result = self.download(core, arch, mode="fallback")
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual((self.install / core).read_bytes(), self.payloads[(core, arch)])
                    self.assert_clean()
        urls = [json.loads(x)[1] for x in self.events()]
        self.assertTrue(any("/XTLS/Xray-core/releases/download/v26.11.9/" in x for x in urls))
        self.assertTrue(any("/SagerNet/sing-box/releases/download/v1.14.5/" in x for x in urls))
        self.assertFalse((self.install / "unrelated.txt").exists())

    def test_corrupt_archives_and_members_do_not_replace_existing_core(self):
        for mode in ("archive_bad", "member_bad"):
            if mode == "member_bad":
                self.make_fixtures(bad_member=True)
                self.write_functions()
            for core in ("xray", "sing-box"):
                with self.subTest(mode=mode, core=core):
                    out = self.install / core
                    out.write_bytes(b"old")
                    result = self.download(core, mode=mode)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertEqual(out.read_bytes(), b"old")
                    self.assert_clean()
        out = self.install / "cloudflared"
        out.write_bytes(b"old")
        self.assertNotEqual(self.download("cloudflared", mode="bad_hash").returncode, 0)
        self.assertEqual(out.read_bytes(), b"old")

    def test_update_only_restarts_after_verification_and_rolls_back_failed_start(self):
        runtime = '''agsbx_runtime(){
case "$1" in argo) runtime_binary=cloudflared ;; *) runtime_binary=$1 ;; esac
content=$(cat "$AGS_TEST_HOME/agsbx/$runtime_binary")
printf '%s:%s:%s\\n' "$1" "$2" "$content" >> "$AGS_TEST_RUNTIME_LOG"
[ "${AGS_TEST_RESTART_FAIL:-}" != yes ] || [ "$content" = old ]
}
'''
        for core, service in (("xray", "xray"), ("sing-box", "sing-box"), ("cloudflared", "argo")):
            for mode, fail_restart in (("all_fail", False), ("good", True), ("good", False)):
                with self.subTest(core=core, mode=mode, fail_restart=fail_restart):
                    out = self.install / core
                    out.write_bytes(b"old")
                    out.chmod(0o700)
                    runtime_log = self.path / "runtime.log"
                    runtime_log.unlink(missing_ok=True)
                    result = self.run_shell(runtime + f"cpu=amd64; agsbx_update_core {core} {service}", mode=mode,
                                            extra_env={"AGS_TEST_RESTART_FAIL": "yes" if fail_restart else "no"})
                    events = self.events("runtime.log")
                    if mode == "all_fail":
                        self.assertNotEqual(result.returncode, 0)
                        self.assertEqual(events, [])
                        self.assertEqual(out.read_bytes(), b"old")
                    elif fail_restart:
                        self.assertNotEqual(result.returncode, 0)
                        self.assertEqual(events, [f"{service}:restart:verified fixture {core} amd64", f"{service}:restart:old"])
                        self.assertEqual(out.read_bytes(), b"old")
                        self.assertEqual(out.stat().st_mode & 0o777, 0o700)
                    else:
                        self.assertEqual(result.returncode, 0, result.stderr)
                        self.assertEqual(events, [f"{service}:restart:verified fixture {core} amd64"])
                        self.assertEqual(out.read_bytes(), self.payloads[(core, "amd64")])
                    self.assert_clean()

    def test_initial_install_stops_on_failed_download(self):
        for label, source, shell in (("main", MAIN, "bash"), ("container", CONTAINER, "sh")):
            for function, config in (("installxray", "xr.json"), ("installsb", "sb.json")):
                with self.subTest(script=label, function=function):
                    start = source.index(function + "(){")
                    end = source.index('cat > "$HOME/agsbx/' + config + '"', start)
                    # This is the real prelude, ending exactly before config creation.
                    prelude = source[start:end] + "return 99\n}\n"
                    command = prelude.replace("$HOME", "$AGS_TEST_HOME") + '''
agsbx_download_core(){ return 1; }
upxray(){ return 1; }
upsingbox(){ return 1; }
''' + function
                    for binary in ("xray", "sing-box"):
                        (self.install / binary).unlink(missing_ok=True)
                    result = self.run_shell(command, shell=shell)
                    self.assertEqual(result.returncode, 1, result.stderr)
                    self.assertFalse((self.install / config).exists())

    def test_backup_or_replacement_failure_never_stops_original_service(self):
        for failed_step in ("cp", "mv"):
            with self.subTest(step=failed_step):
                old = self.install / "xray"
                old.write_bytes(b"old")
                failure = 'cp(){ return 1; }' if failed_step == "cp" else '''mv(){
for destination do :; done
[ "$destination" != "$AGS_TEST_HOME/agsbx/xray" ] || return 1
command mv "$@"
}'''
                result = self.run_shell(failure + '''
agsbx_runtime(){ echo unexpected >> "$AGS_TEST_RUNTIME_LOG"; }
cpu=amd64
agsbx_update_core xray xray
''')
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(old.read_bytes(), b"old")
                self.assertEqual(self.events("runtime.log"), [])
                self.assert_clean()


if __name__ == "__main__":
    unittest.main(verbosity=2)
