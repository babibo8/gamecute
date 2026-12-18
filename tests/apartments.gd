extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_apartments.cfg"
	var m=g.layout
	var n=m.plots.size()
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await button("扩建")
	await capture("shortcut")
	await button("addApartment")
	check(ui.editing and ui.tool==m.APARTMENT,"shortcut")
	await button("zone1")
	await button("expandLand")
	await tap(ui.navigator.end-Vector2(20,14))
	await button("kind26")
	await tap(Vector2(351,440))
	await tap(Vector2(769,440))
	check(m.plots.size()==n+2 and m.plots[n][0]==26,"two apartments")
	await capture("flatbuild")
	await button("design")
	await capture("flats")
	await enter(n)
	check(ui.in_apartment(),"enter")
	await capture("offer")
	await request_visit()
	for k in 9: await button("flatMore")
	await button("flatSign")
	check(ui.counter>=0,"counter")
	await button("flatSign")
	var a=m.plots[n][3]
	var b=m.plots[n+1][3]
	var who=a[0][1]
	check(who>=0 and b==[[1,-1,0,0,0,0]] and not m.remove(n) and not m.rewind(),"own lease")
	await capture("signed")
	var funds=g.coins
	await button("flatRaise")
	await button("flatStyle")
	await request_visit()
	await button("flatDays")
	await button("flatSign")
	check(a.size()==2 and a[1][0]==0 and a[1][1]!=who and g.coins==funds-450 and g.floors==1,"own floors")
	await button("unit0")
	await capture("flatroom")
	await button("mapBack")
	await enter(n+1)
	check(who not in ui.flat_pool and a[1][1] not in ui.flat_pool,"no duplicate tenants")
	await request_visit()
	await button("flatSign")
	await button("mapBack")
	await button("home")
	await button("contracts")
	await button("nextBlock")
	await capture("flatbook")
	await button("findSuite1")
	check(ui.in_apartment() and ui.indoor==n and ui.level_index==1,"open second floor from lease book")
	await button("mapBack")
	var extra=a[0][2]+a[1][2]+b[0][2]
	var due=g.leases.income(g.tenants)+extra
	check(g.income()==due,"preview income")
	funds=g.coins
	g.day+=1
	g.hour=6.
	g.dawn()
	g.dawn()
	check(g.coins==funds+due,"no double charge")
	check(m.put(26,Vector2(2520,1250),n) and m.rewind() and m.plots[n][3]==a,"move and undo")
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read save")
	var cloud=preload("res://game/cloud_save.gd")
	var restored=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(cfg))))
	check(restored!=null and restored.get_value("world","plots")==m.plots,"cloud restore")
	var card=ui.Postcard.decode(ui.Postcard.encode(g))
	check(card!=null and card.get_value("world","plots")[n][3][0]==[1,who],"no private lease details")
	await enter(n)
	for j in 13:
		g.day+=1
		g.dawn()
	await button("unit0")
	check(a[0][4]==0 and g.income()==g.leases.income(g.tenants),"expired")
	await button("flatEnd")
	check(a[0][1]==-1,"checkout")
	await button("unit1")
	await button("flatSign")
	check(a[1][4]>0,"renew")
	await button("mapBack")
	m.restore(card)
	g.visiting=true
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await button("viewZone2")
	await tap(ui.navigator.end-Vector2(20,14))
	await enter(n)
	await button("unit1")
	check(ui.in_apartment() and ui.level_index==1 and not ui.buttons.has("flatRaise"),"read only tour")
	await button("outRoom")
	print("APARTMENTS TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
