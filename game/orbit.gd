extends "res://game/model.gd"

# A small orthographic model of this save, separate from the game camera.
var turntable
var ocean
var moon
var ship
var spin=0.
var eyes=[]

func site(longitude,latitude):
	var meridian=group(turntable)
	meridian.rotation.y=deg_to_rad(longitude)
	var normal=group(meridian)
	normal.rotation.x=deg_to_rad(90.-latitude)
	return group(normal,0,1.72,0)

func island(root,w,d):
	ball(root,0,.012,0,w,.31,d,"5f987f")
	ball(root,0,.058,0,w*.973,.278,d*.986,SNOW)
	for i in 9:
		var t=i*TAU/9.
		ball(root,sin(t)*w*.405,.097,cos(t)*d*.402,.315,.136,.261,MILK)

func pine(root,x,z,factor):
	var tree=group(root,x,.116,z)
	tree.scale=Vector3.ONE*factor
	drum(tree,0,.107,0,.089,.201,OAK)
	for j in 3:
		var size=.425-.083*j
		ball(tree,0,.233+.146*j,0,size,.273,size,"247867" if j!=1 else "409678")
		ball(tree,0,.296+.146*j,0,size*.976,.256,size*.976,SNOW)

func house(root,stories,paint):
	var h=.448*stories
	box(root,0,.167,0,1.12,.178,.873,OAK)
	for j in stories:
		var y=.443+j*.448
		box(root,0,y,0,.947,.477,.724,"ffd79b")
		box(root,0,y-.192,0,1.04,.077,.81,OAK)
		for s in [-1,1]:
			box(root,.424*s,y,.367,.052,.434,.061,WOOD)
			box(root,.266*s,y,.384,.222,.244,.042,OAK)
			box(root,.266*s,y,.411,.164,.195,.027,"lffb12f")
			box(root,.266*s,y,.432,.023,.199,.019,OAK)
			box(root,.266*s,y,.432,.16,.022,.018,OAK)
			box(root,.478*s,y,0,.023,.21,.206,"lffbc36")
		if not j:
			box(root,0,y-.034,.38,.213,.32,.096,"93452e")
			ball(root,.052,y-.037,.443,.048,.048,.043,GOLD)
		else: ball(root,0,y,.373,.124,.126,.038,paint)
	for s in [-1,1]:
		var slope=group(root,s*.279,h+.352,0)
		slope.rotation.z=-s*.567
		box(slope,0,0,0,.764,.166,.964,paint)
		box(slope,0,.107,0,.784,.117,.977,MILK)
		for k in 5: ball(slope,.29-.145*k,.056,.479,.176,.116,.069,SNOW)
	box(root,.315,h+.566,-.18,.136,.377,.173,"ad5540")
	box(root,.315,h+.77,-.18,.193,.075,.218,SNOW)
	ball(root,0,h+.292,.39,.203,.21,.125,GOLD)
	ball(root,0,h+.292,.447,.146,.146,.087,LIT)

func create(g):
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=6.23
	cam.position=Vector3(0,.36,9.)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d8d9ff")
	env.ambient_light_energy=.49
	env.ssao_enabled=true
	env.ssao_radius=.29
	env.ssao_intensity=3.
	cam.environment=env
	add_child(cam)
	var key=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-48,-31,0)
	key.light_color=Color("fff1d2")
	key.light_energy=1.38
	key.shadow_enabled=true
	key.directional_shadow_max_distance=18.
	add_child(key)
	var rim=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-24,136,0)
	rim.light_color=Color("ffddb3")
	rim.light_energy=1.15
	add_child(rim)
	var axis=group(self)
	axis.rotation=Vector3(.14,0,-.093)
	turntable=group(axis)
	ocean=ball(turntable,0,0,0,3.45,3.45,3.45,"629eda")
	ocean.material_override=ShaderMaterial.new()
	ocean.material_override.shader=preload("res://game/sea_globe.gdshader")
	paint_ocean(g.planet)
	for side in [-1,1]:
		var eye=site(side*14,5)
		eyes.append(eye)
		ball(eye,0,.006,0,.204,.112,.246,"251a31")
		ball(eye,-.032,.060,-.046,.064,.035,.066,"lfffbea")
		ball(eye,.034,.062,.014,.029,.018,.029,MILK)
		var blush=site(side*20,-1)
		ball(blush,0,.002,0,.284,.044,.158,"f58488")
		for j in 2: ball(blush,.078*j-.041,.026,-.009,.033,.022,.033,CREAM)
		for k in 11:
			var arc=site(side*(k*.51),1.23-1.51*sin(PI*k*.1))
			ball(arc,0,.013,0,.043,.032,.043,"392237")
	var summit=site(-8,68)
	island(summit,2.46,1.82)
	var home=group(summit,0,.012,0)
	home.scale=Vector3.ONE*.84
	house(home,g.floors,"d74c3d")
	for s in [-1,1]:
		pine(summit,s*.72,.18,1.15)
		pine(summit,s*.93,-.11,.74)
	for i in 5:
		ball(summit,.071*sin(i*1.53),.201-i*.008,.41+.118*i,.165,.032,.104,"e2a369")
	for i in 3:
		var shore=site([-54,55,168][i],[8,19,27][i])
		island(shore,1.49,1.027)
		var store_level=g.town.level[i]
		for outlet in g.town.branches.values():
			if outlet.trade==i: store_level=maxi(store_level,outlet.level[i])
		if store_level:
			var shop=group(shore)
			shop.scale=Vector3.ONE*(.55+.052*store_level)
			house(shop,1,["ea6272","5eb081","7c61aa"][i])
		else: pine(shore,.04,0,1.22)
		pine(shore,-.408,.041,.83)
		pine(shore,.436,0,.67)
	for i in 4:
		var hill=site(20+i*93,-43+i%2*15)
		island(hill,1.36,.901)
		for j in 3: pine(hill,(j-1)*.344,0,.91-.21*abs(j-1))
	for i in 46:
		var point=site(fmod(i*137.51,360.),-56+fmod(i*13.17,116.))
		if absf(wrapf(i*137.51,-180.,180.))<27. and absf(-56+fmod(i*13.17,116.))<14.: continue
		ball(point,0,.005,0,.09+.088*sin(i*1.71),.015,.022,"c1f1ff")
	ship=site(-93,-4)
	ship.rotation.x=-.31
	var boat=group(ship,0,.091,0)
	ball(boat,0,0,0,.437,.137,.171,"bd6036")
	drum(boat,0,.15,0,.021,.36,DARK)
	box(boat,.086,.231,0,.157,.125,.03,RED)
	box(boat,-.086,.169,0,.12,.18,.032,CREAM).rotation.z=-.18
	moon=group(self)
	moon.rotation.z=-.29
	ball(moon,2.31,0,0,.42,.42,.42,"ffc459")
	for j in 3:
		var puff=group(self,[-2.08,1.99,1.56][j],[.84,.16,1.58][j],.18)
		puff.scale=Vector3.ONE*[.8,.65,.45][j]
		for k in 3: ball(puff,(k-1)*.293,0,0,.572,.326 if k!=1 else .594,.318,MILK)

func paint_ocean(profile):
	ocean.material_override.set_shader_parameter("water",profile.PAINT[profile.skin])

func animate(t,dt,dragging):
	var blink=clampf(absf(fposmod(t,4.7)-2.35)*12.,.095,1.)
	for eye in eyes: eye.scale.z=blink
	turntable.rotation.y=spin+(.046*sin(t*.66) if not dragging else 0.)
	position.y=.062*sin(t*1.16)
	moon.rotation.z=-.31+sin(t*.75)*.085
	ship.rotation.z=sin(t*1.7)*.119
