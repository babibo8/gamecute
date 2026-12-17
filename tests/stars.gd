extends "res://tests/world.gd"

func snap(tag):
	ui.toast_time=0.
	await g.capture("star_"+tag)

func stage(n):
	Engine.set_meta("progress_stage",n)
	Engine.set_meta("progress_errors",issues)

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g._process(0.)
	var p=g.planet
	var s=Engine.get_meta("progress_stage",0)
	issues=Engine.get_meta("progress_errors",0)
	await snap("home"+str(s))
	if s==0:
		check(p.level()==1 and p.xp()==0 and p.daily.size()==3,"start")
		await button("planet")
		await snap("begin")
		await drag(Vector2(312,335),Vector2(441,355))
		check(absf(ui.globe.spin)>1.,"rotate")
		await button("paint4")
		check(p.skin==0,"locked paint")
		await button("task0")
		check(ui.panel=="","jump")
		await tap(g.screen(g.pets[0],1.1))
		var base=p.xp()
		check(base==25,"first pat")
		g.interact(0,0)
		check(base==p.xp(),"repeated pat")
		await button("planet")
		await button("claim0")
		ui.star_action("claim0")
		check(g.coins==1260,"one payment")
		await button("starClose")
		g.floors+=1
		g.add_floor(1)
		g.roof.position.y=g.H*2
		g.invite()
		g.town.ready[0]=true
		ui.mail=0
		ui.act("letterAction")
		ui.act("close")
		g.frame(1.)
		await snap("upgrade")
		await button("planet")
		await snap("daily")
		await button("paint1")
		check(p.skin==1,"unlocked paint")
		await button("tab1")
		await button("badge0")
		check(p.title()=="心愿邮差","title")
		await snap("badges")
		await button("rename")
		ui.name_box.text="小熊星"
		await button("submit")
		await button("tab2")
		await button("create")
		ui.name_box.text="小熊星"
		await button("submit")
		check(ui.form=="create" and ui.alert!="","duplicate")
		ui.name_box.text="月桂星"
		ui.name_box.text_changed.emit(ui.name_box.text)
		await snap("new")
		Engine.set_meta("xp0",p.xp())
		var card=ui.Postcard.encode(g)
		check(not card.is_empty(),"card encode")
		Engine.set_meta("test_invite",card)
		Engine.set_meta("rank0",p.level())
		stage(1)
		ui.star_action("submit")
		return
	if s==1:
		check(g.galaxy.active==1 and p.name=="月桂星" and p.xp()==0,"fresh planet")
		check(g.tenants==1 and g.floors==1 and g.coins==1250,"fresh apartment")
		g.friends.pet(1,1)
		p.mark("travel")
		g.save()
		await button("planet")
		await button("tab2")
		check(g.galaxy.rows.size()==2 and g.galaxy.rows[0][0]==0,"ranking")
		await snap("ranks")
		Engine.set_meta("before_tour",FileAccess.get_md5(g.galaxy.path(0)))
		stage(2)
		ui.star_action("tour0")
		return
	if s==2:
		check(g.visiting and p.name=="小熊星" and g.galaxy.active==1,"visit guest")
		await snap("visit")
		for j in 3:
			await button("viewZone"+str(j+1))
			check(g.layout.zone==j and not ui.buttons.has("design"),"read-only area")
			if j==0: await snap("forest")
		g.save()
		check(FileAccess.get_md5(g.galaxy.path(0))==Engine.get_meta("before_tour"),"unaltered visit")
		stage(3)
		mouse(ui.buttons.returnHome.get_center(),true)
		return
	if s==3:
		check(not g.visiting and g.galaxy.active==1 and p.name=="月桂星","visitor back")
		await button("planet")
		await button("tab2")
		await button("tab3")
		await snap("share")
		await button("invite")
		ui.name_box.text="STAR1-broken"
		await button("submit")
		check(ui.alert!="" and not ui.switching,"bad code")
		ui.name_box.text=Engine.get_meta("test_invite")
		Engine.set_meta("before_trip",FileAccess.get_md5(g.galaxy.path(1)))
		stage(4)
		ui.star_action("submit")
		if not ui.switching:
			printerr("FAIL postcard ",ui.alert)
			g.get_tree().quit(1)
		return
	if s==4:
		check(g.visiting and g.postcard_rank==Engine.get_meta("rank0") and p.name=="小熊星","postcard destination")
		check(g.floors==2 and g.tenants==2 and g.coins==1250 and g.town.bond[0]==0,"no finances")
		await snap("guest")
		await button("viewZone2")
		check(g.layout.zone==1,"postcard sea")
		g.save()
		check(FileAccess.get_md5(g.galaxy.path(1))==Engine.get_meta("before_trip"),"postcard preserves host")
		stage(5)
		mouse(ui.buttons.returnHome.get_center(),true)
		return
	if s==5:
		check(not g.visiting and p.name=="月桂星","return from postcard")
		await button("planet")
		await button("tab2")
		check(g.galaxy.rows.size()==2,"no imported slot")
		await button("tab3")
		stage(6)
		ui.star_action("example")
		return
	if s==6:
		check(g.visiting and p.name=="松饼星" and g.floors==3 and g.tenants==3,"example")
		await snap("sample")
		for z in 3:
			check(g.layout.station(z)>=0 and g.layout.plots[z+1][1]==z,"lift and shop in each territory")
			await button("viewZone"+str(z+1))
			await snap("sample"+str(z))
		stage(7)
		mouse(ui.buttons.returnHome.get_center(),true)
		return
	if s==7:
		await button("planet")
		await button("tab2")
		stage(8)
		ui.star_action("choose0")
		return
	check(g.galaxy.active==0 and p.name=="小熊星" and g.tenants==2 and g.coins==1350,"restore first")
	check(p.xp()==Engine.get_meta("xp0") and p.skin==1 and p.title()=="心愿邮差","growth persisted")
	check(p.collect(0)==0,"claimed before restart")
	g.advance_clock(6.)
	check(g.day==2 and p.finished.is_empty() and p.claimed.is_empty() and p.collect(1)==0,"reset at midnight")
	await button("planet")
	await snap("pink")
	await button("starClose")
	g.floors+=1
	g.add_floor(2)
	g.invite()
	g.town.level=[1,1,1]
	g.save()
	await snap("larger")
	await button("planet")
	await snap("full")
	print("PLANET TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
