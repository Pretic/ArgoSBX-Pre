#!/usr/bin/env bash
set -eo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT
umask 077

# Extract only credential/config generation, never the installer entry point.
# Redirect its home path; the real account and network are not used.
python3 - "$repo" "$test_dir" <<'PY'
from pathlib import Path
import sys
source = (Path(sys.argv[1]) / 'container/nodejs/start.sh').read_text()
start = source.index('insuuid(){')
end = source.index('\ninstallsb(){', start)
Path(sys.argv[2], 'functions.sh').write_text(
    source[start:end].replace('$HOME', '${fixture_home}') + '\n')
PY
source "$test_dir/functions.sh"

export XRAY_TEST_PRIVATE=AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
export XRAY_TEST_PUBLIC=BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB
test_uuid=8e9c4c40-35ed-426d-b951-e934834db242
cat > "$test_dir/xray" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$XRAY_TEST_CALLS"
case "$1" in
uuid) printf '%s\n' 8e9c4c40-35ed-426d-b951-e934834db242 ;;
x25519)
    [ "$XRAY_TEST_STYLE" != fail ] || exit 1
    if [ "$#" -gt 1 ]; then
        [ "$2" = -i ] && [ "$3" = "$XRAY_TEST_PRIVATE" ] || exit 2
    fi
    printf 'PrivateKey: %s\n' "$XRAY_TEST_PRIVATE"
    case "$XRAY_TEST_STYLE" in
    modern) printf 'Password (PublicKey): %s\n' "$XRAY_TEST_PUBLIC" ;;
    legacy) printf 'Password: %s\n' "$XRAY_TEST_PUBLIC" ;;
    invalid) printf 'Password (PublicKey): unexpected\n' ;;
    esac
    ;;
*) exit 3 ;;
esac
SH
chmod 700 "$test_dir/xray"

new_case(){
    fixture_home="$test_dir/$1"
    mkdir -p "$fixture_home/agsbx/xrk"
    cp "$test_dir/xray" "$fixture_home/agsbx/xray"
    export XRAY_TEST_CALLS="$fixture_home/calls"
    : > "$XRAY_TEST_CALLS"
    uuid=; reym=; vlpt=41001; xsdns=8.8.8.8
}
seed_existing(){
    printf '%s\n' "$XRAY_TEST_PRIVATE" > "$fixture_home/agsbx/xrk/private_key"
    printf '%s\n' "$1" > "$fixture_home/agsbx/xrk/public_key"
    printf '%s\n' a1b2c3d4 > "$fixture_home/agsbx/xrk/short_id"
    printf '%s\n' "$test_uuid" > "$fixture_home/agsbx/uuid"
}
assert_preserved(){
    [ "$(cat "$fixture_home/agsbx/xrk/private_key")" = "$XRAY_TEST_PRIVATE" ]
    [ "$(cat "$fixture_home/agsbx/xrk/short_id")" = a1b2c3d4 ]
    [ "$(cat "$fixture_home/agsbx/uuid")" = "$test_uuid" ]
}

for style in modern legacy; do
    new_case "fresh-$style"
    export XRAY_TEST_STYLE="$style"
    installxray > "$fixture_home/output"
    [ "$(cat "$fixture_home/agsbx/xrk/public_key")" = "$XRAY_TEST_PUBLIC" ]
    [ "$(cat "$fixture_home/agsbx/xrk/private_key")" = "$XRAY_TEST_PRIVATE" ]
    [ "$(cat "$fixture_home/agsbx/uuid")" = "$test_uuid" ]
done
printf 'PASS modern and legacy Xray key labels parse without including label text\n'

new_case migrate
seed_existing '(PublicKey):'
export XRAY_TEST_STYLE=modern
installxray > "$fixture_home/output"
[ "$(cat "$fixture_home/agsbx/xrk/public_key")" = "$XRAY_TEST_PUBLIC" ]
[ "$(cat "$XRAY_TEST_CALLS")" = "x25519 -i $XRAY_TEST_PRIVATE" ]
assert_preserved
printf 'PASS broken saved public key is derived from the same private key; UUID and short ID remain unchanged\n'

new_case valid-existing
seed_existing "$XRAY_TEST_PUBLIC"
export XRAY_TEST_STYLE=fail
installxray > "$fixture_home/output"
[ ! -s "$XRAY_TEST_CALLS" ]
assert_preserved
printf 'PASS valid existing keys do not trigger regeneration\n'

for style in fail invalid; do
    new_case "failed-migration-$style"
    seed_existing '(PublicKey):'
    export XRAY_TEST_STYLE="$style"
    if installxray > "$fixture_home/output" 2>&1; then exit 1; fi
    [ "$(cat "$fixture_home/agsbx/xrk/public_key")" = '(PublicKey):' ]
    assert_preserved
done
new_case invalid-fresh
export XRAY_TEST_STYLE=invalid
if installxray > "$fixture_home/output" 2>&1; then exit 1; fi
[ ! -e "$fixture_home/agsbx/xrk/private_key" ]
printf 'PASS failed or malformed key output is rejected without replacing saved credentials\n'
