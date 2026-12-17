extends "res://tests/land.gd"

func pass_seconds(seconds):
	for j in ceili(seconds*30.):
		var dt=minf(1./30.,seconds-j/30.)
		g.hour+=dt/22.
		g.household.advance(g,dt/22.)

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_household.cfg"
	g.hour=8.2
	var h=g.household
	var m=g.layout
	var n=m.plots.size()
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await button("world")
	await button("expandLand")
	await tap(ui.navigator.end-Vector2(20,14))
	check(m.put(26,Vector2(2160,1260)),"build")
	var units=m.plots[-1][3]
	for i in 3:
		if i>0: units.append(m.Flats.empty(i))
		check(m.Flats.sign(m.plots,units[i],i,[0,3,7][i],ui.Lease.BASE[i],14,0,g.day,g.hour),"tenant")
	await enter(n)
	var a=h.tenants[0]
	var b=h.tenants[3]
	var owl=h.tenants[7]
	check(a.goal==h.SIP and owl.goal==h.NAP,"different routines")
	pass_seconds(3.1)
	await capture("morning")
	await button("unit0")
	await capture("cocoa")
	pass_seconds(1.2)
	check(a.data.full>90. and a.data.log.size()>0,"meal")
	await button("flatDiary")
	await capture("diary")
	await button("closeDiary")
	await button("flatInvite")
	check(h.meetings.size()==1 and a.busy and b.busy,"invitation")
	pass_seconds(2.6)
	await button("showBlock")
	await capture("door")
	var frames=0
	while h.meetings and h.meetings[0].stage<2 and frames<32:
		pass_seconds(.5)
		frames+=1
	check(b.floor==0 and a.floor==0 and h.meetings.size()==1,"reached neighbour")
	if h.meetings:
		pass_seconds(3.7)
		await button("unit0")
		await capture("guests")
		pass_seconds(4.8)
		await capture("reading")
		pass_seconds(12.)
	check(h.meetings.is_empty() and b.floor==1 and not a.busy,"returned")
	check(g.ties.level(0,3)==1,"friendship")
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"save")
	var h2=preload("res://game/household.gd").new()
	h2.restore(cfg)
	check(h2.state(3).visited==1 and h2.state(3).log==b.data.log,"diary")
	g.hour=14.2
	pass_seconds(20.)
	check(g.ties.level(0,3)==1,"one reward")
	g.day=2
	g.hour=14.2
	pass_seconds(22.)
	check(a.data.visited==2,"automatic visit")
	g.hour=22.9
	pass_seconds(18.)
	await button("showBlock")
	await capture("night")
	await button("unit0")
	await capture("nap")
	check(a.goal==h.NAP and a.seat==1. and not ui.suite.lit,"bedtime")
	var prev=a.data.energy
	pass_seconds(12.)
	check(a.data.energy>=prev,"sleep recovery")
	await button("flatFurnish")
	await button("nook")
	await button("apply")
	pass_seconds(10.)
	check(absf(a.x-ui.Plan.NOOK[0].x)<.01,"bed relocation")
	g.town.team.worker[1]=3
	h.sync(g)
	check(b.away and not h.invite(3,g),"shift")
	await button("mapBack")
	print("HOUSEHOLD TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
