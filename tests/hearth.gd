extends "res://tests/community.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_hearth.cfg"
	g.hour=19.5
	g.speed=0
	check_steps()
	await check_rows()
	await check_skies()
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("HEARTH TEST failures=",issues)
	g.get_tree().quit(issues)

func check_steps():
	var crew=ui.Crew
	var bend=Curve2D.new()
	for p in [Vector2.ZERO,Vector2(75,0),Vector2(75,18),Vector2(0,18)]: bend.add_point(p)
	var last=1.
	for d in 169:
		var bearing=crew.heading(bend,d)
		check(absf(bearing-last)<.17,"turn through front")
		check(is_equal_approx(-bearing,crew.heading(bend,d,true)),"reverse path")
		last=bearing
	for who in 15:
		for side in [-1.,0.,1.]:
			var pose=crew.travel_pose(who,side,0)
			check(pose[0] and is_equal_approx(pose[2],-side*crew.PIVOT_X[who]),"turn pivot")
			check(is_equal_approx(crew.hand(side,0).x,-crew.hand(-side,0).x),"carry at wrist")
	var trip={"first":bend,"last":null,"split":1.,"job":[0,0,2],"start":0,"end":0,"back":true,"time":0.}
	for j in range(0,46):
		trip.time=j*.01
		var outgoing=g.commute.work_frame(2,trip)
		trip.time=1.-j*.01
		var incoming=g.commute.work_frame(2,trip)
		check(outgoing.pos.distance_to(incoming.pos)<.001,"same pickup path")
		check(absf(outgoing.bearing+incoming.bearing)<.001,"reverse hand")
	var pet=g.pets[0]
	pet.play_frame("water",8)
	for n in 100:
		pet.phase=n*.01*pet.PERIOD[4]
		pet.place(.01)
		for drop in pet.drip:
			if drop.visible: check(n>=33 and n<=67 and drop.position.y>=.38,"pour timing")
	pet.display_idle(.1)
	pet.place(.01)
	check(pet.drip.all(func(d): return not d.visible),"clear drops")

func check_rows():
	var m=g.layout
	var front=ui.Front
	ui.open_world()
	ui.magnify=1.65
	ui.focus=Vector2(703,326)
	var box=m.footprint(0,m.plots[0][2])
	check(front.house(g,0,box).windows.size()==g.floors,"single story")
	for i in range(g.floors,3):
		g.floors+=1
		g.add_floor(i)
		g.add_pet(i)
		g.tenants+=1
	g.roof.position.y=g.floors*g.H
	g.rooms[1].lights(false)
	var stack=front.house(g,0,box).windows
	check(stack.size()==3 and not stack[1].lit and stack[2].lit,"room switches")
	g.rooms[2].change(1)
	check(front.house(g,0,box).windows[2].style==1,"renovation updates window")
	g.rooms[2].change(2)
	ui.world_cursor=Vector2(11,300)
	await snap("cedar_doors")
	var point=ui.screen_point(stack[2].area.get_center())
	mouse(point,true)
	mouse(point,false)
	check(ui.panel=="" and g.pan.y>0. and g.zoom>1.,"third floor camera")
	ui.act("world")
	m.expand()
	var site=Vector2(1900,550)
	check(m.put(m.APARTMENT,site),"build apartments")
	var j=m.plots.size()-1
	check(m.improve(j) and m.improve(j),"open both wings")
	var rows=front.house(g,j,m.footprint(j,site))
	check(rows.windows.size()==7 and rows.roofs.size()==3,"7-room facade")
	ui.focus=site-Vector2(0,122)
	ui.magnify=2.
	for bay in rows.windows:
		check(front.window_at(g,j,bay.area.get_center())==bay.unit,"wing correspondence")
	await snap("wing")
	ui.visit_window(j,6)
	check(ui.in_apartment() and ui.level_index==6 and not ui.overview and ui.suite_base==6,"open upper wing")
	ui.resume_view()
	var store=g.town
	store.upgrade(0,g.coins,1)
	var site_data=ui.neighborhood().site(store,0)
	site_data.decor=[[0,200,540],[3,740,540]]
	check(front.store_state(g,m.plots[1]).items.size()==2,"real display")
	ui.visit_item(1)
	await snap("counter")
	ui.act("mapBack")

func check_skies():
	var sky=ui.Climate
	var room=g.rooms[0]
	var wet=sky.light(15,12.,4.)
	var clear=sky.light(16,12.,4.)
	check(wet.rain>.6 and wet.beam<clear.beam and clear.rain==0.,"rain softens sun")
	check(sky.light(15,12.,4.,1).rain==0. and sky.light(15,12.,4.,2).rain==0.,"no rain underwater or above clouds")
	for day in [1,2,8,9,15,16,22,23]:
		for hour in [0.,5.,6.4,12.,18.,20.,23.99]:
			var light=sky.light(day,hour,5.)
			check(light.sun>=0. and light.sun<=1. and light.gold<=1. and light.gold>=0.,"exposure bounds")
			g.day=day
			g.hour=hour
			g.frame(.1)
			g.set_light()
			check(room.last_climate==light.kind and is_equal_approx(room.daylight,light.sun),"shared season")
			check(is_equal_approx(room.pool.material_override.get_shader_parameter("azimuth"),light.angle),"moving shadow")
			check(room.flakes[0].visible==(light.kind in [0,2,4,6,7]),"window particles")
	for z in 3:
		ui.region(z)
		ui.framing=true
		ui.focus=Vector2(729,377)
		ui.magnify=1.31
		g.hour=18.1
		g.day=15
		await snap("showers"+str(z))
		if z==0:
			g.day=8
			g.hour=6.8
			await snap("blossom")
			g.day=1
			g.hour=19.53
			await snap("bluehour")
	ui.framing=false
	ui.region(0)
	g.economy=true
	g.set_light()
	check(not room.pool.visible,"economy skips projected lights")
	g.economy=false
	g.set_light()
	check(room.pool.visible,"detail restores projection")
