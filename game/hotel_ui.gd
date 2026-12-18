extends "res://game/resort_ui.gd"

const SPECIALS=preload("res://assets/hotel/specials.png")
const Stay=Inn.Stay
const FOYER=preload("res://assets/hotel/lobby.png")
const CAFE=preload("res://assets/hotel/dining.png")
const BEDS=[preload("res://assets/hotel/bedroom.png"),preload("res://assets/hotel/suite.png")]
const BATHS=[preload("res://assets/hotel/onsen0.png"),preload("res://assets/hotel/onsen1.png"),preload("res://assets/hotel/onsen2.png")]
const FURNITURE=preload("res://assets/hotel/furnishings.png")
var room_key=0
var directory=false
var last_stop=""

func enter_room(j):
	super.enter_room(j)
	room_key=0
	directory=false
	last_stop=""

func act(id):
	if at_resort() and not g.visiting and watch_id<0:
		if id.begins_with("serveTea"):
			super.act("innPet"+id.trim_prefix("serveTea"))
			return
		if id=="innList":
			directory=not directory
			return
		if id.begins_with("innKey"):
			room_key=int(id.trim_prefix("innKey"))
			directory=false
			inn_mode=0
			inn_tea=-10.
			return
		if id.begins_with("innMode"):
			directory=false
			inn_tea=-10.
	var booked=booked_room if id=="innClose" else 0
	super.act(id)
	if booked: room_key=booked

func draw_room():
	if not at_resort():
		super.draw_room()
		return
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	var z=p[1]
	var people=h.guests.duplicate()
	var free=off_duty(z)
	for who in h.pals:
		if who in h.get("trip",[]): people.append({"who":who,"local":true,"room":-1})
		elif who in free: people.append({"who":who,"local":true,"room":0})
	if inn_mode==0 and not h.level and not people and h.staff.max()<0 and not h.get("interiors",{}):
		if tourist_origin!="": enter_room(indoor)
		super.draw_room()
		if not g.visiting: button("innDesk",1190,24,220,51,"酒店经营 · 扩建",TEAL,WHITE,19)
		return

	# Each room shares a single itinerary. Switching cameras never summons guests.
	var routes={}
	var parties={}
	var local_stop=Stay.SPRING if h.level>=2 and g.hour>=15. and g.hour<18. else Stay.DINING
	for i in people.size():
		var a=people[i]
		if not routes.has(a.room):
			if a.room==-1: routes[a.room]=Club.trip_route(h,g.hour)
			elif a.room==0: routes[a.room]=[local_stop,"伙伴做客",0.]
			else: routes[a.room]=Inn.Holiday.route(h,a,g.day,g.hour)
			parties[a.room]=[]
		parties[a.room].append(i)
	if not parties.has(room_key) or room_key==0:
		directory=false
		room_key=parties.keys()[0] if parties else 0
	if watch_id in h.get("trip",[]): room_key=-1
	if watch_id>=0:
		for a in h.guests:
			if a.get("hosted",false) and a.who==watch_id: room_key=a.room
	var route=routes.get(room_key,[Stay.LOBBY,"等待旅客",0.])
	var venue=route[0] if inn_mode==0 else inn_mode%4
	if watch_id>=0 and watch_id in h.staff:
		venue=[Stay.LOBBY,Stay.ROOM,Stay.DINING][h.staff.find(watch_id)]
	var visible_ids=[]
	for i in people.size():
		var key=people[i].room
		if routes[key][0]==venue and (venue!=Stay.ROOM or key==room_key): visible_ids.append(i)
	var assigned=parties.get(room_key,[])
	var suite=room_key>0 and people[assigned[0]].kind==3
	match venue:
		Stay.LOBBY: draw_foyer(people,visible_ids,routes,h.staff[0])
		Stay.ROOM: draw_bedroom(people,visible_ids,clampi(assigned.size(),1,3),suite,route,h.staff[1],Club.room_data(h,room_key if room_key>0 else 201))
		Stay.FAIRGROUND: draw_festival(people,assigned,z)
		Stay.TRAIL: draw_companions(people,assigned,route,z)
		Stay.DINING: draw_dining(people,visible_ids,h.staff[2])
		Stay.SPRING: draw_garden(people,visible_ids,z,h)
	if g.visiting or watch_id>=0: return
	if directory: buttons.clear()
	if last_stop!="" and last_stop!=route[1] and inn_mode==0 and route[1] in ["乘电梯","放行李","乘梯回房"]:
		g.chimes.ding([784,988])
	last_stop=route[1]
	draw_hotel_nav(people,h,parties,routes,route,venue)

func draw_hotel_nav(people,h,parties,routes,route,venue):
	button("mapBack",25,24,160,49,"‹  世界地图",FACE,INK,20)
	button("innClock",1188,24,227,49,"%02d:%02d  ·  %s"%[int(g.hour),int(g.hour*60)%60,["暂停","1×","3×","8×"][g.speed]],TEAL,WHITE,19)
	var title=Stay.STOPS[venue]
	if venue==Stay.LOBBY and room_key and route[1] in ["乘电梯","乘梯回房"]:
		title="酒店电梯   ↑   %d 楼"%floori(room_key/100.)
	if h.has("trip"):
		button("followTrail",201,24,181,49,"跟随旅伴",TEAL if room_key==-1 else FACE,WHITE if room_key==-1 else INK,19)
	if venue==Stay.ROOM: button("editSuite",1212,99,200,50,"自由装修",TEAL,WHITE,20)
	if venue==Stay.DINING or venue==Stay.SPRING: button("quickBath" if venue==Stay.SPRING else "quickMeal",25,99,194,50,"特色菜单" if venue==Stay.DINING else "温泉服务",FACE,INK,20)
	if room_key>0 and venue==Stay.ROOM: title=Inn.ROOMS[people[parties[room_key][0]].kind]
	var subtitle=route[1] if venue==route[0] else "旅客在"+Stay.STOPS[route[0]]
	if not room_key: subtitle=route[1]
	rect(418,21,604,56,24,FACE,GOLD,2,5)
	word(422,49,596,"%s  ·  %s  ·  %d / %d 位"%[title,subtitle,people.size(),Inn.CAP[h.level]],21)
	if inn_greeting in range(people.size()) and tick-inn_tea<3.6:
		var a=people[inn_greeting]
		rect(424,99,592,56,22,FACE,GOLD,2,5)
		if a.room<=0 or a.get("hosted",false): word(431,127,578,FRIENDS.NAMES[a.who]+"   ·   "+FRIENDS.GREET[a.who],18)
		else:
			var spend=0
			for order in a.get("orders",{}).values(): spend+=order[1]
			word(431,127,578,"%s · %s · %d 室 · 房费 %d · 服务 %d"%[a.origin,FRIENDS.SPECIES[a.who],a.room,a.cost,spend],18)
	elif not people:
		rect(473,111,494,50,22,FACE,GOLD,2,5)
		word(478,136,484,"打开酒店经营，接待今天的第一组旅客",20)
	for j in 5:
		var mode=[0,4,3,1,2][j]
		if mode==2 and h.level<2: continue
		button("innMode"+str(mode),26+j*151,727,140,54,["随行","大堂","客房","餐厅","温泉庭院"][j],TEAL if inn_mode==mode else FACE,WHITE if inn_mode==mode else INK,20)
	if h.guests:
		if room_key>0 and venue==Stay.DINING and route[0]==venue:
			button("serveTea"+str(parties[room_key][0]),1213,98,196,45,"请喝热茶",FACE,INK,18)
		button("innList",814,727,244,54,"%d 室   ·   换一组  ⌃"%room_key if room_key>0 else "查看住客房号",FACE,INK,20)
	elif people and venue==Stay.DINING and route[0]==venue:
		button("innTea",814,727,244,54,"请喝热茶",FACE,INK,20)
	button("innDesk",1084,724,329,58,"酒店经营   ·   "+("接待与扩建" if h.level<3 else "查看收支"),TEAL,WHITE,21)
	if directory and h.guests:
		var keys=parties.keys().filter(func(k):return k>0)
		var rows=ceili(keys.size()/2.)
		var top=697-rows*66-77
		rect(249,top,942,707-top,28,FACE,GOLD,3,12)
		word(257,top+35,926,"选择房号随行    ·    次日 9 点退房",22)
		for i in keys.size():
			var k=keys[i]
			var a=people[parties[k][0]]
			button("innKey"+str(k),273+i%2*452,top+64+floori(i/2.)*66,439,52,"%d  ·  %s  ·  %s"%[k,Inn.ROOMS[a.kind],routes[k][1]],TEAL if k==room_key else Color("f6dbb3"),WHITE if k==room_key else INK,19)

func furnishing(index,x,y,size):
	var source=Rect2(2+index%2*627,2+floori(index/2.)*627,623,623)
	draw_texture_rect_region(FURNITURE,Rect2(x-size*.5,y-size*.5,size,size),source)

func hotel_pose(who,clip,x,y,size,flip=false):
	var phase=tick*Crew.TEMPO[who]*.27+who*.37
	var center=Vector2(x,y-(Crew.FEET[who]-.5)*size)
	if FRIENDS.HOME[who]!=0: center.y-=size*.075+3.*sin(phase*6.)
	shadow_at(Vector2(x,y),size*.29)
	paint_actor(Crew.cycle(who,clip,phase),center,size,flip)

func walk_to(who,point,size,distance,reverse,bag=true,zoom=1.):
	var stride=.983/4.32 if bag else (Crew.STRIDE[who] if FRIENDS.HOME[who]==0 else .36)
	var clip="roll" if bag else "move"
	var idx=posmod(roundi(distance/(size*stride)*Crew.COUNTS[clip]),Crew.COUNTS[clip])
	var dx=.093 if bag else Crew.PIVOT_X[who]
	var dy=.346 if bag else Crew.FEET[who]-.5+(.076 if FRIENDS.HOME[who]!=0 else 0.)
	shadow_at(point,size*.29)
	lift_camera(zoom)
	paint_actor(Crew.frame(who,clip,idx),point-Vector2(-dx if reverse else dx,dy)*size,size,reverse)

func restore_crop(tex,section,shift=Vector2.ZERO):
	var scale_xy=tex.get_size()/Layout.BASE
	draw_texture_rect_region(tex,Rect2(section.position+shift,section.size),Rect2(section.position*scale_xy,section.size*scale_xy))

func lift_camera(zoom):
	draw_set_transform(Vector2(720,405)*(1.-zoom),0.,Vector2.ONE*zoom)

func draw_foyer(people,ids,routes,reception):
	var queue=[]
	var riding=[]
	var progress=0.
	var returning=false
	var floor_no=1
	var car=0
	# A late check-in may coincide with the evening trip. The family
	# arriving with luggage has priority over the return queue.
	for i in ids:
		var k=people[i].room
		if routes[k][1] not in ["等候登记","准备退房","乘梯回房"]:
			car=k
			break
	for i in ids:
		var a=people[i]
		var route=routes[a.room]
		if route[1] in ["等候登记","准备退房"] or (car and car!=a.room) or riding.size()>=3:
			queue.append(i)
		else:
			car=a.room
			riding.append(i)
			returning=route[1]=="乘梯回房"
			progress=.48+route[2]*.52 if returning else route[2]
			floor_no=maxi(floor_no,floori(a.room/100.))
	var zoom=1.+1.04*smoothstep(.55,.79,progress)
	var ascent=smoothstep(.75,.98,progress)
	var rise=102.*ascent
	lift_camera(zoom)
	draw_texture_rect(FOYER,Rect2(Vector2.ZERO,Layout.BASE),false)
	shadow_at(Vector2(156,688),117)
	lift_camera(zoom)
	furnishing(3,156,527,366)
	if reception>=0:
		paint_actor(Crew.resting(reception,tick),Vector2(1131,367),224)
		restore_crop(FOYER,Rect2(1011,412,429,149))
	for j in queue.size():
		var id=queue[j]
		var x=311+j%6*114
		var y=526+floori(j/6.)*140
		prop(1,Vector2(x,y-18),Vector2.ONE*126)
		hotel_pose(people[id].who,"sit",x,y,145)
		lift_camera(zoom)
		target("innPet"+str(id),x-45,y-98,90,100)

	# Slide two leaves into the jambs, then move the lit cabin with its passengers.
	var opening=smoothstep(.50,.64,progress)*(1.-smoothstep(.91,1.,progress))
	if opening>0.:
		rect(622,208,196,302,1,Color("361822"))
		for k in 3:
			var panel_x=627+k*63
			restore_crop(FOYER,Rect2(889,204,60,248),Vector2(panel_x-889,23-rise))
			rect(panel_x,227-rise,60,248,4,Color("60272885"),GOLD,2)
		for k in 2:
			var light_x=649+142*k
			for ring in 9: dot(light_x,279-rise,23-ring*2,Color(1.,.67,.21,.09))
			dot(light_x,279-rise,9,FACE)
		rect(625,404-rise,190,5,2,GOLD)
		rect(622,472-rise,196,36,2,Color("e4a552"),GOLD,3)
		for k in 3: line(622,508-rise+k*45,818,508-rise+k*45,Color("bf7c43"),3)
		if rise>0.: restore_crop(FOYER,Rect2(620,93,200,115))
		rect(682,151,76,42,17,INK,GOLD,2)
		word(682,172,76,"%d F"%roundi(lerpf(1.,floor_no,ascent)),20,FACE)
	for j in riding.size():
		var id=riding[j]
		var who=people[id].who
		var n=riding.size()
		var scale_px=299.-(n-1)*25.
		var start=Vector2(1089-j*205,638.+j*22.)
		var finish=Vector2(720+((n-1)*.5-j)*59,504.-rise)
		var pos=start
		var u=smoothstep(.48,.69,progress)
		if progress<.31:
			var travel=smoothstep(0.,.31,progress)*1130.
			pos.x+=travel-1130.
			walk_to(who,pos,scale_px,travel,false)
		elif progress<.48:
			var phase=(progress-.31)/.17
			shadow_at(pos,scale_px*.28)
			paint_actor(Crew.frame(who,"checkin",roundi(phase*11.)),pos-Vector2(0,(Crew.FEET[who]-.5+(.075 if FRIENDS.HOME[who]!=0 else 0.))*scale_px),scale_px)
		else:
			pos=start.lerp(finish,u)
			var start_size=scale_px
			scale_px=lerpf(scale_px,[0.,215.,142.,103.][n],u)
			if progress<.69:
				# Integrate the reciprocal projected stride as the guests recede.
				var ratio=scale_px/start_size
				var distance=start.distance_to(pos)
				if ratio<.999: distance*=ratio*log(ratio)/(ratio-1.)
				walk_to(who,pos,scale_px,distance,finish.x<start.x,not returning,zoom)
			else:
				shadow_at(pos,scale_px*.29)
				lift_camera(zoom)
				paint_actor(Crew.resting(who,tick+j),pos-Vector2(0,(Crew.FEET[who]-.5+(.075 if FRIENDS.HOME[who]!=0 else 0.))*scale_px),scale_px)
		if zoom==1.: target("innPet"+str(id),pos.x-scale_px*.38,pos.y-scale_px*.7,scale_px*.76,scale_px*.72)
	if opening>0.:
		var w=98.*(1.-opening)
		if w>0.:
			restore_crop(FOYER,Rect2(720-w,208,w,302),Vector2(w-98,0))
			restore_crop(FOYER,Rect2(720,208,w,302),Vector2(98-w,0))
	draw_set_transform(Vector2.ZERO)

func draw_bedroom(people,ids,count,suite,route,cleaner,decor):
	if decor[0]: suite=decor[0]==2
	var sleeping=route[1]=="熟睡"
	draw_texture_rect(BEDS[int(suite)],Rect2(Vector2.ZERO,Layout.BASE),false,Color("c5bad8") if sleeping else WHITE)
	var size=[0.,696.,555.,426.][count]*decor[3]/100.
	var dx=size*1.03
	var base=684.+decor[2]
	if count<3 and decor==Club.INTERIOR:
		shadow_at(Vector2(149,650),106)
		furnishing(3,149,527,299.)
	placed_objects(decor,0)
	var margin=715.-(size+(count-1)*dx)*.5
	for j in count:
		var x=720.+clampf(decor[1],-margin,margin)+(j-(count-1)*.5)*dx
		var y=base-size*.34
		shadow_at(Vector2(x,base-8),size*.48)
		furnishing(int(suite),x,y,size)
		if not ids: continue
		var id=ids[j]
		var who=people[id].who
		var pillow=y+size*.005
		if sleeping:
			var t=tick*.23+j*.32+who*.14
			var width=size*.82
			shadow_at(Vector2(x,pillow),size*.25)
			paint_actor(Crew.cycle(who,"tuck",t),Vector2(x,pillow-.166*width),width)
			for k in 2:
				var u=fposmod(t*.71+k*.5,1.)
				word(x-size*.35+16*sin(PI*u),pillow-size*(.26+.18*u),54,"z",int(19+u*14.),Color(1.,.96,.84,.9*sin(u*PI)))
		elif route[1]=="放行李":
			var u=smoothstep(1.,1.22,route[2])
			var distance=720.+(count-1-j)*dx
			walk_to(who,Vector2(x-(1.-u)*distance,695.),minf(334.,size*.73),u*distance,false)
		else:
			var clip="book" if route[1]=="读绘本" else ("nap" if route[1]=="准备睡觉" else "sit")
			hotel_pose(who,clip,x,pillow+12,minf(364.,size*.63),j==1)
		target("innPet"+str(id),x-size*.43,base-size*.68,size*.86,size*.71)
	placed_objects(decor,1)
	if cleaner>=0 and (not ids or watch_id==cleaner):
		hotel_pose(cleaner,"polish",1250,698,263,true)

func draw_dining(people,ids,chef):
	draw_texture_rect(CAFE,Rect2(Vector2.ZERO,Layout.BASE),false)
	if chef>=0:
		paint_actor(Crew.cycle(chef,"knead",tick*.32),Vector2(280,345),224)
		restore_crop(CAFE,Rect2(158,385,245,129))
	# Seat a booking together. Unrelated singles can share spare seats.
	var parties={}
	for id in ids:
		var key=people[id].room
		if not parties.has(key): parties[key]=[]
		parties[key].append(id)
	var seating=[[]]
	for party in parties.values():
		for start in range(0,party.size(),3):
			var batch=party.slice(start,start+3)
			var table=seating.filter(func(row): return row.size()+batch.size()<=3)
			if table: table[0].append_array(batch)
			else: seating.append(batch)
	var tables=seating.size()
	var width=minf(590.,1360./tables)
	for group in tables:
		var x=720+(group-(tables-1)*.5)*width
		var seats=seating[group].size()
		var size=width*.77
		var y=699-size*.43
		shadow_at(Vector2(x,700),size*.45)
		for j in seats:
			var id=seating[group][j]
			var a=people[id]
			var center=x+(j-(seats-1)*.5)*width*(.32 if seats>2 else .49)
			var middle=j==1 and seats==3
			if seats==1: center-=.24*width
			var clip="taste" if j%2==0 else "sip"
			var served=tick-inn_tea<2.7 and id==inn_greeting
			var feet=y+size*(.066 if j==0 else .048)
			if middle: feet=y-size*.085
			if FRIENDS.HOME[a.who]!=0: feet-=size*.052
			var chair=width*.403
			shadow_at(Vector2(center,feet+chair*.25),chair*.38)
			prop(1,Vector2(center,feet-chair*.148),Vector2.ONE*chair)
			if served:
				var top=feet-(Crew.FEET[a.who]-.5+(.075 if FRIENDS.HOME[a.who]!=0 else 0.))*width*.53
				paint_actor(Crew.cycle(a.who,"sip",(tick-inn_tea)/2.7),Vector2(center,top),width*.53,j==seats-1)
			else: hotel_pose(a.who,clip,center,feet,width*.53,j==seats-1)
			target("innPet"+str(id),center-width*.16,feet-size*.52,width*.32,size*.52)
		furnishing(2,x,y+size*.09,size)

		# Present the locked order, even after the menu has changed.
		for j in seats:
			var a=people[seating[group][j]]
			if a.room<=0: continue
			var slot=Club.slot_for(a,g.day,g.hour,Stay.DINING)
			var plate=a.get("orders",{}).get(slot,[-1,0])[0]
			if plate>=0:
				special(plate,Vector2(x+(j-(seats-1)*.5)*size*.233,y+size*.19),size*.232)

func draw_garden(people,ids,z,h):
	draw_texture_rect(BATHS[z],Rect2(Vector2.ZERO,Layout.BASE),false)
	var bathers=mini(6,ids.size())
	for j in bathers:
		var id=ids[j]
		var who=people[id].who
		var t=tick*.26+j*.367
		var size=minf(298.,1250./bathers)
		var x=720+(j-(bathers-1)*.5)*minf(251.,864./bathers)
		var y=[439.,426.,447.][z]+6.*sin(t*4.)
		var tex=Crew.cycle(who,"soak",tick*.217*Crew.TEMPO[who]+j*.324)
		var cut=.68+.016*sin(t*6.)
		draw_texture_rect_region(tex,Rect2(x-size*.5,y-size*cut,size,size*cut),Rect2(Vector2.ZERO,tex.get_size()*Vector2(1.,cut)))
		for k in 3:
			var wave=fposmod(t+k/3.,1.)
			draw_set_transform(Vector2(x,y),0.,Vector2(1.,.12))
			draw_arc(Vector2.ZERO,size*(.26+.18*wave),0.,TAU,48,Color(1.,1.,1.,.72-wave*.72),2.,true)
		draw_set_transform(Vector2.ZERO)
		target("innPet"+str(id),x-size*.34,y-size*.6,size*.68,size*.6)
	for j in 32:
		var t=fposmod(j*.42+tick*.18,1.)
		dot(240+j*32+21.*sin(t*4.+j),446.-142.*t,15.+t*32.,Color(1.,.94,.83,.07*sin(PI*t)))
	var service=h.get("bath",0)
	for id in ids:
		var order=people[id].get("orders",{}).get("3",[])
		if order:
			service=maxi(0,order[0]-3)
			if service: break
	if bathers and ids.size()<=6:
		shadow_at(Vector2(207,678),119)
		special(3+service,Vector2(207,574),210)
		shadow_at(Vector2(1239,677),111)
		special(3,Vector2(1239,579),196)
	var n=ids.size()-bathers
	for j in n:
		var id=ids[bathers+j]
		var x=720+(j-(n-1)*.5)*209.
		hotel_pose(people[id].who,"sip",x,682,243,j%2)
		target("innPet"+str(id),x-88,498,176,180)

# Variable crops follow the clear gutters on the hand-painted atlas.
const CROPS=[
	Rect2(0,0,414,392),Rect2(418,0,413,392),Rect2(834,0,420,392),
	Rect2(8,398,371,378),Rect2(410,400,414,376),Rect2(827,396,427,380),
	Rect2(0,780,361,454),Rect2(430,780,391,450),Rect2(834,790,420,440)]

func special(kind,center,size):
	var area=CROPS[kind]
	var dims=area.size*(size/area.size[area.size.max_axis_index()])
	draw_texture_rect_region(SPECIALS,Rect2(center-dims*.5,dims),area)

func decoration(kind,point,size):
	if kind<3:
		if kind!=1:
			for j in 6: dot(point.x,point.y,size*(.71-j*.07),Color(1.,.69,.24,.036+.01*sin(2.*tick)))
		special(kind+6,point,size)
	else: prop(kind-3,point,Vector2.ONE*size)

func placed_objects(decor,layer):
	for o in decor[4]:
		if o[4]!=layer: continue
		var point=Vector2(o[1],o[2])
		if o[0]!=8: shadow_at(point+Vector2(0,o[3]*.42),o[3]*.33)
		decoration(o[0],point,o[3])

func draw_companions(people,ids,route,z):
	var bg=BATHS[z] if z else (preload("res://assets/world/snowpark.png") if neighborhood().season(g.day)==0 else OUTSIDE)
	draw_texture_rect(bg,Rect2(Vector2.ZERO,Layout.BASE),false)
	var t=route[2]
	var meeting=smoothstep(.43,.56,t)*(1.-smoothstep(.65,.78,t))
	var approach=smoothstep(0.,.31,t)
	var leave=smoothstep(.83,1.,t)
	var spread=137.-39.*smoothstep(.31,.41,t)*(1.-smoothstep(.78,.83,t))-14.*meeting
	var center=720.-320.*(1.-approach)+265.*leave
	for j in ids.size():
		var id=ids[j]
		var who=people[id].who
		var size=330. if FRIENDS.HOME[who]==0 else 362.
		var foot=Vector2(center+(1 if j else -1)*spread+(254 if j==2 else 0.)-(97 if ids.size()==3 else 0),646.)
		if t<.31 or t>.83:
			walk_to(who,foot,size,approach*320.+leave*265.+9*j,false,false)
		elif t<.34 or t>.80:
			var turn=roundi(4.*(1.-smoothstep(.31,.34,t)+smoothstep(.80,.83,t)))
			var pos=foot-Vector2(Crew.turn_shift(who,turn),Crew.FEET[who]-.5+(.076 if FRIENDS.HOME[who]!=0 else 0.))*size
			shadow_at(foot,size*.27)
			paint_actor(Crew.frame(who,"turn",turn),pos,size)
		else:
			var tex=Crew.cycle(who,"link",tick*.31+j*.19)
			if j==2: tex=Crew.cycle(who,"cheer",tick*.26)
			elif meeting>0.: tex=Crew.frame(who,"cuddle",roundi(meeting*(5.5+.55*sin(tick*2.))))
			shadow_at(foot,size*.27)
			var pos=foot-Vector2(0,size*(Crew.FEET[who]-.5)+meeting*2.3*sin(tick*2.4))
			if FRIENDS.HOME[who]!=0: pos.y-=26.+4.*sin(3.*tick+j)
			paint_actor(tex,pos,size,j>0)
		target("innPet"+str(id),foot.x-89,foot.y-size*.75,178,size*.75)
	if meeting>.65:
		var y=286+sin(tick*3.)*6
		word(center-93,y,186,"♥",41,CORAL)
	if z==0 and neighborhood().season(g.day)==0: Climate.particles(self,0,0,1440,810,63,true)

func draw_festival(people,assigned,z):
	draw_texture_rect(PLAZAS[z],Rect2(Vector2.ZERO,Layout.BASE),false,Color("ad9fdb"))
	for j in 15:
		var x=58.+95.*j
		var y=98.+33.*sin(.72*j)
		line(x-95,98.+33.*sin(.72*(j-1)),x,y,INK,2.)
		dot(x,y+8,8,Color("fff19f"))
		for r in 6: dot(x,y+8,12.+r*4.,Color(1.,.68,.15,.08))
	for j in 2:
		var pt=Vector2(211+j*1008,509)
		shadow_at(pt,188)
		fair_prop(j,pt,391)
		fair_prop(3,Vector2(438+j*564,482),305)
	for j in assigned.size():
		var i=assigned[j]
		var x=720.+(j-(assigned.size()-1)*.5)*272.
		var y=622.+30.*cos(j*2.)
		hotel_pose(people[i].who,"lantern",x,y,355,x>720.)
		target("innPet"+str(i),x-117,y-245,234,248)
	party_sky(neighborhood().season(g.day))

func party_sky(kind):
	var color=[Color("fff5cd"),Color("ffbbd8"),Color("cdfaff"),Color("ffca62")][kind]
	for j in 58:
		var y=fposmod(41.*j+(36.+j%17)*tick,800.)
		var x=fposmod(89.*j+27.*sin(y*.012+j),1440.)
		if kind==2: draw_arc(Vector2(x,800-y),7+j%6,0.,TAU,16,Color(color,.57),1.5,true)
		elif kind in [1,3]: line(x,y,x+6*sin(y*.02+j),y+4,Color(color,.78),4.)
		else: dot(x,y,1.5+j%3,Color(color,.7))
