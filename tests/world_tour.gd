extends RefCounted

# The tour opens all shops in a separate demo game, then drives the editor
# through its normal actions and pointer events. No player data is loaded.
var g
var ui
var faults=0
var pointer=Vector2(1323,48)
var click_time=-1.
const SHOTS={34:"forest",176:"tools",307:"bay",376:"berry",620:"cloud",704:"flower",844:"books"}

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		faults+=1

func point(pos):
	pointer=pos
	var event=InputEventMouseMotion.new()
	event.position=pos
	g._input(event)
	ui.pointer=pos
	ui.hover=ui.at(pos)

func mouse(down):
	var e=InputEventMouseButton.new()
	e.position=pointer
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	g._input(e)
	if down: click_time=ui.tick

func tap(pos):
	point(pos)
	mouse(true)
	mouse(false)

func click(id):
	if not ui.buttons.has(id):
		check(false,"missing "+id)
		return
	tap(ui.buttons[id].get_center())

func glide(i,a,b,start,finish):
	if i>=a and i<=b: point(start.lerp(finish,smoothstep(a,b,i)))

func cursor():
	var since=ui.tick-click_time
	if since<.42:
		ui.draw_arc(pointer,9.+since*35.,0,TAU,31,Color(1.,.94,.67,1.-since/.42),2.5,true)
	ui.dot(pointer.x,pointer.y,8.,Color("804025"))
	ui.dot(pointer.x,pointer.y,6.,Color("fff7d9"))

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	ui.set_process(false)
	g.chimes.muted=true
	ui.draw.connect(cursor)
	for k in [1,2]:
		g.floors+=1
		g.add_floor(k)
		g.invite()
	g.roof.position.y=g.H*3
	for k in 3:
		g.town.upgrade(k,g.coins,g.tenants)
		g.town.hire(k,k,8,g.coins,g.day,false)
		g.town.stock[k]=2
	ui.act("world")
	var record=g.run_args.has("--record")
	var dest="res://.tools/atlas_tour"
	if record: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	for i in 930:
		glide(i,38,69,Vector2(1323,48),Vector2(500,522))
		glide(i,77,126,Vector2(500,522),Vector2(745,522))
		glide(i,131,157,Vector2(745,522),Vector2(1339,47))
		glide(i,191,215,Vector2(590,740),Vector2(712,50))
		glide(i,238,284,Vector2(712,50),Vector2(710,356))
		glide(i,320,331,Vector2(1350,47),Vector2(709,257))
		glide(i,509,561,Vector2(720,87),Vector2(1088,470))
		match i:
			74: mouse(true)
			127: mouse(false)
			160,301,470,585: click("design")
			183: click("moveMain")
			187: click("kind1")
			219: click("zone1")
			286: tap(Vector2(710,356))
			290: check(g.layout.plots[1][1]==1,"bakery moved")
			333:
				g.town.start(0)
				tap(Vector2(709,257))
			396,730,870:
				var j=ui.district
				click("serve"+str(g.town.preference(j)))
			445: click("mapBack")
			463: click("zone2")
			497: click("moveMain")
			502: click("kind0")
			567: tap(Vector2(1088,470))
			581: check(g.layout.plots[0][1]==2,"apartment moved")
			640: click("zone0")
			662:
				g.town.start(1)
				tap(Vector2(1006,289))
			779: click("mapBack")
			799:
				g.town.start(2)
				tap(Vector2(932,550))
		g._process(1./30.)
		ui.tick+=1./30.
		ui.toast_time-=1./30.
		if i in [334,663,800]: ui.toast_time=0.
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if record or i in SHOTS:
			var shot=g.get_viewport().get_texture().get_image()
			if record and shot.save_jpg("%s/%04d.jpg"%[dest,i],.975)!=OK:
				g.get_tree().quit(1)
				return
			if i in SHOTS: shot.save_png("res://.tools/atlas_"+SHOTS[i]+".png")
	check(g.town.tips==[16,16,16],"served all three")
	print("WORLD TOUR failures=",faults," frames=930")
	g.get_tree().quit(faults)
