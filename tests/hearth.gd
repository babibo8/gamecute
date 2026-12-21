extends "res://tests/community.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_hearth.cfg"
	g.hour=19.5
	g.speed=0
	check_steps()
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("HEARTH TEST failures=",issues)
	g.get_tree().quit(issues)

func check_steps():
	var crew=ui.Crew
	var bend=Curve2D.new()
	for p in [Vector2.ZERO,Vector2(75,0),Vector2(75,18),Vector2(0,18)]: bend.add_point(p)
	var last=1.
	for d in 169:
		var bearing=crew.heading(bend,d)
		check(absf(bearing-last)<.17,"turn through front")
		check(is_equal_approx(-bearing,crew.heading(bend,d,true)),"reverse path")
		last=bearing
	for who in 15:
		for side in [-1.,0.,1.]:
			var pose=crew.travel_pose(who,side,0)
			check(pose[0] and is_equal_approx(pose[2],-side*crew.PIVOT_X[who]),"turn pivot")
			check(is_equal_approx(crew.hand(side,0).x,-crew.hand(-side,0).x),"carry at wrist")
	var trip={"first":bend,"last":null,"split":1.,"job":[0,0,2],"start":0,"end":0,"back":true,"time":0.}
	for j in range(0,46):
		trip.time=j*.01
		var outgoing=g.commute.work_frame(2,trip)
		trip.time=1.-j*.01
		var incoming=g.commute.work_frame(2,trip)
		check(outgoing.pos.distance_to(incoming.pos)<.001,"same pickup path")
		check(absf(outgoing.bearing+incoming.bearing)<.001,"reverse hand")
	var pet=g.pets[0]
	pet.play_frame("water",8)
	for n in 100:
		pet.phase=n*.01*pet.PERIOD[4]
		pet.place(.01)
		for drop in pet.drip:
			if drop.visible: check(n>=33 and n<=67 and drop.position.y>=.38,"pour timing")
	pet.display_idle(.1)
	pet.place(.01)
	check(pet.drip.all(func(d): return not d.visible),"clear drops")
