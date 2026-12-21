extends "res://tests/world.gd"

const Save=preload("res://game/cloud_save.gd")
const Service=preload("res://game/rail_service.gd")

func snapshot(tag):
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read station save")
	var data=Save.encode(cfg)
	var raw=JSON.stringify(data)
	if OS.has_feature("editor"):
		var file=FileAccess.open("res://.tools/trains-"+tag+".json",FileAccess.WRITE)
		file.store_string(raw)
	var copy=Service.new()
	var busy=g.town.money.village.touring
	busy.clear()
	copy.restore(g,Save.decode(JSON.parse_string(raw)))
	for k in Service.KEYS: check(copy.get(k)==g.trains.get(k),"restore "+k)
	g.trains=copy
	return copy

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_train.cfg"
	var netw=g.trains
	await RenderingServer.frame_post_draw
	check(not ui.buttons.has("lineOpen"),"locked")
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
	g.hour=8.5
	await g.capture("line_home")
	await button("lineOpen")
	await g.capture("line_open")
	await button("lineBuild")
	await button("lineBuildYes")
	check(netw.built==1 and netw.installed(g),"opened with lift stops")
	check(not r.dispatch(g),"no duplicate subsidy")
	await button("lineExtra")
	check(not netw.trips[0] and netw.lines[0].extra==0,"empty departure not charged")
	var bank=g.town.money
	bank.earned.fill(100)
	g.layout.zone=1
	g.layout.expand()
	check(g.layout.put(1,Vector2(1770,630)),"sea bakery")
	var store=g.town.prepare_branch(g.layout.plots[-1])
	store.upgrade(0,1000,3)
	g.town.register(store)
	check(g.layout.put(0,Vector2(2120,640)),"sea lodge")
	var h=g.layout.Hotel.register(g,g.layout.plots.size()-1)
	h.menu=1
	g.layout.zone=0
	await button("lineCargo")
	await g.capture("line_ready")
	ui.line_until=0.
	var balance=g.coins
	g.advance_clock(.5)
	var trip=netw.trips[0]
	check(trip and trip.riders.size()==2,"daily departure")
	if not trip:
		g.get_tree().quit(1)
		return
	check(g.coins==balance+7 and bank.balance(trip.driver)==105 and bank.balance(trip.riders[0])==94,"tickets and wages")
	check(bank.busy(trip.driver) and not g.town.hire(0,trip.driver,4,1000,g.day),"no double shift")
	netw=snapshot("aboard")
	trip=netw.trips[0]
	check(bank.busy(trip.riders[0]),"on board after load")
	g.advance_clock(.5)
	await g.capture("line_ride")
	g.advance_clock(.5)
	check(store.stock[0]==2 and store.prepaid[0]==2,"real warehouse")
	check(netw.meals==20 and h.extras[0][1]==20 and h.extras[0][3]==6 and bank.balance(trip.riders[0])==84,"hotel food charged")
	check(g.coins==balance+7-22+14,"net revenue")
	await g.capture("line_tour")
	check(g.estate.lodging[0].slice(1)==[20,6],"restaurant settlement in property ledger")
	netw=snapshot("arrived")
	await button("lineMaps")
	check(g.layout.zone==1,"visit destination station")
	await g.capture("line_arrival")
	ui.begin_watch(trip.riders[0])
	await RenderingServer.frame_post_draw
	check(ui.panel==ui.TERMINAL and ui.rail_index==0,"watch the passenger")
	await button("stopWatch")
	check(ui.watch_id<0 and ui.panel=="","leave passenger camera")
	await button("lineOpen")
	g.advance_clock(2.)
	check(not netw.trips[0] and not bank.busy(trip.driver) and netw.meals==20 and store.stock[0]==2,"safe return")
	await button("lineLog")
	await g.capture("line_log")
	await button("lineBack")
	await button("lineMaps")
	await g.capture("line_map")
	await button("lineOpen")
	await button("line1")
	await button("lineBuild")
	await button("lineBuildYes")
	await button("lineExtra")
	check(netw.trips[1] and netw.lines[1].extra==1,"sky connection")
	await button("line2")
	await button("lineBuild")
	await button("lineBuildYes")
	await button("lineReverse")
	await button("lineFare")
	await button("lineFrequency")
	check(netw.built==3 and netw.lines[2].fare==3 and netw.lines[2].frequency==3 and netw.ends(2)==[0,2],"three lines")
	g.advance_clock(11.75)
	for t in netw.trips: check(not t,"home before midnight")
	g.advance_clock(.25)
	check(g.day==2 and netw.valid(g),"cross midnight")
	netw=snapshot("tomorrow")
	# A player can restock either outlet while a train is in flight.
	g.town.upgrade(0,g.coins,3,g.day)
	g.town.stock[0]=10
	g.town.prepaid[0]=1
	store.stock[0]=3
	store.prepaid[0]=0
	var order=netw.waybill(g,0)
	check(order==[0,0,store.branch_id,2],"prefer local stock")
	var shipment={"cargo":order,"origin":0,"to":1}
	store.stock[0]=5
	var previous=g.coins
	netw.deliver(g,0,shipment)
	check(g.town.stock[0]==9 and g.town.prepaid[0]==0 and store.stock[0]==6 and store.prepaid[0]==1 and previous==g.coins,"only missing stock, no duplicate payment")
	store.stock[0]=4
	g.coins=0
	netw.deliver(g,0,shipment)
	check(g.town.stock[0]==9 and store.stock[0]==4 and g.coins==0,"insufficient funds")
	g.coins=previous
	var worker=3
	check(store.hire(0,worker,4,1000,g.day)>0,"staffed destination")
	h.menu=0
	var units=store.local_units[0]
	var wallet=bank.balance(0)
	netw.visit(g,0,1)
	check(store.local_units[0]==units+1 and bank.balance(0)==wallet-store.sales(0,1),"visitor spending in store")
	g.visiting=true
	var cash=g.coins
	netw.construct(g,0)
	netw.depart(g,0,true)
	check(cash==g.coins,"visit read only")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("TRAINS TEST failures=",issues)
	g.get_tree().quit(issues)
