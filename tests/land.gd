extends "res://tests/world.gd"

func capture(name):
	ui.toast_time=0.
	await g.capture("land_"+name)

func enter(j):
	var plot=g.layout.plots[j]
	await tap(ui.screen_point(ui.Layout.bounds(plot[0],plot[2]).get_center()))

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	var m=g.layout
	var original=m.plots.duplicate(true)
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await button("world")
	await button("zone1")
	await enter(24)
	check(ui.panel=="屋内" and ui.indoor==24,"shell")
	await button("hostAction")
	await capture("shell")
	await button("mapBack")
	await enter(25)
	check(ui.panel=="屋内" and ui.indoor==25,"beacon")
	await button("hostAction")
	await capture("beacon")
	await button("mapBack")
	await button("zone2")
	await enter(33)
	check(ui.panel=="屋内" and ui.indoor==33,"mill")
	await button("hostAction")
	ui.action_at=-5.
	await button("hostAction")
	check(g.town.stock[0]==1,"daily mill")
	await capture("mill")
	await button("mapBack")
	await button("expandLand")
	check(m.sides==[1,1,2] and m.plots==original,"size and positions")
	await button("expandLand")
	check(m.sides==[1,1,3] and not ui.buttons.has("expandLand"),"max")
	await tap(ui.navigator.end-Vector2(20,14))
	check(ui.focus.is_equal_approx(Vector2(3600,2025)) and ui.magnify==1.,"jump")
	await button("design")
	await button("kind1")
	var n=m.plots.size()
	await tap(Vector2(354,400))
	await tap(Vector2(661,400))
	await tap(Vector2(661,400))
	check(m.plots.size()==n+2 and m.plots[1]==original[1],"two branches one collision")
	await button("kind0")
	await tap(Vector2(993,400))
	await button("kind21")
	await tap(Vector2(1245,431))
	await capture("edit")
	await button("undo")
	check(m.plots.size()==n+3,"undo")
	await button("redo")
	await button("design")
	await enter(n)
	check(ui.panel=="店内" and ui.active_shop(0)==n,"branch")
	await capture("empty")
	await button("upgrade")
	await button("mapBack")
	check(ui.focus==Vector2(3600,2025),"same camera after opening")
	await enter(n+1)
	check(ui.panel=="店内" and g.town.level[0]==0 and g.town.outlet(m.plots[n]).level[0]==1 and ui.store().level[0]==0 and ui.active_shop(0)==n+1,"independent branches")
	await capture("shop")
	await button("mapBack")
	await enter(n+2)
	check(ui.panel=="屋内" and ui.indoor==n+2,"new lodge")
	await button("changeGuest")
	await button("hostAction")
	await capture("lodge")
	check(m.plots[n+2].size()==4 and m.plots[n+2][3]==ui.room_guest,"guest")
	await button("mapBack")
	await button("labels")
	await capture("row")
	# Companions must be able to route around the shops in the new area.
	ui.plan_trails(2)
	var walk=ui.Meetup.new()
	check(walk.plan(ui,7,8) and walk.center.x>1440 and walk.center.y>810,"expanded pathfinding")
	await button("resetMap")
	await capture("large")
	check(is_equal_approx(ui.magnify,1./3.),"full map")
	await button("zone0")
	await button("expandLand")
	await button("zone1")
	await button("expandLand")
	check(m.sides==[2,2,3],"independent land")
	await capture("sea")
	var cfg=ConfigFile.new()
	m.write(cfg)
	var copy=ui.Layout.new()
	copy.restore(cfg)
	check(copy.plots==m.plots and copy.sides==m.sides and copy.milled_day==g.day,"restore")
	var guest=ui.Postcard.decode(ui.Postcard.encode(g))
	check(guest!=null and guest.get_value("world","plots")==m.plots and guest.get_value("world","sides")==m.sides,"share")
	g.visiting=true
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await button("viewZone3")
	await tap(ui.navigator.end-Vector2(21,12))
	await enter(n+2)
	check(ui.panel=="屋内" and not ui.buttons.has("hostAction"),"guest in lodge")
	await button("outRoom")
	await enter(n)
	check(ui.panel=="屋内" and not ui.buttons.has("upgrade") and not ui.buttons.has("sell"),"guest in store")
	await button("outRoom")
	print("LAND TEST failures=",issues)
	g.get_tree().quit(int(issues>0))

# Publish through the same controls used by the landlord. Never inject an
# applicant, even when a regression needs a particular resident.
func request_visit(who=-1):
	if who>=0:
		for k in g.friends.HOME[who]+1: await button("audience")
	await button("publish")
	check(not ui.buttons.has("flatSign") and ui.renter==-1,"no direct sign")
	g.advance_clock(.18 if who<0 else 1.7)
	await RenderingServer.frame_post_draw
	await button("pickApplicant")
	# A candidate can be out walking when the notice is posted.
	for retry in 6:
		if who<0 or who in ui.flat_pool: break
		if ui.flat_pool.size()==g.board.LIMIT: await button("decline"+str(ui.flat_pool[0]))
		g.advance_clock(.52)
		await RenderingServer.frame_post_draw
	check(ui.flat_pool.size()>0,"received an application")
	if ui.flat_pool: await button("applicant"+str(who if who>=0 else ui.flat_pool[0]))
