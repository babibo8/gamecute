extends RefCounted

# Fixed-step in-engine footage. The tour runs in a fresh demonstration save.
func run(g):
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.ui.set_process(false)
	g.ui.snow=false
	g.ui.immersive=true
	g.ui.pointer=Vector2(0.,0.)
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		g.roof.position.y=g.floors*g.H
		g.invite()
	for actor in g.pets:
		actor.position.x=2.1
		actor.direct(0,22.)
		actor.affection=0.
	for room in g.rooms: room.set_process(false)
	g.watch(1)
	g.frame(1.)
	var dest="res://.tools/tour"
	var record=g.run_args.has("--record")
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	var snapshots={87:"lili",202:"xingmian",389:"snacks",480:"story",584:"mail",701:"bakery",821:"valley",941:"lake"}
	for i in 1020:
		match i:
			119: g.interact(1,0)
			160:
				g.watch(2)
				g.frame(1.)
				g.interact(2,3)
			239: g.interact(2,0)
			280:
				g.invite_neighbor(1)
				for k in 114: g.advance(1./660.)
				g.frame(1.)
			550:
				g.ui.immersive=false
				g.ui.act("信箱")
				g.ui.act("letter1")
			630,750,870:
				var j=int((i-630)/120)
				g.ui.act("街区")
				g.ui.act("area"+str(j))
				g.town.stock[j]=2
				g.ui.act("upgrade")
				g.town.hire(j,j,8,g.coins,g.day,false)
				g.ui.act("visit")
				g.ui.act("sell")
			709,829,949:
				g.ui.act("serve"+str(g.town.preference(g.ui.district)))
		g._process(1./30.)
		for room in g.rooms: room._process(1./30.)
		g.ui.tick+=1./30.
		if i in [550,630,750,870]: g.ui.toast_time=0.
		g.ui.toast_time-=1./30.
		g.ui.queue_redraw()
		if record or i in snapshots:
			await RenderingServer.frame_post_draw
			var shot=g.get_viewport().get_texture().get_image()
			if record and shot.save_jpg("%s/%04d.jpg"%[dest,i],.97)!=OK:
				g.get_tree().quit(1)
				return
			if i in snapshots: shot.save_png("res://.tools/tour_"+snapshots[i]+".png")
	print("TOUR frames=1020 tips=",g.town.tips)
	g.get_tree().quit(0)
