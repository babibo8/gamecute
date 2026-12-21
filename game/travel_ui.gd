extends "res://game/apartment_ui.gd"

const TRAIL_ART=preload("res://assets/world/trails.png")
var lift_number=0

# The map editor and its undo history stay independent of passenger progress.
const Meetup=preload("res://game/meetup.gd")
var meetup
var next_chat=3.6
var greeter=0
var camera_goal=Vector2.ZERO
var camera_time=0.
var camera_origin=Vector2.ZERO
var camera_zoom=1.
var overlay=""
var passenger=-1
var pending_invite=-1
var destination=-1
var ride_time=0.
var duration=0.
var joy_until=0.
var pressed_friend=-1
var friend_boxes={}
var landed=-1
var landing_time=0.
var landing_point=Vector2.ZERO

func open_world():
	tracker=-1
	super.open_world()
	end_chat(3.6)
	overlay=""
	landed=-1
	pending_invite=-1
	pressed_friend=-1

func region(z):
	if z!=g.layout.zone: end_chat(3.6)
	super.region(z)

func clear_tool():
	super.clear_tool()
	pending_invite=-1

func place_item(p):
	var guest_id=pending_invite
	var placed=super.place_item(p)
	if placed and guest_id>=0 and g.friends.location[guest_id]==g.layout.zone:
		boarding(guest_id)
	return placed

func local_group():
	return off_duty(g.layout.zone)

func choose_friend(i):
	passenger=i
	joy_until=0.
	overlay="album"
	toast_time=0.

func boarding(i=-1,number=0):
	lift_number=number
	var group=local_group()
	passenger=i if i in group else (-1 if group.is_empty() else group[0])
	overlay="station"
	toast_time=0.

func visit_item(j):
	if j>=0 and g.layout.plots[j][0]==Layout.LIFT: boarding(-1,g.layout.station_number(j))
	else: super.visit_item(j)

func act(id):
	if panel!="世界地图":
		super.act(id)
		return
	var z=g.layout.zone
	match id:
		"readCareer":
			overlay=""
			profile_id=passenger
			overview_from="世界地图"
			overview_page=0
			flow_page=0
			panel="职业手帐"
		"trackTrip":
			overlay=""
			tracker=passenger
			end_chat(3.)
		"stopTracking": tracker=-1
		"friends":
			var group=local_group()
			choose_friend(group[0] if group else 0)
		"lift":
			if g.layout.station(z)>=0: boarding()
			else:
				overlay=""
				editing=true
				folded=true
				shelf=0
				clear_tool()
				tool=Layout.LIFT
				toast_time=0.
		"dismiss": overlay=""
		"playTogether":
			var group=local_group()
			if passenger not in group: return
			if meetup and passenger in meetup.ids:
				overlay=""
				focus_chat()
				return
			var other=g.ties.partner(passenger,group,g.day)
			if other<0: return
			overlay=""
			if begin_chat(passenger,other): focus_chat()
			else: notify("附近没有合适的空地，换个地方试试吧。")
		"watchChat":
			if meetup: focus_chat()
		"petFriend":
			if passenger not in local_group(): return
			joy_until=tick+1.8
			g.chimes.ding([880,1175])
			if g.friends.pet(passenger,g.day):
				g.planet.mark("travel")
				g.save()
		"findStaff":
			var job=g.town.money.workplace(passenger)
			if job:
				shop_plot=find_outlet(job[0],job[1])
				var shop=job[0]
				overlay=""
				district=shop
				map_shop=true
				panel="店内"
				cheer_until=0.
		"meet":
			region(g.friends.location[passenger])
			overlay=""
			landed=-1
			show_labels=true
		"inviteRide":
			if passenger not in local_group(): return
			if g.layout.station(z)<0:
				act("lift")
				pending_invite=passenger
			else: boarding(passenger)
		"prevFriend","nextFriend":
			var group=local_group()
			group.append(-1)
			passenger=group[posmod(group.find(passenger)+(1 if id=="nextFriend" else -1),group.size())]
		"skipRide": finish_ride()
		_:
			if id.begins_with("passport"): choose_friend(int(id.trim_prefix("passport")))
			elif id.begins_with("rideTo"): start_ride(int(id.right(1)))
			else: super.act(id)

func start_ride(z):
	var from=g.layout.zone
	if overlay!="station" or from==z or z not in FRIENDS.ORDER: return
	if g.layout.station(from)<0 or g.layout.station(z)<0: return
	if passenger>=0 and passenger not in local_group(): return
	destination=z
	ride_time=0.
	duration=2.15+1.15*abs(FRIENDS.LEVELS[z]-FRIENDS.LEVELS[from])
	overlay="ride"
	reset_map()
	g.chimes.ding([659,880] if FRIENDS.LEVELS[z]>FRIENDS.LEVELS[from] else [880,659])

func finish_ride():
	if overlay!="ride": return
	overlay=""
	var z=destination
	var gain=g.friends.arrive(passenger,g.layout.zone,z)
	var msg="到站啦    ·    "+Layout.REGIONS[z]
	if passenger>=0:
		msg=FRIENDS.NAMES[passenger]+"  来到"+Layout.REGIONS[z]
		if gain:
			g.coins+=gain
			g.town.log_entry(g.day,FRIENDS.NAMES[passenger]+"的旅行谢礼    +%d"%gain)
			msg+=("    ·    集齐三站" if gain==40 else "    ·    新邮戳")+"  +%d 金币"%gain
	landed=passenger
	var stop=g.layout.station(z,lift_number)
	landing_point=g.layout.plots[stop][2]-Vector2(0,52)
	landing_time=tick
	var on_foot=stroll.zone>=0
	region(z)
	if on_foot:
		stroll.begin(self,g.layout.plots[stop][2]+Vector2(0,32))
		magnify=1.54
		focus=stroll.feet-Vector2(0,52)
		limit_view()
	elif g.layout.sides[z]>1: center_plot(stop)
	g.chimes.ding([1047,1319,1568])
	notify(msg)

func focus_chat():
	camera_goal=meetup.center-Vector2(0,30)
	camera_time=.75
	camera_origin=focus
	camera_zoom=magnify

func end_chat(delay):
	meetup=null
	next_chat=delay
	camera_time=0.

func begin_chat(a,b):
	plan_trails(g.layout.zone)
	var scene=Meetup.new()
	if not scene.plan(self,a,b): return false
	meetup=scene
	return true

func social_step(dt):
	if meetup and not meetup.valid(self): end_chat(4.)
	if panel!="世界地图" or overlay!="" or editing or tool>=0: return
	if tracker>=0:
		if not g.commute.trips.has(tracker):
			if neighborhood().trip_member(tracker) and neighborhood().meet.sat:
				var table=neighborhood().meet
				var place=find_outlet(table.slot,table.id)
				if place>=0: pick_shop(place)
				village_page=3
				village_from="世界地图"
				lounge_start=tick
				panel="同桌"
				toast_time=0.
			else: notify(FRIENDS.NAMES[tracker]+"到了")
			tracker=-1
			return
		var frame=g.commute.sample(tracker)
		if g.layout.zone!=frame.zone: region(frame.zone)
		var ease=1.-exp(-dt*6.)
		magnify=lerpf(magnify,2.24,ease)
		focus=focus.lerp(frame.pos-Vector2(0,80),ease)
		limit_view()
		return
	if camera_time>0. and stroll.zone<0:
		camera_time=maxf(0.,camera_time-dt)
		var u=smoothstep(0.,.75,.75-camera_time)
		magnify=lerpf(camera_zoom,2.58,u)
		focus=camera_origin.lerp(camera_goal,u)
		limit_view()
	if g.speed==0 or (landed>=0 and tick-landing_time<2.35): return
	if meetup:
		if meetup.step(g,dt): end_chat(12.+posmod(g.day+greeter*3,7))
		return
	next_chat-=dt
	if next_chat>0.: return
	next_chat=6.
	var group=local_group()
	if group.size()<2: return
	var a=group[greeter%group.size()]
	greeter+=1
	begin_chat(a,g.ties.partner(a,group,g.day))

func _process(dt):
	super._process(dt)
	if g.speed:
		var elapsed=dt*[0.,1.,1.5,2.][g.speed]
		street_time+=elapsed
		if meetup:
			for i in meetup.ids: paused_walk[i]=paused_walk.get(i,0.)+elapsed
	if not g.visiting:
		if framing and panel=="世界地图": street_camera(dt)
		social_step(dt)
	if overlay=="ride":
		ride_time+=dt
		if ride_time>=duration: finish_ride()

func world_input(e):
	if (e is InputEventMouseButton and e.pressed) or e is InputEventMagnifyGesture:
		camera_time=0.
		if overlay=="": tracker=-1
	if overlay!="":
		var key=e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE
		var down=e is InputEventMouseButton and e.pressed
		if key or (down and e.button_index==MOUSE_BUTTON_RIGHT):
			if overlay=="ride": finish_ride()
			else: overlay=""
		elif down and e.button_index==MOUSE_BUTTON_LEFT:
			var id=at(e.position)
			if id!="": act(id)
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			pressed_friend=-1
			if stroll.zone<0 and not editing and gesture=="" and at(e.position)=="":
				# Keep the platform clickable while a visitor is still landing.
				var place=hit_map(map_point(e.position))
				if place>=0 and g.layout.plots[place][0]==Layout.LIFT:
					super.world_input(e)
					return
				var distance=INF
				for i in friend_boxes:
					var box=friend_boxes[i]
					var d=box.get_center().distance_squared_to(e.position)
					if box.has_point(e.position) and d<distance:
						pressed_friend=i
						distance=d
		elif pressed_friend>=0 and gesture=="press" and not editing:
			clear_tool()
			choose_friend(pressed_friend)
			pressed_friend=-1
			return
	super.world_input(e)

# Distinct starting points for five locals and up to ten visiting friends.
const TRAILS=[
	[Vector2(589,569),Vector2(688,690),Vector2(770,505),Vector2(370,636),Vector2(938,361)],
	[Vector2(240,336),Vector2(716,272),Vector2(855,601),Vector2(1088,379),Vector2(451,515)],
	[Vector2(441,396),Vector2(1069,211),Vector2(1033,482),Vector2(664,237),Vector2(745,603)]]
const EXTRA=[Vector2(1087,636),Vector2(316,160),Vector2(548,426),Vector2(1056,153),Vector2(157,517),Vector2(533,673),
	Vector2(912,668),Vector2(820,191),Vector2(1218,420),Vector2(252,389)]

# Re-evaluate walking space when the player moves a building or a companion.
var trail_key=0
var anchors={}
var street_paths={}
var street_positions={}
var paused_walk={}
var street_time=0.

func plan_trails(z):
	var layout=g.layout
	var key=hash([z,layout.sides[z],layout.plots,layout.grades(),g.friends.location,g.town.money.workers(),g.commute.trips.keys(),g.town.money.village.meet,g.community.scene])
	if key==trail_key and not anchors.is_empty(): return
	trail_key=key
	anchors.clear()
	street_paths.clear()
	street_positions.clear()
	g.commute.refresh(g)
	var buildings=[]
	for idx in layout.plots.size():
		var plot=layout.plots[idx]
		if plot[1]==z and Layout.building(plot[0]):
			buildings.append(layout.footprint(idx,plot[2]))
	var ground_grid=g.commute.lattice(layout,z)
	var stops=[]
	if layout.sides[z]>1:
		for j in range(4,layout.plots.size()):
			var house=layout.plots[j]
			if house[1]==z and Layout.building(house[0]) and house[0]!=Layout.LIFT: stops.append(house[2])
	var guests=0
	for i in local_group():
		var habitat=FRIENDS.HOME[i]
		var home=habitat==z
		var p=TRAILS[z][FRIENDS.GROUPS[z].find(i)] if home else EXTRA[guests]
		if not home: guests+=1
		if layout.sides[z]>1:
			if stops.size()>0 and i%3!=0: p=stops[(i-1)%stops.size()]+Vector2(0,67)
			p=p.clamp(Vector2(147,177),layout.extent()-Vector2(147,139))
		var best=INF
		for attempt in 49:
			var q=p
			if attempt>0:
				var offset=Vector2.from_angle(attempt*2.4)*sqrt(attempt)*85.
				q=(p+offset).clamp(Vector2(147,177),layout.extent()-Vector2(147,139))
			var id=Layout.cell(q)
			if ground_grid.is_point_solid(id): continue
			var score=p.distance_to(q)
			for box in buildings:
				if box.grow_individual(66,32,66,28).has_point(q): score+=1300.
			for other in anchors.values():
				if abs(q.x-other.x)<146 and abs(q.y-other.y)<98: score+=800.
			if score<best:
				best=score
				anchors[i]=q
			if best==0.: break

	# Sample short walks along walkable cells instead of moving through facades.
	# These local loops never reserve a shift or pay a second ticket.
	for who in anchors:
		var start=anchors[who]
		for turn in 7:
			var end=(start+Vector2.from_angle(who*2.41+turn*.92)*(145.+33.*(who%4))).clamp(Vector2(110,140),layout.extent()-Vector2(118,116))
			var curve=g.commute.path(layout,z,start-Vector2(0,32),end-Vector2(0,32))
			if curve and curve.get_baked_length()>95. and curve.get_baked_length()<385. and curve.get_point_position(0).distance_to(start)<27.:
				# Preserve clearance between patrols even if two walkers meet mid-segment.
				var clear=true
				for sample in range(1,9):
					var spot=curve.sample_baked(curve.get_baked_length()*sample/8.)
					for other in anchors:
						if other==who: continue
						var near=street_paths[other].get_closest_point(spot) if street_paths.has(other) else anchors[other]
						if spot.distance_to(near)<100.:
							clear=false
							break
					if not clear: break
				if not clear: continue
				street_paths[who]=curve
				break

func street_walk(i,size,t):
	var curve=street_paths[i]
	var length=curve.get_baked_length()
	var seconds=length/(53.*Crew.TEMPO[i])
	var time=fposmod(t,2.*seconds+6.)
	var back=time>=seconds+3.
	if back: time-=seconds+3.
	var u=clampf(time/seconds,0.,1.)
	var stride=Crew.stride_sample(u,minf(.18,.23/seconds))
	var phase=stride.x
	var d=length*(1.-phase if back else phase)
	var point=curve.sample_baked(d)
	var bearing=Crew.heading(curve,d,back)*stride.y
	var f=Crew.step_index(i,phase,length,size,seconds)
	var pose=Crew.travel_pose(i,bearing,f)
	if time>seconds+.23:
		return [Crew.resting(i,t),point,false,0.]
	return [pose[0],point,pose[1],pose[2]]

func trail_icon(n,pos,size):
	draw_texture_rect_region(TRAIL_ART,Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(n%3*418+3,floori(n/3.)*418+3,412,412))

func draw_locals():
	var z=g.layout.zone
	if meetup and not meetup.valid(self): end_chat(4.)
	plan_trails(z)
	for i in anchors:
		var habitat=FRIENDS.HOME[i]
		var p=anchors[i]
		if not g.visiting and g.household.tenants.has(i) and not (meetup and i in meetup.ids): continue
		var t=(street_time-paused_walk.get(i,0.))*Trait.PACE[Trait.KIND[i]]+i*2.53
		var size=Meetup.SIZE[i]*1.22
		var motion=Crew.patrol(i,t,size)
		p.x+=motion[1]
		if not street_paths.has(i) and g.commute.lattice(g.layout,z).is_point_solid(Layout.cell(p)):
			p=anchors[i]
			motion=[Crew.cycle(i,"book",t/4.),0.,false,0.]
		var social=meetup!=null and i in meetup.ids
		var pastime=g.town.money.activity.get(i,g.household.IDLE)
		if not social and pastime==g.household.IDLE and street_paths.has(i):
			motion=street_walk(i,size,t)
			p=motion[1]
		if not social and pastime!=g.household.IDLE:
			p=anchors[i]
			var tex=Crew.frame(i,"nap",roundi(10.+3.*sin(t*2.))) if pastime==g.household.NAP else Crew.cycle(i,"book" if pastime==g.household.BOOK else "sip",t/3.2)
			motion=[tex,0.,false,0.]
		if social:
			motion=meetup.actor(i,p,tick)
			p=motion[1]
		var ground=p
		var depth=0.
		var bank=0.
		if habitat!=0:
			var moving=not social and pastime==g.household.IDLE and z==habitat
			var course=Habitat.arc(habitat,t,size,p.y)
			if moving:
				p.y+=course.x
				depth=course.y
				bank=course.z
				size*=1.-depth*.22
			else: p.y+=5.*sin(t*1.7)
		var arrival=landed==i and tick-landing_time<2.35
		if arrival:
			var blend=smoothstep(.15,2.35,tick-landing_time)
			p=landing_point.lerp(p,blend)-Vector2(0,56*sin(PI*blend))
			ground=p
			depth=0.
			bank=0.
			size*=lerpf(1.08,1.,blend)
		street_positions[i]=p
		var center=screen_point(p)
		var s=size*magnify
		var radius=maxf(14.,s*.47)
		friend_boxes[i]=Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.)
		var lit=not framing and friend_boxes[i].has_point(world_cursor) and overlay==""
		var shadow=screen_point(ground+Vector2(0,size*(Crew.FEET[i]-.5) if habitat==0 else size*.79))
		draw_set_transform(shadow,0.,Vector2(1.,.21)*magnify)
		for k in 7: dot(0.,0.,size*(.34-k*.03),Color(.18,.07,.05,.065 if habitat==0 else .033*(1.-depth)))
		draw_set_transform(Vector2.ZERO)
		if (habitat==1)!=(z==1):
			draw_circle(center,s*.47,Color(.55,.92,1.,.24))
			draw_arc(center,s*.47,0,TAU,50,Color(.87,1.,1.,.87),2.,true)
			draw_arc(center,s*.412,3.8,4.32,12,WHITE,3.,true)
		if habitat==1:
			for k in 3:
				var u=fposmod(t*.55+k*.33,1.)
				draw_arc(center+Vector2(.38+sin(k+u*5)*.07,-u*.72)*s,2.+u*4,0,TAU,16,Color(1.,1.,1.,1.-u),1.5,true)
		if not social and pastime==g.household.NAP and not lit:
			word(center.x+size*.2,center.y-s*.34-6.*sin(t*1.9),37,"Z",18,WHITE)
		if z==0 and neighborhood().weather(g.day) in [4,7] and not social and not arrival:
			canopy(center,s,i)
		if arrival or (lit and not social):
			paint_actor(Crew.perform(i,(tick-landing_time)*.9 if arrival else t*.81,true),center,s)
		else:
			var tint=Color.WHITE.lerp(Color("7ed2ed") if habitat==1 else Color("ebe0ff"),depth*.48)
			tint.a=1.-depth*.21
			draw_set_transform(center,bank*(-1 if motion[2] else 1))
			draw_texture_rect(motion[0],Rect2(Vector2((motion[3]-.5)*s,-.5*s),Vector2(-s if motion[2] else s,s)),false,tint)
			draw_set_transform(Vector2.ZERO)
			if depth>.05: Habitat.traces(self,center,s,t,habitat,depth,motion[2])
		if not framing and ((show_labels and magnify>=.7) or lit or arrival):
			var w=102 if i==4 else 82
			rect(center.x-w*.5,center.y+s*.46,w,30,15,SHADES[habitat],WHITE,1.5,4)
			word(center.x-w*.5,center.y+s*.46+15,w,FRIENDS.NAMES[i],16,WHITE)
		if z==0 and neighborhood().season(g.day)==0 and habitat==0 and not social and not arrival and pastime==g.household.IDLE:
			winter_scarf(center,s,i,motion[2])
	draw_commuters()
	if meetup: meetup.draw(self)
	draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)

func dialog():
	if panel!="世界地图":
		super.dialog()
		return
	friend_boxes.clear()
	if overlay=="ride":
		ride_scene()
		return
	super.dialog()
	if g.visiting or editing or gesture=="moving" or watch_id>=0: return
	var installed=g.layout.station(g.layout.zone)>=0
	button("lift",179,23,145,47,"乘坐电梯" if installed else "安装电梯",Color("b45638") if not installed else SHADES[g.layout.zone],WHITE,19)
	if meetup: button("watchChat",338,680,166,46,"看看小伙伴",TEAL,WHITE,18)
	button("friends",175,737,150,46,"精灵手册",FACE,INK,18)
	if tracker>=0 and g.commute.trips.has(tracker):
		button("stopTracking",515,730,405,53,"跟随 "+FRIENDS.NAMES[tracker]+"    ·    点击停止跟随",TEAL,WHITE,18)
	if overlay=="":
		return
	buttons.clear()
	draw_rect(Rect2(0,0,1440,810),Color("26192e94"))
	if overlay=="album": album()
	else: station_panel()

func album():
	var i=passenger
	var f=g.friends
	var z=f.location[i]
	var accent=SHADES[FRIENDS.HOME[i]]
	var job=g.town.money.workplace(i)
	var workplace=job[0] if job else -1
	var here=z==g.layout.zone and workplace<0
	var happy=tick<joy_until
	var pose=Crew.perform(i,1.-(joy_until-tick)/1.8,true) if happy else Crew.resting(i,tick)
	rect(169,84,1102,642,36,Color("743f2c"),GOLD,3,18)
	rect(178,93,1084,620,30,FACE,GOLD,2)
	rect(743,109,500,586,27,Color("fffbef"),Color("f0d5af"),2)
	word(205,148,182,"精灵手册",30)
	button("dismiss",1182,124,43,40,"×",Color("f4dfbd"),INK,25)
	for row in FRIENDS.GROUPS.size():
		var group=FRIENDS.GROUPS[row]
		for col in group.size():
			var j=group[col]
			var x=194+col*108
			var y=191+row*166
			var lit=target("passport"+str(j),x,y,101,152) or i==j
			var tint=Color(["e4f0d7","d7f2f5","f1e3fc"][row])
			rect(x,y,101,152,18,tint if lit else Color("fffbef"),SHADES[row] if lit else Color("efd5ae"),3 if lit else 1.5)
			paint_actor(pose if j==i else Crew.resting(j,tick),Vector2(x+50,y+51),110. if row==1 else 98.)
			word(x,y+106,101,FRIENDS.NAMES[j],18)
			var place=Layout.REGIONS[f.location[j]]
			var route=g.trains.passenger_line(j)
			if route>=0: place="列车值乘" if j==g.trains.trips[route].driver else "火车旅行"
			elif g.journey.waiting(j): place="排队买票"
			elif j in g.town.money.village.touring: place="结伴旅行"
			elif g.town.money.village.trip_member(j): place="在聚餐"
			elif g.commute.trips.has(j): place="在路上"
			elif g.town.money.busy(j): place="值班中"
			rect(x+10,y+120,81,24,10,tint)
			word(x+10,y+132,81,place,14,INK)
	button("readCareer",775,123,122,42,"职业手帐",TEAL,WHITE,17)
	word(893,151,283,FRIENDS.NAMES[i]+"   ·   "+FRIENDS.SPECIES[i],22)
	var habit=Life.HOBBIES[i]
	var description="%s   ♥ %d    ·    在家 %02d–%02d 时喜欢%s"
	word(755,193,472,description%[Trait.NAME[Trait.KIND[i]],f.affection[i],habit.start,habit.end,habit.name],17,accent)
	shadow_at(Vector2(992,430),95)
	var size=262. if FRIENDS.HOME[i]==1 else 238.
	var portrait_y=426.-size*(Crew.FEET[i]-.5)
	if FRIENDS.HOME[i]!=0: portrait_y=319.+sin(tick*3.)*5.
	paint_actor(pose,Vector2(992,portrait_y),size)
	if happy:
		for k in 7:
			var phase=fposmod((1.8-joy_until+tick)*.8+k*.19,1.)
			var x=992+(1 if k%2 else -1)*(109+k*6+sin(phase*TAU)*6.)
			var y=399-177*phase
			var alpha=sin(phase*PI)
			if i in [3,11]:
				draw_arc(Vector2(x,y),6.+k,0,TAU,32,Color(TEAL,alpha),1.8,true)
				dot(x-3,y-4,2,Color(TEAL,alpha))
			else:
				word(x-24,y,48,"♪" if i in [4,12,13] else ("♥" if k%2 else "✦"),20+k,Color(CORAL if k%2 else GOLD,alpha))
	word(750,469,485,FRIENDS.THANKS[i] if happy else FRIENDS.GREET[i],20)
	for j in 3:
		var stamped=f.visited[i]&(1<<j)
		var x=788+j*139
		rect(x,505,129,38,17,SHADES[j] if stamped else Color("f3e6d5"))
		word(x,524,129,("✓ " if stamped else "")+Layout.REGIONS[j],16,WHITE if stamped else BROWN)
	var closest=g.ties.closest(i)
	var playmate=g.ties.partner(i,local_group(),g.day) if here else -1
	var hint="三站邮戳已集齐" if f.visited[i]==7 else "一起旅行，收集邮戳"
	if closest>=0: hint="好友 "+FRIENDS.name_of(closest)+"   ♥ "+str(g.ties.level(i,closest))
	if playmate>=0:
		if here and z!=0 and FRIENDS.HOME[i]==z:
			button("explore30",778,549,207,42,"潜入海底" if z==1 else "自由飞翔",accent,WHITE,17)
		else: word(766,571,233,hint,16,BROWN)
		var label="约"+FRIENDS.NAMES[playmate]+"一起玩"
		if meetup and i in meetup.ids: label="去看看它们"
		button("playTogether",999,549,207,42,label,TEAL,WHITE,17)
	elif here and z!=0 and FRIENDS.HOME[i]==z:
		button("explore30",818,549,350,42,"潜入海底" if z==1 else "自由飞翔",accent,WHITE,17)
	else: word(760,572,466,hint,17,BROWN)
	if g.commute.trips.has(i):
		button("trackTrip",818,606,350,56,"跟随它   ·   "+g.commute.sample(i).action,accent,WHITE,19)
	elif workplace>=0:
		button("findStaff",818,606,350,56,"去"+work_title(job)+"看它值班",accent,WHITE,19)
	elif here:
		button("petFriend",778,606,207,56,FRIENDS.PET[i]+("  ♥" if f.last_pet[i]!=g.day else ""),Color("f5d5a6"),INK,20)
		button("inviteRide",999,606,207,56,"一起乘电梯" if g.layout.station(z)>=0 else "去安装电梯",accent,WHITE,20)
	else: button("meet",818,606,350,56,"去"+Layout.REGIONS[z]+"找"+FRIENDS.NAMES[i],accent,WHITE,20)

func cabin(x,y,h,joy=false):
	var scale_px=h/1312.
	for k in 22:
		dot(x,y+h*.55,h*(.456-k*.012),Color(1.,.77,.31,.013))
	draw_texture_rect(CABIN,Rect2(x-599.5*scale_px,y,1199.*scale_px,h),false)
	if passenger>=0:
		shadow_at(Vector2(x,y+h*.874),h*.145)
		var height=.874-(Crew.FEET[passenger]-.5)*.38 if FRIENDS.HOME[passenger]==0 else .695+sin(tick*3.)*.011
		paint_actor(Crew.perform(passenger,ride_time if joy else tick,joy),Vector2(x,y+h*height),h*.38)

func station_panel():
	var z=g.layout.zone
	rect(227,98,986,617,34,Color("773c28"),GOLD,3,18)
	rect(235,106,970,595,29,FACE,GOLD,2)
	rect(251,122,409,562,24,Color("674033"),Color("c78351"),3)
	line(455,123,455,168,GOLD,5)
	cabin(455,138,441)
	var name=FRIENDS.NAMES[passenger] if passenger>=0 else "独自出发"
	word(340,616,230,name,25,FACE)
	if local_group():
		button("prevFriend",281,589,54,49,"‹",Color("ffd997"),INK,29)
		button("nextFriend",575,589,54,49,"›",Color("ffd997"),INK,29)
	word(263,657,385,"切换同行精灵" if local_group() else "本站暂无精灵",16,Color("ffe3b9"))
	button("dismiss",1136,126,46,42,"×",Color("f4dfbd"),INK,25)
	word(681,166,478,"星铃电梯",33)
	word(693,216,454,"选择要去的领地",19,BROWN)
	line(721,305,721,563,GOLD,5)
	for k in 3:
		var j=FRIENDS.ORDER[k]
		var y=255+k*128
		var here=j==z
		var active=not here and target("rideTo"+str(j),751,y,410,103)
		dot(721,y+51,15,GOLD)
		dot(721,y+51,11,SHADES[j] if here else FACE)
		rect(751,y,410,103,20,SHADES[j] if here else (Color("ffe2b0") if active else Color("fffaf0")),SHADES[j] if active or here else GOLD,2,4)
		draw_icon([4,14,19][j],Rect2(764,y+10,82,82))
		word(854,y+36,164,Layout.REGIONS[j],23,WHITE if here else INK,HORIZONTAL_ALIGNMENT_LEFT)
		var msg="这里有 %d 位精灵"%g.friends.locals(j).size()
		if passenger>=0 and not (g.friends.visited[passenger]&(1<<j)): msg="可收集新邮戳"
		word(854,y+71,185,msg,16,FACE if here else BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		word(1030,y+51,116,"本站" if here else ("↑  上行" if FRIENDS.LEVELS[j]>FRIENDS.LEVELS[z] else "↓  下行"),20,WHITE if here else SHADES[j])
	word(688,652,476,"全程免费    ·    随时可以搭乘返程",17,BROWN)

func ride_scene():
	var source=g.layout.zone
	var u=clampf(ride_time/duration,0.,1.)
	var t=smoothstep(0.,1.,u)
	var start_level=FRIENDS.LEVELS[source]
	var end_level=FRIENDS.LEVELS[destination]
	var level=lerpf(start_level,end_level,t)
	var up=end_level>start_level
	# Overlapping levels dissolve as the cabin passes the forest.
	for j in FRIENDS.ORDER:
		var dy=level-FRIENDS.LEVELS[j]
		if absf(dy)>=1.: continue
		var a=1. if dy<=0. else 1.-smoothstep(0.,1.,dy)
		draw_texture_rect(LAND[j],Rect2(-270,-153+dy*152.,1980,1116),false,Color(1.,1.,1.,a))
	draw_rect(Rect2(0,0,1440,810),Color("3318324d"))
	for j in 58:
		var x=fposmod(103.7*j,1440.)
		var y=fposmod(73.6*j+level*(830.+j%5*78.),840.)-15
		var radius=2.+j%5
		if level<-.35: draw_arc(Vector2(x,y),radius+4,0,TAU,24,Color(1.,1.,1.,.64),1.8,true)
		else: dot(x,y,radius,Color(1.,.94,.76,.68))
	# Foreground objects belong to fixed altitudes, so a cloud never
	# suddenly turns into a tree when passing the midpoint.
	for item in [[13,1200,180,236],[15,161,680,327],[14,344,125,184],[13,1360,645,322],
				[4,185,-955,468],[4,1304,-620,533],[5,1133,-416,183],[4,366,-362,302],
				[19,1153,-1881,280],[20,1307,-1515,347],[19,307,-1641,178],[20,68,-2001,348]]:
		var y=item[2]+(level+1.)*1090.
		var size=item[3]
		if y<-size or y>810+size: continue
		draw_icon(item[0],Rect2(item[1]-size*.5,y-size*.5,size,size),Color(1.,1.,1.,.91))
	var top=110.+(1. if up else -1.)*51.*cos(t*PI)
	line(720,0,720,top+13,INK,11)
	line(720,0,720,top+13,GOLD,5)
	cabin(720,top,553.,u>.54)
	rect(50,259,220,292,26,Color("462834e8"),GOLD,2,8)
	line(90,321,90,489,GOLD,4)
	for k in 3:
		var y=321+k*84
		var j=FRIENDS.ORDER[k]
		dot(90,y,11,GOLD)
		word(122,y,136,Layout.REGIONS[j],21,WHITE if abs(level-FRIENDS.LEVELS[j])<.5 else Color("e5bca2"),HORIZONTAL_ALIGNMENT_LEFT)
	dot(90,405-level*84,16,FACE)
	dot(90,405-level*84,10,Color("ffa52c"))
	rect(484,729,472,57,27,FACE,GOLD,2,6)
	var text=Layout.REGIONS[source]+("    ↑    " if up else "    ↓    ")+Layout.REGIONS[destination]
	word(484,757,472,text,23)
	button("skipRide",1262,732,148,48,"直接到站",FACE,INK,19)

func ride_cycle(_who,_frame,_point,_size): return false

func draw_commuters():
	draw_set_transform(Vector2.ZERO)
	for who in g.commute.trips:
		var frame=g.commute.sample(who)
		if frame.zone!=g.layout.zone: continue
		var size=frame.size*magnify
		var point=screen_point(frame.pos)
		var t=g.commute.trips[who]
		if tracker==who and not frame.ride:
			var route=t.first
			if (t.has("peer") and t.time>=.60) or (not t.has("peer") and frame.zone!=t.start): route=t.last
			if t.has("detour") and t.time<t.arrive: route=t.detour
			if route:
				for k in range(0,int(route.get_baked_length()),22):
					var d=screen_point(route.sample_baked(k))
					if d.distance_to(point)<size*.5: continue
					dot(d.x,d.y,4.5,Color("805135ad"))
					dot(d.x,d.y-1.,3.,Color("ffefb7"))
		var v=neighborhood()
		if frame.get("peer",-1)>=0:
			var mate=frame.peer
			if g.commute.trips.has(mate):
				var apart=g.commute.sample(mate).pos.distance_to(frame.pos)
				var delta=(1 if mate<who else -1)*(1.-smoothstep(0.,85.,apart))
				var proximity=smoothstep(.32,.41,t.time)*(1.-smoothstep(.59,.68,t.time))
				point.x+=delta*size*lerpf(.39,.34,proximity)
				point.y+=delta*size*.052
		if v.trip_member(who):
			var side=v.meet.ids.find(who)
			var other=v.meet.ids[1-side]
			if g.commute.trips.has(other):
				var peer=g.commute.sample(other)
				if peer.zone==frame.zone:
					var near=1.-smoothstep(0.,68.,peer.pos.distance_to(frame.pos))
					point.x+=(side*2-1)*size*.34*near
		var center=point-Vector2(0,size*(Crew.FEET[who]-.5))
		if FRIENDS.HOME[who]!=0: center.y-=size*(.28+.047*sin(4.*tick+who))
		var shadow=point+Vector2(0,1.)
		shadow_at(shadow,size*.31)
		if frame.ride:
			center.y-=size*(.41+1.22*smoothstep(.12,.88,frame.lift))
			draw_line(center-Vector2(0,size*.48),center-Vector2(0,size*1.15),GOLD,3.)
			rect(center.x-size*.51,center.y-size*.54,size*1.02,size*1.07,size*.17,Color("75462d"),GOLD,2.4,5)
			rect(center.x-size*.44,center.y-size*.44,size*.88,size*.87,size*.12,Color("ffedc7"))
			paint_actor(Crew.resting(who,tick),center,size*.94)
		else:
			var hand=center+Crew.hand(frame.bearing,frame.frame)*size
			if frame.zone==0 and v.weather(g.day) in [4,7]: canopy(center,size,who)
			if ride_cycle(who,frame,point,size): pass
			elif frame.collecting and frame.has("peer"):
				var phase=clampf(frame.pose,0.,1.)
				var delay=.13 if frame.peer>=0 and who<frame.peer else 0.
				var reach=smoothstep(.03+delay,.35+delay,phase)*(1.-smoothstep(.65,.96,phase))
				var clip=("arrange" if frame.action=="浇花" else "checkin" if frame.action=="看招聘公告" else "sit") if frame.peer<0 else ("cuddle" if frame.action=="约会" else "link")
				if t.host and (t.time<.4 or t.time>=.6):
					paint_actor(Crew.resting(who,street_time),center,size,frame.left)
				else: paint_actor(Crew.frame(who,clip,roundi(reach*(Crew.COUNTS[clip]-1)*.61)),center,size,frame.left)
				if frame.peer>=0 and who>frame.peer and reach>.12:
					var pass_to=smoothstep(.22,.78,phase)
					var spot=center+Vector2(lerpf(-.19,-.50,pass_to),.09-.12*sin(pass_to*PI))*size
					if frame.action=="约会": spot=center+Vector2(-.34,-.38*reach)*size
					if frame.action=="约会": word(spot.x-25,spot.y-15,50,"♥",27,CORAL)
					else: draw_texture_rect_region(FLORAL,Rect2(spot-Vector2.ONE*size*.17*reach,Vector2.ONE*size*.34*reach),CUTS[1])
			elif frame.collecting: paint_actor(Crew.resting(who,tick),center,size)
			else:
				var pose=Crew.travel_pose(who,frame.bearing,frame.frame)
				paint_actor(pose[0],center+Vector2(pose[2]*size,0),size,pose[1])
			if frame.action=="送快递" or frame.action=="投递包裹":
				var delivery=smoothstep(.18,.78,frame.get("pose",0.))
				hand=hand.lerp(point-Vector2(0,size*.11),delivery)
				var parcel=size*.42*(1.-smoothstep(.8,1.,delivery))
				draw_texture_rect_region(preload("res://assets/circle/props.png"),Rect2(hand-Vector2.ONE*parcel*.5,Vector2.ONE*parcel),Rect2(724,0,724,724))
			if frame.goods>=0:
				var lift=smoothstep(.45,.535,t.time)
				var pack=hand+Vector2(0,size*.21*(1.-lift))
				var side=Vector2.ONE*size*.32*lift
				var icon=WARES if frame.goods>=3 else GOODS_ATLAS
				draw_texture_rect_region(icon,Rect2(pack-side*.5,side),Rect2(418*(who%3)+4,418*(frame.goods%3)+3,410,410))
		friend_boxes[who]=Rect2(center-Vector2.ONE*size*.52,Vector2.ONE*size*1.04)
		if framing or magnify<.65 or (magnify<1.1 and tracker!=who and not frame.collecting and not friend_boxes[who].has_point(world_cursor)): continue
		var name=FRIENDS.NAMES[who]+" · "+frame.action
		var w=font.get_string_size(name,0,-1,16).x+27.
		var y=center.y-size*(.83 if frame.zone==0 and v.weather(g.day) in [4,7] else .57)-34.
		if frame.get("peer",-1)>who: y-=36.
		rect(center.x-w*.5,y,w,30,15,SHADES[frame.zone],FACE,1.5,4)
		word(center.x-w*.5,y+15,w,name,16,WHITE)

func canopy(center,size,who):
	var top=center+Vector2(-.08,-.46+.018*sin(tick*4.+who))*size
	line(top.x,top.y,center.x-size*.22,center.y+size*.13,Color("9a5d35"),maxf(1.,size*.027))
	draw_texture_rect_region(FLORAL,Rect2(top-Vector2(.51,.38)*size,Vector2(1.02,.765)*size),CUTS[4])

func winter_scarf(center,s,i,left):
	var offset=Vector2(-.035 if left else .035,.091)*s
	var at=center+offset
	var wool=[Color("ad4052"),Color("22696a"),Color("c87c28")][i%3]
	var w=s*.046
	draw_line(at,at+Vector2(.042 if left else -.042,.14)*s,wool,w*1.5,true)
	for n in 2:
		var y=at.y+n*w*.38
		draw_polyline(PackedVector2Array([Vector2(at.x-s*.14,y),Vector2(at.x,y+w*.45),Vector2(at.x+s*.14,y)]),wool.lightened(n*.13),w,true)

func map_seconds(): return street_time
