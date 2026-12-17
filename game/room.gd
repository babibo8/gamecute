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
	drum(self,x,(y+HEIGHT+.63)/2,z,.045,HEIGHT+.63-y,DARK)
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

func build(i,theme):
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

func roof():
	var top=group(self)
	for s in [-1,1]:
		var wing=group(top,s*3.819,.54,0)
		wing.rotation.z=-s*.188
		box(wing,0,0,0,7.967,.495,6.45,"w843a31",.141)
		for i in 10:
			box(wing,(i-4.5)*.781,.245,0,.85,.377,6.706,"wb94c42",.186)
		box(wing,0,.54,-.15,7.964,.364,6.169,"c2cfea",.176)
		for j in 17:
			ball(wing,(j-8.)*.469,.46,2.951,.9,.36+sin(j*3.7)*.196,.357,"d7e1fd")
		box(wing,0,-.13,3.192,7.87,.28,.232,WOOD)
	box(top,0,.468,2.54,6.671,1.25,.159,OAK)
	for i in 3:
		box(top,0,.919-i*.39,2.61,3.37+4.28*i,.401,.149,WOOD)
	for i in 6:
		box(top,4.96,1.015+i*.247,-1.03,1.11,.235,.926,"ac5544")
	box(top,4.96,2.37,-1.03,1.32,.244,1.14,OAK)
	box(top,4.96,2.52,-1.03,1.34,.135,1.165,SNOW)
	var signboard=group(top,0,.455,3.451)
	drum(signboard,0,0,0,1.313,.19,DARK).rotation.x=PI*.5
	drum(signboard,0,0,.085,1.133,.181,GOLD).rotation.x=PI*.5
	drum(signboard,0,0,.169,1.008,.115,"a74433").rotation.x=PI*.5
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
	box(exterior,0,-.875,2.67,15.54,.24,1.9,SNOW,.115)
	for side in [-1,1]:
		var yard=group(exterior,side*7.38,-.931,3.176)
		for i in 6:
			var x=(i-2.5)*.52
			box(yard,x,.41,.3,.275,.883,.146,WOOD)
			ball(yard,x,.837,.3,.319,.177,.237,SNOW)
		box(yard,0,.441,.205,3.215,.184,.105,OAK)
		for i in 9:
			var x=(i-4)*.363
			var y=.074+.137*sin(i*4.21)
			ball(yard,x,y,.409,.817,.798,.59,"36655f")
			ball(yard,x,y+.184,.445,.803,.549,.572,SNOW)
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
				part(tier,fir_mesh(true),0,0,0,["a9bde5","b6c9ee","c5d3f4","d9e5fe"][i])
	box(exterior,5.38,-.182,3.08,3.26,.362,1.09,WOOD,.088)
	for i in 3:
		box(exterior,4.918,-.668-i*.125,3.235+i*.396,2.12+i*.235,.218,.53,WOOD)
	for i in 19:
		ball(exterior,(i-9.)*.455,-.756,3.504,.941,.388+cos(i*1.79)*.151,.972,SNOW)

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
