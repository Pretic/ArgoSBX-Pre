#!/usr/bin/env python3
"""Offline runtime regression tests; no installers, services or real firewall calls.

Run: python3 tests/test_runtime.py [checkout]
Only Python's standard library and the script's normal shell tools are needed.
Every HOME/EUID reference and service path in the extracted test copy is redirected
into a temporary fixture; the real HOME environment variable is never reassigned.
"""
from pathlib import Path
import os
import subprocess
import sys
import tempfile

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]
src = (ROOT / "argosbx.sh").read_text()
workspace = tempfile.TemporaryDirectory(prefix="argosbx-runtime-test-")
root = Path(workspace.name)
helper=src[src.index('agsbx_pids(){'):src.index('v4v6(){')]
# Preserve literal $HOME in legacy crontab patterns while redirecting real paths.
helper = "\n".join(
    line if line.startswith("'@reboot '") else line.replace("$HOME", "$AGSBX_TEST_HOME").replace("$EUID", "$AGSBX_TEST_EUID")
    for line in helper.splitlines()
) + "\n"
helper=helper.replace('/etc/systemd/system',str(root/'systemd')).replace('/etc/init.d',str(root/'init.d')).replace('/etc/local.d',str(root/'local.d'))
if 'agsbx_update_core(){ (' in src:
    update_start = src.index('agsbx_update_core(){ (')
    update_end = src.index('\nupxray(){', update_start)
    helper += src[update_start:update_end].replace('$HOME', '$AGSBX_TEST_HOME')
(root/'helpers.sh').write_text(helper)
for folder in ('systemd','init.d','local.d','home/agsbx','home/bin','state','proc','tmp'):
 (root/folder).mkdir(parents=True, exist_ok=True)
tests=r'''
set -e
umask 077
AGSBX_TEST_HOME="$TEST_ROOT/home"
AGSBX_TEST_EUID=0
TMPDIR="$TEST_ROOT/tmp"
source "$TEST_ROOT/helpers.sh"
fail(){ echo "FAIL: $*" >&2; exit 1; }
assert_no(){ ! grep -q -- "$1" "$2" || fail "$1 unexpectedly present"; }
# Exact ownership, including replaced executable. Never match a sibling account/name.
for n in 11 12 13 14 15; do mkdir "$TEST_ROOT/proc/$n"; done
ln -s "$AGSBX_TEST_HOME/agsbx/xray" "$TEST_ROOT/proc/11/exe"
ln -s "$AGSBX_TEST_HOME/agsbx/xray (deleted)" "$TEST_ROOT/proc/12/exe"
ln -s "$AGSBX_TEST_HOME/agsbx/xray-other" "$TEST_ROOT/proc/13/exe"
ln -s /other/agsbx/xray "$TEST_ROOT/proc/14/exe"
ln -s "$AGSBX_TEST_HOME/agsbx/sing-box" "$TEST_ROOT/proc/15/exe"
[ "$(agsbx_pids xray "$TEST_ROOT/proc")" = $'11\n12' ] || fail 'PID ownership'
printf 'ExecStart=/other/agsbx/xray run\n# %s/agsbx/xray\n' "$AGSBX_TEST_HOME" > "$TEST_ROOT/foreign"
! agsbx_service_owned "$TEST_ROOT/foreign" xray || fail 'foreign service ownership'
printf 'ExecStart="%s/agsbx/xray"-foreign run\n' "$AGSBX_TEST_HOME" > "$TEST_ROOT/foreign"
! agsbx_service_owned "$TEST_ROOT/foreign" xray || fail 'quoted prefix ownership'
printf 'command="%s/agsbx/cloudflared tunnel"\n' "$AGSBX_TEST_HOME" > "$TEST_ROOT/legacy-openrc"
agsbx_service_owned "$TEST_ROOT/legacy-openrc" cloudflared || fail 'legacy OpenRC ownership'
echo 'PASS exact executable and service ownership'
# Everything below substitutes command stubs and private service directories.
agsbx_pids(){ [ ! -f "$TEST_ROOT/state/$1" ] || echo 12345; }
agsbx_stop_process(){ printf 'process-stop %s\n' "$1" >> "$TEST_ROOT/actions"; rm -f "$TEST_ROOT/state/$1"; }
sleep(){ command sleep 0.03; }
mapbin(){ case "$1" in *xray|xr) echo xray;; *sing-box|sb) echo sing-box;; *argo|argo) echo cloudflared;; esac; }
systemctl(){
 printf 'systemctl %s\n' "$*" >> "$TEST_ROOT/actions"
 case "$1" in start) [ "${FAIL_START:-0}" = 0 ] || return 1; touch "$TEST_ROOT/state/$(mapbin "$2")";; stop) rm -f "$TEST_ROOT/state/$(mapbin "$2")";; is-active) [ -f "$TEST_ROOT/state/$(mapbin "${*: -1}")" ];; esac
}
rc-service(){
 printf 'rc-service %s\n' "$*" >> "$TEST_ROOT/actions"
 case "$2" in start) [ "${FAIL_START:-0}" = 0 ] || return 1; touch "$TEST_ROOT/state/$(mapbin "$1")";; stop) rm -f "$TEST_ROOT/state/$(mapbin "$1")";; status) [ -f "$TEST_ROOT/state/$(mapbin "$1")" ];; esac
}
rc-update(){ printf 'rc-update %s\n' "$*" >> "$TEST_ROOT/actions"; }
nohup(){ printf 'nohup %s\n' "$*" >> "$TEST_ROOT/actions"; [ "${FAIL_START:-0}" = 0 ] || return 1; touch "$TEST_ROOT/state/${1##*/}"; }
pidof(){ [ "${FAKE_SYSTEMD:-1}" = 1 ]; }
for bin in xray sing-box cloudflared; do printf '#!/bin/sh\nprintf "%%s\\n" --token-file\n' > "$AGSBX_TEST_HOME/agsbx/$bin"; chmod +x "$AGSBX_TEST_HOME/agsbx/$bin"; done
printf '{}\n' > "$AGSBX_TEST_HOME/agsbx/xr.json"
printf '{}\n' > "$AGSBX_TEST_HOME/agsbx/sb.json"
printf '18080\n' > "$AGSBX_TEST_HOME/agsbx/argoport.log"
printf 'quic\n' > "$AGSBX_TEST_HOME/agsbx/cftupr.log"
printf 'private-test-token-not-real\n' > "$AGSBX_TEST_HOME/agsbx/sbargotoken.log"
chmod 644 "$AGSBX_TEST_HOME/agsbx/sbargotoken.log"
# Foreign generic units stay byte-identical and are never controlled.
printf 'ExecStart=/other/agsbx/xray run -c /other/config\n' > "$TEST_ROOT/systemd/xr.service"
cp "$TEST_ROOT/systemd/xr.service" "$TEST_ROOT/foreign-copy"
agsbx_runtime xray restart
cmp "$TEST_ROOT/systemd/xr.service" "$TEST_ROOT/foreign-copy"
assert_no 'systemctl stop xr$' "$TEST_ROOT/actions"
grep -q 'argosbx-xray' "$TEST_ROOT/actions"
# Owned legacy service is migrated; stopped cores can actually start.
printf 'ExecStart=%s/agsbx/sing-box run -c %s/agsbx/sb.json\n' "$AGSBX_TEST_HOME" "$AGSBX_TEST_HOME" > "$TEST_ROOT/systemd/sb.service"
agsbx_runtime sing-box restart
[ ! -e "$TEST_ROOT/systemd/sb.service" ] || fail 'legacy service not removed'
grep -q 'systemctl stop sb$' "$TEST_ROOT/actions"
[ -f "$TEST_ROOT/state/sing-box" ] || fail 'stopped core not recovered'
agsbx_runtime argo restart
[ "$(stat -c %a "$AGSBX_TEST_HOME/agsbx/sbargotoken.log")" = 600 ] || fail 'token mode'
assert_no 'private-test-token' "$TEST_ROOT/systemd/argosbx-argo.service"
grep -q -- '--token-file' "$TEST_ROOT/systemd/argosbx-argo.service"
agsbx_service_owned "$TEST_ROOT/systemd/argosbx-argo.service" cloudflared || fail 'generated systemd ownership'
FAIL_START=1
! agsbx_runtime xray restart || fail 'restart must report a failed service start'
FAIL_START=0
printf 'ExecStart=/other/xray\n' > "$TEST_ROOT/systemd/argosbx-xray.service"
cp "$TEST_ROOT/systemd/argosbx-xray.service" "$TEST_ROOT/namespaced-copy"
! agsbx_runtime xray restart || fail 'foreign namespaced overwrite'
cmp "$TEST_ROOT/systemd/argosbx-xray.service" "$TEST_ROOT/namespaced-copy"
echo 'PASS systemd migration, foreign preservation, protected token, failed restart'
# OpenRC emits shell-safe arguments with the executable separate from `tunnel`.
FAKE_SYSTEMD=0
rm -f "$TEST_ROOT/state/cloudflared"
printf 'command="%s/agsbx/cloudflared tunnel"\n' "$AGSBX_TEST_HOME" > "$TEST_ROOT/init.d/argo"
agsbx_runtime argo restart
[ ! -f "$TEST_ROOT/init.d/argo" ] || fail 'legacy OpenRC not migrated'
agsbx_service_owned "$TEST_ROOT/init.d/argosbx-argo" cloudflared || fail 'generated OpenRC ownership'
assert_no 'private-test-token' "$TEST_ROOT/init.d/argosbx-argo"
(
 source "$TEST_ROOT/init.d/argosbx-argo"
 [ "$command" = "$AGSBX_TEST_HOME/agsbx/cloudflared" ] || fail 'OpenRC executable'
 eval "set -- $command_args"
 [ "$1" = tunnel ] && [ "${*: -2:1}" = --token-file ] && [ "${*: -1}" = "$AGSBX_TEST_HOME/agsbx/sbargotoken.log" ] || fail 'OpenRC arguments'
)
echo 'PASS OpenRC migration and token argument quoting'
# Rootless hosts never manage system services; missing/no-longer-running processes restart.
AGSBX_TEST_EUID=1000
FAKE_SYSTEMD=1
[ "$(agsbx_manager)" = none ] || fail 'rootless attempted systemd'
: > "$TEST_ROOT/actions"
rm -f "$TEST_ROOT/state/xray"
agsbx_runtime xray restart
assert_no 'systemctl\|rc-service' "$TEST_ROOT/actions"
grep -q 'nohup ' "$TEST_ROOT/actions"
FAIL_START=1
! agsbx_runtime xray restart || fail 'background crash falsely accepted'
FAIL_START=0
rm -f "$AGSBX_TEST_HOME/agsbx/sbargotoken.log" "$TEST_ROOT/state/cloudflared"
printf 'stale trycloudflare domain\n' > "$AGSBX_TEST_HOME/agsbx/argo.log"
agsbx_runtime argo start
[ ! -s "$AGSBX_TEST_HOME/agsbx/argo.log" ] || fail 'quick log not reset'
grep -q -- '--url http://localhost:18080' "$TEST_ROOT/actions"
echo 'PASS rootless start/restart, background failure, quick tunnel arguments'
# Safe cron write: preserve other tasks, replace own legacy entries, no writes on read failure.
crontab(){
 if [ "$1" = -l ]; then
 [ "${CRON_ERROR:-0}" = 0 ] || { echo 'permission denied' >&2; return 1; }
 cat "$TEST_ROOT/current-cron"
 else [ "$1" != /tmp/crontab.tmp ] || fail 'predictable cron path'; cp "$1" "$TEST_ROOT/current-cron"; fi
}
printf '%s\n' '17 * * * * echo unrelated' '@reboot /other/agsbx/xray run -c /other/config' '@reboot sleep 10 && /bin/sh -c "nohup $HOME/agsbx/xray run -c $HOME/agsbx/xr.json >/dev/null 2>&1 &"' '@reboot sleep 10 && /bin/bash -c "busybox httpd -f -p $(cat $HOME/agsbx/subport.log 2>/dev/null) -h $HOME/websbx > /dev/null 2>&1 &"' '@reboot busybox httpd -f -p 8000 -h /other/websbx' > "$TEST_ROOT/current-cron"
agsbx_cron install
[ "$(grep -c '# argosbx-autostart' "$TEST_ROOT/current-cron")" = 1 ] || fail 'missing cron'
grep -q '^17 ' "$TEST_ROOT/current-cron"
grep -q '/other/agsbx/xray' "$TEST_ROOT/current-cron"
assert_no 'nohup ' "$TEST_ROOT/current-cron"
assert_no '\$HOME/websbx' "$TEST_ROOT/current-cron"
grep -q '/other/websbx' "$TEST_ROOT/current-cron"
cp "$TEST_ROOT/current-cron" "$TEST_ROOT/cron-before"
CRON_ERROR=1
! agsbx_cron install || fail 'crontab read error ignored'
cmp "$TEST_ROOT/current-cron" "$TEST_ROOT/cron-before"
CRON_ERROR=0
agsbx_cron remove
assert_no '# argosbx-autostart' "$TEST_ROOT/current-cron"
echo 'PASS cron preserves foreign jobs and refuses destructive fallback'

# Every init style retains one one-shot start hook, because HTTP is intentionally not a daemon unit.
AGSBX_TEST_EUID=0
FAKE_SYSTEMD=1
agsbx_cron install
[ "$(grep -c '# argosbx-autostart' "$TEST_ROOT/current-cron")" = 1 ] || fail 'systemd HTTP boot hook missing'
FAKE_SYSTEMD=0
printf '%s\n' '# unrelated shell profile' 'echo safe-profile' "echo '现在自动执行Argosbx脚本的节点恢复操作' ; agk=oldsecret" > "$AGSBX_TEST_HOME/.bashrc"
printf '#!/bin/bash\nbusybox-extras httpd -f -p $(cat %s/agsbx/subport.log) -h %s/websbx > /dev/null 2>&1 &\n' "$AGSBX_TEST_HOME" "$AGSBX_TEST_HOME" > "$TEST_ROOT/local.d/alpinesubsbx.start"
agsbx_persistence install
[ ! -e "$TEST_ROOT/local.d/alpinesubsbx.start" ] || fail 'old public HTTP boot hook retained'
[ -x "$TEST_ROOT/local.d/argosbx.start" ] || fail 'OpenRC boot hook missing'
assert_no '# argosbx-autostart' "$TEST_ROOT/current-cron"
assert_no 'oldsecret' "$AGSBX_TEST_HOME/.bashrc"
grep -q 'safe-profile' "$AGSBX_TEST_HOME/.bashrc"
printf '#!/bin/bash\nbusybox-extras httpd -f -p $(cat /other/agsbx/subport.log) -h /other/websbx > /dev/null 2>&1 &\n' > "$TEST_ROOT/local.d/alpinesubsbx.start"
agsbx_persistence remove
[ -e "$TEST_ROOT/local.d/alpinesubsbx.start" ] || fail 'foreign HTTP boot script removed'
[ ! -e "$TEST_ROOT/local.d/argosbx.start" ] || fail 'OpenRC boot hook not removed'
printf '# foreign boot task\n' > "$TEST_ROOT/local.d/argosbx.start"
! agsbx_persistence install || fail 'foreign boot task overwritten'
grep -q 'foreign boot task' "$TEST_ROOT/local.d/argosbx.start"
# Quick domain parsing works with JSON/text logs and only refreshes after a newly started tunnel.
printf '%s\n' 'https://trycloudflare.com informational text' '{"message":"| https://fresh-name.trycloudflare.com |"}' > "$AGSBX_TEST_HOME/agsbx/argo.log"
[ "$(agsbx_quick_domain)" = fresh-name.trycloudflare.com ] || fail 'quick log parse'
cip(){ printf 'rendered\n' >> "$TEST_ROOT/rendered"; }
AGSBX_QUICK_STARTED=0
agsbx_refresh_quick
[ ! -e "$TEST_ROOT/rendered" ] || fail 'ordinary start performed refresh'
AGSBX_QUICK_STARTED=1
agsbx_refresh_quick
[ "$(cat "$TEST_ROOT/rendered")" = rendered ] || fail 'new quick session not republished'
echo 'PASS boot hooks for both init styles, credential cleanup, selective quick refresh'

(
 # Both explicit res and automatic start render at most once; explicit res waits for the new domain.
 : > "$TEST_ROOT/domain-checks"
 : > "$TEST_ROOT/res-rendered"
 agsbx_quick_domain(){
   printf '.\n' >> "$TEST_ROOT/domain-checks"
   [ "$(wc -l < "$TEST_ROOT/domain-checks")" -lt 3 ] || echo next-session.trycloudflare.com
 }
 cip(){
   [ "$(wc -l < "$TEST_ROOT/domain-checks")" -ge 3 ] || fail 'rendered before domain ready'
   printf 'once\n' >> "$TEST_ROOT/res-rendered"
 }
 AGSBX_QUICK_STARTED=1
 agsbx_refresh_quick display
 [ "$(wc -l < "$TEST_ROOT/res-rendered")" = 1 ] || fail 'res rendered twice'
)
(
 agsbx_runtime(){ printf '%s\n' "$*" >> "$TEST_ROOT/restored"; }
 start_subscription_httpd(){ echo HTTP_STARTED >> "$TEST_ROOT/restored"; }
 agsbx_restore start
 grep -q '^xray start$' "$TEST_ROOT/restored"
 grep -q '^sing-box start$' "$TEST_ROOT/restored"
 grep -q '^argo start$' "$TEST_ROOT/restored"
 grep -q '^HTTP_STARTED$' "$TEST_ROOT/restored"
)
echo 'PASS res waits before one render; shared restore starts HTTP'
if declare -F agsbx_update_core >/dev/null; then
 (
  AGSBX_TEST_EUID=1000
  printf 'private-test-token-not-real\n' > "$AGSBX_TEST_HOME/agsbx/sbargotoken.log"
  printf '#!/bin/sh\necho --token-file\n# old-good\n' > "$AGSBX_TEST_HOME/agsbx/cloudflared"
  chmod 700 "$AGSBX_TEST_HOME/agsbx/cloudflared"
  cp "$AGSBX_TEST_HOME/agsbx/cloudflared" "$TEST_ROOT/old-cloudflared"
  touch "$TEST_ROOT/state/cloudflared"
  agsbx_download_core(){ printf '#!/bin/sh\necho --token-file\n# bad-new\n' > "$2"; chmod 700 "$2"; }
  nohup(){
   grep -q '# bad-new' "$1" && return 1
   touch "$TEST_ROOT/state/${1##*/}"
  }
  ! agsbx_update_core cloudflared argo || fail 'failed cloudflared update accepted'
  cmp "$AGSBX_TEST_HOME/agsbx/cloudflared" "$TEST_ROOT/old-cloudflared"
  [ -f "$TEST_ROOT/state/cloudflared" ] || fail 'old tunnel not restarted after rollback'
 )
 echo 'PASS cloudflared update failure restores binary and restarts old tunnel'
fi
# Firewall stubs retain foreign NAT rules and record only the owned chain and exact jump.
AGSBX_TEST_EUID=0
nat_stub(){
 local tool=$1; shift
 printf '%s %s\n' "$tool" "$*" >> "$TEST_ROOT/nat-actions"
 local verb=$3 chain=$4
 case "$verb:$chain" in
 -N:ARGOSBX_HY2) touch "$TEST_ROOT/$tool-chain";;
 -S:ARGOSBX_HY2) [ -f "$TEST_ROOT/$tool-chain" ];;
 -C:PREROUTING) [ -f "$TEST_ROOT/$tool-jump" ];;
 -A:PREROUTING) touch "$TEST_ROOT/$tool-jump";;
 -D:PREROUTING) rm -f "$TEST_ROOT/$tool-jump";;
 -X:ARGOSBX_HY2) rm -f "$TEST_ROOT/$tool-chain";;
 -F:ARGOSBX_HY2|-A:ARGOSBX_HY2) :;;
 *) fail "unscoped NAT command: $tool $*";; esac
}
iptables(){ nat_stub iptables "$@"; }
ip6tables(){ nat_stub ip6tables "$@"; }
netfilter-persistent(){ :; }
: > "$TEST_ROOT/nat-actions"
! agsbx_hy2_nat install 443 '10000:9999' || fail 'invalid range accepted'
[ ! -s "$TEST_ROOT/nat-actions" ] || fail 'invalid ranges changed NAT'
agsbx_hy2_nat install 443 '10000:20000 20500'
[ -f "$TEST_ROOT/iptables-jump" ] && [ -f "$TEST_ROOT/ip6tables-jump" ]
agsbx_hy2_nat remove
[ ! -f "$TEST_ROOT/iptables-jump" ] && [ ! -f "$TEST_ROOT/ip6tables-jump" ]
assert_no '-F PREROUTING' "$TEST_ROOT/nat-actions"
echo 'PASS isolated HY2 rules, valid range guard, owned jump cleanup'
'''
(root/'tests.sh').write_text(tests)
result=subprocess.run(['bash',str(root/'tests.sh')],env={**os.environ,'TEST_ROOT':str(root)},text=True,capture_output=True)
print(result.stdout, end='');print(result.stderr,end='')
if result.returncode: raise SystemExit(result.returncode)
# Extract main script header and dispatch while substituting every command that can mutate host state.
# This catches regressions where stopped installations enter package install or node generation.
head=src[:src.index('v4v6(){')]
start=src.index('if [ "$1" = ', src.index('arrestart(){'))
end=src.index('\nif [ ! -s "$HOME/agsbx/sb.json" ] && [ ! -s "$HOME/agsbx/xr.json" ]; then', start)
dispatch=src[start:end]+'\necho UNEXPECTED_INSTALL; exit 99\n'
# Do not include the installation body: reaching it must fail the test.
stubs='''
agsbx_runtime(){ printf 'RUNTIME %s\\n' "$*"; }
agsbx_restore(){ printf 'RESTORE %s\\n' "$*"; }
stop_subscription_httpd(){ echo STOP_HTTPD; }
cip(){ echo DISPLAY; }
apt(){ echo UNEXPECTED_APT; return 99; }
apk(){ echo UNEXPECTED_APK; return 99; }
'''
# Header helper definitions precede overrides; dependency commands are redirected through PATH.
fakebin=root/'fakebin';fakebin.mkdir()
for name in ('apt','apk','debconf-set-selections'):
 p=fakebin/name;p.write_text('#!/bin/sh\necho UNEXPECTED_PACKAGE >&2\nexit 99\n');p.chmod(0o755)
script=(head+stubs+dispatch).replace('$HOME','$AGSBX_TEST_HOME').replace('$EUID','$AGSBX_TEST_EUID')
(root/'dispatch.sh').write_text(script)
for command in ('stop','start','res','start'):
 r=subprocess.run(['bash',str(root/'dispatch.sh'),command],env={**os.environ,'AGSBX_TEST_HOME':str(root/'home'),'AGSBX_TEST_EUID':'0','PATH':str(fakebin)+':'+os.environ['PATH']},text=True,capture_output=True)
 if r.returncode or 'UNEXPECTED_' in r.stdout+r.stderr:
  print(command,r.returncode,r.stdout,r.stderr);raise SystemExit(1)
 if command=='start' and (root/'home/agsbx/stopped').exists() and 'RESTORE ' in r.stdout: raise SystemExit('stop marker ignored')
 if command=='res' and 'RESTORE restart' not in r.stdout: raise SystemExit('stopped res failed')
 if command=='stop' and not (root/'home/agsbx/stopped').exists(): raise SystemExit('stop marker missing')
print('PASS stopped installation dispatch: stop/res/start do not install or reset')
