extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_careers.cfg"
	g.hour=6.
	g.coins=5200
	var m=g.layout
	var town=g.town
	var bank=town.money
	await RenderingServer.frame_post_draw
	await button("world")
	await button("expandLand")
	await tap(ui.navigator.end-Vector2(20,14))
	await button("design")
	await button("tray5")
	var n=m.plots.size()
	for k in 3:
		await button("kind"+str(27+k))
		await tap(Vector2(392+320*k,430))
	check(m.plots.size()==n+3,"new shop palette")
	await capture("workshop_tray")
	await button("design")
	for j in range(19):
		m.put(22,Vector2(1732+j*46,1332))
	for j in 4:
		m.put(6,Vector2(1680+j*320,1270))
		m.put(10,Vector2(1726+j*320,1288))
		m.put(4,Vector2(1690+j*320,1194))
	await button("labels")
	await capture("workshop_map")
	var shops=[]
	for i in 3:
		await enter(n+i)
		check(ui.panel=="店内" and ui.store().category==3+i,"interior")
		await button("upgrade")
		var t=ui.store()
		shops.append(t)
		check(t.level[i]==1 and t.price(i)==town.COSTS[3+i]*2,"independent price")
		await button("buyFour")
		await button("staff")
		await button("pickWorker"+str([0,3,6][i]))
		await button("manualMode")
		await button("hire")
		g.advance_clock(.06)
		await capture("craft"+str(i))
		await button("sell")
		await RenderingServer.frame_post_draw
		ui.tick+=2.2
		await capture("service"+str(i))
		await button("serve"+str(t.preference(i)))
		check(t.tips[i]==16 and t.served[i]==1,"item matches request")
		g.advance_clock(1.3)
		await RenderingServer.frame_post_draw
		await button("take")
		check(t.sold[i]==2 and town.report_all(i+3)[0]==town.PRICES[i+3]*2 and town.report_all(i)[0]==0,"unique product receipt")
		await button("mapBack")
	g.advance_clock(4.)
	await enter(n)
	await button("wallets")
	await button("profile0")
	check(ui.buttons.has("careerVisit") and bank.application(g,0)==n,"coffee application")
	await capture("resume")
	await button("careerVisit")
	check(ui.panel=="店员" and ui.candidate==0 and ui.store()==shops[0],"open application")
	await button("longShift")
	await button("hire")
	g.advance_clock(8.)
	check(bank.grade(0,3)==1 and bank.grade(0,0)==0 and shops[0].rate(0,0)==9,"promotion and raise")
	await button("mapBack")
	# A worker from the forest commutes to a shop in the sky.
	m.zone=2
	m.expand()
	check(m.put(27,Vector2(1930,1240)),"sky cafe")
	var sky=town.prepare_branch(m.plots[-1])
	sky.upgrade(0,1500,1,g.day)
	town.register(sky)
	sky.daily[0]=true
	g.friends.location.fill(0)
	check(not bank.morning(g) and sky.team.worker[0]==-1,"lift required for automatic cross-zone work")
	check(m.put(m.LIFT,Vector2(2410,1300)),"lift")
	# Even with a lift, a sealed shop must not hire a worker by teleport.
	g.commute.refresh(g)
	var blocked=g.commute.lattice(m,2)
	blocked.fill_solid_region(blocked.region,true)
	g.commute.dispatch(g,7)
	check(bank.departures.is_empty() and not bank.morning(g,false,true),"no shift without a route")
	g.commute.grids.clear()
	g.hour=6.
	g.day+=1
	g.advance_clock(1.2)
	check(g.commute.trips.size()==1 and bank.departures.size()==1,"leave before work")
	var who=g.commute.trips.keys()[0]
	var trip=g.commute.trips[who]
	check(trip.start==0 and trip.end==2 and trip.last!=null,"two legs")
	ui.tracker=who
	ui.social_step(1.)
	await capture("walking")
	g.advance_clock(trip.split+.09-trip.time)
	ui.social_step(1.)
	check(g.commute.sample(who).ride,"lift segment")
	await capture("riding")
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"save routes")
	var restored=preload("res://game/commute.gd").new()
	restored.restore(g,cfg)
	check(restored.sample(who).ride,"restore in lift")
	g.advance_clock(8.01-g.hour)
	check(sky.team.worker[0]==who and not g.commute.trips.has(who),"arrive at assigned branch")
	g.advance_clock(8.)
	check(g.commute.trips.has(who) and g.commute.trips[who].back,"leave after shift")
	g.advance_clock(1.)
	check(not g.commute.trips.has(who),"return home")
	# The housing allowance pays only the part not covered by the tenant.
	m.zone=0
	check(m.put(26,Vector2(1810,1570)),"rental")
	var flat=m.plots[-1][3][0]
	check(m.Flats.sign(m.plots,flat,0,0,80,7,0,g.day,5.),"lease")
	var before=bank.balance(0)
	check(m.Flats.rent(m.plots,g.day,bank)==80 and m.Flats.rent(m.plots,g.day,bank)==0,"pay once")
	check(bank.rent_paid[0]==mini(24,before) and bank.aid[0]+bank.rent_paid[0]==80,"housing support")
	g.household.sync(g)
	var pet=g.household.tenants[0]
	pet.goal=g.household.IDLE
	pet.data.full=80
	pet.data.energy=76
	var desk=shops[2]
	desk.hire(2,1,8,2000,g.day,true)
	# Earn enough for a chair while keeping the same billable wage rate.
	for k in 2:
		shops[0].hire(0,0,8,2000,g.day,false)
		shops[0].advance(8.,g.day)
	bank.last_day[0]=0
	var held=bank.balance(0)
	bank.shop(g,17)
	check(bank.chairs[0]==1 and held-bank.balance(0)==112 and pet.data.log[0].contains("扶手椅"),"furniture purchase and journal")
	g.commute.dispatch(g,-1)
	check(g.commute.sample(0).action=="去取货","travel for purchase")
	g.commute.advance(g,.5)
	check(g.commute.sample(0).collecting,"collect at counter")
	g.commute.advance(g,.3)
	check(g.commute.sample(0).goods==5 and bank.balance(0)==held-112,"carry home without charging twice")
	g.commute.advance(g,.2)
	check(g.save()==OK,"save private careers")
	ui.visit_item(m.plots.size()-1)
	await capture("chair")
	check(ui.stories[0].upholstery==1 and ui.stories[0].pieces[ui.Plan.CHAIR].visible,"chair appears in leased room")
	print("CAREERS TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
