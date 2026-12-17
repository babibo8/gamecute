extends RefCounted

# Frozen reference poses and light for comparing character meshes at game scale.
func run(g):
	g.set_process_input(false)
	g.speed=0
	g.ui.immersive=true
	g.ui.snow=false
	g.guest.visible=false
	g.add_pet(1)
	g.add_pet(2)
	g.zoom=11.34/4.33
	g.pan=Vector2(.0,-1.64)
	for i in 3:
		var p=g.pets[i]
		p.position=Vector3((i-1)*2.45,.062,1.2)
		p.animate(.22)
		p.body.rotation.y=(1-i)*.14
		p.head.rotation.z=(1-i)*.08
		p.head.rotation.x=.09
	g.frame(1.)
	await g.capture("portraits")
	for i in 3:
		var p=g.pets[i]
		p.head.rotation.x=.05
		p.animate(.25)
		p.body.rotation.y=1.25
	await g.capture("profiles")
	for i in 3:
		var p=g.pets[i]
		p.action=[3,1,4][i]
		p.animate(.4)
		p.body.rotation.y=-.16
	await g.capture("props")
	for i in 3:
		var p=g.pets[i]
		p.action=0
		p.affection=1.2
		p.animate(.25)
		p.body.rotation.y=.12
	await g.capture("playful")
	g.get_tree().quit()
