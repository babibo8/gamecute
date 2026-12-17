extends "res://tests/world.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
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
	ui.tick+=1.8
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
	print("STAFF TEST failures=",issues)
	g.get_tree().quit(issues)
