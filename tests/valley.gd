extends "res://tests/community.gd"

func stroke(a,b):
	mouse(ui.screen_point(a),true)
	for i in range(1,13): move(ui.screen_point(a.lerp(b,i/12.)))
	mouse(ui.screen_point(b),false)

func arrive():
	for i in 480:
		ui.stroll.advance(ui,1./60.)
		if not ui.stroll.route: return
	check(false,"walking time limit")

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_valley.cfg"
	g.hour=15.
	g.speed=0
	ui.open_world()
	var m=g.layout
	var c=g.commute
	m.expand()
	ui.magnify=1.
	ui.focus=Vector2(2040,540)
	await press("design")
	await press("tray4")
	await press("kind43")
	stroke(Vector2(2040,360),Vector2(2040,720))
	var center=Vector2(2040,540)
	check(c.lattice(m,0).is_point_solid(m.cell(center)),"water blocks foot traffic")
	check(not m.put(m.STREAM,m.plots[0][2]),"keep front door dry")
	var a=center-Vector2(160,32)
	var b=center+Vector2(160,-32)
	var detour=c.path(m,0,a,b)
	check(detour and detour.get_baked_length()>460.,"reroute along the bank")
	await press("kind44")
	stroke(Vector2(1890,405),Vector2(1940,405))
	check(c.lattice(m,0).get_point_weight_scale(m.cell(Vector2(1890,405)))>4.,"slope cost")
	await press("kind45")
	stroke(center,center)
	var quick=c.path(m,0,a,b)
	check(quick and quick.get_baked_length()<350.,"use the bridge")
	await press("undo")
	check(c.lattice(m,0).is_point_solid(m.cell(center)),"undo closes crossing")
	await press("redo")
	check(not c.lattice(m,0).is_point_solid(m.cell(center)),"redo opens crossing")
	await snap("valley_tray")
	await press("gradeSoil")
	stroke(center,center)
	check(not m.relief(0).has(m.cell(center)),"level terrain")
	await press("undo")
	check(m.relief(0).get(m.cell(center))==m.BRIDGE,"undo leveling")
	await press("design")
	check(m.put(1,Vector2(2320,535)),"bakery")
	check(m.put(26,Vector2(1750,520)),"house")
	check(m.put(m.LIFT,Vector2(2220,880)),"lift")
	c.refresh(g)
	snapshot("valley")
	var cfg=ConfigFile.new()
	cfg.load(g.save_path)
	var copy=m.get_script().new()
	copy.restore(cfg)
	check(copy.relief(0)==m.relief(0) and copy.plots==m.plots,"relief save/load")
	ui.focus=Vector2(1950,540)
	await press("walkStreet")
	var walk=ui.stroll
	check(walk.zone==0,"enter walking mode")
	stroke(Vector2(2000,665),Vector2(2000,665))
	check(walk.route!=null,"click to walk")
	walk.advance(ui,.3)
	var foot=walk.feet
	var shop=ui.hit_map(Vector2(2320,445))
	stroke(Vector2(2320,445),Vector2(2320,445))
	check(walk.route and walk.feet==foot and walk.dest==shop,"redirect from current footfall")
	await snap("valley")
	arrive()
	check(ui.panel=="店内" and ui.shop_plot==shop,"arrive at the correct branch")
	foot=walk.feet
	var camera=ui.focus
	ui.act("mapBack")
	check(ui.panel=="世界地图" and walk.zone==0 and foot.distance_to(walk.feet)<1. and camera==ui.focus,"leave by the same door")
	check(walk.walk(ui,0,Vector2.ZERO),"walk home")
	arrive()
	check(ui.panel=="" and ui.destination_plot==0,"arrive at main apartment")
	ui.act("world")
	check(walk.zone==0 and walk.feet.distance_to(m.plots[0][2])<70.,"resume from home")
	ui.act("zone1")
	arrive()
	check(ui.overlay=="ride" and ui.passenger==-1,"walk to lift and board alone")
	ui.finish_ride()
	check(walk.zone==1 and m.zone==1 and walk.feet.distance_to(m.plots[m.station(1)][2])<65.,"continue on foot from sea stop")
	ui.act("zone2")
	arrive()
	ui.finish_ride()
	check(walk.zone==2 and m.zone==2,"continue into sky")
	ui.back()
	check(walk.zone==-1 and ui.panel=="世界地图","right click stops walking")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("VALLEY TEST failures=",issues)
	g.get_tree().quit(issues)
