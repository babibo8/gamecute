extends "res://tests/world.gd"

const Save=preload("res://game/cloud_save.gd")
const City=preload("res://game/city.gd")

func snapshot(tag):
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read city save")
	var raw=JSON.stringify(Save.encode(cfg))
	if OS.has_feature("editor"):
		var file=FileAccess.open("res://.tools/city-"+tag+".json",FileAccess.WRITE)
		file.store_string(raw)
	var copy=City.new()
	var decoded=Save.decode(JSON.parse_string(raw))
	copy.restore(g,decoded)
	for k in City.KEYS: check(copy.get(k)==g.city.get(k),"restore "+k)
	var layout=g.layout.get_script().new()
	layout.restore(decoded)
	check(layout.plots.size()==g.layout.plots.size(),"restore landmarks")
	g.city=copy
	return copy

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_city.cfg"
	var c=g.city
	var m=g.layout
	ui.compact=false
	g.hour=8.5
	await RenderingServer.frame_post_draw
	await button("cityOpen")
	await g.capture("city_preview")
	for z in 3:
		await button("city"+str(z))
		await button("cityBuild")
		await button("cityYes")
		check(c.active(g,z),"open "+str(z))
		ui.city_until=0.
		await g.capture("city_"+str(z))
		for k in 3: await button("sightHit"+str(k))
		check(c.stamp[z]==1 and not c.collect(g,z),"daily stamp")
		check(not m.put(m.SIGHT+1,Vector2(1200,678)),"region")
	await button("cityMap")
	await g.capture("city_map")
	var j=c.plot(g,2)
	check(j>=4 and m.zone==2,"map site")
	if j<4: g.get_tree().quit(1); return
	await tap(ui.screen_point(m.plots[j][2]-Vector2(0,100)))
	check(ui.panel==ui.CITY and ui.city_z==2,"enter on map")
	check(m.remove(j) and not c.active(g,2) and m.rewind(false) and c.active(g,2),"suspend and undo")
	var start=g.coins
	c.open_site(g,2)
	check(c.level[2]==1 and g.coins==start,"gate upgrades by visits")
	await button("city1")
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		g.invite()
	g.roof.position.y=g.H*3
	g.frame(1.)
	g.beacon.shared=true
	g.beacon.shade=1
	g.beacon.stars=5
	g.beacon.welcome(1)
	g.beacon.lit_day=1
	var r=g.railway
	r.begin(g)
	r.stage=r.ROUTE
	r.cargo=7
	r.echo=4
	r.clues=7
	r.turns.fill(0)
	r.answers.fill(2)
	r.finish(g,1)
	var bank=g.town.money
	bank.earned.fill(100)
	m.zone=1
	m.expand()
	check(m.put(1,Vector2(1870,630)),"shop")
	var store=g.town.prepare_branch(m.plots[-1])
	store.upgrade(0,1000,3)
	g.town.register(store)
	store.stock[0]=12
	store.prepaid[0]=12
	check(store.hire(0,3,8,1000,g.day)>0,"open shop")
	check(m.put(0,Vector2(2220,640)),"lodge")
	var inn=m.plots.size()-1
	var h=m.Hotel.register(g,inn)
	h.price=81
	check(m.Hotel.hire(g,inn,0,4)=="","receptionist")
	m.zone=0
	g.trains.construct(g,0)
	g.trains.construct(g,2)
	g.trains.lines[2].reverse=true
	check(c.choice(g,2,0)==-1,"no morning departure yet")
	g.advance_clock(.5)
	var trip=g.trains.trips[0]
	check(trip and trip.riders.size()>=1,"destination choice")
	if not trip: g.get_tree().quit(1); return
	var who=trip.riders[0]
	check("调低房价" in c.advice(g,1),"explain demand")
	h.price=36
	store.stock[0]=12
	store.prepaid[0]=12
	var wallet=bank.balance(who)
	g.advance_clock(1.)
	check(c.totals[1][City.LOCAL]==4*trip.riders.size() and bank.balance(who)<=wallet-4,"rail gate receipts")
	check(c.totals[1][City.SHOP]>0 and store.stock[0]<12 and bank.village.site(store,0).tourist>0,"visitor purchase")
	check(c.totals[1][City.BEDS]==1 and h.guests[0].origin==City.TITLE[1],"real room")
	await g.capture("city_arrivals")
	c=snapshot("arrivals")
	var previous=g.coins
	check(not c.hourly(g) and g.coins==previous,"reload does not repeat charges")
	g.advance_clock(5.)
	await button("cityBuild")
	await button("cityYes")
	check(c.level[1]==2,"upgrade")
	await button("cityBook")
	await g.capture("city_book")
	await button("cityBack")
	await button("cityPrice")
	check(c.tariff[1]==2,"ticket change")
	g.advance_clock(18.)
	check(g.day==2 and c.valid(g) and c.theme(g.day,1),"rotate at midnight")
	c=snapshot("tomorrow")
	g.advance_clock(35.)
	await button("city2")
	g.hour=20.5
	ui.city_until=0.
	await g.capture("city_night")
	check(c.theme(g.day,2),"night show")
	c=snapshot("night")
	c.open_site(g,0)
	c.open_site(g,2)
	c.open_site(g,1)
	check(c.level==[2,3,2],"three tiers")
	m.zone=1
	var kind=m.SIGHT+1
	var extra=m.free_site(1,Vector2(2350,1050),kind)
	check(extra!=null and m.put(kind,extra),"second entrance")
	c.tariff[1]=0
	var paid=c.totals[1][City.LOCAL]
	var gate=c.totals[1][City.GATE]
	g.advance_clock(24.)
	check(c.rank_name()=="星光度假城","top city rank")
	check(c.totals[1][City.LOCAL]==paid and c.totals[1][City.GATE]==gate,"no charge on free admission")
	check(c.total_today(g,1)[City.EXPENSE]==12,"one register regardless of entrance count")
	c=snapshot("rank")
	g.visiting=true
	previous=g.coins
	check(not c.collect(g,1) and c.open_site(g,1)!="" and g.coins==previous,"read only")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("CITY TEST failures=",issues)
	g.get_tree().quit(issues)
