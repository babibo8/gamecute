extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_resort.cfg"
	g.hour=9.
	g.coins=32000
	var m=g.layout
	var v=g.town.money.village
	var inn=m.Hotel
	m.expand()
	var j=m.plots.size()
	for i in 3: check(m.put(0,Vector2(1700+411*i,1050)),"place lodge")
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	await button("innDesk")
	await button("innTab1")
	await capture("upgrade23")
	await button("innBuild")
	check(g.coins==31640 and inn.level(m.plots[j])==1,"upgrade")
	await button("innType2")
	await button("innBook")
	var h=m.plots[j][3]
	check(h.guests.size()==3 and g.coins==31733 and inn.book(g,j,0,"星星")!="","family and capacity")
	check(v.lodge(g,"星星")=="" and m.plots[j+1][3].guests.size()==1,"independent hotel")
	check(inn.book(g,j+2,0,"云星")=="" and not m.remove(j+2),"preserve bookings")
	await button("innClose")
	await capture("arrival23")
	await capture("family23")
	await button("innDesk")
	for i in 2:
		await button("innTab1")
		await button("innBuild")
	check(h.level==3 and h.guests.size()==3 and inn.upgrade(g,j)!="","max level")
	await button("innUp")
	check(h.guests[0].cost==31 and h.price==42,"preserve rate")
	await button("innType3")
	await capture("desk23")
	await button("innBook")
	check(h.guests.size()==5 and h.guests[4].cost==57,"suite")
	await button("innDown")
	await button("innTab2")
	await capture("staff23")
	for role in 3:
		await button("innHire"+str(role))
		var who=h.staff[role]
		check(who>=0 and g.town.money.busy(who) and g.town.money.balance(who)==inn.PAY[role],"paid staff")
		check(inn.hire(g,j+1,0,who)!="","no overlapping shifts")
	await button("innClose")
	g.advance_clock(3.)
	check(h.guests.size()==12 and h.book[0]==[1,429,72,2880,12],"auto group sales and costs "+str(h.book))
	await button("innMode2")
	await capture("bath23")
	await button("innMode1")
	await capture("breakfast23")
	await button("innDesk")
	await button("innTab3")
	await capture("book23")
	await button("innClose")
	await button("mapBack")
	check(m.put(0,Vector2(1700,1395),j) and m.rewind() and m.plots[j][3]==h,"undo preserves ledger")
	ui.center_plot(j+1)
	await capture("hotels23")
	check(m.blocked(0,Vector2(630,600),j,2)!="","reject moving occupied resort to another zone")
	check(g.save()==OK,"save")
	var cfg=ConfigFile.new()
	cfg.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var payload=cloud.encode(cfg)
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(payload)))
	var card=preload("res://game/postcard.gd")
	var visit=card.decode(card.encode(g))
	check(copy!=null and copy.get_value("estate","lodging")==[[1,501,72]],"weekly lodging totals")
	check(copy!=null and copy.get_value("world","plots")[j][3]==h,"private register roundtrip")
	check(visit!=null and visit.get_value("world","plots")[j][3]==inn.preview(3),"postcard redacted")
	payload.world.plots[j][3].staff=[1,1,2]
	check(cloud.decode(payload)==null,"reject duplicate workers")
	g.advance_clock(12.)
	check(h.guests.size()==12 and not v.hotel_jobs,"overnight stay and staff handover")
	g.advance_clock(9.)
	check(not h.guests and h.review!="" and h.rep>75 and not v.hotel_jobs and h.staff.max()==-1,"reviews checkout")
	h.price=48
	check(inn.demand(h,1,0)>inn.demand(h,8,0),"seasons")
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	await button("innDesk")
	await button("innTab4")
	var cash=g.coins
	for id in 3: await button("innPal"+str(id))
	check(h.pals==[0,1,2] and g.coins==cash and inn.invite(g,j+1,0)!="","free group invitations")
	await capture("pals23")
	await button("innClose")
	await button("innMode1")
	await capture("friends23")
	await button("mapBack")
	g.hour=10.
	for z in [1,2]:
		m.zone=z
		m.expand()
		var id=m.plots.size()
		check(m.put(0,Vector2(1700,1000)),"special resort")
		for stage in 3: check(inn.upgrade(g,id)=="","upgrade special resort")
		check(inn.book(g,id,2,"香草星")=="","book trip")
		ui.open_world()
		ui.visit_item(id)
		g.hour=16.
		ui.inn_mode=2
		await capture("resort23"+str(z))
		check(ui.buttons.has("innPet2"),"regional bathers")
		g.hour=10.
	ui.open_village()
	ui.village_page=4
	await RenderingServer.frame_post_draw
	await button("nextResort")
	await button("openResort")
	check(ui.panel==ui.DESK and ui.indoor==j+1,"open selected resort")
	var old=m.plots.size()
	m.zone=0
	check(m.put(0,Vector2(2600,580)),"old lodge")
	g.coins=4
	check(inn.upgrade(g,old)!="" and g.coins==4 and not inn.built(m.plots[old]),"insufficient cash")
	g.coins=1000
	check(m.put(0,Vector2(2366,1030))==false,"existing lodge collision")
	check(m.put(0,Vector2(2390,580)),"close neighbor")
	check(inn.upgrade(g,old)!="" and g.coins==1000,"no upgrade charge on overlap")
	var legacy=preload("res://game/neighborhood.gd").new()
	legacy.guest={"zone":0,"who":3,"origin":"风铃星","fare":0,"paid":false,"shop":""}
	var original=g.coins
	var one=m.plots[old]
	var mock={"layout":ui.Layout.new(),"day":1,"estate":preload("res://game/estate.gd").new()}
	mock.layout.plots.append(one)
	legacy.bind_hotels(mock)
	legacy.bind_hotels(mock)
	check(mock.estate.lodging==[[1,36,0]] and one[3].guests.size()==1 and one[3].book==[[1,36,0,0,1]] and g.coins==original,"legacy paid guest migrates once")
	print("RESORT TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
