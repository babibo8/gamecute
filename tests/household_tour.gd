extends "res://tests/world.gd"

# Record the actual viewport with the game clock advancing at 24 Hz.
# Cut to bedtime after the visit. This runs only in editor test mode.
func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	ui.set_process(false)
	g.chimes.muted=true
	g.hour=8.2
	var m=g.layout
	m.zone=0
	m.expand()
	check(m.put(26,Vector2(2160,1260)),"new home")
	var units=m.plots[-1][3]
	for i in 3:
		if i>0: units.append(m.Flats.empty(i))
		check(m.Flats.sign(m.plots,units[i],i,[0,3,7][i],ui.Lease.BASE[i],14,0,g.day,g.hour),"sign")
	ui.open_world()
	ui.center_plot(m.plots.size()-1)
	ui.visit_item(m.plots.size()-1)
	var dest="res://.tools/household_tour"
	var record=g.run_args.has("--record")
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	for k in 552:
		match k:
			76: ui.act("unit0")
			164:
				ui.act("showBlock")
				ui.act("flatInvite")
			301: ui.act("unit0")
			466:
				g.hour=22.75
				for j in 540: g.advance(1./(30.*22.))
				ui.act("showBlock")
			515: ui.act("unit0")
		g._process(1./24.)
		ui._process(1./24.)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if record:
			var shot=g.get_viewport().get_texture().get_image()
			if shot.save_jpg("%s/%04d.jpg"%[dest,k],.978)!=OK:
				g.get_tree().quit(1)
				return
		if k==448: check(g.household.meetings.size()==1,"sharing a story")
	print("HOUSEHOLD TOUR failures=",issues)
	g.get_tree().quit(issues)
