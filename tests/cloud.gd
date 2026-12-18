extends "res://tests/world.gd"

var net
var other

func snap(tag):
	ui.toast_time=0.
	await g.capture("cloud_"+tag)

func wait_ui():
	while ui.waiting: await g.get_tree().process_frame
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw

func next(n,id):
	Engine.set_meta("cloud_phase",n)
	Engine.set_meta("cloud_errors",issues)
	mouse(ui.buttons[id].get_center(),true)

func run(home):
	g=home
	ui=g.ui
	net=g.net
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g._process(0.)
	var phase=Engine.get_meta("cloud_phase",0)
	issues=Engine.get_meta("cloud_errors",0)
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("cloud phase ",phase," online=",g.online," visitor=",g.visiting)
	if phase==0:
		check(not g.online,"local mode")
		await button("planet")
		await button("tab4")
		await button("authMode")
		await snap("register")
		ui.account.text="maple"
		ui.password.text="tiny"
		await button("sign")
		await wait_ui()
		check(ui.prompt!="" and ui.password.text=="","reject short password")
		ui.password.text="Test-password-only"
		next(1,"sign")
		return
	if phase==1:
		check(g.online and net.username=="maple" and g.planet.xp()==0,"own new account")
		check(await net.flush(),"initial sync "+net.problem)
		other=preload("res://game/star_net.gd").new()
		g.get_tree().root.add_child.call_deferred(other)
		await g.get_tree().process_frame
		g.get_tree().set_meta("other_client",other)
		var root=g.galaxy.root
		check(await other.authenticate("register","mika","Second-test-only",root)=="","second client")
		other.state=net.state.duplicate(true)
		other.state.planet.name="牛奶星"
		other.state.home.coins=885
		other.state.home.themes=[2,1,0]
		other.state.planet.totals.care=1
		other.state.world.grades=[[0,2]]
		var main=other.state.world.plots[0]
		for n in 2: g.layout.Flats.add_wing(main)
		main[3][5]=[2,12,150,3,3,1]
		other.stamp=Crypto.new().generate_random_bytes(16).hex_encode()
		other.dirty=true
		check(await other.flush(),"other sync "+other.problem)
		g.planet.name="枫糖星"
		g.layout.expand()
		var inn_id=g.layout.plots.size()
		check(g.layout.put(0,Vector2(2340,630)),"resort plot")
		g.hour=17.
		check(g.layout.Hotel.upgrade(g,inn_id)=="" and g.layout.Hotel.book(g,inn_id,1,"莓果星")=="","cloud group")
		var hotel=g.layout.plots[inn_id][3]
		hotel.skin=3
		hotel.rides=[0,1]
		hotel.tickets=[[g.day,24,16]]
		hotel.styles=[1,3]
		hotel.menu=5
		hotel.prices=[9,16,13,0,12,18]
		hotel.interiors={"201":[1,0,0,95,[[2,172,560,202,0]]]}
		check(g.layout.put(1,Vector2(2050,1170)) and g.layout.put(0,Vector2(2550,1170)),"expanded build")
		g.layout.plots[-1].append(1)
		check(g.layout.put(26,Vector2(1700,1170)),"build rental")
		check(g.layout.Flats.sign(g.layout.plots,g.layout.plots[-1][3][0],0,2,80,7,0,g.day,g.hour),"sign rental")
		check(g.layout.Flats.furnish(g.layout.plots[-1][3][0],ui.Plan.NOOK),"custom rental")
		g.floors+=1
		g.add_floor(1)
		g.roof.position.y=g.H*2
		g.invite()
		g.household.sync(g)
		g.household.state(2).log.append("今天认识了新邻居")
		g.coins=1134
		g.town.upgrade(0,1000,2,1)
		g.town.hire(0,0,4,1000,1)
		var branch=g.town.prepare_branch(g.layout.plots[-3])
		branch.upgrade(0,1000,2,1)
		g.town.register(branch)
		branch.daily[0]=true
		check(g.layout.put(27,Vector2(1740,750)),"cloud cafe")
		var cafe=g.town.prepare_branch(g.layout.plots[-1])
		cafe.upgrade(0,1000,g.tenants)
		g.town.register(cafe)
		var cafe_plot=g.layout.plots.pop_back()
		g.layout.plots.insert(g.layout.plots.size()-3,cafe_plot)
		g.town.money.training[3][3]=12.25
		var village=g.town.money.village
		village.plant(g,1,2)
		village.sign(cafe,0,5)
		village.site(cafe,0).decor=[[1,166,635]]
		village.site(cafe,0).price=2
		check(g.commute.route(g,2,[cafe.branch_id,0],false,.3),"travelling tenant")
		branch.restock(0,4,1000,1)
		branch.hire(0,1,8,1000,1,false)
		branch.start(0)
		branch.serve(0,0)
		branch.serve(0,1)
		branch.collect(0,1)
		g.ties.remember(1,2,1,0)
		g.friends.pet(1,1)
		check(g.layout.improve(0),"upgrade main")
		g.estate.investment=420
		var wing=g.layout.plots[0][3]
		check(g.layout.Flats.sign(g.layout.plots,wing[2],2,14,150,3,0,g.day,17.),"sign in the east wing")
		check(g.board.publish(g,0,1,110,7,2),"post rental to cloud")
		g.household.sync(g)
		g.layout.zone=2
		check(g.nature.discover(g,0) and g.nature.adopt(g,0,14) and g.nature.tend(g,0),"raise a cub")
		g.layout.zone=0
		g.floors+=1
		g.add_floor(2)
		g.roof.position.y=g.H*3
		g.invite()
		g.beacon.shared=true
		g.beacon.shade=1
		g.beacon.stars=5
		g.beacon.welcome(2)
		g.beacon.light(g)
		g.railway.begin(g)
		g.railway.find_item(g,2)
		Engine.set_meta("rail_draw",g.railway.incidents.duplicate())
		g.save()
		check(await net.flush(),"upload "+net.problem)
		await button("planet")
		await button("tab4")
		await button("push")
		await wait_ui()
		await snap("account")
		await button("tab2")
		await wait_ui()
		check(ui.rows.size()==2 and ui.placement==1,"board")
		await snap("board")
		await button("link_request_1")
		await wait_ui()
		check(ui.rows[1].relation=="sent","request sent")
		var res=await other.call_api("accept",{"name":"maple"})
		check(not res.has("error"),"other accepted")
		res=await other.call_api("visit",{"name":"maple"})
		check(not res.view.has("ecology") and not res.view.has("lettings"),"private family and applications")
		check(not res.view.has("railway") and not res.view.has("beacon"),"private story")
		var guest=ui.Postcard.validate(res.view)
		var shared=g.layout.plots.slice(0,-1,1,true)
		shared[0][3]=shared[0][3].map(func(r):return g.layout.Flats.display(r))
		shared[-4][3]=g.layout.Hotel.preview(1)
		shared[-4][3].skin=3
		shared[-4][3].styles=[3]
		check(guest and guest.get_value("world","plots").slice(0,-1)==shared and guest.get_value("world","plots")[-1][3]==[[0,2,g.layout.plots[-1][3][0][6]]] and guest.get_value("world","sides")==[2,1,1],"expanded friend")
		check(res.view.floors.size()==3 and not res.view.has("coins") and not res.view.has("leases") and not res.view.has("household"),"guest view")
		await button("tab3")
		await wait_ui()
		check(ui.rows.size()==1 and ui.rows[0].relation=="friend","friends")
		await snap("friends")
		Engine.set_meta("before_rev",net.revision)
		next(2,"link_visit_0")
		return
	other=g.get_tree().get_meta("other_client")
	if phase==2:
		check(g.visiting and g.visiting_friend and g.planet.name=="牛奶星" and g.coins!=885,"visit private")
		await snap("visit")
		await button("tourAnnex")
		await button("wingPage1")
		await button("unit5")
		check(ui.in_apartment() and ui.level_index==5 and ui.renter==12,"tour of the west wing")
		check(not ui.buttons.has("flatFurnish") and not ui.buttons.has("flatSign") and not ui.buttons.has("upgradeFlat"),"no management tools on a tour")
		await snap("tour_west")
		await button("viewZone2")
		g.save()
		check(net.revision==Engine.get_meta("before_rev"),"visit read only")
		next(3,"returnHome")
		return
	if phase==3:
		check(not g.visiting and g.online and g.coins==1134 and g.tenants==3,"return")
		check(g.town.team.worker[0]==0 and g.ties.level(1,2)==1,"typed keys and timers")
		await button("planet")
		await button("tab4")
		next(4,"leave")
		return
	if phase==4:
		check(not g.online and g.planet.name=="雪松星" and g.floors==1,"local intact")
		await button("planet")
		await button("tab4")
		ui.account.text="maple"
		ui.password.text="Test-password-only"
		next(5,"sign")
		return
	check(g.layout.home_level==1 and g.layout.plots[0][3][2].slice(0,5)==[2,14,150,3,3],"main wing restored")
	check(g.layout.sides==[2,1,1] and g.layout.plots[-2]==[0,0,Vector2(2550,1170),1] and g.layout.plots[-1][3][0].slice(0,6)==[0,2,80,7,7,2] and g.layout.Flats.furniture(g.layout.plots[-1][3][0])[0].is_equal_approx(ui.Plan.NOOK[0]),"cloud land reload")
	check(g.railway.clues==4 and g.railway.incidents==Engine.get_meta("rail_draw"),"cloud story reload")
	check(g.board.notices.size()==1 and g.board.find_room(g.layout.plots[0][3][1]).region==2,"cloud listings")
	check(g.nature.care[0]==1 and g.nature.guardian[0]==14 and not g.nature.tend(g,0),"cloud cub progress")
	check(g.household.state(2).log.has("今天认识了新邻居"),"daily life round trip")
	check(g.online and g.planet.name=="枫糖星" and g.tenants==3 and g.coins==1134, "login from server")
	check(g.layout.home_level==1 and g.estate.investment==420,"cloud property")
	check(g.town.outlet(g.layout.plots[-4]).category==3 and g.town.money.training[3][3]==12.25 and g.commute.trips.has(2),"occupation, cafe and route")
	var loaded=g.town.money.village
	check(loaded.guest_room(g)==g.layout.plots.size()-5 and g.layout.plots[-5][3].guests.size()==2 and loaded.guest.origin=="莓果星" and loaded.guest.room==201 and loaded.guest.day==g.day,"cloud hotel recovery")
	var resort=g.layout.plots[-5][3]
	check(resort.rides==[0,1] and resort.tickets==[[g.day,24,16]] and resort.skin==3 and resort.styles==[1,3] and resort.menu==5 and resort.prices[0]==9 and resort.interiors["201"][4]==[[2,172,560,202,0]],"cloud hotel decor and menu")
	var local=loaded.site(g.town.outlet(g.layout.plots[-4]),0)
	check(loaded.contact=="牛奶星" and loaded.fields[1][0]==2 and local.decor==[[1,166,635]] and local.contract==5 and local.price==2,"friend travel, farm and shop cloud round trip")
	var restored=g.town.outlet(g.layout.plots[-3])
	check(restored and restored.daily[0] and restored.team.worker[0]==1 and restored.team.hours[0]==8. and restored.sold[0]==2 and restored.prepaid[0]==2 and restored.team.report(0,1)[3]==56 and g.town.money.balance(1)==56,"cloud branch, wallet and books")
	check(g.town.team.worker[0]==0 and g.town.team.hours[0]==4. and g.ties.level(1,2)==1,"payroll and friends")
	var second=preload("res://game/star_net.gd").new()
	g.add_child(second)
	check(await second.authenticate("login","maple","Test-password-only",g.galaxy.root)=="","same user")
	g.coins+=5
	g.save()
	check(await net.flush(),"advance revision")
	second.dirty=true
	second.stamp=Crypto.new().generate_random_bytes(16).hex_encode()
	check(not await second.flush() and second.problem=="conflict" and second.frozen,"CAS rejected")
	# A close before the HTTP response must leave an account-specific journal.
	var dir=g.galaxy.root.path_join("restart")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var restarted=preload("res://game/star_net.gd").new()
	g.add_child(restarted)
	check(await restarted.authenticate("login","maple","Test-password-only",dir)=="","login with fresh device")
	restarted.set_process(false)
	var cfg=restarted.State.decode(restarted.state)
	cfg.set_value("home","coins",1165)
	check(restarted.store_game(cfg)==OK and FileAccess.file_exists(restarted.cache),"persist unsynced")
	restarted.reset()
	check(await restarted.authenticate("login","maple","Test-password-only",dir)=="" and restarted.dirty and restarted.state.home.coins==1165,"offline resume")
	check(await restarted.flush() and not FileAccess.file_exists(restarted.cache),"clear after sync")
	print("CLOUD TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
