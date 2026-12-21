extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_district.cfg"
	var m=g.layout
	g.coins=9000
	g.hour=10.9
	g.advance_clock(.28)
	ui.open_world()
	await capture("winter27")
	var trips=g.commute
	var regions={}
	for w in trips.trips:
		var outing=trips.trips[w]
		regions[outing.start]=true
		if outing.peer>=0:
			check(trips.trips.has(outing.peer) and trips.trips[outing.peer].peer==w,"paired morning walk")
	check(regions.size()==3 and trips.trips.size()<=6,"morning walkers in each region")
	var id=trips.trips.keys()[0]
	var point=trips.sample(id).pos
	var grid=trips.lattice(m,0)
	check(grid.get_point_weight_scale(Vector2i(33,21))<2.,"prefer paving")
	var path=trips.path(m,0,Vector2(210,216),Vector2(420,490))
	for distance in range(0,int(path.get_baked_length()),5):
		check(not grid.is_point_solid(Vector2i((path.sample_baked(distance)/20.).round())),"avoid buildings")
	check(m.put(22,Vector2(820,556)),"new pavers")
	trips.refresh(g)
	check(point.distance_to(trips.sample(id).pos)<1.,"no jump on repave")
	await button("district27")
	await capture("hall27")
	await button("followPath"+str(id))
	check(ui.tracker==id,"track walker")
	ui.tracker=-1
	ui.reset_map()
	g.advance_clock(.85)
	check(not trips.trips,"walk completed")
	check(trips.route(g,0,[0,0],false,.34),"commute")
	var before=trips.sample(0).pos
	check(m.put(22,Vector2(798,543)),"repaint during commute")
	trips.refresh(g)
	check(before.distance_to(trips.sample(0).pos)<1.,"smooth commuting detour")
	trips.advance(g,.7)
	check(trips.route(g,0,[0,0,1],true,.24),"collect order")
	before=trips.sample(0).pos
	check(m.put(22,Vector2(765,538)),"repaint during pickup")
	trips.refresh(g)
	check(before.distance_to(trips.sample(0).pos)<1.,"smooth shopping detour")
	trips.advance(g,.26)
	check(trips.sample(0).collecting,"arrived at till")
	trips.advance(g,.5)
	await button("design")
	await button("tray6")
	await capture("garden27")
	await button("kind32")
	await tap(Vector2(138,502))
	check(m.plots.back()[0]==32,"place fence")
	await button("undo")
	check(m.plots.back()[0]!=32,"undo garden")
	await button("redo")
	await button("design")
	for k in 4: check(m.put(33+k,Vector2(90+k*122,204)),"garden "+str(k))
	g.day=15
	g.hour=15.9
	g.advance_clock(.59)
	ui.magnify=2.
	var maker=trips.trips.keys()[0]
	ui.focus=trips.sample(maker).pos-Vector2(0,45)
	ui.limit_view()
	await capture("rain27")
	check(trips.sample(maker).action=="送礼" and g.ties.level(maker,trips.trips[maker].peer)>0,"afternoon gift")
	check(g.save()==OK,"save gift")
	var file=ConfigFile.new()
	file.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(file))))
	var routes=preload("res://game/commute.gd").new()
	routes.restore(g,copy)
	check(routes.trips.size()==trips.trips.size() and routes.sample(maker).action=="送礼","restore walks")
	g.advance_clock(1.)
	for d in [12,13,14]: g.ties.remember(0,1,d,3)
	if g.ties.level(0,1)<3:
		g.ties.pairs[g.ties.key(0,1)]=[3,15,3]
	check(g.ties.promise(0,1,g.day)=="","couple")
	g.advance_clock(2.)
	check(trips.sample(0).action=="约会","automatic date")
	ui.focus=trips.sample(0).pos-Vector2(0,50)
	ui.limit_view()
	await capture("date27")
	ui.reset_map()
	await capture("night27")
	await button("district27")
	await button("buyPlot")
	await button("buyPlot")
	await button("buyPlot")
	var cash=g.coins
	check(m.sides[0]==3,"confirm before purchase")
	await button("buyPlot")
	check(m.sides[0]==4 and g.coins==cash-900,"buy land")
	check(g.estate.purchase(g,0)!="" and g.coins==cash-900,"buy once")
	check(g.estate.district(g,0).bonus>0 and g.estate.district(g,0).connected>=2,"road value")
	await capture("deed27")
	await button("upgradeWing")
	check(m.grade(0)==1,"upgrade house")
	await button("exitPlan")
	check(m.put(36,Vector2(5410,2730)),"plant in new area")
	var card=preload("res://game/postcard.gd")
	var visit=card.decode(card.encode(g))
	check(visit and visit.get_value("world","sides")==[4,1,1],"share extension")
	g.advance_clock(11.)
	check(g.estate.days[0][2]>=g.estate.district(g,0).bonus,"paid subsidy")
	check(m.put(m.APARTMENT,Vector2(1790,620)),"visit destination")
	check(m.Flats.sign(m.plots,m.plots[-1][3][0],0,1,80,7,0,g.day,g.hour),"host")
	g.hour=15.98
	g.household.sync(g)
	g.advance_clock(.52)
	check(trips.trips.has(1) and trips.trips[1].host and trips.sample(1).action=="串门","greet at tenant front door")
	print("DISTRICT TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
