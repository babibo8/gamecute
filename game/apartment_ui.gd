extends "res://game/venues.gd"

const Flats=preload("res://game/apartments.gd")
const Suite=preload("res://game/room.gd")
var stories=[]
var crown
var footing
var lens
var suite_sun
var backdrop
var suite_edit=false
var overview=false
var scene_floor=0.
var suite_view
var suite
var level_index=0
var flat_pool=[]
var renter=-1
var quoted_rent=0
var nights=0
var counter=-1
const Life=preload("res://game/household.gd")
var diary_open=false
var applicants_open=false
var building_page=0
var suite_base=0

func wing_title(j,base):
	if j==0: return "主公寓 · "+("东翼" if base==0 else "西翼")
	return building_name(j).split(" · ")[0]+" · %d–%d 楼"%[base+1,mini(base+3,g.layout.plots[j][3].size())]

func floor_label(i):
	return "%d 楼"%((i%3 if indoor==0 else i)+1)

func open_annex():
	var plot=g.layout.plots[0]
	if not Flats.residential(plot): return
	open_world()
	region(plot[1])
	enter_room(0)
	for j in plot[3].size():
		if Flats.due([plot[3][j]]): return
	for j in plot[3].size():
		if plot[3][j][1]<0:
			select_suite(j)
			place_lens(1.)
			return

func buildings():
	var group=[[0,-1]]
	for j in g.layout.plots.size():
		var p=g.layout.plots[j]
		if Flats.residential(p):
			for start_at in range(0,p[3].size(),3): group.append([j,start_at])
	return group

func book():
	var group=buildings()
	if building_page>=group.size(): building_page=0
	if building_page==0:
		super.book()
	else:
		var j=group[building_page][0]
		var start_at=group[building_page][1]
		var plot=g.layout.plots[j]
		var units=plot[3]
		rect(288,114,864,582,32,FACE,GOLD,3,14)
		word(330,166,386,wing_title(j,start_at),23,INK,HORIZONTAL_ALIGNMENT_LEFT)
		button("close",1076,140,45,41,"×",Color("f4daba"),INK,25)
		var subtotal=0
		for row in units.slice(start_at,start_at+3):
			if row[Flats.LEFT]>0: subtotal+=row[Flats.RATE]
		word(647,168,406,"本页日租金   ·   %d 金币"%subtotal,18,TEAL)
		for k in 3:
			var i=start_at+k
			var y=217+k*126
			rect(318,y,804,114,20,PAPER,Color("efd6ae"),2)
			var vacant=i>=units.size() or units[i][Flats.TENANT]<0
			var name="待扩建" if i>=units.size() else "空房"
			var label="去加盖" if i>=units.size() else "去招租"
			if not vacant:
				var row=units[i]
				name=FRIENDS.NAMES[row[Flats.TENANT]]
				label="去续租" if not row[Flats.LEFT] else "进屋看看"
				word(598,y+57,325,"%d 金币 / 天    ·    剩 %d 天"%[row[Flats.RATE],row[Flats.LEFT]],20,TEAL if row[Flats.LEFT] else CORAL)
			word(359,y+57,223,"%d 楼    ·    %s"%[(k if j==0 else i)+1,name],21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
			if i<=units.size(): button("findSuite"+str(i),934,y+32,157,51,label,TEAL,WHITE,19)
	if group.size()>1:
		button("prevBlock",322,615,145,48,"‹ 上一页",HONEY,INK,19)
		word(470,639,290,"第 %d 页  /  共 %d 页"%[building_page+1,group.size()],20)
		button("nextBlock",768,615,145,48,"下一页 ›",HONEY,INK,19)
	button("addApartment",929,615,188,48,"＋ 新建公寓",TEAL,WHITE,19)


func in_apartment():
	return panel=="屋内" and indoor>=0 and indoor<g.layout.plots.size() and Flats.residential(g.layout.plots[indoor])

func enter_room(j):
	super.enter_room(j)
	if not in_apartment(): return
	var units=g.layout.plots[j][3]
	g.household.sync(g)
	var initial=0
	if not g.visiting:
		for i in units.size():
			if Flats.due([units[i]]):
				initial=i
				break
	select_suite(initial)

func select_suite(i):
	var old_base=suite_base
	suite_base=i-i%3
	level_index=i
	var row=g.layout.plots[indoor][3][i]
	diary_open=false
	applicants_open=false
	counter=-1
	renter=row[Flats.TENANT]
	if not g.visiting:
		flat_pool=Flats.available(g.layout.plots)
		if renter<0 and flat_pool:
			renter=flat_pool[0]
			for who in flat_pool:
				if g.friends.location[who]==g.layout.zone:
					renter=who
					break
		quoted_rent=row[Flats.RATE] if row[Flats.RATE] else Lease.BASE[i%3]
		nights=row[Flats.TERM] if row[Flats.TERM] else Lease.PREFERRED[i%3]
	if not suite_view:
		suite_view=SubViewport.new()
		suite_view.own_world_3d=true
		suite_view.size=Vector2i(1440,810) if g.economy else Vector2i(1920,1080)
		suite_view.msaa_3d=g.get_viewport().msaa_3d
		add_child(suite_view)
		lens=Camera3D.new()
		lens.environment=g.camera.environment
		lens.projection=Camera3D.PROJECTION_ORTHOGONAL
		suite_view.add_child(lens)
		backdrop=Sprite3D.new()
		backdrop.texture=terrain_for(g.layout.zone)
		backdrop.shaded=false
		backdrop.position.z=-44.
		lens.add_child(backdrop)
		suite_sun=g.sun.duplicate()
		suite_view.add_child(suite_sun)
		scene_floor=level_index
		overview=g.layout.plots[indoor][3].size()>1 or g.layout.grade(indoor)>0
		build_cutaway()
		place_lens(1.)
	else:
		if old_base!=suite_base or stories.size()!=mini(3,g.layout.plots[indoor][3].size()-suite_base):
			overview=true
			build_cutaway()
		suite=stories[i%3]
		frame_floor()

func build_cutaway():
	var z=g.layout.zone
	var units=g.layout.plots[indoor][3]
	for room in stories:
		room.visible=false
		room.queue_free()
	stories.clear()
	for j in mini(3,units.size()-suite_base):
		var row=units[suite_base+j]
		var room=Suite.new()
		stories.append(room)
		suite_view.add_child(room)
		room.clock_source=g
		room.position.y=j*Suite.HEIGHT
		room.build(row[Flats.STYLE],row[Flats.STYLE],z)
		room.windowsill.texture=LAND[z]
		var pane=LAND[z].get_size()
		room.windowsill.region_rect=Rect2(0,0,pane.y*.89,pane.y)
		room.windowsill.pixel_size=3.08/pane.y
		room.daylight=g.rooms[0].daylight
		room.decorate(row[0],row[0])
		room.plan.spots=Flats.furniture(row)
		room.arrange(room.plan.spots)
		if row[1]>=0: room.dress_chair(g.town.money.chairs[row[1]])
	suite=stories[level_index%3]
	crown=stories[0].roof(z)
	crown.position.y=Suite.HEIGHT*stories.size()
	for j in stories.size(): stories[j].grow_home(g.layout.grade(indoor),crown if j==0 else null,z,g)
	footing=stories[0].foundation(z)
	frame_floor()

func frame_floor():
	for room in stories:
		room.visible=room==suite or (overview and not suite_edit)
	crown.visible=overview and not suite_edit
	footing.visible=crown.visible

func place_lens(weight):
	var wide=overview and not suite_edit
	var stage=g.layout.grade(indoor)
	var span=Suite.HEIGHT*stories.size()
	var size=(span+4.15)*1.46 if wide else (10.52 if g.visiting else 9.68)
	if stage and not suite_edit: size=maxf(size+[0.,.5,5.1][stage] if wide else size,[0.,13.6,16.][stage])
	var y=span*.5+.69+1.79*int(stage==2) if wide else (level_index%3)*Suite.HEIGHT+(1.96 if suite_edit else 2.12)
	if wide and not g.visiting: y-=size*.035
	if g.visiting: y+=size*.045
	lens.rotation.x=-.505 if suite_edit else (-.098 if wide else -.168)
	lens.size=lerpf(lens.size,size,weight)
	scene_floor=lerpf(scene_floor,y,weight)
	lens.position=Vector3(0,scene_floor,0)+lens.basis.z*29.
	backdrop.pixel_size=lens.size*1.03/backdrop.texture.get_height()
	var light=smoothstep(5.,8.,g.hour)*(1.-smoothstep(16.,20.,g.hour))
	backdrop.modulate=Color("7778b4").lerp(Color.WHITE,light)

func suite_to_screen(pos):
	return lens.unproject_position(pos)*Layout.BASE/Vector2(suite_view.size)

func _process(dt):
	super._process(dt)
	if not suite_view: return
	if not suite_edit and not in_apartment():
		release_suite()
		return
	place_lens(1.-exp(-dt*14.))
	suite_sun.light_energy=.28+g.rooms[0].daylight*.82
	if suite_edit:
		suite.bedding(null,0.,0.,0.)
		return
	for i in stories.size():
		var room=stories[i]
		if g.layout.zone==0: room.climate(g.day)
		room.daylight=g.rooms[0].daylight
		var who=g.layout.plots[indoor][3][suite_base+i][Flats.TENANT]
		var resident=g.household.tenants.get(who)
		if resident and room.upholstery!=g.town.money.chairs[who]:
			room.plan.spots=resident.spots.duplicate()
			room.arrange(room.plan.spots)
		room.dress_chair(g.town.money.chairs[who] if who>=0 else 0)
		var tuck=0.
		if resident and resident.bed and resident.seat>.57 and not resident.away:
			tuck=smoothstep(.57,1.,resident.seat)
			room.bedding(g.household.pose(resident)[0],tuck,sin(resident.elapsed*2.),lens.rotation.x)
		else: room.bedding(null,0.,0.,0.)
		var asleep=tuck>.92
		if room.lit==asleep: room.lights(not asleep)

func release_suite():
	if not suite_view: return
	suite_view.queue_free()
	suite_view=null
	stories.clear()
	overview=false
	suite=null

func open_world():
	release_suite()
	super.open_world()

func focus_suite(index):
	if index<0 or index>=g.layout.plots[indoor][3].size(): return
	select_suite(index)
	overview=false
	frame_floor()
	place_lens(1.)

func act(id):
	if id=="annex" or (id=="招租" and g.tenants==3 and g.layout.home_level):
		open_annex()
		return
	if id=="contracts" or id=="招租":
		building_page=0
		if id=="contracts" and not g.leases.pending(g.tenants):
			var group=buildings()
			for idx in range(1,group.size()):
				var first=group[idx][1]
				if Flats.due(g.layout.plots[group[idx][0]][3].slice(first,first+3)):
					building_page=idx
					break
	if panel=="租约":
		if id in ["prevBlock","nextBlock"]:
			building_page=posmod(building_page+(1 if id=="nextBlock" else -1),buildings().size())
			return
		if id.begins_with("findSuite") and building_page>0:
			var j=buildings()[building_page][0]
			var plot=g.layout.plots[j]
			open_world()
			region(plot[1])
			center_plot(j)
			remember_view(j)
			enter_room(j)
			focus_suite(mini(int(id.right(1)),plot[3].size()-1))
			return
	if in_apartment() and not g.visiting:
		if applicants_open:
			if id in ["cancelApplicant","mapBack"]:
				applicants_open=false
			elif id.begins_with("applicant"):
				var who=int(id.trim_prefix("applicant"))
				if who in flat_pool and who in Flats.available(g.layout.plots):
					renter=who
					counter=-1
					applicants_open=false
					overview=false
					frame_floor()
					place_lens(1.)
			return
		if id=="pickApplicant":
			applicants_open=g.layout.plots[indoor][3][level_index][Flats.TENANT]<0
			return
	if in_apartment() and id.begins_with("wingPage"):
		var first=int(id.right(1))*3
		if first>=g.layout.plots[indoor][3].size(): return
		select_suite(first)
		overview=true
		frame_floor()
		place_lens(1.)
		return
	if in_apartment() and not g.visiting:
		if id=="mainHouse":
			release_suite()
			panel=""
			g.reset_camera()
			return
		match id:
			"suiteSpeed":
				g.speed=(g.speed+1)%4
				return
			"flatDiary","closeDiary":
				diary_open=not diary_open
				return
			"flatInvite","diaryInvite":
				if g.household.invite(renter,g):
					diary_open=false
					if g.speed==0: g.speed=1
					notify("邻居正在准备过来啦")
				else: notify("需要同栋有两位醒着又空闲的租客")
				return
	if not in_apartment() or id=="mapBack":
		super.act(id)
		return
	if id=="showBlock":
		overview=not overview
		frame_floor()
		place_lens(1.)
		return
	if id.begins_with("unit") or id.begins_with("focusSuite") or id.begins_with("roomZoom"):
		var index=int(id.right(1))
		focus_suite(index)
		return
	if g.visiting: return
	var units=g.layout.plots[indoor][3]
	var row=units[level_index]
	match id:
		"flatRaise":
			if indoor==0 or units.size()%3==0: return
			var price=Flats.COST[units.size()%3]
			if g.coins<price:
				notify("还差 %d 金币才能加盖"%(price-g.coins))
				return
			g.coins-=price
			units.append(Flats.empty((row[Flats.STYLE]+1)%3))
			g.town.log_entry(g.day,"%s 加盖 %d 楼   −%d"%[building_name(indoor),units.size(),price])
			select_suite(units.size()-1)
			place_lens(1.)
			g.chimes.ding([523,659,784])
		"flatStyle":
			row[Flats.STYLE]=(row[Flats.STYLE]+1)%3
			build_cutaway()
		"flatPet":
			if renter<0 or row[Flats.TENANT]!=renter: return
			var pet=g.household.tenants.get(renter)
			if not pet or pet.away: return
			if pet.goal==Life.NAP:
				notify("轻一点，"+FRIENDS.NAMES[renter]+"睡着啦")
				return
			pet.happy=1.
			if g.friends.pet(renter,g.day):
				g.planet.mark("travel")
				pet.data.mood=minf(100.,pet.data.mood+6.)
				notify(FRIENDS.NAMES[renter]+" 亲密度 +1")
			else: notify(FRIENDS.THANKS[renter])
		_:
			if row[Flats.LEFT]>0 or renter<0: return
			match id:
				"flatPrev","flatNext":
					if row[Flats.TENANT]!=-1 or flat_pool.size()<2: return
					renter=flat_pool[posmod(flat_pool.find(renter)+(1 if id=="flatNext" else -1),flat_pool.size())]
					counter=-1
					return
				"flatLess","flatMore":
					var base=Lease.BASE[level_index%3]
					quoted_rent=clampi(quoted_rent+(5 if id=="flatMore" else -5),base-30,base+60)
					counter=-1
					return
				"flatDays":
					nights=Lease.TERMS[(Lease.TERMS.find(nights)+1)%3]
					counter=-1
					return
				"flatEnd":
					if row[Flats.TENANT]<0: return
					units[level_index]=Flats.empty(row[Flats.STYLE])+row.slice(6)
					select_suite(level_index)
					notify("已办好退房，可以招租了")
				"flatSign":
					var bond=g.friends.affection[renter]
					var price=counter if counter>=0 else quoted_rent
					if not Flats.sign(g.layout.plots,row,level_index,renter,price,nights,bond,g.day,g.hour):
						counter=g.leases.limit(level_index%3,nights,bond)
						notify("房东，每天 %d 金币可以吗？"%counter)
						return
					counter=-1
					g.household.sync(g)
					g.household.tenants[renter].happy=1.
					notify("%s 签好了 %d 天的租约"%[FRIENDS.NAMES[renter],nights])
					g.chimes.ding([659,784,1047])
				_: return
	# An edit made before signing or paying for a floor cannot remove that investment.
	if id in ["flatRaise","flatSign"]:
		g.layout.undo_stack.clear()
		g.layout.redo_stack.clear()
	g.household.sync(g)
	g.save()

func resident_spot(p):
	var spot=Vector3(p.x,(p.floor-suite_base)*Suite.HEIGHT+.065,2.12)
	if p.seat>0.:
		var bed=p.bed
		var pos=p.spots[Suite.Plan.BED if bed else Suite.Plan.CHAIR]
		if pos!=null:
			var ease=smoothstep(0.,1.,p.seat)
			spot.z=lerpf(spot.z,pos.y+.44,ease)
			spot.y+=(1.24 if bed else .68)*ease+.31*sin(PI*ease)
	return spot

func draw_resident(p,scale_factor):
	if p.away: return
	var i=p.floor-suite_base
	if i<0 or i>=stories.size() or not stories[i].visible: return
	var pose=g.household.pose(p)
	var h=(3.12 if FRIENDS.HOME[p.id]==0 else 3.52)*scale_factor
	var foot=suite_to_screen(resident_spot(p))
	var lift=(.43+sin(p.clock*2.75)*.065)*(1.-p.seat) if FRIENDS.HOME[p.id]!=0 else 0.
	var center=foot-Vector2((-1 if pose[1] else 1)*pose[2]*h,h*(Crew.FEET[p.id]-.5)+lift*scale_factor)
	var tucked=p.bed and p.seat>.57
	if not tucked: shadow_at(foot,scale_factor*(.83-.19*lift))
	var tint=Color.WHITE if stories[i].lit else Color("beb2dc")
	tint.a=clampf(p.fade,0.,1.)
	if not tucked: draw_texture_rect(pose[0],Rect2(center-Vector2.ONE*h*.5,Vector2(-h if pose[1] else h,h)),false,tint)
	if p.goal==Life.HOBBY and g.household.settled(p) and p.happy<=0.:
		hobby_detail(p,center,h)
	if not overview and not g.visiting and p.id==renter and not diary_open:
		target("flatPet",center.x-103,center.y-100,206,200)
	if p.goal==Life.NAP and p.seat>.9:
		for j in 3:
			var t=fposmod(p.clock*.43+j*.333,1.)
			var a=center+Vector2(.24+.09*sin(PI*t),-.15-.21*t)*h
			word(a.x-14,a.y,28,"z",roundi(clampf(h*.109,15.,26.)*(1.-.25*t)),Color(1.,.96,.78,sin(PI*t)))
	elif not overview:
		var say=g.household.speech(p)
		if say!="":
			var x=clampf(center.x-119,18.,1184.)
			rect(x,center.y-178,238,45,20,FACE,GOLD,2,5)
			word(x,center.y-156,238,say,18)

func hobby_detail(p,center,h):
	var t=p.elapsed
	var fade=smoothstep(0.,.6,t)*smoothstep(0.,.65,p.remaining-t)
	var clip=Life.HOBBIES[p.id].clip
	if clip=="lantern":
		# Match the warm reflection to the swinging lantern in the baked pose.
		var angle=TAU*t*3./p.remaining
		var glow=center+Vector2(.207+.033*sin(angle)+.032*sin(angle-.75),.18+.03*cos(angle))*h
		for j in 8: draw_circle(glow,h*(.07+.02*j),Color(1.,.69,.19,.041*fade))
	if clip not in ["bubbles","song"]: return
	for j in 3:
		var u=fposmod(t*.62+j*.333,1.)
		# Drift past the cheek before rising so the particles clear the eyes.
		var x=.046+.31*(1.-pow(1.-u,4.))+.12*u+.024*sin(8.*u+j)
		var pos=center+Vector2(x,.022-.55*pow(u,1.46))*h
		var alpha=fade*minf(1.,sin(PI*u)*1.45)
		if clip=="bubbles":
			var radius=h*(.033+.012*j)*(.55+.65*u)
			dot(pos.x,pos.y,radius,Color(.29,.78,1.,alpha*.43))
			draw_arc(pos,radius,0,TAU,28,Color(.85,1.,1.,alpha),maxf(1.,h*.007),true)
			draw_arc(pos,radius*.83,.28,1.84,12,Color(1.,.76,.86,alpha),maxf(1.,h*.008),true)
			dot(pos.x-radius*.32,pos.y-radius*.39,radius*.22,Color(WHITE,alpha))
		else:
			var symbol="♪" if j%2 else "♫"
			var size=maxi(13,roundi(h*(.098+.024*u)))
			draw_string_outline(font,pos+Vector2(-22,size*.353),symbol,HORIZONTAL_ALIGNMENT_CENTER,44,size,3,Color(.46,.19,.13,.79*alpha))
			word(pos.x-22,pos.y,44,symbol,size,Color(1.,.91,.39,alpha))

func draw_tenants(units):
	var scale_factor=810./lens.size
	for i in units.size():
		var who=units[i][Flats.TENANT]
		var resident=g.household.tenants.get(who)
		if overview and not g.visiting and i>=suite_base and i<suite_base+3:
			var center=suite_to_screen(Vector3(0,(i-suite_base)*Suite.HEIGHT+2.45,2.))
			var left=center.x-7.35*scale_factor
			var y=center.y
			var name="空房" if who<0 else FRIENDS.NAMES[who]
			var description="待招租" if not resident else g.household.label(resident)
			var x=left-188.
			rect(x,y-37,151,74,20,FACE,TEAL if i==level_index else GOLD,3,6)
			word(x,y-13,151,floor_label(i)+"  "+name,18)
			word(x,y+14,151,description,16,TEAL)
			target("focusSuite"+str(i),x,y-36,151,72)
			target("roomZoom"+str(i),left,y-scale_factor*2.52,14.7*scale_factor,scale_factor*5.15)
		if resident: draw_resident(resident,scale_factor)
	if renter>=0 and not overview and units[level_index][Flats.TENANT]<0:
		var foot=suite_to_screen(Vector3(0,(level_index%3)*Suite.HEIGHT+.06,2.06))
		var size=(3.12 if FRIENDS.HOME[renter]==0 else 3.52)*scale_factor
		var center=foot-Vector2(0.,size*(Crew.FEET[renter]-.5))
		if FRIENDS.HOME[renter]!=0: center.y+=sin(tick*2.7)*6.-35.
		shadow_at(foot,scale_factor*.84)
		paint_actor(Crew.resting(renter,tick),center,size)

func draw_diary(p):
	var d=p.data
	var x=1024
	rect(x,143,390,482,28,FACE,GOLD,2,9)
	word(x+12,183,315,FRIENDS.NAMES[p.id]+"   ·   "+g.household.label(p),23,TEAL)
	button("closeDiary",x+331,158,40,38,"×",HONEY,INK,23)
	word(x+10,221,370,Life.PROFILE[p.id],18)
	var times=[Life.WAKE[p.id],Life.BEDTIME[p.id]]
	word(x+10,252,370,"%02d:%02d 起床    ·    %02d:%02d 睡觉"%[int(times[0]),int(times[0]*60)%60,int(times[1]),int(times[1]*60)%60],17,BROWN)
	for k in 3:
		var pos=x+26+116*k
		var score=[d.full,d.energy,d.mood][k]
		word(pos,297,102,["饱腹","精力","心情"][k]+"  "+str(roundi(score)),16)
		rect(pos,316,101,9,4,Color("eed8b8"))
		rect(pos,316,maxf(1.,score),9,4,[CORAL,TEAL,Color("d49737")][k])
	line(x+28,352,x+362,352,GOLD,1.)
	for j in mini(d.log.size(),4): word(x+15,381+j*32,360,d.log[j],16,BROWN)
	if d.log.is_empty(): word(x+15,415,360,"今天的第一件趣事会是什么呢？",18,BROWN)
	var friend=g.household.partner(p,g)
	var can_invite=not p.busy and not p.away and p.goal!=Life.NAP and not g.household.night(p,g.hour) and friend>=0
	var text="邀请"+FRIENDS.NAMES[friend]+"喝茶" if can_invite else "等邻居和我都有空再约吧"
	button("diaryInvite",x+34,543,322,52,text,TEAL if can_invite else HONEY,WHITE if can_invite else BROWN,18)

func draw_room():
	if not in_apartment():
		super.draw_room()
		return
	var units=g.layout.plots[indoor][3]
	var row=units[level_index]
	var accent=ACCENT[row[Flats.STYLE]]
	draw_texture_rect(suite_view.get_texture(),Rect2(Vector2.ZERO,Layout.BASE),false)
	if watch_id>=0:
		draw_tenants(units)
		return
	var y=99 if g.visiting else 22
	rect(391,y,658,57,26,FACE,GOLD,2,6)
	var title=wing_title(indoor,suite_base) if indoor==0 or units.size()>3 else Layout.REGIONS[g.layout.zone]+"  ·  "+building_name(indoor)
	word(397,y+28,338,title,20)
	for i in range(suite_base,mini(units.size(),suite_base+3)):
		var chosen=i==level_index
		button("unit"+str(i),742+99*(i%3),y+7,90,42,floor_label(i),accent if chosen else HONEY,WHITE if chosen else INK,19)
	var occupied=row[Flats.TENANT]>=0
	draw_tenants(units)
	button("showBlock",1061,y+4,109,47,"近看" if overview else "整栋",TEAL,WHITE,18)
	if units.size()>3 and not diary_open:
		for k in ceili(units.size()/3.):
			var label=("东翼" if k==0 else "西翼") if indoor==0 else "%d–%d 楼"%[3*k+1,mini(3*k+3,units.size())]
			var x=1190 if g.visiting else 1243
			button("wingPage"+str(k),x,y+78+k*58,157,47,label,TEAL if k*3==suite_base else FACE,WHITE if k*3==suite_base else INK,18)
	if g.visiting: return
	button("flatFurnish",196,24,160,49,"自由布置",TEAL,WHITE,19)
	button("upgradeFlat",26,88,329,46,"整栋升级   ·   "+Layout.ESTATE_NAMES[g.layout.grade(indoor)],FACE,INK,18)
	button("mainHouse" if indoor==0 else "mapBack",25,24,160,49,"‹  回主楼" if indoor==0 else "‹  世界地图",FACE,INK,20)
	rect(1176,23,239,51,24,FACE,GOLD,2,6)
	word(1178,48,127,"%d 金币"%g.coins,18)
	button("suiteSpeed",1306,29,100,37,"%02d:%02d  %s"%[int(g.hour),int(g.hour*60)%60,["Ⅱ","1×","3×","8×"][g.speed]],TEAL,WHITE,14)
	if occupied and diary_open and g.household.tenants.has(renter): draw_diary(g.household.tenants[renter])
	rect(75,664,1290,109,30,FACE,GOLD,2,7)
	button("flatStyle",93,681,188,74,"风格 · "+STYLES[row[0]],WASH[row[0]],INK,18)
	if indoor!=0 and units.size()%3:
		button("flatRaise",1141,681,205,74,"加盖 %d 楼 · %d 金币"%[units.size()+1,Flats.COST[units.size()%3]],HONEY,INK,18)
	else:
		var count=units.filter(func(r):return r[1]>=0).size()
		if indoor==0: count+=g.tenants
		word(1141,718,205,"入住 %d / %d 间"%[count,units.size()+(g.floors if indoor==0 else 0)],19,TEAL)
	if renter<0:
		word(296,718,827,"旅行伙伴都已入住，暂时没有新申请",22)
		return
	var name=FRIENDS.NAMES[renter]
	if row[Flats.LEFT]>0:
		var status=g.household.label(g.household.tenants[renter])
		word(292,718,495,"%s  ·  %s     %d 金币 / 天  ·  剩 %d 天"%[name,status,row[2],row[4]],19)
		button("flatDiary",799,689,149,57,"生活手帐",HONEY,INK,18)
		button("flatInvite",964,689,157,57,"请邻居喝茶",TEAL,WHITE,18)
		return
	if occupied:
		word(298,698,191,name+" · 到期",19)
		button("flatEnd",315,720,151,36,"办理退房",Color("f4dcc3"),INK,17)
	else:
		button("flatPrev",298,693,47,50,"‹",HONEY,INK,27)
		button("pickApplicant",349,680,104,76,"",WASH[row[0]],INK,18)
		word(350,703,102,name,20)
		word(350,735,102,"选租客 ›",16,TEAL)
		button("flatNext",457,693,47,50,"›",HONEY,INK,27)
	button("flatLess",521,693,47,50,"−",HONEY,INK,25)
	word(570,718,153,"%d 金币 / 天"%quoted_rent,19)
	button("flatMore",723,693,47,50,"＋",HONEY,INK,22)
	button("flatDays",785,690,133,56,"租 %d 天 ›"%nights,WASH[row[0]],INK,19)
	var label="接受 %d 金币"%counter if counter>=0 else ("签约续租" if occupied else "招租签约")
	button("flatSign",936,686,184,65,label,accent,WHITE,20)
	if applicants_open: draw_applicants()

func draw_applicants():
	buttons.clear()
	draw_rect(Rect2(0,0,1440,810),Color("2d193c98"))
	rect(117,54,1206,702,36,FACE,GOLD,3,17)
	word(163,111,263,"选择租客",31,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(410,111,782,"还有 %d 位在找房   ·   选好后可以商量租金和租期"%flat_pool.size(),20,BROWN,HORIZONTAL_ALIGNMENT_RIGHT)
	button("cancelApplicant",1228,85,54,48,"×",HONEY,INK,22)
	for zone in FRIENDS.GROUPS.size():
		var y=169+zone*188
		var color=SHADES[zone]
		var tint=Color(["e1f0d9","dbf0f7","efe1fa"][zone])
		var group=FRIENDS.GROUPS[zone]
		rect(155,y,106,171,21,tint)
		word(155,y+68,106,["森林","海洋","云端"][zone],22,color)
		word(155,y+104,106,"%d 位待租"%group.filter(func(w):return w in flat_pool).size(),16,color)
		for k in group.size():
			var who=group[k]
			var x=278+k*203
			var open=who in flat_pool
			var lit=open and (target("applicant"+str(who),x,y,191,171) or who==renter)
			rect(x,y,191,171,20,tint if lit else PAPER,color if lit else Color("ead6b5"),3 if lit else 1.6)
			var pose=Crew.resting(who,tick)
			paint_actor(pose,Vector2(x+95,y+61),139 if zone==1 else 120)
			word(x,y+126,191,FRIENDS.NAMES[who],20,INK)
			word(x,y+151,191,FRIENDS.SPECIES[who] if open else "已入住",16,color if open else BROWN)
			if not open: rect(x+1,y+1,189,169,20,Color("fff4e883"))
