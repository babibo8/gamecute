extends "res://game/model.gd"

const NAMES=["奶芙","栗栗","星眠"]
const KINDS=["草莓兔","围巾狐","月光猫"]
const ACTIVITIES=["散步","吃点心","睡觉","读故事","照顾花草","看雪"]
const COATS=["ffff2db","fee8745","f626495"]
const POS=[0.,-.1,-4.45,2.1,4.56,-2.25]
var body
var head
var ears=[]
var eyes=[]
var paws=[]
var feet=[]
var tail
var prop
var book
var idx:int
var life=ClassDB.instantiate("SpiritLife")
var needs=Vector3(64,73,81)
var action=0
var goal=0
var visitor=false
var clock=0.
var timer=4.
var affection=0.
var facing=0.
var walking=false
var look=Vector2.ZERO
var rest=0.
var can
var drops=[]

func build(index):
	idx=index
	var coat=COATS[idx]
	var white="ffff4e4"
	body=group(self)
	ball(body,0,.76,0,1.13,1.18,.96,coat)
	ball(body,0,.74,.235,.91,.97,.58,white)
	head=group(body,0,1.66,.055)
	ball(head,0,0,0,1.77,1.44,1.42,coat)
	for sign_x in [-1,1]:
		var e=group(head,sign_x*.41,.49,-.04)
		ears.append(e)
		if idx==0:
			ball(e,0,.44,0,.46,1.32,.42,coat)
			ball(e,0,.47,.087,.295,1.02,.28,"ff8b2ac")
		else:
			e.rotation.z=-sign_x*.3
			drum(e,0,.245,0,.78,.88,coat,.06)
			drum(e,0,.20,.175,.47,.61,"ff0a09b",.06)
			ball(head,sign_x*.42,-.23,.12,.96,.72,1.02,white if idx==1 else coat)
		var eye=group(head,sign_x*.32,.004,.666)
		eyes.append(eye)
		ball(eye,0,0,0,.143,.17,.11,INK)
		ball(eye,-.018,.034,.051,.048,.053,.028,"lfff8d8")
		ball(head,sign_x*.52,-.142,.56,.216,.102,.07,"ffa997f").rotation.y=sign_x*.58
		ball(head,sign_x*.087,-.15,.697,.052,.135,.036,INK).rotation.z=-sign_x*.76
		var paw=group(body,sign_x*.47,.94,.145)
		ball(paw,0,-.22,.08,.348,.6,.39,coat)
		paws.append(paw)
		feet.append(ball(body,sign_x*.306,.215,.139,.49,.42,.66,coat))
	ball(head,0,-.077,.724,.15,.095,.081,INK)
	if idx==0:
		tail=ball(body,0,.54,-.51,.48,.49,.49,white)
		for s in [-1,1]:
			ball(head,.53+s*.145,.59,.365,.34,.255,.16,RED).rotation.z=s*.46
		berry(head,.53,.59,.46,.46)
		drum(body,0,.97,0,1.12,.26,"ge74959",.9)
		drum(body,0,.54,0,1.27,.61,"gf57878",.73)
	elif idx==1:
		tail=group(body,.43,.4,-.24)
		ball(tail,.37,.25,0,1.22,.61,.58,coat).rotation.z=.56
		ball(tail,.82,.54,0,.52,.47,.47,white)
		ball(body,0,1.,0,1.35,.39,1.21,"f248988")
		box(body,.23,.72,.576,.27,.65,.12,"f31afb0").rotation.z=.23
	else:
		tail=ball(body,.66,.63,-.27,.34,1.4,.35,coat)
		ball(body,0,1,0,1.27,.3,1.19,"fc85354")
		ball(body,0,.84,.6,.21,.21,.21,GOLD)
		for i in 5:
			ball(head,.22+sin(i*TAU/5)*.086,.43+cos(i*TAU/5)*.086,.539,.093,.216,.075,GOLD).rotation.z=-i*TAU/5
	prop=berry(body,0,.83,.72,.91)
	can=group(body,0,.66,.75)
	drum(can,0,0,0,.52,.47,"459d9c")
	drum(can,0,.24,0,.542,.048,GOLD)
	ball(can,-.367,.126,0,.152,.641,.152,"438a89").rotation.z=.8
	for i in 4: drops.append(ball(can,-.61,.2,0,.066,.107,.066,"9fe6ed"))
	book=group(body,0,.67,.69)
	for s in [-1,1]:
		box(book,s*.214,0,0,.48,.46,.09,"568e8b",.034).rotation.y=s*.36
		box(book,s*.225,.038,-.03,.42,.421,.09,CREAM,.02).rotation.y=s*.36
	shadow(self,0,.021,0,2.26,1.65)
	animate(0.)

func target_x():
	return 6.12 if visitor else POS[goal]

func direct(next,duration=6.):
	goal=next
	timer=duration
	action=0

func step(dt,hour,hours):
	if not visitor:
		needs=life.advance(needs,hours,action)
		walking=absf(position.x-target_x())>.01
		if walking:
			action=0
			position.x=move_toward(position.x,target_x(),dt*1.94)
		else:
			action=goal
			timer-=dt
			if timer<=0:
				var next=life.choose(needs,hour,goal,idx)
				direct(next,10. if next==2 else 5.+idx)
	animate(dt)

func animate(dt):
	clock+=dt
	affection=maxf(0,affection-dt)
	var sleep=action==2 and affection<=0
	var happy=affection>0
	var swing=sin(clock*10.) if walking else 0.
	var breath=sin(clock*(2.25 if sleep else 3.6))
	var jump=absf(sin(affection*6.))*minf(.28,affection) if happy else 0.
	var turn=signf(target_x()-position.x)*.96 if walking else (-.28 if visitor else .05)
	facing=lerp_angle(facing,turn,minf(dt*7.,1.))
	if action==5: facing=lerp_angle(facing,-2.25,minf(dt*14,1.))
	if action==4: facing=lerp_angle(facing,-.84,minf(dt*16,1.))
	body.rotation.y=facing
	rest=move_toward(rest,1. if action==2 else 0.,dt*2.15)
	body.position.z=-1.64*rest
	body.position.x=.235*rest
	body.rotation.z=rest*1.04
	body.position.y=.014+absf(swing)*.13+jump+1.299*rest+.411*sin(PI*rest)
	body.scale.y=lerpf(body.scale.y,(.76 if sleep else 1.)+.014*breath,minf(dt*8,1.))
	head.rotation.z=lerp_angle(head.rotation.z,(-.32 if sleep else .055*sin(clock*1.9))+.1*jump,minf(dt*7,1.))
	head.rotation.x=lerpf(head.rotation.x,(-.27 if action in [1,2,3] else look.y*.18)+breath*.035,minf(dt*7,1.))
	head.rotation.y=lerpf(head.rotation.y,look.x*.27+sin(clock*1.6)*.085,minf(dt*7,1.))
	tail.rotation.z=sin(clock*4)*.28
	for i in 2:
		var side=i*2-1
		eyes[i].scale.y=.12 if sleep or happy or fmod(clock+idx,3.71)<.108 else 1.
		feet[i].position.z=.13+swing*side*.205
		if idx==0: ears[i].rotation.z=-side*(.183+.069*breath+.15*swing+.19*jump+(.63 if sleep else 0.))
		var raise=1.21 if action in [1,3] else (.87 if action==4 else .23)
		paws[i].rotation.x=lerpf(paws[i].rotation.x,-raise-.5*swing*side,minf(1.,dt*10))
		paws[i].rotation.z=side*((-.39 if action in [1,3,4] else .18)+3.6*jump)
	prop.visible=action==1
	prop.position.y=.93+.102*sin(clock*6.)
	book.visible=action==3
	can.visible=action==4
	can.rotation.z=.41+sin(clock*2.93)*.14
	for i in 4:
		var t=fmod(clock*1.88+i*.25,1.)
		drops[i].position=Vector3(-.567-.515*t,.316-.51*t*t,.0)
