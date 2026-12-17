extends RefCounted

var failures=[]
var seen={}
var capture=false
const RATE=30
const TIMES={19:"idle", 88:"tilt", 141:"pet", 190:"walk", 250:"snack", 262:"bite",
		351:"left", 437:"sleep", 489:"sleep2", 575:"right", 638:"book", 800:"water", 979:"snow"}

func verify(ok,label):
	if not ok:
		failures.append(label)
		printerr("FAIL ",label)

func run(g):
	g.set_process_input(false)
	g.set_process(false)
	g.ui.set_process(false)
	g.rooms[0].set_process(false)
	g.ui.immersive=true
	g.ui.snow=false
	g.ui.pointer=Vector2(125.,600.)
	g.watch(0)
	g.zoom=2.32
	g.frame(1.)
	var pet=g.pets[0]
	pet.timer=12.
	capture=g.run_args.has("--record")
	var dest="res://.tools/replay"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	var total=0
	for key in pet.COUNTS:
		for texture in g.Plush.sequence(0,key):
			if not texture:
				verify(false,"Missing "+key)
				continue
			var im=texture.get_image()
			var used=im.get_used_rect()
			verify(im.has_mipmaps(),texture.resource_path+" no mipmaps")
			verify(used.position.x>0 and used.position.y>0 and used.end.x<im.get_width() and used.end.y<im.get_height(),texture.resource_path+" edge")
			total+=1
	print("Checked ",total," frames")
	for i in 1020:
		match i:
			120: g.interact(0,0)
			163: g.interact(0,1)
			307: g.interact(0,2)
			508: g.interact(0,3)
			690: g.interact(0,4)
			833: g.interact(0,5)
		g._process(1./RATE)
		g.rooms[0]._process(1./RATE)
		g.ui.tick+=1./RATE
		g.ui.queue_redraw()
		seen[pet.played]=true
		if i==250: verify(pet.action==1 and pet.played=="eat","snack")
		if i==473: verify(pet.action==2 and pet.rest==1.,"rest")
		if i==672: verify(pet.action==3,"read")
		if capture or i in TIMES:
			await RenderingServer.frame_post_draw
			var shot=g.get_viewport().get_texture().get_image()
			if capture: verify(shot.save_jpg("%s/%04d.jpg"%[dest,i],.975)==OK, "record "+str(i))
			if i in TIMES: shot.save_png("res://.tools/qa_"+TIMES[i]+".png")
		if i==805: verify(pet.played=="water","water")
		if i==1002: verify(pet.played=="snow","snow")
	for key in pet.COUNTS:
		verify(seen.has(key),"unseen "+key)
	print("BUNNY TEST failures=",failures.size()," clips=",seen.keys())
	g.get_tree().quit(failures.size())
