extends "res://game/spirit.gd"

# Cycles renders are orthographic. The transparent border encodes the floor
# contact point, so varying canvas widths never change the apparent size.
# Render around floor contact. Bed and watering spout anchors stay in room space.
const ROOM_SCALE=.72
const HEIGHT=4.26
const CENTER=1.86
const STRIDE=1.018*ROOM_SCALE
const TURN=.185
const COUNTS={"idle":16,"blink":3,"tilt":12,"pet":14,"right":16,"left":16,
	"face_r":5,"face_l":5,"eat":13,"sleep":10,"read":11,"water":10,"snow":10}
const CLIPS=["idle","eat","sleep","read","water","snow"]
const PERIOD=[2.28,1.45,2.81,2.08,1.66,2.37]
const FOLDERS=["naifu","lili","xingmian"]
# Share clips across visitor, resident and shop views. Keep only recent clips
# so the full 423-frame collection doesn't have to be uploaded at startup.
static var cache=[{},{},{}]

static func sequence(actor,key):
	var seen=cache[actor]
	var frames=seen.get(key,[])
	if frames.is_empty():
		for n in COUNTS[key]:
			frames.append(load("res://assets/%s/%s/%02d.png"%[FOLDERS[actor],key,n]))
		if seen.size()>=7: seen.erase(seen.keys()[0])
	else:
		seen.erase(key)
	seen[key]=frames
	return frames

var image=Sprite3D.new()
var pivot=Node3D.new()
var pillow_shadow=Node3D.new()
var ground=Node3D.new()
var phase=0.
var direction=0
var turning=0.
var window_turn=0.
var distance=0.
var pace=0.
var played=""
var frame_index=-1
var defer_texture=false
var awake=0.
var light_level=1.
var previous=0
var floor_index=0
var social_clip=""
var social_x=0.
var across_door=0.

# Walk to the adjoining room before disappearing from the cutaway. A job
# change, cancellation or interruption must also release the doorway.
func home_duty(active):
	if active and social_clip=="":
		direct(0)
		social_clip="house"
		social_x=5.21
	if not active and social_clip=="house":
		social_clip=""
		awake=0.
		timer=1.2
var appear=1.
var drip=[]
var seated=0.
var furniture=-1
var journal=preload("res://game/routine.gd").new()
const Plan=preload("res://game/interior.gd")

func build(index):
	idx=index
	floor_index=idx
	add_child(pivot)
	pivot.rotation.x=-.168
	pivot.add_child(image)
	image.material_override=ShaderMaterial.new()
	image.material_override.shader=preload("res://game/coat.gdshader")
	image.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	image.shaded=false
	add_child(ground)
	shadow(ground,0,.018,.07,2.55,1.53)
	shadow(ground,0,.024,.118,1.41,1.05)
	add_child(pillow_shadow)
	pillow_shadow.position=Vector3(-.68,1.267,-.93)
	shadow(pillow_shadow,0,.014,0,2.91,1.84)
	for i in 3:
		drip.append(ball(self,0,0,0,.046,.065,.046,"9be4f3"))
	play_frame("idle",0)
	place(0.)

func play_frame(key,number):
	var index=clampi(number,0,COUNTS[key]-1)
	if played!=key or frame_index!=index:
		played=key
		frame_index=index
		if not defer_texture: update_texture()

func update_texture():
	image.texture=sequence(idx,played)[frame_index]
	image.pixel_size=HEIGHT/image.texture.get_height()
	image.material_override.set_shader_parameter("frame",image.texture)

func direct(next,duration=6.,piece=-1):
	journal.noted=false
	journal.remaining=0.
	furniture=piece
	goal=next
	timer=duration
	phase=0.
	action=0
	awake=0.

func idle_for(seconds):
	previous=goal
	direct(0,seconds)

func at_seat():
	return absf(social_x-position.x)<.005 and turning==0. and rest==0.

func activity_label():
	if social_clip=="house": return "在隔壁忙碌" if across_door>.5 else "去隔壁房间"
	if social_clip=="outing": return "去逛店" if visible else "逛店中"
	if social_clip!="": return "串门中"
	if goal==5 and furniture==Plan.TABLE: return "观星"
	if action==3 and seated>.5: return "窝在椅子里读书"
	if walking and goal>0: return "去"+ACTIVITIES[goal]
	return super.activity_label()

func target_x():
	if social_clip!="": return social_x
	return position.x if goal==0 else get_parent().rooms[floor_index].plan.target(goal,furniture)

func play_cycle(which,progress):
	var span=COUNTS[which]-1
	var tick=roundi(span*2.*fposmod(progress,1.))
	play_frame(which,span-absi(span-tick))

func display_idle(dt):
	awake=fmod(awake+dt*[1.,1.09,.89][idx],4.86)
	if awake>=2.28 and awake<3.79:
		play_cycle("tilt",(awake-2.28)/1.51)
	elif awake>.38 and awake<.53:
		play_frame("blink",int((awake-.38)*20.))
	else:
		play_cycle("idle",awake/2.28)

func place(dt):
	var bedding=smoothstep(0.,1.,rest)
	var arch=sin(PI*rest)
	var tucked=played=="sleep"
	var level=lerpf(CENTER*ROOM_SCALE,1.31+(2.023-1.31)*ROOM_SCALE,bedding)
	var bed_z=-.917 if visitor else get_parent().rooms[floor_index].plan.spots[0].y
	var seat=smoothstep(0.,1.,seated)
	var seat_z=0.
	if seated>0.:
		var chair=get_parent().rooms[floor_index].plan.spots[Plan.CHAIR]
		if chair!=null: seat_z=chair.y+.832-position.z
	level+=seat*.56+.192*sin(PI*seat)
	pivot.position=Vector3(-.68*bedding,level+.535*arch,(bed_z+1.496-position.z)*bedding+seat*seat_z)
	pillow_shadow.position.z=bed_z+1.12-position.z
	image.rotation.z=0. if tucked else .128*arch
	image.scale=Vector3.ONE*ROOM_SCALE*(.836 if tucked else 1.-.11*bedding)
	pillow_shadow.visible=tucked
	ground.visible=rest<.38 and seated<.4
	ground.scale=Vector3.ONE*ROOM_SCALE*(1.-.24*arch)
	light_level=lerpf(light_level,(1. if visitor or get_parent().rooms[floor_index].lit else .71),minf(dt*6.,1.))
	appear=minf(1.,appear+dt*3.)
	across_door=move_toward(across_door,1. if social_clip=="house" and at_seat() else 0.,dt*3.2)
	var inside=1.-smoothstep(0.,1.,across_door)
	pivot.position.z-=across_door*2.84
	ground.visible=ground.visible and inside>.45
	image.material_override.set_shader_parameter("rim",0. if visitor else get_parent().rooms[floor_index].exposure*(1.-.58*get_parent().rooms[floor_index].daylight))
	image.modulate=Color(.93,.953,1.).lerp(Color.WHITE,light_level)*Color(light_level,light_level,light_level,appear*inside)
	for i in drip.size():
		var pour=fposmod(phase/PERIOD[4],1.)
		# A drop released before the can tips back still reaches the pot.
		var t=(pour-.33-i*.075)/.19
		drip[i].visible=played=="water" and t>=0. and t<1.
		if not drip[i].visible: continue
		var lip=(.678+.018*(9-frame_index))*ROOM_SCALE
		drip[i].position=Vector3((-1.124-.085*t)*ROOM_SCALE,lerpf(lip,.385,t*t),.97)

func animate(dt):
	# A guest waits at the door without depleting needs or collecting stock.
	display_idle(dt)
	place(dt)

func choose_next(hour):
	var home=get_parent()
	var plan=home.rooms[idx].plan
	var next=journal.choose(self,hour,home.day,plan)
	if next==2 and action==2:
		timer=3. if journal.night(idx,hour) else 8.
		return
	var piece=-1
	if next==4 and idx==1 and home.day%2==0: piece=Plan.TABLE
	elif next==4 and plan.spots[Plan.BLOOM]!=null and previous!=4: piece=Plan.BLOOM
	elif next==5 and idx==2 and hour>=18.: piece=Plan.TABLE
	var duration=[0.,5.9,10.,8.1,5.9,6.3,7.6][next]
	direct(next,duration,piece)

func step(dt,hour,hours):
	# Keep the turn, stride and landing events in order during time acceleration.
	var count=maxi(1,ceili(dt*30.))
	for i in count:
		motion(dt/count,hour,hours/count)
		journal.remaining=maxf(0.,journal.remaining-dt/count)
		journal.arrived(self,hour,get_parent().day)
	place(dt)

func motion(dt,hour,hours):
	needs=life.advance(needs,hours,action)
	if action==6: needs.y=minf(100.,needs.y+hours*11.)
	if seated>=1.: needs.z=minf(100.,needs.z+hours*5.)
	clock+=dt
	var dx=target_x()-position.x
	var wants_bed=goal==2 and absf(dx)<.005 and turning<=0. and affection<=0.
	rest=move_toward(rest,1. if wants_bed else 0.,dt/.58)
	walking=false
	var reading=goal==3 and absf(dx)<.005 and turning<=0. and rest<=0. and affection<=0. and get_parent().rooms[floor_index].plan.spots[Plan.CHAIR]!=null
	seated=move_toward(seated,1. if reading else 0.,dt/.46)
	if seated>0. and seated<1.:
		if seated<.58: play_frame("idle",0)
		else: play_frame("read",0)
		return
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
			choose_next(hour)
	elif affection>0.:
		action=0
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
			pace=0.
			turning=maxf(0.,turning-dt)
			if turning<=0.:
				direction=sign_x
				distance=0.
		if direction==sign_x:
			turning=minf(TURN,turning+dt)
		if turning<TURN:
			play_frame("face_l" if direction<0 else "face_r",roundi(4.*turning/TURN))
		else:
			var desired=minf([1.93,2.18,1.87][idx],sqrt(18.*absf(dx)))
			pace=move_toward(pace,desired,dt*9.)
			var travel=minf(absf(dx),dt*pace)
			distance+=travel
			position.x+=direction*travel
			play_frame("right" if direction>0 else "left",roundi(distance*16./STRIDE)%16)
	elif turning>0.:
		turning=maxf(turning-dt,0.)
		play_frame("face_l" if direction<0 else "face_r",roundi(4.*turning/TURN))
		if turning<=0.:
			direction=0
			pace=0.
	elif social_clip!="":
		action=0
		phase+=dt
		match social_clip:
			"eat": play_cycle("eat",phase/PERIOD[1])
			"read": play_cycle("read",phase/PERIOD[3])
			"pet": play_cycle("pet",phase/1.2)
			_: display_idle(dt)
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
		elif goal==6:
			if fmod(phase,3.6)<1.24: play_cycle("pet",phase/1.24)
			else: display_idle(dt)
		else:
			play_cycle(CLIPS[action],phase/PERIOD[action])
		if timer<=0.:
			if goal==0:
				choose_next(hour)
			else:
				idle_for(4.2)
