extends "res://game/circle_ui.gd"

const Day=preload("res://game/daily.gd")
const Original=preload("res://game/plush.gd")
const RESIDENCE="住宅生活"
const CEDAR_ROOM=preload("res://assets/cedar/interior.png")
const ROOM_VIEWS=[preload("res://assets/living/suite.png"),HEARTH,preload("res://assets/living/wash.png"),TERRACE,preload("res://assets/living/nursery.png"),preload("res://assets/living/garden.png")]
const CHORE_ART=preload("res://assets/living/chores.png")
const CHORE_REGIONS=[Rect2(98,28,296,466),Rect2(518,25,460,472),Rect2(1008,96,512,398),Rect2(114,516,248,490),Rect2(471,573,541,400),Rect2(1024,534,479,440)]
const TEXTILES=[Color("dec29e"),Color("e86478"),Color("55bca4")]
var home_id=15
var home_area=0
var home_from=""
var home_choice=-1
var home_note=""
var home_hint_until=0.
var house_time=0.
var home_transition=-5.
var home_previous=-1
var follow_room=true

func bar():
	super.bar()
	if g.visiting or g.building or watch_id>=0: return
	for pet in g.pets:
		if not pet is Original or pet.across_door<.56: continue
		var i=Day.BASE+pet.idx
		var point=g.camera.unproject_position(Vector3(5.,pet.position.y+1.94,-2.2))
		if point.x>98 and point.x<1342 and point.y>135 and point.y<643:
			button("mainVisit"+str(pet.idx),point.x-81,point.y-21,162,42,Day.TASK[g.daily.action(i)]+"  ›",PINE,WHITE,17)
	if compact: return
	button("liveHome",26,474 if g.trains.unlocked(g) else 414,174,49,"住宅生活  ›",PINE,WHITE,19)

func draw_room():
	super.draw_room()
	if not in_apartment() or g.visiting or watch_id>=0 or overview or diary_open or suite_edit: return
	var i=g.layout.plots[indoor][3][level_index][Flats.TENANT]
	if i>=0:
		button("liveUnit",26,207,235,49,"走进"+Day.PLANS[g.daily.tier(g,i)]+"  ›",PINE,WHITE,19)

func album():
	super.album()
	if not g.visiting:
		button("lifeFromMap",203,123,175,46,"精灵人生  ›",BERRY,WHITE,18)
		button("followDay",399,123,318,47,"跟拍"+FRIENDS.NAMES[passenger]+"的一天  ›",PINE,WHITE,18)

func home_select(i):
	home_id=i
	home_choice=-1
	home_note=""
	home_previous=g.daily.action(i)
	home_area=Day.ROOM[home_previous]
	home_transition=tick
	follow_room=true

func home_open(i):
	if g.visiting or g.daily.tier(g,i)<0: return
	home_from=panel
	panel=RESIDENCE
	home_select(i)
	buttons.clear()

func residents():
	var ids=[]
	for i in g.tenants: ids.append(Day.BASE+i)
	for i in Day.BASE:
		if g.household.tenants.has(i): ids.append(i)
	return ids

func living_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: act("homeExit")
			KEY_SPACE: act("livingSpeed")
			KEY_LEFT: act("homeBefore")
			KEY_RIGHT: act("homeAfter")
	elif e is InputEventMouseButton and e.pressed and not e.double_click:
		if e.button_index==MOUSE_BUTTON_RIGHT: act("homeExit")
		elif e.button_index==MOUSE_BUTTON_LEFT:
			var control=at(e.position)
			if control: act(control)

func home_message(msg):
	home_note=msg
	home_hint_until=tick+3.

func home_switch(area):
	var grade=g.daily.tier(g,home_id)
	if grade<Day.UNLOCK[area]:
		home_choice=grade+1
		return
	follow_room=area==Day.ROOM[g.daily.action(home_id)]
	if home_area!=area:
		home_area=area
		home_transition=tick

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	if id=="streetSpeed":
		g.speed=(g.speed+1)%4
		return
	if id.begins_with("mainVisit"):
		home_open(15+int(id.trim_prefix("mainVisit")))
		return
	if id.begins_with("workerVisit"):
		begin_watch(int(id.trim_prefix("workerVisit")))
		return
	if id.begins_with("focusLife"):
		home_open(int(id.trim_prefix("focusLife")))
		return
	if id=="liveUnit":
		home_open(g.layout.plots[indoor][3][level_index][Flats.TENANT])
		return
	if id=="liveHome":
		home_open(Day.BASE+maxi(0,mini(g.follow,g.tenants-1)))
		return
	if id=="followDay":
		overlay=""
		end_chat(2.)
		begin_watch(passenger)
		return
	if panel!=RESIDENCE:
		super.act(id)
		return
	var d=g.daily
	match id:
		"homeExit":
			if home_choice>=0: home_choice=-1
			else:
				panel=home_from
				g.save()
		"livingSpeed": g.speed=(g.speed+1)%4
		"homeBefore","homeAfter":
			var ids=residents()
			home_select(ids[posmod(ids.find(home_id)+(1 if id=="homeAfter" else -1),ids.size())])
		"homeUpgrade": home_choice=d.tier(g,home_id)+1
		"homeBuy":
			if d.upgrade(g,home_id,home_choice):
				home_switch([0,1,3,4,5][home_choice])
				home_choice=-1
				g.chimes.ding([523,659,784,1047])
				g.save()
			else: home_message("还差 %d 金币"%(Day.COST[home_choice]-g.coins))
		"homeFind":
			if home_id<Day.BASE and d.occupied(g,home_id):
				release_suite()
				begin_watch(home_id)
			else: home_switch(Day.ROOM[d.action(home_id)])
		_:
			if id.begins_with("area_"): home_switch(int(id.trim_prefix("area_")))
			elif id.begins_with("task_"):
				var k=int(id.trim_prefix("task_"))
				if d.begin(g,home_id,k):
					follow_room=true
					g.chimes.ding([659,880])
					g.save()
				else: home_message("等手头的事做完再来吧")
	buttons.clear()
	queue_redraw()

func _process(dt):
	super._process(dt)
	if g.speed: house_time+=dt
	if panel!=RESIDENCE: return
	if g.daily.tier(g,home_id)<0:
		if watch_id<0:
			home_choice=-1
			act("homeExit")
		return
	var action_now=g.daily.action(home_id)
	if home_previous!=action_now:
		home_previous=action_now
		if follow_room and home_choice<0: home_switch(Day.ROOM[action_now])

func _draw():
	if panel!=RESIDENCE:
		super._draw()
		return
	buttons.clear()
	var i=home_id
	var d=g.daily
	var tier=d.tier(g,i)
	if tier<0: return
	var k=d.action(i)
	var remaining=d.tasks[i][2]-Day.now(g) if k else 0
	var away=d.occupied(g,i)
	var label=Day.TASK[k]+"  ·  还需 %d 分钟"%remaining if k else "自由活动"
	if away: label="外出或正在会客"
	var name=FRIENDS.name_of(i)
	var night=1.-smoothstep(5.,8.,g.hour)+smoothstep(17.,21.,g.hour)
	var tint=Color.WHITE.lerp(Color("a599cc"),night*.53)
	draw_texture_rect(room_view(),Rect2(0,0,1440,613),false,tint)
	room_lights(night)
	if not away and home_area==Day.ROOM[k]:
		home_actor(i,k,tint)
	elif not away:
		var preview=Day.ROOM[k]
		rect(466,444,508,54,23,FACE,GOLD,2)
		word(467,471,506,name+"在"+Day.ROOMS[preview]+"，点下方状态可找到它",19)
	elif home_area==1: chore(0,Vector2(217,515),312.)
	var fade=1.-smoothstep(0.,.36,tick-home_transition)
	if fade>0.: draw_rect(Rect2(0,0,1440,613),Color(.12,.055,.1,fade*.4))
	rect(0,578,1440,232,0,Color("fff2da"))
	line(0,578,1440,578,GOLD,5.)
	if watch_id>=0:
		word(73,644,1294,name+"    ·    "+Day.PLANS[tier]+"    /    "+Day.ROOMS[home_area]+"    ·    "+label,27,PINE)
		draw_watch_bar()
		return
	button("homeExit",24,21,129,48,"‹  返回",FACE,INK,19)
	rect(198,15,1028,64,25,Color("3e2623ef"),GOLD,2,5)
	for n in 6:
		var title=Day.ROOMS[n]
		if Day.UNLOCK[n]>tier: title+="  ·  待建"
		button("area_"+str(n),209+n*169,24,161,43,title,FACE if n==home_area else PINE,INK if n==home_area else WHITE,17)
	var m=Day.now(g)%1440
	button("livingSpeed",1260,21,154,47,"%02d:%02d  %s"%[m/60,m%60,["暂停","1×","3×","8×"][g.speed]],PINE,WHITE,17)
	button("homeBefore",42,613,51,49,"‹",HONEY,INK,28)
	word(99,637,178,name,28,BERRY)
	button("homeAfter",284,613,51,49,"›",HONEY,INK,28)
	word(31,692,314,Day.PLANS[tier]+"    ·    %d 金币"%g.coins,18,BROWN)
	if tier<4: button("homeUpgrade",46,722,285,51,"升级为"+Day.PLANS[tier+1]+"  ›",BERRY,WHITE,19)
	else: word(51,747,276,"住宅已全部开放",20,TEAL)
	var values=d.vitals(g,i)+[d.clean[i],d.company[i],d.health[i]]
	for j in 6:
		var x=406+(j%3)*170
		var y=631+(j/3)*86
		var c=clampi(roundi(values[j]),0,100)
		word(x,y,144,["饱腹","精力","心情","清洁","社交","健康"][j]+"   %d"%c,19,INK)
		rect(x,y+25,144,10,5,Color("e9d2b4"))
		if c: rect(x,y+25,c*1.44,10,5,TEAL if c>34 else BERRY)
	button("homeFind",954,614,433,55,label+"   ›",PINE,WHITE,19)
	var options=Day.BUTTONS[home_area]
	for n in options.size():
		var w=444./options.size()
		var task=options[n]
		button("task_"+str(task),954+n*w,706,w-11,59,Day.TASK[task],HONEY if away or k else TEAL,INK if away or k else WHITE,18)
	if home_choice>=0:
		buttons.clear()
		draw_rect(Rect2(0,0,1440,810),Color("220f2488"))
		rect(350,207,740,365,36,FACE,GOLD,3,14)
		word(390,280,660,Day.PLANS[tier]+"    ›    "+Day.PLANS[home_choice],31,BERRY)
		word(390,346,660,"新增"+Day.FEATURES[home_choice],23,PINE)
		word(390,402,660,"房间会保留升级和原有家具，租金不变",19,BROWN)
		button("homeExit",433,456,198,57,"再想想",HONEY,INK)
		button("homeBuy",651,456,352,57,"升级   ·   %d 金币"%Day.COST[home_choice],BERRY,WHITE)
	if tick<home_hint_until:
		rect(462,127,516,57,23,FACE,GOLD,2)
		word(462,156,516,home_note,21,BERRY)

func cedar_home():
	if home_area!=0 or Climate.Village.season(g.day)!=0: return false
	if home_id>=Day.BASE: return g.layout.plots[0][1]==0
	return g.town.money.home_region(g,home_id)==0

func room_view():
	return CEDAR_ROOM if cedar_home() else ROOM_VIEWS[home_area]

func room_lights(night):
	var t=house_time
	if home_area in [3,5]: sparkle_party(t,2)
	if home_area==0:
		var lamps=[Vector2(181,166),Vector2(1309,283),Vector2(1092,194)]
		if cedar_home():
			lamps=[Vector2(116,130),Vector2(1415,212),Vector2(1164,286)]
			var pulse=.89+.065*sin(t*7.)+.045*cos(t*13.)
			for j in 12:
				dot(1162,285,(38.+j*9.)*pulse,Color(1.,.49,.12,.026* pulse))
			for j in 15:
				var u=fposmod(t*.53+j*.239,1.)
				dot(1164.+sin(t*.65+u*4.+j*6.9)*41.,305.-87.*u,1.8,Color(1.,.9,.38,.9*sin(PI*u)))
			draw_set_transform(Vector2(1160,403),0.,Vector2(1.,.26))
			for j in 8: dot(0,0,23.+j*12.,Color(1.,.64,.19,.047*pulse))
			draw_set_transform(Vector2.ZERO)
		for point in lamps:
			for k in 9: dot(point.x,point.y,19.+k*12.+4.*sin(t*4.),Color(1.,.63,.18,.016+night*.021))
		var mate=g.daily.partner(g,home_id)
		if mate>=0:
			var style=g.daily.profile(g,home_id,mate)[7]
			if style:
				for n in 19:
					var pos=Vector2(495.+n*25.,95.+sin(n*PI/18.)*35.)
					dot(pos.x,pos.y,15,Color(TEXTILES[style],.23))
					dot(pos.x,pos.y,7,TEXTILES[style])
					dot(pos.x-1,pos.y-2,3,WHITE)
	for j in 27:
		var u=fposmod(j*.047+t*.045,1.)
		dot(147.+fposmod(j*379.7+12.*sin(t+j),1137.),532.-u*434.,1.1+j%3*.44,Color(1.,.91,.62,.55*sin(PI*u)))

func chore(index,base,height,angle=0.):
	var r=CHORE_REGIONS[index]
	var width=r.size.x*height/r.size.y
	draw_set_transform(base,angle)
	draw_texture_rect_region(CHORE_ART,Rect2(-width*.5,-height,width,height),r)
	draw_set_transform(Vector2.ZERO)

func home_tex(i,key,t):
	if i<Day.BASE:
		if key=="idle": return Crew.resting(i,t)
		if key=="nap": return Crew.frame(i,key,10+roundi(2.*sin(t*1.6)))
		return Crew.cycle(i,key,t)
	var clip={"nap":"sleep","soak":"blink","stir":"eat","knead":"eat","book":"read","sip":"eat","taste":"eat","arrange":"water","link":"pet","work":"pet","move":"right","cheer":"pet"}.get(key,"idle")
	if clip=="blink": clip="idle"
	var frames=Original.sequence(i-Day.BASE,clip)
	if key=="move": return frames[posmod(roundi(t*frames.size()),frames.size())]
	return frames[roundi((frames.size()-1)*(.5-.5*cos(t*TAU)))]

func room_sprite(i,base,size,key,t,flip=false,shadow=true):
	var f=Crew.FEET[i] if i<Day.BASE else .937
	var pos=base-Vector2(0,(f-.5)*size)
	if shadow: shadow_at(base,size*.26)
	if i<Day.BASE and FRIENDS.HOME[i]!=0 and shadow: pos.y-=14.+5.*sin(house_time*2.+i)
	var tex=home_tex(i,key,t)
	if i>=Day.BASE:
		var aspect=tex.get_width()/float(tex.get_height())
		var dim=Vector2(aspect,1.)*size
		draw_texture_rect(tex,Rect2(pos-dim*.5,Vector2(-dim.x if flip else dim.x,dim.y)),false)
	else: paint_actor(tex,pos,size,flip)
	if g.daily.outfit[i] and shadow and key not in ["move","nap"]:
		var pin=pos+Vector2(size*.095,size*.109)
		for n in 6:
			var p=pin+Vector2.from_angle(n*TAU/6.)*size*.024
			dot(p.x,p.y,size*.019,TEXTILES[g.daily.outfit[i]])
		dot(pin.x,pin.y,size*.017,GOLD)

func occlude(area,tint):
	var tex=room_view()
	draw_texture_rect_region(tex,area,Rect2(area.position*tex.get_size()/Vector2(1440,613),area.size*tex.get_size()/Vector2(1440,613)),tint)

func bed_elapsed(i,k,u):
	var duration=Day.MINUTES[k]*22./60.
	if k!=Day.BED: return u*duration
	var start=g.daily.tasks[i][1]
	var h=posmod(start,1440)/60.
	var bedtime=Life.BEDTIME[i] if i<Day.BASE else 22.
	var wake=Life.WAKE[i] if i<Day.BASE else 7.
	if h<wake or h>=bedtime:
		return (fposmod(h-bedtime,24.)*22.)+u*duration
	return u*duration

func cross_room(i,start,finish,u,size,duration):
	var phase=Crew.stride_sample(u)
	var base=start.lerp(finish,phase.x)
	var left=finish.x<start.x
	var n=roundi(phase.y*4.)
	var length=start.distance_to(finish)
	shadow_at(base,size*.26)
	if i<Day.BASE:
		var flight=FRIENDS.HOME[i]!=0
		var clip="turn" if phase.y<1. else "move"
		var index=n if clip=="turn" else Crew.step_index(i,phase.x,length,size,duration)
		var offset=Crew.turn_shift(i,n)*size
		var pos=base+Vector2(offset if left else -offset,(.5-Crew.FEET[i])*size)
		if flight: pos.y-=14.+5.*sin(house_time*2.+i)
		paint_actor(Crew.frame(i,clip,index),pos,size,left)
	else:
		var clip=("face_l" if left else "face_r") if phase.y<1. else ("left" if left else "right")
		var cycles=maxi(1,roundi(length*Original.HEIGHT*Original.ROOM_SCALE/(Original.STRIDE*size)))
		var index=n if phase.y<1. else posmod(roundi(phase.x*cycles*16.),16)
		var tex=Original.sequence(i-Day.BASE,clip)[index]
		var dims=Vector2(float(tex.get_width())/tex.get_height(),1.)*size
		draw_texture_rect(tex,Rect2(base-dims*Vector2(.5,.937),dims),false)

func home_actor(i,k,tint):
	var d=g.daily
	var t=house_time
	var u=clampf((g.hour*60.+(g.day-1)*1440.-d.tasks[i][1])/Day.MINUTES[k],0.,1.) if k else 0.
	var mate=d.partner(g,i)
	var together=mate>=0 and not d.occupied(g,mate) and (not d.action(mate) or d.action(mate)==k)
	var x=709.
	var clip="idle"
	var tempo=2.3
	if k==Day.IDLE and not together:
		# Pause at the rug and the window. Drive the feet from the distance travelled.
		var phase=fposmod(t*(Crew.TEMPO[i] if i<Day.BASE else 1.)+i*.71,22.)
		var back=phase>=11.
		var leg=fposmod(phase,11.)
		x=542. if back else 873.
		if leg<3.35:
			cross_room(i,Vector2(1415.-x,532),Vector2(x,532),leg/3.35,318.,3.35)
			return
		if back and leg>4.2: clip="book"
	if home_area==1:
		var open=k==Day.COOK and u<.23
		chore(1 if open else 0,Vector2(250 if open else 185,534),328)
		if open: x=466.
		elif k==Day.COOK:
			clip="knead" if u<.52 else "stir" if u<.80 else "taste"
			tempo=1.95
		else: clip="work"
	elif k in [Day.BED,Day.LATE,Day.RECOVER]:
		x=268. if together else 328.
		var cedar=cedar_home()
		if cedar: x=114. if together else 164.
		# A night may span several consecutive sleep records. Do not climb
		# out of bed on every renewal. Only animate the initial approach.
		var sleep_time=bed_elapsed(i,k,u)
		if sleep_time<2.5:
			cross_room(i,Vector2(693,532),Vector2(x+164.,532),sleep_time/2.5,318.,2.5)
			return
		var tuck=smoothstep(2.5,3.46,sleep_time)
		var anchor=Vector2(x+164.,532).lerp(Vector2(x,320),tuck)-Vector2(0,52.*sin(tuck*PI))
		var height=lerpf(318.,196. if together else 226.,tuck)
		if tuck<.68:
			room_sprite(i,anchor,height,"idle",t*.4,false,tuck<.12)
			return
		room_sprite(i,anchor,height,"nap",t*.33,false,false)
		if together: room_sprite(mate,Vector2(232 if cedar else 402,320),191.,"nap",t*.3,true,false)
		occlude(Rect2(0,265,342,130) if cedar else Rect2(145,264,367,123),tint)
		for n in 3:
			var f=fposmod(t*.28+n*.32,1.)
			word(388+f*50,190-f*80,32,"Z",roundi(16+f*11),Color(FACE,1.-f))
		return
	elif k in [Day.BATH,Day.SPA]:
		x=735. if k==Day.BATH else 244.
		var y=291. if k==Day.BATH else 267.
		room_sprite(i,Vector2(x,y+(39. if i>=Day.BASE else 68.)+4.*sin(t*2.)),274.,"soak",t*.37,false,false)
		occlude(Rect2(x-163,y,326,145),tint)
		for n in 45:
			var f=fposmod(t*.42+n*.31,1.)
			var p=Vector2(x+sin(n*3.82+f*.32)*137.,y-8.-(f*95. if n%4==1 else f*15.))
			var r=5.+n%10
			dot(p.x,p.y,r,Color(.9,.99,1.,(.27 if n%4==1 else .8)*(1.-f*.57)))
			draw_arc(p,r,3.4,4.9,10,Color(1.,1.,1.,.78),1.6,true)
		return
	elif k==Day.SWEEP:
		var work=fposmod(u*2.,1.)
		var side=u>=.5
		var near=829. if side else 437.
		x=1266.-near
		if work<.6:
			cross_room(i,Vector2(near,532),Vector2(x,532),work/.6,318.,1.98)
			return
		clip="link"
	elif k==Day.TEA: clip="sip"
	elif k==Day.WATER:
		x=1002.
		clip="arrange" if i>=Day.BASE else "link"
	elif k in [Day.PLAY,Day.READ]: clip="book"
	elif k in [Day.DRESS,Day.DREAM]: clip="cheer"
	if together and k in [Day.IDLE,Day.TEA,Day.PLAY,Day.READ]:
		x=584.
		room_sprite(mate,Vector2(861,533),304.,clip if k else "book",t*.38,true)
	if k and k not in [Day.SWEEP,Day.DISH]:
		var start_time=.23 if k==Day.COOK else 0.
		var duration=Day.MINUTES[k]*22./60.
		var walk=minf(2.,duration*.19)
		var spent=(u-start_time)*duration
		if spent>=0. and spent<walk:
			var start=466. if k==Day.COOK else maxf(x-240.,175.)
			cross_room(i,Vector2(start,532),Vector2(x,532),spent/walk,318.,walk)
			return
		if k==Day.COOK and spent>=walk:
			var progress=(spent-walk)/(duration*.77-walk)
			var phase=progress*3.
			clip=["knead","stir","taste"][mini(2,int(phase))]
			room_sprite(i,Vector2(x,532),318.,clip,fposmod(phase,1.))
			if i>=Day.BASE: chore(2,Vector2(x,553),113.)
			return
	room_sprite(i,Vector2(x,532),318.,clip,t/tempo)
	match k:
		Day.SWEEP:
			var swing=sin(t*3.2)
			var pivot=Vector2(x+62.,433.-(18. if i<Day.BASE and FRIENDS.HOME[i]!=0 else 0.))
			var angle=.09+.17*swing
			var brush=pivot+Vector2(0,119.).rotated(angle)
			shadow_at(brush,38.)
			chore(3,brush,225.,angle)
		Day.DISH:
			chore(5,Vector2(x,552),124.)
			for n in 14:
				var f=fposmod(t*.61+n*.31,1.)
				var c=Vector2(x+49.*sin(n*2.5+f*.41),471.-56.*f)
				draw_arc(c,3.+n%6,0.,TAU,16,Color(.85,1.,1.,.74*(1.-f)),1.7,true)
				dot(c.x-2.,c.y-2.,1.4,Color(1.,1.,1.,1.-f))
		Day.WATER:
			var tilt=.32+.16*sin(t*2.)
			var tip=Vector2(x-102,468)
			var flower=Vector2(x-137,551)
			if i<Day.BASE:
				var base=Vector2(x+96,508.-(19. if FRIENDS.HOME[i]!=0 else 0.))
				chore(4,base,96.,tilt)
				tip=base+Vector2(58.,-74.).rotated(tilt)
				flower.x=x+217.
			var size=103. if i>=Day.BASE else 121.
			shadow_at(flower,35.)
			draw_texture_rect_region(FLORAL,Rect2(flower-Vector2(.5,1.)*size,Vector2.ONE*size),CUTS[1])
			for n in 17:
				var f=fposmod(t*1.65+n*.16,1.)
				var pt=Vector2(lerpf(tip.x,flower.x,f),lerpf(tip.y,flower.y-size*.62,f*f)-sin(f*PI)*6.)
				dot(pt.x,pt.y,2.+n%2,Color("d6fdff"))
		Day.PLAY:
			var child=g.nature.guardian.find(i)
			if child>=0: paint_actor(Habitat.sample(child,g.nature.age(child),t,"idle"),Vector2(1044,476),160.)

func dialog():
	super.dialog()
	if panel!="世界地图" or g.visiting or overlay!="" or editing or tool>=0 or watch_id>=0 or tracker>=0: return
	var m=Day.now(g)%1440
	var weather=Climate.Village.WEATHER[neighborhood().weather(g.day)] if g.layout.zone==0 else ["","潮汐","云海"][g.layout.zone]
	button("streetSpeed",517 if g.layout.zone==0 else 567,733,280 if g.layout.zone==0 else 316,49,"%s     %02d:%02d      %s"%[weather,m/60,m%60,["暂停","1×","3×","8×"][g.speed]],PINE,WHITE,19)

func street_shadow(foot,r):
	shadow_at(screen_point(foot),r*magnify)
	draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)

func draw_locals():
	# The map already owns the world-to-screen transform at this layer.
	var z=g.layout.zone
	var night=1.-smoothstep(5.,8.,g.hour)+smoothstep(17.,20.,g.hour)
	var t=street_time
	var visible_rect=Rect2(focus-CENTER/magnify,Layout.BASE/magnify).grow(265.)
	var gates=0
	for plot in g.layout.plots:
		if plot[1]!=z: continue
		var pos=plot[2]
		var kind=plot[0]
		if kind==Layout.SIGHT+z: gates+=1
		if not visible_rect.has_point(pos): continue
		if kind in [12,14,17] or (z==1 and kind==18):
			for i in 9:
				var u=fposmod(t*.36+i*.381,1.)
				var pt=pos+Vector2(61.*sin(i*13.34+u*.52),-8.-i*5.)
				line(pt.x,pt.y,pt.x+6.+5.*sin(u*PI),pt.y,Color(1.,1.,1.,.71*sin(PI*u)),1.8)
		if kind in [4,10,33,36]:
			for i in 4:
				var u=fposmod(t*.18+i*.236+pos.x*.01,1.)
				var pt=pos+Vector2(44.*sin(i+u*3.)+u*17.,-Layout.SIZE[kind].y*(1.-u))
				dot(pt.x,pt.y,2.+i*.32,Color(1.,.87,.74,sin(PI*u)*.81))
		if g.visiting: continue
		if kind==Layout.SIGHT+z and gates==1 and g.city.active(g,z):
			tour_queue(pos,z)
		if kind in Layout.STORES:
			var shop=g.town.outlet(plot)
			var slot=Layout.STORES.find(kind)%3
			if not shop or not shop.level[slot]: continue
			var who=shop.team.worker[slot]
			if who>=0:
				var foot=pos+Vector2(39,14)
				street_shadow(foot,23.)
				paint_actor(Crew.craft(who,shop.menu(slot),shop.team.prep[slot]) if shop.team.prep[slot]>0 else Crew.resting(who,t),foot-Vector2(0,29),77.)
				shop_lights(pos,night,.9)
				if magnify>=1.3: target_worker(who,foot-Vector2(0,29),77.)
			elif g.hour<8. or g.hour>=20.:
				shop_lights(pos,night,.25)
		if kind==Layout.PARK and g.hour>=9. and g.hour<18.:
			for j in 2:
				var u=fposmod(t*.13+j*.5,1.)
				var pt=pos+Vector2(68.*sin(u*TAU),28.+j*23.)
				street_shadow(pt,15.)
				paint_actor(Habitat.sample((j+z)%4,0,t*1.3,"move"),pt-Vector2(0,20),51.,cos(u*TAU)<0)
	super.draw_locals()
	if g.visiting: return
	# The three permanent residents use the same passport-style follow entry.
	for i in g.tenants:
		if g.daily.action(i+15) or g.hour<6. or g.hour>=22.: continue
		var shop=g.layout.plots[i+1]
		var house=shop if g.town.level[i] else g.layout.plots[0]
		if house[1]!=z: continue
		var base=house[2]+Vector2(-18.+(i*76. if house==g.layout.plots[0] else 0.),51.)
		base.y=minf(base.y,g.layout.extent().y-43.)
		var f=fposmod(t+i*3.,13.)
		var x=clampf(fposmod(f,6.5)/3.,0.,1.)
		base.x+=lerpf(-62.,62.,x if f<=6.5 else 1.-x)
		var center=screen_point(base-Vector2(0,27))
		var side=maxf(44.,57.*magnify)
		if overlay=="" and watch_id<0: target("mainVisit"+str(i),center.x-side*.5,center.y-side*.5,side,side)

func target_worker(i,pos,size):
	if overlay!="" or watch_id>=0: return
	var c=screen_point(pos)
	var side=size*magnify
	target("workerVisit"+str(i),c.x-side*.5,c.y-side*.5,side,side)

func shop_lights(pos,night,amount):
	for j in 6:
		var light=pos+Vector2((j-2.5)*25.,-128.+sin(j*.66)*14.)
		dot(light.x,light.y,11.,Color(1.,.64,.21,amount*.21*night))
		dot(light.x,light.y,3.8,Color(1.,.91,.56,amount*(.32+night*.63)))

func tour_queue(pos,z):
	# Use the most recent real city excursion. No simulated sale or second entry.
	var stamp=g.city.turn[z]
	if stamp/24!=g.day: return
	var elapsed=g.hour-stamp%24
	if elapsed<0. or elapsed>=1.: return
	var count=clampi(g.city.attraction(g,z)+int(stamp%24==15),1,9)
	for n in count:
		var progress=elapsed*count
		if progress>=n+1 or n-progress>3.5: continue
		var u=progress-floor(progress)
		var slot=n-floori(progress)
		var x=(slot-smoothstep(.55,1.,u))*49.
		var foot=pos+Vector2(x+36.,49.+x*.18-30.*smoothstep(8.,48.,-x))
		var moving=u>.55
		street_shadow(foot,16.)
		var tex=Habitat.sample((n+z)%4,1,street_time*1.42,"move" if moving else "idle")
		paint_actor(tex,foot-Vector2(0,23),65.,true)
