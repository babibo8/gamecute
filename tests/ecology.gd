extends "res://tests/land.gd"

func redraw():
	ui.queue_redraw()
	await RenderingServer.frame_post_draw

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_ecology.cfg"
	g.hour=16.
	var m=g.layout
	var e=g.nature
	g.advance(.02)
	await redraw()
	ui.knock_time=ui.tick-3.
	await capture("door30")
	await button("neighbors")
	check(ui.panel==ui.NATURE and ui.nature_page==2,"unopened mail")
	await button("takeParcel")
	check(not e.receive(g) and e.gifts.max()==1,"one parcel")
	await capture("gifts30")
	await button("bringGift")
	check(e.gifts.max()==0 and e.group.size()==4 and not e.celebrate(g,false),"one party")
	ui.nature_start=ui.tick-6.2
	await redraw()
	await capture("party30")
	await button("leaveNature")
	var snapshot=e.history.duplicate()
	await button("replayParty")
	await button("leaveNature")
	check(e.history==snapshot and e.gifts.max()==0,"party replay is read only")
	await button("natureTab0")
	await capture("guide30")
	await button("seekWild")
	await capture("hunt30")
	await button("wildMeet")
	check(e.found[0]==1 and ui.panel==ui.NATURE,"find winter")
	await button("familyDetail")
	check(ui.nature_page==1 and not ui.buttons.has("adopt"),"need a guardian")
	await button("leaveNature")
	await button("home")
	check(m.improve(0),"wing")
	ui.open_annex()
	await redraw()
	await button("publish")
	var unit=m.plots[0][3][0]
	check(g.board.find_room(unit) and not ui.buttons.has("flatSign"),"no instant rent")
	g.advance_clock(.11)
	check(not g.board.find_room(unit).ids,"ten minute delay")
	g.advance_clock(1.65)
	await button("mainHouse")
	await button("招租")
	await capture("notices30")
	await button("listing_0_0")
	var ad=g.board.find_room(unit)
	check(ui.applicants_open and ad.ids.size()==4,"four applications")
	await capture("applicants30")
	var first=ad.ids[0]
	await button("decline"+str(first))
	check(first not in ad.ids and not ui.buttons.has("applicant"+str(first)),"decline")
	await button("applicant"+str(ad.ids[0]))
	await button("flatSign")
	check(unit[1]>=0 and not g.board.find_room(unit),"leased")
	await button("unit1")
	for j in 10: await button("flatMore")
	await button("publish")
	g.advance_clock(.5)
	await button("pickApplicant")
	check(ui.flat_pool.is_empty(),"no false interest at +50")
	await button("withdrawAd")
	await request_visit()
	await button("flatSign")
	var a=unit[1]
	var b=m.plots[0][3][1][1]
	check(a!=b and b>=0,"second tenant")
	await button("unit2")
	await button("audience")
	await button("publish")
	g.advance_clock(.3)
	await button("mainHouse")
	await button("neighbors")
	await button("natureTab1")
	await button("adopt")
	await button("feedCub")
	check(e.care[0]==1 and not e.tend(g,0),"single feeding")
	e.eating[0]=2.27
	await capture("family30")
	await button("visitCub")
	await capture("room30")
	g.hour=22.
	e.eating[0]=0.
	for j in 15: await redraw()
	await capture("sleep30")
	check(ui.renter==e.guardian[0],"guardian home")
	await button("mainHouse")
	for day in [1,2,3]: g.ties.remember(a,b,day,3)
	check(g.ties.promise(a,b,3)=="","partners")
	for day in [2,3,4,5]:
		g.day=day
		g.hour=19.
		g.advance_clock(.02)
		check(e.care[0]==day and e.age(0)==(1 if day<5 else 2),"family care "+str(day))
	check(e.partner(g,0)>=0 and e.last[0]==5,"both parents")
	check(g.board.notices.is_empty(),"expired")
	for k in [1,2,3]:
		g.day=1+7*k
		g.hour=11.
		await button("neighbors")
		await button("natureTab0")
		await button("species"+str(k))
		await button("seekWild")
		await capture("map30_"+str(k))
		await button("wildMeet")
		check(e.found[k]==g.day and not e.discover(g,k),"season "+str(k))
		await capture("wild30_"+str(k))
		await button("leaveNature")
		await button("home")
	check(not e.found.has(0),"completed collection")
	await button("world")
	for z in [1,2]:
		await button("zone"+str(z))
		await button("friends")
		await button("passport"+str(11 if z==1 else 13))
		await button("explore30")
		check(ui.panel==ui.ROUTE_VIEW,"interactive route")
		for point in ui.route_stars.duplicate():
			await tap(point)
			for j in 300:
				ui.steer(1./90.)
				if j==37 and point.x==484: await capture("route30_"+str(z))
		check(not ui.route_stars and e.expedition[z-1]==g.day and ui.route_prize,"finish with star sand")
		check(not e.finish_route(g,z,ui.passenger),"reward once")
		await button("leaveRoute")
		await button("dismiss")
	await button("home")
	for k in 4:
		for age in 3:
			for clip in ui.Habitat.FRAMES:
				for j in ui.Habitat.FRAMES[clip]:
					var frame=ui.Habitat.frame(k,age,clip,j)
					var size=384 if clip in ["sit","taste"] else 352
					check(frame and frame.get_size()==Vector2(size,size),"growth animation "+str([k,age,clip,j]))
	var vacant=m.plots[0][3][2]
	g.board.publish(g,0,2,150,3,2)
	g.advance_clock(.7)
	check(g.save()==OK,"save")
	var cfg=ConfigFile.new()
	cfg.load(g.save_path)
	var Cloud=preload("res://game/cloud_save.gd")
	var loaded=Cloud.decode(JSON.parse_string(JSON.stringify(Cloud.encode(cfg))))
	var n=ui.Layout.new()
	n.restore(loaded)
	var live=preload("res://game/lettings.gd").new()
	var game={"layout":n,"social":g.social,"hour":g.hour,"day":g.day,"tenants":1,"floors":1,"visiting":false}
	live.restore(game,loaded)
	var copy=preload("res://game/ecology.gd").new()
	copy.restore(g,loaded)
	check(copy.found==e.found and copy.care==e.care and copy.guardian==e.guardian and copy.group==e.group,"cloud ecology")
	check(live.find_room(n.plots[0][3][2]).ids==g.board.find_room(vacant).ids,"notice survives cloud round trip")
	var card=ui.Postcard.decode(ui.Postcard.encode(g))
	check(not card.has_section("ecology") and not card.has_section("lettings"),"tour privacy")
	g.visiting=true
	check(not g.board.publish(g,0,2,150,3,-1) and not e.receive(g),"visitor is read only")
	print("ECOLOGY TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
