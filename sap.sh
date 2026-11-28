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
URL="https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/sapsbx.sh"
DEST="$HOME/sapsbx.sh"
command -v curl > /dev/null 2>&1 && curl -fsSL "$URL" -o "$DEST" || wget -q "$URL" -O "$DEST"
if [ -s "$HOME/sapsbx.sh" ]; then
chmod 700 "$HOME/sapsbx.sh"

echo
while true; do
read -r -p "必填！请输入SAP邮箱账号（每个账号邮箱空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbx.sh" CF_USERNAMES "$input" || return 1

echo
while true; do
read -r -p "必填！请输入SAP密码（每个账号对应密码空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbx.sh" CF_PASSWORDS "$input" || return 1

echo
while true; do
read -r -p "必填！请输入SAP地区（详见地区变量对照表，每个账号对应地区空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbx.sh" REGIONS "$input" || return 1

echo
while true; do
read -r -p "必填！请输入UUID（每个账号对应UUID空一格）: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbx.sh" UUIDS "$input" || return 1

echo
echo "每个账号对应SAP应用程序名称APP空一格，回车则每个实例都自动生成，多个账号中有个别账号自动生成填no"
read -r -p "选填！请输入SAP应用程序名称APP: " input
if [ -z "$input" ]; then
write_sap_setting "$HOME/sapsbx.sh" APP_NAMES '' || return 1
else
write_sap_setting "$HOME/sapsbx.sh" APP_NAMES "$input" || return 1
fi

echo
echo "每个账号对应Argo隧道端口空一格，回车则每个实例都不启用Argo，多个账号中有个别账号不启用填no"
read -r -p "选填！当使用Argo固定/临时隧道时，此端口变量必填: " input
if [ -z "$input" ]; then
write_sap_setting "$HOME/sapsbx.sh" VMPTS '' || return 1
write_sap_setting "$HOME/sapsbx.sh" AGNS '' || return 1
write_sap_setting "$HOME/sapsbx.sh" AGKS '' || return 1
else
write_sap_setting "$HOME/sapsbx.sh" VMPTS "$input" || return 1

echo
echo "每个账号对应Argo固定隧道域名空一格，回车则每个实例都启用Argo临时隧道，多个账号中有个别账号不启用填no"
read -r -p "选填！Argo固定隧道域名: " input
if [ -z "$input" ]; then
write_sap_setting "$HOME/sapsbx.sh" AGNS '' || return 1
write_sap_setting "$HOME/sapsbx.sh" AGKS '' || return 1
else
write_sap_setting "$HOME/sapsbx.sh" AGNS "$input" || return 1

while true; do
echo
echo "每个账号对应Argo固定隧道token空一格，个别账号不启用填no"
read -r -p "选填！Argo固定隧道token: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbx.sh" AGKS "$input" || return 1
fi
fi
echo
read -r -p "选填！请输入8:10-9:00点的保活时间间隔（单位:分钟，回车默认5分钟间隔）: " input
if [ -z "$input" ]; then
write_sap_setting "$HOME/sapsbx.sh" crontime 5 || return 1
else
write_sap_setting "$HOME/sapsbx.sh" crontime "$input" || return 1
fi
echo "脚本安装设置完毕"
echo "每天上午8:10-9:00之间脚本自动运行保活，可以再次进入脚本选择2测试执行一次" && sleep 3
command -v curl > /dev/null 2>&1 && bash <(curl -Ls https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/sap.sh) || bash <(wget -qO- https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/sap.sh)
else
echo "下载文件失败，请检查当前服务器是否支持curl或wget，网络是否支持github"
fi
}
unins(){
echo "请稍等……"
apt-get remove --purge -y cf8-cli >/dev/null 2>&1
rm -rf /usr/local/bin/cf8 "$HOME"/{sapsbx.sh,sap.log,sap.sh}
crontab -l 2>/dev/null > /tmp/crontab.tmp
sed -i '/sapsbx/d' /tmp/crontab.tmp >/dev/null 2>&1
crontab /tmp/crontab.tmp
rm /tmp/crontab.tmp
echo "卸载完成"
}
goagain(){
if [ -s "$HOME/sapsbx.sh" ]; then
bash "$HOME/sapsbx.sh"
else
echo "未安装脚本，请卸载重装"
fi
}
showlog(){
if [ -s "$HOME/sap.log" ] && [ -s "$HOME/sapsbx.sh" ]; then
cat $HOME/sap.log
else
echo "无自动执行日志，请明天上午9点后再来看"
fi
}
delapp(){
if [ -n "$cf_value" ]; then
while true; do
echo
read -r -p "删除账户内的APP名称，多个APP空一格: " input
if [ -z "$input" ]; then
echo "输入不能为空，请重新输入！"
else
break
fi
done
write_sap_setting "$HOME/sapsbx.sh" DELAPP "$input" || return 1
bash "$HOME/sapsbx.sh"
write_sap_setting "$HOME/sapsbx.sh" DELAPP '' || return 1
else
echo "未安装脚本，请卸载重装"
fi
}
echo "*****************************************************"
echo "*****************************************************"
echo "甬哥Github项目  ：github.com/yonggekkk"
echo "甬哥Blogger博客 ：ygkkk.blogspot.com"
echo "甬哥YouTube频道 ：www.youtube.com/@ygkkk"
echo "Argosbx小钢炮脚本-SAP多账户自动部署并保活脚本【VPS】"
echo "版本：V25.10.5"
echo "*****************************************************"
echo "*****************************************************"
cf_line=$(sed -n '/^CF_USERNAMES=/p' "$HOME/sapsbx.sh" 2>/dev/null)
cf_value=${cf_line#*=}
case "$cf_value" in '""'|"''") cf_value='' ;; esac
[ -z "$cf_value" ] && echo "当前未设置SAP变量，选择1添加变量" || echo "当前已设置SAP变量，可选择2执行一次；账号凭据仅保存在本机配置文件中"
echo "*****************************************************"
echo " 1. 安装脚本并添加/重置变量" 
echo " 2. 手动测试执行一次"
echo " 3. 查看最近一次自动执行日志"
echo " 4. 删除已创建的应用程序名称APP"
echo " 5. 卸载脚本"   
echo " 0. 退出"
read -r -p "请输入数字【0-5】:" Input
case "$Input" in  
 1 ) sapsbxinstall;;
 2 ) goagain;;
 3 ) showlog;;
 4 ) delapp;;
 5 ) unins;;
 * ) exit 
esac
