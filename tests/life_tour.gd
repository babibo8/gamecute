extends "res://tests/world_tour.gd"

const STILLS={18:"knead",89:"press",240:"arrange",371:"shelve",563:"hello",688:"thanks",976:"share",1090:"newfriends"}
const FRAMES=1215

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	ui.set_process(false)
	g.chimes.muted=true
	ui.draw.connect(cursor)
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		g.invite()
	g.roof.position.y=g.H*3
	var record=g.run_args.has("--record")
	var dest="res://.tools/life_tour"
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	point(Vector2(975,640))
	for k in FRAMES:
		if k in [0,167,334]:
			var job=floori(k/167.)
			g.coins-=g.town.upgrade(job,g.coins,3)
			g.coins-=g.town.hire(job,[0,4,7][job],4,g.coins,g.day)
			ui.district=job
			ui.panel="店内"
			ui.toast_time=0.
		glide(k,578,657,Vector2(975,640),Vector2(1200,503))
		glide(k,699,739,Vector2(1200,503),Vector2(230,43))
		glide(k,793,860,Vector2(230,43),Vector2(415,758))
		match k:
			502:
				ui.district=0
				ui.panel="店内"
			658: click("serve"+str(g.town.preference(0)))
			740: click("mapBack")
			866: click("watchChat")
		if faults:
			g.get_tree().quit(1)
			return
		g._process(1./30.)
		ui.social_step(1./30.)
		ui.tick+=1./30.
		ui.toast_time-=1./30.
		ui.hover=ui.at(pointer)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if record or k in STILLS:
			var shot=g.get_viewport().get_texture().get_image()
			if record and shot.save_jpg("%s/%04d.jpg"%[dest,k],.975)!=OK:
				g.get_tree().quit(1)
				return
			if k in STILLS: shot.save_png("res://.tools/work_"+STILLS[k]+".png")
	check(g.ties.level(1,2)==1,"map bond")
	check(g.ties.level(0,1)==1,"shop bond")
	print("LIFE TOUR failures=",faults," frames=",FRAMES)
	g.get_tree().quit(faults)
