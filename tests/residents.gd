extends RefCounted

var failures=0

func check(ok,why):
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func inspect(g,idx):
	var total=0
	for key in g.Plush.COUNTS:
		for tex in g.Plush.sequence(idx,key):
			if not tex:
				check(false,"Missing "+str(idx)+" "+key)
				continue
			var im=tex.get_image()
			var used=im.get_used_rect()
			check(im.has_mipmaps(),tex.resource_path+" no mipmaps")
			check(used.has_area() and used.position.x>0 and used.position.y>0 and used.end.x<im.get_width() and used.end.y<im.get_height(),tex.resource_path+" edge")
			total+=1
	print("Checked ",total," frames for ",g.Spirit.NAMES[idx])

func run(g):
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.ui.snow=false
	g.ui.immersive=true
	var limit=2 if g.run_args.has("--fox-test") else 3
	for idx in range(1,limit):
		inspect(g,idx)
		g.floors+=1
		g.add_floor(idx)
		g.roof.position.y=g.floors*g.H
		g.invite()
		var actor=g.pets[idx]
		g.watch(idx)
		g.frame(1.)
		var seen={}
		for action in [0,1,2,3,4,5]:
			g.interact(idx,action)
			if action==0: actor.direct(0,8.)
			for k in 180:
				actor.step(1./30.,g.hour,1./660.)
				g.frame(1./30.)
				seen[actor.played]=true
				if action==0 and k==110: await g.capture("look"+str(idx))
			check(actor.action==action,"action "+str(action))
			if action>0: await g.capture("actor%d_%d"%[idx,action])
		for key in actor.COUNTS: check(seen.has(key),"unseen "+key)
		check(g.Plush.cache[idx].size()<=7,"cache size")
		g.rooms[idx].lights(false)
		actor.step(.5,g.hour,.5/22.)
		check(actor.light_level<.8,"own room light")
		g.rooms[idx].lights(true)
	g.invite_neighbor(0)
	var together=false
	for k in 800:
		g.advance(1./660.)
		g.frame(1./30.)
		if not together and g.visit and g.visit.elapsed>2.:
			together=true
			check(g.pets[1].floor_index==0 and g.pets[1].played=="eat","visit")
			check(g.resident_at(g.pets[1].position+Vector3.UP)==1,"guest hit")
			await g.capture("neighbors")
	check(together and not g.visit and g.pets[1].floor_index==1,"visitor returned")
	g.invite_neighbor(0)
	g.interact(1,1)
	check(not g.visit and g.pets[1].goal==1,"visit interrupted")
	g.ui.immersive=false
	g.ui.toast_time=0.
	g.reset_camera()
	g.frame(1.)
	await g.capture("occupied"+str(limit))
	print("RESIDENT TEST failures=",failures)
	g.get_tree().quit(failures)
