extends "res://tests/world.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		g.roof.position.y=g.floors*g.H
		g.invite()
	g.frame(1.)
	g.hour=17.9
	g.speed=0
	for i in [0,2]:
		var room=g.rooms[i]
		room.plan.spots=room.Plan.NOOK.duplicate()
		room.arrange(room.plan.spots)
	g.switch_lamp(1)
	for actor in g.pets:
		actor.affection=0.
		actor.direct(0,.15)
		actor.needs=Vector3(65,70,71)
		actor.clock=19.
	var first=g.pets[0]
	g._process(1.)
	check(first.goal==0 and first.journal.entries.is_empty(),"pause")
	var saw_night=false
	var saw_early=false
	var saw_visit=false
	var warmed=false
	var read=false
	var breakfast=[false,false,false]
	var sleeping=[false,false,false]
	var seen=[{},{},{}]
	for tick in 1250:
		g.advance(.02)
		g._process(0.)
		for pet in g.pets:
			seen[pet.idx][pet.action]=true
			if pet.journal.done.get("早餐")==2: breakfast[pet.idx]=true
			if pet.seated==1.: read=true
		if first.action==6 and first.phase>.68 and not warmed:
			warmed=true
			ui.toast_time=0.
			await g.capture("habits_fire")
		if g.visit and g.visit.elapsed>2. and not saw_visit:
			saw_visit=true
			check(absf(g.visit.host.position.x-g.rooms[g.visit.host.idx].plan.together()+1.43)<.05,"visit moved")
			ui.toast_time=0.
			await g.capture("habits_visit")
		if g.day==2 and g.hour>=1. and g.hour<4.:
			for pet in g.pets:
				if pet.action==2: sleeping[pet.idx]=true
			if not saw_night and sleeping.all(func(x):return x):
				saw_night=true
				check(not g.rooms[0].lit and not g.rooms[2].lit,"auto dark")
				ui.toast_time=0.
				await g.capture("habits_sleep")
		if g.day==2 and g.hour>=7. and g.hour<7.5 and first.action!=2 and g.pets[2].action==2:
			saw_early=true
		if tick%200==0: await g.get_tree().process_frame
	print("activities ",seen," breakfast ",breakfast," sleep ",sleeping)
	check(warmed and read,"autonomous furniture")
	check(saw_visit and saw_night and saw_early,"independent schedules and visit")
	check(breakfast.all(func(x):return x),"morning meals")
	check(g.rooms[0].lit and not g.rooms[1].lit,"manual lights preserved")
	var cfg=ConfigFile.new()
	first.journal.write(cfg,0)
	var restored=first.journal.get_script().new()
	restored.restore(cfg,0)
	check(restored.entries==first.journal.entries and restored.entries.size()==12 and restored.done==first.journal.done,"diary round trip")
	ui.toast_time=0.
	await g.capture("habits_day")
	await button("租客")
	await button("diary0")
	check(ui.panel=="生活手帐","open diary")
	await g.capture("habits_journal")
	await button("journalPage")
	check(ui.page==1,"older entries")
	await button("follow")
	check(g.follow==0,"follow")
	ui.panel=""
	g.reset_camera()
	g.frame(1.)
	g.hour=10.
	g.call_home()
	if g.visit:
		g.visit.finish()
		g.visit=null
	for actor in g.pets:
		actor.direct(0,6.)
		actor.needs=Vector3(80,80,80)
		actor.rest=0.
		actor.affection=0.
		actor.position.x=1.1
	var t=g.town
	t.upgrade(0,2000,3,g.day)
	t.hire(0,0,4,1000,g.day)
	t.stock[0]=1
	t.start(0)
	var before=g.coins
	var zone=g.layout.plots[1][1]
	g.layout.plots[1][1]=1
	g.errands(0.)
	check(g.outing==null,"no trip without elevator")
	g.layout.plots[1][1]=zone
	for step in 100: g.advance(.002)
	check(g.outing!=null and g.outing.inside and not g.outing.actor.visible,"leave home")
	if g.outing:
		var buyer=g.outing.actor
		ui.toast_time=0.
		await g.capture("habits_out")
		await button("findTenant")
		check(ui.panel=="店内" and ui.shopper(0)==buyer.idx,"shop visit")
		await g.capture("habits_counter")
		for n in 190: g.advance(.002)
		check(g.outing==null and buyer.visible and buyer.journal.done.get("逛店")==g.day,"return with purchase")
		check(t.sold[0]==1 and g.coins==before+34,"single receipt")
		check(not g.Outing.open(g,2),"closed store")
	print("ROUTINE TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
