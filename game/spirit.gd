extends "res://game/model.gd"

const NAMES=["奶芙","栗栗","星眠"]
const KINDS=["草莓兔","围巾狐","月光猫"]
const ACTIVITIES=["散步","吃点心","睡觉","读故事","照顾花草","看雪","烤火"]
const POS=[0.,-.1,-4.45,2.1,4.56,-2.25]
var body
var head
var ears=[]
var eyes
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

const SCULPTS=[
	preload("res://assets/spirits/bunny.glb"),
	preload("res://assets/spirits/fox.glb"),
	preload("res://assets/spirits/kitten.glb")
]
const PLUSH=preload("res://game/plush.gdshader")
var cheer
var doze

func cloth(kind):
	if not materials.has(kind):
		var material=ShaderMaterial.new()
		material.shader=PLUSH
		material.set_shader_parameter("fuzz",kind=="fuzz")
		material.set_shader_parameter("shiny",kind=="glass")
		materials[kind]=material
	return materials[kind]

func build(index):
	idx=index
	body=group(self)
	head=group(body,0,1.705,.037)
	eyes=group(head)
	cheer=group(head)
	doze=group(head)
	tail=group(body,0. if idx==0 else .323,.57 if idx==0 else .42,-.456 if idx==0 else -.269)
	var anchors={"Core":body,"Head":head,"Eyes":eyes,"Cheer":cheer,"Doze":doze,"Tail":tail}
	for s in [-1,1]:
		var side="Left" if s<0 else "Right"
		var ear=group(head,s*(.362 if idx==0 else .495),.44,-.122)
		var paw=group(body,s*.503,.928,.151)
		var foot=group(body,s*.279,.219,.135)
		anchors[side+"Ear"]=ear
		anchors[side+"Arm"]=paw
		anchors[side+"Foot"]=foot
		ears.append(ear)
		paws.append(paw)
		feet.append(foot)
	var rig=SCULPTS[idx].instantiate()
	for piece in rig.get_children():
		var key=String(piece.name).trim_suffix("Fuzz")
		var fuzz=piece.name.ends_with("Fuzz")
		piece.owner=null
		rig.remove_child(piece)
		anchors[key].add_child(piece)
		piece.material_override=cloth("fuzz" if fuzz else ("glass" if key=="Eyes" else "plush"))
		if fuzz: piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.free()

	prop=berry(body,0,.83,.901,1.035)
	can=group(body,0,.685,.832)
	drum(can,0,0,0,.52,.47,"459d9c")
	drum(can,0,.24,0,.542,.048,GOLD)
	ball(can,-.367,.126,0,.152,.641,.152,"438a89").rotation.z=.8
	for i in 4: drops.append(ball(can,-.61,.2,0,.066,.107,.066,"9fe6ed"))
	book=group(body,0,.67,.783)
	for s in [-1,1]:
		box(book,s*.214,0,0,.48,.46,.09,"568e8b",.034).rotation.y=s*.36
		box(book,s*.225,.038,-.03,.42,.421,.09,CREAM,.02).rotation.y=s*.36
		box(book,s*.216,-.172,.046,.375,.012,.016,GOLD).rotation.y=s*.36
	box(book,0,0,.083,.047,.467,.051,"386963")
	for i in 5:
		var a=TAU*i/5.
		ball(book,.202+sin(a)*.035,.038+cos(a)*.035,.055-sin(a)*.015,.042,.103,.021,GOLD).rotation.z=-a
	shadow(self,0,.028,0,2.12,1.57)
	shadow(self,0,.031,.143,1.52,1.)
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
	head.rotation.z=lerp_angle(head.rotation.z,(-.32 if sleep else (.16 if visitor else .0)+.055*sin(clock*1.9))+.1*jump,minf(dt*7,1.))
	var pitch=look.y*.147
	if action==3: pitch=-.175+.039*sin(clock*1.93)
	if action==1: pitch=-.084-.093*sin(clock*5.)
	if action==2: pitch=-.22
	if visitor: pitch=.149
	head.rotation.x=lerpf(head.rotation.x,pitch+breath*.035,minf(dt*7,1.))
	head.rotation.y=lerpf(head.rotation.y,look.x*.27+sin(clock*1.6)*.085,minf(dt*7,1.))
	tail.rotation.z=sin(clock*4)*.28
	var blink=fmod(clock+idx,3.71)<.105 and clock>.18
	eyes.visible=not (sleep or happy or blink)
	doze.visible=sleep or (blink and not happy)
	cheer.visible=happy
	for i in 2:
		var side=i*2-1
		feet[i].position.z=.13+swing*side*.205
		if idx==0: ears[i].rotation.z=-side*(.046+.059*breath+.115*swing+.23*jump+(.49 if sleep else 0.))
		else: ears[i].rotation.z=-side*(.036*breath+.14*jump+.11*maxf(0.,sin(clock*3.+i)-.7))
		# Match paw positions to the near edge of each prop. A scarf takes
		# additional depth when the fox reaches forward.
		var grip=action in [1,3,4]
		var nibble=sin(clock*5.) if action==1 else 0.
		var raise=1.142+.19*nibble if action==1 else (.967 if grip else .23)
		var inward=.373 if action==1 else (.172 if action==3 else (.29 if grip else 0.))
		var reach=.151+(.174 if grip else 0.)+(.042 if grip and idx==1 else 0.)
		var ease=minf(1.,dt*12.)
		paws[i].position.z=lerpf(paws[i].position.z,reach,ease)
		paws[i].rotation.x=lerpf(paws[i].rotation.x,-raise-.5*swing*side,ease)
		paws[i].rotation.y=lerpf(paws[i].rotation.y,-side*inward,ease)
		paws[i].rotation.z=lerpf(paws[i].rotation.z,side*((-.23 if grip else .135)+3.6*jump),ease)
	prop.visible=action==1
	prop.position.y=.939+.116*sin(clock*5.)
	book.visible=action==3
	can.visible=action==4
	can.rotation.z=.41+sin(clock*2.93)*.14
	for i in 4:
		var t=fmod(clock*1.88+i*.25,1.)
		drops[i].position=Vector3(-.567-.515*t,.316-.51*t*t,.0)

func activity_label():
	if affection>0.: return "开心"
	if action==0 and not walking: return "发呆"
	return ACTIVITIES[action]
