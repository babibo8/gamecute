extends "res://tests/community.gd"

func click_at(p):
	mouse(p,true)
	mouse(p,false)
	await g.get_tree().process_frame

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_cedar.cfg"
	g.hour=9.
	g.coins=5000
	ui.compact=true
	var m=g.layout
	var bank=g.town.money
	await press("world")
	await snap("cedar_forest")
	m.expand()
	ui.focus=Vector2(2040,550)
	var base=m.plots.size()
	await click_at(Vector2(500,489))
	await snap("cedar_lot")
	await press("lot26")
	check(m.plots.size()==base+1 and m.plots.back()[0]==m.APARTMENT,"new home on vacant lot")
	await press("fold")
	await press("tray0")
	await press("kind1")
	await click_at(Vector2(1030,472))
	check(m.plots.size()==base+2,"new bakery")
	await press("tray4")
	await press("connectLane")
	await click_at(Vector2(500,408))
	await click_at(Vector2(1030,393))
	check(m.plots.size()>base+12,"automatic paving")
	var paved=m.plots.size()
	await press("undo")
	check(m.plots.size()==base+2,"undo one route")
	await press("redo")
	check(m.plots.size()==paved,"redo route")
	await press("fold")
	await press("tray4")
	await press("kind40")
	await click_at(Vector2(820,489))
	check(m.plots.back()[0]==40,"terrain stroke")
	await press("design")
	await snap("cedar_lane")
	var cfg=ConfigFile.new()
	m.write(cfg)
	var other=m.get_script().new()
	other.restore(cfg)
	check(other.plots==m.plots,"map persisted")
	snapshot("cedar")
	ui.reset_map()
	ui.focus=Vector2(680,445)
	ui.magnify=1.45
	g.commute.refresh(g)
	var spot=m.plots.filter(func(p):return p[0]==8)[0]
	ui.focus=spot[2]+Vector2(0,12)
	ui.limit_view()
	check(g.commute.start_stroll(g,0,1,spot) and g.commute.start_stroll(g,1,0,spot),"walk together")
	g.commute.advance(g,.399)
	check(not g.ties.level(0,1),"no memory before arrival")
	var pos=g.commute.sample(0).pos
	g.commute.advance(g,.002)
	check(pos.distance_to(g.commute.sample(0).pos)<1. and g.ties.level(0,1)==1,"stop without popping")
	var gifts=g.social.given.duplicate()
	check(gifts[0]+gifts[1]==1 and g.community.messages[0][3]==Community.STROLL,"keepsake and news")
	g.commute.advance(g,.09)
	await snap("cedar_friends")
	snapshot("walk48")
	check(cfg.load(g.save_path)==OK,"read stroll")
	var restored=g.commute.get_script().new()
	restored.restore(g,cfg)
	restored.advance(g,.55)
	check(g.social.given==gifts,"no handoff on reload")
	g.commute.advance(g,.55)
	check(not g.commute.trips,"walk home")
	ui.choose_friend(0)
	await press("lifeFromMap")
	check(ui.hero_id==0 and ui.street_tab==5,"map to life")
	await press("streetBack")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("CEDAR TEST failures=",issues)
	g.get_tree().quit(issues)
