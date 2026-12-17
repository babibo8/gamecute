extends "res://tests/world_tour.gd"

const STILLS={21:"apartment",269:"options",360:"agreed",472:"living",549:"summary",659:"forest"}

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	ui.set_process(false)
	g.chimes.muted=true
	ui.draw.connect(cursor)
	g.floors=2
	g.add_floor(1)
	g.roof.position.y=2*g.H
	g.frame(1.)
	var guest=g.screen(g.guest,1.2)
	point(Vector2(1080,490))
	var record=g.run_args.has("--record")
	var dest="res://.tools/lease_tour"
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	for i in 720:
		glide(i,23,43,Vector2(1080,490),guest)
		glide(i,61,96,guest,Vector2(880,560))
		glide(i,132,159,Vector2(880,560),Vector2(880,384))
		glide(i,166,183,Vector2(880,384),Vector2(1172,293))
		glide(i,209,234,Vector2(1172,293),Vector2(1010,654))
		glide(i,242,254,Vector2(1010,654),Vector2(1004,582))
		glide(i,290,310,Vector2(1004,582),Vector2(1110,654))
		glide(i,350,373,Vector2(1110,654),Vector2(1010,654))
		glide(i,425,489,Vector2(1010,654),Vector2(605,49))
		glide(i,546,569,Vector2(605,49),Vector2(1098,160))
		glide(i,576,606,Vector2(1098,160),Vector2(435,50))
		match i:
			45: tap(guest)
			98: click("invite")
			161: click("term0")
			185,193,201: click("higher")
			236: click("offer")
			312: click("acceptTerm")
			376: click("signLease")
			400: check(g.tenants==2 and g.leases.rate[1]==125 and g.leases.remaining[1]==7,"lease")
			491: click("contracts")
			570: click("close")
			608: click("world")
		if faults:
			g.get_tree().quit(1)
			return
		g._process(1./30.)
		ui.tick+=1./30.
		ui.toast_time-=1./30.
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if record or i in STILLS:
			var shot=g.get_viewport().get_texture().get_image()
			if record and shot.save_jpg("%s/%04d.jpg"%[dest,i],.975)!=OK:
				g.get_tree().quit(1)
				return
			if i in STILLS: shot.save_png("res://.tools/rental_"+STILLS[i]+".png")
	print("LEASE TOUR failures=",faults," frames=720")
	g.get_tree().quit(faults)
