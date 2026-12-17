extends "res://tests/world.gd"
const Plan=preload("res://game/interior.gd")
func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g._process(0.)
	g.speed=0
	for k in Plan.HOME.size():
		if Plan.HOME[k]!=null: check(Plan.problem(Plan.HOME,k,Plan.HOME[k])=="","home "+str(k)+" "+Plan.problem(Plan.HOME,k,Plan.HOME[k]))
	for k in Plan.NOOK.size():
		if Plan.NOOK[k]!=null: check(Plan.problem(Plan.NOOK,k,Plan.NOOK[k])=="","nook "+str(k)+" "+Plan.problem(Plan.NOOK,k,Plan.NOOK[k]))
	await g.capture("room_before")
	await button("装修")
	await button("furnish")
	check(ui.panel==ui.EDIT,"editor")
	await g.capture("room_edit")
	var spots=ui.draft.duplicate()
	await drag(ui.buttons.item6.get_center(),ui.project(Vector2(-3.,0.)))
	check(ui.draft==spots,"overlap refused")
	await button("item7")
	await button("stash")
	await button("item10")
	await button("stash")
	await drag(ui.buttons.item1.get_center(),ui.project(Vector2(-.35,-.95)))
	await drag(ui.buttons.item5.get_center(),ui.project(Vector2(-2.56,-1.45)))
	await drag(ui.buttons.item6.get_center(),ui.project(Vector2(1.3,.97)))
	await drag(ui.buttons.item9.get_center(),ui.project(Vector2(-6.06,-2.33),3.3))
	check(ui.draft[Plan.CHAIR]!=null and ui.draft[Plan.FIRE]!=null and ui.draft[Plan.ART]!=null,"accessories")
	await button("back")
	check(ui.draft[Plan.ART]==null,"undo")
	await button("forward")
	check(ui.draft[Plan.ART]!=null,"redo")
	await g.capture("room_preview")
	await button("apply")
	check(ui.panel=="","applied")
	await g.capture("room_after")
	await button("装修")
	await button("furnish")
	await button("nook")
	await g.capture("room_nook")
	await button("apply")
	ui.toast_time=0.
	await g.capture("room_fire")
	var room=g.rooms[0]
	check(room.plan.spots==Plan.NOOK,"nook")
	var cfg=ConfigFile.new()
	room.plan.write(cfg,0)
	var loaded=Plan.new()
	loaded.restore(cfg,0)
	check(loaded.spots==Plan.NOOK,"layout save")
	cfg.set_value("rooms","0",[1,2,3])
	loaded=Plan.new()
	loaded.restore(cfg,0)
	check(loaded.spots==Plan.HOME,"bad data")
	await button("装修")
	await button("furnish")
	await button("item0")
	await button("stash")
	await button("apply")
	check(ui.panel==ui.EDIT,"cannot forget bed")
	await button("discard")
	check(room.plan.spots==Plan.NOOK and room.pieces[0].visible,"cancel")
	var pet=g.pets[0]
	for a in [3,6,2,1,4,5]:
		g.interact(0,a)
		ui.toast_time=0.
		for i in 330:
			g.advance(1./660.)
			if pet.action==a and pet.played==(["","eat","sleep","read","water","snow","pet"][a]): break
		check(pet.action==a and absf(pet.position.x-room.plan.target(a))<.01,"furniture "+str(a))
		if a==3: check(pet.seated==1.,"read in chair")
		if a==2: check(pet.rest>.8,"sleep")
		for j in 23: g.advance(1./660.)
		await g.capture("room_use"+str(a))
	print("ROOM TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
