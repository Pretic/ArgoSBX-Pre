# ArgoSBX-Pre

基于 [yonggekkk/argosbx](https://github.com/yonggekkk/argosbx) 的轻量维护版。按所选协议启用 Xray、Sing-box 和 Cloudflared，支持普通 VPS、NAT VPS、IPv6 VPS 与非 root 环境。

支持 VLESS Reality / WS / XHTTP、VMess、Hysteria2、TUIC、AnyTLS / Any-Reality、Shadowsocks 2022、Snell、Naive 和 Socks5，可搭配 Argo 隧道、WARP 出站及节点订阅。

**[在线命令生成器](https://pretic.github.io/ArgoSBX-Pre/)** · [原作者教程](https://ygkkk.blogspot.com/2025/08/argosb.html)

网页自动保存当前草稿；复制或暂存的配置可在“最近记录”中恢复，保留 7 天。数据仅保存在当前浏览器。

## 安装

选择需要的协议，在 Bash 中运行。支持 amd64、arm64；Debian / Ubuntu、Alpine 可自动安装依赖。非 root 环境需已有 Bash、curl 或 wget、OpenSSL、coreutils；订阅功能还需要 BusyBox httpd。

**VLESS Reality：**

```bash
vlpt=30001 bash <(curl -fLsS https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)
```

**VMess WS + Argo 临时隧道：**

```bash
vmpt=30001 argo=vmpt bash <(curl -fLsS https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)
```

端口留空（如 `vlpt=""`）会自动分配。直连节点在 NAT VPS 上应使用商家映射的端口；Argo 使用本机端口，无需开放公网入站端口。小内存机器先选一两个需要的协议即可。

临时隧道重启后域名会变化，用 `agsbx list` 重新获取节点。长期使用可配置固定隧道。

## 固定隧道和 HTTPS 订阅

在 Cloudflare 创建固定隧道，取得 token，并配置两个公开主机名：

| 主机名示例 | 服务地址 |
| --- | --- |
| `proxy.example.com` | `http://127.0.0.1:30001` |
| `sub.example.com` | `http://127.0.0.1:18080` |

填写自己的域名和 token：

```bash
vmpt=30001 argo=vmpt \
agn=proxy.example.com agk='隧道 token' \
sub=y subpt=18080 suburl=https://sub.example.com \
bash <(curl -fLsS https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)
```

节点和订阅共用一个 Cloudflared 进程。设置 `suburl` 后，订阅服务只监听本机，由隧道提供 HTTPS。订阅密码默认随机生成，可用 `subid` 自定义；安装结束会显示可用的订阅链接。

已有节点只需修改订阅入口：

```bash
subpt=18080 suburl=https://sub.example.com agsbx sub
```

已有的固定隧道或 HTTPS 反向代理也可连接这个本机端口。只设置 `sub=y` 时使用公网 HTTP 订阅；已有 HTTPS 订阅如需切回 HTTP，运行 `suburl='' agsbx sub`。

## 常用命令

安装后重新连接 SSH，即可使用 `agsbx`；也可直接运行 `~/bin/agsbx`。

| 命令 | 用途 |
| --- | --- |
| `agsbx list` | 查看节点和订阅 |
| `agsbx res` | 重启已有节点、隧道和订阅 |
| `agsbx stop` | 停止运行，保留配置；用 `agsbx res` 恢复 |
| `agsbx update` | 更新管理脚本，保留节点配置 |
| `agsbx upx` / `agsbx ups` / `agsbx upa` | 更新 Xray / Sing-box / Cloudflared |
| `agsbx sub` | 启用或调整订阅 |
| `ippz=4 agsbx list` / `ippz=6 agsbx list` | 使用 IPv4 / IPv6 显示直连节点地址 |
| `agsbx del` | 卸载本脚本 |

更新内核前先运行 `agsbx update`。下载会核对固定版本的 SHA256；镜像不可用时使用官方版本。更新启动失败时恢复旧内核。

调整协议时，用 `rep` 写出**全部要保留的协议和选项**，例如：

```bash
vlpt=30001 hypt=30002 agsbx rep
```

固定隧道需同时填写 `argo`、`agn`、`agk`。安装命令保存在 `~/agsbx/sh.txt`；UUID、密钥和已分配端口保存在 `~/agsbx`。

## WARP 出站

在安装或 `rep` 命令前加入 `warp`。`s` 表示 Sing-box，`x` 表示 Xray，后面的 `4` / `6` 表示分流的目标地址类型。

| 示例 | 出站方式 |
| --- | --- |
| `warp=sx` | 两个内核全部走 WARP |
| `warp=s` / `warp=x` | 指定内核全部走 WARP |
| `warp=s4` / `warp=s6` | Sing-box 的 IPv4 / IPv6 目标走 WARP |
| `warp=x4` / `warp=x6` | Xray 的 IPv4 / IPv6 目标走 WARP |
| `warp=s4x6` | Sing-box 的 IPv4、Xray 的 IPv6 目标走 WARP |

其余组合可在命令生成器中选择。省略 `warp` 即使用本机出站。

首次启用会自动获取 WARP 配置，之后复用 `~/agsbx/warp.conf`。也可通过 `warpfile=/路径/warp.conf` 导入自己的配置，包含 `PrivateKey`、IPv6 `Address` 和 `Reserved` 三项。

## 证书、客户端与 IPv6

HY2、TUIC、AnyTLS 和 XHTTP TLS 默认使用本机生成的自签证书，无需域名。Mihomo / Sing-box 聚合订阅包含对应的证书指纹。使用现有域名或 IP 证书可加 `alns=y`，证书由原作者的 [acme-yg](https://github.com/yonggekkk/acme-yg) 管理。

不同客户端支持的协议有区别，VLESS ENC、XHTTP、Snell 等需要相应版本。Sing-box 聚合配置使用 1.14 系列格式；不包含该客户端可用协议时，只显示其他可用的订阅格式。

IPv6 VPS 沿用系统 DNS。需要 DNS64 时，可在安装命令前加 `dns64=1` 使用预设服务，或用 `dns64='DNS地址1 DNS地址2'` 指定服务商提供的地址。原 DNS 会先备份，连接验证失败会恢复。

## 容器与 SAP

[Node 容器源码](container/nodejs) · [SAP 部署](SAP.md)

容器可用 `uuid` 环境变量固定节点密码；未填写时自动生成并保存在 `~/agsbx/uuid`。平台重建容器时，应保留该目录或继续使用相同的 `uuid`。

SAP 工具默认使用原作者的 `ygkkk/argosbx` 镜像。使用本仓库的 Node 代码需自行构建镜像。

## 来源

原作者：[甬哥 yonggekkk/argosbx](https://github.com/yonggekkk/argosbx)。SAP 相关功能参考 [eooce/Auto-deploy-sap-and-keepalive](https://github.com/eooce/Auto-deploy-sap-and-keepalive)。保留原项目 [LICENSE](LICENSE)。
