extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_cutaway.cfg"
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await button("world")
	var m=g.layout
	for z in 3:
		await button("zone"+str(z))
		await button("expandLand")
		await tap(ui.navigator.end-Vector2(21,12))
		var n=m.plots.size()
		check(m.put(26,Vector2(2160,1260)),"build apartment")
		var units=m.plots[n][3]
		for i in 3:
			if i>0: units.append(m.Flats.empty((z+i)%3))
			check(m.Flats.sign(m.plots,units[i],i,z*3+i,ui.Lease.BASE[i],7,0,g.day,g.hour),"occupy")
		await enter(n)
		check(ui.overview and ui.stories.size()==3,"three rooms")
		await capture("block"+str(z))
		var bottom=ui.suite_to_screen(Vector3(0,-.95,3.6))
		var peak=ui.suite_to_screen(Vector3(4.96,3*ui.Suite.HEIGHT+2.65,-1.))
		check(bottom.y<663 and peak.y>80,"cutaway clear of HUD")
		await button("unit1")
		check(not ui.overview and ui.suite==ui.stories[1],"enter floor")
		await capture("suite"+str(z))
		var original=ui.suite.plan.spots.duplicate()
		await button("flatFurnish")
		check(ui.suite_edit and ui.panel==ui.EDIT,"edit")
		await button("berry")
		await button("item7")
		await button("stash")
		await drag(ui.buttons.item5.get_center(),ui.project(Vector2(-2.56,-1.45)))
		check(ui.draft[5]!=null,"drag chair")
		await button("back")
		check(ui.draft[5]==null,"undo")
		await button("forward")
		await capture("renovate"+str(z))
		await button("discard")
		check(ui.suite.plan.spots==original and units[1].size()==6,"discard")
		await button("flatFurnish")
		await button("garden")
		await button("item8")
		await button("stash")
		await button("apply")
		check(units[1].size()==7 and units[0].size()==6,"separate furniture")
		var custom=units[1][6].duplicate(true)
		await button("flatStyle")
		check(units[1][6]==custom and ui.suite.plan.spots[8]==null,"theme retains decor")
		await button("showBlock")
		await button("mapBack")
		check(m.put(26,Vector2(2180,1280),n),"move")
		await enter(n)
		check(ui.stories[1].plan.spots[8]==null,"reopen")
		await button("mapBack")
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"local")
	var cloud=preload("res://game/cloud_save.gd")
	var restored=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(cfg))))
	check(restored!=null and restored.get_value("world","plots")==m.plots,"cloud")
	var card=ui.Postcard.decode(ui.Postcard.encode(g))
	check(card!=null and card.get_value("world","plots")[-1][3][1].size()==3,"visitor preview")
	var row=m.plots[-1][3][1]
	row[4]=0
	check(m.Flats.sign(m.plots,row,1,row[1],110,7,0,g.day,g.hour) and row.size()==7,"renew leaves furniture")
	row[6][0]=null
	check(not m.Flats.valid(m.plots[-1][3],{}),"invalid room")
	print("CUTAWAY TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
