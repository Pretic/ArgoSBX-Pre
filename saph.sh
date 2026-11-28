#!/bin/bash
export LANG=en_US.UTF-8
if ! command -v apk >/dev/null 2>&1 && ! command -v apt >/dev/null 2>&1; then
echo "脚本仅支持Alpine、Debian、Ubuntu系统" && exit
fi
[[ $EUID -ne 0 ]] && echo "请以root模式运行脚本" && exit
write_sap_setting(){
local file=$1 key=$2 value=$3 quoted temporary
case "$key" in
CF_USERNAMES|CF_PASSWORDS|REGIONS|UUIDS|APP_NAMES|VMPTS|AGNS|AGKS|DELAPP) ;;
crontime)
  [[ "$value" =~ ^[1-9][0-9]?$ ]] && [ "$value" -le 59 ] || { echo "保活间隔须为1至59的整数" >&2; return 1; } ;;
*) return 1 ;;
esac
[ -f "$file" ] && [ "$(grep -c "^${key}=" "$file")" = 1 ] || return 1
printf -v quoted '%q' "$value"
temporary=$(mktemp "${file}.XXXXXX") || return 1
if (
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "$key="*) printf '%s=%s\n' "$key" "$quoted" ;;
      *) printf '%s\n' "$line" ;;
    esac || exit 1
  done < "$file"
) > "$temporary" && bash -n "$temporary" && chmod 700 "$temporary" && mv -f "$temporary" "$file"; then
  return 0
fi
rm -f "$temporary"
return 1
}
sapsbxinstall(){
URL="https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/sapsbxh.sh"
DEST="$HOME/sapsbxh.sh"
command -v curl > /dev/null 2>&1 && curl -fsSL "$URL" -o "$DEST" || wget -q "$URL" -O "$DEST"
if [ -s "$HOME/sapsbxh.sh" ]; then
chmod 700 "$HOME/sapsbxh.sh"

echo
while true; do
read -r -p "必填！请输入SAP邮箱账号（每个账号邮箱空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbxh.sh" CF_USERNAMES "$input" || return 1

echo
while true; do
read -r -p "必填！请输入SAP密码（每个账号对应密码空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbxh.sh" CF_PASSWORDS "$input" || return 1

echo
while true; do
read -r -p "必填！请输入SAP地区（详见地区变量对照表，每个账号对应地区空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbxh.sh" REGIONS "$input" || return 1

echo
while true; do
read -r -p "必填！请输入UUID（每个账号对应UUID空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbxh.sh" UUIDS "$input" || return 1

echo
read -r -p "选填！请输入8:10-9:00点的保活时间间隔（单位:分钟，回车默认5分钟间隔）: " input
if [ -z "$input" ]; then
write_sap_setting "$HOME/sapsbxh.sh" crontime 5 || return 1
else
write_sap_setting "$HOME/sapsbxh.sh" crontime "$input" || return 1
fi
echo "脚本安装设置完毕"
echo "每天上午8:10-9:00之间脚本自动运行保活，可以再次进入脚本选择2测试执行一次" && sleep 3
command -v curl > /dev/null 2>&1 && bash <(curl -Ls https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/saph.sh) || bash <(wget -qO- https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/saph.sh)
else
echo "下载文件失败，请检查当前服务器是否支持curl或wget，网络是否支持github"
fi
}
unins(){
echo "请稍等……"
apt-get remove --purge -y cf8-cli >/dev/null 2>&1
rm -rf /usr/local/bin/cf8 "$HOME"/{sapsbxh.sh,sap.log,saph.sh}
crontab -l 2>/dev/null > /tmp/crontab.tmp
sed -i '/sapsbx/d' /tmp/crontab.tmp >/dev/null 2>&1
crontab /tmp/crontab.tmp
rm /tmp/crontab.tmp
echo "卸载完成"
}
goagain(){
if [ -s "$HOME/sapsbxh.sh" ]; then
bash "$HOME/sapsbxh.sh"
else
echo "未安装脚本，请卸载重装"
fi
}
showlog(){
if [ -s "$HOME/sap.log" ] && [ -s "$HOME/sapsbxh.sh" ]; then
cat $HOME/sap.log
else
echo "无自动执行日志，请明天上午9点后再来看"
fi
}

echo "*****************************************************"
echo "*****************************************************"
echo "甬哥Github项目  ：github.com/yonggekkk"
echo "甬哥Blogger博客 ：ygkkk.blogspot.com"
echo "甬哥YouTube频道 ：www.youtube.com/@ygkkk"
echo "Argosbx小钢炮脚本-SAP多账户自动保活脚本【VPS】"
echo "版本：V25.10.19"
echo "*****************************************************"
echo "*****************************************************"
cf_line=$(sed -n '/^CF_USERNAMES=/p' "$HOME/sapsbxh.sh" 2>/dev/null)
cf_value=${cf_line#*=}
case "$cf_value" in '""'|"''") cf_value='' ;; esac
[ -z "$cf_value" ] && echo "当前未设置SAP变量，选择1添加变量" || echo "当前已设置SAP变量，可选择2执行一次；账号凭据仅保存在本机配置文件中"
echo "*****************************************************"
echo " 1. 安装脚本并添加/重置变量" 
echo " 2. 手动测试执行一次"
echo " 3. 查看最近一次自动执行日志"
echo " 4. 卸载脚本"   
echo " 0. 退出"
read -r -p "请输入数字【0-4】:" Input
case "$Input" in  
 1 ) sapsbxinstall;;
 2 ) goagain;;
 3 ) showlog;;
 4 ) unins;;
 * ) exit 
esac
