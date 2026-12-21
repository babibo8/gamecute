extends "res://tests/world.gd"

const Save=preload("res://game/cloud_save.gd")
const Social=preload("res://game/circle.gd")

func snapshot(tag):
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read")
	var raw=JSON.stringify(Save.encode(cfg))
	if OS.has_feature("editor"):
		var file=FileAccess.open("res://.tools/circle-"+tag+".json",FileAccess.WRITE)
		file.store_string(raw)
	var copy=Social.new()
	copy.restore(g,Save.decode(JSON.parse_string(raw)))
	for k in Social.KEYS: check(copy.get(k)==g.social.get(k),"restore "+k)
	g.social=copy
	return copy

func scene(tag,age=0.):
	ui.moment_started=ui.tick-age
	await g.capture("social_"+tag)

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_circle.cfg"
	await RenderingServer.frame_post_draw
	await scene("start")
	await button("moments")
	await button("momentTab1")
	await scene("pair")
	await button("momentMeet")
	var s=g.social
	check(s.posts.size()==1 and s.visits[0]==1 and s.given[1]==1 and s.keeps[0]==2,"first supper")
	check(not s.supper(g,0,1),"repeat supper")
	await scene("kitchen",4.)
	await button("momentHeart")
	await button("momentSay")
	await button("comment2")
	await button("momentTab2")
	await button("confetti")
	check(s.rsvp(1)==1,"birthday invitation")
	await scene("invite")
	await button("momentBack")
	s=snapshot("invite")
	g.advance_clock(20.-g.hour)
	check(s.parties[0]==1 and s.posts[0][2]==Social.PARTY and s.letters.size()==1,"party and thank you")
	check(s.posts.back()[8]>=0 and s.posts.back().slice(9)==[1,2],"reactions")
	await RenderingServer.frame_post_draw
	await button("moments")
	await scene("party",3.68)
	await button("momentTab4")
	await button("momentRead")
	check(s.pending(1)==0,"read thank you")
	await button("momentBack")
	g.advance_clock(13.)
	await RenderingServer.frame_post_draw
	await button("moments")
	await button("momentTab4")
	await scene("letter")
	var cash=g.coins
	await button("momentHelp")
	check(g.coins==cash-12 and not s.help(g,s.letters[0]),"single payment")
	await button("momentBack")
	s=snapshot("help")
	check(s.supper(g,0,1),"second day")
	g.advance_clock(24.)
	check(s.pending(3)==1 and s.milestones[0]>=1,"next day thanks and goal")
	check(s.supper(g,0,1),"third day")
	await RenderingServer.frame_post_draw
	await button("moments")
	await button("momentTab3")
	await scene("wish")
	await button("momentTab1")
	await button("momentLove")
	check(not g.ties.couple(0,1),"do not skip courtship")
	await button("momentBack")
	var days=g.daily.required(0,1)
	for k in range(3,days):
		g.advance_clock(24.)
		check(s.supper(g,0,1),"courtship supper")
	await RenderingServer.frame_post_draw
	await button("moments")
	await button("momentTab1")
	await button("momentLove")
	await button("momentDate")
	check(g.ties.couple(0,1) and not s.date(g,0,1),"first date")
	await button("momentBack")
	s=snapshot("date")
	g.advance_clock(35.)
	check(not s.stories[0][5],"two dates are not enough")
	g.advance_clock(24.*(days-2))
	check(s.stories[0][5]==2*days-1 and s.posts[0][2]==Social.PROPOSAL,"automatic engagement")
	await RenderingServer.frame_post_draw
	await button("moments")
	await scene("proposal",6.64)
	await button("momentPair")
	await button("momentMove")
	check(s.mate(0)==-1,"no free lease")
	var m=g.layout
	m.zone=0
	m.expand()
	check(m.put(m.APARTMENT,Vector2(1850,675)),"apartment")
	var n=m.plots.size()-1
	var units=m.plots[n][3]
	check(m.Flats.sign(m.plots,units[0],0,0,80,14,0,g.day,g.hour),"resident")
	g.household.sync(g)
	await button("momentMove")
	check(s.mate(0)==1 and g.household.tenants.has(1) and m.Flats.rent(m.plots)==80,"one rent")
	await button("momentBack")
	s=snapshot("shared")
	ui.open_world()
	ui.enter_room(n)
	ui.focus_suite(0)
	g.household.advance(g,.25)
	await scene("shared")
	check(absf(g.household.tenants[0].target-g.household.tenants[1].target)>2.4,"room spacing")
	units[0]=m.Flats.empty(0)
	g.household.sync(g)
	check(s.mate(0)==-1 and not g.household.tenants.has(1),"checkout")
	g.ties.bonds.clear()
	s.reconcile(g)
	check(not s.stories,"separation")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("CIRCLE TEST failures=",issues)
	g.get_tree().quit(issues)
