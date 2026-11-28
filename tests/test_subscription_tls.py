#!/usr/bin/env python3
"""Exercise subscription lifecycle and generated TLS clients without installing services."""
import hashlib
import http.client
import json
import os
from pathlib import Path
import socket
import ssl
import subprocess
import sys
import tempfile
import threading
import time
import unittest


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "argosbx.sh").read_text()
HELPERS = SOURCE[SOURCE.index("ensure_local_certificate(){"):SOURCE.index("showmode(){")]
CLIENT = SOURCE[SOURCE.index("cip(){"):SOURCE.index("cleandel(){")]
CORE = os.environ.get("SING_BOX_TEST_BINARY")


def free_port():
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


class SubscriptionTLS(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix="argosbx-subscription-")
        self.path = Path(self.tmp.name)
        self.home = self.path / "home"
        self.state = self.home / "agsbx"
        self.state.mkdir(parents=True)
        self.bin = self.path / "bin"
        self.bin.mkdir()
        self.functions = self.path / "helpers.sh"
        self.functions.write_text("umask 077\n" + (HELPERS + CLIENT).replace("$HOME", "$AGSBX_TEST_HOME"))
        self.env = dict(os.environ, AGSBX_TEST_HOME=str(self.home), PATH=f"{self.bin}:{os.environ['PATH']}")
        # Model the BusyBox applet's CLI; only a loopback Python fixture is launched.
        applet = self.bin / "busybox"
        applet.write_text(f"#!{sys.executable}\n" + '''import http.server, os, sys
if sys.argv[1:] == ['--list']:
    print('httpd'); sys.exit(0)
args = sys.argv
bind = args[args.index('-p') + 1]
host, port = bind.rsplit(':', 1) if ':' in bind else ('127.0.0.1', bind)
os.chdir(args[args.index('-h') + 1])
http.server.ThreadingHTTPServer((host, int(port)), http.server.SimpleHTTPRequestHandler).serve_forever()
''')
        applet.chmod(0o700)
        (self.state / "jhsub.txt").write_text("node-list\n")

    def run_shell(self, code, extra=None, check=True):
        result = subprocess.run(["bash", "-c", f'source "$1"\n{code}', "test", str(self.functions)],
                                env={**self.env, **(extra or {})}, cwd=self.path,
                                capture_output=True, text=True, timeout=20)
        if check:
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return result

    def tearDown(self):
        self.run_shell("stop_subscription_httpd", check=False)
        self.tmp.cleanup()

    def test_https_loopback_reuse_and_scoped_stop(self):
        port = free_port()
        self.run_shell("configure_subscription", {"suburl": "https://sub.example.com/", "subpt": str(port)})
        token = (self.state / "subtoken.log").read_text().strip()
        self.assertEqual(len(token), 48)
        self.assertEqual((self.state / "suburl.log").read_text().strip(), "https://sub.example.com")
        pid = int((self.state / "httpd.pid").read_text())
        argv = Path(f"/proc/{pid}/cmdline").read_bytes().split(b"\0")
        self.assertIn(f"127.0.0.1:{port}".encode(), argv)
        client = http.client.HTTPConnection("127.0.0.1", port, timeout=2)
        client.request("GET", f"/{token}/jhsub.txt")
        response = client.getresponse()
        self.assertEqual((response.status, response.read()), (200, b"node-list\n"))
        client.close()
        self.run_shell("start_subscription_httpd")
        self.assertEqual(int((self.state / "httpd.pid").read_text()), pid)
        self.run_shell("configure_subscription", {"subid": "", "subpt": ""})
        self.assertEqual((self.state / "subtoken.log").read_text().strip(), token)
        # rep retains subscription settings even when sub/suburl are omitted this time.
        block = SOURCE[SOURCE.index('if [ -n "$sub" ] || [ -n "${suburl:-}" ]; then'):]
        block = block[:block.index('\nif [ -n "$hyjpt"')].replace('$HOME', '$AGSBX_TEST_HOME')
        self.run_shell('stop_subscription_httpd\n' + block)
        self.run_shell('subscription_pid_matches "$(cat "$AGSBX_TEST_HOME/agsbx/httpd.pid")"')
        self.assertEqual((self.state / "subtoken.log").read_text().strip(), token)
        # A neighboring web root must not be stopped by this installation.
        foreign = self.path / "foreign"
        foreign.mkdir()
        process = subprocess.Popen([str(self.bin / "busybox"), "httpd", "-f", "-p", str(free_port()), "-h", str(foreign)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            time.sleep(0.1)
            self.run_shell("stop_subscription_httpd")
            self.assertIsNone(process.poll())
        finally:
            process.terminate(); process.wait(timeout=3)

    def test_invalid_values_leave_settings_intact(self):
        for extra in ({"subid": ".."}, {"subid": "../../outside"}, {"subpt": "0"},
                      {"subpt": "65536"}, {"subpt": "1+2"}, {"suburl": "http://example.com"},
                      {"suburl": "https://user:secret@example.com"}, {"suburl": "https://example.com/path"}):
            with self.subTest(extra=extra):
                self.assertNotEqual(self.run_shell("configure_subscription", extra, check=False).returncode, 0)
                self.assertFalse((self.state / "subtoken.log").exists())

    def test_busy_port_restores_previous_subscription(self):
        port = free_port()
        self.run_shell("configure_subscription", {"suburl": "https://sub.example.com", "subpt": str(port)})
        original = {name: (self.state / name).read_bytes() for name in ("subport.log", "subtoken.log", "suburl.log")}
        with socket.socket() as occupied:
            occupied.bind(("127.0.0.1", 0)); occupied.listen()
            result = self.run_shell("configure_subscription", {"subpt": str(occupied.getsockname()[1]), "subid": "replacement"}, check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual({name: (self.state / name).read_bytes() for name in original}, original)
        client = http.client.HTTPConnection("127.0.0.1", port, timeout=2)
        client.request("GET", "/replacement/jhsub.txt")
        self.assertEqual(client.getresponse().status, 404)
        client.close()
        self.assertFalse((self.home / "websbx" / "replacement").exists())
        self.run_shell('subscription_pid_matches "$(cat "$AGSBX_TEST_HOME/agsbx/httpd.pid")"')

    def make_tls_clients(self):
        self.run_shell("ensure_local_certificate")
        (self.state / "uuid").write_text("00000000-0000-4000-8000-000000000001")
        (self.state / "sb.json").write_text(json.dumps({"inbounds": [
            {"tag": tag, "tls": {"key_path": str(self.state / "private.key")}}
            for tag in ("anytls-sb", "hy2-sb", "tuic5-sb")]}))
        for name in ("port_an", "port_hy2", "port_tu"):
            (self.state / name).write_text("12345")
        stub = '''hostname=test
v4v6(){ v4=198.51.100.1; v6=; }
curl(){ echo 198.51.100.1; }
sleep(){ :; }
iptables(){ :; }
argosbxstatus(){ :; }
agsbx_quick_domain(){ :; }
showmode(){ :; }
cip'''
        self.run_shell(stub)
        return json.loads((self.state / "sbox.json").read_text())

    def test_client_pins_and_certificate_reuse(self):
        config = self.make_tls_clients()
        key = (self.state / "private.key").read_bytes()
        self.run_shell("ensure_local_certificate")
        self.assertEqual((self.state / "private.key").read_bytes(), key)
        self.assertEqual((self.state / "private.key").stat().st_mode & 0o777, 0o600)
        tls_clients = [x for x in config["outbounds"] if "tls" in x]
        self.assertEqual(len(tls_clients), 3)
        for outbound in tls_clients:
            self.assertFalse(outbound["tls"]["insecure"])
            self.assertEqual(len(outbound["tls"]["certificate_public_key_sha256"][0]), 44)
        der = ssl.PEM_cert_to_DER_cert((self.state / "cert.crt").read_text())
        leaf_sha = hashlib.sha256(der).hexdigest()
        self.assertEqual((self.state / "clmi.yaml").read_text().count(f"fingerprint: {leaf_sha}"), 3)
        if CORE:
            result = subprocess.run([CORE, "check", "-c", str(self.state / "sbox.json")], cwd=self.path, capture_output=True, text=True, timeout=15)
            self.assertEqual(result.returncode, 0, result.stderr)
        # A failed IP lookup must not overwrite working node addresses or subscriptions.
        old_ip = (self.state / "server_ip.log").read_text()
        self.run_shell('hostname=test; v4v6(){ v4=; v6=; }; curl(){ return 1; }; timeout(){ return 1; }; sleep(){ :; }; iptables(){ :; }; argosbxstatus(){ :; }; agsbx_quick_domain(){ :; }; showmode(){ :; }; cip')
        self.assertEqual((self.state / "server_ip.log").read_text(), old_ip)
        self.assertEqual(json.loads((self.state / "sbox.json").read_text())["outbounds"][0]["server"], old_ip.strip())
        # Clearing supported client outbounds must remove the previous subscription.
        (self.state / "sb.json").write_text('{"inbounds": []}')
        self.run_shell('hostname=test; v4v6(){ v4=198.51.100.1; v6=; }; curl(){ echo 198.51.100.1; }; sleep(){ :; }; argosbxstatus(){ :; }; agsbx_quick_domain(){ :; }; showmode(){ :; }; cip')
        self.assertFalse((self.state / "sbox.json").exists())
        self.assertFalse((self.state / "clmi.yaml").exists())

    @unittest.skipUnless(CORE, "set SING_BOX_TEST_BINARY to a verified official binary for loopback TLS checks")
    def test_actual_tls_accepts_pin_and_rejects_other_pin(self):
        client = next(x for x in self.make_tls_clients()["outbounds"] if x["type"] == "anytls")
        for correct in (True, False):
            with self.subTest(correct=correct), socket.socket() as listener:
                listener.bind(("127.0.0.1", 0)); listener.listen(); listener.settimeout(5)
                tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
                tls.load_cert_chain(self.state / "cert.crt", self.state / "private.key")
                accepted = []
                def server():
                    try:
                        conn, _ = listener.accept()
                        with conn:
                            try:
                                with tls.wrap_socket(conn, server_side=True) as stream:
                                    accepted.append(True)
                                    stream.settimeout(1)
                                    try: stream.recv(4096)
                                    except (OSError, ssl.SSLError): pass
                            except ssl.SSLError:
                                accepted.append(False)
                    except OSError:
                        pass
                thread = threading.Thread(target=server, daemon=True); thread.start()
                outbound = json.loads(json.dumps(client))
                outbound.update(server="127.0.0.1", server_port=listener.getsockname()[1], min_idle_session=0)
                if not correct:
                    outbound["tls"]["certificate_public_key_sha256"] = ["AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="]
                socks_port = free_port()
                config = {"log": {"disabled": True}, "inbounds": [{"type": "socks", "listen": "127.0.0.1", "listen_port": socks_port}], "outbounds": [outbound]}
                path = self.path / "loopback.json"; path.write_text(json.dumps(config))
                proc = subprocess.Popen([CORE, "run", "-c", str(path)], cwd=self.path, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
                try:
                    for _ in range(50):
                        try: connection = socket.create_connection(("127.0.0.1", socks_port), timeout=0.2); break
                        except OSError: time.sleep(0.05)
                    else:
                        error = proc.stderr.read() if proc.poll() is not None else "still running"
                        if "create netlink socket: operation not permitted" in error:
                            self.skipTest("host prohibits the core network monitor; configuration checks still run")
                        self.fail("loopback client did not start: " + error)
                    with connection:
                        connection.sendall(b"\x05\x01\x00")
                        self.assertEqual(connection.recv(2), b"\x05\x00")
                        connection.sendall(b"\x05\x01\x00\x01\x7f\x00\x00\x01\x00\x01")
                        thread.join(timeout=5)
                    self.assertEqual(accepted, [correct])
                finally:
                    proc.terminate(); proc.wait(timeout=3)
                    proc.stderr.close()


if __name__ == "__main__":
    unittest.main(verbosity=2)
