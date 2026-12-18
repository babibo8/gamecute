extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_hotel.cfg"
	g.hour=10.
	g.coins=24000
	var m=g.layout
	var inn=m.Hotel
	var stay=inn.Stay
	m.expand()
	var j=m.plots.size()
	check(m.put(0,Vector2(1700,1050)),"place lodge")
	for k in 3: check(inn.upgrade(g,j)=="","upgrade")
	var h=m.plots[j][3]
	for k in 3: check(inn.hire(g,j,k,k)=="","hire %d"%k)
	check(inn.book(g,j,2,"蜜糖星")=="","family")
	var a=h.guests[0]
	check(stay.rooms(h)==[201] and a.span==42,"shared room")
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	for step in [[.22,"拖行李","walk"],[.39,"办理入住","key"],[.57,"走向电梯","walkback"],[.73,"乘电梯","elevator"],[.87,"乘电梯","ride"],[1.16,"放行李","bag"]]:
		g.hour=(a.arrival+a.span*step[0])/60.
		check(stay.sample(a,g.day,g.hour,3)[1]==step[1],"route "+step[1])
		await capture(step[2]+"24")
	check(inn.book(g,j,3,"月亮星")=="","suite")
	check(stay.rooms(h)==[201,202],"different room")
	check(h.guests[3].arrival>=a.arrival+a.span,"no overlap")
	g.hour=11.8
	await capture("book24")
	await button("innList")
	await capture("list24")
	await button("innKey202")
	check(ui.room_key==202 and not ui.directory,"choose second group")
	await capture("royal24")
	g.hour=12.5
	await capture("lunch24")
	await button("serveTea3")
	check(ui.inn_greeting==3,"tea for selected suite")
	await button("innMode3")
	await capture("empty24")
	check(not ui.buttons.has("innPet4"),"no guests in vacant suite")
	await button("innMode0")
	g.hour=16.5
	await capture("bath24")
	g.hour=20.93
	check(stay.sample(h.guests[3],1,g.hour,3)[1]=="乘梯回房" and stay.sample(a,1,g.hour,3)[1]=="准备睡觉","back to room")
	await capture("return24")
	g.hour=22.
	await capture("suite24")
	await button("innList")
	await button("innKey201")
	await capture("sleep24")
	check(ui.buttons.has("innPet2") and not ui.buttons.has("innPet3"),"room privacy")
	await button("innPet2")
	check(ui.inn_greeting==2,"tap guest")
	g.advance_clock(4.)
	check(stay.sample(a,g.day,g.hour,3)[1]=="熟睡" and h.guests.size()==5,"overnight")
	check(inn.book(g,j,0,"黎明星")!="","no early checkin")
	check(g.save()==OK,"save overnight")
	var cfg=ConfigFile.new()
	cfg.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(cfg))))
	check(copy!=null and copy.get_value("world","plots")[j][3]==h,"cloud resume")
	var bad=h.duplicate(true)
	bad.guests[1].room=202
	check(not inn.valid(bad,{}),"reject split group")
	var old=h.duplicate(true)
	for member in old.guests:
		for field in ["day","room","arrival","span"]: member.erase(field)
	stay.migrate(old,1)
	stay.migrate(old,1)
	check(stay.rooms(old)==[201,202] and old.guests[2].room==201,"legacy grouped once")
	g.advance_clock(6.)
	check(stay.sample(a,g.day,g.hour,3)[1]=="吃早餐","breakfast")
	g.advance_clock(.87)
	check(stay.sample(a,g.day,g.hour,3)[1]=="准备退房","checkout queue")
	g.advance_clock(.14)
	check(not h.guests and not g.town.money.village.guest and h.review!="","9am checkout")
	check(inn.book(g,j,0,"晨星")=="" and h.guests[0].room==201,"reuse room")
	g.hour=21.98
	h.price=24
	for slot in 11: check(inn.book(g,j,0,"雪星")=="","last minute room "+str(slot))
	check(stay.rooms(h).size()==12 and h.guests.back().room==503,"all twelve keys")
	check(stay.sample(h.guests.back(),2,23.99,3)[1]=="熟睡","late arrivals reach bed")
	await RenderingServer.frame_post_draw
	await button("innList")
	await button("innKey503")
	check(ui.room_key==503,"last room reachable")
	print("HOTEL TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
