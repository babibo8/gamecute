extends "res://game/venues.gd"

const Flats=preload("res://game/apartments.gd")
const Suite=preload("res://game/room.gd")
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
		# Render one real, furnished floor at a time without moving the main camera.
		suite_view=SubViewport.new()
		suite_view.own_world_3d=true
		suite_view.size=Vector2i(1440,810) if g.economy else Vector2i(1920,1080)
		suite_view.msaa_3d=g.get_viewport().msaa_3d
		suite_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		add_child(suite_view)
		var camera=Camera3D.new()
		camera.environment=g.camera.environment
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.rotation.x=-.168
		camera.size=9.65
		camera.position=Vector3(0,2.12,0)+camera.basis.z*29.
		suite_view.add_child(camera)
		var background=Sprite3D.new()
		background.texture=LAND[g.layout.zone]
		background.shaded=false
		background.position.z=-44.
		background.pixel_size=camera.size*1.03/background.texture.get_height()
		camera.add_child(background)
		suite_view.add_child(g.sun.duplicate())
	apply_suite_style(row[Flats.STYLE])

func apply_suite_style(style):
	if suite and suite.index==style: return
	if suite:
		suite_view.remove_child(suite)
		suite.queue_free()
	suite=Suite.new()
	suite.clock_source=g
	suite_view.add_child(suite)
	suite.build(style,style)
	suite.windowsill.texture=LAND[g.layout.zone]
	var pane=suite.windowsill.texture.get_size()
	suite.windowsill.region_rect=Rect2(0,0,pane.y*.89,pane.y)
	suite.windowsill.pixel_size=3.08/pane.y
	suite.daylight=g.rooms[0].daylight
	suite.decorate(style,style)

func _process(dt):
	super._process(dt)
	if suite_view and not in_apartment(): release_suite()

func release_suite():
	if not suite_view: return
	suite_view.queue_free()
	suite_view=null
	suite=null

func open_world():
	release_suite()
	super.open_world()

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
			select_suite(mini(int(id.right(1)),plot[3].size()-1))
			return
	if not in_apartment() or id=="mapBack":
		super.act(id)
		return
	if id.begins_with("unit"):
		var index=int(id.right(1))
		if index!=level_index and index<g.layout.plots[indoor][3].size(): select_suite(index)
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
			g.chimes.ding([523,659,784])
		"flatStyle":
			row[Flats.STYLE]=(row[Flats.STYLE]+1)%3
			apply_suite_style(row[Flats.STYLE])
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
					units[level_index]=Flats.empty(row[Flats.STYLE])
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
	var away=occupied and not g.visiting and renter in g.town.team.worker
	if renter>=0 and not away:
		var h=310. if renter<3 else 335.
		var elapsed=tick-celebrating
		var pose=Crew.patrol(renter,tick,h) if occupied and elapsed>1. else [Crew.perform(renter,elapsed if elapsed<1. else tick,elapsed<1.),0.,false,0.]
		var foot=Vector2(725.+pose[1],601.)
		var center=foot-Vector2(pose[3]*h,h*(Crew.FEET[renter]-.5))
		if renter>=3: center.y+=sin(tick*2.7)*7.-43.
		shadow_at(foot,86.)
		paint_actor(pose[0],center,h,pose[2])
		if occupied and not g.visiting: target("flatPet",center.x-117,center.y-110,234,225)
	if g.visiting: return
	button("mapBack",25,24,160,49,"‹  世界地图",FACE,INK,20)
	rect(1176,23,239,51,24,FACE,GOLD,2,6)
	word(1176,48,239,"%d 金币"%g.coins,21)
	rect(75,664,1290,109,30,FACE,GOLD,2,7)
	button("flatStyle",93,681,188,74,"装修 · "+STYLES[row[0]],WASH[row[0]],INK,18)
	if units.size()<3:
		button("flatRaise",1141,681,205,74,"加盖 %d 楼 · %d 金币"%[units.size()+1,Flats.COST[units.size()]],HONEY,INK,18)
	else: word(1141,718,205,"已建成三层",20,BROWN)
	if renter<0:
		word(296,718,827,"旅行伙伴都已入住，暂时没有新申请",22)
		return
	var name=FRIENDS.NAMES[renter]
	if row[Flats.LEFT]>0:
		word(300,718,820,"%s%s    ·    %d 金币 / 天    ·    剩余 %d 天    ·    每天 06:00 收租"%[name,"（上班中）" if away else "",row[2],row[4]],22)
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
