#!/bin/bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT

# Extract the production helpers and redirect only their fixed resolver filename.
# No installer, host resolver, package manager or real network is used.
python3 - "$repo" "$test_dir" <<'PY'
from pathlib import Path
import sys
root, temporary = map(Path, sys.argv[1:])
helpers = []
for file in ['argosbx.sh', 'container/nodejs/start.sh']:
    text = (root / file).read_text()
    start = text.index('agsbx_dns64_servers(){')
    end = text.index('\n)\n}', start) + len('\n)\n}')
    helpers.append(text[start:end])
    call = text.index('agsbx_configure_dns64 || exit 1')
    assert call < text.index('\nins(){')
    assert 'echo -e "nameserver 2a00:1098' not in text
assert helpers[0] == helpers[1]
(temporary / 'helpers.sh').write_text(helpers[0].replace('resolv=/etc/resolv.conf', 'resolv="$DNS_TEST_RESOLV"').replace('$' + 'HOME', '$DNS_TEST_HOME') + '\n')
PY

export DNS_TEST_HOME="$test_dir/home"
mkdir -p "$DNS_TEST_HOME"
export DNS_TEST_RESOLV="$test_dir/resolv.conf"
actual="$test_dir/resolv.actual"
printf 'nameserver 192.0.2.1\nsearch example.test\noptions edns0\n' > "$actual"
ln -s "$actual" "$DNS_TEST_RESOLV"
cp "$actual" "$test_dir/original"
original_inode=$(stat -c %i "$actual")
probe_args="$test_dir/curl.args"
probe_rc=0
id(){ printf '0\n'; }
curl(){ printf '%s\n' "$@" > "$probe_args"; return "$probe_rc"; }
source "$test_dir/helpers.sh"

unset dns64
agsbx_configure_dns64
cmp "$actual" "$test_dir/original"
[ ! -e "$probe_args" ]
[ ! -e "$DNS_TEST_HOME/.argosbx-resolv.conf.backup" ]
printf 'PASS default makes no DNS changes or network requests\n'

dns64=1 agsbx_configure_dns64 > "$test_dir/success.log"
grep -Fx 'nameserver 2a00:1098:2b::1' "$actual" >/dev/null
grep -Fx 'nameserver 2a00:1098:2c::1' "$actual" >/dev/null
grep -Fx 'search example.test' "$actual" >/dev/null
grep -Fx 'options edns0' "$actual" >/dev/null
cmp "$DNS_TEST_HOME/.argosbx-resolv.conf.backup" "$test_dir/original"
[ "$(stat -c %a "$DNS_TEST_HOME/.argosbx-resolv.conf.backup")" = 600 ]
[ -L "$DNS_TEST_RESOLV" ]
[ "$(stat -c %i "$actual")" = "$original_inode" ]
grep -Fx -- '-6' "$probe_args" >/dev/null
grep -Fx -- '--noproxy' "$probe_args" >/dev/null
grep -Fx -- '--max-time' "$probe_args" >/dev/null
grep -Fx 'https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/README.md' "$probe_args" >/dev/null
! grep -Ex -- '-k|--insecure|--no-check-certificate' "$probe_args"
printf 'PASS explicit default DNS64 keeps symlink/inode/options and a private persistent original backup\n'

cp "$actual" "$test_dir/before-failure"
probe_rc=22
if dns64='2001:4860:4860::8888 192.0.2.53' agsbx_configure_dns64 > "$test_dir/failure.log" 2>&1; then exit 1; fi
cmp "$actual" "$test_dir/before-failure"
cmp "$DNS_TEST_HOME/.argosbx-resolv.conf.backup" "$test_dir/original"
grep -q '已恢复' "$test_dir/failure.log"
probe_rc=0
dns64='2001:4860:4860::8888 192.0.2.53' agsbx_configure_dns64 >/dev/null
grep -Fx 'nameserver 2001:4860:4860::8888' "$actual" >/dev/null
grep -Fx 'nameserver 192.0.2.53' "$actual" >/dev/null
cmp "$DNS_TEST_HOME/.argosbx-resolv.conf.backup" "$test_dir/original"
printf 'PASS custom DNS addresses, TLS failure restores current resolver and preserves first backup\n'

for value in '1.1.1.1' '::1' '::' '2001:db8:1:2:3:4:5:6' '::ffff:192.0.2.53'; do
  agsbx_dns64_servers "$value" >/dev/null
done
cp "$actual" "$test_dir/before-invalid"
for value in 'dns.example.com' '1.1.1.999' '01.1.1.1' '::::' '1:2:3:4:5:6:7' '1:2:3:4:5:6:7:8:9' '1::2::3' '::ffff:999.1.1.1' ' ' '$(touch unsafe)' '1.1.1.1;id'; do
  if dns64="$value" agsbx_configure_dns64 > "$test_dir/invalid.log" 2>&1; then echo "accepted invalid DNS: $value" >&2; exit 1; fi
  cmp "$actual" "$test_dir/before-invalid"
done
id(){ printf '1000\n'; }
if dns64=1 agsbx_configure_dns64 > "$test_dir/nonroot.log" 2>&1; then exit 1; fi
grep -q 'root' "$test_dir/nonroot.log"
cmp "$actual" "$test_dir/before-invalid"
id(){ printf '0\n'; }
printf 'PASS only literal IPs accepted; invalid/nonroot input leaves DNS unchanged\n'

# Simulate a partial write even when CI runs as root and ignores chmod read-only.
cat(){
  case "${1:-}" in
    */candidate) command head -c 12 "$1"; return 1 ;;
    *) command cat "$@" ;;
  esac
}
if dns64=1 agsbx_configure_dns64 > "$test_dir/write-failure.log" 2>&1; then exit 1; fi
cmp "$actual" "$test_dir/before-invalid"
unset -f cat
curl(){ kill -TERM "$BASHPID"; }
if dns64=1 agsbx_configure_dns64 > "$test_dir/interrupt.log" 2>&1; then exit 1; fi
cmp "$actual" "$test_dir/before-invalid"
printf 'PASS partial write and interrupted probe restore the resolver in place\n'

command(){
  if [ "${1:-}" = -v ] && [ "${2:-}" = curl ]; then return 1; fi
  builtin command "$@"
}
timeout(){
  [ "$1" = 20 ] || return 1
  shift
  "$@"
}
wget(){
  [ -z "$https_proxy$http_proxy$all_proxy$HTTPS_PROXY$HTTP_PROXY$ALL_PROXY" ] || return 1
  printf '%s\n' "$@" > "$test_dir/wget.args"
  return 0
}
dns64=1 agsbx_configure_dns64 >/dev/null
grep -Fx -- '-T' "$test_dir/wget.args" >/dev/null
! grep -Fx -- '--no-check-certificate' "$test_dir/wget.args"
cmp "$DNS_TEST_HOME/.argosbx-resolv.conf.backup" "$test_dir/original"
printf 'PASS bounded wget fallback preserves certificate verification and bypasses proxy environment\n'
