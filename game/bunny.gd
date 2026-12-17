extends "res://game/spirit.gd"

# Cycles renders are orthographic. The transparent border encodes the floor
# contact point, so varying canvas widths never change the apparent size.
const HEIGHT=4.26
const CENTER=1.86
const STRIDE=1.018
const TURN=.185
const COUNTS={"idle":16,"blink":3,"tilt":12,"pet":14,"right":16,"left":16,
	"face_r":5,"face_l":5,"eat":13,"sleep":10,"read":11,"water":10,"snow":10}
const CLIPS=["idle","eat","sleep","read","water","snow"]
const PERIOD=[2.28,1.45,2.81,2.08,1.66,2.37]
static var frames={}
var image=Sprite3D.new()
var pivot=Node3D.new()
var pillow_shadow=Node3D.new()
var ground=Node3D.new()
var phase=0.
var direction=0
var turning=0.
var window_turn=0.
var distance=0.
var played=""
var frame_index=-1
var awake=0.
var light_level=1.
var previous=0
var drip=[]

func build(index):
	idx=index
	if frames.is_empty():
		for clip in COUNTS:
			var sequence=[]
			for i in COUNTS[clip]:
				sequence.append(load("res://assets/naifu/%s/%02d.png"%[clip,i]))
			frames[clip]=sequence
	add_child(pivot)
	pivot.rotation.x=-.168
	pivot.add_child(image)
	image.pixel_size=HEIGHT/528.
	image.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	image.shaded=false
	add_child(ground)
	shadow(ground,0,.018,.07,2.55,1.53)
	shadow(ground,0,.024,.118,1.41,1.05)
	add_child(pillow_shadow)
	pillow_shadow.position=Vector3(-.68,1.267,-.93)
	shadow(pillow_shadow,0,.014,0,3.9,2.54)
	for i in 3:
		drip.append(ball(self,0,0,0,.046,.065,.046,"9be4f3"))
	play_frame("idle",0)
	place(0.)

func play_frame(key,number):
	var index=clampi(number,0,COUNTS[key]-1)
	if played!=key or frame_index!=index:
		played=key
		frame_index=index
		image.texture=frames[key][index]

func direct(next,duration=6.):
	goal=next
	timer=duration
	phase=0.
	action=0
	awake=0.

func idle_for(seconds):
	previous=goal
	direct(0,seconds)

func target_x():
	if goal==4: return 3.83
	return position.x if goal==0 else POS[goal]

func play_cycle(which,progress):
	var span=COUNTS[which]-1
	var tick=roundi(span*2.*fposmod(progress,1.))
	play_frame(which,span-absi(span-tick))

func display_idle(dt):
	awake+=dt
	if awake>=2.28 and awake<3.79:
		play_cycle("tilt",(awake-2.28)/1.51)
	elif fmod(awake,3.79)>.38 and fmod(awake,3.79)<.53:
		play_frame("blink",int((fmod(awake,3.79)-.38)*20.))
	else:
		play_cycle("idle",awake/2.28)

func place(dt):
	var bedding=smoothstep(0.,1.,rest)
	var arch=sin(PI*rest)
	var tucked=played=="sleep"
	var level=2.023 if tucked else CENTER+.259*bedding
	pivot.position=Vector3(-.68*bedding,level+.535*arch,-.49*bedding)
	image.rotation.z=0. if tucked else .128*arch
	image.scale=Vector3.ONE*(.836 if tucked else 1.-.11*bedding)
	pillow_shadow.visible=tucked
	ground.visible=rest<.38
	ground.scale=Vector3.ONE*(1.-.24*arch)
	light_level=lerpf(light_level,(1. if get_parent().rooms[0].lit else .71),minf(dt*6.,1.))
	image.modulate=Color(.93,.953,1.).lerp(Color.WHITE,light_level)*Color(light_level,light_level,light_level,1.)
	for i in drip.size():
		var t=fmod(phase*2.8+float(i)/drip.size(),1.)
		drip[i].visible=played=="water" and frame_index>=6
		var lip=.678+.018*(9-frame_index)
		drip[i].position=Vector3(-1.124-.085*t,lerpf(lip,.455,t*t),.97)

func step(dt,hour,hours):
	# Keep the turn, stride and landing events in order during time acceleration.
	var count=maxi(1,ceili(dt*30.))
	for i in count:
		motion(dt/count,hour,hours/count)
	place(dt)

func motion(dt,hour,hours):
	needs=life.advance(needs,hours,action)
	clock+=dt
	var dx=target_x()-position.x
	var wants_bed=goal==2 and absf(dx)<.005 and turning<=0. and affection<=0.
	rest=move_toward(rest,1. if wants_bed else 0.,dt/.58)
	walking=false
	if window_turn>0. and (goal!=5 or affection>0.):
		window_turn=maxf(0.,window_turn-dt)
		play_frame("face_r",roundi(4.*window_turn/TURN))
	elif rest>.825:
		# Swap to the pillow pose on landing, after the climb.
		action=2
		phase+=dt
		timer-=dt
		play_cycle("sleep",phase/PERIOD[2])
		if timer<=0. and goal==2:
			var next=life.choose(needs,hour,2,idx)
			direct(next,10. if next==2 else 5.9)
	elif affection>0.:
		affection=maxf(0.,affection-dt)
		play_cycle("pet",1.-affection/1.21)
	elif rest>0.:
		play_frame("pet",roundi(12.*rest))
	elif absf(dx)>.004:
		walking=true
		action=0
		# When redirected, return to front before turning the opposite way.
		var sign_x=int(signf(dx))
		if direction!=sign_x:
			turning=maxf(0.,turning-dt)
			if turning<=0.:
				direction=sign_x
				distance=0.
		if direction==sign_x:
			turning=minf(TURN,turning+dt)
		if turning<TURN:
			play_frame("face_l" if direction<0 else "face_r",roundi(4.*turning/TURN))
		else:
			var travel=minf(absf(dx),dt*1.94)
			distance+=travel
			position.x+=direction*travel
			play_frame("right" if direction>0 else "left",roundi(distance*16./STRIDE)%16)
	elif turning>0.:
		turning=maxf(turning-dt,0.)
		play_frame("face_l" if direction<0 else "face_r",roundi(4.*turning/TURN))
		if turning<=0.: direction=0
	else:
		if goal==5 and window_turn<TURN:
			window_turn=minf(TURN,window_turn+dt)
			play_frame("face_r",roundi(4.*window_turn/TURN))
			return
		action=goal
		phase+=dt
		timer-=dt
		if goal==0:
			display_idle(dt)
		else:
			play_cycle(CLIPS[action],phase/PERIOD[action])
		if timer<=0.:
			if goal==0:
				var next=life.choose(needs,hour,previous,idx)
				direct(next,10. if next==2 else 5.9)
			else:
				idle_for(4.2)
