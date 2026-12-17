# 精灵公寓 · 雪松公寓

0.8.1 版使用 Godot 4.5.1 和 C++ 开发。你是房东，第一位租客奶芙正在等小狐狸搬到楼上。

![Mac 版实际运行截图](docs/live.png)

## 开始玩

本机可以直接双击 `out/精灵公寓.app`。这是本地签名的试玩包，未公证，应用和开发工具都不纳入 Git。

1. 点击门口的小狐狸，选择加盖二楼。完成后重新点击「招租」，和栗栗谈好房租与租期再签约。第三层可邀请星眠。
2. 点击租客摸头。点击床、点心桌、书架、盆栽、窗户和吊灯可触发对应互动。「租客」中可以喂食、查看状态和跟随观察。
3. 「装修」可以给各层切换配色和灯光。每天 06:00 按有效租约收租。起始资金足够加盖两层。
4. 滚轮或双指缩放，拖动平移。Esc 或右键回到全景。空格暂停，时钟旁切换速度，H 隐藏界面。「?」内可以切换提示音。

本地存档为 `user://snowhouse.cfg`，macOS 下位于 `~/Library/Application Support/Godot/app_userdata/精灵公寓/`。每十秒和扩建、招租、装修时保存。关闭后暂停模拟。

![二层公寓运行截图](docs/expanded.png)

[三层公寓与精灵比例](docs/occupied.png)

## 和精灵谈房租

打开左上角「世界地图」旁的「租约」，查看每个房间的租金、收租日期和剩余次数。旧存档里的租客和新游戏的奶芙沿用原日租，显示为「原约 · 不定期」。点「谈租约」可改签定期合同。新来的精灵先在门口等候，空房准备好后可以直接和它商量。

![栗栗提出两种租期和价格](docs/negotiation.png)

- 日租每次调整 5 金币。租期可以选 3、7 或 14 天。奶芙喜欢长住，栗栗喜欢一周，星眠爱短住。亲密度也会影响预算。
- 点击「和精灵商量」后，精灵可能接受、还价，或提出换个租期保留原价。修改条件后要重新商量。点「签约入住」或「确认续签」才生效。
- 签约后从下一次清晨 06:00 起收款，按约定次数结清。到期后入口变为「待续租」，暂时不再向该租客收租。精灵留在原房间，商店和陪伴活动照常。签好新约后继续收租，不补收等待期间的房租。

[查看租约](docs/leases.png) · [续租提醒](docs/renewal.png)

## 布置自己的世界

从公寓左上角的「世界地图」进入雪松森林、珊瑚海和云上花园。地图上有一个公寓和三处店面，点击即可进入，未开业的店面会打开经营面板。建筑入口图标保持相同造型，点进公寓后可以看到实际楼层。

![雪松森林布置](docs/forest.png)

- 在地图上直接拖动建筑或摆件。按住空地拖动可平移放大后的地图，滚轮和双指手势缩放，F 返回全景。
- 点击「布置世界」打开素材栏。选一种建筑、庭院摆件、海底或云端景物，再点地面放下。也可以从素材栏直接拖出。选择「铺路」后按住鼠标连续绘制，点击「收起」可以移除摆件和小路。使用「隐藏素材」可腾出下方的空间。
- 跨区域搬家时，先选中建筑或摆件，再切换顶部区域，点新位置放下。也可从「街区」的店铺外景点击「搬迁」。公寓、三家店铺各有一栋，移动不收费，店铺等级、库存、在售订单及营业进度均保留。
- 红色预览表示不能放置。右键或 Esc 取消当前操作。可用按钮或 Command+Z 撤销，Command+Shift+Z 重做。每次落位自动保存，撤销历史限本次运行的最近 40 步。
- 目前三张地图为独立的 2.5D 场景。区域内有 26 类可布置物，含 3 种路面。地图底图与边缘远景固定，三张地图合计最多放置 420 个物件，路面按铺设段数计算。海螺屋、灯塔和风车屋是装饰建筑。商店搬家后保留店内主题。

[布置模式](docs/edit.png) · [珊瑚海](docs/sea.png) · [云上花园](docs/sky.png) · [烘焙屋](docs/bakery.png) · [书屋接单](docs/books.png)

## 星铃电梯和九位旅行伙伴

打开「世界地图」，点击左上角「安装电梯」，选择空地放下。也可以从「布置世界」的「建筑」栏选择星铃电梯。安装免费，三个站点占用三个物件名额。其他两站会自动寻找空位，三站全部有空位才会安装成功。可以在各自的领地内拖动站点。收起时三站一起收起，撤销可恢复。

![选站与同行精灵](docs/lift.png)

点击电梯或「乘坐电梯」，用左右箭头选择同行精灵或独自出发。上层是云上花园，中层是雪松森林，下层是珊瑚海。按 Esc 或点击「直接到站」可以跳过动画。到站时更新领地、同行精灵的位置和旅行记录。切换顶部地图标签只切换视角，不带走精灵。

![精灵手册](docs/passport.png)

- **雪松森林**有小棕熊蜜团、蘑菇刺猬菇菇和松鼠榛果。
- **珊瑚海**有六角螈桃泡、小蓝鲸蓝鲸糖和海豹雪团。
- **云上花园**有飞行小鸡啾啾、雪鸮月绒和薄荷龙芽芽。
- 点击地图上的精灵，或从左下角「精灵手册」找到它。每天第一次陪伴可增加 1 点亲密度。每到一个新领地增加 1 点亲密度，首次异地旅行获得 20 金币，集齐三个邮戳再得 40 金币。重游不重复发奖。
- 九位伙伴在各自的领地散步、游泳或飞行，空闲时会光顾当地商店。值班时只能在店里找到它，点手册里的按钮就能去探班。下班后它会回到原来的领地。九位伙伴目前可以旅行和受雇，暂时不能签约入住公寓。

[海底](docs/travel-sea.png) · [升降途中](docs/ride.png) · [云端](docs/travel-sky.png) · [新顾客](docs/shopper.png) · [素材与生成提示词](docs/travel-art.md)

## 当一天房东

- 打开「信箱」，读精灵的心愿信，点击信里的按钮去陪伴它。完成动作后回信箱领取金币和亲密度。每位租客每天能领一次，未领取的谢礼会保留。
- 首次完成心愿可收到房间摆件。「装修」选楼层后点击「布置谢礼」，可以选床边、书架旁或门边，也可把摆件移到别的楼层。
- 第二位租客入住后，在「租客」里选择一位精灵，邀请邻居上门吃点心、读故事。结束时两位精灵各恢复 12 点心情和 6 点饱腹。安排别的活动可以提前结束串门。
- 在「街区」选择一间店铺。精灵自动活动或接受房东安排都可以备货。每次完成对应活动可获得一份货品，间隔至少 36 个游戏分钟，最多存 12 份。

| 租客 | 店铺 | 备货活动 | 货品 | 开店金币 |
| --- | --- | --- | --- | ---: |
| 奶芙 | 草莓烘焙屋 | 吃草莓 | 草莓塔 | 160 |
| 栗栗 | 山谷花铺 | 浇花 | 雏菊束 | 230 |
| 星眠 | 星光书屋 | 看雪 | 星图册 | 320 |

![精灵串门](docs/neighbors.png)

## 招店员和看账本

![九位店员实机对照](docs/crew.png)

在「街区」选店并支付开店费，点击「招聘店员」。也可以从地图进店，点左上角的招聘按钮。九位伙伴都能应聘，每家店同时只有一个班次，同一只精灵不能在两家店同时上班。

![招聘店员](docs/hiring.png)

- 选 4 或 8 个游戏小时，时薪为 7 到 9 金币。开班时预付整班工资，余额不足时不能开班。到点自动下班，库存保留，下一班需要重新招聘。
- 开班 15 分钟后备好第一份货，之后有星标的熟手每 45 分钟备一份，其他店员每小时一份。公寓租客的备货活动仍然有效。
- 「委托经营」会自动备货、上架和收款，临近下班时只自动上架来得及卖完的批次。「手动上架」由店员备货，房东上架和收款。点击店内左上角的当班精灵可以切换模式。已上架的商品下班后仍可卖完并手动收款。
- 进店为客人挑装饰、丝带或书签，选对可以拿小费。材料费在收款时扣除，草莓塔每份 14、雏菊束 20、星图册 27 金币。店铺最高可扩到三级，亲密度也影响售价。

![进店接单](docs/shop.png)

从店内或「街区 → 账本 → 经营报表」查看单店、全部店铺、累计及最近七天的数据。商品收入加小费，再减去材料费和工资，得到经营利润。利润再扣除开店与扩建投入，得到店铺净现金流。房租和旅行奖励单独记在公寓账本里。

![经营报表](docs/business.png)

报表从更新后的第一笔店铺交易开始统计。旧档保留已开的店、库存和历史销量，不追补旧收支。更新前已上架的批次可以直接结算，不补扣材料费。

## 近看奶芙

打开「租客」，选择奶芙并点击「近距离观察」。按 H 进入沉浸模式。摸摸她的头，或点草莓蛋糕、床、书架、花盆和窗户，看她在房间里活动。

![奶芙歪头](docs/naifu.png)
![奶芙睡觉](docs/naifu-sleep.png)

## 运行源码

本机使用 `./run.command`。在新的 Mac 上需要 Git、Xcode 命令行工具、Python 3、Godot 4.5.1。把 Godot 放在 Applications 或 .tools 目录，也可用 GODOT 环境变量指定可执行文件。首次构建通过 Git 和 pip 下载 godot-cpp 及 SCons。修改 C++ 后可执行 `./build.sh`。

```sh
./run.command
./run.command -- --test-play
./run.command -- --staff-test
./run.command -- --staff-tour --record
./run.command -- --lease-test
./run.command -- --lease-tour --record
./run.command -- --residents
./run.command -- --village
./run.command -- --tour
./run.command -- --lift-test
./run.command -- --lift-tour --record
./run.command -- --world-test
./run.command -- --world-tour --record
./run.command -- --bunny-test
```

测试需要图形环境，使用独立测试存档，截图放在 .tools。测试代码位于 tests/play.gd，覆盖房间上限、租金结算、原生决策、扩建、入住、换色、喂食、休息及存档内容。最终输出应包含 `GAMEPLAY TEST failures=0`。

奶芙专项测试在 tests/bunny.gd 中。程序会检查每张贴图的透明边界与 mipmap，在跟随镜头里模拟 34 秒互动并验证全部 13 组动作，成功时输出 `BUNNY TEST failures=0`。追加 `--record` 可将每秒 30 帧的画面保存到 .tools/replay。其他两位租客的动作、房间灯光和串门由 `--residents` 检查。`--village` 会点击实机按钮检查收信、摆件、交易、接单与读档。独立经营规则测试可执行 `godot --headless --script tests/town.gd`。使用 `--tour --record` 可在 .tools/tour 下生成三位精灵与街区的实机演示帧。测试不使用玩家存档。

店铺规则使用 `godot --headless --script tests/payroll.gd` 检查三店并行、预付工资、重复应聘、快进、历史订单和七天报表。`--staff-test` 检查实际按钮、跨日、换班、探班和存档，并加载九位精灵的全部动画帧，按工作帧检查托盘轨迹和货品落点。加上 `--record` 可在 .tools/staff_cast 下逐个录制店员特写。`--staff-tour --record` 会在 .tools/staff_tour 下保存 1050 帧实机演示。

租约规则使用 `godot --headless --script tests/leases.gd` 测试。`--lease-test` 覆盖还价、改期、签约、旧约转换、到期、续租和读档。`--lease-tour --record` 生成 720 帧独立示范，展示栗栗签约和地图比例。

地图规则可用 `godot --headless --script tests/layout.gd` 单独检查。`--world-test` 用鼠标事件验证跨区移动、重叠判断、整笔撤销、营业中搬店和存档。`--world-tour --record` 会在独立测试场景中预先开业三家店，输出 930 帧实机画面到 .tools/atlas_tour。

使用 `godot --headless --script tests/transit.gd` 验证三站安装、撤销、容量、存档和旅行奖励。`--lift-test` 检查点击、同行、跨区、独行、店内接单与读档。`--lift-tour --record` 在 .tools/lift_tour 下输出 990 帧实机画面。

生成 Mac 应用时，把 Godot 4.5.1 官方导出模板里的 macos.zip 放进 .tools/templates/，运行 `./package-mac.sh`。导出会重新构建通用架构的发布版扩展并检验签名。用 Finder 双击应用或通过 `open out/精灵公寓.app` 启动，避免在源码根目录直接运行包内二进制导致相对库路径冲突。

## 实现与边界

- native/life.cpp 根据饱腹、精力、心情、作息及偏好给行动打分。game/spirit.gd 和 game/plush.gd 根据决策更新移动与动作。
- game/room.gd、model.gd 和 felt.gdshader 构造三维楼层、家具和材质。game/home.gd 负责输入、相机、存档和经营，hud.gd 绘制界面，chimes.gd 合成提示音。
- 公寓目前最多三层、三位租客。家具和活动点固定，谢礼摆件有三个可选位置。串门通过门口换层。关闭游戏后回到各自房间。店铺在游戏时间推进时营业，退出后暂停。
- 雪林和街区布景由内置 ImageGen 生成，[生成记录](docs/art.md)。公寓内三位租客、家具和房间由代码生成，游戏运行不需要联网或生成模型。
- [Godot 引擎许可](https://godotengine.org/license/) 和 [godot-cpp 许可](https://github.com/godotengine/godot-cpp/blob/godot-4.5-stable/LICENSE.md)。

## 精灵模型与毛发

三位公寓租客各有 13 组动作，共 423 帧透明动画，由 Blender Cycles 离线渲染。呼吸、歪头和道具动作往返播放，行走按移动距离选帧，左右方向分别渲染。耳朵和蝴蝶结会随转身改变遮挡关系。Godot 在三维场景中按落脚点放置精灵，按房间开关灯调整明暗。近距离观察时，角色的毛发光影已经烘焙，无法随镜头自由旋转。

九位旅行伙伴采用同一套 Cycles 毛发与灯光流程，每位有待机、眨眼、开心、工作、转身和移动 6 组共 68 帧，合计 612 帧。工作包含 21 帧从低头找盘沿、合拢双手、托起到放回的完整动作，开心包含 17 帧各自的挥爪、摆鳍或拍翅动作。tools/travelling_cast.py 定义各物种的毛色、耳、翼、鳍和尾巴。game/crew.gd 根据步幅与经过时间播放动作。横向移动时会抵消尾巴占用的额外取景偏移。店员的接触点取自正交镜头下的盘沿，Godot 按同一帧的托盘高度和各商品的透明边距对齐盘子和商品。

原有 GLB 分件模型和短绒着色器保留给模型对照测试。招租与租客档案使用透明立绘。三位公寓租客由脚本建模，无需视频生成服务。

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
./tools/render_cast.sh
./tools/render_travellers.sh
./run.command -- --portraits
```

动画脚本按角色分组渲染，默认跳过已有文件，意外中断后可原样再次运行。需要全量重做时追加 `--force`。单独重做栗栗的睡姿可以运行 `.tools/studio/bin/python tools/studio.py --size 528 --clear --samples 14 --density .93 --actor 1 --clips sleep --force`。渲染后运行对应角色的专项测试，检查贴图导入设置和镜头效果。

最后一条命令用于检查原有的三个实时模型，在 .tools 下输出正面、侧面、拿道具和开心表情的四张实机检查图。它不会读写玩家进度。
