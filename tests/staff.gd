extends "res://tests/world.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	if g.run_args.has("--crafts") or g.run_args.has("--sample"):
		await RenderingServer.frame_post_draw
		await studio()
		print("CRAFT TEST failures=",issues)
		g.get_tree().quit(issues)
		return
	if g.run_args.has("--hands"):
		await RenderingServer.frame_post_draw
		await check_cast([0,3,6])
		print("CONTACT TEST failures=",issues)
		g.get_tree().quit(issues)
		return
	var t=g.town
	var team=t.team
	await RenderingServer.frame_post_draw
	await button("街区")
	await button("upgrade")
	await button("staffNow")
	await button("pickWorker3")
	await button("longShift")
	await shot("jobs")
	await button("pickWorker0")
	await button("shortShift")
	await button("hire")
	check(team.worker[0]==0 and g.coins==1250-160-32,"wage debited")
	check(ui.panel=="店内","store")
	g.advance_clock(.4)
	await RenderingServer.frame_post_draw
	ui.tick+=2.0
	await shot("clerk")
	check(t.batch[0]==1,"automatic preparation")
	await button("serve"+str(t.preference(0)))
	g.advance_clock(.2)
	check(g.coins==1250-160-32+50 and t.batch[0]==0,"tips settled")
	await button("staff")
	await shot("duty")
	await button("manualMode")
	await button("staffDone")
	await button("mapBack")
	check(not ui.friend_boxes.has(0) and not 0 in ui.local_group(),"no walker while at work")
	await button("friends")
	await button("passport0")
	await shot("working")
	await button("findStaff")
	check(ui.panel=="店内" and ui.district==0,"visit worker")
	await button("staff")
	await button("autoMode")
	await button("staffBack")
	g.save_path="user://test-shift.cfg"
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"load")
	var copy=g.Town.new()
	copy.restore(cfg)
	check(copy.team.worker==team.worker and copy.team.auto_sell==team.auto_sell,"shift survives reload")
	check(copy.team.totals==team.totals and copy.team.days==team.days,"books survive reload")
	g.hour=22.
	g.advance_clock(3.6)
	check(g.day==2 and team.worker[0]==-1 and t.batch[0]==0,"end across midnight")
	check(team.report(0,1)[team.PAY]==32 and team.report(0,2)[team.PAY]==0,"wage once")
	var net=team.profit(team.report(0))-160
	check(g.coins==1250+net,"cash reconciliation")
	await button("books")
	await shot("results")
	await button("today")
	await button("earlier")
	check(ui.offset_days==1,"day selection")
	await button("reportShop0")
	await shot("daybook")
	await button("staffBack")
	await button("staffNow")
	await button("pickWorker4")
	await button("hire")
	check(team.worker[0]==4,"second shift")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	await check_cast()
	print("STAFF TEST failures=",issues)
	g.get_tree().quit(issues)


# Compare working poses against the three counter heights at the same
# point of the serving motion. The player's saved town is never used.
func check_cast(actors=range(preload("res://game/travellers.gd").COUNT)):
	ui.set_process(false)
	ui.toast_time=0.
	ui.cheer_until=0.
	ui.panel="店内"
	for actor in actors:
		for clip in ui.Crew.COUNTS:
			for k in ui.Crew.COUNTS[clip]:
				var frame=ui.Crew.frame(actor,clip,k)
				var size=384 if clip in ["lantern","soak","sit","link","taste","cuddle","roll","tuck","checkin"] else 352
				check(frame and frame.get_width()==size and frame.get_height()==size,"frame %d/%s/%d"%[actor,clip,k])
		var store=actor%3
		g.town=g.Town.new()
		g.town.upgrade(store,1000,3)
		g.town.hire(store,actor,4,1000,1)
		g.town.advance(.4)
		ui.district=store
		ui.tick=(3.25*20.+.84)/ui.Crew.TEMPO[actor]
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		var snapshot=g.get_viewport().get_texture().get_image()
		check(snapshot.save_png("res://.tools/counter_%d.png"%actor)==OK,"save counter")
		await check_counter(actor,store)
		if g.run_args.has("--record"): await record_counter(actor,store)

func check_counter(actor,store):
	var base=ui.tick
	var last=Vector2.ZERO
	for index in ui.Crew.COUNTS.work:
		ui.tick=(3.25*20.+index*1.68/(ui.Crew.COUNTS.work-1))/ui.Crew.TEMPO[actor]
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		var lift=ui.Crew.tray_lift(index)
		var item=g.town.preference(store)
		var contact=ui.on_tray+Vector2(0,ui.BASELINE[store][item]*ui.tray_diameter)
		var expected=Vector2(716,ui.COUNTER_Y[store]+8)+Vector2(-11,-32)*lift
		if index<=5 or index>=16: check(is_zero_approx(lift),"resting plate")
		if index in [11,12]: check(is_equal_approx(lift,1.),"full lift")
		check(contact.distance_to(expected)<.1,"plate contact %d/%d"%[actor,index])
		if index: check(contact.distance_to(last)<14.,"plate jump %d/%d"%[actor,index])
		last=contact
		if index in [0,5,8,11,17]:
			var capture=g.get_viewport().get_texture().get_image()
			var tile=capture.get_region(Rect2i(524,int(ui.COUNTER_Y[store])-288,396,320))
			tile.save_png("res://.tools/grip_%d_%d.png"%[actor,index])
	ui.tick=base

func record_counter(actor,store):
	var path="res://.tools/staff_cast"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var top=int(ui.COUNTER_Y[store])
	var start=ui.tick-.5+actor*.104
	for k in 144:
		ui.tick=start+k/24.
		if k==99+actor*2:
			ui.act("serve"+str(g.town.preference(store)))
			ui.toast_time=0.
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		var image=g.get_viewport().get_texture().get_image()
		var tile=image.get_region(Rect2i(524,top-288,396,320))
		check(tile.save_jpg("%s/%d_%03d.jpg"%[path,actor,k],.99)==OK,"save close-up")
	ui.cheer_until=0.


func studio():
	ui.set_process(false)
	ui.toast_time=0.
	ui.panel="店内"
	var sample=g.run_args.has("--sample")
	var record=g.run_args.has("--record")
	var path="res://.tools/crafts"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var cast=[0,4,7] if sample else range(preload("res://game/travellers.gd").COUNT)
	for actor in cast:
		for i in 3:
			ui.district=i
			g.town=g.Town.new()
			var t=g.town
			t.upgrade(i,1000,3)
			t.hire(i,actor,4,1000,1,false)
			var top=int(ui.COUNTER_Y[i])
			var frames=132 if record and actor%3==i else 6
			for k in frames:
				ui.tick=4.+5.5*k/frames
				ui.queue_redraw()
				await RenderingServer.frame_post_draw
				check(ui.crafting,"preparing")
				var snap=g.get_viewport().get_texture().get_image()
				var tile=snap.get_region(Rect2i(524,top-288,396,320))
				if k==floori(frames*.5):
					snap.save_png("res://.tools/job_%d_%d.png"%[actor,i])
					tile.save_png("res://.tools/job_close_%d_%d.png"%[actor,i])
				if frames>6:
					check(tile.save_jpg("%s/%d_%03d.jpg"%[path,actor,k],.99)==OK,"save clip")
				t.advance(.25/frames)
			check(t.stock[i]==1 and t.team.worker[i]==actor,"one completed item")
			t.stock[i]=t.CAP
			check(not ui.preparing(i,false),"no work on full shelves")
			t.advance(4.)
			check(not ui.preparing(i,false),"no unpaid work")
