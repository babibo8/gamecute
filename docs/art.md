# 雪林背景

文件为 [assets/dusk.png](../assets/dusk.png)。用内置 ImageGen 生成，作为相机后方的独立远景。提示词如下。

> A widescreen 16:9 full bleed game environment BACKGROUND PLATE, no text, no interface. An empty snowy clearing in a magical miniature snowy fir forest at twilight for a cozy cute dollhouse management game. High-end tactile stylized 3D animated feature look, softly rounded shapes of snowy spruce boughs, gorgeous luminous snow, distant layers of pine silhouettes in periwinkle mist, a few faint glowing warm stars, a small crescent moon near top right. Blue hour, rich deep indigo to dusky lilac sky, hints of peach sunset very low on horizon, snow ground is cool soft pale blue. At the far left and right sides ONLY, tall stylized fluffy snow-covered conifer trees cropped by the edges, lightly defocused, a few berry bushes in lower corners. The middle 75 percent across is open, empty alpine meadow, snowy rolling hills, distant hillsides of conifers. Slightly elevated front view, no strong perspective. The ground is bottom 32% of image, flat on bottom with soft blue dappled shadows. Gentle atmospheric depth, natural serene low contrast bokeh animated film landscape. No footprints, no snow falling in foreground, no paths, no buildings, no creatures, no man-made objects, no titles, no logo.

## 街区店铺

[莓果镇](../assets/districts/berry.png)、[风铃谷](../assets/districts/valley.png) 和 [月见湖](../assets/districts/lake.png) 的店面是使用内置 ImageGen 生成的三张静态布景。统一使用正面视角、雪地前景和暖色橱窗。各自的主题为草莓烘焙屋、山谷花铺和湖畔星光书屋。雪花、操作界面和店铺经营由游戏运行时处理。

## 世界与店铺内景

[世界资产目录](../assets/world) 内有三张由内置 ImageGen 生成的区域底图、三张店内背景和四张透明图集。森林使用冬日雪地，海底使用浅水珊瑚与光斑，云端使用日出云海。建筑、庭院摆件、海洋和云端物件独立绘制，铺路、粒子、足底阴影与放置逻辑由 Godot 运行时处理。

店内场景为正面视角，画面中部预留柜台。游戏将精灵店主放在柜台后，按柜台边缘重新绘制前景遮挡，顾客和商品显示在前面。草莓塔、花束和星图册各有三种搭配，使用 goods.png 中的九个透明图块。角色使用 Blender Cycles 的透明动作帧。游戏与演示均未使用视频生成模型。
