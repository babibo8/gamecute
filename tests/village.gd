extends RefCounted

var fails=0
var g

func check(ok,message):
	if not ok:
		fails+=1
		printerr("FAIL ",message)

func press(id):
	await RenderingServer.frame_post_draw
	if not g.ui.buttons.has(id):
		check(false,"missing button "+id)
		return
	var where=g.ui.buttons[id].get_center()
	check(g.ui.at(where)==id,"overlap "+id)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=where
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		g._input(e)
	await g.get_tree().process_frame
	await g.get_tree().process_frame

func shot(tag):
	g.ui.toast_time=0.
	await g.capture(tag)

func run(home):
	g=home
	g.chimes.muted=true
	g.set_process(false)
	var t=g.town
	var original=g.coins
	await press("信箱")
	await shot("letter")
	await press("letterAction")
	check(g.pets[0].goal==1 and not t.ready[0],"real wish")
	for k in 140:
		g.advance(1./660.)
		g.frame(1./30.)
	check(t.ready[0] and t.stock[0]==1,"earned")
	await press("信箱")
	await shot("gift")
	await press("letterAction")
	check(g.coins==original+90 and t.decor[0]==0,"gift")
	await press("letterAction")
	await press("slot2")
	await shot("decor")
	check(t.position[0]==2 and g.rooms[0].ornament.position.x>3.,"ornament")
	await press("close2")
	g.reset_camera()
	g.frame(1.)
	await press("街区")
	await shot("district")
	await press("area1")
	check(g.ui.district==1 and not g.ui.buttons.has("upgrade"),"locked shop")
	await press("area0")
	await press("upgrade")
	await press("staff")
	await press("pickWorker0")
	await press("manualMode")
	await press("hire")
	await press("街区")
	await press("sell")
	check(t.batch[0]==1 and t.stock[0]==0,"put on sale")
	g.advance(.4)
	await shot("trading")
	g.save_path="user://test-village.cfg"
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"save shop")
	var copy=g.Town.new()
	copy.restore(cfg)
	check(copy.batch[0]==1 and is_equal_approx(copy.remaining[0],.6) and copy.position[0]==2,"load shop")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.save_path=g.SAVE_PATH
	g.advance(.61)
	await press("take")
	check(t.sold[0]==1 and g.coins==original+90-160-32+51-14,"settle")
	await press("账本")
	await shot("ledger")
	await press("街区")
	t.stock[0]=2
	await press("visit")
	await press("sell")
	await shot("serve")
	await press("serve"+str(t.preference(0)))
	check(t.tips[0]==16 and t.served[0]==1,"manual service")
	g.ui.cheer_until=0.
	await press("serve"+str(t.preference(0)))
	check(t.tips[0]==32 and t.remaining[0]==0.,"second service")
	await shot("checkout")
	await press("take")
	check(t.sold[0]==3 and g.coins==original+90-160-32+3*(51-14)+32,"tips")
	await press("close")
	await shot("ornament")
	print("VILLAGE TEST failures=",fails)
	g.get_tree().quit(fails)
