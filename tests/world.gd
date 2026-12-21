extends RefCounted
var g
var ui
var issues=0

func check(ok,what):
	if not ok:
		issues+=1
		printerr("FAIL ",what)

func mouse(pos,down):
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=pos
	event.pressed=down
	g._input(event)

func move(pos):
	var e=InputEventMouseMotion.new()
	e.position=pos
	g._input(e)

func drag(a,b):
	mouse(a,true)
	for i in 10: move(a.lerp(b,.1*(i+1)))
	mouse(b,false)
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw

func tap(p):
	mouse(p,true)
	mouse(p,false)
	ui.queue_redraw()
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw

func button(id):
	if not ui.buttons.has(id):
		check(false,"missing "+id)
		return
	await tap(ui.buttons[id].get_center())

func shot(name):
	ui.toast_time=0.
	await g.capture("world_"+name)

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.chimes.muted=true
	var m=g.layout
	await shot("home")
	await button("world")
	check(ui.panel=="世界地图","open")
	await shot("forest")
	await button("zone1")
	await shot("sea")
	await button("zone2")
	await shot("sky")
	await button("zone0")
	await button("design")
	await shot("edit")
	var original=m.plots.duplicate(true)
	await button("moveMain")
	await button("kind1")
	await button("zone1")
	await tap(Vector2(710,356))
	check(m.plots[1][1]==1 and m.plots.size()==original.size(),"shop relocated")
	await button("undo")
	check(m.plots==original,"undo move")
	await button("redo")
	await button("tray2")
	await button("kind13")
	await tap(Vector2(680,305))
	check(m.plots.size()==original.size(),"collision")
	await tap(Vector2(820,565))
	check(m.plots.size()==original.size()+1,"coral")
	await button("remove")
	await tap(Vector2(817,507))
	check(m.plots.size()==original.size(),"remove")
	await button("tray4")
	await button("kind23")
	await drag(Vector2(540,443),Vector2(765,443))
	check(m.plots.size()>original.size()+5,"paint")
	await button("undo")
	check(m.plots.size()==original.size(),"undo whole stroke")
	await button("design")
	await shot("relocate")
	var original_pos=m.plots[1][2]
	await drag(Vector2(708,266),Vector2(763,241))
	check(m.plots[1][2]==original_pos,"exploring cannot move shops")
	await button("design")
	await drag(Vector2(708,266),Vector2(763,241))
	await button("design")
	check(m.plots[1][2].is_equal_approx(Vector2(766,332)),"drag")
	await button("closer")
	await shot("zoom")
	await button("resetMap")
	await tap(m.plots[1][2]-Vector2(0,87))
	check(ui.panel=="店内" and ui.district==0,"shop link")
	await button("upgrade")
	check(g.town.level[0]==1,"open shop")
	await button("close")
	check(ui.panel=="世界地图","return")
	await tap(m.plots[1][2]-Vector2(0,87))
	check(ui.panel=="店内","enter from sea")
	await button("close")
	await button("zone0")
	await button("design")
	await button("moveMain")
	await button("kind1")
	await tap(Vector2(344,449))
	check(g.town.level[0]==1 and m.plots[1][1]==0,"shop state")
	g.town.hire(0,2,4,g.coins,g.day,false)
	g.town.stock[0]=2
	check(g.town.start(0),"start pending order")
	var pending=g.town.remaining[0]
	await button("moveMain")
	await button("kind1")
	await button("zone2")
	await tap(Vector2(1088,470))
	check(m.plots[1][1]==2 and g.town.batch[0]==2 and g.town.remaining[0]==pending,"live order moved")
	await button("fold")
	await button("fold")
	await button("design")
	await button("manage")
	await button("locate")
	check(ui.panel=="世界地图" and ui.tool==1 and m.zone==2,"district relocation shortcut")
	g.save_path="user://test-layout.cfg"
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"saved")
	var copy=ui.Layout.new()
	copy.restore(cfg)
	check(copy.plots==m.plots,"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("WORLD TEST failures=",issues)
	g.get_tree().quit(issues)
