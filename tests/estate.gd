extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_estate.cfg"
	g.hour=9.
	g.coins=6500
	var m=g.layout
	var spots=g.rooms[0].plan.spots.duplicate()
	var agreement=g.leases.remaining.duplicate()
	await RenderingServer.frame_post_draw
	await button("扩建")
	await button("upgradeMain")
	await capture("upgrade")
	await button("renovate")
	await g.get_tree().create_timer(.84).timeout
	g.frame(2.)
	await capture("roses")
	check(m.home_level==1 and g.coins==6080,"rose wings")
	await button("扩建")
	await button("upgradeMain")
	await button("renovate")
	await g.get_tree().create_timer(.84).timeout
	g.frame(2.)
	await capture("clocktower")
	check(m.home_level==2 and g.coins==5120 and g.estate.investment==1380,"clock upgrade")
	check(g.estate.upgrade(g,0)!="" and g.coins==5120,"no double charge")
	check(spots==g.rooms[0].plan.spots and agreement==g.leases.remaining,"preserve furniture and leases")
	await button("world")
	await capture("manor")
	await button("home")
	await button("album20")
	await button("birthday")
	ui.act("birthday")
	check(g.coins==5105 and g.estate.celebrated[0]==1,"one birthday gift")
	await button("exit20")
	g.day=2
	g.hour=6.
	g.dawn()
	g.dawn()
	check(g.coins==5231 and g.estate.days[0]==[2,80,62,16,0],"morning net once")
	await button("weekly")
	await capture("weekly")
	await button("exit20")
	m.expand()
	var j=m.plots.size()
	check(m.put(26,Vector2(1800,1100)),"new block")
	var cash=g.coins
	g.coins=9
	check(g.estate.upgrade(g,j)!="" and g.coins==9 and m.grade(j)==0,"insufficient funds")
	g.coins=cash
	check(m.put(26,Vector2(2018,1100)),"neighbor")
	check(g.estate.upgrade(g,j)!="" and g.coins==cash and m.grade(j)==0,"no room")
	check(m.rewind(),"remove neighbor")
	ui.open_world()
	ui.enter_room(j)
	await capture("baseflat")
	await button("upgradeFlat")
	await button("renovate")
	await g.get_tree().create_timer(.84).timeout
	await capture("newflat")
	check(m.grade(j)==1 and m.home_level==2,"independent levels")
	await button("upgradeFlat")
	await button("renovate")
	await g.get_tree().create_timer(.84).timeout
	await capture("towerflat")
	await button("mapBack")
	check(m.put(26,Vector2(2200,1200),j) and m.grade(j)==2,"move upgraded block")
	check(m.rewind() and m.grade(j)==2 and m.plots[j][2].x==1800,"undo move")
	check(m.put(30,Vector2(2090,1070)),"plantation")
	check(m.put(31,Vector2(2440,1100)),"garden")
	ui.visit_item(j+1)
	await capture("farm22")
	await button("bed20a")
	await button("seed20b")
	await button("bed20b")
	await button("seed20c")
	await button("bed20c")
	g.hour=17.
	await capture("harvest")
	await button("bed20b")
	check(ui.neighborhood().pantry[1]==6 and m.plots[j+1][3][1][0]==-1,"harvest goes to pantry")
	check(m.plots[j+1][3][0][0]>=0,"sow")
	await button("exit20")
	ui.visit_item(j+2)
	await capture("picnic")
	await button("outing205")
	ui.action_start=ui.tick-2.
	await capture("snowpal")
	await button("outing201")
	await capture("bench22")
	await button("outing202")
	ui.action_start=ui.tick-1.4
	await capture("hug")
	await button("outing203")
	await capture("linked")
	await button("outing204")
	await capture("fish22")
	ui.cast_at=ui.tick-2.2
	await button("takeFish")
	check(g.estate.daily_fish==g.day,"fish")
	await button("exit20")
	ui.panel=""
	await RenderingServer.frame_post_draw
	await button("album20")
	await capture("album")
	await button("meetNow")
	ui.switch_time-=1.
	await capture("watch")
	check(ui.watch_id==0,"follow a friend")
	await button("watchSpeed")
	check(g.speed==2,"change speed")
	await button("stopWatch")
	check(ui.watch_id==-1,"stop following")
	check(m.Flats.sign(m.plots,m.plots[j][3][0],0,0,80,3,0,g.day,g.hour),"rent upgraded wing")
	g.household.sync(g)
	check(g.estate.forecast(g)==[124,32] and g.estate.forecast(g,true)==[62,32],"subsidy follows eligible rent date")
	ui.begin_watch(0)
	ui.switch_time-=1.
	await capture("atflat")
	check(ui.in_apartment() and ui.indoor==j,"follow into the right apartment")
	ui.watch_begin-=24.
	ui.watch_step()
	check(ui.watch_id==-1 and ui.panel=="","one day auto stop")
	for idx in [1,2]:
		g.floors+=1
		g.add_floor(idx)
		g.roof.position.y=g.H*g.floors
		g.update_home()
		g.frame(2.)
		await capture("tower"+str(idx+1))
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"save to disk")
	var cloud=preload("res://game/cloud_save.gd")
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(cfg))))
	var card=preload("res://game/postcard.gd")
	var visit=card.decode(card.encode(g))
	for data in [cfg,copy,visit]:
		check(data!=null,"read saves")
		if data==null: continue
		var restored=ui.Layout.new()
		restored.restore(data)
		check(restored.grades()==m.grades(),"restore levels")
		if restored.plots.size()>j+1:
			check((restored.plots[j+1][3][0][0]==-1)==(data==visit),"farm privacy")
		check(data.has_section("estate")==(data!=visit),"ledger private")
	var book=preload("res://game/estate.gd").new()
	book.restore(copy)
	check(book.days==g.estate.days and book.memories==g.estate.memories and book.celebrated==g.estate.celebrated,"private records after cloud sync")
	for day in range(3,11): book.ledger(day)
	check(book.days.size()==7 and book.days.back()[0]==4,"keep seven days")
	print("ESTATE TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
