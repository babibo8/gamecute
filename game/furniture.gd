extends "res://game/model.gd"

var glow
var flame
var minute_hand
var hour_hand
var pendulum
var daylight=0.
var warm=[]

func sprig(root,x,y,z,scale_factor,angle):
	var stem=group(root,x,y,z)
	stem.scale=Vector3.ONE*scale_factor
	stem.rotation.z=angle
	drum(stem,0,.28,0,.022,.56,"638044")
	for j in 5:
		var side=1 if j%2 else -1
		ball(stem,.081*side,.13+j*.105,.017,.132,.259,.092,["72854b","99ae62","46805a"][j%3]).rotation.z=-side*.83
	for j in 3:
		ball(stem,.082*sin(j*2.1),.595+.061*cos(j*2.1),.052,.113,.113,.117,["b6323e","ef5050","db4251"][j])

func daisy(root,x,y,z,r):
	for j in 6:
		var a=j*PI/3.
		ball(root,x+r*.59*sin(a),y+r*.59*cos(a),z,r*.63,r,r*.43,MILK).rotation.z=-a
	ball(root,x,y,z+r*.2,r*.87,r*.87,r*.46,GOLD)

func star(root,x,y,z,r):
	for k in 5:
		var t=k*TAU/5.
		ball(root,x+sin(t)*r*.43,y+cos(t)*r*.43,z,r*.69,r*1.29,r*.48,"lffbd49").rotation.z=-t

func cottage(root):
	# Corbels, bead mouldings and strings of cut wooden stars.
	for s in [-1,1]:
		var x=s*6.83
		box(root,x,4.89,2.45,.64,.19,.6,DARK)
		box(root,x,4.76,2.45,.54,.12,.58,WOOD)
		box(root,x-s*.42,4.58,2.46,.26,1.39,.34,OAK,.095).rotation.z=s*.84
		ball(root,x,4.48,2.718,.119,.119,.064,GOLD)
		for j in 4:
			sprig(root,s*(6.68-j*.304),4.25+.19*j,-2.05,.82,(j%2-.5)*1.34)

func halo(root,x,y,z,r):
	if not shapes.has("halo"):
		var mesh=QuadMesh.new()
		var tex=GradientTexture2D.new()
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=Vector2(.5,.5)
		tex.fill_to=Vector2(.5,1.)
		tex.gradient=Gradient.new()
		tex.gradient.offsets=PackedFloat32Array([0.,.23,.64,1.])
		tex.gradient.colors=PackedColorArray([Color(1.,.84,.38,.65),Color(1.,.62,.16,.27),Color(1.,.51,.07,.07),Color(1.,.41,.07,0.)])
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture=tex
		mesh.material=m
		shapes.halo=mesh
	var disc=MeshInstance3D.new()
	disc.mesh=shapes.halo
	disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position=Vector3(x,y,z)
	disc.scale=Vector3.ONE*r
	root.add_child(disc)
	return disc

var upholstery=0
var seat_tint=Color.WHITE

func dress_chair(style):
	upholstery=style
	seat_tint=[Color.WHITE,Color("ffe2d7"),Color("c8ffbc"),Color("e3ccff")][style]

func clock_case():
	var a=group(self)
	pendulum=group(a,0,.08,.173)
	drum(pendulum,0,-.477,0,.048,.96,GOLD)
	ball(pendulum,0,-.903,0,.263,.251,.077,GOLD)
	box(a,0,0,0,1.128,1.19,.361,OAK,.13)
	for s in [-1,1]:
		box(a,.332*s,.584,.025,.87,.155,.49,WOOD).rotation.z=-s*.49
	for j in 2:
		drum(a,0,0,.202+j*.054,1.-j*.104,.086,[GOLD,CREAM][j]).rotation.x=PI*.5
	for j in 12:
		ball(a,sin(j*PI/6.)*.374,cos(j*PI/6.)*.374,.314,.047,.047,.028,DARK)
	minute_hand=group(a,0,0,.333)
	hour_hand=group(a,0,0,.336)
	box(minute_hand,0,.147,0,.038,.316,.024,DARK)
	box(hour_hand,0,.094,0,.058,.237,.026,DARK)
	ball(a,0,0,.35,.108,.107,.052,"ba5533")
	return a

func wall_art():
	var a=group(self)
	box(a,0,0,0,1.482,1.115,.13,WOOD)
	box(a,0,0,.083,1.344,.986,.073,CREAM)
	box(a,0,0,.139,1.204,.844,.049,"455580")
	ball(a,.297,.155,.176,.37,.37,.06,LIT)
	for i in 3:
		ball(a,(i-1)*.282,-.279,.167,.61,.253+.135*sin(i*3.8),.051,SNOW)
		star(a,-.456+i*.185,.176+.11*sin(i*3.8),.199,.044)
	return a

var clock_source

func set_time(sunlight,clock):
	if pendulum.is_visible_in_tree():
		pendulum.rotation.z=.24*sin(clock*3.38)
		var hour=clock_source.hour if clock_source else get_parent().hour
		minute_hand.rotation.z=-TAU*fmod(hour,1.)
		hour_hand.rotation.z=-TAU*hour/12.
	if glow.is_visible_in_tree():
		glow.light_energy=1.21+.27*sin(clock*5.)+.16*sin(clock*11.)
		flame.scale=Vector3.ONE*(1.55+.19*sin(clock*5.2)+.11*cos(clock*12.3))
