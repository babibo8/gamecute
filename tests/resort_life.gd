extends "res://tests/land.gd"

func walk():
	for k in 670:
		if ui.panel!=ui.PROMENADE: break
		ui.walk_step(1./60.,Vector2.ZERO)
		if ui.path_pos==ui.path_target: break
	await RenderingServer.frame_post_draw

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_resort_life.cfg"
	g.hour=10.
	g.coins=24000
	var m=g.layout
	var inn=m.Hotel
	m.expand()
	var j=m.plots.size()
	check(m.put(0,Vector2(1700,1050)),"place resort")
	for n in 3: check(inn.upgrade(g,j)=="","expand resort")
	var h=m.plots[j][3]
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	await button("resortPark")
	check(ui.panel==ui.PROMENADE,"open from lobby")
	await button("guide2")
	await capture("styles26")
	var cash=g.coins
	await button("pickSkin1")
	await button("pickSkin0")
	await button("pickSkin1")
	check(h.skin==1 and g.coins==cash-120,"buy once")
	await button("guideClose")
	await capture("grove26")
	var old=ui.path_pos
	await tap(Vector2(962,614))
	await walk()
	check(ui.path_pos.distance_to(old)>90,"click to move")
	old=ui.path_pos
	for frame in 35: ui.walk_step(1./60.,Vector2.LEFT)
	check(ui.path_pos.x<old.x-60,"walk left")
	await button("guide0")
	await button("partnerNext1")
	check(ui.pair_ids==[0,2,1],"swap with family candidate")
	await button("partnerPrev1")
	await button("promise")
	check(not g.ties.bonds,"cannot skip friendship")
	for d in 3:
		if d>0: g.advance_clock(24.)
		await button("meetPair")
		await walk()
		check(g.ties.level(0,1)==d+1,"walk memory %d"%d)
		if d==0:
			ui.wave_at-=1.
			await capture("wave26")
			ui.seek_friend(1)
			await walk()
			check(g.ties.level(0,1)==1,"daily limit")
		await button("guide0")
	await button("promise")
	check(g.ties.couple(0,1) and g.ties.promise(0,2,g.day)!="","mutual exclusive")
	await button("familyJoin")
	check(g.ties.circle(0)[2]==-1,"new member needs history")
	g.ties.remember(0,2,g.day,3)
	g.ties.remember(1,2,g.day,3)
	await button("familyJoin")
	await capture("family26")
	check(g.ties.circle(2)==[0,1,2,3],"family saved")
	await button("pagePark1")
	cash=g.coins
	await button("holdFair")
	check(g.coins==cash-48 and inn.Holiday.hold(g,h)!="","one fair")
	await capture("fairdesk26")
	await button("pagePark0")
	await button("sleepFamily")
	check(h.guests.size()==3 and g.coins==cash-48 and g.town.money.busy(2),"hosted family")
	check(inn.hire(g,j,0,0)!="","no second shift")
	check(inn.book(g,j,2,"月牙星")=="","tourist family")
	g.advance_clock(1.6)
	await capture("room26")
	g.advance_clock(7.)
	await RenderingServer.frame_post_draw
	check(ui.last_stop=="雪夜灯会","guests attend festival")
	await capture("parade26")
	await button("joinFair")
	await capture("lights26")
	for slot in [0,2,3]:
		ui.act("site"+str(slot))
		await walk()
	check(h.events[0][3]==3,"three lamps")
	await capture("fountain26")
	cash=g.coins
	g.advance_clock(2.5)
	check(g.coins==cash+66 and h.events[0]==[3,66,3,3],"settled once")
	g.advance_clock(3.)
	check(g.town.money.busy(1) and g.coins==cash+66,"remain hosted overnight")
	check(g.save()==OK,"save overnight")
	var file=ConfigFile.new()
	file.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(file))))
	check(copy!=null and copy.get_value("world","plots")[j][3]==h,"hotel round trip")
	var ties=preload("res://game/friendship.gd").new()
	ties.restore(copy)
	check(ties.couple(1,0) and ties.circle(2)[2]==2,"restore family")
	var scene={"layout":ui.Layout.new(),"day":g.day}
	scene.layout.restore(copy)
	var village=preload("res://game/neighborhood.gd").new()
	village.bind_hotels(scene)
	check(village.touring==[0,1,2],"restore hosted travellers")
	var card=preload("res://game/postcard.gd")
	var visit=card.decode(card.encode(g))
	var shared=visit.get_value("world","plots")[j][3]
	check(shared.skin==1 and not shared.guests and not shared.has("events"),"public building only")
	g.advance_clock(9.)
	check(not h.guests and not g.town.money.busy(0) and g.ties.level(0,1)==4,"released family")
	check(inn.book(g,j,1,"房东招待",[0,1])=="","couple stay")
	await button("parkBack")
	g.advance_clock(2.5)
	await capture("couple26")
	await button("resortPark")
	await button("site1")
	await walk()
	check(ui.at_resort(),"enter hotel on foot")
	await button("mapBack")
	ui.center_plot(j)
	await capture("map26")
	for z in [1,2]:
		m.zone=z
		m.expand()
		var id=m.plots.size()
		check(m.put(0,Vector2(1700,1000)),"area %d"%z)
		ui.open_world()
		ui.visit_item(id)
		await RenderingServer.frame_post_draw
		await button("resortPark")
		await button("guide2")
		await button("pickSkin"+str(z+1))
		await button("guideClose")
		await capture("coast26"+str(z))
	g.advance_clock(24.*6.)
	check(g.estate.memories.any(func(r):return r[3]=="相恋 7 天纪念日"),"anniversary")
	check(inn.Holiday.hold(g,h)=="","spring festival")
	g.advance_clock(12.)
	check(inn.Holiday.current(h,g.day)[1]>=0,"unattended fair settles")
	print("RESORT LIFE TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
