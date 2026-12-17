extends "res://tests/world_tour.gd"

const STILLS={34:"forest",119:"sea",226:"album",307:"sky",385:"dragon",
	541:"opening",641:"jobs",713:"honey",834:"counter",865:"tip",931:"next",1015:"results"}

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	ui.set_process(false)
	g.chimes.muted=true
	ui.draw.connect(cursor)
	ui.act("world")
	point(Vector2(420,112))
	var record=g.run_args.has("--record")
	var dest="res://.tools/staff_tour"
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	for i in 1050:
		glide(i,38,73,Vector2(420,112),Vector2(720,45))
		glide(i,126,156,Vector2(720,45),Vector2(250,759))
		glide(i,165,194,Vector2(250,759),Vector2(880,636))
		glide(i,235,254,Vector2(880,636),Vector2(1203,144))
		glide(i,258,277,Vector2(1203,144),Vector2(869,45))
		glide(i,311,336,Vector2(869,45),ui.friend_boxes[8].get_center() if ui.friend_boxes.has(8) else pointer)
		glide(i,343,366,Vector2(1033,482),Vector2(880,636))
		glide(i,401,420,Vector2(880,636),Vector2(1203,144))
		glide(i,426,448,Vector2(1203,144),Vector2(94,46))
		glide(i,453,477,Vector2(94,46),Vector2(1000,752))
		glide(i,488,512,Vector2(1000,752),Vector2(918,580))
		glide(i,573,594,Vector2(922,571),Vector2(268,421))
		glide(i,601,627,Vector2(268,421),Vector2(1119,437))
		glide(i,645,668,Vector2(1119,437),Vector2(275,248))
		glide(i,694,724,Vector2(275,248),Vector2(1007,657))
		glide(i,735,757,Vector2(1007,657),Vector2(1057,68))
		glide(i,774,838,Vector2(1057,68),Vector2(1206,503))
		glide(i,922,965,Vector2(1206,503),Vector2(588,46))
		match i:
			75: click("zone1")
			158: click("friends")
			196,368: click("petFriend")
			255,421: click("dismiss")
			278: click("zone2")
			337: tap(ui.friend_boxes[8].get_center())
			450: click("home")
			479: click("街区")
			513: click("upgrade")
			568: click("staffNow")
			596: click("pickWorker3")
			629: click("longShift")
			670: click("pickWorker0")
			726: click("hire")
			758,766: click("speed")
			841: click("serve"+str(g.town.preference(0)))
			968: click("books")
		if faults:
			g.get_tree().quit(1)
			return
		g._process(1./30.)
		ui.tick+=1./30.
		ui.toast_time-=1./30.
		ui.hover=ui.at(pointer)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if record or i in STILLS:
			var shot=g.get_viewport().get_texture().get_image()
			if record and shot.save_jpg("%s/%04d.jpg"%[dest,i],.975)!=OK:
				g.get_tree().quit(1)
				return
			if i in STILLS: shot.save_png("res://.tools/staff_"+STILLS[i]+".png")
	check(g.town.team.report(0)[1]==16 and g.town.sold[0]>=2,"assisted and automated sales")
	print("STAFF TOUR failures=",faults," frames=1050")
	g.get_tree().quit(faults)
