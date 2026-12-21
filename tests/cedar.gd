extends "res://tests/community.gd"

func click_at(p):
	mouse(p,true)
	mouse(p,false)
	await g.get_tree().process_frame

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_cedar.cfg"
	g.hour=9.
	g.coins=5000
	ui.compact=true
	var m=g.layout
	var bank=g.town.money
	await press("world")
	await snap("cedar_forest")
	check(not ui.buttons.streetTour.intersects(ui.buttons.streetSpeed),"speed and tour controls separated")
	await press("frameView")
	await snap("cedar_morning")
	check(ui.framing and ui.buttons.is_empty(),"clean camera")
	await click_at(Vector2(312,552))
	check(not ui.framing and not ui.editing and ui.lot_point==null,"leave without placing")
	await press("streetTour")
	check(ui.framing and ui.tour_segment!=null,"auto street camera")
	ui.street_camera(2.5)
	check(ui.magnify>2. and ui.focus.distance_to(ui.CENTER)>20.,"camera approaches street")
	await snap("cedar_tour")
	ui.street_camera(120.)
	check(ui.tour_segment!=null,"continue to next storefront")
	await click_at(Vector2(520,396))
	check(not ui.framing and ui.tour_segment==null,"cancel tour")
	ui.reset_map()
	m.expand()
	ui.focus=Vector2(2040,550)
	var base=m.plots.size()
	await click_at(Vector2(500,489))
	await snap("cedar_lot")
	await press("lot26")
	check(m.plots.size()==base+1 and m.plots.back()[0]==m.APARTMENT,"new home on vacant lot")
	await press("fold")
	await press("tray0")
	await press("kind1")
	await click_at(Vector2(1030,472))
	check(m.plots.size()==base+2,"new bakery")
	await press("tray4")
	await press("connectLane")
	await click_at(Vector2(500,408))
	await click_at(Vector2(1030,393))
	check(m.plots.size()>base+12,"automatic paving")
	var paved=m.plots.size()
	await press("undo")
	check(m.plots.size()==base+2,"undo one route")
	await press("redo")
	check(m.plots.size()==paved,"redo route")
	await press("fold")
	await press("tray4")
	await press("kind40")
	await click_at(Vector2(820,489))
	check(m.plots.back()[0]==40,"terrain stroke")
	await press("design")
	await snap("cedar_lane")
	var cfg=ConfigFile.new()
	m.write(cfg)
	var other=m.get_script().new()
	other.restore(cfg)
	check(other.plots==m.plots,"map persisted")
	snapshot("cedar")
	ui.reset_map()
	ui.focus=Vector2(680,445)
	ui.magnify=1.45
	g.commute.refresh(g)
	var spot=m.plots.filter(func(p):return p[0]==8)[0]
	ui.focus=spot[2]+Vector2(0,12)
	ui.limit_view()
	check(g.commute.start_stroll(g,0,1,spot) and g.commute.start_stroll(g,1,0,spot),"walk together")
	g.commute.advance(g,.399)
	check(not g.ties.level(0,1),"no memory before arrival")
	var pos=g.commute.sample(0).pos
	g.commute.advance(g,.002)
	check(pos.distance_to(g.commute.sample(0).pos)<1. and g.ties.level(0,1)==1,"stop without popping")
	var gifts=g.social.given.duplicate()
	check(gifts[0]+gifts[1]==1 and g.community.messages[0][3]==Community.STROLL,"keepsake and news")
	g.commute.advance(g,.09)
	await snap("cedar_friends")
	snapshot("walk48")
	check(cfg.load(g.save_path)==OK,"read stroll")
	var restored=g.commute.get_script().new()
	restored.restore(g,cfg)
	restored.advance(g,.55)
	check(g.social.given==gifts,"no handoff on reload")
	g.commute.advance(g,.55)
	check(not g.commute.trips,"walk home")
	ui.choose_friend(0)
	await press("lifeFromMap")
	check(ui.hero_id==0 and ui.street_tab==5,"map to life")
	await press("streetBack")
	var store=g.town.prepare_branch(m.plots[base+1])
	g.town.register(store)
	g.coins-=store.upgrade(0,g.coins,g.tenants,g.day)
	g.coins-=store.restock(0,6,g.coins,g.day)
	check(bank.application(g,2)==base+1,"local job preference")
	g.coins-=store.hire(0,2,4,g.coins,g.day,true)
	bank.earned[0]=500
	var wallet=bank.balance(0)
	var price=store.sales(0,1)
	var stock=store.stock[0]
	var flow=bank.village.traffic(g,store,0,m.plots[base+1])
	check(flow[9]==stock,"supply reflects inventory")
	g.coins+=bank.shop(g,9)
	check(bank.balance(0)==wallet-price and store.stock[0]==stock-1 and store.local_sales[0]==price,"exchange money for stock")
	check(bank.shop(g,9)==0 and store.stock[0]==stock-1,"no duplicate sale")
	var row=m.plots[base][3][0]
	check(m.Flats.sign(m.plots,row,0,5,80,7,0,1,9.),"sign for seven days")
	for day in [2,3,4]:
		g.day=day
		check(m.Flats.rent(m.plots,day,bank)==80,"protected collections")
	g.day=5
	check(m.Flats.rent(m.plots,-1,bank)==24 and bank.relief[5]==0,"preview after grace period")
	check(m.Flats.rent(m.plots,5,bank)==24 and bank.relief[5]==56 and bank.balance(5)==0,"limited help, no debt")
	check(m.Flats.rent(m.plots,5,bank)==0 and bank.rent_days[5]==4,"once per day")
	bank.earned[5]=71
	check(bank.MEAL_ALLOWANCE==store.PRICES[4] and bank.rent_quote(5,80)==[33,24,23],"leave a meal allowance")
	g.household.sync(g)
	snapshot("market48")
	var copy=bank.get_script().new()
	check(cfg.load(g.save_path)==OK,"market save")
	copy.restore(cfg)
	check(copy.rent_days==bank.rent_days and copy.relief==bank.relief,"restore collections")
	ui.open_world()
	ui.magnify=1.
	ui.focus=ui.CENTER
	g.hour=18.8
	await press("frameView")
	await snap("cedar_dusk")
	mouse(Vector2(620,457),true)
	move(Vector2(500,428))
	mouse(Vector2(500,428),false)
	check(ui.focus.x>ui.CENTER.x and ui.framing,"pan with HUD off")
	for z in [1,2]:
		ui.region(z)
		await snap(["","cedar_sea","cedar_sky"][z])
	await click_at(Vector2(623,432))
	ui.region(0)
	ui.home_open(15)
	ui.home_transition=-5.
	check(ui.room_view()==ui.CEDAR_ROOM,"forest cabin")
	await snap("cedar_room")
	await press("homeExit")
	g.day=15
	g.hour=10.2
	ui.open_world()
	ui.center_plot(0)
	await press("frameView")
	await snap("cedar_rain")
	var escape=InputEventKey.new()
	escape.pressed=true
	escape.keycode=KEY_ESCAPE
	g._input(escape)
	check(not ui.framing and ui.panel=="世界地图","Esc returns to map")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("CEDAR TEST failures=",issues)
	g.get_tree().quit(issues)
