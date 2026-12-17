# 精灵公寓 · 雪松公寓

0.3 版使用 Godot 4.5.1 和 C++ 开发。你是房东，第一位租客奶芙正在等小狐狸搬到楼上。

![Mac 版实际运行截图](docs/live.png)

## 开始玩

本机可以直接双击 `out/精灵公寓.app`。这是本地签名的试玩包，未公证，应用和开发工具都不纳入 Git。

1. 点击门口的小狐狸，选择加盖二楼。完成后重新点击「招租」邀请栗栗。第三层可邀请星眠。
2. 点击租客摸头。点击床、点心桌、书架、盆栽、窗户和吊灯可触发对应互动。「租客」中可以喂食、查看状态和跟随观察。
3. 「装修」可以给各层切换配色和灯光。每天 06:00 自动收租。起始资金足够加盖两层。
4. 滚轮或双指缩放，拖动平移。Esc 或右键回到全景。空格暂停，时钟旁切换速度，H 隐藏界面。「?」内可以切换提示音。

本地存档为 `user://snowhouse.cfg`，macOS 下位于 `~/Library/Application Support/Godot/app_userdata/精灵公寓/`。每十秒和扩建、招租、装修时保存。关闭后暂停模拟。

![二层公寓运行截图](docs/expanded.png)

## 近看奶芙

打开「租客」，选择奶芙并点击「近距离观察」。按 H 进入沉浸模式。摸摸她的头，或点草莓蛋糕、床、书架、花盆和窗户，看她在房间里活动。

![奶芙歪头](docs/naifu.png)
![奶芙睡觉](docs/naifu-sleep.png)

## 运行源码

本机使用 `./run.command`。在新的 Mac 上需要 Git、Xcode 命令行工具、Python 3、Godot 4.5.1。把 Godot 放在 Applications 或 .tools 目录，也可用 GODOT 环境变量指定可执行文件。首次构建通过 Git 和 pip 下载 godot-cpp 及 SCons。修改 C++ 后可执行 `./build.sh`。

```sh
./run.command
./run.command -- --test-play
./run.command -- --bunny-test
```

测试需要图形环境，使用独立测试存档，截图放在 .tools。测试代码位于 tests/play.gd，覆盖房间上限、租金结算、原生决策、扩建、入住、换色、喂食、休息及存档内容。最终输出应包含 `GAMEPLAY TEST failures=0`。

奶芙专项测试在 tests/bunny.gd 中。程序会检查每张贴图的透明边界与 mipmap，在跟随镜头里模拟 34 秒互动并验证全部 13 组动作，成功时输出 `BUNNY TEST failures=0`。追加 `--record` 可将每秒 30 帧的画面保存到 .tools/replay。两套测试都不会读写玩家存档。

生成 Mac 应用时，把 Godot 4.5.1 官方导出模板里的 macos.zip 放进 .tools/templates/，运行 `./package-mac.sh`。导出会重新构建通用架构的发布版扩展并检验签名。用 Finder 双击应用或通过 `open out/精灵公寓.app` 启动，避免在源码根目录直接运行包内二进制导致相对库路径冲突。

## 实现与边界

- native/life.cpp 根据饱腹、精力、心情、作息及偏好给行动打分。game/spirit.gd 和 game/bunny.gd 根据决策更新移动与动作。
- game/room.gd、model.gd 和 felt.gdshader 构造三维楼层、家具和材质。game/home.gd 负责输入、相机、存档和经营，hud.gd 绘制界面，chimes.gd 合成提示音。
- 当前使用固定家具和房间内预设活动点。精灵暂时不会跨楼层串门。自由摆家具、跨地区商店和长期记忆尚未实现。
- 雪林由内置 ImageGen 生成，[生成记录](docs/art.md)。角色、家具和房屋由代码生成，游戏运行不需要联网或生成模型。
- [Godot 引擎许可](https://godotengine.org/license/) 和 [godot-cpp 许可](https://github.com/godotengine/godot-cpp/blob/godot-4.5-stable/LICENSE.md)。

## 精灵模型与毛发

奶芙的 141 帧透明动画由 Blender Cycles 离线渲染。呼吸、歪头和道具动作往返播放，行走按移动距离选帧，左右方向分别渲染。耳朵和蝴蝶结会随转身改变遮挡关系。Godot 在三维场景中按落脚点放置精灵，按房间开关灯调整明暗。近距离观察时，角色的毛发光影已经烘焙，无法随镜头自由旋转。

栗栗和星眠仍使用 GLB 分件模型和短绒着色器。招租与租客档案使用透明立绘。所有角色都由脚本建模，无需视频生成服务。

- [实时角色对照](docs/realtime.png) · [上一版角色](docs/original.png)
- [Cycles 灯光测试](docs/cycles.png) · [入住申请](docs/invite.png) · [租客详情](docs/resident.png)

模型和立绘已随源码保存。重做资产才需要 Python 和 Blender。用 Python 3.13 建一个独立环境，安装 bpy 5.3.1 和 NumPy 2.5.5。脚本用固定种子采样毛发。打开 Blender 工程后可编辑各部位的旋转中心、毛发曲线、布料、相机和灯光。模型用分件旋转中心控制动作。

```sh
python3.13 -m venv .tools/studio
.tools/studio/bin/python -m pip install bpy==5.3.1 numpy==2.5.5
.tools/studio/bin/python tools/sculpt.py
mkdir -p out/Studio
.tools/studio/bin/python tools/studio.py --clear --actor 0 --size 800 --samples 26 --out assets/portraits/bunny.png --blend out/Studio/NaiFu.blend
.tools/studio/bin/python tools/studio.py --clear --actor 1 --size 800 --samples 26 --out assets/portraits/fox.png
.tools/studio/bin/python tools/studio.py --clear --actor 2 --size 800 --samples 26 --out assets/portraits/kitten.png
.tools/studio/bin/python tools/studio.py --trio --size 1680 --samples 40 --density 1.19 --out docs/cycles.png
.tools/studio/bin/python tools/studio.py --size 528 --clear --samples 14 --density .93 --clips all
./run.command -- --portraits
```

动画脚本默认跳过已有文件。单独重做某个动作可将 `--clips all` 换为 `--clips sleep --force`。渲染后运行奶芙专项测试，检查贴图导入设置和镜头效果。

最后一条命令用于检查原有的三个实时模型，在 .tools 下输出正面、侧面、拿道具和开心表情的四张实机检查图。它不会读写玩家进度。
