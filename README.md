# 精灵公寓 · 雪松公寓

Godot 4.5.1 和 C++ 的单机经营原型。你是房东，第一位租客奶芙正在等小狐狸搬到楼上。

![Mac 版实际运行截图](docs/live.png)

## 开始玩

本机可以直接双击 `out/精灵公寓.app`。这是本地签名的试玩包，未公证，应用和开发工具都不纳入 Git。

1. 点击门口的小狐狸，选择加盖二楼。完成后重新点击「招租」邀请栗栗。第三层可邀请星眠。
2. 点击租客摸头。点击床、点心桌、书架、盆栽、窗户和吊灯可触发对应互动。「租客」中可以喂食、查看状态和跟随观察。
3. 「装修」可以给各层切换配色和灯光。每天 06:00 自动收租。起始资金足够加盖两层。
4. 滚轮或双指缩放，拖动平移。Esc 或右键回到全景。空格暂停，时钟旁切换速度，H 隐藏界面。「?」内可以切换提示音。

本地存档为 `user://snowhouse.cfg`，macOS 下位于 `~/Library/Application Support/Godot/app_userdata/精灵公寓/`。每十秒和扩建、招租、装修时保存。关闭后暂停模拟。

![二层公寓运行截图](docs/expanded.png)

## 运行源码

本机使用 `./run.command`。在新的 Mac 上需要 Git、Xcode 命令行工具、Python 3、Godot 4.5.1。把 Godot 放在 Applications 或 .tools 目录，也可用 GODOT 环境变量指定可执行文件。首次构建通过 Git 和 pip 下载 godot-cpp 及 SCons。修改 C++ 后可执行 `./build.sh`。

```sh
./run.command
./run.command -- --test-play
```

测试需要图形环境，使用独立测试存档，截图放在 .tools。测试代码位于 tests/play.gd，覆盖房间上限、租金结算、原生决策、扩建、入住、换色、喂食、休息及存档内容。最终输出应包含 `GAMEPLAY TEST failures=0`。

生成 Mac 应用时，把 Godot 4.5.1 官方导出模板里的 macos.zip 放进 .tools/templates/，运行 `./package-mac.sh`。导出会重新构建通用架构的发布版扩展并检验签名。用 Finder 双击应用或通过 `open out/精灵公寓.app` 启动，避免在源码根目录直接运行包内二进制导致相对库路径冲突。

## 实现与边界

- native/life.cpp 根据饱腹、精力、心情、作息及偏好给行动打分。game/spirit.gd 负责移动和程序化姿态。
- game/room.gd、model.gd 和 felt.gdshader 构造三维楼层、家具和材质。game/home.gd 负责输入、相机、存档和经营，hud.gd 绘制界面，chimes.gd 合成提示音。
- 当前使用固定家具和房间内预设活动点。精灵暂时不会跨楼层串门。自由摆家具、跨地区商店、长期记忆和全套预渲染动作尚未实现。
- 雪林由内置 ImageGen 生成，[生成记录](docs/art.md)。角色、家具和房屋由代码生成，游戏运行不需要联网或生成模型。
- [Godot 引擎许可](https://godotengine.org/license/) 和 [godot-cpp 许可](https://github.com/godotengine/godot-cpp/blob/godot-4.5-stable/LICENSE.md)。

## 精灵模型与毛发

0.2 版有两套共用造型的资产。公寓里的精灵用 GLB 分件模型和短绒着色器，可以转身、抬爪和眨眼。招租和租客档案用 Blender Cycles 离线渲染的透明静态立绘。两者都不调用视频生成服务。

- [实时角色对照](docs/realtime.png) · [上一版角色](docs/original.png)
- [Cycles 灯光测试](docs/cycles.png) · [入住申请](docs/invite.png) · [租客详情](docs/resident.png)

模型和立绘已随源码保存。重做资产才需要 Python 和 Blender。用 Python 3.13 建一个独立环境，安装 bpy 5.3.1 和 NumPy 2.5.5。脚本用固定种子采样毛发。打开 Blender 工程后可编辑各部位的旋转中心、毛发曲线、布料、相机和灯光。模型使用分件动画，没有完整骨骼和动作序列。

```sh
python3.13 -m venv .tools/studio
.tools/studio/bin/python -m pip install bpy==5.3.1 numpy==2.5.5
.tools/studio/bin/python tools/sculpt.py
mkdir -p out/Studio
.tools/studio/bin/python tools/studio.py --clear --actor 0 --size 800 --samples 26 --out assets/portraits/bunny.png --blend out/Studio/NaiFu.blend
.tools/studio/bin/python tools/studio.py --clear --actor 1 --size 800 --samples 26 --out assets/portraits/fox.png
.tools/studio/bin/python tools/studio.py --clear --actor 2 --size 800 --samples 26 --out assets/portraits/kitten.png
.tools/studio/bin/python tools/studio.py --trio --size 1680 --samples 40 --density 1.19 --out docs/cycles.png
./run.command -- --portraits
```

最后一条命令在 .tools 下输出正面、侧面、拿道具和开心表情的四张实机检查图。它不会读写玩家进度。
