extends "res://tests/world.gd"

var window

func settle():
	ui.queue_redraw()
	for n in 3: await g.get_tree().process_frame
	await RenderingServer.frame_post_draw

# Exercise the window's real letterbox and input transform, not just g._input.
func send(point,down,motion=false):
	var event=InputEventMouseMotion.new() if motion else InputEventMouseButton.new()
	event.position=window.get_final_transform()*point
	if not motion:
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
	window.push_input(event,false)

func click(point):
	send(point,true)
	send(point,false)
	await settle()

func pixels():
	return window.get_texture().get_image()

func check_frames(pet):
	var old=pet.image.pixel_size*pet.image.texture.get_height()
	for clip in pet.COUNTS:
		pet.play_frame(clip,0)
		var height=792 if clip in ["idle","blink","tilt"] else 528
		for actor in 3:
			for frame in g.Plush.sequence(actor,clip):
				check(frame.get_height()==height,"frame height "+frame.resource_path)
		check(is_equal_approx(old,pet.image.pixel_size*pet.image.texture.get_height()),"scale "+clip)
	pet.play_frame("idle",0)

func run(home):
	g=home
	ui=g.ui
	window=g.get_window()
	g.set_process(false)
	ui.set_process(false)
	g.rooms[0].set_process(false)
	g.chimes.muted=true
	g.speed=0
	g._process(0.)
	check(window.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,"native canvas")
	check(not g.economy,"default quality")
	if DisplayServer.get_name()=="headless":
		# No swapchain or OS window. Never try a readback from the dummy driver.
		print("SKIP GPU readback, fading and window resizing (headless)")
		check_frames(g.pets[0])
		for low in [true,false]:
			g.apply_quality(low)
			g.set_light()
			check(g.economy==low and g.rooms[0].pool.visible!=low,"projected light budget")
			check(g.camera.environment.glow_enabled!=low,"bloom budget")
			check(g.camera.environment.ssao_enabled!=low,"contact shadow budget")
			check(window.msaa_3d==(Viewport.MSAA_2X if low else Viewport.MSAA_4X),"edge sampling")
		print("QUALITY RESOURCE TEST failures=",issues)
		g.get_tree().quit(int(issues>0))
		return
	var guest=g.screen(g.guest,1.2)
	var resident=g.screen(g.pets[0],1.2)
	for size in [Vector2i(1280,720),Vector2i(1280,800),Vector2i(1600,900),Vector2i(1440,810)]:
		window.size=size
		await settle()
		var image=pixels()
		var real=window.size
		var scale_px=minf(real.x/1440.,real.y/810.)
		print("window ",real," viewport ",image.get_size())
		check(Vector2(image.get_size()).distance_to(g.viewport_size*scale_px)<2.,"native output")
		check(window.get_visible_rect().size.distance_to(g.viewport_size)<1.,"logical size")
		check(g.screen(g.guest,1.2).distance_to(guest)<1. and g.hit(guest)=="guest","guest")
		check(g.screen(g.pets[0],1.2).distance_to(resident)<1. and g.hit(resident)=="pet","resident")
		if real==Vector2i(1600,900): image.save_png("res://.tools/quality_home.png")
		await click(guest)
		check(ui.panel=="招租","guest click")
		ui.act("close")
		await settle()
		await click(Vector2(1387,48))
		check(ui.panel=="房东手册","help click")
		await click(Vector2(610,535))
		check(g.economy and not g.camera.environment.ssao_enabled and window.msaa_3d==Viewport.MSAA_2X,"economy")
		check(pixels().get_size()==image.get_size(),"UI remains native")
		await click(Vector2(610,535))
		check(not g.economy and g.camera.environment.ssao_enabled and window.msaa_3d==Viewport.MSAA_4X,"detail")
		if real==Vector2i(1280,800):
			pixels().save_png("res://.tools/quality_help.png")
			await click(Vector2(820,590))
			await click(Vector2(436,50))
			check(ui.panel=="世界地图","open map")
			send(Vector2(708,266),true)
			send(Vector2(746,246),true,true)
			send(Vector2(746,246),false)
			await settle()
			check(g.layout.plots[0][2].distance_to(Vector2(710,378))<1.,"letterbox drag")
			ui.act("undo")
		ui.panel=""
		await settle()
	await g.capture("new_main")
	g.watch(0)
	g.frame(2.)
	await g.capture("new_close")
	var pet=g.pets[0]
	# A neighbour fades in at the door. The custom sprite material must
	# preserve Sprite3D modulation, including partial alpha.
	var center=Vector2i(g.screen(pet,1.2))
	var patch=Rect2i(center-Vector2i(50,50),Vector2i(100,100))
	var opaque=pixels().get_region(patch).get_data()
	pet.image.modulate.a=0.
	await settle()
	var clear=pixels().get_region(patch).get_data()
	pet.image.visible=false
	await settle()
	var hidden=pixels().get_region(patch).get_data()
	check(opaque!=clear and clear==hidden,"visitor fade")
	pet.image.visible=true
	pet.image.modulate.a=1.
	check_frames(pet)
	ui.act("world")
	await settle()
	await g.capture("new_map")
	print("QUALITY TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
