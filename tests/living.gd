extends "res://tests/world.gd"
const Daily=preload("res://game/daily.gd")
const Save=preload("res://game/cloud_save.gd")

func snapshot(tag):
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"local save")
	var raw=JSON.stringify(Save.encode(cfg))
	if OS.has_feature("editor"):
		var file=FileAccess.open("res://.tools/living-"+tag+".json",FileAccess.WRITE)
		file.store_string(raw)
	var copy=Daily.new()
	copy.restore(g,Save.decode(JSON.parse_string(raw)))
	for k in Daily.KEYS: check(copy.get(k)==g.daily.get(k),"restore "+k)
	for i in Daily.COUNT: check(copy.tier(g,i)==g.daily.tier(g,i),"room restore")
	g.daily=copy
	return copy

func snap(tag):
	await g.get_tree().process_frame
	ui.home_transition=-10.
	await g.capture("living_"+tag)

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_living.cfg"
	g.coins=4200
	g.hour=10.1
	await RenderingServer.frame_post_draw
	await button("liveHome")
	await snap("original")
	await button("homeUpgrade")
	await button("homeBuy")
	check(g.daily.tier(g,15)==1 and g.coins==4020,"main room expansion")
	await button("task_4")
	g.advance_clock(.33)
	await snap("original_cook")
	await button("homeExit")
	var m=g.layout
	m.expand()
	check(m.put(m.APARTMENT,Vector2(1850,675)),"branch")
	var n=m.plots.size()-1
	var units=m.plots[n][3]
	check(m.Flats.sign(m.plots,units[0],0,0,80,14,0,g.day,g.hour),"signed")
	g.household.sync(g)
	ui.open_world()
	ui.enter_room(n)
	ui.focus_suite(0)
	await RenderingServer.frame_post_draw
	await button("liveUnit")
	for tier in range(1,5):
		await button("homeUpgrade")
		await button("homeBuy")
		check(g.daily.tier(g,0)==tier and not g.daily.upgrade(g,0,tier),"no replay")
	check(g.coins==2320,"investment")
	await button("area_2")
	await button("task_6")
	g.advance_clock(.24)
	await snap("wash")
	var d=snapshot("wash")
	check(d.action(0)==Daily.BATH,"recover task")
	g.advance_clock(.22)
	check(d.clean[0]==100 and d.action(0)==0,"bath complete")
	await button("area_1")
	await button("task_4")
	g.advance_clock(.07)
	await snap("fridge")
	g.advance_clock(.29)
	await snap("cook")
	g.advance_clock(.26)
	g.advance_clock(.10)
	await snap("dish")
	check(d.action(0)==Daily.DISH,"clean up")
	g.advance_clock(.21)
	await button("area_5")
	await button("task_11")
	g.advance_clock(.31)
	check(d.action(0)==Daily.SPA,"hot spring")
	await snap("spa")
	g.advance_clock(.31)
	await button("area_0")
	await button("task_1")
	g.advance_clock(.29)
	await snap("sleep")
	g.household.advance(g,.03)
	check(g.household.tenants[0].goal==g.household.NAP,"cutaway follows bedroom")
	ui.begin_watch(0)
	check(ui.panel==ui.RESIDENCE and ui.watch_id==0,"watch bedroom")
	await snap("watch_bed")
	await button("stopWatch")
	ui.open_world()
	ui.enter_room(n)
	ui.focus_suite(0)
	await RenderingServer.frame_post_draw
	await button("liveUnit")
	await button("homeExit")
	check(ui.in_apartment(),"back to suite")
	await button("mapBack")
	await snap("town")
	g.city.open_site(g,0)
	check(g.city.active(g,0),"open landmark")
	check(m.put(m.PARK,Vector2(2150,1100)),"build park")
	check(m.put(9,Vector2(1610,1040)),"post office")
	g.advance_clock(15.21-g.hour)
	ui.region(0)
	ui.magnify=1.55
	ui.focus=m.plots[g.city.plot(g,0)][2]-Vector2(0,90)
	ui.limit_view()
	await snap("street")
	check(g.city.turn[0]==g.day*24+15,"tourist arrival")
	var ids=g.commute.trips.keys().filter(func(w):return g.commute.trips[w].get("peer",-2)==-1)
	check(not ids.is_empty(),"independent errand")
	if ids:
		var who=ids[0]
		ui.choose_friend(who)
		await snap("passport")
		await button("followDay")
		check(ui.watch_id==who and ui.watch_scene=="出行","follow errand")
		ui.switch_time=-4.
		await snap("follow")
		await button("stopWatch")
		check(ui.watch_id<0,"end follow")
	g.advance_clock(20.15-g.hour)
	ui.open_world()
	ui.region(0)
	ui.magnify=1.6
	ui.focus=m.plots[g.city.plot(g,0)][2]-Vector2(0,95)
	ui.limit_view()
	await snap("night")
	for day in 3: g.ties.remember(0,1,day+1,3)
	g.advance_clock(48.+8.81-g.hour)
	g.household.advance(g,.48)
	check(g.ties.promise(0,1,g.day)=="","promise")
	g.ties.weddings.append([0,1,g.day])
	var bank=g.town.money
	bank.earned.fill(150)
	check(g.social.move_in(g,0,1)=="","move in")
	check(d.tier(g,1)==4,"share physical room")
	g.advance_clock(10.12-g.hour)
	var r=d.profile(g,0,1)
	check(r[5]==10 and d.deposits[0]==5 and d.deposits[1]==5,"two contributions")
	d=snapshot("family")
	d.domestic(g)
	check(d.profile(g,0,1)[5]==10 and d.deposits[0]==5,"no duplicate debit")
	check(d.decorate(g,0,1) and not d.decorate(g,0,1),"shared purchase")
	d.company[0]=0
	g.day+=3
	d.domestic(g)
	check(d.phase(g,0,1)=="闹别扭" and d.apologize(g,0,1) and not d.apologize(g,0,1),"reconcile once")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("LIVING TEST failures=",issues)
	g.get_tree().quit(issues)
