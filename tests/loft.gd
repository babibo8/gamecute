extends "res://tests/community.gd"

const Loft=preload("res://game/loft.gd")
const Plan=preload("res://game/interior.gd")

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_loft.cfg"
	g.speed=0
	if g.guest:
		g.guest.queue_free()
		g.guest=null
	for i in range(1,3):
		g.floors+=1
		g.add_floor(i)
		g.add_pet(i)
		g.tenants+=1
	g.roof.position.y=g.floors*g.H
	g.hour=19.5
	g.frame(2.)
	for i in 3:
		var r=g.rooms[i]
		var layout=r.plan.spots.duplicate()
		for theme in 3:
			r.change(theme)
			check(r.painted[Plan.TABLE].region_rect==Loft.SETS[i][1],"table keeps its use")
			check(r.painted[Plan.BED].region_rect==Loft.SETS[theme][0],"theme bed")
			check(r.mural.material_override.get_shader_parameter("row")==float(theme),"wall style")
			for k in r.painted:
				var art=r.painted[k]
				check(Rect2(Vector2.ZERO,art.texture.get_size()).encloses(art.region_rect),"atlas bounds")
				check((art.region_rect.size*Vector2(art.scale.x,art.scale.y)).is_equal_approx(r.dimensions(k)),"footprint")
				check(art.get_parent()==r.pieces[k],"moves with placement")
		r.change(i)
		r.lights(false)
		r._process(1.)
		check(r.exposure<.02 and not r.lamps[0].visible,"night exposure")
		r.lights(true)
		r._process(1.)
		check(r.exposure>.98 and r.plan.spots==layout,"no layout change")
		var pet=g.pets[i]
		pet.position.x=1.15
		pet.display_idle(.15)
	g.rooms[0].climate(10)
	check(g.rooms[0].gable.region_rect==Loft.CROWN[1],"spring roof")
	g.rooms[0].climate(1)
	check(g.rooms[0].gable.region_rect==Loft.CROWN[0],"winter roof")
	await snap("loft")
	await check_life()
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("LOFT TEST failures=",issues)
	g.get_tree().quit(issues)

func check_life():
	var last=0.
	for k in 101:
		var motion=ui.Crew.stride_sample(k*.01)
		check(motion.x>=last and motion.x<=1.,"no sliding backwards")
		if k<10 or k>90: check(is_equal_approx(motion.x,0. if k<10 else 1.),"feet anchored through turn")
		last=motion.x
	g.coins=2000
	var d=g.daily
	check(d.upgrade(g,15,1) and d.begin(g,15,d.COOK),"start cooking")
	var actor=g.pets[0]
	for k in 80: g.advance(.002)
	check(actor.across_door>.95 and actor.action==0 and actor.position.x>5.,"walk through door")
	ui.home_open(15)
	await snap("loft_cook")
	for k in 9:
		g.hour+=.025
		await g.get_tree().process_frame
	d.tasks[15]=[]
	g.advance(.02)
	check(actor.across_door==0. and actor.social_clip=="","free on return")
	check(d.begin(g,15,d.SWEEP),"start cleaning")
	await snap("loft_sweep")
	d.tasks[15]=[]
	g.hour=22.
	check(d.begin(g,15,d.BED),"start bedtime")
	await snap("loft_sleep")
	g.hour=22.15
	await snap("loft_tuck")
	g.hour=22.99
	d.settle(g)
	check(ui.bed_elapsed(15,d.BED,.02)>4.,"do not replay climb overnight")
