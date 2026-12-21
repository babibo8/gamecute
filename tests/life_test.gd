extends "res://tests/world.gd"

func jump(seconds):
	ui.tick+=seconds
	ui.social_step(seconds)
	ui.queue_redraw()
	if DisplayServer.get_name()=="headless": await g.get_tree().process_frame
	else: await RenderingServer.frame_post_draw

func press(id):
	check(ui.buttons.has(id),"missing "+id)
	if ui.buttons.has(id):
		await button(id)
		await jump(.017)

func snap(tag):
	if DisplayServer.get_name()=="headless": return
	var shot=g.get_viewport().get_texture().get_image()
	shot.save_png("res://.tools/life_"+tag+".png")

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	ui.set_process(false)
	ui.act("world")
	await jump(.1)
	for z in 3:
		ui.act("zone"+str(z))
		await jump(.1)
		await jump(7.)
		check(ui.meetup!=null,"automatic appointment "+str(z))
		if not ui.meetup: continue
		var m=ui.meetup
		var a=m.ids[0]
		var b=m.ids[1]
		check(a!=b and g.friends.location[a]==z and b in ui.local_group(),"local pair")
		g.speed=0
		await jump(.8)
		check(m.time==0.,"pause")
		g.speed=1
		await press("watchChat")
		await jump(m.duration+1.1)
		check(ui.magnify>2.5,"watch zoom")
		snap("chat"+str(z))
		await jump(1.9)
		snap("gift"+str(z))
		check(g.ties.level(a,b)==0,"no gain before exchange")
		await jump(2.35)
		snap("reply"+str(z))
		check(g.ties.level(b,a)==1 and not g.ties.remember(a,b,g.day,0),"daily reciprocal friendship")
		await jump(m.duration+3.5)
		check(not ui.meetup,"go home")
	ui.act("zone0")
	await jump(.01)
	await press("friends")
	await press("passport0")
	snap("album")
	await press("playTogether")
	check(ui.meetup and 0 in ui.meetup.ids,"invite from passport")
	g.town.upgrade(0,1000,1)
	g.town.hire(0,0,4,100,1)
	await jump(.05)
	check(not ui.meetup and not ui.friend_boxes.has(0),"on-duty traveller leaves")
	await jump(6.)
	check(ui.meetup and not 0 in ui.meetup.ids,"remaining neighbours")
	g.friends.arrive(1,0,1)
	await jump(.05)
	check(not ui.meetup,"cancel after migration")
	g.town.advance(.41)
	ui.district=0
	ui.act("manage")
	ui.act("visit")
	await jump(.1)
	var buyer=ui.guest_key(ui.shopper(0))
	ui.act("serve"+str(g.town.preference(0)))
	check(g.ties.level(0,buyer)==1,"service bond")
	var cfg=ConfigFile.new()
	g.ties.write(cfg)
	var copy=g.ties.get_script().new()
	copy.restore(cfg)
	check(copy.pairs==g.ties.pairs,"save friendships")
	ui.panel=""
	g.floors=2
	g.add_floor(1)
	g.invite()
	g.follow=-1
	g.hour=19.7
	for pet in g.pets:
		pet.clock=18.
		pet.needs.y=70.
		pet.affection=0.
		pet.direct(0)
	g.town.requested[1]=4
	g.social_break()
	check(g.visit==null,"respect wishes")
	g.town.requested[1]=-1
	g.social_break()
	check(g.visit!=null and g.follow==-1,"voluntary visit without moving camera")
	for k in 920:
		if g.visit==null: break
		g.advance(1./660.)
	check(g.visit==null and g.ties.level(g.friends.COUNT,g.friends.COUNT+1)==1,"neighbours remember visit")
	g.social_break()
	check(g.visit==null,"one break a day")
	print("LIFE TEST failures=",issues)
	g.get_tree().quit(issues)
