extends "res://game/furniture.gd"

const Plan=preload("res://game/interior.gd")
var plan=Plan.new()
var pieces=[]
var foreground
var exterior
var automatic=true

const HEIGHT=5.4
const PALETTE=[
	["ffcda8","fed847f","gff9991","cf4a50"],
	["fee6b7","f5fada0","g86c7b5","357d79"],
	["aeaddb","f7472bd","g9798da","4b497b"]]
var lamps=[]
var accents=[]
var palette
var lit=true
var index
var flakes=[]
var winter_cover=[]
var last_climate=-1
const Loft=preload("res://game/loft.gd")
var mural
var painted={}
var gable
var style=0
var exposure=1.

func climate(day):
	var sky=preload("res://game/seasons.gd")
	var weather=sky.Village.weather(day)
	if last_climate==weather: return
	last_climate=weather
	for cover in winter_cover: cover.visible=weather<2
	if gable: gable.region_rect=Loft.CROWN[0 if weather<2 else 1]
	for flake in flakes:
		flake.visible=weather in [0,2,4,6,7]
		flake.material_override=mat("lffc2d7" if weather==2 else ("le38732" if weather==6 else "lfff5e8"))
		flake.scale.y=flake.scale.x*(4. if weather in [4,7] else 1.)
	window_scene(sky.picture(day,false,preload("res://assets/dusk.png")))

func window_scene(texture):
	mural.material_override.set_shader_parameter("sky",texture)

var ornament
var clock=0.

func accent(node,slot):
	accents.append([node,slot])
	return node

func change(theme):
	style=theme
	palette=PALETTE[style]
	for pair in accents: pair[0].material_override=mat(palette[pair[1]])
	mural.region_rect=Rect2(2,theme*418+3,1250,412)
	mural.material_override.set_shader_parameter("row",float(theme))
	for k in painted:
		Loft.resize(painted[k],Loft.crop(k,style,index),dimensions(k))

func lights(enabled):
	lit=enabled
	for light in lamps+warm: light.visible=lit

func dimensions(k):
	return Vector2(Plan.WIDTH[k],Plan.HEIGHT[k]) if k!=Plan.TABLE else Vector2(2.48,[1.99,2.21,2.47][index])

func fixture(k):
	var root=group(self)
	var dims=dimensions(k)
	shadow(root,0,.021,0,dims.x*1.32,Plan.FRONT[k]*2.38)
	var z=[-.22,.22,.46,0.,0.,-.19,-.01,.11,0.,0.,.05][k]
	var art=Loft.cutout(root,Loft.SUITES if k<3 else Loft.PROPS,Loft.crop(k,0,index),dims,Vector3(0,dims.y*.5,z))
	painted[k]=art
	if k==Plan.FIRE:
		glow=lamp(root,0,.83,.46,3.46,1.28)
		glow.light_color=Color("ff792d")
		flame=halo(root,0,.76,.08,1.65)
	elif k==Plan.LAMP:
		warm.append(halo(root,0,.84,.16,2.1))
		warm.append(lamp(root,0,.827,.27,2.765,1.03))
	return root

func paneling():
	mural=Loft.cutout(self,Loft.WALL,Rect2(2,3,1250,412),Vector2(14.18,5.37),Vector3(0,2.65,-2.47))
	mural.material_override=ShaderMaterial.new()
	mural.material_override.shader=preload("res://game/loft_wall.gdshader")
	mural.material_override.set_shader_parameter("mural",Loft.WALL)
	window_scene(preload("res://assets/dusk.png"))
	for x in [-6.12,6.12]:
		lamps.append(lamp(self,x,3.52,-1.4,5.2,1.9))
		warm.append(halo(self,x,3.49,-2.38,2.62))
	var pane=group(self,-1.87,2.79,-2.43)
	for j in 17:
		var d=.022+.009*(j%4)
		var flake=ball(pane,0,0,0,d,d,d,"lfff5e8")
		flake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flakes.append(flake)

var pool=MeshInstance3D.new()
var weather_wind=0.
var region_id=0

func window_pool():
	var patch=QuadMesh.new()
	patch.size=Vector2(7.9,4.26)
	pool.mesh=patch
	pool.material_override=ShaderMaterial.new()
	pool.material_override.shader=preload("res://game/window_pool.gdshader")
	pool.material_override.set_shader_parameter("phase",index*1.65)
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.rotation.x=-PI*.5
	pool.position=Vector3(-1.87,.092,.09)
	add_child(pool)

func illuminate(light,economy):
	daylight=light.sun
	weather_wind=light.wind
	pool.visible=not economy
	if gable:
		gable.modulate=light.sky.lerp(Color.WHITE,.36)*[Color.WHITE,Color("affaff"),Color("dec2ff")][region_id]
	for shader in [pool.material_override,mural.material_override]:
		shader.set_shader_parameter("evening",light.gold)
		shader.set_shader_parameter("damp",light.rain)
	pool.material_override.set_shader_parameter("sunlight",light.sun)
	pool.material_override.set_shader_parameter("azimuth",light.angle)
	mural.material_override.set_shader_parameter("wind",light.wind)

func build(i,theme,zone=0):
	index=i
	region_id=zone
	window_pool()
	plan.spots=Plan.DEFAULTS[i].duplicate()
	box(self,0,-.297,0,14.64,.551,5.69,DARK,.125)
	for k in 11:
		box(self,0,-.085,(k-5)*.501,14.19,.172,.49,[WOOD,"wb96a40","wca8551"][k%3],.027)
	box(self,0,-.267,2.765,14.82,.438,.32,WOOD,.09)
	paneling()
	if zone!=0:
		for flake in flakes:
			flake.material_override=mat("la8f8ff" if zone==1 else "lfff8ce")
			flake.scale*=.84
	for s in [-1,1]:
		box(self,s*7.04,2.66,0,.214,5.38,5.31,WOOD)
		box(self,s*6.99,2.57,2.53,.375,5.42,.413,OAK,.116)
	foreground=group(self)
	cottage(foreground)
	trim(zone)
	box(foreground,0,5.24,2.484,14.48,.286,.45,DARK)
	lamps.append(lamp(self,-.45,3.673,1.,5.,1.4))
	var rug=group(self)
	accent(ball(rug,0,.007,0,8.64,.056,3.065,RED),3)
	ball(rug,0,.026,0,8.266,.041,2.866,CREAM)
	accent(ball(rug,0,.044,0,7.944,.031,2.686,RED),2)
	for side in [-1,1]:
		for j in 11:
			drum(rug,side*(4.26-.011*(j-5)*(j-5)),.034,(j-5)*.094,.123,.031,CREAM)
	for k in Plan.NAMES.size():
		match k:
			Plan.RUG: pieces.append(rug)
			Plan.CLOCK: pieces.append(clock_case())
			Plan.ART: pieces.append(wall_art())
			_: pieces.append(fixture(k))
	arrange(plan.spots)
	change(theme)

func arrange(spots):
	for k in pieces.size():
		var p=spots[k]
		pieces[k].visible=p!=null
		if p!=null: pieces[k].position=Vector3(p.x,p.y,-2.33) if Plan.wall(k) else Vector3(p.x,0,p.y)

func roof(zone=0):
	var top=group(self)
	var crop=Loft.CROWN[0 if zone==0 and last_climate<2 else 1]
	gable=Loft.cutout(top,Loft.GABLE,crop,Vector2(16.88,3.38),Vector3(0,1.74,3.33))
	gable.modulate=[Color.WHITE,Color("affaff"),Color("dec2ff")][zone]
	halo(top,0,1.165,3.44,2.31)
	return top

func _process(dt):
	clock+=dt
	set_time(daylight,clock)
	for i in flakes.size():
		var rain=last_climate in [4,7]
		var fall=clock*(.26+.045*(i%5))*(7. if rain else 1.)+i*1.139+index*.537
		flakes[i].position.y=(1.04-fposmod(fall,2.06))*(-1. if region_id==1 else 1.)
		flakes[i].position.x=.77*sin(i*71.)+(.24*weather_wind*(fposmod(fall,2.06)-1.) if rain else .097*sin(2.*fall+i))
		flakes[i].rotation.z=.21*weather_wind if rain else 0.
	exposure=lerpf(exposure,1. if lit else 0.,1.-exp(-dt*5.))
	mural.material_override.set_shader_parameter("sun",daylight)
	mural.material_override.set_shader_parameter("lamps",exposure)
	var shade=Color("8796c1").lerp(Color("dedfff"),daylight)
	var tone=shade.lerp(Color("fff0dd").lerp(Color.WHITE,daylight),exposure)
	for k in painted:
		var light=tone
		if k==Plan.FIRE: light=tone.lerp(Color.WHITE,.66)
		if k==Plan.CHAIR: light*=seat_tint
		painted[k].modulate=light
	for k in [Plan.PLANT,Plan.BLOOM]:
		var card=painted[k]
		card.rotation.z=.018*sin(clock*1.39+k)
		card.position.x=-sin(card.rotation.z)*Plan.HEIGHT[k]*.5
	for j in lamps.size():
		lamps[j].light_energy=(1.48+.47*(1.-daylight)+.057*sin(clock*3.+index+j)+.028*cos(clock*5.+j))*exposure

# A rolled lip and drooping tips break up the straight silhouette. Both
# layers share the same branch angles so the snow rests on the needles.
func fir_mesh(snow):
	var key="fir_snow" if snow else "fir_tips"
	if shapes.has(key): return shapes[key]
	var profile=[Vector2(.03,.02),Vector2(.89,.01),Vector2(1.,.08),Vector2(.90,.27),
		Vector2(.59,.65),Vector2(.29,1.14),Vector2(.074,1.55),Vector2(.001,1.60)]
	if snow:
		profile=[Vector2(.07,.23),Vector2(.78,.22),Vector2(.94,.29),Vector2(.95,.39),
			Vector2(.83,.55),Vector2(.56,.86),Vector2(.32,1.24),Vector2(.136,1.56),
			Vector2(.075,1.65),Vector2(.001,1.69)]
	var steps=96
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in profile.size():
		var section=profile[row]
		for k in steps:
			var angle=k*TAU/steps
			var tip=.5+.5*cos(angle*9.+.65*sin(angle*4.))
			var variation=.54*tip+.25*sin(5.*angle)+.21*cos(2.*angle)
			var r=section.x*(.967+variation*.146)
			var h=section.y-section.x*section.x*(variation*.31+.058*sin(3.*angle))
			st.add_vertex(Vector3(r*cos(angle),h,r*sin(angle)))
			if row>0:
				var a=(row-1)*steps+k
				var b=(row-1)*steps+(k+1)%steps
				for idx in [a,b,a+steps,a+steps,b,b+steps]: st.add_index(idx)
	st.generate_normals()
	shapes[key]=st.commit()
	return shapes[key]

func garden():
	exterior=group(self)
	for i in 15:
		box(exterior,i-7,-.644,2.571,.987,.54,.6,["81758c","93879b","756c87"][i%3],.115)
	winter_cover.append(box(exterior,0,-.875,2.67,15.54,.24,1.9,SNOW,.115))
	for side in [-1,1]:
		var yard=group(exterior,side*7.38,-.931,3.176)
		for i in 6:
			var x=(i-2.5)*.52
			box(yard,x,.41,.3,.275,.883,.146,WOOD)
			winter_cover.append(ball(yard,x,.837,.3,.319,.177,.237,SNOW))
		box(yard,0,.441,.205,3.215,.184,.105,OAK)
		for i in 9:
			var x=(i-4)*.363
			var y=.074+.137*sin(i*4.21)
			ball(yard,x,y,.409,.817,.798,.59,"36655f")
			winter_cover.append(ball(yard,x,y+.184,.445,.803,.549,.572,SNOW))
			ball(yard,x+.048,y+.144,.743,.122,.112,.119,RED)
		for j in 3:
			var fir=group(yard,side*(.65+j*.81),0,-2.81-j*.2)
			fir.scale=Vector3.ONE*([1.,1.31,.85][j]+.054*side*sin(j*7.))
			fir.rotation.z=.04*side*cos(j*5.)
			for i in 4:
				var w=1.21-.21*i
				var tier=group(fir,0,.08+.711*i,0)
				tier.scale=Vector3(w,1.,w)
				tier.rotation.y=i*.875+j*1.23+side
				part(tier,fir_mesh(false),0,0,0,["29445a","285763","346867","467772"][i])
				winter_cover.append(part(tier,fir_mesh(true),0,0,0,["a9bde5","b6c9ee","c5d3f4","d9e5fe"][i]))
	box(exterior,5.38,-.182,3.08,3.26,.362,1.09,WOOD,.088)
	for i in 3:
		box(exterior,4.918,-.668-i*.125,3.235+i*.396,2.12+i*.235,.218,.53,WOOD)
	for i in 19:
		winter_cover.append(ball(exterior,(i-9.)*.455,-.756,3.504,.941,.388+cos(i*1.79)*.151,.972,SNOW))

# Three anchors keep gifts clear of the bed and the visitor's suitcase.
func decorate(kind,slot):
	if ornament: ornament.queue_free()
	ornament=null
	if kind<0: return
	ornament=group(self,[-3.67,1.27,4.03][slot],3.21,-1.38)
	var o=ornament
	for side in [-1,1]:
		drum(o,side*.365,.91,0,.026,1.82,GOLD)
	box(o,0,0,0,.97,.097,.66,WOOD,.038)
	match kind:
		0:
			drum(o,0,.128,0,.495,.18,GOLD)
			berry(o,0,.515,0,1.1)
			lamp(o,0,.5,.23,1.6,.55)
		1:
			box(o,0,.274,0,.74,.286,.45,"59b2a5",.055)
			for side in [-1,1]:
				ball(o,side*.236,.151,.22,.217,.217,.095,OAK)
				ball(o,side*.236,.151,.27,.086,.086,.026,GOLD)
			for k in 3:
				var x=(k-1)*.236
				var y=.55+.12*(k%2)
				for j in 5:
					ball(o,x+.112*sin(j*TAU/5),y+.112*cos(j*TAU/5),0,.136,.136,.092,MILK)
				ball(o,x,y,.076,.122,.122,.074,GOLD)
		2:
			ball(o,0,.478,0,.765,.765,.144,LIT)
			ball(o,.109,.552,.075,.619,.619,.086,"524783")
			for j in 5:
				var a=TAU*j/5.
				ball(o,.104+.081*sin(a),.534+.081*cos(a),.159,.099,.182,.06,"lfff5bb").rotation.z=-a

func activity_at(x,y):
	var actions=["bed",["food","table_flowers","stars"][index],"read","plant","","read","warm","light","","","flowers"]
	for k in [Plan.PLANT,Plan.BLOOM,Plan.LAMP,Plan.CHAIR,Plan.FIRE,Plan.TABLE,Plan.BED,Plan.BOOKS]:
		var spot=plan.spots[k]
		if spot==null: continue
		var height=y+(spot.y-.9)*.17
		if absf(spot.x-x)<Plan.WIDTH[k]*.5 and height>=-.18 and height<Plan.HEIGHT[k]+.1:
			return actions[k]
	if absf(x+1.86)<1.3 and y>1.7: return "snow"
	if x>4.45 and y<4.34: return "door"
	return ""

# Turned lanterns, edge mouldings and a scalloped, tiled cornice. Keep
# ornaments under the foreground root so they cannot hide edit handles.
func lantern(parent,x,y,z,shade):
	var body=group(parent,x,y,z)
	drum(body,0,.53,0,.051,.52,DARK)
	drum(body,0,.33,0,.57,.169,shade,.5)
	drum(body,0,.227,0,.632,.063,GOLD)
	ball(body,0,0,0,.461,.549,.461,"lffce66")
	for k in 4:
		var angle=k*PI*.5+.785
		drum(body,.246*cos(angle),-.01,.246*sin(angle),.035,.461,DARK)
	drum(body,0,-.236,0,.516,.073,shade)
	ball(body,0,-.331,0,.12,.144,.12,GOLD)
	halo(body,0,0,.32,1.66)

func trim(zone):
	var border=["w854332","w236778","w64507f"][zone]
	box(foreground,0,-.306,2.949,14.82,.288,.14,border)
	box(foreground,0,-.162,3.024,14.84,.041,.069,GOLD)
	for s in [-1,1]:
		box(foreground,s*7.039,2.678,2.796,.083,4.52,.068,"we19759")
		for y in [.31,4.965]:
			box(foreground,s*7.036,y,2.594,.594,.33,.61,border,.08)
			for dy in [-.143,.143]:
				box(foreground,s*7.036,y+dy,2.61,.621,.047,.649,GOLD)
			ball(foreground,s*7.036,y,2.919,.116,.116,.063,GOLD)
		box(foreground,s*7.428,4.68,2.495,.934,.104,.185,OAK)
		lantern(foreground,s*7.68,3.92,2.528,border)
		for j in range(3):
			var stem=group(foreground,s*(7.11+j*.166),.047,2.97)
			stem.rotation.z=-s*(.23+.28*j)
			var height=.71-.15*j
			drum(stem,0,height*.5,0,.044,height,"4c8556")
			if zone==0: daisy(stem,0,height,0,.196)
			elif zone==1:
				ball(stem,0,height,0,.239,.65,.16,["ff9377","fc6574","ffc485"][j])
				ball(stem,.08,height+.173,.071,.188,.188,.188,"ffeede")
			else: star(stem,0,height,0,.207)

func foundation(zone):
	var base=group(self)
	var shade=["w8c4b39","w246778","w68537e"][zone]
	box(base,0,-.59,.3,15.69,.316,5.97,shade,.151)
	box(base,0,-.467,.28,15.73,.091,6.08,WOOD)
	for j in range(3):
		box(base,5.41,-.466-.15*j,3.19+.374*j,2.55+.162*j,.189,.582,WOOD)
		box(base,5.41,-.44-.15*j,3.46+.374*j,2.56+.162*j,.05,.045,GOLD)
	for j in 23:
		var x=sin(j*2.4)*7.51
		var puff=cos(j*1.22)*.24
		if zone==1:
			ball(base,x,-.797+puff*.3,2.47,.89,.48,1.29,"c89373" if j%2 else "ffe3a6")
			ball(base,x,-.629,3.276,.213,.213,.213,"fff6eb")
		else:
			ball(base,x,-.75+puff,2.811,1.878,.859,1.616,"fff5fc" if j%2 else "d5dffb")
	return base

# The sleeper sits behind a raised three-dimensional quilt. The lit seam
# and fabric roll occlude the feet without masking the face or ears.
var blanket
var sleeper
func bedding(frame,tuck,breath,angle):
	if tuck<=0.:
		if sleeper: sleeper.visible=false
		if blanket: blanket.visible=false
		return
	var bed_frame=pieces[Plan.BED]
	if not sleeper:
		sleeper=Sprite3D.new()
		bed_frame.add_child(sleeper)
		sleeper.material_override=ShaderMaterial.new()
		sleeper.material_override.shader=preload("res://game/coat.gdshader")
		sleeper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blanket=group(bed_frame)
		box(blanket,0,0,.584,3.102,.623,1.579,palette[2],.285)
		box(blanket,0,.245,.194,3.064,.287,.603,CREAM,.133)
		for j in 11:
			ball(blanket,(j-5)*.26,.231,.49,.297,.116,.122,MILK)
		for k in [-1,1]:
			box(blanket,k*1.269,.312,.892,.057,.044,.727,palette[3])
	sleeper.visible=true
	blanket.visible=true
	blanket.position.y=.891+.378*tuck+.021*breath
	sleeper.rotation.x=angle
	sleeper.rotation.z=.12*tuck
	sleeper.position=Vector3(0,2.61-.391*tuck,-.239)
	sleeper.pixel_size=(2.93-.17*tuck)/frame.get_height()
	sleeper.modulate=Color.WHITE.lerp(Color("e3dcff"),tuck)
	if sleeper.texture!=frame:
		sleeper.texture=frame
		sleeper.material_override.set_shader_parameter("frame",frame)

var veranda
var roof_trim

func grow_home(level,top,zone,source):
	for old in [veranda,roof_trim]:
		if is_instance_valid(old):
			old.visible=false
			old.queue_free()
	if not level: return
	var Builder=preload("res://game/conservatory.gd")
	veranda=Builder.new()
	add_child(veranda)
	for side in [-1,1]: veranda.bay(veranda,side,level,zone)
	if exterior:
		for yard in exterior.get_children():
			if yard is Node3D and not yard is MeshInstance3D and absf(yard.position.x)>6.:
				yard.position.x=signf(yard.position.x)*(7.38+[0.,2.32,3.99][level])
	if top:
		roof_trim=Builder.new()
		top.add_child(roof_trim)
		roof_trim.top(level,zone,source)

# The resident's flowers and celestial ornaments stay with the frame when
# the landlord moves the furniture. Only the original three rooms use this.
var garland
func dress_door(animate=false):
	if index==0 or garland: return
	garland=group(foreground,0,4.9,2.95)
	for side in [-1,1]:
		var end=group(garland,side*6.98,0,0)
		for k in 9:
			var x=-side*(.08+.13*sin(k*1.41))
			var y=-.235*k
			ball(end,x,y,0,.24,.45,.18,["367065","578659","85a64c"][k%3]).rotation.z=side*(.84 if k%2 else -.62)
			if k%3==1:
				if index==1: daisy(end,x-side*.1,y,.15,.207)
				else: star(end,x-side*.1,y,.15,.19)
		for j in 3:
			var u=-side*(.49+.41*j)
			var length=.51+.34*cos(j*1.3)
			drum(end,u,-length*.5,0,.028,length,GOLD)
			if index==1:
				ball(end,u,-length,0,.196,.242,.205,"lffe194")
			else:
				star(end,u,-length,0,.22)
			halo(end,u,-length,.15,.74)
	if animate:
		garland.scale.y=.01
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(garland,"scale:y",1.,.77)

# Fasten the lamps to the moving roof, clear of the central clock tower.
func hang_beacon(top,shade,animate=false):
	var lights=group(top,0,.52,3.68)
	var glass="lff4524" if shade==1 else "l195ded"
	for side in [-1,1]:
		var frame=group(lights,side*3.64,0,0)
		drum(frame,0,.64,0,.13,1.61,DARK)
		drum(frame,0,.09,0,.72,.16,GOLD)
		ball(frame,0,.71,0,1.08,1.32,1.04,glass)
		for k in [-1,1]:
			drum(frame,.437*k,.696,.22,.065,1.04,GOLD)
			drum(frame,0,.69+.53*k,0,1.03,.125,OAK)
		drum(frame,0,1.35,0,.93,.22,"a73b46" if shade==1 else "3b477e",.56)
		ball(frame,0,1.53,0,.24,.24,.24,GOLD)
		star(frame,0,.708,.52,.29)
		var glow=halo(frame,0,.72,.65,3.46)
		if shade==2:
			var moon=glow.mesh.material.duplicate()
			moon.albedo_color=Color("339bff")
			glow.material_override=moon
		for j in 4:
			var x=side*(.66+j*.68)
			var y=.05-.12*j-.24*sin(j)
			drum(frame,x,y+.1,0,.025,.4,GOLD)
			ball(frame,x,y-.09,0,.18,.23,.18,glass)
			halo(frame,x,y-.09,.12,.83)
	if animate:
		lights.scale.y=.01
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(lights,"scale:y",1.,.82)
