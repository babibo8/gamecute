extends "res://tests/world_tour.gd"

const PICTURES={20:"forest",118:"install",196:"station",257:"down",399:"sea",479:"album",632:"up",775:"sky",932:"dragon"}

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	ui.set_process(false)
	g.chimes.muted=true
	ui.draw.connect(cursor)
	ui.act("world")
	point(Vector2(412,105))
	var record=g.run_args.has("--record")
	var dest="res://.tools/lift_tour"
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	for i in 990:
		glide(i,24,49,Vector2(412,105),Vector2(246,47))
		glide(i,57,109,Vector2(246,47),Vector2(1326,390))
		glide(i,143,161,Vector2(1326,390),Vector2(1326,309))
		glide(i,170,200,Vector2(1326,309),Vector2(936,564))
		glide(i,362,407,Vector2(936,564),ui.friend_boxes.get(3,Rect2()).get_center())
		glide(i,418,451,Vector2(225,336),Vector2(883,630))
		glide(i,482,505,Vector2(883,630),Vector2(1102,635))
		glide(i,514,540,Vector2(1102,635),Vector2(937,307))
		glide(i,756,805,Vector2(937,307),ui.friend_boxes.get(8,Rect2()).get_center())
		match i:
			52: click("lift")
			164: tap(Vector2(1326,309))
			124: tap(Vector2(1326,390))
			127: check(g.layout.station(0)>=0,"installed")
			209: click("rideTo1")
			337: check(g.layout.zone==1 and g.friends.location[0]==1,"bear arrived")
			410: tap(ui.friend_boxes[3].get_center())
			456,859: click("petFriend")
			509: click("inviteRide")
			555: click("rideTo2")
			708: check(g.layout.zone==2 and g.friends.location[3]==2,"axolotl arrived")
			812: tap(ui.friend_boxes[8].get_center())
			894: click("inviteRide")
			959: click("dismiss")
		if faults:
			g.get_tree().quit(1)
			return
		g._process(1./30.)
		ui._process(1./30.)
		ui.hover=ui.at(pointer)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if record or i in PICTURES:
			var shot=g.get_viewport().get_texture().get_image()
			if record and shot.save_jpg("%s/%04d.jpg"%[dest,i],.975)!=OK:
				g.get_tree().quit(1)
				return
			if i in PICTURES: shot.save_png("res://.tools/lift_"+PICTURES[i]+".png")
	check(g.friends.affection[8]==1,"met the dragon")
	print("LIFT TOUR failures=",faults," frames=990")
	g.get_tree().quit(faults)
