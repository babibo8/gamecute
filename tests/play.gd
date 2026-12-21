extends RefCounted

# Exercise in-game controls using viewport coordinates. Do not touch player data.
var g
var fails=0
func check(ok,message):
	if not ok:
		printerr("FAIL ",message)
		fails+=1

func tap(x,y):
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=Vector2(x,y)
		event.pressed=down
		g._input(event)
	await g.get_tree().process_frame
	await g.get_tree().process_frame

func tap_raise():
	if not g.ui.buttons.has("raise"):
		check(false,"missing add-floor button")
		return
	var point=g.ui.buttons["raise"].get_center()
	await tap(point.x,point.y)

func run(game):
	g=game
	if DisplayServer.get_name()=="headless": g.chimes.muted=true
	await g.capture("start")
	await tap(550,745)
	await g.capture("invite")
	check(g.ui.panel=="招租","applicant")
	await tap(882,552)
	check(g.ui.panel=="扩建","no room")
	await tap_raise()
	await g.get_tree().create_timer(2.1).timeout
	check(g.floors==2 and g.coins==930 and not g.building,"add floor")
	await tap(550,745)
	await tap(882,550)
	await tap(882,550)
	check(g.tenants==1 and g.ui.panel=="商量租约","negotiate before entry")
	await tap(1010,652)
	await tap(1010,652)
	check(g.tenants==2,"move in")
	g.ui.toast_time=0.
	await g.capture("two")
	await tap(782,754)
	await tap(714,310)
	await tap(725,389)
	check(g.themes[1]==0,"room style")
	await tap(889,741)
	await tap(705,326)
	await g.capture("stats")
	await tap(880,524)
	g.advance(.136)
	check(g.pets[0].goal==1,"feed")
	g.interact(0,2)
	g.advance(.15)
	g.advance(.038)
	check(g.pets[0].action==2,"sleep")
	g.day+=1
	g.hour=5.95
	g.advance(.12)
	check(g.coins==1120,"collect once per day")
	await tap(661,749)
	await tap_raise()
	await g.get_tree().create_timer(2.).timeout
	g.invite()
	check(g.tenants==3 and g.coins==640 and g.guest==null,"top floor")
	g.expand()
	check(g.floors==3,"limit")
	g.ui.toast_time=0.
	await g.capture("three")
	g.watch(2)
	await g.get_tree().create_timer(.7).timeout
	await g.capture("near")
	var brain=g.pets[0].life
	check(brain.choose(Vector3(4,70,40),14,0,1)==1,"hunger")
	check(brain.choose(Vector3(83,4,40),23,0,1)==2,"energy")
	g.save_path="user://test-only.cfg"
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK and cfg.get_value("home","tenants")==3 and cfg.get_value("home","coins")==640,"save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("GAMEPLAY TEST failures=",fails)
	g.get_tree().quit(fails)
