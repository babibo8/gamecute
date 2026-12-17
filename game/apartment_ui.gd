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
var celebrating=-10.
var building_page=0

func buildings():
	var group=[0]
	for j in range(4,g.layout.plots.size()):
		if g.layout.plots[j][0]==Layout.APARTMENT: group.append(j)
	return group

func book():
	var group=buildings()
	if building_page>=group.size(): building_page=0
	if building_page==0:
		super.book()
	else:
		var plot=g.layout.plots[group[building_page]]
		var units=plot[3]
		rect(288,114,864,582,32,FACE,GOLD,3,14)
		word(330,166,386,"%s  ·  %d 号楼"%[Layout.REGIONS[plot[1]],building_page+1],27,INK,HORIZONTAL_ALIGNMENT_LEFT)
		button("close",1076,140,45,41,"×",Color("f4daba"),INK,25)
		word(647,168,406,"本楼每天 06:00 收租   ·   %d 金币"%Flats.rent([plot]),18,TEAL)
		for i in 3:
			var y=217+i*126
			rect(318,y,804,114,20,PAPER,Color("efd6ae"),2)
			var vacant=i>=units.size() or units[i][Flats.TENANT]<0
			var name="待扩建" if i>=units.size() else "空房"
			var label="去加盖" if i>=units.size() else "去招租"
			if not vacant:
				var row=units[i]
				name=FRIENDS.NAMES[row[Flats.TENANT]]
				label="去续租" if not row[Flats.LEFT] else "进屋看看"
				word(598,y+57,325,"%d 金币 / 天    ·    剩 %d 天"%[row[Flats.RATE],row[Flats.LEFT]],20,TEAL if row[Flats.LEFT] else CORAL)
			word(359,y+57,223,"%d 楼    ·    %s"%[i+1,name],21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
			if i<=units.size(): button("findSuite"+str(i),934,y+32,157,51,label,TEAL,WHITE,19)
	if group.size()>1:
		button("prevBlock",322,615,145,48,"‹ 上一栋",HONEY,INK,19)
		word(470,639,290,"第 %d 栋  /  共 %d 栋"%[building_page+1,group.size()],20)
		button("nextBlock",768,615,145,48,"下一栋 ›",HONEY,INK,19)
	button("addApartment",929,615,188,48,"＋ 新建公寓",TEAL,WHITE,19)


func in_apartment():
	return panel=="屋内" and indoor>=4 and g.layout.plots[indoor][0]==Layout.APARTMENT

func enter_room(j):
	super.enter_room(j)
	if not in_apartment(): return
	var units=g.layout.plots[j][3]
	var initial=0
	if not g.visiting:
		for i in units.size():
			if Flats.due([units[i]]):
				initial=i
				break
	select_suite(initial)

func select_suite(i):
	level_index=i
	var row=g.layout.plots[indoor][3][i]
	celebrating=-10.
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
		quoted_rent=row[Flats.RATE] if row[Flats.RATE] else Lease.BASE[i]
		nights=row[Flats.TERM] if row[Flats.TERM] else Lease.PREFERRED[i]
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
		backdrop.texture=LAND[g.layout.zone]
		backdrop.shaded=false
		backdrop.position.z=-44.
		lens.add_child(backdrop)
		suite_sun=g.sun.duplicate()
		suite_view.add_child(suite_sun)
		scene_floor=level_index
		overview=g.layout.plots[indoor][3].size()>1
		build_cutaway()
		place_lens(1.)
	else:
		if stories.size()!=g.layout.plots[indoor][3].size():
			overview=true
			build_cutaway()
		suite=stories[i]
		frame_floor()

func build_cutaway():
	var z=g.layout.zone
	var units=g.layout.plots[indoor][3]
	for room in stories:
		room.visible=false
		room.queue_free()
	stories.clear()
	for j in units.size():
		var row=units[j]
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
	suite=stories[level_index]
	crown=stories[0].roof(z)
	crown.position.y=Suite.HEIGHT*units.size()
	footing=stories[0].foundation(z)
	frame_floor()

func frame_floor():
	for room in stories:
		room.visible=room==suite or (overview and not suite_edit)
	crown.visible=overview and not suite_edit
	footing.visible=crown.visible

func place_lens(weight):
	var wide=overview and not suite_edit
	var span=Suite.HEIGHT*stories.size()
	var size=(span+4.15)*1.46 if wide else (10.52 if g.visiting else 9.68)
	var y=span*.5+.69 if wide else level_index*Suite.HEIGHT+(1.96 if suite_edit else 2.12)
	if wide and not g.visiting: y-=size*.035
	if g.visiting: y+=size*.045
	lens.rotation.x=-.505 if suite_edit else (-.098 if wide else -.168)
	lens.size=lerpf(lens.size,size,weight)
	scene_floor=lerpf(scene_floor,y,weight)
	lens.position=Vector3(0,scene_floor,0)+lens.basis.z*29.
	backdrop.pixel_size=lens.size*1.03/backdrop.texture.get_height()
	backdrop.modulate=Color("c9bfde").lerp(Color.WHITE,g.rooms[0].daylight)

func suite_to_screen(pos):
	return lens.unproject_position(pos)*Layout.BASE/Vector2(suite_view.size)

func _process(dt):
	super._process(dt)
	if not suite_view: return
	if not suite_edit and not in_apartment():
		release_suite()
		return
	place_lens(1.-exp(-dt*14.))
	suite_sun.light_energy=g.sun.light_energy
	for room in stories: room.daylight=g.rooms[0].daylight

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
	if index<0 or index>=stories.size(): return
	overview=false
	select_suite(index)
	place_lens(1.)

func act(id):
	if id=="contracts" or id=="招租":
		building_page=0
		if id=="contracts" and not g.leases.pending(g.tenants):
			var group=buildings()
			for idx in range(1,group.size()):
				if Flats.due(g.layout.plots[group[idx]][3]):
					building_page=idx
					break
	if panel=="租约":
		if id in ["prevBlock","nextBlock"]:
			building_page=posmod(building_page+(1 if id=="nextBlock" else -1),buildings().size())
			return
		if id.begins_with("findSuite") and building_page>0:
			var j=buildings()[building_page]
			var plot=g.layout.plots[j]
			open_world()
			region(plot[1])
			center_plot(j)
			remember_view(j)
			enter_room(j)
			focus_suite(mini(int(id.right(1)),plot[3].size()-1))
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
			if units.size()>=3: return
			var price=Flats.COST[units.size()]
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
			celebrating=tick
			if g.friends.pet(renter,g.day):
				g.planet.mark("travel")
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
					var base=Lease.BASE[level_index]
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
						counter=g.leases.limit(level_index,nights,bond)
						notify("房东，每天 %d 金币可以吗？"%counter)
						return
					counter=-1
					celebrating=tick
					notify("%s 签好了 %d 天的租约"%[FRIENDS.NAMES[renter],nights])
					g.chimes.ding([659,784,1047])
				_: return
	# An edit made before signing or paying for a floor cannot remove that investment.
	if id in ["flatRaise","flatSign"]:
		g.layout.undo_stack.clear()
		g.layout.redo_stack.clear()
	g.save()

func draw_tenants(units):
	var scale_factor=810./lens.size
	for i in units.size():
		if not stories[i].visible: continue
		var resident=units[i][Flats.TENANT]
		var who=resident
		if i==level_index and not overview: who=renter
		var at_work=resident>=0 and not g.visiting and resident in g.town.team.worker
		var floor_y=i*Suite.HEIGHT
		var center=suite_to_screen(Vector3(0,floor_y+2.45,2.))
		if overview and not g.visiting:
			var left=center.x-7.35*scale_factor
			var y=center.y
			var name="空房" if resident<0 else FRIENDS.NAMES[resident]
			var description="待招租" if resident<0 else ("上班中" if at_work else "在家")
			var x=left-188.
			rect(x,y-37,151,74,20,FACE,TEAL if i==level_index else GOLD,3,6)
			word(x,y-13,151,"%d楼  %s"%[i+1,name],18)
			word(x,y+14,151,description,16,TEAL)
			target("focusSuite"+str(i),x,y-36,151,72)
			target("roomZoom"+str(i),left,y-scale_factor*2.52,14.7*scale_factor,scale_factor*5.15)
		if who<0 or at_work: continue
		var elapsed=tick-celebrating if i==level_index else 10.
		var h=(3.12 if who<3 else 3.52)*scale_factor
		var pose=Crew.patrol(who,tick+who,300.) if resident>=0 and elapsed>1. else [Crew.perform(who,elapsed if elapsed<1. else tick,elapsed<1.),0.,false,0.]
		var foot=suite_to_screen(Vector3(pose[1]/84.,floor_y+.062,2.06))
		var actor=foot-Vector2(pose[3]*h,h*(Crew.FEET[who]-.5))
		if who>=3: actor.y+=(sin(tick*2.7)*.068-.43)*scale_factor
		shadow_at(foot,scale_factor*.89)
		paint_actor(pose[0],actor,h,pose[2])
		if not overview and resident>=0 and not g.visiting:
			target("flatPet",actor.x-117,actor.y-110,234,225)

func draw_room():
	if not in_apartment():
		super.draw_room()
		return
	var units=g.layout.plots[indoor][3]
	var row=units[level_index]
	var accent=ACCENT[row[Flats.STYLE]]
	draw_texture_rect(suite_view.get_texture(),Rect2(Vector2.ZERO,Layout.BASE),false)
	var y=99 if g.visiting else 22
	rect(391,y,658,57,26,FACE,GOLD,2,6)
	word(397,y+28,338,Layout.REGIONS[g.layout.zone]+"  ·  "+building_name(indoor),20)
	for i in units.size():
		var chosen=i==level_index
		button("unit"+str(i),742+99*i,y+7,90,42,"%d 楼"%(i+1),accent if chosen else HONEY,WHITE if chosen else INK,19)
	var occupied=row[Flats.TENANT]>=0
	draw_tenants(units)
	button("showBlock",1061,y+4,109,47,"近看" if overview else "整栋",TEAL,WHITE,18)
	if g.visiting: return
	button("flatFurnish",196,24,160,49,"自由布置",TEAL,WHITE,19)
	button("mapBack",25,24,160,49,"‹  世界地图",FACE,INK,20)
	rect(1176,23,239,51,24,FACE,GOLD,2,6)
	word(1176,48,239,"%d 金币"%g.coins,21)
	rect(75,664,1290,109,30,FACE,GOLD,2,7)
	button("flatStyle",93,681,188,74,"风格 · "+STYLES[row[0]],WASH[row[0]],INK,18)
	if units.size()<3:
		button("flatRaise",1141,681,205,74,"加盖 %d 楼 · %d 金币"%[units.size()+1,Flats.COST[units.size()]],HONEY,INK,18)
	else: word(1141,718,205,"已建成三层",20,BROWN)
	if renter<0:
		word(296,718,827,"旅行伙伴都已入住，暂时没有新申请",22)
		return
	var name=FRIENDS.NAMES[renter]
	if row[Flats.LEFT]>0:
		word(300,718,820,"%s%s    ·    %d 金币 / 天    ·    剩余 %d 天    ·    每天 06:00 收租"%[name,"（上班中）" if renter in g.town.team.worker else "",row[2],row[4]],22)
		return
	if occupied:
		word(298,698,191,name+" · 到期",19)
		button("flatEnd",315,720,151,36,"办理退房",Color("f4dcc3"),INK,17)
	else:
		button("flatPrev",298,693,47,50,"‹",HONEY,INK,27)
		word(346,718,111,name,21)
		button("flatNext",457,693,47,50,"›",HONEY,INK,27)
	button("flatLess",521,693,47,50,"−",HONEY,INK,25)
	word(570,718,153,"%d 金币 / 天"%quoted_rent,19)
	button("flatMore",723,693,47,50,"＋",HONEY,INK,22)
	button("flatDays",785,690,133,56,"租 %d 天 ›"%nights,WASH[row[0]],INK,19)
	var label="接受 %d 金币"%counter if counter>=0 else ("签约续租" if occupied else "招租签约")
	button("flatSign",936,686,184,65,label,accent,WHITE,20)
