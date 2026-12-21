extends "res://tests/world.gd"
const Community=preload("res://game/community.gd")
const Save=preload("res://game/cloud_save.gd")

func snap(tag):
	ui.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	await g.capture("street_"+tag)

func press(id):
	ui.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	if not ui.buttons.has(id):
		check(false,"missing "+id)
		return
	var center=ui.buttons[id].get_center()
	check(ui.at(center)==id,"covered "+id)
	mouse(center,true)
	mouse(center,false)
	await g.get_tree().process_frame

func snapshot(tag):
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"saved community")
	var raw=JSON.stringify(Save.encode(cfg))
	if OS.has_feature("editor"):
		var f=FileAccess.open("res://.tools/street-"+tag+".json",FileAccess.WRITE)
		f.store_string(raw)
	var copy=Community.new()
	copy.restore(g,Save.decode(JSON.parse_string(raw)))
	for key in Community.KEYS: check(copy.get(key)==g.community.get(key),"restore "+key)
	g.community=copy
	return copy

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_community.cfg"
	g.hour=8.5
	var bank=g.town.money
	var m=g.layout
	var c=g.community
	ui.compact=true
	await snap("compact")
	check(not ui.buttons.has("streetPhone"),"quiet before first contact")
	ui.compact=false
	await press("streetPhone")
	await press("chatReply1")
	check(c.messages[0][5]==1 and not c.reply(g,c.messages[0],1),"reply once")
	await press("streetBack")
	ui.compact=false
	m.expand()
	check(m.put(m.APARTMENT,Vector2(1810,600)),"first apartment")
	var a=m.plots.size()-1
	check(m.put(m.APARTMENT,Vector2(2210,600)),"second apartment")
	var b=m.plots.size()-1
	var old=m.plots[a][3][0]
	var dest=m.plots[b][3][0]
	check(m.Flats.sign(m.plots,old,0,0,80,14,0,g.day,g.hour),"sign")
	g.household.sync(g)
	bank.earned.fill(500)
	bank.earned[0]=49
	c.shop_home(g,0)
	check(not c.owned[0] and not bank.spent[0],"keep rent money")
	bank.earned[0]=500
	g.advance_clock(.51)
	check(c.owned[0]==1 and bank.spent[0]==48,"autonomous purchase")
	c.shop_home(g,0)
	check(bank.spent[0]==48,"no duplicate")
	await press("streetPhone")
	await snap("phone")
	await press("chatFind")
	check(ui.panel==ui.RESIDENCE and ui.home_id==0,"go home")
	ui.home_transition=-5.
	await snap("chair")
	await press("homeExit")
	await press("streetBack")
	g.advance_clock(24.)
	check(c.messages[0][3]==Community.REQUEST,"application")
	var offer=c.destination(g,0)
	check(offer.size()==4 and offer[0]==b,"find bigger home")
	m.Flats.sign(m.plots,dest,0,1,80,14,0,g.day,g.hour)
	check(not c.reply(g,c.messages[0],1,offer) and old[1]==0 and dest[1]==1,"stale offer")
	dest.assign(m.Flats.empty(0))
	check(g.board.publish(g,b,0,80,14,-1) and c.destination(g,0)!=offer,"honor notice")
	g.board.take_down(dest)
	if g.daily.action(0):
		check(not c.transfer(g,0,offer),"busy tenant stays put")
		g.advance_clock(.6)
	var lease=old.slice(1,6)
	var cash=bank.balance(0)
	await press("streetPhone")
	await snap("move")
	await press("chatReply1")
	check(old[1]==-1 and dest.slice(1,6)==lease and g.daily.tier(g,0)==1,"lease transferred")
	check(cash-bank.balance(0)==240 and not c.transfer(g,0,offer),"moving charged once")
	await press("streetBack")
	c=snapshot("moved")
	await press("world")
	await snap("map")
	await press("streetRide")
	var bus=ui.bus_pose()
	ui.street_time+=5.
	check(ui.riding and bus and ui.bus_pose()[0].distance_to(bus[0])>1.,"bus movement")
	await snap("bus")
	await press("streetAlight")
	await press("streetBrowse")
	await snap("browse")
	await press("address1")
	check(ui.panel=="店内" and ui.active_shop(ui.district)==1,"visit shop")
	await press("streetContinue")
	await press("address0")
	check(ui.panel==ui.RESIDENCE and ui.home_id==15,"visit main home")
	await press("homeExit")
	await press("streetZone1")
	check(ui.browse_items.size()>=2,"sea addresses")
	await press("streetZone2")
	check(ui.browse_items.size()>0,"sky addresses")
	await press("streetTab2")
	g.advance_clock(17.02-g.hour)
	check(c.event(g)==Community.DINNER,"automatic dinner")
	ui.street_started=ui.house_time-5.
	await snap("gift")
	ui.street_started=ui.house_time-11.
	await snap("dinner")
	var given=g.social.given.duplicate()
	await press("streetAgain")
	check(given==g.social.given,"no duplicate gift")
	g.advance_clock(1.)
	check(c.event(g)==Community.MARKET,"night market")
	await press("streetTab4")
	await snap("market")
	await press("stall1")
	check(ui.street_reply.contains("售出"),"stall receipt")
	c=snapshot("market")
	var bills=bank.spent.duplicate()
	c.hourly(g)
	check(bank.spent==bills,"reload does not rebill")
	await press("streetBack")
	await snap("night")
	await press("streetFairCart")
	check(ui.street_tab==4,"roadside market entrance")
	await press("streetBack")
	g.advance_clock(24.*13+12.1-g.hour)
	check(c.event(g)==Community.BEACH,"summer swimmers")
	await press("streetBrowse")
	await press("streetTab3")
	await snap("beach")
	c=snapshot("summer")
	g.advance_clock(1.)
	check(c.event(g)==Community.FREE,"swimmers return")
	await press("streetBack")
	g.advance_clock(24.*8+10.25-g.hour)
	ui.region(0)
	ui.magnify=1.22
	ui.focus=Vector2(760,412)
	ui.limit_view()
	await snap("rain")
	check(ui.neighborhood().weather(g.day)==7,"autumn rain")
	g.advance_clock(24.)
	await snap("cycle")
	check(g.commute.trips.size()>0,"outdoor errands")
	g.visiting=true
	check(not c.debit(g,0,1,"test") and not c.reply(g,c.messages[0],1),"visitor isolation")
	g.visiting=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("COMMUNITY TEST failures=",issues)
	g.get_tree().quit(issues)
