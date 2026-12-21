extends "res://tests/world.gd"

const Save=preload("res://game/cloud_save.gd")
const Journal=preload("res://game/journey.gd")

func snapshot(tag):
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read journey")
	var raw=JSON.stringify(Save.encode(cfg))
	if OS.has_feature("editor"):
		var file=FileAccess.open("res://.tools/journey-"+tag+".json",FileAccess.WRITE)
		file.store_string(raw)
	var copy=Journal.new()
	var reserved=g.journey.plans.duplicate(true)
	for i in 3: g.journey.release(g,i)
	copy.restore(g,Save.decode(JSON.parse_string(raw)))
	for k in Journal.KEYS: check(copy.get(k)==g.journey.get(k) or k=="plans","restore "+k)
	check(copy.plans==reserved,"restore reservations")
	g.journey=copy
	return copy

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_journey.cfg"
	await RenderingServer.frame_post_draw
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		g.invite()
	g.roof.position.y=g.H*3
	g.frame(1.)
	ui.compact=false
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
	g.hour=8.
	g.day=2
	g.ties.remember(0,1,1,3)
	g.planet.mark("friend")
	g.city.open_site(g,1)
	g.trains.construct(g,0)
	var bank=g.town.money
	bank.earned.fill(80)
	g.advance_clock(.5)
	var q=g.journey.plans[0]
	check(q and q.slice(2).has(0) and q.slice(2).has(1),"friends prefer each other")
	if not q: g.get_tree().quit(1); return
	check(bank.busy(0) and bank.balance(0)==80,"unpaid line")
	var j=snapshot("queue")
	check(j.plans[0]==q and bank.busy(0),"queue recovery")
	g.trains.lines[0].frequency=0
	g.save()
	check(not j.plans[0] and not bank.busy(0),"cancel without charge")
	g.trains.lines[0].frequency=2
	g.advance_clock(.14)
	await RenderingServer.frame_post_draw
	await button("tripJournal")
	await g.capture("journey_queue")
	g.advance_clock(9.-g.hour)
	check(bank.balance(0)==74 and bank.balance(1)==74 and j.rides[0].size()==6,"board together")
	await g.capture("journey_train")
	g.advance_clock(1.42)
	check(j.rides[0][4]>=0 and j.rides[0][5]==-1 and bank.balance(0)==70,"photo before shopping")
	await g.capture("journey_photo")
	j=snapshot("photo")
	g.advance_clock(.35)
	check(bank.balance(0)==60 and bank.balance(1)==60 and j.shelves[0]==0,"purchase paid in transit")
	await g.capture("journey_shop")
	j=snapshot("bags")
	g.advance_clock(12.-g.hour)
	check(j.unread()==1 and j.shelves[0]==2 and j.shelves[1]==2 and g.ties.level(0,1)==2,"return home")
	check(g.social.posts[0].slice(2,7)==[0,0,1,1,j.cards[0][5]] and g.social.photos[0]==2,"trip feed")
	var legacy=g.social.get_script().new()
	legacy.import_album(g)
	check(legacy.posts[0].slice(2,7)==g.social.posts[0].slice(2,7),"import old album")
	check(not bank.busy(0) and bank.balance(0)==60,"no second payment")
	await g.capture("journey_home")
	await button("journalBack")
	await button("信箱")
	await button("tripMail")
	await g.capture("journey_card")
	await button("journalRead")
	check(j.unread()==0,"mail read")
	await g.capture("journey_letter")
	await button("journalHost")
	ui.journal_reveal=-8.
	await g.capture("journey_shelf")
	await button("journalBack")
	await button("close")
	j=snapshot("home")
	check(j.unread()==0 and j.cards.size()==1,"read state")
	var m=g.layout
	m.zone=0
	m.expand()
	check(m.put(m.APARTMENT,Vector2(1850,675)),"apartment")
	var n=m.plots.size()-1
	check(m.Flats.sign(m.plots,m.plots[n][3][0],0,0,80,14,0,g.day,g.hour),"resident")
	ui.open_world()
	ui.enter_room(n)
	ui.focus_suite(0)
	await g.capture("journey_room")
	await button("tripShelf0")
	check(ui.journal_owner==0 and ui.journal_tab==2,"from home")
	await button("journalBack")
	check(ui.in_apartment(),"back to room")
	g.advance_clock(24.)
	check(j.shelves[0]==2 and j.cards.size()>=2,"later trips")
	j=snapshot("later")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("JOURNEY TEST failures=",issues)
	g.get_tree().quit(issues)
