extends "res://tests/land.gd"

func redraw():
	ui.queue_redraw()
	await RenderingServer.frame_post_draw

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_newcomers.cfg"
	g.coins=20000
	g.hour=10.
	var m=g.layout
	var h=g.household
	await redraw()
	await button("world")
	await button("friends")
	for i in range(9,15):
		await button("passport"+str(i))
		check(ui.passenger==i,"passport "+str(i))
	await capture("album29")
	await button("dismiss")
	await button("zone2")
	await button("friends")
	await button("passport14")
	await button("petFriend")
	check(g.friends.affection[14]==1 and g.friends.affection[4]==0,"pet the right traveller")
	await button("dismiss")
	await button("zone0")
	check(m.improve(0) and m.improve(0),"wings")
	ui.open_annex()
	await redraw()
	await button("pickApplicant")
	await capture("pick29")
	await button("cancelApplicant")
	for k in 6:
		if k==3: await button("wingPage1")
		await button("unit"+str(k))
		await button("pickApplicant")
		if k: check(not ui.buttons.has("applicant9"),"no double booking")
		await button("applicant"+str(9+k))
		check(ui.renter==9+k and not ui.applicants_open,"applicant "+str(k))
		await button("flatSign")
		check(m.plots[0][3][k][1]==9+k,"lease "+str(k))
	for k in 6:
		var who=9+k
		var p=h.tenants[who]
		var hobby=h.HOBBIES[who]
		g.hour=hobby.start+.2
		p.data.full=100.
		h.direct(p,h.IDLE,0.)
		h.choose(p,g)
		for n in 500:
			if h.settled(p) and p.elapsed>=hobby.seconds*.7: break
			h.motion(p,1./30.,g)
		check(p.data.hobby==g.day and p.goal==h.HOBBY,"activity "+str(who))
		ui.focus_suite(k)
		await redraw()
		await capture("home29_"+str(who))
	await button("showBlock")
	await capture("wing29")
	await button("mainHouse")
	await button("街区")
	await button("upgrade")
	await button("staffNow")
	await button("pickWorker13")
	check(ui.candidate==13,"ten-plus worker")
	await capture("hire29")
	await button("hire")
	check(g.town.team.worker[0]==13,"hired")
	ui.act("wallets")
	await redraw()
	await capture("wallet29")
	await button("profile13")
	check(ui.profile_id==13 and ui.panel=="职业手帐","career from wallet")
	m.zone=2
	m.expand()
	var j=m.plots.size()
	check(m.put(0,Vector2(2080,1080)),"lodge")
	g.hour=12.
	ui.open_world()
	ui.region(2)
	ui.visit_item(j)
	await redraw()
	await button("innDesk")
	await button("innTab4")
	await button("innPal14")
	check(14 in m.plots[j][3].pals,"invite the moth")
	await capture("invite29")
	print("NEWCOMERS TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
