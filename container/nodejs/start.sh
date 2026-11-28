#!/bin/sh
export LANG=en_US.UTF-8
umask 077
[ -z "${warp:-}" ] || wap=yes
export uuid=${uuid}
export vlpt=${vlpt}
export vmpt=${vmpt}
export vwpt=${vwpt}
export hypt=${hypt}
export tupt=${tupt}
export xhpt=${xhpt}
export vxpt=${vxpt}
export anpt=${anpt}
export arpt=${arpt}
export sspt=${sspt}
export sopt=${sopt}
export reym=${reym}
export cdnym=${cdnym}
export argo=${argo}
export agn=${agn}
export agk=${agk}
export ippz=${ippz}
export warp=${warp}
export name=${name}
v46url="https://icanhazip.com"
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
echo "ArgoSBX-Pre：https://github.com/Pretic/ArgoSBX-Pre"
echo "---------------------------------------------------------"
echo
}
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
echo "甬哥Github项目 ：github.com/yonggekkk"
echo "甬哥Blogger博客 ：ygkkk.blogspot.com"
echo "甬哥YouTube频道 ：www.youtube.com/@ygkkk"
echo "Argosbx一键无交互小钢炮脚本💣"
echo "当前版本：V25.11.20"
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
hostname=$(uname -a | awk '{print $2}')
op=$(cat /etc/redhat-release 2>/dev/null || cat /etc/os-release 2>/dev/null | grep -i pretty_name | cut -d \" -f2)
[ -z "$(systemd-detect-virt 2>/dev/null)" ] && vi=$(virt-what 2>/dev/null) || vi=$(systemd-detect-virt 2>/dev/null)
case $(uname -m) in
aarch64) cpu=arm64;;
x86_64) cpu=amd64;;
*) echo "目前脚本不支持$(uname -m)架构" && exit
esac
agsbx_configure_dns64 || exit 1
mkdir -p "$HOME/agsbx"
chmod 700 "$HOME/agsbx"
v4v6(){
v4=$( (command -v curl >/dev/null 2>&1 && curl -fs4m5 "$v46url" 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -4 --tries=2 -qO- "$v46url" 2>/dev/null) )
v6=$( (command -v curl >/dev/null 2>&1 && curl -fs6m5 "$v46url" 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -6 --tries=2 -qO- "$v46url" 2>/dev/null) )
v4dq=$( (command -v curl >/dev/null 2>&1 && curl -fs4m5 https://ip.fm | sed -E 's/.*Location: ([^,]+(, [^,]+)*),.*/\1/' 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -4 --tries=2 -qO- https://ip.fm | grep '<span class="has-text-grey-light">Location:' | tail -n1 | sed -E 's/.*>Location: <\/span>([^<]+)<.*/\1/' 2>/dev/null) )
v6dq=$( (command -v curl >/dev/null 2>&1 && curl -fs6m5 https://ip.fm | sed -E 's/.*Location: ([^,]+(, [^,]+)*),.*/\1/' 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -6 --tries=2 -qO- https://ip.fm | grep '<span class="has-text-grey-light">Location:' | tail -n1 | sed -E 's/.*>Location: <\/span>([^<]+)<.*/\1/' 2>/dev/null) )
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
if [ -z "$wap" ]; then
s1outtag=direct; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"';
else
case "$warp" in
""|sx|xs) s1outtag=warp-out; s2outtag=warp-out; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"' ;;
s ) s1outtag=warp-out; s2outtag=warp-out; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"' ;;
s4) s1outtag=warp-out; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"0.0.0.0/0"' ;;
s6) s1outtag=warp-out; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0"' ;;
x ) s1outtag=direct; s2outtag=direct; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"' ;;
x4) s1outtag=direct; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"' ;;
x6) s1outtag=direct; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"::/0", "0.0.0.0/0"' ;;
s4x4|x4s4) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"0.0.0.0/0"' ;;
s4x6|x6s4) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"0.0.0.0/0"' ;;
s6x4|x4s6) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"::/0"' ;;
s6x6|x6s6) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"::/0"' ;;
sx4|x4s) s1outtag=warp-out; s2outtag=warp-out; x1outtag=warp-out; x2outtag=direct; xip='"0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"' ;;
sx6|x6s) s1outtag=warp-out; s2outtag=warp-out; x1outtag=warp-out; x2outtag=direct; xip='"::/0"'; sip='"::/0", "0.0.0.0/0"' ;;
xs4|s4x) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"0.0.0.0/0"' ;;
xs6|s6x) s1outtag=warp-out; s2outtag=direct; x1outtag=warp-out; x2outtag=warp-out; xip='"::/0", "0.0.0.0/0"'; sip='"::/0"' ;;
* ) s1outtag=direct; s2outtag=direct; x1outtag=direct; x2outtag=direct; xip='"::/0", "0.0.0.0/0"'; sip='"::/0", "0.0.0.0/0"' ;;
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
case "$warp" in *x4*) xryx='ForceIPv4v6' ;; *x*) xryx='ForceIPv6v4' ;; *) xryx='ForceIPv4v6' ;; esac
elif [ "$v4_ok" = true ] && [ "$v6_ok" != true ]; then
case "$warp" in *s4*) sbyx='ipv4_only' ;; *) sbyx='prefer_ipv6' ;; esac
case "$warp" in *x4*) xryx='ForceIPv4' ;; *x*) xryx='ForceIPv6v4' ;; *) xryx='ForceIPv4v6' ;; esac
elif [ "$v4_ok" != true ] && [ "$v6_ok" = true ]; then
case "$warp" in *s6*) sbyx='ipv6_only' ;; *) sbyx='prefer_ipv4' ;; esac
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
agsbx_download_core xray "$HOME/agsbx/xray" || return 1
fi
cat > "$HOME/agsbx/xr.json" <<EOF
{
  "log": {
  "loglevel": "none"
  },
  "dns": {
    "servers": [
      "${xsdns}"
      ]
   },
  "inbounds": [
EOF
insuuid
if [ -n "$xhpt" ] || [ -n "$vlpt" ]; then
if [ -z "$reym" ]; then
reym=apple.com
fi
echo "$reym" > "$HOME/agsbx/reym"
echo "Reality域名：$reym"
if [ ! -e "$HOME/agsbx/xrk/private_key" ]; then
key_pair=$("$HOME/agsbx/xray" x25519) || { echo "Reality 密钥生成失败" >&2; return 1; }
private_key=$(printf '%s\n' "$key_pair" | awk -F':' '/^PrivateKey/{print $2; exit}' | xargs)
public_key=$(printf '%s\n' "$key_pair" | awk -F':' '/^Password/{print $2; exit}' | xargs)
if [[ ! "$private_key" =~ ^[A-Za-z0-9_-]{43}$ ]] || [[ ! "$public_key" =~ ^[A-Za-z0-9_-]{43}$ ]]; then
echo "Reality 密钥输出无效" >&2; return 1
fi
short_id=$(date +%s%N | sha256sum | cut -c 1-8)
echo "$private_key" > "$HOME/agsbx/xrk/private_key"
echo "$public_key" > "$HOME/agsbx/xrk/public_key"
echo "$short_id" > "$HOME/agsbx/xrk/short_id"
fi
private_key_x=$(cat "$HOME/agsbx/xrk/private_key") || return 1
public_key_x=$(cat "$HOME/agsbx/xrk/public_key" 2>/dev/null) || public_key_x=
if [[ ! "$public_key_x" =~ ^[A-Za-z0-9_-]{43}$ ]]; then
key_pair=$("$HOME/agsbx/xray" x25519 -i "$private_key_x") || { echo "Reality 公钥无法从现有私钥恢复" >&2; return 1; }
public_key_x=$(printf '%s\n' "$key_pair" | awk -F':' '/^Password/{print $2; exit}' | xargs)
if [[ ! "$public_key_x" =~ ^[A-Za-z0-9_-]{43}$ ]]; then
echo "Reality 公钥恢复输出无效" >&2; return 1
fi
printf '%s\n' "$public_key_x" > "$HOME/agsbx/xrk/public_key" || return 1
fi
short_id_x=$(cat "$HOME/agsbx/xrk/short_id")
fi
if [ -n "$xhpt" ] || [ -n "$vxpt" ] || [ -n "$vwpt" ]; then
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

if [ -n "$xhpt" ]; then
if [ -z "$xhpt" ] && [ ! -e "$HOME/agsbx/xhpt" ]; then
xhpt=$(shuf -i 10000-65535 -n 1)
echo "$xhpt" > "$HOME/agsbx/xhpt"
elif [ -n "$xhpt" ]; then
echo "$xhpt" > "$HOME/agsbx/xhpt"
fi
xhpt=$(cat "$HOME/agsbx/xhpt")
echo "Vless-xhttp-reality-v端口：$xhpt"
cat >> "$HOME/agsbx/xr.json" <<EOF
    {
      "tag":"xhttp-reality",
      "listen": "::",
      "port": ${xhpt},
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
          "target": "${reym}:443",
          "serverNames": [
            "${reym}"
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
fi
if [ -n "$vxpt" ]; then
if [ -z "$vxpt" ] && [ ! -e "$HOME/agsbx/vxpt" ]; then
vxpt=$(shuf -i 10000-65535 -n 1)
echo "$vxpt" > "$HOME/agsbx/vxpt"
elif [ -n "$vxpt" ]; then
echo "$vxpt" > "$HOME/agsbx/vxpt"
fi
vxpt=$(cat "$HOME/agsbx/vxpt")
echo "Vless-xhttp-enc端口：$vxpt"
if [ -n "$cdnym" ]; then
echo "$cdnym" > "$HOME/agsbx/cdnym"
echo "80系CDN或者回源CDN的host域名 (确保IP已解析在CF域名)：$cdnym"
fi
cat >> "$HOME/agsbx/xr.json" <<EOF
    {
      "tag":"vless-xhttp",
      "listen": "::",
      "port": ${vxpt},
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
fi
if [ -n "$vwpt" ]; then
if [ -z "$vwpt" ] && [ ! -e "$HOME/agsbx/vwpt" ]; then
vwpt=$(shuf -i 10000-65535 -n 1)
echo "$vwpt" > "$HOME/agsbx/vwpt"
elif [ -n "$vwpt" ]; then
echo "$vwpt" > "$HOME/agsbx/vwpt"
fi
vwpt=$(cat "$HOME/agsbx/vwpt")
echo "Vless-ws-enc端口：$vwpt"
if [ -n "$cdnym" ]; then
echo "$cdnym" > "$HOME/agsbx/cdnym"
echo "80系CDN或者回源CDN的host域名 (确保IP已解析在CF域名)：$cdnym"
fi
cat >> "$HOME/agsbx/xr.json" <<EOF
    {
      "tag":"vless-ws",
      "listen": "::",
      "port": ${vwpt},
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
fi
if [ -n "$vlpt" ]; then
if [ -z "$vlpt" ] && [ ! -e "$HOME/agsbx/vlpt" ]; then
vlpt=$(shuf -i 10000-65535 -n 1)
echo "$vlpt" > "$HOME/agsbx/vlpt"
elif [ -n "$vlpt" ]; then
echo "$vlpt" > "$HOME/agsbx/vlpt"
fi
vlpt=$(cat "$HOME/agsbx/vlpt")
echo "Vless-tcp-reality-v端口：$vlpt"
cat >> "$HOME/agsbx/xr.json" <<EOF
        {
            "tag":"reality-vision",
            "listen": "::",
            "port": $vlpt,
            "protocol": "vless",
            "settings": {
                "clients": [
                    {
                        "id": "${uuid}",
                        "flow": "xtls-rprx-vision"
                    }
                ],
                "decryption": "none"
            },
            "streamSettings": {
                "network": "tcp",
                "security": "reality",
                "realitySettings": {
                    "fingerprint": "chrome",
                    "dest": "${reym}:443",
                    "serverNames": [
                      "${reym}"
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
fi
}

installsb(){
echo
echo "=========启用Sing-box内核========="
if [ ! -e "$HOME/agsbx/sing-box" ]; then
agsbx_download_core sing-box "$HOME/agsbx/sing-box" || return 1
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
if [ -n "$hypt$tupt$anpt" ] && { [ ! -s "$HOME/agsbx/private.key" ] || ! openssl x509 -in "$HOME/agsbx/cert.pem" -noout -checkend 0 >/dev/null 2>&1; }; then
cert_tmp=$(mktemp -d "$HOME/agsbx/.certificate.XXXXXX") || return 1
if ! openssl ecparam -genkey -name prime256v1 -out "$cert_tmp/private.key" 2>/dev/null ||
   ! openssl req -new -x509 -days 36500 -key "$cert_tmp/private.key" -out "$cert_tmp/cert.pem" -subj /CN=www.bing.com -addext subjectAltName=DNS:www.bing.com 2>/dev/null; then
rm -rf "$cert_tmp"; echo "HY2/TUIC/AnyTLS 需要 openssl 生成本机证书" >&2; return 1
fi
mv "$cert_tmp/private.key" "$HOME/agsbx/private.key" && mv "$cert_tmp/cert.pem" "$HOME/agsbx/cert.pem" || { rm -rf "$cert_tmp"; return 1; }
rm -rf "$cert_tmp"
fi
if [ -n "$hypt" ]; then
if [ -z "$hypt" ] && [ ! -e "$HOME/agsbx/hypt" ]; then
hypt=$(shuf -i 10000-65535 -n 1)
echo "$hypt" > "$HOME/agsbx/hypt"
elif [ -n "$hypt" ]; then
echo "$hypt" > "$HOME/agsbx/hypt"
fi
hypt=$(cat "$HOME/agsbx/hypt")
echo "Hysteria2端口：$hypt"
cat >> "$HOME/agsbx/sb.json" <<EOF
    {
        "type": "hysteria2",
        "tag": "hy2-sb",
        "listen": "::",
        "listen_port": ${hypt},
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
            "certificate_path": "$HOME/agsbx/cert.pem",
            "key_path": "$HOME/agsbx/private.key"
        }
    },
EOF
fi
if [ -n "$tupt" ]; then
if [ -z "$tupt" ] && [ ! -e "$HOME/agsbx/tupt" ]; then
tupt=$(shuf -i 10000-65535 -n 1)
echo "$tupt" > "$HOME/agsbx/tupt"
elif [ -n "$tupt" ]; then
echo "$tupt" > "$HOME/agsbx/tupt"
fi
tupt=$(cat "$HOME/agsbx/tupt")
echo "Tuic端口：$tupt"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type":"tuic",
            "tag": "tuic5-sb",
            "listen": "::",
            "listen_port": ${tupt},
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
                "certificate_path": "$HOME/agsbx/cert.pem",
                "key_path": "$HOME/agsbx/private.key"
            }
        },
EOF
fi
if [ -n "$anpt" ]; then
if [ -z "$anpt" ] && [ ! -e "$HOME/agsbx/anpt" ]; then
anpt=$(shuf -i 10000-65535 -n 1)
echo "$anpt" > "$HOME/agsbx/anpt"
elif [ -n "$anpt" ]; then
echo "$anpt" > "$HOME/agsbx/anpt"
fi
anpt=$(cat "$HOME/agsbx/anpt")
echo "Anytls端口：$anpt"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type":"anytls",
            "tag":"anytls-sb",
            "listen":"::",
            "listen_port":${anpt},
            "users":[
                {
                  "password":"${uuid}"
                }
            ],
            "padding_scheme":[],
            "tls":{
                "enabled": true,
                "certificate_path": "$HOME/agsbx/cert.pem",
                "key_path": "$HOME/agsbx/private.key"
            }
        },
EOF
fi
if [ -n "$arpt" ]; then
if [ -z "$reym" ]; then
reym=apple.com
fi
echo "$reym" > "$HOME/agsbx/reym"
echo "Reality域名：$reym"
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
if [ -z "$arpt" ] && [ ! -e "$HOME/agsbx/arpt" ]; then
arpt=$(shuf -i 10000-65535 -n 1)
echo "$arpt" > "$HOME/agsbx/arpt"
elif [ -n "$arpt" ]; then
echo "$arpt" > "$HOME/agsbx/arpt"
fi
arpt=$(cat "$HOME/agsbx/arpt")
echo "Any-Reality端口：$arpt"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type":"anytls",
            "tag":"anyreality-sb",
            "listen":"::",
            "listen_port":${arpt},
            "users":[
                {
                  "password":"${uuid}"
                }
            ],
            "padding_scheme":[],
            "tls": {
            "enabled": true,
            "server_name": "${reym}",
             "reality": {
              "enabled": true,
              "handshake": {
              "server": "${reym}",
              "server_port": 443
             },
             "private_key": "$private_key_s",
             "short_id": ["$short_id_s"]
            }
          }
        },
EOF
fi
if [ -n "$sspt" ]; then
if [ ! -e "$HOME/agsbx/sskey" ]; then
sskey=$("$HOME/agsbx/sing-box" generate rand 16 --base64)
echo "$sskey" > "$HOME/agsbx/sskey"
fi
if [ -z "$sspt" ] && [ ! -e "$HOME/agsbx/sspt" ]; then
sspt=$(shuf -i 10000-65535 -n 1)
echo "$sspt" > "$HOME/agsbx/sspt"
elif [ -n "$sspt" ]; then
echo "$sspt" > "$HOME/agsbx/sspt"
fi
sskey=$(cat "$HOME/agsbx/sskey")
sspt=$(cat "$HOME/agsbx/sspt")
echo "Shadowsocks-2022端口：$sspt"
cat >> "$HOME/agsbx/sb.json" <<EOF
        {
            "type": "shadowsocks",
            "tag":"ss-2022",
            "listen": "::",
            "listen_port": $sspt,
            "method": "2022-blake3-aes-128-gcm",
            "password": "$sskey"
    },  
EOF
fi
}

xrsbvm(){
if [ -n "$vmpt" ]; then
if [ -z "$vmpt" ] && [ ! -e "$HOME/agsbx/vmpt" ]; then
vmpt=$(shuf -i 10000-65535 -n 1)
echo "$vmpt" > "$HOME/agsbx/vmpt"
elif [ -n "$vmpt" ]; then
echo "$vmpt" > "$HOME/agsbx/vmpt"
fi
vmpt=$(cat "$HOME/agsbx/vmpt")
echo "Vmess-ws端口：$vmpt"
if [ -n "$cdnym" ]; then
echo "$cdnym" > "$HOME/agsbx/cdnym"
echo "80系CDN或者回源CDN的host域名 (确保IP已解析在CF域名)：$cdnym"
fi
if [ -e "$HOME/agsbx/xr.json" ]; then
cat >> "$HOME/agsbx/xr.json" <<EOF
        {
            "tag": "vmess-xr",
            "listen": "::",
            "port": ${vmpt},
            "protocol": "vmess",
            "settings": {
                "clients": [
                    {
                        "id": "${uuid}"
                    }
                ]
            },
            "streamSettings": {
                "network": "ws",
                "security": "none",
                "wsSettings": {
                  "path": "${uuid}-vm"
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
cat >> "$HOME/agsbx/sb.json" <<EOF
{
        "type": "vmess",
        "tag": "vmess-sb",
        "listen": "::",
        "listen_port": ${vmpt},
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
fi
fi
}

xrsbso(){
if [ -n "$sopt" ]; then
if [ -z "$sopt" ] && [ ! -e "$HOME/agsbx/sopt" ]; then
sopt=$(shuf -i 10000-65535 -n 1)
echo "$sopt" > "$HOME/agsbx/sopt"
elif [ -n "$sopt" ]; then
echo "$sopt" > "$HOME/agsbx/sopt"
fi
sopt=$(cat "$HOME/agsbx/sopt")
echo "Socks5端口：$sopt"
if [ -e "$HOME/agsbx/xr.json" ]; then
cat >> "$HOME/agsbx/xr.json" <<EOF
        {
         "tag": "socks5-xr",
         "port": ${sopt},
         "listen": "::",
         "protocol": "socks",
         "settings": {
            "auth": "password",
             "accounts": [
               {
               "user": "${uuid}",
               "pass": "${uuid}"
               }
            ],
            "udp": true
          },
            "sniffing": {
            "enabled": true,
            "destOverride": ["http", "tls", "quic"],
            "metadataOnly": false
            }
         }, 
EOF
else
cat >> "$HOME/agsbx/sb.json" <<EOF
    {
      "tag": "socks5-sb",
      "type": "socks",
      "listen": "::",
      "listen_port": ${sopt},
      "users": [
      {
      "username": "${uuid}",
      "password": "${uuid}"
      }
     ]
    },
EOF
fi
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
      "settings": {
      "domainStrategy":"${xryx}"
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
        "reserved": ${res}
        }
    },
    {
      "tag":"warp-out",
      "protocol":"freedom",
        "settings":{
        "domainStrategy":"${wxryx}"
       },
       "proxySettings":{
       "tag":"x-warp-out"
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
nohup "$HOME/agsbx/xray" run -c "$HOME/agsbx/xr.json" >/dev/null 2>&1 &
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
          "reserved": ${res}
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
  },
    "dns": {
    "servers": [
      {
        "type": "https",
        "server": "${xsdns}"
      }
    ],
    "strategy": "${sbdnsyx}"
  }
}
EOF
nohup "$HOME/agsbx/sing-box" run -c "$HOME/agsbx/sb.json" >/dev/null 2>&1 &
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
if [ -z "$hypt" ] && [ -z "$tupt" ] && [ -z "$anpt" ] && [ -z "$arpt" ] && [ -z "$sspt" ]; then
installxray || return 1
xrsbvm
xrsbso
xrsbout
elif [ -z "$xhpt" ] && [ -z "$vlpt" ] && [ -z "$vxpt" ] && [ -z "$vwpt" ]; then
installsb || return 1
xrsbvm
xrsbso
xrsbout
else
installsb || return 1
installxray || return 1
xrsbvm
xrsbso
xrsbout
fi
if [ -n "$argo" ]; then
echo
echo "=========启用Cloudflared-argo内核========="
if [ ! -e "$HOME/agsbx/cloudflared" ]; then
agsbx_download_core cloudflared "$HOME/agsbx/cloudflared" || return 1
fi
if [ "$argo" = "vmpt" ]; then argoport=$(cat "$HOME/agsbx/vmpt" 2>/dev/null); echo "Vmess" > "$HOME/agsbx/vlvm"; elif [ "$argo" = "vwpt" ]; then argoport=$(cat "$HOME/agsbx/vwpt" 2>/dev/null); echo "Vless" > "$HOME/agsbx/vlvm"; fi; echo "$argoport" > "$HOME/agsbx/argoport.log"
if [ -n "${agn}" ] && [ -n "${agk}" ]; then
argoname='固定'
printf '%s\n' "$agn" > "$HOME/agsbx/sbargoym.log"
printf '%s\n' "$agk" > "$HOME/agsbx/sbargotoken.log"
chmod 600 "$HOME/agsbx/sbargotoken.log" || return 1
nohup "$HOME/agsbx/cloudflared" tunnel --no-autoupdate --edge-ip-version auto --protocol http2 run --token-file "$HOME/agsbx/sbargotoken.log" >/dev/null 2>&1 &
else
argoname='临时'
nohup "$HOME/agsbx/cloudflared" tunnel --url http://localhost:$(cat $HOME/agsbx/argoport.log) --edge-ip-version auto --no-autoupdate --protocol http2 > "$HOME/agsbx/argo.log" 2>&1 &
fi
echo "申请Argo$argoname隧道中……请稍等"
sleep 8
if [ -n "${agn}" ] && [ -n "${agk}" ]; then
argodomain=$(cat "$HOME/agsbx/sbargoym.log" 2>/dev/null)
else
argodomain=$(grep -a trycloudflare.com "$HOME/agsbx/argo.log" 2>/dev/null | awk 'NR==2{print}' | awk -F// '{print $2}' | awk '{print $1}')
fi
if [ -n "${argodomain}" ]; then
echo "Argo$argoname隧道申请成功"
else
echo "Argo$argoname隧道申请失败，请稍后再试"
fi
sleep 5
if find /proc/*/exe -type l 2>/dev/null | grep -E '/proc/[0-9]+/exe' | xargs -r readlink 2>/dev/null | grep -Eq 'agsbx/(s|x)' || pgrep -f 'agsbx/(s|x)' >/dev/null 2>&1 ; then
echo "Argosbx脚本进程启动成功，安装完毕" && sleep 2
else
echo "Argosbx脚本进程未启动，安装失败" && exit
fi
fi
}
argosbxstatus(){
echo "=========当前三大内核运行状态========="
procs=$(find /proc/*/exe -type l 2>/dev/null | grep -E '/proc/[0-9]+/exe' | xargs -r readlink 2>/dev/null)
if echo "$procs" | grep -Eq 'agsbx/s' || pgrep -f 'agsbx/s' >/dev/null 2>&1; then
echo "Sing-box：运行中"
else
echo "Sing-box：未启用"
fi
if echo "$procs" | grep -Eq 'agsbx/x' || pgrep -f 'agsbx/x' >/dev/null 2>&1; then
echo "Xray：运行中"
else
echo "Xray：未启用"
fi
if echo "$procs" | grep -Eq 'agsbx/c' || pgrep -f 'agsbx/c' >/dev/null 2>&1; then
echo "Argo：运行中"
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
rm -rf "$HOME/agsbx/jh.txt"
uuid=$(cat "$HOME/agsbx/uuid")
server_ip=$(cat "$HOME/agsbx/server_ip.log")
sxname=$(cat "$HOME/agsbx/name" 2>/dev/null)
xvvmcdnym=$(cat "$HOME/agsbx/cdnym" 2>/dev/null)
echo "*********************************************************"
echo "*********************************************************"
echo "Argosbx脚本输出节点配置如下："
echo
reym=$(cat "$HOME/agsbx/reym" 2>/dev/null)
cfip() { echo $((RANDOM % 13 + 1)); }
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
xhpt=$(cat "$HOME/agsbx/xhpt")
vl_xh_link="vless://$uuid@$server_ip:$xhpt?encryption=$enkey&flow=xtls-rprx-vision&security=reality&sni=$reym&fp=chrome&pbk=$public_key_x&sid=$short_id_x&type=xhttp&path=$uuid-xh&mode=auto#${sxname}vl-xhttp-reality-$hostname"
echo "$vl_xh_link" >> "$HOME/agsbx/jh.txt"
echo "$vl_xh_link"
echo
fi
if grep vless-xhttp "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-xhttp-enc 】支持ENC加密，节点信息如下："
vxpt=$(cat "$HOME/agsbx/vxpt")
vl_vx_link="vless://$uuid@$server_ip:$vxpt?encryption=$enkey&flow=xtls-rprx-vision&type=xhttp&path=$uuid-vx&mode=auto#${sxname}vl-xhttp-$hostname"
echo "$vl_vx_link" >> "$HOME/agsbx/jh.txt"
echo "$vl_vx_link"
echo
if [ -f "$HOME/agsbx/cdnym" ]; then
echo "💣【 Vless-xhttp-ecn-cdn 】支持ENC加密，节点信息如下："
echo "注：默认地址 yg数字.ygkkk.dpdns.org 可自行更换优选IP域名，如是回源端口需手动修改443或者80系端口"
vl_vx_cdn_link="vless://$uuid@yg$(cfip).ygkkk.dpdns.org:$vxpt?encryption=$enkey&flow=xtls-rprx-vision&type=xhttp&host=$xvvmcdnym&path=$uuid-vx&mode=auto#${sxname}vl-xhttp-$hostname"
echo "$vl_vx_cdn_link" >> "$HOME/agsbx/jh.txt"
echo "$vl_vx_cdn_link"
echo
fi
fi
if grep vless-ws "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-ws-enc 】支持ENC加密，节点信息如下："
vwpt=$(cat "$HOME/agsbx/vwpt")
vl_vw_link="vless://$uuid@$server_ip:$vwpt?encryption=$enkey&flow=xtls-rprx-vision&type=ws&path=$uuid-vw#${sxname}vl-ws-enc-$hostname"
echo "$vl_vw_link" >> "$HOME/agsbx/jh.txt"
echo "$vl_vw_link"
echo
if [ -f "$HOME/agsbx/cdnym" ]; then
echo "💣【 Vless-ws-enc-cdn 】支持ENC加密，节点信息如下："
echo "注：默认地址 yg数字.ygkkk.dpdns.org 可自行更换优选IP域名，如是回源端口需手动修改443或者80系端口"
vl_vw_cdn_link="vless://$uuid@yg$(cfip).ygkkk.dpdns.org:$vwpt?encryption=$enkey&flow=xtls-rprx-vision&type=ws&host=$xvvmcdnym&path=$uuid-vw#${sxname}vl-ws-enc-cdn-$hostname"
echo "$vl_vw_cdn_link" >> "$HOME/agsbx/jh.txt"
echo "$vl_vw_cdn_link"
echo
fi
fi
if grep reality-vision "$HOME/agsbx/xr.json" >/dev/null 2>&1; then
echo "💣【 Vless-tcp-reality-vision 】节点信息如下："
vlpt=$(cat "$HOME/agsbx/vlpt")
vl_link="vless://$uuid@$server_ip:$vlpt?encryption=none&flow=xtls-rprx-vision&security=reality&sni=$reym&fp=chrome&pbk=$public_key_x&sid=$short_id_x&type=tcp&headerType=none#${sxname}vl-reality-vision-$hostname"
echo "$vl_link" >> "$HOME/agsbx/jh.txt"
echo "$vl_link"
echo
fi
if grep ss-2022 "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Shadowsocks-2022 】节点信息如下："
sspt=$(cat "$HOME/agsbx/sspt")
ss_link="ss://$(echo -n "2022-blake3-aes-128-gcm:$sskey@$server_ip:$sspt" | base64 -w0)#${sxname}Shadowsocks-2022-$hostname"
echo "$ss_link" >> "$HOME/agsbx/jh.txt"
echo "$ss_link"
echo
fi
if grep vmess-xr "$HOME/agsbx/xr.json" >/dev/null 2>&1 || grep vmess-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Vmess-ws 】节点信息如下："
vmpt=$(cat "$HOME/agsbx/vmpt")
vm_link="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vm-ws-$hostname\", \"add\": \"$server_ip\", \"port\": \"$vmpt\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"www.bing.com\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vm_link" >> "$HOME/agsbx/jh.txt"
echo "$vm_link"
echo
if [ -f "$HOME/agsbx/cdnym" ]; then
echo "💣【 Vmess-ws-cdn 】节点信息如下："
echo "注：默认地址 yg数字.ygkkk.dpdns.org 可自行更换优选IP域名，如是回源端口需手动修改443或者80系端口"
vm_cdn_link="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vm-ws-cdn-$hostname\", \"add\": \"yg$(cfip).ygkkk.dpdns.org\", \"port\": \"$vmpt\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$xvvmcdnym\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vm_cdn_link" >> "$HOME/agsbx/jh.txt"
echo "$vm_cdn_link"
echo
fi
fi
if grep anytls-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 AnyTLS 】节点信息如下："
anpt=$(cat "$HOME/agsbx/anpt")
an_link="anytls://$uuid@$server_ip:$anpt?insecure=1&allowInsecure=1#${sxname}anytls-$hostname"
echo "$an_link" >> "$HOME/agsbx/jh.txt"
echo "$an_link"
echo
fi
if grep anyreality-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Any-Reality 】节点信息如下："
arpt=$(cat "$HOME/agsbx/arpt")
ar_link="anytls://$uuid@$server_ip:$arpt?security=reality&sni=$reym&fp=chrome&pbk=$public_key_s&sid=$short_id_s&type=tcp&headerType=none#${sxname}any-reality-$hostname"
echo "$ar_link" >> "$HOME/agsbx/jh.txt"
echo "$ar_link"
echo
fi
if grep hy2-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Hysteria2 】节点信息如下："
hypt=$(cat "$HOME/agsbx/hypt")
hy2_link="hysteria2://$uuid@$server_ip:$hypt?security=tls&alpn=h3&insecure=1&sni=www.bing.com#${sxname}hy2-$hostname"
echo "$hy2_link" >> "$HOME/agsbx/jh.txt"
echo "$hy2_link"
echo
fi
if grep tuic5-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Tuic 】节点信息如下："
tupt=$(cat "$HOME/agsbx/tupt")
tuic5_link="tuic://$uuid:$uuid@$server_ip:$tupt?congestion_control=bbr&udp_relay_mode=native&alpn=h3&sni=www.bing.com&allow_insecure=1&allowInsecure=1#${sxname}tuic-$hostname"
echo "$tuic5_link" >> "$HOME/agsbx/jh.txt"
echo "$tuic5_link"
echo
fi
if grep socks5-xr "$HOME/agsbx/xr.json" >/dev/null 2>&1 || grep socks5-sb "$HOME/agsbx/sb.json" >/dev/null 2>&1; then
echo "💣【 Socks5 】客户端信息如下："
sopt=$(cat "$HOME/agsbx/sopt")
echo "请配合其他应用内置代理使用，勿做节点直接使用"
echo "客户端地址：$server_ip"
echo "客户端端口：$sopt"
echo "客户端用户名：$uuid"
echo "客户端密码：$uuid"
echo
fi
argodomain=$(cat "$HOME/agsbx/sbargoym.log" 2>/dev/null)
[ -z "$argodomain" ] && argodomain=$(grep -a trycloudflare.com "$HOME/agsbx/argo.log" 2>/dev/null | awk 'NR==2{print}' | awk -F// '{print $2}' | awk '{print $1}')
if [ -n "$argodomain" ]; then
vlvm=$(cat $HOME/agsbx/vlvm 2>/dev/null)
if [ "$vlvm" = "Vmess" ]; then
vmatls_link1="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo-$hostname-443\", \"add\": \"yg1.ygkkk.dpdns.org\", \"port\": \"443\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link1" >> "$HOME/agsbx/jh.txt"
vmatls_link2="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo-$hostname-8443\", \"add\": \"yg2.ygkkk.dpdns.org\", \"port\": \"8443\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link2" >> "$HOME/agsbx/jh.txt"
vmatls_link3="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo-$hostname-2053\", \"add\": \"yg3.ygkkk.dpdns.org\", \"port\": \"2053\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link3" >> "$HOME/agsbx/jh.txt"
vmatls_link4="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo-$hostname-2083\", \"add\": \"yg4.ygkkk.dpdns.org\", \"port\": \"2083\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link4" >> "$HOME/agsbx/jh.txt"
vmatls_link5="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo-$hostname-2087\", \"add\": \"yg5.ygkkk.dpdns.org\", \"port\": \"2087\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link5" >> "$HOME/agsbx/jh.txt"
vmatls_link6="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-tls-argo-$hostname-2096\", \"add\": \"[2606:4700::0]\", \"port\": \"2096\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"tls\", \"sni\": \"$argodomain\", \"alpn\": \"\", \"fp\": \"chrome\"}" | base64 -w0)"
echo "$vmatls_link6" >> "$HOME/agsbx/jh.txt"
vma_link7="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-80\", \"add\": \"yg6.ygkkk.dpdns.org\", \"port\": \"80\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link7" >> "$HOME/agsbx/jh.txt"
vma_link8="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-8080\", \"add\": \"yg7.ygkkk.dpdns.org\", \"port\": \"8080\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link8" >> "$HOME/agsbx/jh.txt"
vma_link9="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-8880\", \"add\": \"yg8.ygkkk.dpdns.org\", \"port\": \"8880\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link9" >> "$HOME/agsbx/jh.txt"
vma_link10="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-2052\", \"add\": \"yg9.ygkkk.dpdns.org\", \"port\": \"2052\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link10" >> "$HOME/agsbx/jh.txt"
vma_link11="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-2082\", \"add\": \"yg10.ygkkk.dpdns.org\", \"port\": \"2082\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link11" >> "$HOME/agsbx/jh.txt"
vma_link12="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-2086\", \"add\": \"yg11.ygkkk.dpdns.org\", \"port\": \"2086\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link12" >> "$HOME/agsbx/jh.txt"
vma_link13="vmess://$(echo "{ \"v\": \"2\", \"ps\": \"${sxname}vmess-ws-argo-$hostname-2095\", \"add\": \"[2400:cb00:2049::0]\", \"port\": \"2095\", \"id\": \"$uuid\", \"aid\": \"0\", \"scy\": \"auto\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"$argodomain\", \"path\": \"/$uuid-vm\", \"tls\": \"\"}" | base64 -w0)"
echo "$vma_link13" >> "$HOME/agsbx/jh.txt"
elif [ "$vlvm" = "Vless" ]; then
vwatls_link1="vless://$uuid@yg$(cfip).ygkkk.dpdns.org:443?encryption=$enkey&flow=xtls-rprx-vision&type=ws&host=$argodomain&path=$uuid-vw&security=tls&sni=$argodomain&fp=chrome&insecure=0&allowInsecure=0#${sxname}vless-ws-tls-argo-enc-vision-$hostname"
echo "$vwatls_link1" >> "$HOME/agsbx/jh.txt"
vwa_link2="vless://$uuid@yg$(cfip).ygkkk.dpdns.org:80?encryption=$enkey&flow=xtls-rprx-vision&type=ws&host=$argodomain&path=$uuid-vw&security=none#${sxname}vless-ws-argo-enc-vision-$hostname"
echo "$vwa_link2" >> "$HOME/agsbx/jh.txt"
fi
if [ -s "$HOME/agsbx/sbargotoken.log" ]; then
nametn="Argo：固定隧道"
fi
argoshow=$(
echo "Argo隧道端口正在使用$vlvm-ws主协议端口：$(cat $HOME/agsbx/argoport.log 2>/dev/null)
Argo域名：$argodomain
$nametn

1、💣443端口的$vlvm-ws-tls-argo节点(优选IP与443系端口随便换)
${vmatls_link1}${vwatls_link1}

2、💣80端口的$vlvm-ws-argo节点(优选IP与80系端口随便换)
${vma_link7}${vwa_link2}
"
)
fi
echo "---------------------------------------------------------"
echo "$argoshow"
echo
echo "---------------------------------------------------------"
echo "聚合节点信息，请进入 $HOME/agsbx/jh.txt 文件目录查看或者运行 cat $HOME/agsbx/jh.txt 查看"
echo "========================================================="
echo "相关快捷方式如下：(首次安装成功后需重连SSH，agsbx快捷方式才可生效)"
showmode
}
if ! find /proc/*/exe -type l 2>/dev/null | grep -E '/proc/[0-9]+/exe' | xargs -r readlink 2>/dev/null | grep -Eq 'agsbx/(s|x)' && ! pgrep -f 'agsbx/(s|x)' >/dev/null 2>&1; then
[ "${warp_prepared:-}" = yes ] || warpsx || exit 1
for P in /proc/[0-9]*; do if [ -L "$P/exe" ]; then TARGET=$(readlink -f "$P/exe" 2>/dev/null); if echo "$TARGET" | grep -qE '/agsbx/c|/agsbx/s|/agsbx/x'; then PID=$(basename "$P"); kill "$PID" 2>/dev/null && echo "Killed $PID ($TARGET)" || echo "Could not kill $PID ($TARGET)"; fi; fi; done
kill -15 $(pgrep -f 'agsbx/s' 2>/dev/null) $(pgrep -f 'agsbx/c' 2>/dev/null) $(pgrep -f 'agsbx/x' 2>/dev/null) >/dev/null 2>&1
v4orv6(){
if [ -n "$( (command -v curl >/dev/null 2>&1 && curl -fs6m5 "$v46url" 2>/dev/null) || (command -v wget >/dev/null 2>&1 && timeout 3 wget -6 -qO- --tries=2 "$v46url" 2>/dev/null) )" ]; then
sendip="2606:4700:d0::a29f:c001"
xendip="[2606:4700:d0::a29f:c001]"
xsdns="[2001:4860:4860::8888]"
sbdnsyx="ipv6_only"
else
sendip="162.159.192.1"
xendip="162.159.192.1"
xsdns="8.8.8.8"
sbdnsyx="ipv4_only"
fi
}
v4orv6
echo "VPS系统：$op"
echo "CPU架构：$cpu"
echo "Argosbx脚本未安装，开始安装…………" && sleep 2
ins || exit 1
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
