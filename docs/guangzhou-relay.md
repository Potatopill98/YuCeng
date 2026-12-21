# 《余层》R11 / R12 广州小队专属中继

**先试默认包。** 目前没有购买或部署云主机。R12 与 R11 使用相同的专属中继服务端，游戏客户端请统一使用 R12。亲友专属节点只做过本机加密回环验证。只有全队都选择同一个节点，房间号才能互通。

## 什么时候值得试

1. 四人使用同一份 R12，先在同一热点下用局域网 IP 试一轮，再用公网房间号对照。客机按 F8 记录线路。如果同网直连或局域网稳定，可以先不租服务器。
2. 如果两人始终遇到「公网 UDP 注册无回应」或「中继无回包」，即使换一台电脑当房主也不行，可以短租广州地域、有公网 IPv4 的 Linux 云主机试一晚。建议从 1–2 核、2 GB 内存、3–5 Mbps 公网出带宽试一间四人房。该配置仅作试验起点，尚未在云端实测。按[腾讯云地域和公网带宽计费说明](https://buy.cloud.tencent.com/price/bandwidth/overview)核算主机和公网费用。
3. 选定节点后，公网模式只走这条加密 WebSocket 线路，避开原服务和外部 UDP 依赖。第 9、10 关仍在电脑内部使用 UDP 回环。局域网模式不受配置影响。TCP 丢包时可能因重传而卡顿，测试结果以四台电脑同场对照为准。

## 配置范围

[客户端](../office/room_stream.gd)优先读取环境变量 `YUCENG_RELAY_CONFIG` 指定的文件。未设置时，导出包在可执行文件旁查找 `yuceng-relay.json`，编辑器运行不会自动读取该文件。配置仅用于公网模式。测试结束后，移走配置并取消环境变量再启动，确认已回到默认线路。

配置含小队口令，请勿提交到 Git 或随安装包发布。服务端私钥仅保存在服务端。

## 服务器端

把 [room_relay.py](../tools/room_relay.py) 放进单独的目录。下面的短测示例假设服务器已有 Python 3.11 或更高版本、venv 和 OpenSSL。使用普通账号操作。示例用 TCP 8443，云主机须允许队友访问该端口。已有受信任的域名和证书时，可直接使用域名和配套证书，省去临时证书的生成与分发。

```bash
umask 077
python3 -m venv .venv
.venv/bin/python -m pip install 'websockets==15.0.1'
openssl req -x509 -newkey rsa:2048 -nodes -days 30 \
  -keyout private.key -out yuceng-room.crt \
  -subj '/CN=room.yuceng.test' \
  -addext 'subjectAltName=DNS:room.yuceng.test' \
  -addext 'basicConstraints=critical,CA:TRUE'
export YUCENG_ROOM_TOKEN="$(.venv/bin/python -c 'import secrets; print(secrets.token_urlsafe(32))')"
.venv/bin/python - <<'PY'
import json, os, pathlib
settings = dict(host="REPLACE-WITH-PUBLIC-IP", port=8443,
                token=os.environ["YUCENG_ROOM_TOKEN"], private_ca=True)
pathlib.Path("yuceng-relay.json").write_text(json.dumps(settings), encoding="utf-8")
PY
.venv/bin/python room_relay.py --bind 0.0.0.0 --port 8443 \
  --cert yuceng-room.crt --key private.key
```

终端出现 `ROOM_RELAY_READY` 表示进程已监听。首次测试时保持该终端运行。上述命令每次重新执行都会换证书和口令。如果只是重启服务，在同一终端里只重跑最后一条命令。服务默认只监听本机，示例的 `--bind` 才会监听外部接口。

## 给四名玩家

- 将生成的 `yuceng-relay.json` 中的 `REPLACE-WITH-PUBLIC-IP` 换成云主机的实际公网 IPv4，保留引号。把该文件和 `yuceng-room.crt` 通过可信渠道只交给四名玩家。**私钥 private.key 留在服务端**。临时证书仅由游戏读取，不需要安装进 Windows。使用有受信任证书的域名时，host 填域名，private_ca 设为 false，只分发配置文件。
- 四人关闭游戏，在各自的 `ExtraFloor.exe` 旁边放好这两个文件，重新启动，选择「公网联机」。房主创建新房，队友输入 8 位房间号，按 F8 确认显示「专属中继」。如果提示配置或证书错误，检查路径、服务器地址、端口、口令以及证书有效期。
- 建议每个网络各测 3 次四人加入，记录建房、进房耗时、10 分钟内掉线次数、F8 输入回执和退房补位。比较同一队伍、同一房主、同一网络的默认线路和专属线路。保留效果更好的方案。
- 回到默认服务时关闭游戏，把配置和临时证书移出游戏目录，再重开。若启动环境设置了 `YUCENG_RELAY_CONFIG`，它会优先指向指定配置。测试结束可按 Ctrl+C 停止服务，按云厂商计费规则及时释放不再需要的资源。

## 边界

房主仍负责关卡和判定，退出即散房。节点转发房间数据，可见转发内容。房间和会话密钥只驻内存。小队共用一个口令，拿到配置的人也能使用该节点，请勿随公开试玩包、日志或截图传播。最多 8 个房间，每房 1 名房主和 3 名客机，总连接上限 48。这里没有账号管理、跨区调度或断线迁移，面向熟人小规模测试。公开发行前应另做容量、安全、运维和平台接入评估。
