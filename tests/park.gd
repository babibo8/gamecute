extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_park.cfg"
	g.hour=9.
	g.day=4
	g.coins=12000
	var m=g.layout
	var inn=m.Hotel
	m.expand()
	var j=m.plots.size()
	check(m.put(0,Vector2(1700,1050)),"hotel")
	check(inn.upgrade(g,j)=="","family wing")
	var h=m.plots[j][3]
	for day in range(1,4): g.ties.remember(0,1,day,3)
	check(g.ties.promise(0,1,g.day)=="","couple")
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	await button("resortPark")
	await button("guide0")
	await button("vows")
	var cash=g.coins
	await button("signVows")
	check(g.ties.wed_day(1,0)==4 and g.coins==cash-120,"marriage")
	ui.wedding_start-=4.6
	await capture("wedding27")
	await button("repeatVows")
	check(g.coins==cash-120,"free replay")
	await button("closeVows")
	await button("guideClose")
	check(inn.book(g,j,2,"月光星")=="","three paying travellers")
	g.advance_clock(1.2)
	await button("parkRides")
	cash=g.coins
	await button("openRide")
	check(g.coins==cash-230 and h.rides==[0],"construct wheel")
	await button("openRide")
	ui.park_started-=2.5
	await capture("wheel27")
	await button("openRide")
	check(g.coins==cash-230+36,"ticket once")
	await button("chooseTrain")
	await button("openRide")
	await button("openRide")
	await capture("train27")
	check(g.coins==cash-390+60 and inn.Holiday.ticket_income(h,4)==60,"train income")
	check(g.save()==OK,"park save")
	var file=ConfigFile.new()
	file.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(file))))
	var family=preload("res://game/friendship.gd").new()
	family.restore(copy)
	check(family.wed_day(0,1)==4,"wedding date")
	var after=copy.get_value("world","plots")[j][3]
	check(inn.Holiday.take_ride(g,after,1)==-1,"replayed tickets not billed")
	await button("closePark")
	await button("parkBack")
	await button("innDesk")
	await button("innTab3")
	await capture("takings27")
	g.advance_clock(23.)
	check(inn.book(g,j,1,"晨星")=="","tomorrow")
	g.advance_clock(1.)
	check(inn.Holiday.take_ride(g,h,1)==16,"new day new tickets")
	print("PARK TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
