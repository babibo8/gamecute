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
var plants=[]
var palette
var lit=true
var index
var curtain
var flakes=[]
var winter_cover=[]
var last_climate=-1

func climate(day):
	var sky=preload("res://game/seasons.gd")
	var weather=sky.Village.weather(day)
	if last_climate==weather: return
	last_climate=weather
	for cover in winter_cover: cover.visible=weather<2
	for flake in flakes:
		flake.visible=weather in [0,2,4,6,7]
		flake.material_override=mat("lffc2d7" if weather==2 else ("le38732" if weather==6 else "lfff5e8"))
		flake.scale.y=flake.scale.x*(4. if weather in [4,7] else 1.)
	if windowsill:
		windowsill.texture=sky.picture(day,false,preload("res://assets/dusk.png"))
		var h=890. if weather<2 else windowsill.texture.get_height()*.92
		windowsill.region_rect=Rect2(81 if weather<2 else 160,42 if weather<2 else 16,h*791./890.,h)
		windowsill.pixel_size=.00347*890./h

var ornament
var clock=0.

func accent(node,slot):
	accents.append([node,slot])
	return node

func change(theme):
	palette=PALETTE[theme]
	for pair in accents:
		pair[0].material_override=mat(palette[pair[1]])

func lights(enabled):
	lit=enabled
	for light in lamps+warm: light.visible=lit
	for bulb in bulbs: bulb[0].material_override=bulb[1] if lit else mat("a58d83")

func pot(parent,x,y,z,s=1.):
	var pot_root=group(parent,x,y,z)
	pot_root.scale=Vector3.ONE*s
	drum(pot_root,0,.3,0,.69,.6,"ce775b",1.34)
	drum(pot_root,0,.57,0,1.,.13,"f79970")
	drum(pot_root,0,.642,0,.81,.022,DARK)
	var leaves=group(pot_root,0,.6,0)
	plants.append(leaves)
	for i in 8:
		var t=i*TAU/8.
		var leaf=ball(leaves,sin(t)*.316,.36+(i%3)*.12,cos(t)*.28,.325,.97,.26,["6aab6d","438862","a4c65b"][i%3])
		leaf.rotation.z=-sin(t)*.68
		leaf.rotation.x=cos(t)*.55
	for i in 3:
		var bloom=group(leaves,(i-1)*.33,1.06+.25*(i%2),.09)
		for j in 5:
			ball(bloom,sin(j*1.257)*.123,cos(j*1.257)*.123,0,.174,.174,.113,MILK)
		ball(bloom,0,0,.09,.122,.122,.07,GOLD)
	return pot_root

func pendant(x,y,z):
	drum(self,x,(y+HEIGHT)/2,z,.045,HEIGHT-y,DARK)
	drum(self,x,y+.123,z,.185,.22,GOLD)
	accent(drum(self,x,y-.15,z,1.17,.5,RED,.51),3)
	for j in 12:
		var a=j*TAU/12.
		accent(ball(self,x+.433*sin(a),y-.211,z+.433*cos(a),.329,.501,.331,RED),3)
		ball(self,x+.541*sin(a),y-.416,z+.541*cos(a),.152,.103,.148,CREAM)
	drum(self,x,y+.071,z,.684,.07,GOLD)
	switched(drum(self,x,y-.393,z,1.193,.069,LIT))
	switched(ball(self,x,y-.415,z,.42,.302,.42,LIT))
	warm.append(halo(self,x,y-.527,z+.62,2.37))
	lamps.append(lamp(self,x,y-.61,z,5.2,1.9))

func window_pane(x):
	var frame=group(self,x,2.94,-2.46)
	box(frame,0,0,0,3.03,3.38,.19,OAK,.18)
	box(frame,0,0,.125,2.77,3.08,.12,"6e90ce",.11)
	window_view(frame)
	ball(frame,.59,.68,.238,.63,.63,.055,"lffe6a3")
	for j in 21:
		var d=.018+.009*(j%4)
		var flake=ball(frame,0,0,.298,d,d,d,"lfff5e8")
		flake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flakes.append(flake)
	box(frame,0,0,.358,.11,3.09,.13,WOOD)
	box(frame,0,.163,.358,2.81,.109,.13,WOOD)
	box(frame,0,-1.62,.31,3.49,.16,.69,WOOD)
	curtain=group(frame,0,1.66,.451)
	for k in [-1,1]:
		for j in 3:
			accent(ball(curtain,k*(1.15+.16*j),-1.49,.09*sin(j*2.),.354,3.25,.28,RED),1)
		box(curtain,k*1.32,-1.88,.13,.72,.181,.19,GOLD)
	box(frame,0,1.68,.53,3.6,.15,.18,DARK)

func bed():
	var b=group(self,-5.13,0,-.917)
	shadow(b,0,.006,0,4.35,3.53)
	for s in [-1,1]:
		for t in [-1,1]:
			box(b,s*1.39,.34,t*1.19,.19,.68,.19,OAK)
			ball(b,s*1.39,.692,t*1.19,.29,.28,.29,WOOD)
	box(b,0,.485,0,3.11,.34,2.73,WOOD,.134)
	accent(box(b,0,1.36,-1.25,3.21,1.99,.35,RED,.165),3)
	box(b,0,.84,0,3.,.45,2.68,MILK,.21)
	for s in [-1,1]:
		box(b,s*.661,1.312,-.8,1.28,.79,.57,CREAM,.24).rotation.x=-.21
	accent(box(b,0,1.,.438,3.17,.59,1.94,RED,.235),2)
	box(b,0,1.29,-.176,3.15,.24,.36,CREAM,.12)
	if index==0: berry(b,0,2.09,-1.,1.56)
	elif index==1:
		for i in 6:
			ball(b,.313*cos(i*PI/3),2.12+.313*sin(i*PI/3),-.98,.43,.43,.22,CREAM)
		ball(b,0,2.12,-.824,.45,.45,.22,GOLD)
	else:
		ball(b,0,2.11,-.98,.94,.89,.24,LIT)
		accent(ball(b,.154,2.206,-.867,.757,.733,.19,DARK),3)

	upholstered(b)
	return b

func shelves(x):
	var rack=group(self,x,0,-2.03)
	for j in 2:
		var y=2.27+1.22*j
		box(rack,0,y,0,2.75,.162,.86,WOOD)
		for i in 5:
			var h=.575+.18*sin(8.*i+j)
			box(rack,-1.01+i*.212,y+.086+h*.5,0,.19,h,.45,["6b9688","cd6555","e6ab58","46858e","f8daa0"][i])
			box(rack,-1.01+i*.212,y+.217,.24,.165,.051,.04,GOLD)
		if j: pot(rack,.726,y+.081,0,.63)
		else:
			for i in 2:
				drum(rack,.44+i*.55,y+.339,0,.432,.505,[RED,"e49747"][i])
				drum(rack,.44+i*.55,y+.619,0,.47,.086,CREAM)
				ball(rack,.44+i*.55,y+.351,.212,.24,.176,.04,CREAM)
	box(rack,0,.74,.31,2.82,1.42,1.39,OAK,.102)
	box(rack,0,1.46,.31,3.04,.17,1.48,WOOD)
	for s in [-1,1]:
		accent(box(rack,s*.675,.814,1.018,1.28,1.052,.1,RED),3)
		ball(rack,s*.28,.821,1.105,.15,.15,.15,GOLD)

	cabinet(rack)
	return rack

func bake():
	var table=group(self,-.34,0,-.88)
	shadow(table,0,.012,0,3.53,2.69)
	drum(table,0,.18,0,1.25,.27,OAK,.77)
	drum(table,0,.61,0,.52,.972,WOOD)
	drum(table,0,1.041,0,2.87,.161,OAK)
	drum(table,0,1.145,0,2.92,.126,WOOD)
	if index==1:
		for i in 3:
			pot(table,(i-1)*.777,1.22,0,.664 if i==1 else .514)
		return table
	if index==2:
		for i in [-1,1]:
			box(table,i*.35,1.836,0,.098,1.372,.097,WOOD).rotation.z=i*.49
		var scope=group(table,0,2.55,0)
		scope.rotation.z=-1.139
		drum(scope,0,0,0,.389,1.64,"2d475f",1.327)
		for s in [-1,1]: drum(scope,0,s*.724,0,.55,.16,GOLD)
		ball(scope,0,.832,0,.48,.12,.48,"80c3ec")
		return table
	drum(table,-.336,1.254,0,1.537,.078,CREAM)
	drum(table,-.336,1.474,0,1.208,.391,"e7a464")
	drum(table,-.336,1.509,0,1.225,.087,"f77c81")
	drum(table,-.336,1.691,0,1.251,.091,MILK)
	for i in 9:
		ball(table,-.336+sin(i*.698)*.49,1.76,cos(i*.698)*.49,.278,.225,.27,MILK)
	berry(table,-.336,1.958,0,.98)
	accent(drum(table,.765,1.438,0,.474,.448,LEAF),3)
	drum(table,.765,1.669,0,.434,.02,"6e3b25")
	ball(table,1.013,1.435,0,.264,.258,.086,CREAM)

	return table

func door():
	var d=group(self,5.55,0,-2.34)
	box(d,0,1.89,0,2.22,3.94,.28,DARK,.132)
	for i in 6:
		box(d,(i-2.5)*.31,1.798,.178,.301,3.589,.186,WOOD,.024)
	for j in [1.666,3.417]:
		box(d,0,j,.308,1.889,.152,.151,OAK)
	for k in 2:
		drum(d,0,2.548,.38+k*.06,1.268-k*.201,.163,[OAK,"7698c5"][k]).rotation.x=PI*.5
	box(d,0,2.548,.566,1.051,.083,.082,CREAM)
	box(d,0,2.548,.566,.082,1.051,.082,CREAM)
	ball(d,-.635,1.322,.416,.24,.24,.24,GOLD)
	for s in [-1,1]:
		box(d,s*.995,1.924,.157,.166,3.947,.203,OAK)
		ball(d,s*.995,3.731,.296,.102,.102,.062,GOLD)
	for j in 10:
		var a=j*TAU/10.
		ball(d,.59*cos(a),2.548+.59*sin(a),.491,.073,.073,.041,GOLD)
	sprig(d,.169,3.412,.451,.623,-.91)
	sprig(d,-.169,3.412,.451,.623,.91)
	box(d,0,.048,1.28,2.191,.088,1.518,"fce6847")

func build(i,theme,zone=0):
	index=i
	plan.spots=Plan.DEFAULTS[i].duplicate()
	box(self,0,-.297,0,14.64,.551,5.69,DARK,.125)
	for k in 11:
		box(self,0,-.085,(k-5)*.501,14.19,.172,.49,[WOOD,"wb96a40","wca8551"][k%3],.027)
	box(self,0,-.267,2.765,14.82,.438,.32,WOOD,.09)
	for j in 26:
		accent(box(self,(j-12.5)*.55,2.636,-2.654,.549,5.36,.222,CREAM,.021),0)
	box(self,0,.262,-2.464,14.28,.52,.21,OAK)
	for s in [-1,1]:
		box(self,s*7.04,2.66,0,.214,5.38,5.31,WOOD)
		for z in [-2.39,2.53]:
			box(self,s*6.99,2.57,z,.375,5.42,.413,OAK,.116)
			box(self,s*6.99,.357,z,.491,.669,.498,WOOD)
	box(self,0,5.135,-2.354,14.29,.344,.42,OAK)
	foreground=group(self)
	cottage(foreground)
	trim(zone)
	box(foreground,0,5.181,2.484,14.48,.366,.45,WOOD)
	var last=Vector2(-6.42,5.03)
	for j in 25:
		var x=(j-12)*.513
		var y=5.03-.296*absf(sin((j+.5)*PI/8.33))
		var point=Vector2(x,y)
		var center=(point+last)*.5
		box(foreground,center.x,center.y,2.441,last.distance_to(point)+.016,.028,.028,DARK).rotation.z=(point-last).angle()
		last=point
		if j%4==0: star(foreground,x,y-.084,2.47,.134)
		else: ball(foreground,x,y-.045,2.47,.112,.174,.112,"lffe590" if j%2 else "lffb055")
		halo(foreground,x,y-.081,2.578,.858)
	window_pane(-1.35)
	door()
	pendant(-5.12,4.34,-.47)
	pendant(4.33,4.362,-.46)
	lamps.append(lamp(self,-.45,3.673,1.,5.,1.4))
	var rug=group(self)
	accent(ball(rug,0,.007,0,8.64,.056,3.065,RED),3)
	ball(rug,0,.026,0,8.266,.041,2.866,CREAM)
	accent(ball(rug,0,.044,0,7.944,.031,2.686,RED),2)
	for side in [-1,1]:
		for j in 11:
			drum(rug,side*(4.26-.011*(j-5)*(j-5)),.034,(j-5)*.094,.123,.031,CREAM)
	pieces=[bed(),bake(),shelves(2.11),pot(self,0,0,0,.538),rug,chair(),hearth(),mushroom(),clock_case(),wall_art(),pot(self,0,0,0,.916)]
	pieces[Plan.TABLE].scale=Vector3(.84,.95,.84)
	arrange(plan.spots)
	change(theme)

func arrange(spots):
	for k in pieces.size():
		var p=spots[k]
		pieces[k].visible=p!=null
		if p!=null: pieces[k].position=Vector3(p.x,p.y,-2.33) if Plan.wall(k) else Vector3(p.x,0,p.y)

func roof(zone=0):
	var top=group(self)
	var tile=["wb94c42","w207080","w665095"][zone]
	var lip=["wd7734a","w45aca9","wa47ac2"][zone]
	var icing=["eaf1ff","9ce6d6","f1dbff"][zone]
	for s in [-1,1]:
		var wing=group(top,s*3.819,.54,0)
		wing.rotation.z=-s*.188
		box(wing,0,0,0,7.967,.495,6.45,tile,.141)
		for i in 10:
			box(wing,(i-4.5)*.781,.245,0,.85,.377,6.706,tile,.186)
		# Rounded banks and exposed tile courses break up the flat gable.
		winter_cover.append(box(wing,0,.456,-.51,7.91,.195,5.56,icing,.092))
		for n in 12:
			var x=(n-5.5)*.66
			box(wing,x,.396,2.46,.691,.209,1.192,tile if n%2 else lip,.09)
			winter_cover.append(ball(wing,x,.52,2.226+.133*sin(n*1.82),1.134,.28+.089*cos(n*2.8),1.45,icing))
			winter_cover.append(ball(wing,x,.54,-2.832,1.163,.269+.152*cos(n*2.11),.973,icing))
		for j in 17:
			winter_cover.append(ball(wing,(j-8.)*.469,.46,2.951,.9,.36+sin(j*3.7)*.196,.357,icing))
			var x=(j-8.)*.463
			ball(wing,x,.106,3.313,.558,.349,.19,lip if j%2 else tile)
			ball(wing,x,.113,3.402,.107,.107,.086,GOLD)
			if j%3==1:
				drum(wing,x,-.338,3.243,.026,.316,DARK)
				ball(wing,x,-.536,3.243,.129,.179,.129,LIT)
				halo(wing,x,-.539,3.31,.67)
		box(wing,0,-.036,3.423,7.929,.074,.099,GOLD)
		lantern(wing,s*3.675,-.969,3.33,tile)
		box(wing,0,-.13,3.192,7.87,.28,.232,WOOD)
	winter_cover.append(ball(top,0,1.362,-.259,1.74,.496,6.29,icing))
	box(top,0,.468,2.54,6.671,1.25,.159,OAK)
	for i in 3:
		box(top,0,.919-i*.39,2.61,3.37+4.28*i,.401,.149,WOOD)
	for i in 6:
		box(top,4.96,1.015+i*.247,-1.03,1.11,.235,.926,"ac5544")
	box(top,4.96,2.37,-1.03,1.32,.244,1.14,OAK)
	winter_cover.append(box(top,4.96,2.52,-1.03,1.34,.135,1.165,icing))
	for side in [-1,1]:
		for j in 3:
			var x=side*(.91+.364*j)
			var y=.9-.149*j
			box(top,x,y,3.485,.38,.172,.184,GOLD).rotation.z=-side*.37
			ball(top,x,y-.212,3.53,.118,.118,.127,LIT)
	var signboard=group(top,0,.455,3.451)
	drum(signboard,0,0,0,1.313,.19,DARK).rotation.x=PI*.5
	drum(signboard,0,0,.085,1.133,.181,GOLD).rotation.x=PI*.5
	drum(signboard,0,0,.169,1.008,.115,tile).rotation.x=PI*.5
	ball(signboard,0,-.129,.26,.52,.399,.129,CREAM)
	for j in 4:
		ball(signboard,(j-1.5)*.177,.158-.089*abs(j-1.5),.259,.138,.185,.121,CREAM)
	return top

func _process(dt):
	clock+=dt
	set_time(daylight,clock)
	for i in flakes.size():
		var fall=clock*(.26+.045*(i%5))+i*1.139
		flakes[i].position.y=1.49-fposmod(fall,2.98)
		flakes[i].position.x=1.15*sin(i*71.)+.137*sin(2.*fall+i)
	for i in plants.size(): plants[i].rotation.z=.048*sin(clock*1.65+i)
	if curtain: curtain.rotation.z=.019*sin(clock*1.39)
	if lamps.size()>1: lamps[0].light_energy=1.9+.101*sin(clock*3.)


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
	if absf(x+1.35)<1.64 and y>1.79: return "snow"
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
