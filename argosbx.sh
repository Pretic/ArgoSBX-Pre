#!/bin/bash
export LANG=en_US.UTF-8
umask 077
mkdir -p "$HOME/agsbx"
chmod 700 "$HOME/agsbx" || exit 1
url='https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh'
case "${*##* }" in list|del|upx|ups|upa|res|start|stop|update|sub) ;; *)
cmd=""
for v in agqc sub subid subpt suburl snpt uuid vlpt vmpt vwpt hypt tupt xhpt vxpt anpt arpt sspt sopt nvpt xupt xcpt reym cdnym argo agn agk warp warpfile dns64 name oap cfip alns hyjpt; do
if [ -n "${!v+x}" ]; then
printf -v quoted_value '%q' "${!v}"
cmd+="$v=$quoted_value "
fi
done
main="bash <(curl -fLsS $url)"
cmd+="$main"
for arg in "$@"; do printf -v quoted_value '%q' "$arg"; cmd+=" $quoted_value"; done
[ "$cmd" != "$main" ] && echo "$cmd" > "$HOME/agsbx/sh.txt"
;; esac
[ -z "${vlpt+x}" ] || vlp=yes
[ -z "${vmpt+x}" ] || { vmp=yes; vmag=yes; }
[ -z "${vwpt+x}" ] || { vwp=yes; vmag=yes; }
[ -z "${hypt+x}" ] || hyp=yes
[ -z "${tupt+x}" ] || tup=yes
[ -z "${xhpt+x}" ] || xhp=yes
[ -z "${vxpt+x}" ] || { vxp=yes; vmag=yes; }
[ -z "${anpt+x}" ] || anp=yes
[ -z "${sspt+x}" ] || ssp=yes
[ -z "${arpt+x}" ] || arp=yes
[ -z "${sopt+x}" ] || sop=yes
[ -z "${warp+x}" ] || wap=yes
[ -z "${nvpt+x}" ] || nvp=yes
[ -z "${xupt+x}" ] || xup=yes
[ -z "${xcpt+x}" ] || xcp=yes
[ -z "${snpt+x}" ] || snp=yes
if [ "${1:-}" = rep ]; then
[ "$snp" = yes ] || [ "$xcp" = yes ] || [ "$xup" = yes ] || [ "$nvp" = yes ] || [ "$vwp" = yes ] || [ "$sop" = yes ] || [ "$vxp" = yes ] || [ "$ssp" = yes ] || [ "$vlp" = yes ] || [ "$vmp" = yes ] || [ "$hyp" = yes ] || [ "$tup" = yes ] || [ "$xhp" = yes ] || [ "$anp" = yes ] || [ "$arp" = yes ] || { echo "提示：rep重置协议时，请在脚本前至少设置一个协议变量哦，再见！💣"; exit; }
elif [ ! -s "$HOME/agsbx/sb.json" ] && [ ! -s "$HOME/agsbx/xr.json" ]; then
case "${1:-}" in del|stop) ;; list|res|start|upx|ups|upa|update|sub) echo "未找到已安装的节点配置。"; exit 1 ;; *)
[ "$snp" = yes ] || [ "$xcp" = yes ] || [ "$xup" = yes ] || [ "$nvp" = yes ] || [ "$vwp" = yes ] || [ "$sop" = yes ] || [ "$vxp" = yes ] || [ "$ssp" = yes ] || [ "$vlp" = yes ] || [ "$vmp" = yes ] || [ "$hyp" = yes ] || [ "$tup" = yes ] || [ "$xhp" = yes ] || [ "$anp" = yes ] || [ "$arp" = yes ] || { echo "提示：未安装argosbx脚本，请在脚本前至少设置一个协议变量哦，再见！💣"; exit 1; }
;; esac
fi
export uuid=${uuid:-''}
export port_vl_re=${vlpt:-''}
export port_vm_ws=${vmpt:-''}
export port_vw=${vwpt:-''}
export port_hy2=${hypt:-''}
export port_tu=${tupt:-''}
export port_xh=${xhpt:-''}
export port_vx=${vxpt:-''}
export port_an=${anpt:-''}
export port_ar=${arpt:-''}
export port_ss=${sspt:-''}
export port_so=${sopt:-''}
export port_nv=${nvpt:-''}
export port_xu=${xupt:-''}
export port_xc=${xcpt:-''}
export port_sn=${snpt:-''}
export ym_vl_re=${reym:-''}
export cdnym=${cdnym:-''}
export argo=${argo:-''}
export ARGO_DOMAIN=${agn:-''}
export ARGO_AUTH=${agk:-''}
export agqc=${agqc:-''}
export ippz=${ippz:-''}
export warp=${warp:-''}
export name=${name:-''}
export oap=${oap:-''}
export -n ARGO_AUTH agk
v46url="https://icanhazip.com"
agsbxurl="$url"
ensure_local_certificate(){
local cert_tmp
if [ ! -s "$HOME/agsbx/private.key" ] || ! openssl x509 -in "$HOME/agsbx/cert.crt" -noout -checkend 0 >/dev/null 2>&1; then
command -v openssl >/dev/null 2>&1 || { echo "生成 TLS 证书需要 openssl" >&2; return 1; }
cert_tmp=$(mktemp -d "$HOME/agsbx/.certificate.XXXXXX") || return 1
if ! openssl ecparam -genkey -name prime256v1 -out "$cert_tmp/private.key" 2>/dev/null ||
   ! openssl req -new -x509 -days 36500 -key "$cert_tmp/private.key" -out "$cert_tmp/cert.crt" -subj /CN=www.bing.com -addext subjectAltName=DNS:www.bing.com 2>/dev/null; then
rm -rf "$cert_tmp"; echo "本机证书生成失败" >&2; return 1
fi
chmod 600 "$cert_tmp/private.key" "$cert_tmp/cert.crt"
mv "$cert_tmp/private.key" "$HOME/agsbx/private.key" && mv "$cert_tmp/cert.crt" "$HOME/agsbx/cert.crt" || { rm -rf "$cert_tmp"; return 1; }
rm -rf "$cert_tmp"
fi
openssl x509 -in "$HOME/agsbx/cert.crt" -outform DER | sha256sum | awk '{print $1}' > "$HOME/agsbx/SHA256.txt"
}
set_client_tls_pins(){
sb_tls_pin=; clash_tls_pin=
[ "$msins" = true ] || return 0
local cert_sha spki_sha
cert_sha=$(openssl x509 -in "$HOME/agsbx/cert.crt" -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2 | tr -d ':' | tr 'A-F' 'a-f')
spki_sha=$(set -o pipefail; openssl x509 -in "$HOME/agsbx/cert.crt" -pubkey -noout 2>/dev/null | openssl pkey -pubin -outform DER 2>/dev/null | openssl dgst -sha256 -binary | openssl enc -base64 -A) || return 1
[[ "$cert_sha" =~ ^[a-f0-9]{64}$ && "$spki_sha" =~ ^[A-Za-z0-9+/]{43}=$ ]] || { echo "无法读取本机证书指纹" >&2; return 1; }
sb_tls_pin="\"certificate_public_key_sha256\": [\"$spki_sha\"],"
clash_tls_pin="  fingerprint: $cert_sha"
printf '%s\n' "$cert_sha" > "$HOME/agsbx/SHA256.txt"
}
install_manager(){
local manager_tmp source_file=${BASH_SOURCE[0]}
mkdir -p "$HOME/bin" || return 1
manager_tmp=$(mktemp "$HOME/bin/.agsbx.XXXXXX") || return 1
if [ "$1" != update ] && [ -f "$source_file" ] && [[ "$source_file" != /dev/fd/* && "$source_file" != /proc/* ]]; then
cp "$source_file" "$manager_tmp" || { rm -f "$manager_tmp"; return 1; }
elif ! { command -v curl >/dev/null 2>&1 && curl -fLsS --connect-timeout 10 --max-time 60 "$agsbxurl" -o "$manager_tmp"; } &&
     ! { command -v wget >/dev/null 2>&1 && timeout 60 wget -q -T 20 -O "$manager_tmp" "$agsbxurl"; }; then
rm -f "$manager_tmp"; echo "管理脚本下载失败，原文件未改动" >&2; return 1
fi
if [ ! -s "$manager_tmp" ] || ! bash -n "$manager_tmp" || ! grep -q '^agsbx_download_core()' "$manager_tmp"; then
rm -f "$manager_tmp"; echo "管理脚本不完整，原文件未改动" >&2; return 1
fi
chmod 700 "$manager_tmp" && mv -f "$manager_tmp" "$HOME/bin/agsbx"
}
valid_subscription_token(){ [[ "$1" =~ ^[a-zA-Z0-9._-]+$ && "$1" != . && "$1" != .. ]]; }
valid_subscription_url(){
[ -z "$1" ] || [[ "$1" =~ ^https://(\[[0-9a-fA-F:]+\]|[a-zA-Z0-9.-]+)(:[0-9]{1,5})?/?$ ]]
}
validate_subscription_input(){
if [ -n "${subid:-}" ] && ! valid_subscription_token "$subid"; then
echo "subid 请使用字母、数字、点、下划线或短横线，不能是 . 或 .." >&2; return 1
fi
if [ -n "${subpt:-}" ] && { [[ ! "$subpt" =~ ^[0-9]{1,5}$ ]] || (( 10#$subpt < 1 || 10#$subpt > 65535 )); }; then
echo "subpt 请填写 1–65535 的端口" >&2; return 1
fi
valid_subscription_url "${suburl:-}" || { echo "suburl 请填写 https://订阅域名，可带端口" >&2; return 1; }
}
subscription_pid_matches(){
local pid=$1 arg previous= have_httpd= have_root=
[[ "$pid" =~ ^[0-9]+$ ]] && [ -r "/proc/$pid/cmdline" ] || return 1
while IFS= read -r -d '' arg; do
[ "$arg" != httpd ] || have_httpd=yes
[ "$previous" != -h ] || [ "$arg" != "$HOME/websbx" ] || have_root=yes
previous=$arg
done < "/proc/$pid/cmdline"
[ "$have_httpd:$have_root" = yes:yes ]
}
stop_subscription_httpd(){
local proc pid
for proc in /proc/[0-9]*/cmdline; do
pid=${proc%/cmdline}; pid=${pid##*/}
subscription_pid_matches "$pid" && kill "$pid" 2>/dev/null
done
rm -f "$HOME/agsbx/httpd.pid"
}
start_subscription_httpd(){
local port token base_url bind httpd= candidate pid
[ -s "$HOME/agsbx/subport.log" ] || return 0
port=$(cat "$HOME/agsbx/subport.log"); token=$(cat "$HOME/agsbx/subtoken.log" 2>/dev/null)
base_url=$(cat "$HOME/agsbx/suburl.log" 2>/dev/null)
[[ "$port" =~ ^[0-9]{1,5}$ ]] && (( 10#$port > 0 && 10#$port <= 65535 )) &&
valid_subscription_token "$token" && valid_subscription_url "$base_url" || { echo "订阅设置无效，请用 agsbx sub 重新设置" >&2; return 1; }
pid=$(cat "$HOME/agsbx/httpd.pid" 2>/dev/null)
subscription_pid_matches "$pid" && return 0
for candidate in busybox-extras busybox; do
if command -v "$candidate" >/dev/null 2>&1 && "$candidate" --list 2>/dev/null | grep -qx httpd; then httpd=$candidate; break; fi
done
[ -n "$httpd" ] || { echo "需要 BusyBox 的 httpd（Debian/Ubuntu: busybox；Alpine: busybox-extras）" >&2; return 1; }
mkdir -p "$HOME/websbx/$token" || return 1
ln -sf "$HOME/agsbx/clmi.yaml" "$HOME/websbx/$token/clmi.yaml"
ln -sf "$HOME/agsbx/sbox.json" "$HOME/websbx/$token/sbox.json"
ln -sf "$HOME/agsbx/jhsub.txt" "$HOME/websbx/$token/jhsub.txt"
bind=$port; [ -z "$base_url" ] || bind="127.0.0.1:$port"
stop_subscription_httpd
nohup "$httpd" httpd -f -p "$bind" -h "$HOME/websbx" > "$HOME/agsbx/httpd.log" 2>&1 < /dev/null &
pid=$!; printf '%s\n' "$pid" > "$HOME/agsbx/httpd.pid"
sleep 0.2
subscription_pid_matches "$pid" || { echo "订阅服务启动失败，请查看 $HOME/agsbx/httpd.log" >&2; return 1; }
}
configure_subscription(){
local old_token old_port old_url token port base_url created_token_dir=no
validate_subscription_input || return 1
old_token=$(cat "$HOME/agsbx/subtoken.log" 2>/dev/null)
old_port=$(cat "$HOME/agsbx/subport.log" 2>/dev/null)
old_url=$(cat "$HOME/agsbx/suburl.log" 2>/dev/null)
token=${subid:-$old_token}; port=${subpt:-$old_port}; base_url=${suburl-$old_url}
if ! valid_subscription_token "$token"; then
token=$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')
valid_subscription_token "$token" || return 1
fi
[ -n "$port" ] || port=$(shuf -i 10000-65535 -n 1)
if [ "$token" != "$old_token" ] && [ ! -e "$HOME/websbx/$token" ] && [ ! -L "$HOME/websbx/$token" ]; then created_token_dir=yes; fi
stop_subscription_httpd
printf '%s\n' "$token" > "$HOME/agsbx/subtoken.log"
printf '%s\n' "$port" > "$HOME/agsbx/subport.log"
printf '%s\n' "${base_url%/}" > "$HOME/agsbx/suburl.log"
if ! start_subscription_httpd; then
[ "$created_token_dir" != yes ] || rm -rf -- "$HOME/websbx/$token"
printf '%s\n' "$old_token" > "$HOME/agsbx/subtoken.log"
printf '%s\n' "$old_port" > "$HOME/agsbx/subport.log"
printf '%s\n' "$old_url" > "$HOME/agsbx/suburl.log"
[ -z "$old_port" ] || start_subscription_httpd
return 1
fi
if [ "$old_token" != "$token" ] && valid_subscription_token "$old_token"; then rm -rf -- "$HOME/websbx/$old_token"; fi
[ -z "$base_url" ] || echo "请将 Cloudflare 隧道的订阅域名指向 http://127.0.0.1:$port"
if declare -F agsbx_persistence >/dev/null; then agsbx_persistence install || { echo "订阅已运行，但开机恢复设置未保存" >&2; return 1; }; fi
echo "订阅入口已更新"
}
agsbx_dns64_servers(){
printf '%s\n' "$1" | awk '
function ipv4(s, a,n,i) {
  n=split(s,a,"."); if(n!=4) return 0
  for(i=1;i<=4;i++) if(a[i]!~/^[0-9]+$/ || length(a[i])>3 || a[i]+0>255 || (length(a[i])>1 && substr(a[i],1,1)=="0")) return 0
  return 1
}
function valid(s, a,n,i,count,compressed,t,last) {
  if(index(s,":")==0) return ipv4(s)
  if(index(s,".")>0) {
    last=s; sub(/^.*:/,"",last); if(!ipv4(last)) return 0
    sub(/[0-9.]+$/,"0:0",s)
  }
  if(s!~/^[0-9a-fA-F:]+$/ || index(s,":::")>0) return 0
  if((substr(s,1,1)==":" && substr(s,1,2)!="::") || (substr(s,length(s),1)==":" && substr(s,length(s)-1)!="::")) return 0
  t=s; compressed=gsub(/::/,"@",t); if(compressed>1) return 0
  n=split(s,a,":"); count=0
  for(i=1;i<=n;i++) if(a[i]!="") { if(length(a[i])>4) return 0; count++ }
  return compressed ? count<8 : count==8
}
{ for(i=1;i<=NF;i++) { if(!valid($i)) exit 1; print "nameserver " $i; total++ } }
END { if(total==0) exit 1 }'
}
agsbx_configure_dns64(){
(
[ -n "${dns64:-}" ] || exit 0
[ "$(id -u)" = 0 ] || { echo "dns64需要root权限；系统DNS未修改，安装已停止。" >&2; exit 1; }
resolv=/etc/resolv.conf
backup="$HOME/.argosbx-resolv.conf.backup"
[ -f "$resolv" ] && [ -w "$resolv" ] || { echo "无法写入$resolv；系统DNS未修改，安装已停止。" >&2; exit 1; }
temporary=$(mktemp -d "$HOME/.argosbx-dns64.XXXXXX") || exit 1
changed=0
dns64_cleanup(){
  status=$?
  if [ "$changed" = 1 ]; then
    if cat "$temporary/original" > "$resolv"; then
      echo "DNS64验证或写入失败，已恢复本次操作前的系统DNS。" >&2
    else
      echo "DNS恢复失败，请用$temporary/original原地恢复$resolv；安装已停止。" >&2
      return 1
    fi
  fi
  rm -rf "$temporary"
  return "$status"
}
trap dns64_cleanup EXIT
trap 'exit 1' HUP INT TERM
servers=$dns64
[ "$servers" != 1 ] || servers='2a00:1098:2b::1 2a00:1098:2c::1'
agsbx_dns64_servers "$servers" > "$temporary/candidate" || { echo "dns64只能填写1或以空格分隔的IPv4/IPv6 DNS地址；系统DNS未修改。" >&2; exit 1; }
cat "$resolv" > "$temporary/original" || exit 1
chmod 600 "$temporary/original" || exit 1
awk '!/^[[:space:]]*nameserver[[:space:]]/' "$temporary/original" >> "$temporary/candidate" || exit 1
if [ -e "$backup" ] || [ -L "$backup" ]; then
  [ -f "$backup" ] && [ ! -L "$backup" ] || { echo "DNS备份路径不是普通文件：$backup" >&2; exit 1; }
else
  ln "$temporary/original" "$backup" || exit 1
fi
chmod 600 "$backup" || exit 1
changed=1
cat "$temporary/candidate" > "$resolv" || exit 1
probe_url='https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/README.md'
if command -v curl >/dev/null 2>&1; then
  curl -6 -fsSL --noproxy '*' --connect-timeout 5 --max-time 15 -o /dev/null "$probe_url" || exit 1
elif command -v wget >/dev/null 2>&1 && command -v timeout >/dev/null 2>&1; then
  https_proxy= http_proxy= all_proxy= HTTPS_PROXY= HTTP_PROXY= ALL_PROXY= no_proxy='*' NO_PROXY='*' timeout 20 wget -q -T 15 -O /dev/null "$probe_url" || exit 1
else
  echo "验证DNS64需要curl或wget与timeout，安装已停止。" >&2
  exit 1
fi
changed=0
echo "DNS64已启用并通过HTTPS下载验证；原始DNS备份：$backup"
)
}
showmode(){
[ -s "$HOME/agsbx/sh.txt" ] && echo "安装命令保存在 $HOME/agsbx/sh.txt"
echo "ArgoSBX-Pre 命令生成器：https://pretic.github.io/ArgoSBX-Pre/"
echo "主脚本：bash <(curl -fLsS https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)"
echo "显示节点信息命令：agsbx list 【或者】 主脚本 list"
echo "重置变量组命令：自定义各种协议变量组 agsbx rep 【或者】 自定义各种协议变量组 主脚本 rep"
echo "更新管理脚本：agsbx update"
echo "调整订阅入口：suburl=https://订阅域名 subpt=18080 agsbx sub"
echo "更新Xray或Singbox或者CF隧道的内核命令：agsbx upx或ups或upa 【或者】 主脚本 upx或ups或upa"
echo "重启脚本命令：agsbx res 【或者】 主脚本 res"
echo "停止脚本命令：agsbx stop（保留配置，使用 agsbx res 恢复）"
echo "卸载脚本命令：agsbx del 【或者】 主脚本 del"
echo "双栈VPS显示IPv4/IPv6节点配置命令：ippz=4或6 agsbx list 【或者】 ippz=4或6 主脚本 list"
echo "申请本地IP域名证书脚本：bash <(curl -Ls https://raw.githubusercontent.com/yonggekkk/acme-yg/main/acme.sh)"
echo "---------------------------------------------------------"
echo
}
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
echo "甬哥Github项目 ：github.com/yonggekkk"
echo "甬哥Blogger博客 ：ygkkk.blogspot.com"
echo "甬哥YouTube频道 ：www.youtube.com/@ygkkk"
echo "ArgoSBX-Pre · 轻量节点脚本"
echo "项目：github.com/Pretic/ArgoSBX-Pre"
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
hostname=$(uname -a | awk '{print $2}')
op=$(cat /etc/redhat-release 2>/dev/null || cat /etc/os-release 2>/dev/null | grep -i pretty_name | cut -d \" -f2)
[ -z "$(systemd-detect-virt 2>/dev/null)" ] && vi=$(virt-what 2>/dev/null) || vi=$(systemd-detect-virt 2>/dev/null)
case $(uname -m) in
arm64|aarch64) cpu=arm64;;
amd64|x86_64) cpu=amd64;;
*) echo "目前脚本不支持$(uname -m)架构" && exit
esac
case "${1:-}" in
list|del|upx|ups|upa|res|start|stop|update|sub) ;;
*) agsbx_configure_dns64 || exit 1 ;;
esac
if [ "$EUID" -eq 0 ] && { [ "${1:-}" = rep ] || { [ ! -s "$HOME/agsbx/sb.json" ] && [ ! -s "$HOME/agsbx/xr.json" ]; }; }; then
case "${1:-}" in del|list|res|start|stop|upx|ups|upa|update|sub) ;; *)
if [ ! -f "$HOME/agsbx/.deps" ]; then
echo "执行必要的脚本依赖中，请稍等10秒……"
if command -v apk >/dev/null 2>&1; then
apk update >/dev/null 2>&1 && apk add --no-cache bash busybox-extras gcompat libc6-compat iptables openssl >/dev/null 2>&1 || exit 1
elif command -v apt >/dev/null 2>&1; then
export DEBIAN_FRONTEND=noninteractive
printf 'iptables-persistent iptables-persistent/autosave_v4 boolean true\niptables-persistent iptables-persistent/autosave_v6 boolean true\n' | debconf-set-selections
apt update >/dev/null 2>&1 && apt install -y busybox coreutils util-linux iptables iptables-persistent cron openssl >/dev/null 2>&1 || exit 1
fi
touch "$HOME/agsbx/.deps"
fi
;; esac
fi
# Match only this installation's executables, including an atomically replaced binary.
agsbx_pids(){
local binary=$1 p target directory
case "$binary" in xray|sing-box|cloudflared) ;; *) return 1 ;; esac
directory=$(cd "$HOME/agsbx" 2>/dev/null && pwd -P) || return 0
for p in "${2:-/proc}"/[0-9]*; do
[ -L "$p/exe" ] || continue
target=$(readlink "$p/exe" 2>/dev/null) || continue
case "$target" in "$directory/$binary"|"$directory/$binary (deleted)") printf '%s\n' "${p##*/}" ;; esac
done
}
agsbx_core_running(){ [ -n "$(agsbx_pids xray; agsbx_pids sing-box)" ]; }
agsbx_manager(){
if [ "$EUID" -eq 0 ] && pidof systemd >/dev/null 2>&1; then echo systemd
elif [ "$EUID" -eq 0 ] && command -v rc-service >/dev/null 2>&1; then echo openrc
else echo none; fi
}
agsbx_service_owned(){
local file=$1 binary=$2 line value
[ -f "$file" ] && [ ! -L "$file" ] || return 1
while IFS= read -r line; do
case "$line" in ExecStart=*|command=*) value=${line#*=} ;; *) continue ;; esac
case "$value" in "$HOME/agsbx/$binary"|"$HOME/agsbx/$binary "*|\""$HOME/agsbx/$binary"\"|\""$HOME/agsbx/$binary"\"\ *|\'"$HOME/agsbx/$binary"\') return 0 ;; esac
[ "$binary" != cloudflared ] || [ "$line" != 'command="'"$HOME/agsbx/cloudflared tunnel"'"' ] || return 0
done < "$file"
return 1
}
agsbx_stop_process(){
local binary=$1 pid n attempts=25
[ "$binary" != cloudflared ] || attempts=175
for pid in $(agsbx_pids "$binary"); do kill -TERM "$pid" 2>/dev/null || [ ! -e "/proc/$pid" ] || return 1; done
for ((n=0; n<attempts; n++)); do
[ -z "$(agsbx_pids "$binary")" ] && return 0
sleep 0.2
done
echo "$binary 未能正常停止，请检查进程后再重试。" >&2
return 1
}
agsbx_shell_quote(){ printf "'%s'" "${1//\'/\'\\\'\'}"; }
agsbx_runtime(){
local name=$1 action=$2 binary config legacy manager unit file oldfile proto port arg quoted args_text
local -a args
case "$name" in
xray) binary=xray; config=xr.json; legacy=xr; args=(run -c "$HOME/agsbx/xr.json") ;;
sing-box) binary=sing-box; config=sb.json; legacy=sb; args=(run -c "$HOME/agsbx/sb.json") ;;
argo) binary=cloudflared; config=argoport.log; legacy=argo
proto=$(cat "$HOME/agsbx/cftupr.log" 2>/dev/null); case "$proto" in http2|quic|auto) ;; *) proto=http2 ;; esac
args=(tunnel --no-autoupdate --edge-ip-version auto --protocol "$proto")
if [ -s "$HOME/agsbx/sbargotoken.log" ]; then
chmod 600 "$HOME/agsbx/sbargotoken.log" || return 1
args+=(run --token-file "$HOME/agsbx/sbargotoken.log")
else
port=$(cat "$HOME/agsbx/argoport.log" 2>/dev/null)
case "$action" in start|restart) [[ "$port" =~ ^[0-9]{1,5}$ ]] && ((10#$port > 0 && 10#$port < 65536)) || return 1 ;; esac
args+=(--logfile "$HOME/agsbx/argo.log" --url "http://localhost:$port")
fi ;;
*) return 1 ;;
esac
case "$action" in start|restart)
[ -x "$HOME/agsbx/$binary" ] && [ -s "$HOME/agsbx/$config" ] || return 1
if [ "$name" = argo ] && [ -s "$HOME/agsbx/sbargotoken.log" ]; then
"$HOME/agsbx/cloudflared" tunnel run --help 2>/dev/null | grep -q -- --token-file || { echo "固定隧道需要 cloudflared 2025.4.0 或更新版本，请先运行 agsbx upa。" >&2; return 1; }
fi ;;
stop|remove) ;; *) return 1 ;; esac
manager=$(agsbx_manager); unit="argosbx-$name"
if [ "$manager" = systemd ]; then file="/etc/systemd/system/$unit.service"; oldfile="/etc/systemd/system/$legacy.service"
elif [ "$manager" = openrc ]; then file="/etc/init.d/$unit"; case "$name" in xray|sing-box) legacy=$name ;; esac; oldfile="/etc/init.d/$legacy"
fi
if [ "$manager" != none ]; then
if { [ -e "$file" ] || [ -L "$file" ]; } && ! agsbx_service_owned "$file" "$binary"; then echo "保留非本脚本服务：$file" >&2; return 1; fi
if agsbx_service_owned "$oldfile" "$binary"; then
if [ "$manager" = systemd ]; then systemctl stop "$legacy" && systemctl disable "$legacy" || return 1
else rc-service "$legacy" stop || return 1; rc-update del "$legacy" default >/dev/null 2>&1; fi
rm -f "$oldfile" || return 1
[ "$manager" != systemd ] || systemctl daemon-reload || return 1
fi
if [ -f "$file" ] && [ "$action" != start ]; then
if [ "$manager" = systemd ]; then systemctl stop "$unit" || return 1
else rc-service "$unit" stop || return 1; fi
fi
fi
if [ "$action" != start ]; then agsbx_stop_process "$binary" || return 1; fi
case "$action" in
remove)
if [ "$manager" = systemd ] && [ -f "$file" ]; then systemctl disable "$unit" >/dev/null 2>&1; rm -f "$file"; systemctl daemon-reload
elif [ "$manager" = openrc ] && [ -f "$file" ]; then rc-update del "$unit" default >/dev/null 2>&1; rm -f "$file"; fi
return 0 ;;
stop) return 0 ;;
esac
# Quick tunnels are restored by the one-shot boot hook so their new hostname is republished.
if [ "$name" = argo ] && [ ! -s "$HOME/agsbx/sbargotoken.log" ]; then
[ "$manager" = none ] || [ ! -f "$file" ] || agsbx_runtime argo remove || return 1
manager=none
fi
if [ -n "$(agsbx_pids "$binary")" ]; then
[ "$manager" != none ] || return 0
if [ -f "$file" ]; then
if [ "$manager" = systemd ]; then systemctl is-active --quiet "$unit" && return 0
else rc-service "$unit" status >/dev/null 2>&1 && return 0; fi
fi
agsbx_stop_process "$binary" || return 1
fi
[ "$name" != argo ] || [ -s "$HOME/agsbx/sbargotoken.log" ] || : > "$HOME/agsbx/argo.log"
if [ "$manager" = systemd ]; then
{
printf '[Unit]\nDescription=Argosbx %s\nAfter=network.target\nConditionPathExists=!%s/agsbx/stopped\n[Service]\nType=simple\nNoNewPrivileges=yes\nExecStart=' "$name" "$HOME"
for arg in "$HOME/agsbx/$binary" "${args[@]}"; do
arg=${arg//\\/\\\\}; arg=${arg//\"/\\\"}; arg=${arg//%/%%}; arg=${arg//\$/\$\$}; printf '"%s" ' "$arg"
done
printf '\nRestart=on-failure\nRestartSec=5s\n[Install]\nWantedBy=multi-user.target\n'
} > "$file" || return 1
chmod 644 "$file"
systemctl daemon-reload && systemctl enable "$unit" && systemctl start "$unit" || return 1
elif [ "$manager" = openrc ]; then
args_text=""; for arg in "${args[@]}"; do quoted=$(agsbx_shell_quote "$arg"); args_text+="$quoted "; done
{
printf '#!/sbin/openrc-run\ndescription="Argosbx %s"\ncommand=' "$name"; agsbx_shell_quote "$HOME/agsbx/$binary"
printf '\ncommand_args='; agsbx_shell_quote "$args_text"
printf '\ncommand_background=yes\npidfile="/run/%s.pid"\nstart_pre() { [ ! -e ' "$unit"; agsbx_shell_quote "$HOME/agsbx/stopped"
printf ' ]; }\ndepend() { need net; }\n'
} > "$file" || return 1
chmod 755 "$file"
rc-update add "$unit" default && rc-service "$unit" start || return 1
else
nohup "$HOME/agsbx/$binary" "${args[@]}" >/dev/null 2>&1 &
fi
sleep 1
[ -n "$(agsbx_pids "$binary")" ] || { echo "$name 启动失败，请检查配置或日志。" >&2; return 1; }
if [ "$manager" = systemd ]; then systemctl is-active --quiet "$unit" || return 1
elif [ "$manager" = openrc ]; then rc-service "$unit" status >/dev/null 2>&1 || return 1
fi
if [ "$name" = argo ] && [ ! -s "$HOME/agsbx/sbargotoken.log" ]; then AGSBX_QUICK_STARTED=1; fi
return 0
}
agsbx_quick_domain(){ grep -aoE 'https://[a-z0-9-]+\.trycloudflare\.com' "$HOME/agsbx/argo.log" 2>/dev/null | tail -n 1 | cut -d/ -f3; }
agsbx_refresh_quick(){
local n
if [ "${AGSBX_QUICK_STARTED:-0}" = 1 ]; then
for n in {1..15}; do
[ -z "$(agsbx_quick_domain)" ] || break
sleep 1
done
if [ -z "$(agsbx_quick_domain)" ]; then
echo "临时隧道域名尚未就绪，请稍后运行 agsbx list 刷新订阅。" >&2
[ "${1:-}" = display ] || return 0
fi
elif [ "${1:-}" != display ]; then return 0
fi
if [ "${1:-}" = display ]; then cip; else cip >/dev/null; fi
}
agsbx_restore(){
local action=$1 result=0
AGSBX_QUICK_STARTED=0
[ ! -s "$HOME/agsbx/xr.json" ] || agsbx_runtime xray "$action" || result=1
[ ! -s "$HOME/agsbx/sb.json" ] || agsbx_runtime sing-box "$action" || result=1
[ ! -s "$HOME/agsbx/argoport.log" ] || agsbx_runtime argo "$action" || result=1
if declare -F start_subscription_httpd >/dev/null; then start_subscription_httpd || result=1; fi
return "$result"
}
agsbx_cron(){
local action=$1 tmp line start_cmd
if ! command -v crontab >/dev/null 2>&1; then
[ "$action" != install ] || [ "$(agsbx_manager)" = openrc ] || { echo "crontab 不可用，无法设置开机恢复；仍可使用 agsbx res。" >&2; return 1; }
return 0
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/argosbx-cron.XXXXXX") || return 1
if ! crontab -l > "$tmp/old" 2> "$tmp/error"; then
if [ -s "$tmp/old" ] || ! grep -qiE 'no crontab|No such file or directory' "$tmp/error"; then cat "$tmp/error" >&2; rm -rf "$tmp"; return 1; fi
fi
: > "$tmp/new"
while IFS= read -r line || [ -n "$line" ]; do
case "$line" in *'# argosbx-autostart'*) continue ;;
'@reboot '*'$HOME/agsbx/sing-box run -c $HOME/agsbx/sb.json'*| '@reboot '*'$HOME/agsbx/xray run -c $HOME/agsbx/xr.json'*| '@reboot '*'$HOME/agsbx/cloudflared tunnel '*) continue ;;
'@reboot '*'busybox httpd -f -p $(cat $HOME/agsbx/subport.log'*' -h $HOME/websbx '*) continue ;; esac
printf '%s\n' "$line" >> "$tmp/new"
done < "$tmp/old"
if [ "$action" = install ] && [ "$(agsbx_manager)" != openrc ]; then
printf -v start_cmd '%q start' "$HOME/bin/agsbx"
start_cmd=${start_cmd//%/\\%}
printf '@reboot sleep 10 && %s >/dev/null 2>&1 # argosbx-autostart\n' "$start_cmd" >> "$tmp/new"
fi
crontab "$tmp/new"; local result=$?
rm -rf "$tmp"
return "$result"
}
agsbx_persistence(){
local action=$1 legacy=/etc/local.d/alpineargosbx.start legacy_sub=/etc/local.d/alpinesubsbx.start boot=/etc/local.d/argosbx.start line
[ -f "$HOME/.bashrc" ] || touch "$HOME/.bashrc"
sed -i '/# argosbx-autostart/d; /现在自动执行Argosbx脚本的节点恢复操作/d' "$HOME/.bashrc"
if [ "$action" = install ]; then
if [ "$(agsbx_manager)" = none ]; then printf '%q start >/dev/null 2>&1 & # argosbx-autostart\n' "$HOME/bin/agsbx" >> "$HOME/.bashrc"; fi
grep -qxF 'export PATH="$HOME/bin:$PATH"' "$HOME/.bashrc" || echo 'export PATH="$HOME/bin:$PATH"' >> "$HOME/.bashrc"
grep -qxF 'source ~/.bashrc' "$HOME/.bash_profile" 2>/dev/null || echo 'source ~/.bashrc' >> "$HOME/.bash_profile"
export PATH="$HOME/bin:$PATH"
fi
if [ "$EUID" -eq 0 ] && [ -f "$legacy" ] && [ ! -L "$legacy" ] && grep -qF "$HOME/agsbx/cloudflared tunnel" "$legacy"; then rm -f "$legacy"; fi
if [ "$EUID" -eq 0 ] && [ -f "$legacy_sub" ] && [ ! -L "$legacy_sub" ]; then
while IFS= read -r line; do
case "$line" in "busybox-extras httpd -f -p \$(cat $HOME/agsbx/subport.log"*" -h $HOME/websbx "*) rm -f "$legacy_sub"; break ;; esac
done < "$legacy_sub"
fi
if [ "$(agsbx_manager)" = openrc ]; then
if [ -L "$boot" ] || { [ -e "$boot" ] && ! grep -qF '# argosbx-autostart' "$boot"; }; then echo "保留非本脚本启动文件：$boot" >&2; return 1; fi
if [ "$action" = install ]; then
printf '#!/bin/bash\n# argosbx-autostart\nsleep 10\n%q start >/dev/null 2>&1\n' "$HOME/bin/agsbx" > "$boot" || return 1
chmod 755 "$boot" && rc-update add local default >/dev/null 2>&1 || return 1
else rm -f "$boot"; fi
fi
agsbx_cron "$action"
}
agsbx_hy2_nat(){
local action=$1 hyport=${2:-} ports=${3:-} tool port first last result=0
if [ "$EUID" -ne 0 ]; then [ "$action" = remove ]; return $?; fi
if [ "$action" = install ]; then
[[ "$hyport" =~ ^[0-9]{1,5}$ ]] && ((10#$hyport > 0 && 10#$hyport < 65536)) || return 1
for port in $ports; do
[[ "$port" =~ ^([0-9]{1,5})(:([0-9]{1,5}))?$ ]] || return 1
first=${BASH_REMATCH[1]}; last=${BASH_REMATCH[3]:-$first}
((10#$first > 0 && 10#$last < 65536 && 10#$first <= 10#$last)) || return 1
done
fi
for tool in iptables ip6tables; do
command -v "$tool" >/dev/null 2>&1 || continue
if [ "$action" = install ]; then
"$tool" -t nat -N ARGOSBX_HY2 2>/dev/null || "$tool" -t nat -S ARGOSBX_HY2 >/dev/null 2>&1 || { result=1; continue; }
"$tool" -t nat -F ARGOSBX_HY2 || { result=1; continue; }
for port in $ports; do "$tool" -t nat -A ARGOSBX_HY2 -p udp --dport "$port" -j DNAT --to-destination ":$hyport" || result=1; done
"$tool" -t nat -C PREROUTING -p udp -j ARGOSBX_HY2 2>/dev/null || "$tool" -t nat -A PREROUTING -p udp -j ARGOSBX_HY2 || result=1
else
while "$tool" -t nat -C PREROUTING -p udp -j ARGOSBX_HY2 2>/dev/null; do "$tool" -t nat -D PREROUTING -p udp -j ARGOSBX_HY2 || { result=1; break; }; done
if "$tool" -t nat -S ARGOSBX_HY2 >/dev/null 2>&1; then "$tool" -t nat -F ARGOSBX_HY2 && "$tool" -t nat -X ARGOSBX_HY2 || result=1; fi
fi
done
netfilter-persistent save >/dev/null 2>&1
if [ "$EUID" -eq 0 ] && command -v rc-service >/dev/null 2>&1; then
for tool in iptables ip6tables; do
[ "$action" != install ] || rc-update add "$tool" default >/dev/null 2>&1
rc-service "$tool" save >/dev/null 2>&1
done
fi
return "$result"
}
v4v6(){
v4=$( (command -v curl >/dev/null 2>&1 && curl -fs4m5 "$v46url" 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -4 --tries=2 -qO- "$v46url" 2>/dev/null) )
v6=$( (command -v curl >/dev/null 2>&1 && curl -fs6m5 "$v46url" 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -6 --tries=2 -qO- "$v46url" 2>/dev/null) )
#v4dq=$( (command -v curl >/dev/null 2>&1 && curl -fs4m5 https://myip.ipip.net/ | awk -F'来自于：' '{print $2}' 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -4 --tries=2 -qO- https://myip.ipip.net/ | awk -F'来自于：' '{print $2}' 2>/dev/null) )
v6dq=$( (command -v curl >/dev/null 2>&1 && curl -fs6m5 https://ip.fm | sed -n 's/.*Location: //p' 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -6 --tries=2 -qO- https://ip.fm | grep '<span class="has-text-grey-light">Location:' | tail -n1 | sed -E 's/.*>Location: <\/span>([^<]+)<.*/\1/' 2>/dev/null) )
v4dq=$( (command -v curl >/dev/null 2>&1 && curl -fs4m5 https://ip.fm | sed -n 's/.*Location: //p' 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -4 --tries=2 -qO- https://ip.fm | grep '<span class="has-text-grey-light">Location:' | tail -n1 | sed -E 's/.*>Location: <\/span>([^<]+)<.*/\1/' 2>/dev/null) )
}
agsbx_parse_warp(){
awk '
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
function ipv6(s, a, p, n, i, count, compressed, copy) {
    n = split(s, p, "/")
    if (n > 2 || (n == 2 && (p[2] !~ /^[0-9]+$/ || p[2] + 0 > 128))) return ""
    s = p[1]
    if (s !~ /^[0-9a-fA-F:]+$/ || s !~ /:/ || s ~ /:::/ || s ~ /^:[^:]/ || s ~ /[^:]:$/) return ""
    copy = s; compressed = gsub(/::/, "", copy)
    if (compressed > 1) return ""
    n = split(s, a, ":"); count = 0
    for (i = 1; i <= n; i++) if (a[i] != "") {
        if (length(a[i]) > 4) return ""
        count++
    }
    if ((!compressed && count != 8) || (compressed && count >= 8)) return ""
    return tolower(s)
}
{
    line = trim($0)
    if (line ~ /^[#;]/ || line ~ /^\[/ || line == "") next
    gsub(/：/, "=", line)
    pos = match(line, /[:=]/)
    if (!pos) next
    field = tolower(trim(substr(line, 1, pos - 1))); gsub(/_/, "", field)
    value = trim(substr(line, pos + 1)); sub(/[ \t]+[#;].*$/, "", value); value = trim(value)
    if (value ~ /^".*"$/) value = substr(value, 2, length(value) - 2)
    if (field == "privatekey") {
        if (key != "" || length(value) != 44 || substr(value, 44) != "=" || substr(value, 1, 43) ~ /[^A-Za-z0-9+\/]/ || substr(value, 43, 1) !~ /^[AEIMQUYcgkosw048]$/) bad = 1
        key = value
    } else if (field == "ipv6" || field == "address") {
        n = split(value, addresses, ",")
        for (i = 1; i <= n; i++) if (index(addresses[i], ":")) {
            candidate = ipv6(trim(addresses[i]))
            if (candidate == "" || (address != "" && address != candidate)) bad = 1
            address = candidate
        }
    } else if (field == "reserved") {
        if (reserved != "") bad = 1
        if (value ~ /^\[.*\]$/) value = substr(value, 2, length(value) - 2)
        n = split(value, bytes, ",")
        if (n != 3) bad = 1
        for (i = 1; i <= n; i++) {
            bytes[i] = trim(bytes[i])
            if (bytes[i] !~ /^[0-9]+$/ || length(bytes[i]) > 3 || bytes[i] + 0 > 255) bad = 1
        }
        reserved = sprintf("[%d, %d, %d]", bytes[1], bytes[2], bytes[3])
    }
}
END {
    if (bad || key == "" || address == "" || reserved == "") exit 1
    print key; print address; print reserved
}' < "$1"
}
agsbx_load_warp(){
local warp_cache="$HOME/agsbx/warp.conf" warp_values= warp_tmp= warp_cached=no
pvk=; wpv6=; res=
if [ -n "${warpfile:-}" ]; then
warp_values=$(agsbx_parse_warp "$warpfile" 2>/dev/null) || { echo "warpfile 无效：需要有效的 PrivateKey、IPv6 Address 和三个 Reserved 数字" >&2; return 1; }
elif [ -f "$warp_cache" ] && [ ! -L "$warp_cache" ] && warp_values=$(agsbx_parse_warp "$warp_cache" 2>/dev/null); then
chmod 600 "$warp_cache" || return 1
warp_cached=yes
else
warp_tmp=$(mktemp "$HOME/agsbx/.warp-provider.XXXXXX") || return 1
if { command -v curl >/dev/null 2>&1 && curl -fLsS --connect-timeout 5 --max-time 10 -o "$warp_tmp" https://warp.xijp.eu.org; } ||
   { command -v wget >/dev/null 2>&1 && timeout 10 wget -q -T 5 -O "$warp_tmp" https://warp.xijp.eu.org; }; then
warp_values=$(agsbx_parse_warp "$warp_tmp" 2>/dev/null) || warp_values=
fi
rm -f "$warp_tmp"
if [ -z "$warp_values" ]; then
echo "WARP 凭据获取失败，现有配置未改动；请稍后重试，或用 warpfile 指定自己的配置" >&2
return 1
fi
fi
{
IFS= read -r pvk
IFS= read -r wpv6
IFS= read -r res
} <<EOF
$warp_values
EOF
if [ "$warp_cached" != yes ]; then
warp_tmp=$(mktemp "$HOME/agsbx/.warp-cache.XXXXXX") || return 1
if ! { printf 'PrivateKey = %s\nAddress = %s/128\nReserved = %s\n' "$pvk" "$wpv6" "$res" > "$warp_tmp" && chmod 600 "$warp_tmp" && mv -f "$warp_tmp" "$warp_cache"; }; then
rm -f "$warp_tmp"
echo "无法保存 WARP 凭据，现有配置未改动" >&2
return 1
fi
fi
}
warpsx(){
if [ "$wap" != yes ]; then
s1outtag=direct; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warpargo
else
case "$warp" in
""|sx|xs) s1outtag=warp-out; s2outtag=warp-out; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
s ) s1outtag=warp-out; s2outtag=warp-out; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
s4) s1outtag=warp-out; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"0.0.0.0/0"'; wap=warp ;;
s6) s1outtag=warp-out; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0"'; wap=warp ;;
x ) s1outtag=direct; s2outtag=direct; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
x4) s1outtag=direct; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
x6) s1outtag=direct; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
s4x4|x4s4) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"0.0.0.0/0"'; wap=warp ;;
s4x6|x6s4) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"0.0.0.0/0"'; wap=warp ;;
s6x4|x4s6) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"::/0"'; wap=warp ;;
s6x6|x6s6) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"::/0"'; wap=warp ;;
sx4|x4s) s1outtag=warp-out; s2outtag=warp-out; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
sx6|x6s) s1outtag=warp-out; s2outtag=warp-out; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warp ;;
xs4|s4x) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"0.0.0.0/0"'; wap=warp ;;
xs6|s6x) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"::/0"'; wap=warp ;;
* ) s1outtag=direct; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"'; wap=warpargo ;;
esac
fi
case "$s1outtag:$s2outtag:$x1outtag:$x2outtag" in
*warp-out*) agsbx_load_warp || return 1 ;;
*) pvk=; wpv6=; res= ;;
esac
case "$warp" in *x4*) wxryx='ForceIPv4' ;; *x6*) wxryx='ForceIPv6' ;; *) wxryx='ForceIPv6v4' ;; esac
v4_ok=false; v6_ok=false; sbyx=prefer_ipv4; xryx=ForceIPv4v6
if command -v curl >/dev/null 2>&1; then
curl -fs4m5 "$v46url" >/dev/null 2>&1 && v4_ok=true
elif command -v wget >/dev/null 2>&1; then
timeout 3 wget -4 --tries=2 -qO- "$v46url" >/dev/null 2>&1 && v4_ok=true
fi
if command -v curl >/dev/null 2>&1; then
curl -fs6m5 "$v46url" >/dev/null 2>&1 && v6_ok=true
elif command -v wget >/dev/null 2>&1; then
timeout 3 wget -6 --tries=2 -qO- "$v46url" >/dev/null 2>&1 && v6_ok=true
fi
if [ "$v4_ok" = true ] && [ "$v6_ok" = true ]; then
case "$warp" in *s4*) sbyx='prefer_ipv4' ;; *) sbyx='prefer_ipv6' ;; esac
case "$warp" in *x4*) xryx='ForceIPv4v6' ;; *x*) xryx='ForceIPv6v4' ;; *) xryx='ForceIPv6v4' ;; esac
elif [ "$v4_ok" = true ] && [ "$v6_ok" != true ]; then
case "$warp" in *s4*|x) sbyx='ipv4_only' ;; *) sbyx='prefer_ipv6' ;; esac
case "$warp" in *x4*) xryx='ForceIPv4' ;; *x*) xryx='ForceIPv6v4' ;; *) xryx='ForceIPv4v6' ;; esac
elif [ "$v4_ok" != true ] && [ "$v6_ok" = true ]; then
case "$warp" in *s6*|x) sbyx='ipv6_only' ;; *) sbyx='prefer_ipv4' ;; esac
case "$warp" in *x6*) xryx='ForceIPv6' ;; *x*) xryx='ForceIPv4v6' ;; *) xryx='ForceIPv6v4' ;; esac
fi
warp_prepared=yes
}
agsbx_fetch_verified(){ (
download_file=$1; download_sha=$2; download_url=$3
if { command -v curl >/dev/null 2>&1 && curl -fLsS --connect-timeout 10 --max-time 180 --retry 1 --retry-delay 1 -o "$download_file" "$download_url"; } ||
   { command -v wget >/dev/null 2>&1 && timeout 180 wget -q -T 30 -O "$download_file" "$download_url"; }; then
if printf '%s  %s\n' "$download_sha" "$download_file" | sha256sum -c - >/dev/null 2>&1; then
exit 0
fi
fi
rm -f "$download_file"
exit 1
); }
agsbx_download_core(){ (
core_name=$1; core_dest=$2
# The raw mirrors match these official release binaries. Update both scripts together.
case "$core_name:$cpu" in
xray:amd64) core_version=26.11.9; core_sha=e87bce586acdb9136aa5b1f1d9c8db9f1ea1d145b6d86368c7f6f662f9f6a66d; archive_name=Xray-linux-64.zip; archive_sha=b651f7e1d9966ee2c1b1ee1bf8b52c72771824d3065dce96bbc8bcc19ed95f82 ;;
xray:arm64) core_version=26.11.9; core_sha=c2d1e66a130556d32089adcf38202fcb6f9027e41fb456cc2cda9a5fabdc093a; archive_name=Xray-linux-arm64-v8a.zip; archive_sha=64ed6858982a7f5eb85d88b811089063bd4f17561f4c8f44e0f1dc8e6f6430be ;;
sing-box:amd64) core_version=1.14.5; core_sha=c90cb751197910feabc43026491e451b8ed1800ef7d493d1e31cd32a0b6a4383; archive_sha=ca57e405be6b7dc79a0efa91823a0cc4d81138cbe4a9aacbfd749c65e6fca3b2 ;;
sing-box:arm64) core_version=1.14.5; core_sha=488fd6d94750ee902cb654cf6dd49b10b5d51f9e39c16dc4882bc55ea371fe20; archive_sha=1bd0560b1afd4695fb29a28f86131f8426f6cd3ac5f6e844cafae0ab6f493023 ;;
cloudflared:amd64) core_version=2026.11.2; core_sha=56f13335143ec0e22772963290683a84a04114a35ec64cbc794a4d39ff9bb8cf ;;
cloudflared:arm64) core_version=2026.11.2; core_sha=04a7b7f08bce85d56b26ffe1fdbfbb21a074495a363d16f0783c40e25b5c5281 ;;
*) echo "不支持的内核或架构：$core_name / $cpu" >&2; exit 1 ;;
esac
command -v sha256sum >/dev/null 2>&1 || { echo "缺少 sha256sum，请安装 coreutils 后重试" >&2; exit 1; }
core_tmp=$(mktemp -d "${core_dest%/*}/.download-${core_name}.XXXXXX") || exit 1
trap 'rm -rf "$core_tmp"' 0
trap 'exit 1' HUP INT TERM
core_file="$core_tmp/$core_name"
if [ "$core_name" = cloudflared ]; then
core_url="https://github.com/cloudflare/cloudflared/releases/download/$core_version/cloudflared-linux-$cpu"
agsbx_fetch_verified "$core_file" "$core_sha" "$core_url" || { echo "Cloudflared 下载或校验失败，原文件未改动" >&2; exit 1; }
else
core_url="https://github.com/yonggekkk/argosbx/releases/download/argosbx/$core_name-$cpu"
if ! agsbx_fetch_verified "$core_file" "$core_sha" "$core_url"; then
echo "镜像不可用或版本已变化，改从官方版本下载 $core_name $core_version"
if [ "$core_name" = xray ]; then
core_url="https://github.com/XTLS/Xray-core/releases/download/v$core_version/$archive_name"
else
archive_name="sing-box-$core_version-linux-$cpu.tar.gz"
core_url="https://github.com/SagerNet/sing-box/releases/download/v$core_version/$archive_name"
fi
agsbx_fetch_verified "$core_tmp/archive" "$archive_sha" "$core_url" || { echo "$core_name 官方下载或校验失败，原文件未改动" >&2; exit 1; }
if [ "$core_name" = xray ]; then
if command -v unzip >/dev/null 2>&1; then
unzip -p "$core_tmp/archive" xray > "$core_file" || exit 1
elif command -v busybox >/dev/null 2>&1; then
busybox unzip -p "$core_tmp/archive" xray > "$core_file" || { echo "解压 Xray 失败，请安装 unzip 后重试" >&2; exit 1; }
else
echo "官方 Xray 归档需要 unzip 或 BusyBox unzip，请安装后重试" >&2
exit 1
fi
else
tar -xzOf "$core_tmp/archive" "sing-box-$core_version-linux-$cpu/sing-box" > "$core_file" || exit 1
fi
printf '%s  %s\n' "$core_sha" "$core_file" | sha256sum -c - >/dev/null 2>&1 || { echo "$core_name 内核校验失败，原文件未改动" >&2; exit 1; }
fi
fi
chmod 755 "$core_file" && mv -f "$core_file" "$core_dest" || exit 1
echo "已下载并校验 $core_name $core_version"
); }
agsbx_update_core(){ (
update_core=$1; update_service=$2; update_target="$HOME/agsbx/$1"
[ -f "$update_target" ] || { echo "$update_core 尚未安装" >&2; exit 1; }
update_dir=$(mktemp -d "$HOME/agsbx/.update-${update_core}.XXXXXX") || exit 1
update_replaced=no
trap '
if [ "$update_replaced" = yes ]; then
if mv -f "$update_dir/previous" "$update_target"; then
if agsbx_runtime "$update_service" restart; then
echo "$update_core 更新失败，已恢复旧版并重新启动" >&2
else
echo "$update_core 已恢复旧文件，但服务未能启动，请检查配置" >&2
fi
else
echo "恢复失败，旧内核保留在 $update_dir/previous" >&2
exit 1
fi
fi
rm -rf "$update_dir"
' 0
trap 'exit 1' HUP INT TERM
agsbx_download_core "$update_core" "$update_dir/$update_core" || exit 1
cp -p "$update_target" "$update_dir/previous" || exit 1
mv -f "$update_dir/$update_core" "$update_target" || exit 1
update_replaced=yes
agsbx_runtime "$update_service" restart || exit 1
update_replaced=no
); }
upxray(){
agsbx_download_core xray "$HOME/agsbx/xray"
}
upsingbox(){
agsbx_download_core sing-box "$HOME/agsbx/sing-box"
}
insuuid(){
if [ -z "$uuid" ] && [ ! -e "$HOME/agsbx/uuid" ]; then
if [ -e "$HOME/agsbx/sing-box" ]; then
uuid=$("$HOME/agsbx/sing-box" generate uuid)
else
uuid=$("$HOME/agsbx/xray" uuid)
fi
echo "$uuid" > "$HOME/agsbx/uuid"
elif [ -n "$uuid" ]; then
echo "$uuid" > "$HOME/agsbx/uuid"
fi
uuid=$(cat "$HOME/agsbx/uuid")
echo "UUID密码：$uuid"
}
installxray(){
echo
echo "=========启用xray内核========="
mkdir -p "$HOME/agsbx/xrk"
if [ ! -e "$HOME/agsbx/xray" ]; then
upxray || return 1
fi
cat > "$HOME/agsbx/xr.json" <<EOF
{
  "log": {
  "loglevel": "none"
  },
  "inbounds": [
EOF
insuuid
if [ -n "$xhp" ] || [ -n "$vlp" ]; then
if [ -z "$ym_vl_re" ]; then
ym_vl_re=apple.com
fi
echo "$ym_vl_re" > "$HOME/agsbx/ym_vl_re"
echo "Reality域名：$ym_vl_re"
if [ ! -e "$HOME/agsbx/xrk/private_key" ]; then
key_pair=$("$HOME/agsbx/xray" x25519)
private_key=$(echo "$key_pair" | awk -F':' '/PrivateKey/ {print $2}' | xargs)
public_key=$(echo "$key_pair" | awk -F':' '/Password/ {print $2}' | xargs)
short_id=$(date +%s%N | sha256sum | cut -c 1-8)
echo "$private_key" > "$HOME/agsbx/xrk/private_key"
echo "$public_key" > "$HOME/agsbx/xrk/public_key"
echo "$short_id" > "$HOME/agsbx/xrk/short_id"
fi
private_key_x=$(cat "$HOME/agsbx/xrk/private_key")
public_key_x=$(cat "$HOME/agsbx/xrk/public_key")
short_id_x=$(cat "$HOME/agsbx/xrk/short_id")
fi
if [ -n "$xhp" ] || [ -n "$vxp" ] || [ -n "$vwp" ] || [ -n "$vlp" ]; then
if [ ! -e "$HOME/agsbx/xrk/dekey" ]; then
vlkey=$("$HOME/agsbx/xray" vlessenc)
dekey=$(echo "$vlkey" | grep '"decryption":' | sed -n '2p' | cut -d' ' -f2- | tr -d '"')
enkey=$(echo "$vlkey" | grep '"encryption":' | sed -n '2p' | cut -d' ' -f2- | tr -d '"')
echo "$dekey" > "$HOME/agsbx/xrk/dekey"
echo "$enkey" > "$HOME/agsbx/xrk/enkey"
fi
dekey=$(cat "$HOME/agsbx/xrk/dekey")
enkey=$(cat "$HOME/agsbx/xrk/enkey")
fi

if [ -n "$xhp" ]; then
xhp=xhpt
if [ -z "$port_xh" ] && [ ! -e "$HOME/agsbx/port_xh" ]; then
port_xh=$(shuf -i 10000-65535 -n 1)
echo "$port_xh" > "$HOME/agsbx/port_xh"
elif [ -n "$port_xh" ]; then
echo "$port_xh" > "$HOME/agsbx/port_xh"
fi
port_xh=$(cat "$HOME/agsbx/port_xh")
echo "Vless-xhttp-reality-enc端口：$port_xh"
cat >> "$HOME/agsbx/xr.json" <<EOF
    {
      "tag":"xhttp-reality",
      "listen": "::",
      "port": ${port_xh},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid}",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "${dekey}"
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "reality",
        "realitySettings": {
          "fingerprint": "chrome",
          "target": "${ym_vl_re}:443",
          "serverNames": [
            "${ym_vl_re}"
          ],
          "privateKey": "$private_key_x",
          "shortIds": ["$short_id_x"]
        },
        "xhttpSettings": {
          "host": "",
          "path": "${uuid}-xh",
          "mode": "auto"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"],
        "metadataOnly": false
      }
    },
EOF
else
xhp=xhptargo
fi
if [ -n "$vxp" ]; then
vxp=vxpt
if [ -z "$port_vx" ] && [ ! -e "$HOME/agsbx/port_vx" ]; then
port_vx=$(shuf -i 10000-65535 -n 1)
echo "$port_vx" > "$HOME/agsbx/port_vx"
elif [ -n "$port_vx" ]; then
echo "$port_vx" > "$HOME/agsbx/port_vx"
fi
port_vx=$(cat "$HOME/agsbx/port_vx")
echo "Vless-xhttp-enc端口：$port_vx"
if [ -n "$cdnym" ]; then
echo "$cdnym" > "$HOME/agsbx/cdnym"
echo "80系CDN或者回源CDN的host域名 (确保IP已解析在CF域名)：$cdnym"
fi
cat >> "$HOME/agsbx/xr.json" <<EOF
    {
      "tag":"vless-xhttp",
      "listen": "::",
      "port": ${port_vx},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid}",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "${dekey}"
      },
      "streamSettings": {
        "network": "xhttp",
        "xhttpSettings": {
          "host": "",
          "path": "${uuid}-vx",
          "mode": "auto"
        }
      },
        "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"],
        "metadataOnly": false
      }
    },
EOF
else
vxp=vxptargo
fi
if [ -n "$xup" ]; then
xup=xupt
if [ -z "$port_xu" ] && [ ! -e "$HOME/agsbx/port_xu" ]; then
port_xu=$(shuf -i 10000-65535 -n 1)
echo "$port_xu" > "$HOME/agsbx/port_xu"
elif [ -n "$port_xu" ]; then
echo "$port_xu" > "$HOME/agsbx/port_xu"
fi
port_xu=$(cat "$HOME/agsbx/port_xu")
echo "Vless-xhttp-tls-UDP端口：$port_xu"
cat >> "$HOME/agsbx/xr.json" <<EOF
{
  "tag": "xhttp-h3",
  "listen": "::",
  "port": ${port_xu},
  "protocol": "vless",
  "settings": {
    "clients": [
      {
        "id": "${uuid}",
        "flow": ""
      }
    ],
    "decryption": "none"
  },
  "streamSettings": {
    "network": "xhttp",
    "security": "tls",
    "xhttpSettings": {
    "mode": "auto",
    "path": "${uuid}-xu"
    },
    "tlsSettings": {
      "alpn": [
        "h3"
      ],
      "certificates": [
        {
          "certificateFile": "$certificateHTA",
          "keyFile": "$keyHTA"
        }
      ]
    }
  },
  "sniffing": {
    "enabled": true,
    "destOverride": ["http", "tls", "quic"],
   "metadataOnly": false
  }
},	
EOF
else
xup=xuptargo
fi

if [ -n "$xcp" ]; then
xcp=xcpt
if [ -z "$port_xc" ] && [ ! -e "$HOME/agsbx/port_xc" ]; then
port_xc=$(shuf -i 10000-65535 -n 1)
echo "$port_xc" > "$HOME/agsbx/port_xc"
elif [ -n "$port_xc" ]; then
echo "$port_xc" > "$HOME/agsbx/port_xc"
fi
port_xc=$(cat "$HOME/agsbx/port_xc")
echo "Vless-xhttp-tls-TCP/UDP端口：$port_xc"
cat >> "$HOME/agsbx/xr.json" <<EOF
{
  "tag": "xhttp-h23",
  "listen": "::",
  "port": ${port_xc},
  "protocol": "vless",
  "settings": {
    "clients": [
      {
        "id": "${uuid}",
        "flow": ""
      }
    ],
    "decryption": "none"
  },
  "streamSettings": {
    "network": "xhttp",
    "security": "tls",
    "xhttpSettings": {
    "mode": "auto",
    "path": "${uuid}-xc"
    },
    "tlsSettings": {
     "alpn": [
      "h2","http/1.1"
       ],
      "certificates": [
        {
          "certificateFile": "$certificateHTA",
          "keyFile": "$keyHTA"
        }
      ]
    }
  },
  "sniffing": {
    "enabled": true,
    "destOverride": ["http", "tls", "quic"],
   "metadataOnly": false
  }
},	
EOF
else
xcp=xcptargo
fi

if [ -n "$vwp" ]; then
vwp=vwpt
if [ -z "$port_vw" ] && [ ! -e "$HOME/agsbx/port_vw" ]; then
port_vw=$(shuf -i 10000-65535 -n 1)
echo "$port_vw" > "$HOME/agsbx/port_vw"
elif [ -n "$port_vw" ]; then
echo "$port_vw" > "$HOME/agsbx/port_vw"
fi
port_vw=$(cat "$HOME/agsbx/port_vw")
echo "Vless-ws-enc端口：$port_vw"
if [ -n "$cdnym" ]; then
echo "$cdnym" > "$HOME/agsbx/cdnym"
echo "80系CDN或者回源CDN的host域名 (确保IP已解析在CF域名)：$cdnym"
fi
cat >> "$HOME/agsbx/xr.json" <<EOF
    {
      "tag":"vless-ws",
      "listen": "::",
      "port": ${port_vw},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid}",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "${dekey}"
      },
      "streamSettings": {
        "network": "ws",
        "wsSettings": {
          "path": "${uuid}-vw"
        }
      },
        "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"],
        "metadataOnly": false
      }
    },
EOF
else
vwp=vwptargo
fi
if [ -n "$vlp" ]; then
vlp=vlpt
if [ -z "$port_vl_re" ] && [ ! -e "$HOME/agsbx/port_vl_re" ]; then
port_vl_re=$(shuf -i 10000-65535 -n 1)
echo "$port_vl_re" > "$HOME/agsbx/port_vl_re"
elif [ -n "$port_vl_re" ]; then
echo "$port_vl_re" > "$HOME/agsbx/port_vl_re"
fi
port_vl_re=$(cat "$HOME/agsbx/port_vl_re")
echo "Vless-tcp-reality-enc端口：$port_vl_re"
cat >> "$HOME/agsbx/xr.json" <<EOF
        {
            "tag":"reality-vision",
            "listen": "::",
            "port": $port_vl_re,
            "protocol": "vless",
            "settings": {
                "clients": [
                    {
                        "id": "${uuid}",
                        "flow": "xtls-rprx-vision"
                    }
                ],
                "decryption": "${dekey}"
            },
            "streamSettings": {
                "network": "tcp",
                "security": "reality",
                "realitySettings": {
                    "fingerprint": "chrome",
                    "dest": "${ym_vl_re}:443",
                    "serverNames": [
                      "${ym_vl_re}"
                    ],
                    "privateKey": "$private_key_x",
                    "shortIds": ["$short_id_x"]
                }
            },
          "sniffing": {
          "enabled": true,
          "destOverride": ["http", "tls", "quic"],
          "metadataOnly": false
      }
    },  
EOF
else
vlp=vlptargo
fi
}

installsb(){
echo
echo "=========启用Sing-box内核========="
if [ ! -e "$HOME/agsbx/sing-box" ]; then
upsingbox || return 1
fi
cat > "$HOME/agsbx/sb.json" <<EOF
{
"log": {
    "disabled": false,
    "level": "info",
    "timestamp": true
  },
  "inbounds": [
EOF
insuuid
if [ -s "/root/ygkkkca/private.key" ] && [ -n "$nvp" ]; then
nvp=nvpt
if [ -z "$port_nv" ] && [ ! -e "$HOME/agsbx/port_nv" ]; then
port_nv=$(shuf -i 10000-65535 -n 1)
echo "$port_nv" > "$HOME/agsbx/port_nv"
elif [ -n "$port_nv" ]; then
echo "$port_nv" > "$HOME/agsbx/port_nv"
fi
port_nv=$(cat "$HOME/agsbx/port_nv")
echo "Naiveproxy端口：$port_nv"
cat >> "$HOME/agsbx/sb.json" <<EOF
    {
        "type": "naive",
        "tag": "naive-sb",
        "listen": "::",
        "listen_port": ${port_nv},
        "users": [
            {
                "username": "${uuid}",
                "password": "${uuid}"
            }
        ],
        "tls": {
            "enabled": true,
            "certificate_path": "/root/ygkkkca/cert.crt",
            "key_path": "/root/ygkkkca/private.key"
        }
    },
EOF
else
nvp=nvptargo
fi

if [ -n "$tup" ]; then
tup=tupt
if [ -z "$port_tu" ] && [ ! -e "$HOME/agsbx/port_tu" ]; then
port_tu=$(shuf -i 10000-65535 -n 1)
echo "$port_tu" > "$HOME/agsbx/port_tu"
elif [ -n "$port_tu" ]; then
echo "$port_tu" > "$HOME/agsbx/port_tu"
fi
port_tu=$(cat "$HOME/agsbx/port_tu")
echo "Tuic端口：$port_tu"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type":"tuic",
            "tag": "tuic5-sb",
            "listen": "::",
            "listen_port": ${port_tu},
            "users": [
                {
                    "uuid": "${uuid}",
                    "password": "${uuid}"
                }
            ],
            "congestion_control": "bbr",
            "tls":{
                "enabled": true,
                "alpn": [
                    "h3"
                ],
                "certificate_path": "$certificateHTA",
                "key_path": "$keyHTA"
            }
        },
EOF
else
tup=tuptargo
fi
if [ -n "$anp" ]; then
anp=anpt
if [ -z "$port_an" ] && [ ! -e "$HOME/agsbx/port_an" ]; then
port_an=$(shuf -i 10000-65535 -n 1)
echo "$port_an" > "$HOME/agsbx/port_an"
elif [ -n "$port_an" ]; then
echo "$port_an" > "$HOME/agsbx/port_an"
fi
port_an=$(cat "$HOME/agsbx/port_an")
echo "Anytls端口：$port_an"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type":"anytls",
            "tag":"anytls-sb",
            "listen":"::",
            "listen_port":${port_an},
            "users":[
                {
                  "password":"${uuid}"
                }
            ],
            "padding_scheme":[],
            "tls":{
                "enabled": true,
                "certificate_path": "$certificateHTA",
                "key_path": "$keyHTA"
            }
        },
EOF
else
anp=anptargo
fi
if [ -n "$arp" ]; then
arp=arpt
if [ -z "$ym_vl_re" ]; then
ym_vl_re=apple.com
fi
echo "$ym_vl_re" > "$HOME/agsbx/ym_vl_re"
echo "Reality域名：$ym_vl_re"
mkdir -p "$HOME/agsbx/sbk"
if [ ! -e "$HOME/agsbx/sbk/private_key" ]; then
key_pair=$("$HOME/agsbx/sing-box" generate reality-keypair)
private_key=$(echo "$key_pair" | awk '/PrivateKey/ {print $2}' | tr -d '"')
public_key=$(echo "$key_pair" | awk '/PublicKey/ {print $2}' | tr -d '"')
short_id=$("$HOME/agsbx/sing-box" generate rand --hex 4)
echo "$private_key" > "$HOME/agsbx/sbk/private_key"
echo "$public_key" > "$HOME/agsbx/sbk/public_key"
echo "$short_id" > "$HOME/agsbx/sbk/short_id"
fi
private_key_s=$(cat "$HOME/agsbx/sbk/private_key")
public_key_s=$(cat "$HOME/agsbx/sbk/public_key")
short_id_s=$(cat "$HOME/agsbx/sbk/short_id")
if [ -z "$port_ar" ] && [ ! -e "$HOME/agsbx/port_ar" ]; then
port_ar=$(shuf -i 10000-65535 -n 1)
echo "$port_ar" > "$HOME/agsbx/port_ar"
elif [ -n "$port_ar" ]; then
echo "$port_ar" > "$HOME/agsbx/port_ar"
fi
port_ar=$(cat "$HOME/agsbx/port_ar")
echo "Any-Reality端口：$port_ar"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type":"anytls",
            "tag":"anyreality-sb",
            "listen":"::",
            "listen_port":${port_ar},
            "users":[
                {
                  "password":"${uuid}"
                }
            ],
            "padding_scheme":[],
            "tls": {
            "enabled": true,
            "server_name": "${ym_vl_re}",
             "reality": {
              "enabled": true,
              "handshake": {
              "server": "${ym_vl_re}",
              "server_port": 443
             },
             "private_key": "$private_key_s",
             "short_id": ["$short_id_s"]
            }
          }
        },
EOF
else
arp=arptargo
fi
if [ -n "$ssp" ]; then
ssp=sspt
if [ ! -e "$HOME/agsbx/sskey" ]; then
sskey=$("$HOME/agsbx/sing-box" generate rand 16 --base64)
echo "$sskey" > "$HOME/agsbx/sskey"
fi
if [ -z "$port_ss" ] && [ ! -e "$HOME/agsbx/port_ss" ]; then
port_ss=$(shuf -i 10000-65535 -n 1)
echo "$port_ss" > "$HOME/agsbx/port_ss"
elif [ -n "$port_ss" ]; then
echo "$port_ss" > "$HOME/agsbx/port_ss"
fi
sskey=$(cat "$HOME/agsbx/sskey")
port_ss=$(cat "$HOME/agsbx/port_ss")
echo "Shadowsocks-2022端口：$port_ss"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type": "shadowsocks",
            "tag":"ss-2022",
            "listen": "::",
            "listen_port": $port_ss,
            "method": "2022-blake3-aes-128-gcm",
            "password": "$sskey"
    },  
EOF
else
ssp=ssptargo
fi
if [ -n "$snp" ]; then
snp=snpt
if [ -z "$port_sn" ] && [ ! -e "$HOME/agsbx/port_sn" ]; then
port_sn=$(shuf -i 10000-65535 -n 1)
echo "$port_sn" > "$HOME/agsbx/port_sn"
elif [ -n "$port_sn" ]; then
echo "$port_sn" > "$HOME/agsbx/port_sn"
fi
port_sn=$(cat "$HOME/agsbx/port_sn")
echo "Snell-V6端口：$port_sn"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
         "type": "snell",
         "tag": "snellv",
         "listen": "::",
         "listen_port": $port_sn,
         "version": 6,
         "psk": "$uuid",
         "mode": "default"
    },  
EOF
else
snp=snptargo
fi
if [ -n "$hyp" ]; then
hyp=hypt
if [ -z "$port_hy2" ] && [ ! -e "$HOME/agsbx/port_hy2" ]; then
port_hy2=$(shuf -i 10000-65535 -n 1)
echo "$port_hy2" > "$HOME/agsbx/port_hy2"
elif [ -n "$port_hy2" ]; then
echo "$port_hy2" > "$HOME/agsbx/port_hy2"
fi
port_hy2=$(cat "$HOME/agsbx/port_hy2")
echo "Hysteria2端口：$port_hy2"
cat >> "$HOME/agsbx/sb.json" <<EOF
    {
        "type": "hysteria2",
        "tag": "hy2-sb",
        "listen": "::",
        "listen_port": ${port_hy2},
        "users": [
            {
                "password": "${uuid}"
            }
        ],
        "ignore_client_bandwidth":false,
        "tls": {
            "enabled": true,
            "alpn": [
                "h3"
            ],
            "certificate_path": "$certificateHTA",
            "key_path": "$keyHTA"
        }
    },
EOF
else
hyp=hyptargo
fi
if [ -n "$vmp" ]; then
vmp=vmpt
if [ -z "$port_vm_ws" ] && [ ! -e "$HOME/agsbx/port_vm_ws" ]; then
port_vm_ws=$(shuf -i 10000-65535 -n 1)
echo "$port_vm_ws" > "$HOME/agsbx/port_vm_ws"
elif [ -n "$port_vm_ws" ]; then
echo "$port_vm_ws" > "$HOME/agsbx/port_vm_ws"
fi
port_vm_ws=$(cat "$HOME/agsbx/port_vm_ws")
echo "Vmess-ws端口：$port_vm_ws"
if [ -n "$cdnym" ]; then
echo "$cdnym" > "$HOME/agsbx/cdnym"
echo "80系CDN或者回源CDN的host域名 (确保IP已解析在CF域名)：$cdnym"
fi
cat >> "$HOME/agsbx/sb.json" <<EOF
{
        "type": "vmess",
        "tag": "vmess-sb",
        "listen": "::",
        "listen_port": ${port_vm_ws},
        "users": [
            {
                "uuid": "${uuid}",
                "alterId": 0
            }
        ],
        "transport": {
            "type": "ws",
            "path": "${uuid}-vm",
            "max_early_data":2048,
            "early_data_header_name": "Sec-WebSocket-Protocol"
        }
    },
EOF
else
vmp=vmptargo
fi
if [ -n "$sop" ]; then
sop=sopt
if [ -z "$port_so" ] && [ ! -e "$HOME/agsbx/port_so" ]; then
port_so=$(shuf -i 10000-65535 -n 1)
echo "$port_so" > "$HOME/agsbx/port_so"
elif [ -n "$port_so" ]; then
echo "$port_so" > "$HOME/agsbx/port_so"
fi
port_so=$(cat "$HOME/agsbx/port_so")
echo "Socks5端口：$port_so"
cat >> "$HOME/agsbx/sb.json" <<EOF
    {
      "tag": "socks5-sb",
      "type": "socks",
      "listen": "::",
      "listen_port": ${port_so},
      "users": [
      {
      "username": "${uuid}",
      "password": "${uuid}"
      }
     ]
    },
EOF
else
sop=soptargo
fi
}

xrsbout(){
if [ -e "$HOME/agsbx/xr.json" ]; then
sed -i '${s/,\s*$//}' "$HOME/agsbx/xr.json"
cat >> "$HOME/agsbx/xr.json" <<EOF
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "tag": "direct",
      "streamSettings": {
      "sockopt": {
      "domainStrategy": "${xryx}"
     }
  }
    }
EOF
if [ "$x1outtag" = warp-out ] || [ "$x2outtag" = warp-out ]; then
cat >> "$HOME/agsbx/xr.json" <<EOF
    ,
    {
      "tag": "x-warp-out",
      "protocol": "wireguard",
      "settings": {
        "secretKey": "${pvk}",
        "address": [
          "172.16.0.2/32",
          "${wpv6}/128"
        ],
        "peers": [
          {
            "publicKey": "bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=",
            "allowedIPs": [
              "0.0.0.0/0",
              "::/0"
            ],
            "endpoint": "${xendip}:2408"
          }
        ],
        "noKernelTun": true,
        "reserved": ${res}
        }
    },
    {
      "tag":"warp-out",
      "protocol":"freedom",
      "streamSettings": {
      "sockopt": {
      "domainStrategy": "${wxryx}",
      "dialerProxy": "x-warp-out"
    }
  }
}
EOF
fi
cat >> "$HOME/agsbx/xr.json" <<EOF
  ],
  "routing": {
    "domainStrategy": "IPOnDemand",
    "rules": [
      {
        "type": "field",
        "ip": [ ${xip} ],
        "network": "tcp,udp",
        "outboundTag": "${x1outtag}"
      },
      {
        "type": "field",
        "network": "tcp,udp",
        "outboundTag": "${x2outtag}"
      }
    ]
  }
}
EOF
agsbx_runtime xray start || return 1
fi
if [ -e "$HOME/agsbx/sb.json" ]; then
sed -i '${s/,\s*$//}' "$HOME/agsbx/sb.json"
cat >> "$HOME/agsbx/sb.json" <<EOF
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ],
EOF
if [ "$s1outtag" = warp-out ] || [ "$s2outtag" = warp-out ]; then
cat >> "$HOME/agsbx/sb.json" <<EOF
  "endpoints": [
    {
      "type": "wireguard",
      "tag": "warp-out",
      "address": [
        "172.16.0.2/32",
        "${wpv6}/128"
      ],
      "private_key": "${pvk}",
      "peers": [
        {
          "address": "${sendip}",
          "port": 2408,
          "public_key": "bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=",
          "allowed_ips": [
            "0.0.0.0/0",
            "::/0"
          ],
          "reserved": $res
        }
      ]
    }
  ],
EOF
fi
cat >> "$HOME/agsbx/sb.json" <<EOF
  "route": {
    "rules": [
       {
          "action": "sniff"
        },
       {
        "action": "resolve",
         "strategy": "${sbyx}"
       },
      {
        "ip_cidr": [ ${sip} ],         
        "outbound": "${s1outtag}"
      }
    ],
    "final": "${s2outtag}"
  }
}
EOF
agsbx_runtime sing-box start || return 1
fi
}
ins(){
[ "${warp_prepared:-}" = yes ] || warpsx || return 1
if [ -n "$name" ]; then
sxname=$name-
echo "$sxname" > "$HOME/agsbx/name"
echo
echo "所有节点名称前缀：$name"
fi
if [ "$nvp" != yes ] && [ "$tup" != yes ] && [ "$anp" != yes ] && [ "$arp" != yes ] && [ "$ssp" != yes ] && [ "$snp" != yes ] && [ "$sop" != yes ] && [ "$vmp" != yes ] && [ "$hyp" != yes ]; then
installxray || return 1
xrsbout || return 1
tup="tuptargo"; anp="anptargo"; arp="arptargo"; ssp="ssptargo"; nvp="nvptargo"; snp="snptargo"; sop="soptargo"; vmp="vmptargo"; hyp="hyptargo"
elif [ "$xhp" != yes ] && [ "$vlp" != yes ] && [ "$vxp" != yes ] && [ "$vwp" != yes ] && [ "$xup" != yes ] && [ "$xcp" != yes ]; then
installsb || return 1
xrsbout || return 1
xhp="xhptargo"; vlp="vlptargo"; vxp="vxptargo"; vwp="vwptargo"; xup="xuptargo"; xcp="xcptargo"
else
installsb || return 1
installxray || return 1
xrsbout || return 1
fi
if [ -n "$argo" ] && [ -n "$vmag" ]; then
echo
echo "=========启用Cloudflared-argo内核========="
if [ ! -e "$HOME/agsbx/cloudflared" ]; then
agsbx_download_core cloudflared "$HOME/agsbx/cloudflared" || return 1
fi
cftupr=$([ -n "$agqc" ] && echo 'quic' || echo 'http2'); echo "$cftupr" > "$HOME/agsbx/cftupr.log"
if [ "$argo" = "vmpt" ]; then argoport=$(cat "$HOME/agsbx/port_vm_ws" 2>/dev/null); echo "Vmess" > "$HOME/agsbx/vlvm"; elif [ "$argo" = "vwpt" ]; then argoport=$(cat "$HOME/agsbx/port_vw" 2>/dev/null); echo "Vless" > "$HOME/agsbx/vlvm"; elif [ "$argo" = "vxpt" ]; then argoport=$(cat "$HOME/agsbx/port_vx" 2>/dev/null); echo "Vlessx" > "$HOME/agsbx/vlvm"; fi; echo "$argoport" > "$HOME/agsbx/argoport.log"
if [ -n "${ARGO_DOMAIN}" ] && [ -n "${ARGO_AUTH}" ]; then
argoname='固定'
printf '%s\n' "$ARGO_DOMAIN" > "$HOME/agsbx/sbargoym.log"
printf '%s\n' "$ARGO_AUTH" > "$HOME/agsbx/sbargotoken.log"
chmod 600 "$HOME/agsbx/sbargotoken.log" || return 1
else
argoname='临时'
fi
agsbx_runtime argo start || return 1
echo "申请Argo$argoname隧道中……请稍等"
sleep 15
if [ -n "${ARGO_DOMAIN}" ] && [ -n "${ARGO_AUTH}" ]; then
argodomain=$(cat "$HOME/agsbx/sbargoym.log" 2>/dev/null)
else
argodomain=$(agsbx_quick_domain)
fi
if [ -n "${argodomain}" ] && [ -n "$(agsbx_pids cloudflared)" ]; then
echo "Argo$argoname隧道进程已启动"
else
echo "Argo$argoname隧道未能启动或域名尚未就绪，请检查配置后重试" >&2
return 1
fi
fi
sleep 5
echo
if agsbx_core_running; then
install_manager || return 1
agsbx_persistence install || echo "开机恢复设置未能保存，请检查 crontab 权限。" >&2
echo "Argosbx脚本进程启动成功，安装完毕" && sleep 2
else
echo "Argosbx脚本进程未启动，安装失败" && exit
fi
if [ -n "$cfip" ]; then
set -- $cfip
cdnip1="$1"
cdnip2="$2"
echo "$cdnip1" > "$HOME/agsbx/cdnip1"
echo "$cdnip2" > "$HOME/agsbx/cdnip2"
else
cdnip1="www.shopify.com"
cdnip2="icook.tw"
echo "$cdnip1" > "$HOME/agsbx/cdnip1"
echo "$cdnip2" > "$HOME/agsbx/cdnip2"
fi
}
argosbxstatus(){
echo "=========当前三大内核运行状态========="
if [ -n "$(agsbx_pids sing-box)" ]; then
echo "Sing-box (版本V$("$HOME/agsbx/sing-box" version 2>/dev/null | awk '/version/{print $NF}'))：运行中"
else
echo "Sing-box：未启用"
fi
if [ -n "$(agsbx_pids xray)" ]; then
echo "Xray (版本V$("$HOME/agsbx/xray" version 2>/dev/null | awk '/^Xray/{print $2}'))：运行中"
else
echo "Xray：未启用"
fi
if [ -n "$(agsbx_pids cloudflared)" ]; then
echo "Argo (版本V$("$HOME/agsbx/cloudflared" version 2>/dev/null | awk '{print $3}'))：运行中"
else
echo "Argo：未启用"
fi
}
cip(){
ipbest(){
serip=$( (command -v curl >/dev/null 2>&1 && (curl -fs4m5 "$v46url" 2>/dev/null || curl -fs6m5 "$v46url" 2>/dev/null) ) || (command -v wget >/dev/null 2>&1 && (timeout 3 wget -4 -qO- --tries=2 "$v46url" 2>/dev/null || timeout 3 wget -6 -qO- --tries=2 "$v46url" 2>/dev/null) ) )
if [ -z "$serip" ]; then
if [ -s "$HOME/agsbx/server_ip.log" ]; then
server_ip=$(cat "$HOME/agsbx/server_ip.log")
echo "公网 IP 查询暂不可用，沿用已保存的地址。" >&2
return 0
fi
echo "暂未获取到公网 IP，请稍后重新查看节点。" >&2
return 1
fi
if echo "$serip" | grep -q ':'; then
server_ip="[$serip]"
echo "$server_ip" > "$HOME/agsbx/server_ip.log"
else
server_ip="$serip"
echo "$server_ip" > "$HOME/agsbx/server_ip.log"
fi
}
ipchange(){
v4v6
if [ -z "$v4" ]; then
vps_ipv4='无IPV4'
vps_ipv6="$v6"
location="$v6dq"
elif [ -n "$v4" ] && [ -n "$v6" ]; then
vps_ipv4="$v4"
vps_ipv6="$v6"
location="$v4dq"
else
vps_ipv4="$v4"
vps_ipv6='无IPV6'
location="$v4dq"
fi
echo
argosbxstatus
echo
echo "=========当前服务器本地IP情况========="
echo "本地IPV4地址：$vps_ipv4"
echo "本地IPV6地址：$vps_ipv6"
echo "服务器地区：$location"
echo
sleep 2
if [ "$ippz" = "4" ]; then
if [ -z "$v4" ]; then
ipbest
else
server_ip="$v4"
echo "$server_ip" > "$HOME/agsbx/server_ip.log"
fi
elif [ "$ippz" = "6" ]; then
if [ -z "$v6" ]; then
ipbest
else
server_ip="[$v6]"
echo "$server_ip" > "$HOME/agsbx/server_ip.log"
fi
else
ipbest
fi
}
ipchange || return 1
rm -rf "$HOME/agsbx/jhsub.txt"
uuid=$(cat "$HOME/agsbx/uuid")
server_ip=$(cat "$HOME/agsbx/server_ip.log")
sxname=$(cat "$HOME/agsbx/name" 2>/dev/null)
xvvmcdnym=$(cat "$HOME/agsbx/cdnym" 2>/dev/null)
cdnip1=$(cat "$HOME/agsbx/cdnip1" 2>/dev/null)
cdnip2=$(cat "$HOME/agsbx/cdnip2" 2>/dev/null)
if grep -q 'agsbx/private.key' "$HOME/agsbx/sb.json" >/dev/null 2>&1 || grep -q 'agsbx/private.key' "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
sni=www.bing.com
add=$server_ip
jhins=1
msins=true
else
sni=$(cat /root/ygkkkca/ca.log 2>/dev/null)
add=$(cat /root/ygkkkca/ca.log 2>/dev/null)
jhins=0
msins=false
fi
set_client_tls_pins || return 1
echo "*********************************************************"
echo "*********************************************************"
echo "Argosbx脚本输出节点配置如下："
echo
ym_vl_re=$(cat "$HOME/agsbx/ym_vl_re" 2>/dev/null)
if [ -e "$HOME/agsbx/xray" ]; then
private_key_x=$(cat "$HOME/agsbx/xrk/private_key" 2>/dev/null)
public_key_x=$(cat "$HOME/agsbx/xrk/public_key" 2>/dev/null)
short_id_x=$(cat "$HOME/agsbx/xrk/short_id" 2>/dev/null)
enkey=$(cat "$HOME/agsbx/xrk/enkey" 2>/dev/null)
fi
if [ -e "$HOME/agsbx/sing-box" ]; then
private_key_s=$(cat "$HOME/agsbx/sbk/private_key" 2>/dev/null)
public_key_s=$(cat "$HOME/agsbx/sbk/public_key" 2>/dev/null)
short_id_s=$(cat "$HOME/agsbx/sbk/short_id" 2>/dev/null)
sskey=$(cat "$HOME/agsbx/sskey" 2>/dev/null)
fi
if grep xhttp-reality "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-xhttp-reality-enc 】支持ENC加密，节点信息如下："
port_xh=$(cat "$HOME/agsbx/port_xh")
vl_xh_link="vless://$uuid@$server_ip:$port_xh?encryption=$enkey&flow=xtls-rprx-vision&security=reality&sni=$ym_vl_re&fp=chrome&pbk=$public_key_x&sid=$short_id_x&type=xhttp&path=$uuid-xh&mode=auto#${sxname}vl-xhttp-reality-enc-$hostname"
echo "$vl_xh_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xh_link"
echo
clxhreaencpt(){
cat <<EOF
- name: ${sxname}vless-xhttp-reality-enc-$hostname
  type: vless
  server: $server_ip
  port: $port_xh
  uuid: $uuid
  udp: true
  network: xhttp
  tls: true
  servername: $ym_vl_re
  client-fingerprint: chrome
  flow: xtls-rprx-vision
  encryption: "$enkey"
  reality-opts:
    public-key: $public_key_x
    short-id: $short_id_x
    support-x25519mlkem768: true
  xhttp-opts:
    path: $uuid-xh
    mode: auto
EOF
}
clxhreaencpt1(){
echo "- ${sxname}vless-xhttp-reality-enc-$hostname"
}
fi
if grep vless-xhttp "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-xhttp-enc 】支持ENC加密，节点信息如下："
port_vx=$(cat "$HOME/agsbx/port_vx")
vl_vx_link="vless://$uuid@$server_ip:$port_vx?encryption=$enkey&flow=xtls-rprx-vision&type=xhttp&path=$uuid-vx&mode=auto#${sxname}vl-xhttp-enc-$hostname"
echo "$vl_vx_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_vx_link"
echo
clxhencpt(){
cat <<EOF
- name: ${sxname}vless-xhttp-enc-$hostname
  type: vless
  server: $server_ip
  port: $port_vx
  uuid: $uuid
  udp: true
  network: xhttp
  tls: false
  flow: xtls-rprx-vision
  encryption: "$enkey"
  xhttp-opts:
    path: $uuid-vx
    mode: auto
EOF
}
clxhencpt1(){
echo "- ${sxname}vless-xhttp-enc-$hostname"
}
if [ -f "$HOME/agsbx/cdnym" ]; then
echo "💣【 Vless-xhttp-ecn-cdn 】支持ENC加密，节点信息如下："
echo "可自行更换优选IP域名，如是回源端口需手动修改443或者80系端口(无订阅节点)"
vl_vx_cdn_link="vless://$uuid@$cdnip1:$port_vx?encryption=$enkey&flow=xtls-rprx-vision&type=xhttp&host=$xvvmcdnym&path=$uuid-vx&mode=auto#${sxname}vl-xhttp-enc-cdn-$hostname"
echo "$vl_vx_cdn_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_vx_cdn_link"
echo
fi
fi
if grep vless-ws "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-ws-enc 】支持ENC加密，节点信息如下："
port_vw=$(cat "$HOME/agsbx/port_vw")
vl_vw_link="vless://$uuid@$server_ip:$port_vw?encryption=$enkey&flow=xtls-rprx-vision&type=ws&path=$uuid-vw#${sxname}vl-ws-enc-$hostname"
echo "$vl_vw_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_vw_link"
echo
clwsencpt(){
cat <<EOF
- name: ${sxname}vless-ws-enc-$hostname
  type: vless
  server: $server_ip
  port: $port_vw
  uuid: $uuid
  udp: true
  tls: false
  network: ws
  flow: xtls-rprx-vision
  encryption: "$enkey"
  ws-opts:
    path: $uuid-vw
EOF
}
clwsencpt1(){
echo "- ${sxname}vless-ws-enc-$hostname"
}
if [ -f "$HOME/agsbx/cdnym" ]; then
echo "💣【 Vless-ws-enc-cdn 】支持ENC加密，节点信息如下："
echo "可自行更换优选IP域名，如是回源端口需手动修改443或者80系端口(无订阅节点)"
vl_vw_cdn_link="vless://$uuid@$cdnip1:$port_vw?encryption=$enkey&flow=xtls-rprx-vision&type=ws&host=$xvvmcdnym&path=$uuid-vw#${sxname}vl-ws-enc-cdn-$hostname"
echo "$vl_vw_cdn_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_vw_cdn_link"
echo
fi
fi
if grep xhttp-h23 "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
port_xc=$(cat "$HOME/agsbx/port_xc")
xhttpclmh(){
clxcpt(){
cat <<EOF
- name: ${sxname}Xhttp-TCP-$hostname
  type: vless
  server: $add
  port: $port_xc
  uuid: $uuid
  udp: true
  tls: true
  network: xhttp
  servername: $sni
  client-fingerprint: chrome
  skip-cert-verify: $msins
$clash_tls_pin
  xhttp-opts:
    path: "$uuid-xc"
    mode: auto
EOF
}
clxcpt1(){
echo "- ${sxname}Xhttp-TCP-$hostname"
}
}
if ! grep -A 26 'xhttp-h23' "$HOME/agsbx/xr.json" | grep -q 'ygkkkca' >/dev/null 2>&1; then
sha=$(cat "$HOME/agsbx/SHA256.txt")
echo "💣【 Vless-xhttp-tls-TCP 】节点信息如下："
vl_xc2_link="vless://$uuid@$add:$port_xc?encryption=none&security=tls&sni=$sni&insecure=0&allowInsecure=0&hpkp=$sha&pcs=$sha&type=xhttp&path=$uuid-xc&mode=auto#${sxname}Vless-xhttp-tls-TCP-$hostname"
echo "$vl_xc2_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xc2_link"
xhttpclmh
else
if [ "$sni" != "$(printf '%s' "$server_ip" | tr -d '[]')" ]; then
case "$port_xc" in
443|2053|2083|2087|2096|8443)
echo "💣【 Vless-xhttp-tls-CDN-TCP 】节点信息如下："
echo "可自行更换优选IP域名"
vl_xc2_link="vless://$uuid@$cdnip1:$port_xc?encryption=none&security=tls&sni=$sni&insecure=0&allowInsecure=0&type=xhttp&path=$uuid-xc&mode=auto#${sxname}Vless-xhttp-tls-CDN-TCP-$hostname"
echo "$vl_xc2_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xc2_link"
echo
echo "💣【 Vless-xhttp-tls-CDN-UDP 】节点信息如下："
echo "可自行更换优选IP域名"
vl_xc3_link="vless://$uuid@$cdnip2:$port_xc?encryption=none&security=tls&sni=$sni&alpn=h3&insecure=0&allowInsecure=0&type=xhttp&path=$uuid-xc&mode=auto#${sxname}Vless-xhttp-tls-CDN-UDP-$hostname"
echo "$vl_xc3_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xc3_link"
echo
clxcpt(){
cat <<EOF
- name: ${sxname}Xhttp-CDN-TCP-$hostname
  type: vless
  server: $cdnip1
  port: $port_xc
  uuid: $uuid
  udp: true
  tls: true
  network: xhttp
  servername: $sni
  client-fingerprint: chrome
  skip-cert-verify: $msins
$clash_tls_pin
  xhttp-opts:
    path: "$uuid-xc"
    mode: auto

- name: ${sxname}Xhttp-CDN-UDP-$hostname
  type: vless
  server: $cdnip2
  port: $port_xc
  uuid: $uuid
  udp: true
  tls: true
  network: xhttp
  alpn:
    - h3
  servername: $sni
  client-fingerprint: chrome
  skip-cert-verify: $msins
$clash_tls_pin
  xhttp-opts:
    path: "$uuid-xc"
    mode: auto
EOF
}
clxcpt1(){
echo "- ${sxname}Xhttp-CDN-TCP-$hostname"
echo "- ${sxname}Xhttp-CDN-UDP-$hostname"
}
;;
*)
echo "💣【 Vless-xhttp-tls-TCP 】节点信息如下："
vl_xc1_link="vless://$uuid@$add:$port_xc?encryption=none&security=tls&sni=$sni&insecure=0&allowInsecure=0&type=xhttp&path=$uuid-xc&mode=auto#${sxname}Vless-xhttp-tls-TCP-$hostname"
echo "$vl_xc1_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xc1_link"
xhttpclmh
;;
esac
else
echo "💣【 Vless-xhttp-tls-TCP 】节点信息如下："
vl_xc1_link="vless://$uuid@$add:$port_xc?encryption=none&security=tls&sni=$sni&insecure=0&allowInsecure=0&type=xhttp&path=$uuid-xc&mode=auto#${sxname}Vless-xhttp-tls-TCP-$hostname"
echo "$vl_xc1_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xc1_link"
xhttpclmh
fi
fi
echo
fi

if grep xhttp-h3 "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-xhttp-tls-UDP 】节点信息如下："
port_xu=$(cat "$HOME/agsbx/port_xu")
if ! grep -A 26 'xhttp-h3' "$HOME/agsbx/xr.json" | grep -q 'ygkkkca' >/dev/null 2>&1; then
sha=$(cat "$HOME/agsbx/SHA256.txt")
fi
vl_xu_link="vless://$uuid@$add:$port_xu?encryption=none&security=tls&sni=$sni&alpn=h3&insecure=0&allowInsecure=0&hpkp=$sha&pcs=$sha&type=xhttp&path=$uuid-xu&mode=auto#${sxname}Vless-xhttp-tls-UDP-$hostname"
echo "$vl_xu_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_xu_link"
echo
cludpxcpt(){
cat <<EOF
- name: ${sxname}Xhttp-UDP-$hostname
  type: vless
  server: $add
  port: $port_xu
  uuid: $uuid
  udp: true
  tls: true
  network: xhttp
  alpn:
    - h3
  servername: $sni
  client-fingerprint: chrome
  skip-cert-verify: $msins
$clash_tls_pin
  xhttp-opts:
    path: "$uuid-xu"
    mode: auto
EOF
}
cludpxcpt1(){
echo "- ${sxname}Xhttp-UDP-$hostname"
}
fi
if grep reality-vision "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-tcp-reality-enc 】节点信息如下："
port_vl_re=$(cat "$HOME/agsbx/port_vl_re")
vl_link="vless://$uuid@$server_ip:$port_vl_re?encryption=$enkey&flow=xtls-rprx-vision&security=reality&sni=$ym_vl_re&fp=chrome&pbk=$public_key_x&sid=$short_id_x&type=tcp&headerType=none#${sxname}vl-reality-enc-$hostname"
echo "$vl_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vl_link"
echo
clvlpt(){
cat <<EOF
- name: ${sxname}vless-reality-enc-$hostname               
  type: vless
  server: $server_ip                          
  port: $port_vl_re                                
  uuid: $uuid   
  network: tcp
  udp: true
  tls: true
  flow: xtls-rprx-vision
  encryption: "$enkey"
  servername: $ym_vl_re                 
  reality-opts: 
    public-key: $public_key_x    
    short-id: $short_id_x
    support-x25519mlkem768: true
  client-fingerprint: chrome
EOF
}
clvlpt1(){
echo "- ${sxname}vless-reality-enc-$hostname"
}
fi
if grep ss-2022 "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Shadowsocks-2022 】节点信息如下："
port_ss=$(cat "$HOME/agsbx/port_ss")
ss_link="ss://$(echo -n "2022-blake3-aes-128-gcm:$sskey@$server_ip:$port_ss" | base64 -w0)#${sxname}Shadowsocks-2022-$hostname"
echo "$ss_link" >> "$HOME/agsbx/jhsub.txt"
echo "$ss_link"
echo
sbsspt(){
cat <<EOF
{
       "type": "shadowsocks",
       "tag": "${sxname}Shadowsocks-2022-$hostname",
       "server": "$server_ip",
       "server_port": $port_ss,
       "method": "2022-blake3-aes-128-gcm",
       "password": "$sskey",
       "udp_over_tcp": {
        "enabled": true,
        "version": 2
      }
     },
EOF
}
sbsspt1(){
echo "\"${sxname}Shadowsocks-2022-$hostname\","
}
clsspt(){
cat <<EOF
- name: ${sxname}Shadowsocks-2022-$hostname
  type: ss
  server: $server_ip
  port: $port_ss
  cipher: 2022-blake3-aes-128-gcm
  password: "$sskey"
  udp: true
  udp-over-tcp: true
  udp-over-tcp-version: 2
EOF
}
clsspt1(){
echo "- ${sxname}Shadowsocks-2022-$hostname"
}
fi
if grep snellv "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Snell-V6 】节点信息如下："
port_sn=$(cat "$HOME/agsbx/port_sn")
sn1_link="snell://$uuid@$server_ip:$port_sn?version=6&reuse=true&mode=default#${sxname}Snell-V6-$hostname"
sn2_link="snell://$(echo -n "chacha20-ietf-poly1305:$uuid@$server_ip:$port_sn" | base64 -w0)?tfo=1&version=6&reuse=1&mode=default&udp=1#${sxname}Snell-V6-$hostname"
echo "$sn1_link" >> "$HOME/agsbx/jhsub.txt"
echo "$sn2_link" >> "$HOME/agsbx/jhsub.txt"
echo "Snell-V6必要参数仅三个，可手动填写至客户端"
echo "客户端地址：$server_ip"
echo "客户端端口：$port_sn"
echo "客户端密码：$uuid"
echo "版本号选择：6"
echo
echo "安卓Throne客户端单节点分享："
echo "$sn1_link"
echo
echo "苹果Shadowrocket小火箭单节点分享："
echo "$sn2_link"
echo
sbsnpt(){
cat <<EOF
{
  "type": "snell",
  "tag": "${sxname}Snell-V6-$hostname",
  "server": "$server_ip",
  "server_port": $port_sn,
  "version": 6,
  "psk": "$uuid",
  "mode": "default",
  "reuse": true
     },
EOF
}
sbsnpt1(){
echo "\"${sxname}Snell-V6-$hostname\","
}
clsnpt(){
cat <<EOF
- name: ${sxname}Snell-V6-$hostname
  type: snell
  server: $server_ip
  port: $port_sn
  psk: "$uuid"
  version: 6
  mode: default
  udp: true
  reuse: true
EOF
}
clsnpt1(){
echo "- ${sxname}Snell-V6-$hostname"
}
fi
if grep vmess-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Vmess-ws 】节点信息如下："
port_vm_ws=$(cat "$HOME/agsbx/port_vm_ws")
vm_link="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vm-ws-$hostname\", \"add\": \"$server_ip\", \"port\": \"$port_vm_ws\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"www.bing.com\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vm_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vm_link"
echo
sbvmpt(){
cat <<EOF
{
            "server": "$server_ip",
            "server_port": $port_vm_ws,
            "tag": "${sxname}vmess-$hostname",
            "tls": {
                "enabled": false,
                "server_name": "www.bing.com",
                "insecure": false,
                "utls": {
                    "enabled": true,
                    "fingerprint": "chrome"
                }
            },
            "transport": {
                "headers": {
                    "Host": [
                        "www.bing.com"
                    ]
                },
                "path": "$uuid-vm",
                "type": "ws"
            },
            "type": "vmess",
            "security": "auto",
            "uuid": "$uuid"
        },
EOF
}
sbvmpt1(){
echo "\"${sxname}vmess-$hostname\","
}
clvmpt(){
cat <<EOF
- name: ${sxname}vmess-ws-$hostname                         
  type: vmess
  server: $server_ip                        
  port: $port_vm_ws                                     
  uuid: $uuid       
  alterId: 0
  cipher: auto
  udp: true
  tls: false
  network: ws
  servername: www.bing.com                    
  ws-opts:
    path: "$uuid-vm"                             
    headers:
      Host: www.bing.com
EOF
}
clvmpt1(){
echo "- ${sxname}vmess-ws-$hostname"
}
if [ -f "$HOME/agsbx/cdnym" ]; then
echo "💣【 Vmess-ws-cdn 】节点信息如下："
echo "注：默认地址 www.shopify.com 可自行更换优选IP域名，如是回源端口需手动修改443或者80系端口"
vm_cdn_link="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vm-ws-cdn-$hostname\", \"add\": \"www.shopify.com\", \"port\": \"$port_vm_ws\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$xvvmcdnym\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vm_cdn_link" >> "$HOME/agsbx/jhsub.txt"
echo "$vm_cdn_link"
echo
fi
fi
if grep naive-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Naiveproxy 】节点信息如下："
port_nv=$(cat "$HOME/agsbx/port_nv")
nv1_link="naive+https://$uuid:$uuid@$(cat /root/ygkkkca/ca.log 2>/dev/null):$port_nv?security=tls&sni=$(cat /root/ygkkkca/ca.log 2>/dev/null)&insecure=0&allowInsecure=0#${sxname}naive-h2-$hostname"
nv2_link="naive+quic://$uuid:$uuid@$(cat /root/ygkkkca/ca.log 2>/dev/null):$port_nv?congestion_control=bbr&security=tls&sni=$(cat /root/ygkkkca/ca.log 2>/dev/null)&insecure=0&allowInsecure=0#${sxname}naive-h3-$hostname"
nv3_link="http2://$uuid:$uuid@$(cat /root/ygkkkca/ca.log 2>/dev/null):$port_nv?security=tls&sni=$(cat /root/ygkkkca/ca.log 2>/dev/null)&insecure=0&allowInsecure=0&padding=1&tfo=1#${sxname}naive-h2-$hostname"
nv4_link="http3://$uuid:$uuid@$(cat /root/ygkkkca/ca.log 2>/dev/null):$port_nv?security=tls&sni=$(cat /root/ygkkkca/ca.log 2>/dev/null)&insecure=0&allowInsecure=0&padding=1&tfo=1#${sxname}naive-h3-$hostname"
echo "$nv1_link" >> "$HOME/agsbx/jhsub.txt"
echo "$nv2_link" >> "$HOME/agsbx/jhsub.txt"
echo "$nv3_link" >> "$HOME/agsbx/jhsub.txt"
echo "$nv4_link" >> "$HOME/agsbx/jhsub.txt"
echo "V2rayN/Karing/Throne单节点分享："
echo "$nv1_link" 
echo "$nv2_link"
echo
echo "Shadowrocket小火箭单节点分享："
echo "$nv3_link"
echo "$nv4_link"
echo
sbnvpt(){
cat <<EOF
         {
            "type": "naive",
            "tag": "${sxname}naive-h3-$hostname",
            "server": "$(cat /root/ygkkkca/ca.log 2>/dev/null)",
            "server_port": $port_nv,
            "username": "$uuid",
            "password": "$uuid",
            "udp_over_tcp": false,
            "quic": true,
            "quic_congestion_control": "bbr",
            "tls": {
                "enabled": true,
                "insecure": false,
                "server_name": "$(cat /root/ygkkkca/ca.log 2>/dev/null)"
            }
         },
		 {
            "type": "naive",
            "tag": "${sxname}naive-h2-$hostname",
            "server": "$(cat /root/ygkkkca/ca.log 2>/dev/null)",
            "server_port": $port_nv,
            "username": "$uuid",
            "password": "$uuid",
            "udp_over_tcp": true,
            "quic": false,
            "tls": {
                "enabled": true,
                "insecure": false,
                "server_name": "$(cat /root/ygkkkca/ca.log 2>/dev/null)"
            }
         },
EOF
}
sbnvpt1(){
echo "\"${sxname}naive-h3-$hostname\","
echo "\"${sxname}naive-h2-$hostname\","
}
fi
if grep anytls-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 AnyTLS 】节点信息如下："
port_an=$(cat "$HOME/agsbx/port_an")
an_link="anytls://$uuid@$add:$port_an?sni=$sni&insecure=$jhins&allowInsecure=$jhins#${sxname}anytls-$hostname"
echo "$an_link" >> "$HOME/agsbx/jhsub.txt"
echo "$an_link"
echo
sbanpt(){
cat <<EOF
         {
            "type": "anytls",
            "tag": "${sxname}anytls-$hostname",
            "server": "$add",
            "server_port": $port_an,
            "password": "$uuid",
            "idle_session_check_interval": "30s",
            "idle_session_timeout": "30s",
            "min_idle_session": 5,
            "tls": {
                "enabled": true,
                "insecure": false,
                $sb_tls_pin
                "server_name": "$sni"
            }
         },
EOF
}
sbanpt1(){
echo "\"${sxname}anytls-$hostname\","
}
clanpt(){
cat <<EOF
- name: ${sxname}anytls-$hostname
  type: anytls
  server: $add
  port: $port_an
  password: $uuid
  client-fingerprint: chrome
  udp: true
  idle-session-check-interval: 30
  idle-session-timeout: 30
  sni: $sni
  skip-cert-verify: $msins
$clash_tls_pin
EOF
}
clanpt1(){
echo "- ${sxname}anytls-$hostname"
}
fi
if grep anyreality-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Any-Reality 】节点信息如下："
port_ar=$(cat "$HOME/agsbx/port_ar")
ar_link="anytls://$uuid@$server_ip:$port_ar?security=reality&sni=$ym_vl_re&fp=chrome&pbk=$public_key_s&sid=$short_id_s&type=tcp&headerType=none#${sxname}any-reality-$hostname"
echo "$ar_link" >> "$HOME/agsbx/jhsub.txt"
echo "$ar_link"
echo
sbarpt(){
cat <<EOF
    {
        "type": "anytls",
        "tag": "${sxname}any-reality-$hostname",
        "server": "$server_ip",
        "server_port": $port_ar,
        "password": "$uuid",
        "idle_session_check_interval": "30s",
        "idle_session_timeout": "30s",
        "min_idle_session": 5,
        "tls": {
        "enabled": true,
        "server_name": "$ym_vl_re",
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        },
      "reality": {
          "enabled": true,
          "public_key": "$public_key_s",
          "short_id": "$short_id_s"
        }
      }
         },
EOF
}
sbarpt1(){
echo "\"${sxname}any-reality-$hostname\","
}
fi
if grep -q 'hy2-sb' "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Hysteria2 】节点信息如下："
if ! grep -A 14 'hy2-sb' "$HOME/agsbx/sb.json" | grep -q 'ygkkkca'; then
sha=$(cat "$HOME/agsbx/SHA256.txt")
shamy="&pinSHA256=$sha"
#ains="&insecure=1&allowInsecure=1"
fi
port_hy2=$(cat "$HOME/agsbx/port_hy2")
hy2_ports=$(iptables -t nat -nL --line 2>/dev/null | grep -w "$port_hy2" | awk '{print $8}' | sed 's/dpts://; s/dpt://' | tr '\n' ',' | sed 's/,$//')
if [ -n "$hy2_ports" ] || [ -n "$hyjpt" ]; then
echo "Hysteria2跳跃端口已开启：$hy2_ports"
cmhy2pt=$(echo $hy2_ports | tr ':' '-')
hyps="&mport=$cmhy2pt"
sbhy2pt=$(echo "$hy2_ports" | grep -o '[0-9]\+:[0-9]\+' | sed 's/.*/"&"/' | paste -sd,)
sbhy2ports(){
    cat <<EOF
  "server_ports": [ $sbhy2pt ],
EOF
}
else
hyps=
fi
#hy2_link="hysteria2://$uuid@$server_ip:$port_hy2?security=tls&alpn=h3&insecure=1&allowInsecure=1$hyps&sni=www.bing.com#${sxname}hy2-$hostname"
hy2_link="hysteria2://$uuid@$add:$port_hy2?security=tls&alpn=h3$ains$hyps&sni=$sni$shamy#${sxname}hy2-$hostname"
echo "$hy2_link" >> "$HOME/agsbx/jhsub.txt"
echo "$hy2_link"
echo
sbhypt(){
cat <<EOF
    {
        "type": "hysteria2",
        "tag": "${sxname}hy2-$hostname",
        "server": "$add",
        "server_port": $port_hy2,
$(sbhy2ports 2>/dev/null)
        "password": "$uuid",
        "tls": {
            "enabled": true,
            "server_name": "$sni",
            "insecure": false,
                $sb_tls_pin
            "alpn": [
                "h3"
            ]
        }
    },
EOF
}
sbhypt1(){
echo "\"${sxname}hy2-$hostname\","
}
clhypt(){
cat <<EOF
- name: ${sxname}hysteria2-$hostname                            
  type: hysteria2                                      
  server: $add                              
  port: $port_hy2
  ports: $cmhy2pt
  password: $uuid                          
  alpn:
    - h3
  sni: $sni                               
  skip-cert-verify: $msins
$clash_tls_pin
  fast-open: true
EOF
}
clhypt1(){
echo "- ${sxname}hysteria2-$hostname"
}
fi
if grep tuic5-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Tuic 】节点信息如下："
port_tu=$(cat "$HOME/agsbx/port_tu")
tuic5_link="tuic://$uuid:$uuid@$add:$port_tu?congestion_control=bbr&udp_relay_mode=native&alpn=h3&sni=$sni&insecure=$jhins&allowInsecure=$jhins&allow_insecure=$jhins#${sxname}tuic-$hostname"
echo "$tuic5_link" >> "$HOME/agsbx/jhsub.txt"
echo "$tuic5_link"
echo
sbtupt(){
cat <<EOF
        {
            "type":"tuic",
            "tag": "${sxname}tuic5-$hostname",
            "server": "$add",
            "server_port": $port_tu,
            "uuid": "$uuid",
            "password": "$uuid",
            "congestion_control": "bbr",
            "udp_relay_mode": "native",
            "udp_over_stream": false,
            "zero_rtt_handshake": false,
            "heartbeat": "10s",
            "tls":{
                "enabled": true,
                "server_name": "$sni",
                "insecure": false,
                $sb_tls_pin
                "alpn": [
                    "h3"
                ]
            }
        },
EOF
}
sbtupt1(){
echo "\"${sxname}tuic5-$hostname\","
}
cltupt(){
cat <<EOF
- name: ${sxname}tuic5-$hostname                            
  server: $add                      
  port: $port_tu                                    
  type: tuic
  uuid: $uuid       
  password: $uuid   
  alpn: [h3]
  disable-sni: true
  reduce-rtt: true
  udp-relay-mode: native
  congestion-controller: bbr
  sni: $sni                                
  skip-cert-verify: $msins
$clash_tls_pin
EOF
}
cltupt1(){
echo "- ${sxname}tuic5-$hostname"
}
fi
if grep socks5-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Socks5 】客户端信息如下："
port_so=$(cat "$HOME/agsbx/port_so")
echo "请配合其他应用内置代理使用，勿做节点直接使用"
echo "客户端地址：$server_ip"
echo "客户端端口：$port_so"
echo "客户端用户名：$uuid"
echo "客户端密码：$uuid"
echo
fi
argodomain=$(cat "$HOME/agsbx/sbargoym.log" 2>/dev/null)
[ -z "$argodomain" ] && argodomain=$(agsbx_quick_domain)
if [ -n "$argodomain" ]; then
vlvm=$(cat $HOME/agsbx/vlvm 2>/dev/null)
if grep -q "quic" "$HOME/agsbx/cftupr.log"; then tu="(UDP)"; else tu="(TCP)"; fi
if [ "$vlvm" = "Vmess" ]; then
vlvmvx='Vmess-ws'
vmatls_link1="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo${tu}-$hostname-443\", \"add\": \"$cdnip1\", \"port\": \"443\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link1" >> "$HOME/agsbx/jhsub.txt"
vma_link7="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo${tu}-$hostname-80\", \"add\": \"$cdnip2\", \"port\": \"80\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link7" >> "$HOME/agsbx/jhsub.txt"
sbvmargopt(){
cat <<EOF
{
            "server": "$cdnip1",
            "server_port": 443,
            "tag": "${sxname}vmess-ws-tls-argo${tu}-$hostname-443",
            "tls": {
                "enabled": true,
                "server_name": "$argodomain",
                "insecure": false,
                "utls": {
                    "enabled": true,
                    "fingerprint": "chrome"
                }
            },
            "transport": {
                "headers": {
                    "Host": [
                        "$argodomain"
                    ]
                },
                "path": "$uuid-vm",
                "type": "ws"
            },
            "type": "vmess",
            "security": "auto",
            "uuid": "$uuid"
        },
{
            "server": "$cdnip2",
            "server_port": 80,
            "tag": "${sxname}vmess-ws-argo${tu}-$hostname-80",
            "tls": {
                "enabled": false,
                "server_name": "$argodomain",
                "insecure": false,
                "utls": {
                    "enabled": true,
                    "fingerprint": "chrome"
                }
            },
            "transport": {
                "headers": {
                    "Host": [
                        "$argodomain"
                    ]
                },
                "path": "$uuid-vm",
                "type": "ws"
            },
            "type": "vmess",
            "security": "auto",
            "uuid": "$uuid"
        },
EOF
}
sbvmargopt1(){
echo "\"${sxname}vmess-ws-tls-argo${tu}-$hostname-443\","
echo "\"${sxname}vmess-ws-argo${tu}-$hostname-80\","
}
clvmargopt(){
cat <<EOF
- name: ${sxname}vmess-ws-tls-argo${tu}-$hostname-443                         
  type: vmess
  server: "$cdnip1"                       
  port: 443                                     
  uuid: $uuid       
  alterId: 0
  cipher: auto
  udp: true
  tls: true
  network: ws
  servername: $argodomain                    
  ws-opts:
    path: "$uuid-vm"                             
    headers:
      Host: $argodomain
- name: ${sxname}vmess-ws-argo${tu}-$hostname-80                         
  type: vmess
  server: "$cdnip2"                        
  port: 80                                     
  uuid: $uuid       
  alterId: 0
  cipher: auto
  udp: true
  tls: false
  network: ws
  servername: $argodomain                    
  ws-opts:
    path: "$uuid-vm"                             
    headers:
      Host: $argodomain
EOF
}
clvmargopt1(){
echo "- ${sxname}vmess-ws-tls-argo${tu}-$hostname-443"
echo "- ${sxname}vmess-ws-argo${tu}-$hostname-80"
}
elif [ "$vlvm" = "Vless" ]; then
vlvmvx='Vless-ws'
vwatls_link1="vless://$uuid@$cdnip1:443?encryption=$enkey&flow=xtls-rprx-vision&type=ws&host=$argodomain&path=$uuid-vw&security=tls&sni=$argodomain&fp=chrome&insecure=0&allowInsecure=0#${sxname}vless-ws-tls-argo${tu}-enc-vision-$hostname"
echo "$vwatls_link1" >> "$HOME/agsbx/jhsub.txt"
vwa_link2="vless://$uuid@$cdnip2:80?encryption=$enkey&flow=xtls-rprx-vision&type=ws&host=$argodomain&path=$uuid-vw&security=none#${sxname}vless-ws-argo${tu}-enc-vision-$hostname"
echo "$vwa_link2" >> "$HOME/agsbx/jhsub.txt"
clvlwsargoencpt(){
cat <<EOF
- name: ${sxname}vless-ws-tls-argo${tu}-enc-vision-$hostname-443
  type: vless
  server: "$cdnip1"
  port: 443
  uuid: "$uuid"
  encryption: "$enkey"
  flow: xtls-rprx-vision
  udp: true
  tls: true
  servername: "$argodomain"
  skip-cert-verify: false
  network: ws
  ws-opts:
    path: "$uuid-vw"
    headers:
      Host: "$argodomain"
- name: ${sxname}vless-ws-argo${tu}-enc-vision-$hostname-80
  type: vless
  server: "$cdnip2"
  port: 80
  uuid: "$uuid"
  encryption: "$enkey"
  flow: xtls-rprx-vision
  udp: true
  network: ws
  ws-opts:
    path: "$uuid-vw"
    headers:
      Host: "$argodomain"
EOF
}
clvlwsargoencpt1(){
echo "- ${sxname}vless-ws-tls-argo${tu}-enc-vision-$hostname-443"
echo "- ${sxname}vless-ws-argo${tu}-enc-vision-$hostname-80"
}
elif [ "$vlvm" = "Vlessx" ]; then
vlvmvx='Vless-xhttp'
vwatls_link1="vless://$uuid@$cdnip1:443?encryption=$enkey&flow=xtls-rprx-vision&type=xhttp&host=$argodomain&path=$uuid-vx&security=tls&sni=$argodomain&mode=auto&fp=chrome&insecure=0&allowInsecure=0#${sxname}vless-xhttp-tls-argo${tu}-enc-vision-$hostname"
echo "$vwatls_link1" >> "$HOME/agsbx/jhsub.txt"
vwa_link2="vless://$uuid@$cdnip2:80?encryption=$enkey&flow=xtls-rprx-vision&type=xhttp&host=$argodomain&mode=auto&path=$uuid-vx&security=none#${sxname}vless-xhttp-argo${tu}-enc-vision-$hostname"
echo "$vwa_link2" >> "$HOME/agsbx/jhsub.txt"
clvlxhargoencpt(){
cat <<EOF
- name: ${sxname}vless-xhttp-tls-argo${tu}-enc-vision-$hostname-443
  type: vless
  server: "$cdnip1"
  port: 443
  uuid: "$uuid"
  encryption: "$enkey"
  flow: xtls-rprx-vision
  udp: true
  tls: true
  servername: "$argodomain"
  skip-cert-verify: false
  network: xhttp
  xhttp-opts:
    path: "$uuid-vx"
    host: "$argodomain"
    mode: auto
- name: ${sxname}vless-xhttp-argo${tu}-enc-vision-$hostname-80
  type: vless
  server: "$cdnip2"
  port: 80
  uuid: "$uuid"
  encryption: "$enkey"
  flow: xtls-rprx-vision
  udp: true
  network: xhttp
  xhttp-opts:
    path: "$uuid-vx"
    host: "$argodomain"
    mode: auto
EOF
}
clvlxhargoencpt1(){
echo "- ${sxname}vless-xhttp-tls-argo${tu}-enc-vision-$hostname-443"
echo "- ${sxname}vless-xhttp-argo${tu}-enc-vision-$hostname-80"
}
fi
if [ -s "$HOME/agsbx/sbargotoken.log" ]; then
nametn="Argo：固定隧道"
fi
argoshow=$(
echo "Argo隧道端口正在使用$vlvmvx主协议端口：$(cat $HOME/agsbx/argoport.log 2>/dev/null)
Argo域名：$argodomain
$nametn

1、💣443端口的$vlvmvx-tls-argo节点(优选IP与443系端口随便换)
${vmatls_link1}${vwatls_link1}

2、💣80端口的$vlvmvx-argo节点(优选IP与80系端口随便换)
${vma_link7}${vwa_link2}
"
)
fi
get_func() {
local f=$1
if type "$f" >/dev/null 2>&1; then
local out
out=$($f)
[ -n "$out" ] && printf "%s\n" "$out"
fi
}
sbxy="$(get_func sbsnpt; get_func sbsspt; get_func sbanpt; get_func sbarpt; get_func sbvmpt; get_func sbhypt; get_func sbtupt; get_func sbnvpt; get_func sbvmargopt)"
clxy="$(get_func clsnpt; get_func clvlwsargoencpt; get_func clvlxhargoencpt; get_func clwsencpt; get_func clxhencpt; get_func clxhreaencpt; get_func cludpxcpt; get_func clxcpt; get_func clvlpt; get_func clsspt; get_func clanpt; get_func clvmpt; get_func clhypt; get_func cltupt; get_func clvmargopt)"
sbgz="$(get_func sbsnpt1; get_func sbsspt1; get_func sbanpt1; get_func sbarpt1; get_func sbvmpt1; get_func sbhypt1; get_func sbtupt1; get_func sbnvpt1; get_func sbvmargopt1)"
clgz="$({ get_func clsnpt1; get_func clvlwsargoencpt1; get_func clvlxhargoencpt1; get_func clwsencpt1; get_func clxhencpt1; get_func clxhreaencpt1; get_func cludpxcpt1; get_func clxcpt1; get_func clvlpt1; get_func clsspt1; get_func clanpt1; get_func clvmpt1; get_func clhypt1; get_func cltupt1; get_func clvmargopt1; } | sed '2,$s/^/    /')"
sbgz=$(printf "%s\n" "$sbgz" | sed '$ s/,$//')
if [ -n "$sbxy" ] && [ -n "$sbgz" ]; then
cat > "$HOME/agsbx/sbox.json" <<EOF
{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "http_clients": [
    {
      "tag": "rule-set-direct"
    }
  ],
  "dns": {
    "servers": [
      {
        "type": "fakeip",
        "tag": "fakeip",
        "inet4_range": "198.18.0.0/15",
        "inet6_range": "fc00::/18"
      },
      {
        "type": "udp",
        "tag": "dns-cn",
        "server": "223.5.5.5",
        "server_port": 53
      },
      {
        "type": "https",
        "tag": "dns-proxy",
        "server": "dns.google",
        "domain_resolver": "dns-cn",
        "detour": "proxy"
      }
    ],
    "rules": [
      {
        "rule_set": [
          "geosite-cn"
        ],
        "action": "route",
        "server": "dns-cn"
      },
      {
        "query_type": [
          "A",
          "AAAA"
        ],
        "action": "route",
        "server": "fakeip"
      }
    ],
    "final": "dns-proxy",
    "strategy": "prefer_ipv4",
    "cache_capacity": 8192,
    "optimistic": {
      "enabled": true,
      "timeout": "1h"
    },
    "timeout": "10s",
    "reverse_mapping": true
  },
  "inbounds": [
    {
      "type": "tun",
      "tag": "tun-in",
      "address": [
        "172.19.0.1/30",
        "fdfe:dcba:9876::1/126"
      ],
      "auto_route": true,
      "strict_route": true,
      "mtu": 1420
    }
  ],
  "outbounds": [
   $sbxy
    {
      "type": "selector",
      "tag": "proxy",
      "default": "auto",
      "outbounds": [
        "auto",
        $sbgz
      ]
    },
    {
      "type": "urltest",
      "tag": "auto",
      "outbounds": [
      $sbgz
      ],
      "url": "https://www.gstatic.com/generate_204",
      "interval": "10m",
      "tolerance": 30,
      "idle_timeout": "30m"
    },
    {
      "type": "direct",
      "tag": "direct"
    }
  ],
  "route": {
    "default_http_client": "rule-set-direct",
    "default_domain_resolver": "dns-cn",
    "auto_detect_interface": true,
    "rule_set": [
      {
        "tag": "geosite-cn",
        "type": "remote",
        "format": "binary",
        "url": "https://cdn.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@sing/geo/geosite/cn.srs"
      },
      {
        "tag": "geoip-cn",
        "type": "remote",
        "format": "binary",
        "url": "https://cdn.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@sing/geo/geoip/cn.srs"
      }
    ],
    "rules": [
      {
        "inbound": [
          "tun-in"
        ],
        "protocol": [
          "dns"
        ],
        "action": "hijack-dns"
      },
      {
        "clash_mode": "Global",
        "action": "route",
        "outbound": "proxy"
      },
      {
        "ip_is_private": true,
        "action": "route",
        "outbound": "direct"
      },
      {
        "rule_set": [
          "geosite-cn"
        ],
        "action": "route",
        "outbound": "direct"
      },
      {
        "rule_set": [
          "geoip-cn"
        ],
        "action": "route",
        "outbound": "direct"
      },
      {
        "clash_mode": "Direct",
        "action": "route",
        "outbound": "direct"
      },
      {
        "network": [
          "tcp",
          "udp"
        ],
        "port": 853,
        "action": "reject"
      }
    ],
    "final": "proxy"
  },
  "experimental": {
    "cache_file": {
      "enabled": true,
      "store_dns": true
    },
    "clash_api": {
      "external_controller": "127.0.0.1:9090",
      "external_ui": "ui",
      "default_mode": "Rule"
    }
  }
}
EOF

else
rm -f "$HOME/agsbx/sbox.json"
echo "当前协议没有 Sing-box 客户端配置，请使用节点链接或 Mihomo。"
fi
if [ -n "$clxy" ] && [ -n "$clgz" ]; then
cat > "$HOME/agsbx/clmi.yaml" <<EOF
port: 7890
allow-lan: true
mode: rule
log-level: info
unified-delay: true
dns:
  enable: true 
  listen: "0.0.0.0:1053"
  ipv6: true
  prefer-h3: false
  respect-rules: true
  use-system-hosts: false
  cache-algorithm: "arc"
  enhanced-mode: "fake-ip"
  fake-ip-range: "198.18.0.1/16"
  fake-ip-filter:
    - "+.lan"
    - "+.local"
    - "+.msftconnecttest.com"
    - "+.msftncsi.com"
    - "localhost.ptlogin2.qq.com"
    - "localhost.sec.qq.com"
    - "+.in-addr.arpa"
    - "+.ip6.arpa"
    - "time.*.com"
    - "time.*.gov"
    - "pool.ntp.org"
    - "localhost.work.weixin.qq.com"
  default-nameserver: ["223.5.5.5", "119.29.29.29"]
  nameserver:
    - "https://1.1.1.1/dns-query"
    - "https://8.8.8.8/dns-query"
  proxy-server-nameserver:
    - "https://223.5.5.5/dns-query"
    - "https://doh.pub/dns-query"

proxies:
$clxy

proxy-groups:
- name: 负载均衡
  type: load-balance
  url: https://www.gstatic.com/generate_204
  interval: 300
  strategy: round-robin
  proxies:
    $clgz
- name: 自动选择
  type: url-test
  url: https://www.gstatic.com/generate_204
  interval: 300
  tolerance: 50
  proxies:
    $clgz 
- name: 🌍选择代理节点
  type: select
  proxies:
    - 负载均衡                                         
    - 自动选择
    - DIRECT
    $clgz
rules:
  - GEOIP,LAN,DIRECT
  - GEOSITE,CN,DIRECT
  - GEOIP,CN,DIRECT
  - MATCH,🌍选择代理节点
EOF
else
rm -f "$HOME/agsbx/clmi.yaml"
echo "当前协议没有 Mihomo 客户端配置，请使用节点链接或 Sing-box。"
fi
echo "---------------------------------------------------------"
echo "$argoshow"
echo
if [ -s "$HOME/agsbx/subport.log" ]; then
showsubport=$(cat "$HOME/agsbx/subport.log")
showsubtoken=$(cat "$HOME/agsbx/subtoken.log" 2>/dev/null)
subscription_url=$(cat "$HOME/agsbx/suburl.log" 2>/dev/null)
[ -n "$subscription_url" ] || subscription_url="http://$(cat "$HOME/agsbx/server_ip.log" 2>/dev/null):$showsubport"
subscription_url="${subscription_url%/}/$showsubtoken"
echo "**********************************************************"
[ ! -s "$HOME/agsbx/clmi.yaml" ] || echo "Clash/Mihomo订阅：$subscription_url/clmi.yaml"
[ ! -s "$HOME/agsbx/sbox.json" ] || echo "Sing-box订阅：$subscription_url/sbox.json"
echo "节点链接订阅：$subscription_url/jhsub.txt"
subscription_pid_matches "$(cat "$HOME/agsbx/httpd.pid" 2>/dev/null)" || echo "订阅服务未运行，可用 agsbx res 恢复"
echo "**********************************************************"
fi
echo
echo "---------------------------------------------------------"
echo "聚合节点信息，请进入 $HOME/agsbx/jhsub.txt 文件目录查看或者运行 cat $HOME/agsbx/jhsub.txt 查看"
echo "========================================================="
echo "相关快捷方式如下：(首次安装成功后需重连SSH，agsbx快捷方式才可生效；如未生效，请使用主脚本)"
showmode
}
cleandel(){
local component result=0
for component in xray sing-box argo; do agsbx_runtime "$component" remove || result=1; done
if declare -F stop_subscription_httpd >/dev/null; then stop_subscription_httpd || result=1; fi
[ "$result" -eq 0 ] || return "$result"
agsbx_persistence remove || return 1
agsbx_hy2_nat remove || return 1
rm -f "$HOME/bin/agsbx"
}
xrestart(){ agsbx_runtime xray restart; }
sbrestart(){ agsbx_runtime sing-box restart; }
arrestart(){ agsbx_runtime argo restart; }
warp_prepared=no
validate_subscription_input || exit 1
if [ "$1" = "update" ]; then
install_manager update || exit 1
echo "管理脚本已更新，协议和节点配置保持不变"
exit
elif [ "$1" = "sub" ]; then
configure_subscription || exit 1
cip
exit
elif [ "$1" = "del" ]; then
cleandel || exit 1
rm -rf "$HOME/agsbx" "$HOME/websbx"
echo "卸载完成"
echo "欢迎继续使用甬哥侃侃侃ygkkk的Argosbx一键无交互小钢炮脚本💣" && sleep 2
echo
showmode
exit
elif [ "$1" = "rep" ]; then
warpsx || exit 1
cleandel || exit 1
rm -rf "$HOME/agsbx"/{sb.json,xr.json,sbargoym.log,sbargotoken.log,argo.log,argoport.log,cdnym,name}
echo "Argosbx重置协议完成，开始更新相关协议变量……" && sleep 2
echo
elif [ "$1" = "list" ]; then
cip
exit
elif [ "$1" = "upx" ]; then
agsbx_update_core xray xray || exit 1
echo "Xray内核更新完成" && sleep 2 && cip
exit
elif [ "$1" = "ups" ]; then
agsbx_update_core sing-box sing-box || exit 1
echo "Sing-box内核更新完成" && sleep 2 && cip
exit
elif [ "$1" = "upa" ]; then
agsbx_update_core cloudflared argo || exit 1
echo "Cloudflared-argo内核更新完成" && sleep 2 && cip
exit
elif [ "$1" = "stop" ]; then
: > "$HOME/agsbx/stopped"
result=0
for component in xray sing-box argo; do agsbx_runtime "$component" stop || result=1; done
if declare -F stop_subscription_httpd >/dev/null; then stop_subscription_httpd || result=1; fi
[ "$result" -ne 0 ] || echo "Argosbx 已停止；运行 agsbx res 恢复。"
exit "$result"
elif [ "$1" = "start" ]; then
[ ! -e "$HOME/agsbx/stopped" ] || exit 0
agsbx_restore start || exit 1
agsbx_refresh_quick
exit $?
elif [ "$1" = "res" ]; then
rm -f "$HOME/agsbx/stopped"
agsbx_restore restart || { echo "部分组件未能重启，请检查配置或日志。" >&2; exit 1; }
echo "重启完成"
agsbx_refresh_quick display
exit $?
fi
if [ ! -s "$HOME/agsbx/sb.json" ] && [ ! -s "$HOME/agsbx/xr.json" ]; then
[ "${warp_prepared:-}" = yes ] || warpsx || exit 1
rm -f "$HOME/agsbx/stopped"
for component in xray sing-box argo; do agsbx_runtime "$component" stop || exit 1; done
if [ -n "$( (command -v curl >/dev/null 2>&1 && curl -fs6m5 "$v46url" 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -6 -qO- --tries=2 "$v46url" 2>/dev/null) )" ]; then
sendip="2606:4700:d0::a29f:c001"
xendip="[2606:4700:d0::a29f:c001]"
else
sendip="162.159.192.1"
xendip="162.159.192.1"
fi
echo "VPS系统：$op"
echo "CPU架构：$cpu"
echo "Argosbx脚本未安装，开始安装…………" && sleep 1
if [ -n "$oap" ]; then
echo "已选择 oap：开放 IPv4 filter 表全部端口并关闭 SELinux 强制模式；将清除现有 filter 规则。"
setenforce 0 >/dev/null 2>&1
iptables -P INPUT ACCEPT >/dev/null 2>&1
iptables -P FORWARD ACCEPT >/dev/null 2>&1
iptables -P OUTPUT ACCEPT >/dev/null 2>&1
iptables -F >/dev/null 2>&1
netfilter-persistent save >/dev/null 2>&1
echo
echo "iptables执行开放所有端口"
fi
if [ -n "$alns" ] && [ ! -s "/root/ygkkkca/private.key" ]; then
bash <(curl -Ls https://raw.githubusercontent.com/yonggekkk/acme-yg/main/acme.sh)
fi
echo
if [ -n "$alns" ] && [ -s "/root/ygkkkca/private.key" ]; then
certificateHTA="/root/ygkkkca/cert.crt"
keyHTA="/root/ygkkkca/private.key"
echo "HY2/TUIC/Naive/Anytls/Xhttp-tls将使用IP证书或域名证书的TLS"
else
if [ -n "$hyp$tup$anp$xcp$xup" ]; then ensure_local_certificate || exit 1; fi
certificateHTA="$HOME/agsbx/cert.crt"
keyHTA="$HOME/agsbx/private.key"
echo "HY2/TUIC/Anytls/Xhttp-tls将使用自签证书的TLS"
fi
ins || exit 1
if [ -n "$sub" ] || [ -n "${suburl:-}" ]; then
configure_subscription || exit 1
elif [ -s "$HOME/agsbx/subport.log" ]; then
start_subscription_httpd || exit 1
fi
if [ -n "$hyjpt" ] && [ -n "$hyp" ]; then
echo "设置Hysteria2协议的跳跃端口：$hyjpt"
agsbx_hy2_nat install "$(cat "$HOME/agsbx/port_hy2")" "$hyjpt" || echo "部分跳跃端口规则未能保存；原节点端口仍可使用。" >&2
fi
cip
echo
else
echo "Argosbx脚本已安装"
echo
argosbxstatus
echo
echo "相关快捷方式如下："
showmode
exit
fi
