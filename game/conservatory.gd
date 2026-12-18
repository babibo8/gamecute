extends "res://game/furniture.gd"

# The central structure and furniture coordinates stay unchanged. Each wing
# has its own decking, railing, bay windows and a separate roof above it.
var dial_hour
var dial_minute
var source

func flower_box(parent,x,y,z,width):
	var tray=group(parent,x,y,z)
	box(tray,0,0,0,width,.31,.46,"w9e4d32",.09)
	box(tray,0,.134,0,width+.08,.094,.51,GOLD,.04)
	var n=roundi(width/.33)
	for i in n:
		var px=(float(i)-(n-1)*.5)*.33
		ball(tray,px,.267,0,.47,.397,.42,["52814e","74a249","537456"][i%3])
		for j in 2:
			var h=.32+.19*j+.09*sin(4.*i)
			var color=["ff7286","fff3c0","ff4055","ffaf78"][posmod(i+j*2,4)]
			var dx=px+.132*(j-.5)
			for k in 5:
				var a=TAU*k/5.
				ball(tray,dx+.079*sin(a),h+.079*cos(a),.192,.123,.132,.099,color)
			ball(tray,dx,h,.255,.106,.106,.092,"ffca45")

func bay(parent,side,stage,zone):
	var width=2.27 if stage==1 else 3.92
	var center=side*(7.11+width*.5)
	var wing=group(parent,center,0,0)
	var paint=["w43897a","w3386a8","w9167ab"][zone]
	var w=width*.5
	box(wing,0,-.31,0,width+.19,.51,5.51,DARK)
	for j in 10: box(wing,0,-.074,j*.516-2.32,width+.09,.16,.5,WOOD)
	box(wing,0,-.243,2.758,width+.18,.44,.39,paint)
	box(wing,0,-.127,2.977,width+.2,.056,.048,GOLD)
	for k in [-1,1]:
		box(wing,side*w,2.53,k*2.43,.216,5.31,.24,OAK)
		box(wing,side*w,.42,k*2.43,.335,.79,.32,paint)
		box(wing,side*w,.85,k*2.43,.363,.11,.365,GOLD)
	box(wing,0,5.084,2.43,width+.22,.376,.372,paint)
	box(wing,0,4.936,2.639,width+.28,.077,.072,GOLD)
	var n=3 if stage==1 else 5
	for j in n+1:
		var x=width*(float(j)/n-.5)
		box(wing,x,2.51,-2.15,.098,5.15,.13,CREAM)
		if j<n:
			var px=x+width/n*.5
			box(wing,px,2.42,-2.325,width/n,4.77,.114,["f8c385","ffd3a0","ffce94"][j%3])
			for h in [1.7,3.46]: box(wing,px,h,-2.09,width/n,.078,.12,WOOD)
	for j in 3:
		var x=side*(w-.23-j*.41)
		sprig(wing,x,.23,-.48,1.84+.48*sin(3.*j+side),side*(.04+.24*j))
		drum(wing,x,.31,-.48,.56,.64,paint,.79)
	if stage==2:
		# Reading nook with quilted cushioning and a tiny pedestal tea table.
		var bench=group(wing,-side*.65,.06,-.47)
		box(bench,0,.58,-.44,1.88,1.19,.34,paint,.15)
		box(bench,0,.42,0,2.02,.33,1.07,OAK,.1)
		box(bench,0,.705,0,1.89,.343,1.06,"ff6ba67",.154)
		for k in [-1,1]:
			box(bench,.99*k,.88,0,.206,.587,1.12,paint,.088)
			box(bench,k*.832,.24,0,.157,.59,.157,OAK)
			box(bench,k*.498,1.25,-.238,.772,.734,.264,"ff9e3a9",.121).rotation.z=k*.23
		drum(wing,.19,.56,1.2,.18,1.05,WOOD)
		drum(wing,.19,1.1,1.2,1.27,.139,OAK)
		berry(wing,.17,1.3,1.2,.44)
	for j in range(n+2):
		var x=(float(j)/(n+1)-.5)*width
		drum(wing,x,.54,2.45,.082,1.12,CREAM)
		ball(wing,x,.72,2.45,.153,.202,.147,GOLD)
	box(wing,0,1.11,2.45,width+.15,.148,.22,CREAM)
	flower_box(wing,0,.47,2.776,width*.88)
	for j in n:
		var x=width*(float(j+.5)/n-.5)
		var drop=.27+sin(PI*(j+.5)/n)*.44
		drum(wing,x,4.914-drop*.5,2.54,.032,drop,GOLD)
		ball(wing,x,4.914-drop,2.53,.127,.163,.14,LIT)
		halo(wing,x,4.914-drop,2.67,.83)
	for j in 5:
		var x=side*(w-.11-.166*cos(1.6*j))
		var y=4.88-j*.384
		sprig(wing,x,y,2.747,.84,PI+side*.43)
		var rose=group(wing,x,y,2.86)
		rose.scale=Vector3.ONE*(1.-j*.097)
		for k in 6:
			var a=TAU*k/6.
			ball(rose,.133*sin(a),.133*cos(a),.089,.21,.24,.17,"ec3e5f" if j%2 else "ff829b")
		ball(rose,0,0,.176,.272,.252,.14,"ffb193")
		ball(rose,0,0,.229,.134,.145,.132,"ffd357")
	if stage==2:
		lamp(wing,0,3.19,1.13,3.76,.68)
		star(wing,0,3.654,1.22,.34)
		halo(wing,0,3.58,1.67,2.72)

func top(stage,zone,g):
	source=g
	var paint=["w328078","w257399","w705392"][zone]
	var width=2.27 if stage==1 else 3.92
	for side in [-1,1]:
		var canopy=group(self,side*(7.07+width*.5),.32,0.)
		for j in 9:
			var frac=j/8.
			var x=(frac-.5)*(width+.39)
			var y=.12+sin(frac*PI)*(.55 if stage==1 else 1.09)
			box(canopy,x,y,0,width/8.+.22,.26,5.89,paint if j%2 else "w469f8c",.12).rotation.z=cos(PI*frac)*.49
			# Fit stained glass and its mullions below the curved copper canopy.
			box(canopy,x,y*.5,2.61,(width+.39)/8.+.022,y,.13,"lffb854" if j%2 else "ffdf91")
			box(canopy,x,y*.5,2.712,.049,y,.07,OAK)
			ball(canopy,x,y,2.969,.159,.164,.129,GOLD)
		drum(canopy,0,.37,2.844,.741,.16,paint).rotation.x=PI*.5
		star(canopy,0,.371,2.987,.245)
		halo(canopy,0,.366,3.12,1.11)
		box(canopy,0,-.031,2.802,width+.72,.236,.292,OAK)
		box(canopy,0,.05,2.974,width+.74,.064,.052,GOLD)
		if stage==2:
			drum(canopy,0,1.699,0,.129,.843,GOLD)
			ball(canopy,0,2.12,0,.301,.391,.307,GOLD)
	if stage<2: return
	var tower=group(self,0,2.90,1.08)
	box(tower,0,-.49,0,2.754,3.61,2.645,OAK,.18)
	for side in [-1,1]:
		box(tower,1.273*side,-.46,1.28,.141,3.51,.158,GOLD)
		box(tower,1.13*side,-.46,1.32,.094,3.51,.12,paint)
	box(tower,0,-1.145,1.33,2.91,.123,.22,GOLD)
	for j in 8:
		var w=3.45-.37*j
		box(tower,0,1.22+j*.183,0,w,.246,w,paint,.119)
		if j%2==0: box(tower,0,1.164+j*.183,0,w+.02,.062,w+.02,GOLD,.027)
	ball(tower,0,2.889,0,.424,.51,.424,GOLD)
	for k in 3:
		drum(tower,0,.069,1.39+k*.095,2.261-.243*k,.187,[DARK,GOLD,"lffe1a2"][k]).rotation.x=PI*.5
	for j in 12:
		var a=TAU*j/12.
		box(tower,.738*sin(a),.069+.738*cos(a),1.691,.052,.183,.06,DARK).rotation.z=-a
	dial_hour=group(tower,0,.069,1.784)
	dial_minute=group(tower,0,.069,1.813)
	box(dial_hour,0,.242,0,.114,.551,.062,DARK)
	box(dial_minute,0,.308,0,.077,.685,.061,DARK)
	ball(tower,0,.069,1.924,.173,.173,.099,GOLD)

# Keep the join against the central wall fixed as each wing opens.
func unfold(delay):
	for part in get_children():
		var tween=part.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		if part.position.x==0:
			tween.tween_property(part,"position:y",part.position.y,.54).from(part.position.y-2.1).set_delay(delay+.12)
		else:
			var start=signf(part.position.x)*7.1
			tween.tween_property(part,"position:x",part.position.x,.52).from(start).set_delay(delay)
			tween.tween_property(part,"scale:x",1.,.52).from(.015).set_delay(delay)

func _process(_dt):
	if dial_hour and is_instance_valid(source):
		dial_hour.rotation.z=-source.hour*TAU/12.
		dial_minute.rotation.z=-source.hour*TAU
