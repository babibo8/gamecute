extends "res://game/model.gd"

var fire=[]
var glow
var minute_hand
var hour_hand
var pendulum
var windowsill
var daylight=0.
var warm=[]
var bulbs=[]

func switched(node):
	bulbs.append([node,node.material_override])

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

func window_view(frame):
	var plate=Sprite3D.new()
	plate.texture=preload("res://assets/dusk.png")
	plate.region_enabled=true
	plate.region_rect=Rect2(81,42,791,890)
	plate.pixel_size=.00347
	plate.position.z=.194
	frame.add_child(plate)
	windowsill=plate
	for side in [-1,1]:
		box(frame,side*.65,-1.71,.373,.12,.43,.26,OAK)
		box(frame,side*.65,-1.55,.612,.15,.43,.15,WOOD).rotation.x=-.85
		var candle=group(frame,side*.984,-1.53,.459)
		drum(candle,0,.134,0,.185,.28,CREAM)
		ball(candle,0,.357,0,.092,.177,.09,"lffb334")
	for k in 3:
		var x=(k-1)*.36
		var h=.19+.175*cos(k*2.)
		drum(frame,x,1.43-h*.5,.465,.019,h+.32,GOLD)
		star(frame,x,1.287-h,.47,.094)

func upholstered(b):
	for side in [-1,1]:
		ball(b,side*1.38,1.957,-1.073,.256,.252,.122,GOLD)
		box(b,side*1.38,.553,1.353,.099,.136,.079,GOLD)
		box(b,side*.705,1.326,-.516,.77,.043,.082,"eac99e")
	for k in 11:
		var x=(k-5)*.257
		ball(b,x,.996,1.409,.151,.15,.103,CREAM)
		ball(b,x,1.392,-.109,.325,.123,.139,MILK)
	for j in 2:
		box(b,0,.59+.122*j,1.378,2.845,.046,.051,GOLD if j else DARK)
	box(b,0,2.296,-1.066,2.883,.083,.123,"edaa73")

func cabinet(rack):
	for s in [-1,1]:
		for j in 2:
			var y=2.27+1.22*j
			box(rack,1.119*s,y-.175,.071,.135,.408,.221,OAK)
			box(rack,1.119*s,y-.208,.179,.104,.469,.132,WOOD).rotation.x=.78
			box(rack,.665*s,.814+.377*(j*2-1),1.084,1.087,.066,.055,"ffba79")
			box(rack,.665*s+.521*(j*2-1),.814,1.084,.066,.771,.055,"ffba79")
		ball(rack,s*.28,.821,1.086,.256,.256,.078,DARK)
		box(rack,1.12*s,.119,.923,.23,.238,.235,WOOD)
	for i in 3:
		box(rack,-.79+i*.044,1.59+i*.108,.521,1.003-i*.08,.105,.625,["627894","fce3b9","db7e5e"][i],.044).rotation.y=sin(i)*.21
	for j in 3:
		sprig(rack,1.21-j*.27,3.73,.38,.72+j*.13,2.2+j*.41)

var upholstery=0
var cushions=[]
func dress_chair(style):
	if style==upholstery: return
	upholstery=style
	var colors=[["fb34c42","fef9964","fc45842","g68ab8e"],["fbd3549","fffaca3","fce4453","gffe6ac"],
		["f54764d","fc7db8d","f82a66d","gffe3ac"],["f6b61a8","fd1c3fa","f9389cc","gfff0d5"]][style]
	for pair in cushions: pair[0].material_override=mat(colors[pair[1]])

func chair():
	var a=group(self)
	shadow(a,0,.04,0,2.45,1.69)
	for s in [-1,1]:
		for t in [-1,1]:
			box(a,s*.586,.223,t*.434,.193,.443,.18,OAK,.067).rotation.z=s*.14
	box(a,0,.492,0,1.461,.386,1.149,"a24332",.182)
	var back=box(a,0,.994,-.495,1.661,1.52,.46,"fb34c42",.218)
	back.rotation.x=-.137
	cushions.append([back,0])
	cushions.append([box(a,0,.755,.019,1.366,.352,1.161,"fef9964",.172),1])
	for side in [-1,1]:
		cushions.append([box(a,side*.721,.833,.036,.369,.595,1.314,"fc45842",.18),2])
		ball(a,side*.721,.868,.685,.226,.228,.083,"ffd39d")
		for j in 2: ball(a,side*.361,1.311+.251*j,-.232,.095,.096,.059,"f4a66b")
	var pillow=box(a,-.242,1.24,.01,.831,.731,.331,"g68ab8e",.155)
	pillow.rotation.z=.24
	cushions.append([pillow,3])
	daisy(a,-.242,1.244,.183,.17)
	return a

func hearth():
	var a=group(self)
	box(a,0,.179,0,2.03,.354,1.021,"w773732",.12)
	box(a,0,.873,-.322,1.876,1.51,.325,"48212b")
	for s in [-1,1]:
		for k in 5:
			box(a,.772*s,.426+k*.239,0,.39,.224,.75,["bc6842","a95138","cc7a4f"][(k+int(s)+3)%3])
		drum(a,s*.209,.455,.175,.219,.699,OAK).rotation.z=s*.92
		sprig(a,.814*s,1.788,0,.67,s*.29)
	for j in 4:
		box(a,(j-1.5)*.48,1.464,.017,.462,.21,.736,"dc8e60")
	box(a,0,1.665,0,2.141,.248,.969,WOOD,.101)
	box(a,0,1.651,.469,2.039,.053,.05,GOLD)
	for j in 5:
		var f=ball(a,(j-2)*.166,.734,.083,.29,.684,.238,"lff5e1f")
		f.rotation.z=sin(j*2.)*.28
		fire.append(f)
		ball(a,(j-2)*.139,.608,.188,.197,.343,.154,"lffcf53")
	halo(a,0,.77,.487,1.88)
	glow=lamp(a,0,.756,.514,3.46,1.5)
	glow.light_color=Color("ff792d")
	for k in 3:
		var h=.211+.197*absf(cos(k*2.21))
		drum(a,.203*(k-1),1.78+h*.5,0,.17,h,CREAM)
		ball(a,.203*(k-1),1.837+h,0,.089,.141,.082,LIT)
	return a

func mushroom():
	var a=group(self)
	shadow(a,0,.035,0,1.56,1.17)
	drum(a,0,.204,0,.727,.408,WOOD,.83)
	drum(a,0,.42,0,.71,.068,GOLD)
	switched(drum(a,0,.753,0,.348,.644,"lffc76f",.691))
	ball(a,0,1.145,0,1.054,.845,1.044,"f45934")
	switched(ball(a,0,1.011,0,1.052,.198,1.054,LIT))
	for k in 9:
		var t=k*TAU/9.
		ball(a,.482*cos(t),1.199+.08*sin(k*2.),.481*sin(t),.178,.147,.153,MILK)
	ball(a,.055,1.51,.138,.289,.13,.213,MILK)
	warm.append(halo(a,0,.91,.55,2.1))
	warm.append(lamp(a,0,.827,.27,2.765,1.03))
	return a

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
	windowsill.modulate=Color("9894c8").lerp(Color("fff8e2"),sunlight)
	if pendulum.is_visible_in_tree():
		pendulum.rotation.z=.24*sin(clock*3.38)
		var hour=clock_source.hour if clock_source else get_parent().hour
		minute_hand.rotation.z=-TAU*fmod(hour,1.)
		hour_hand.rotation.z=-TAU*hour/12.
	if glow.is_visible_in_tree():
		glow.light_energy=1.21+.27*sin(clock*5.)+.16*sin(clock*11.)
		for k in fire.size():
			fire[k].scale.y=.656+.183*sin(clock*6.+k*2.64)
			fire[k].position.y=.49+fire[k].scale.y*.38
