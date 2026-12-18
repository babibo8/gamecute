extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_wings.cfg"
	g.coins=20000
	g.hour=9.
	var m=g.layout
	for level in [1,2]:
		g.floors+=1
		g.add_floor(level)
		g.roof.position.y=g.H*g.floors
		check(g.invite(),"original resident")
	g.reset_camera()
	g.frame(2.)
	await RenderingServer.frame_post_draw
	await button("upgradeMain")
	check(ui.panel=="整栋升级","upgrade shortcut when full")
	await button("exit20")
	await button("扩建")
	await button("upgradeMain")
	await capture("upgrade28")
	await button("renovate")
	await g.get_tree().create_timer(.92).timeout
	g.frame(2.)
	await capture("home28")
	check(m.home_level==1 and m.plots[0][3].size()==3,"three east rooms")
	await button("annex")
	check(ui.in_apartment(),"annex shortcut")
	await button("mainHouse")
	await button("信箱")
	check(ui.panel=="信箱","mailbox still usable")
	await button("close")
	await button("招租")
	await button("listing_0_0")
	check(ui.in_apartment() and ui.indoor==0,"rent button opens annex")
	var units=m.plots[0][3]
	for k in 3:
		await button("unit"+str(k))
		await request_visit()
		await button("flatSign")
		check(units[k][1]>=0,"east lease "+str(k))
	var east=units.duplicate(true)
	await button("upgradeFlat")
	await button("renovate")
	await g.get_tree().create_timer(.79).timeout
	check(units.size()==6 and east==units.slice(0,3),"east tenants preserved")
	await button("wingPage1")
	for k in range(3,6):
		await button("unit"+str(k))
		await request_visit()
		await button("flatSign")
		check(units[k][1]>=0,"west lease "+str(k))
	await button("flatFurnish")
	await button("garden")
	await button("apply")
	check(units[5].size()==7 and east==units.slice(0,3),"west furniture")
	await button("showBlock")
	await capture("west28")
	await button("wingPage0")
	await capture("east28")
	await button("mainHouse")
	await button("contracts")
	await button("nextBlock")
	await button("nextBlock")
	await capture("book28")
	await button("findSuite5")
	check(ui.level_index==5 and ui.suite_base==3 and not ui.overview,"open from rent roll")
	await button("mainHouse")
	ui.begin_watch(units[5][1])
	check(ui.in_apartment() and ui.indoor==0 and ui.level_index==5 and not ui.overview,"follow a tenant to the west wing")
	ui.end_watch()
	check(m.Flats.available(m.plots).size()==g.friends.COUNT-6 and g.household.tenants.size()==6,"unique residents")
	check(g.estate.occupancy(g,0)==9 and g.income()==1020,"nine active leases")
	g.day+=1
	g.hour=6.
	var before=g.coins
	g.dawn()
	g.dawn()
	check(g.coins-before==1020+9*62-16,"nine rents paid once")
	check(g.save()==OK,"save full main apartment")
	var file=ConfigFile.new()
	file.load(g.save_path)
	var cloud=preload("res://game/cloud_save.gd")
	var copy=cloud.decode(JSON.parse_string(JSON.stringify(cloud.encode(file))))
	var card=preload("res://game/postcard.gd")
	var visit=card.decode(card.encode(g))
	check(visit and visit.get_value("world","plots")[0][3]==units.map(func(r):return m.Flats.display(r)),"guest redaction")
	var restored=ui.Layout.new()
	restored.restore(copy)
	check(restored.plots[0][3]==units and restored.home_level==2,"cloud restores wings")
	m.expand()
	var j=m.plots.size()
	check(m.put(26,Vector2(1850,980)),"branch")
	ui.open_world()
	ui.visit_item(j)
	await RenderingServer.frame_post_draw
	for k in 2: await button("flatRaise")
	for k in 2:
		await button("upgradeFlat")
		await button("renovate")
	await button("wingPage2")
	await button("unit8")
	await request_visit()
	await button("flatSign")
	check(m.plots[j][3].size()==9 and m.plots[j][3][8][1]>=0,"ninth branch room")
	await button("showBlock")
	await capture("branch28")
	var old=ConfigFile.new()
	m.write(old)
	var plots=old.get_value("world","plots")
	plots[0].pop_back()
	plots[j][3].resize(3)
	restored.restore(old)
	check(restored.plots[0][3].size()==6 and restored.plots[j][3].size()==9,"legacy grades get free rooms")
	restored.write(old)
	restored.restore(old)
	check(restored.plots[0][3].size()==6 and restored.plots[j][3].size()==9,"migrate once")
	print("WINGS TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
