# 精灵公寓 0.13.0 星球服务

这是单实例本机联调版。每个账号一颗星球，SQLite 保存完整进度和单独的访客快照。新账号从一层公寓开始。原有本机星球不会上传。客户端和服务端使用版本化的 JSON 接口。

0.13.0 支持独立扩地、分店、别馆和多条电梯。旧存档未设置尺寸时默认使用原地图。客户端和服务端请一起升级。

## 直接运行

使用 Node.js 24.19.0，无第三方 npm 依赖。在包含 server 目录的上一级执行以下命令。

```sh
node --test server/main.test.mjs
node server/main.mjs
```

默认地址为 `http://127.0.0.1:8791`。可用 `curl -fsS http://127.0.0.1:8791/health` 检查。默认数据库为工作目录下的 `data/galaxy.sqlite`。用 `GALAXY_DB` 指定持久文件位置，`HOST`、`PORT` 指定监听地址和端口。用 Ctrl+C 停止服务。直接运行与本机试玩包共用同一端口，请只启动其中一个。

Windows 版通过 `Start-Game.cmd` 同时启动本机服务和客户端，数据库位于 `%LOCALAPPDATA%\gamecute-server\galaxy.sqlite`。Mac 版通过「启动星球广场.command」启动，数据库位于 `~/Library/Application Support/gamecute-server/galaxy.sqlite`。默认客户端在登录前不会主动联网。测试其他回环端口时可指定 `GAMECUTE_SERVER=http://127.0.0.1:8891`。远程地址仅允许 HTTPS。本次没有部署公网服务。

## 使用容器

在 server 目录运行以下命令。Compose 仅将端口映射到宿主机回环地址，数据库写入持久卷 planets。镜像需要首次下载。

```sh
docker compose up -d --build
curl -fsS http://127.0.0.1:8791/health
docker compose down
```

使用单实例。备份时先停服，复制整个数据库目录，保留可能存在的 WAL 文件。恢复时将目录还原到相同位置并检查权限后再启动。数据库包含私人存档和登录信息，请单独管理，勿打入发布包。

## 接口和边界

- POST /v1/register 与 /v1/login 接收 name 和 password。账号名公开，统一小写。密码经独立随机盐和 scrypt 处理。登录令牌仅留在客户端内存，服务端保存摘要，7 天过期。后续请求携带 Bearer 令牌。POST /v1/logout 撤销当前会话。
- POST /v1/sync 接收 rev、stamp 和 state。相同提交可重试，版本不一致返回 409。客户端只会在登录时取回完整存档，游戏期间自动提交。其他设备同时保存时，旧客户端暂停上传。下次登录加载服务端新版本，冲突副本留在 Godot 用户目录的 cloud_*.bak 文件中，当前没有自动合并或恢复界面。临时断网时会重试，未确认的数据先写到本机账号对应的 JSON 文件。
- POST /v1/board 与 /v1/friends 使用从零开始的 page，每页 5 条。首次同步后进入全服榜，以累计经验排名，同分并列。服务端校验部分进度字段和范围并重算经验。经营模拟运行在客户端，成绩仍依赖客户端数据，暂不适合有实际奖励的竞赛。
- POST /v1/request、/v1/accept、/v1/remove、/v1/visit 接收目标账号 name。仅接收方可以同意申请。双方均能解除。参观接口只返回游戏展示所需的字段。已打开的参观快照在离开前仍可查看，后续请求重新检查权限。
- 旧的离线邀请函仍可独立使用。已发出的离线码可由持有者反复查看，与好友关系独立。

## 联调

源码仓库可运行 `node server/game-test.mjs`。脚本启动临时内存数据库和 Godot 图形测试，使用两个账号检查登录、云档、互访和离线补传。可设置 GODOT 指向引擎。独立服务端压缩包仅包含服务端及其 Node 测试。

本版没有邮件验证、密码找回和运营后台。上线前还需要公网 HTTPS 入口、账号恢复、用户内容治理、备份与监控，以及服务端对经营行为的进一步校验。
