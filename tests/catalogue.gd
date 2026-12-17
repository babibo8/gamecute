extends RefCounted

# Render the actual room meshes into the furnishing toolbar.
func run(g):
	g.set_process(false)
	g.ui.hide()
	g.bg.hide()
	g.roof.hide()
	g.guest.hide()
	g.pets[0].hide()
	var room=g.rooms[0]
	room.hide()
	g.get_viewport().transparent_bg=true
	g.camera.environment.glow_enabled=false
	g.camera.rotation.x=-.34
	g.camera.position=g.camera.basis.z*28.
	var atlas=Image.create(192*room.pieces.size(),192,false,Image.FORMAT_RGBA8)
	for k in room.pieces.size():
		var piece=room.pieces[k]
		piece.reparent(g)
		piece.show()
		var height=room.Plan.HEIGHT[k]
		var mid=0. if room.Plan.wall(k) else height*.5
		piece.position=Vector3(0,-mid,0)
		piece.rotation.y=-.21
		g.camera.size=maxf(height+.69,room.Plan.WIDTH[k]+.69)*810./192.
		for j in 3: await RenderingServer.frame_post_draw
		var image=g.get_viewport().get_texture().get_image()
		atlas.blit_rect(image,Rect2i(624,309,192,192),Vector2i(192*k,0))
		piece.hide()
	var err=atlas.save_png("res://assets/furnishings.png")
	print("CATALOGUE ",err)
	g.get_tree().quit(err)
