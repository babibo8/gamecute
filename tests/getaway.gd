extends "res://tests/land.gd"

func drag_item(a,b):
	mouse(a,true)
	move(b)
	mouse(b,false)
	await RenderingServer.frame_post_draw

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_getaway.cfg"
	g.hour=9.
	g.coins=24000
	var m=g.layout
	var inn=m.Hotel
	var club=inn.Extras
	m.expand()
	var j=m.plots.size()
	check(m.put(0,Vector2(1700,1050)) and m.put(0,Vector2(2220,1050)),"two hotels")
	for k in 3: check(inn.upgrade(g,j)=="","upgrade")
	var h=m.plots[j][3]
	var grade=club.stars(h)
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	await button("innDesk")
	await button("innTab5")
	await capture("grades25")
	await button("clubPage1")
	for k in 3: await button("clubDish"+str(k))
	await button("clubPlus0")
	check(h.menu==7 and h.prices[0]==11,"multi-dish menu")
	await capture("menu25")
	await button("clubPage2")
	await button("clubBath1")
	await button("clubLess4")
	await capture("spa25")
	check(h.bath==1 and h.prices[4]==11,"spa price")
	await button("clubPage3")
	var balance=g.coins
	await button("decorTheme")
	await button("placeItem0")
	await drag_item(Vector2(202,485),Vector2(172,576))
	await button("placeItem1")
	await drag_item(Vector2(447,485),Vector2(1250,584))
	await button("placeItem2")
	await drag_item(Vector2(692,485),Vector2(1078,321))
	await button("decorLayer")
	await button("decorDown")
	await button("decorRemove")
	await button("decorUndo")
	await capture("studio25")
	await button("decorNext")
	check(ui.studio_index==0,"protect unsaved room")
	await button("decorSave")
	check(g.coins==balance-56 and h.interiors["201"][4][0][1]==172,"drag and purchase")
	await button("decorSave")
	check(g.coins==balance-56,"no duplicate decor cost")
	await button("decorNext")
	check(ui.suite_plan==club.INTERIOR,"independent room")
	await button("placeItem8")
	await button("decorCancel")
	check(not h.interiors.has("202"),"cancel discards changes")
	await button("clubBack")
	await button("innTab4")
	await button("innPal0")
	await button("innPal1")
	await button("goTrail")
	check(g.town.money.busy(0) and h.has("trip") and inn.hire(g,j,0,1)!="","pair travelling")
	check(g.save()==OK,"save during trip")
	var on_tour=ConfigFile.new()
	on_tour.load(g.save_path)
	var sim={"layout":ui.Layout.new(),"day":g.day}
	sim.layout.restore(on_tour)
	var resumed=preload("res://game/neighborhood.gd").new()
	resumed.bind_hotels(sim)
	check(resumed.touring==[0,1] and sim.layout.plots[j][3].trip==h.trip,"restore travelling pair")
	g.advance_clock(.59)
	await capture("pair25")
	g.advance_clock(.52)
	await capture("share25")
	g.advance_clock(1.)
	await capture("relax25")
	check(not club.totals(h,g.day)[2],"invited guests free")
	g.advance_clock(.89)
	check(not h.has("trip") and not g.town.money.busy(0) and g.estate.memories.size()>0,"return and album")
	for who in [0,1]: check(inn.invite(g,j,who)=="","release")
	check(inn.book(g,j,1,"春星")=="" and inn.book(g,j,2,"夏星")=="","two parties")
	g.advance_clock(.92)
	await capture("food25")
	var report=club.totals(h,g.day)
	check(report[5]==2 and report[1]>report[3],"lunch sales")
	var paid=g.coins
	h.prices[0]+=2
	g.advance_clock(.08)
	check(g.coins==paid,"locked bill")
	g.advance_clock(2.)
	await capture("spring25")
	check(report[5]==5 and report[6]==5 and report[2]==55,"spa charged once per guest")
	g.advance_clock(2.58)
	await capture("excursion25")
	g.advance_clock(1.)
	check(report[5]==10 and report[6]==5,"dinner and no repeat bath fee")
	check(g.coins==balance+159+report[1]+report[2]-report[3]-report[4],"net receipts match cash")
	check(club.totals(h,g.day)[2]==55 and g.estate.lodging[0]==[1,159+report[1]+55,report[3]+56],"weekly totals")
	check(club.stars(h)>grade and not inn.built(m.plots[j+1]),"independent grade")
	await button("innDesk")
	await button("innTab3")
	await capture("report25")
	await button("innClose")
	g.advance_clock(3.5)
	await capture("sleep25")
	check(g.save()==OK,"save services")
	var cfg=ConfigFile.new()
	cfg.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var payload=cloud.encode(cfg)
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(payload)))
	check(copy!=null and copy.get_value("world","plots")[j][3]==h,"private roundtrip")
	payload.world.plots[j][3].interiors["201"][4][0][0]=999
	check(cloud.decode(payload)==null,"reject invalid interior")
	g.advance_clock(10.)
	check(club.totals(h,2)[5]==5 and report[6]==5,"next morning breakfast")
	g.advance_clock(1.)
	check(not h.guests and h.stays==1 and h.interiors.has("201"),"rating and furniture after checkout")
	var rich=h.duplicate(true)
	rich.rep=100
	rich.stays=5
	rich.served=15
	rich.interiors["202"]=rich.interiors["201"].duplicate(true)
	check(club.stars(rich)==5,"five stars possible")
	var quiet=inn.fresh()
	quiet.level=2
	quiet.menu=1
	quiet.bath=2
	quiet.prices=[30,13,10,0,11,30]
	var visitor={"who":0,"kind":0,"room":201,"zone":0}
	club.sell(quiet,visitor,"1",2)
	club.sell(quiet,visitor,"3",2)
	check(visitor.orders=={"1":[-1,0],"3":[-1,0]} and not quiet.has("extras"),"decline overpriced offers")
	quiet.prices[0]=8
	club.sell(quiet,visitor,"1",2)
	check(not quiet.has("extras"),"lock decline")
	print("GETAWAY TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
