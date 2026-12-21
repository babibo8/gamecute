extends "res://game/village_ui.gd"

const Layout=preload("res://game/layout.gd")
const LAND=[preload("res://assets/world/forest.png"),preload("res://assets/world/sea.png"),preload("res://assets/world/sky.png")]
const MANORS=preload("res://assets/world/estate.png")
const FRONTS=preload("res://assets/cedar/fronts.png")
const LANE=preload("res://assets/cedar/lane.png")
const PLANTS=[Rect2(26,174,475,245),Rect2(530,99,473,322),Rect2(1032,128,465,292)]
const STREET_ART={6:Rect2(129,482,246,509),7:Rect2(514,636,458,308),32:Rect2(1030,667,488,262)}
const HOUSES=preload("res://assets/world/cottages.png")
const FLORAL=preload("res://assets/village/garden.png")
const CUTS=[Rect2(25,84,382,279),Rect2(430,14,365,367),Rect2(828,58,400,319),
	Rect2(54,384,330,415),Rect2(410,440,382,287),Rect2(805,447,445,319),
	Rect2(1,800,414,450),Rect2(416,800,398,450),Rect2(816,780,436,467)]
const GARDEN=preload("res://assets/world/garden.png")
const ISLANDS=preload("res://assets/world/islands.png")
const FACADES=preload("res://assets/hotel/facades.png")
const FAIR=preload("res://assets/hotel/fair.png")
const PLAZAS=[preload("res://assets/hotel/grove.png"),preload("res://assets/hotel/reef.png"),preload("res://assets/hotel/aerie.png")]
const RESORTS=preload("res://assets/resort/resorts.png")
const LANDMARKS=preload("res://assets/city/places.png")
const CATEGORIES=["建筑","庭院","海底","云端","路与地形","商旅农场","花园"]
const TRAYS=[[0,1,2,3,25,16,18,21],[4,5,6,7,8,9,10,11,12],[13,14,15,16,17,18],[19,20,21],[22,23,24,40,41,42,43,44,45],[27,28,29,30,31,37,38,39],[32,33,34,35,36]]
const SHADES=[Color("27766b"),Color("1d7994"),Color("835681")]
const CENTER=Vector2(720,405)
const CABIN=preload("res://assets/travel/lift.png")
const ERASE=10000
const LEVEL=9999
const Ridge=preload("res://game/loft.gd")
var stroll=preload("res://game/footpath.gd").new()
var window_tip=[]
var street_wind=0.
var framing=false
var tour_stops=[]
var tour_segment:Curve2D
var tour_elapsed=0.
var tour_start=Vector2.ZERO
var tour_scale=1.
var editing=false
var folded=false
var shelf=0
var tool=-1
var moving=-1
var drag_id=-1
var gesture=""
var start=Vector2.ZERO
var last_pos=Vector2.ZERO
var grab=Vector2.ZERO
var focus=CENTER
var magnify=1.
var world_cursor=CENTER
var before_stroke=[]
var stroke_last=Vector2.ZERO
var show_labels=false
var map_shop=false
var relocate=false
var indoor=-1
var map_camera=[]
var navigator=Rect2()
var destination_plot=-1
var fresh_drop=null
var lot_point=null
var linking=false
var first_door=-1

func bar():
	super.bar()
	button("world",345,27,181,47,"       世界地图",FACE,INK,19)
	var due=g.leases.pending(g.tenants) or g.layout.pending_rent()
	button("contracts",539,27,138,47,"待续租" if due else "租约",CORAL if due else FACE,WHITE if due else INK,19)
	draw_texture_rect_region(HOUSES,Rect2(355,28,43,43),Rect2(0,0,627,627))

func open_world():
	stroll.stop()
	framing=false
	panel="世界地图"
	immersive=false
	editing=false
	folded=false
	shelf=0
	show_labels=false
	map_shop=false
	indoor=-1
	shop_plot=-1
	map_camera=[]
	destination_plot=-1
	relocate=false
	clear_tool()
	reset_map()
	toast_time=0.
	g.pressed=false
	g.dragging=false

func clear_tool():
	linking=false
	first_door=-1
	lot_point=null
	fresh_drop=null
	tool=-1
	moving=-1
	drag_id=-1
	gesture=""
	grab=Vector2.ZERO

func reset_map():
	magnify=1./g.layout.sides[g.layout.zone]
	focus=g.layout.extent()*.5

func center_plot(index):
	magnify=1.
	focus=g.layout.plots[index][2]-Vector2(0,100)
	limit_view()

func remember_view(j):
	map_camera=[g.layout.zone,focus,magnify,show_labels]
	destination_plot=j

func resume_view():
	var previous=map_camera
	var return_walk=previous.size()==4 and stroll.zone==previous[0]
	var foot=stroll.feet
	open_world()
	if previous.size()==4:
		g.layout.zone=previous[0]
		focus=previous[1]
		magnify=previous[2]
		show_labels=previous[3]
		if return_walk:
			stroll.begin(self,foot)
			stroll.iris=1.
		limit_view()

func go_to_quarter(p):
	var n=g.layout.sides[g.layout.zone]
	var tile=((p-navigator.position)/navigator.size*n).floor().clamp(Vector2.ZERO,Vector2.ONE*(n-1))
	magnify=1.
	focus=tile*Layout.BASE+CENTER
	limit_view()

func expand_land():
	if not g.layout.expand(): return
	if g.save()!=OK:
		g.layout.sides[g.layout.zone]-=1
		return
	clear_tool()
	reset_map()
	g.chimes.ding([523,659,784,1047])
	notify("领地已扩至 %d 倍，点击右下角小地图前往新区"%int(pow(g.layout.sides[g.layout.zone],2)))

func map_point(p):
	return (p-CENTER)/magnify+focus

func screen_point(p):
	return (p-focus)*magnify+CENTER

func limit_view():
	var margin=CENTER/magnify
	focus=focus.clamp(margin,g.layout.extent()-margin)

func zoom_map(at_point,factor):
	var pivot_point=map_point(at_point)
	magnify=clampf(magnify*factor,1./g.layout.sides[g.layout.zone],2.8)
	focus+=pivot_point-map_point(at_point)
	limit_view()

func region(z):
	stroll.stop()
	tour_segment=null
	first_door=-1
	lot_point=null
	g.layout.zone=z
	if tool==Layout.LIFT and moving>=0: moving=g.layout.station(z,g.layout.station_number(moving))
	reset_map()
	g.save()

func act(id):
	if panel=="世界地图" and id=="walkStreet":
		if stroll.zone>=0: stroll.stop()
		else: stroll.begin(self,focus)
		return
	if panel=="世界地图" and stroll.zone>=0:
		if id.begins_with("zone"):
			stroll.transfer(self,int(id.right(1)))
			return
		if id in ["design","manage","frameView","streetTour","expandLand"] or (id=="home" and destination_plot!=0):
			stroll.stop()
	if id in ["frameView","streetTour"]:
		tour_stops.clear()
		tour_segment=null
		if id=="streetTour" and not begin_street_tour():
			notify("需要两栋能步行到达的建筑")
			return
		framing=true
		gesture=""
		lot_point=null
		buttons.clear()
		return
	if id=="addApartment":
		open_world()
		editing=true
		tool=Layout.APARTMENT
		return
	if id=="world":
		if destination_plot==0 and not map_camera.is_empty(): resume_view()
		else: open_world()
		return
	if id=="locate":
		open_world()
		region(g.layout.plots[district+1][1])
		editing=true
		center_plot(district+1)
		select_item(district+1)
		return
	if id=="mapBack":
		var target_plot=active_shop(district)
		if not map_camera.is_empty() and (panel!="店内" or destination_plot==target_plot):
			resume_view()
		else:
			open_world()
			region(g.layout.plots[target_plot][1])
			center_plot(target_plot)
		return
	if panel!="世界地图":
		if id in ["街区","close2","招租","home","follow","findTenant","area0","area1","area2"]: shop_plot=-1
		if id in ["招租","follow","letterAction","home","visitHome","build"]: map_shop=false
		if id in ["close","close2","街区"] and map_shop:
			map_shop=false
			if id=="close":
				resume_view()
				return
		super.act(id)
		return
	if id.begins_with("lot"):
		if lot_point==null: return
		var point=lot_point
		clear_tool()
		if id=="lotBack": return
		editing=true
		folded=true
		relocate=false
		tool=int(id.trim_prefix("lot"))
		if Layout.road(tool):
			stroke_last=point
			before_stroke=g.layout.plots.duplicate()
			dab(point)
			gesture="painting"
			finish_stroke()
			notify("沿地面拖动继续铺路，右键收笔")
		else:
			var anchor=point.snapped(Vector2(2,2))
			if g.layout.blocked(tool,anchor)=="":
				place_item(screen_point(anchor))
				clear_tool()
				notify("已放置，拖动调整位置或点撤销")
			else: notify("这里放不下，移到空地再点一下")
		return
	var index=int(id.right(1))
	match id:
		"home":
			clear_tool()
			panel=""
			g.reset_camera()
		"design":
			editing=not editing
			relocate=false
			folded=false
			clear_tool()
		"connectLane":
			clear_tool()
			linking=true
			folded=true
		"expandLand": expand_land()
		"quarter": go_to_quarter(world_cursor)
		"newCopy","moveMain":
			relocate=id=="moveMain"
			clear_tool()
		"fold": folded=not folded
		"clear": clear_tool()
		"manage":
			shop_plot=-1
			panel="街区"
		"gradeSoil":
			clear_tool()
			tool=LEVEL
		"remove":
			clear_tool()
			tool=ERASE
		"labels": show_labels=not show_labels
		"undo","redo":
			clear_tool()
			if g.layout.rewind(id=="redo"):
				g.commute.refresh(g)
				g.save()
			else: notify("没有可以撤销的布置" if id=="undo" else "没有可以重做的布置")
		"closer": zoom_map(CENTER,1.25)
		"farther": zoom_map(CENTER,.8)
		"resetMap": reset_map()
		_:
			if id.begins_with("zone"): region(index)
			if id.begins_with("tray"):
				clear_tool()
				shelf=index
			if id.begins_with("kind"):
				clear_tool()
				tool=int(id.substr(4))
				if relocate and tool<4: moving=tool
				if relocate and tool==Layout.LIFT: moving=g.layout.station(g.layout.zone)

func select_item(index):
	clear_tool()
	moving=index
	tool=g.layout.plots[index][0]

func sorted_items():
	var order=[]
	var data=g.layout.plots
	for j in data.size():
		if data[j][1]!=g.layout.zone: continue
		var delta=(data[j][2]-focus).abs()
		if delta.x<=720./magnify+180. and delta.y<=405./magnify+340.: order.append(j)
	order.sort_custom(func(a,b):
		var left=data[a]
		var right=data[b]
		if (left[0]>=Layout.GROUND)!=(right[0]>=Layout.GROUND): return left[0]>=Layout.GROUND
		if Layout.road(left[0])!=Layout.road(right[0]): return Layout.road(left[0])
		return left[2].y<right[2].y)
	return order

func hit_map(pos):
	var ids=sorted_items()
	ids.reverse()
	for j in ids:
		var item=g.layout.plots[j]
		if item[0]==Layout.BRIDGE and Layout.bounds(item[0],item[2]).has_point(pos): return j
	for j in ids:
		var item=g.layout.plots[j]
		var box=g.layout.footprint(j,item[2])
		if not box.has_point(pos): continue
		var uv=(pos-box.position)/box.size
		if absf(uv.x-.5)<.47 and uv.y>.04: return j
	return -1

func ghost_pos(p):
	return (map_point(p)+grab).snapped(Vector2(2,2))

func valid_field(p):
	if p.y<84 or p.y>800: return false
	if editing and not folded and gesture!="moving" and p.y>632: return false
	return at(p)==""

func place_item(p):
	var layout=g.layout
	var anchor=ghost_pos(p)
	var message=layout.blocked(tool,anchor,moving)
	if message!="":
		notify(message)
		return false
	var install=tool==Layout.LIFT and moving<0
	if not layout.put(tool,anchor,moving):
		notify("其他领地缺少空地，先腾出一处站点吧")
		return false
	if install:
		folded=false
		clear_tool()
		editing=false
		notify("三站已连通，点击星铃电梯选择目的地")
	g.save()
	g.chimes.ding([784,988])
	if moving>=0: clear_tool()
	elif tool>=0: fresh_drop=p
	return true

func stroke_tool():
	return moving<0 and (tool==ERASE or tool>=Layout.GROUND or Layout.road(tool))

func paint(pos):
	if not valid_field(pos): return
	var here=map_point(pos)
	var step=18. if tool in [ERASE,LEVEL] else 110. if tool==Layout.BRIDGE else 45. if tool>=Layout.GROUND else 24.
	var delta=here-stroke_last
	if delta.length()>260.: stroke_last=here
	while stroke_last.distance_to(here)>=step:
		stroke_last=stroke_last.move_toward(here,step)
		dab(stroke_last)

func dab(pos):
	if tool==LEVEL:
		for j in range(g.layout.plots.size()-1,3,-1):
			var patch=g.layout.plots[j]
			if patch[1]==g.layout.zone and patch[0]>=Layout.GROUND and (patch[2]-Vector2(0,40)).distance_to(pos)<=56.:
				g.layout.plots.remove_at(j)
	elif tool==ERASE:
		var j=hit_map(pos)
		if j>=4:
			if g.layout.plots[j][0]==Layout.LIFT: notify("已收起三座车站，可以撤销")
			if g.layout.plots[j][0] in Layout.STORES and g.town.outlet(g.layout.plots[j]):
				notify("已开业的分店可以搬迁，不能收起")
				return
			if not g.layout.remove(j,false):
				if g.layout.grade(j): notify("已升级的公寓可以搬迁，不能收起")
				elif g.layout.plots[j][0]==0: notify("升级、有住客或值班员工的酒店不能收起")
				elif g.layout.plots[j][0]==Layout.FARM: notify("请先收获农场的作物")
				else: notify("这栋公寓还有租客，租约到期退房后才能收起")
		elif j>=0: notify("主建筑可以搬家，不能收起")
	elif stroke_tool():
		var anchor=pos+Vector2(0,40 if tool>=Layout.GROUND else 15)
		if not g.layout.put(tool,anchor,-1,false) and tool>=Layout.STREAM:
			var reason=g.layout.blocked(tool,anchor)
			if reason!="这片地面已覆盖": notify(reason)

func finish_stroke(cancel=false):
	if gesture!="painting": return
	if cancel: g.layout.plots=before_stroke
	else:
		g.layout.history(before_stroke)
		g.commute.refresh(g)
		g.save()
		if Layout.road(tool):
			var links=g.estate.district(g,g.layout.zone)
			notify("道路已连接 %d / %d 栋建筑   ·   繁荣度 %d"%[links.connected,links.doors,links.score])
	before_stroke=[]
	gesture=""

func visit_item(j):
	if j<0 or g.layout.plots[j][0]>=Layout.GROUND:
		if g.ui.overlay=="" and watch_id<0 and not g.visiting: lot_point=map_point(world_cursor)
		return
	var k=g.layout.plots[j][0]
	if k in [Layout.FARM,Layout.PARK]:
		remember_view(j)
		g.ui.open_field(j)
	elif j==0:
		remember_view(j)
		act("home")
	elif k in [0,16,18,21,Layout.APARTMENT]:
		remember_view(j)
		enter_room(j)
	elif k in Layout.STORES:
		remember_view(j)
		shop_plot=j
		district=Layout.STORES.find(k)%3
		map_shop=true
		panel="店内"
		cheer_until=0.
	elif k==9: panel="信箱"
	elif k==19:
		reset_map()
		show_labels=true
		notify("热气球升空啦，俯瞰整片领地")
	else: notify(Layout.LABELS[k]+"   ·   点击「布置」可以移动或收起")

func back():
	if stroll.zone>=0:
		stroll.stop()
		return
	if lot_point!=null:
		lot_point=null
		return
	finish_stroke(true)
	if tool>=0 or linking or gesture!="": clear_tool()
	elif editing: editing=false
	else: act("home")

# Each leg uses the same weighted footpath as residents. Sample nearby
# distances to ease around bends without stepping from cell to cell.
func begin_street_tour():
	var m=g.layout
	g.commute.refresh(g)
	for plot in m.plots:
		if plot[1]==m.zone and Layout.building(plot[0]): tour_stops.append(plot[2])
	if tour_stops.size()<2: return false
	tour_stops.sort_custom(func(a,b):return a.distance_squared_to(focus)<b.distance_squared_to(focus))
	tour_start=focus
	tour_scale=magnify
	next_street_leg(-1.65)
	return tour_segment!=null

func next_street_leg(elapsed):
	tour_segment=null
	var origin=tour_stops.pop_front()
	tour_stops.sort_custom(func(a,b):return origin.distance_squared_to(a)<origin.distance_squared_to(b))
	for candidate in tour_stops.slice(0,6):
		tour_segment=g.commute.path(g.layout,g.layout.zone,origin,candidate)
		if tour_segment:
			tour_stops.erase(candidate)
			tour_stops.push_front(candidate)
			tour_elapsed=elapsed
			return

func street_camera(dt):
	if not tour_segment: return
	tour_elapsed+=dt
	var length=tour_segment.get_baked_length()
	var duration=maxf(4.,length/72.)
	var d=length*smoothstep(0.,duration,tour_elapsed)
	var p=tour_segment.sample_baked(d)
	var radius=minf(24.,minf(d,length-d))
	p=(2.*p+tour_segment.sample_baked(d-radius)+tour_segment.sample_baked(d+radius))*.25
	var u=smoothstep(-1.65,0.,tour_elapsed)
	magnify=lerpf(tour_scale,2.13,u)
	focus=tour_start.lerp(p-Vector2(0,87),u)
	limit_view()
	if tour_elapsed>duration+.82: next_street_leg(0.)

func frame_input(e):
	if e is InputEventMagnifyGesture or ((e is InputEventKey or e is InputEventMouseButton) and e.pressed): tour_segment=null
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			framing=false
			gesture=""
		elif e.keycode==KEY_F: reset_map()
	elif e is InputEventMagnifyGesture:
		zoom_map(e.position,e.factor)
	elif e is InputEventMouseMotion and gesture=="pan":
		focus-=(e.position-last_pos)/magnify
		last_pos=e.position
		limit_view()
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				gesture="pan"
				start=e.position
				last_pos=start
			elif gesture=="pan":
				if start.distance_to(e.position)<5.: framing=false
				gesture=""
		elif e.pressed:
			match e.button_index:
				MOUSE_BUTTON_RIGHT:
					framing=false
					gesture=""
				MOUSE_BUTTON_WHEEL_UP: zoom_map(e.position,1.15)
				MOUSE_BUTTON_WHEEL_DOWN: zoom_map(e.position,1./1.15)

func world_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: back()
		if e.keycode==KEY_Z and (e.meta_pressed or e.ctrl_pressed) and gesture=="": act("redo" if e.shift_pressed else "undo")
		if e.keycode==KEY_F: reset_map()
		return
	if e is InputEventMagnifyGesture:
		zoom_map(e.position,e.factor)
		return
	if not (e is InputEventMouseMotion or e is InputEventMouseButton): return
	var p=e.position
	world_cursor=p
	if fresh_drop!=null and p.distance_to(fresh_drop)>6.: fresh_drop=null
	if e is InputEventMouseMotion:
		if gesture=="painting": paint(p)
		if gesture=="press" and start.distance_to(p)>5:
			if editing and not linking and drag_id>=0 and tool<0:
				select_item(drag_id)
				grab=g.layout.plots[moving][2]-map_point(start)
				gesture="moving"
			elif tool<0: gesture="pan"
		if gesture=="pan":
			focus-=(p-last_pos)/magnify
			limit_view()
		last_pos=p
		return
	if e.pressed:
		match e.button_index:
			MOUSE_BUTTON_RIGHT: back()
			MOUSE_BUTTON_WHEEL_UP: zoom_map(p,1.15)
			MOUSE_BUTTON_WHEEL_DOWN: zoom_map(p,1./1.15)
			MOUSE_BUTTON_LEFT:
				if gesture!="": return
				if not at(p).begins_with("lot"): lot_point=null
				start=p
				last_pos=p
				var id=at(p)
				if id!="":
					act(id)
					if id.begins_with("kind"): gesture="palette"
					return
				if not valid_field(p): return
				if stroke_tool():
					gesture="painting"
					before_stroke=g.layout.plots.duplicate()
					stroke_last=map_point(p)
					dab(stroke_last)
				else:
					drag_id=hit_map(map_point(p))
					gesture="press"
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if gesture=="painting": finish_stroke()
		elif gesture=="moving":
			if valid_field(p): place_item(p)
			clear_tool()
		elif gesture=="press" or gesture=="palette":
			if valid_field(p):
				if tool>=0 and not stroke_tool(): place_item(p)
				elif stroke_tool():
					before_stroke=g.layout.plots.duplicate()
					gesture="painting"
					dab(map_point(p))
					finish_stroke()
				elif linking: pick_door(drag_id)
				elif editing and drag_id>=0: select_item(drag_id)
				elif not editing:
					var unit=Front.window_at(g,drag_id,map_point(p)) if magnify>=1.18 else -1
					if stroll.zone>=0: stroll.walk(self,drag_id,map_point(p),unit)
					else: visit_window(drag_id,unit)
		gesture=""
		drag_id=-1

func pick_door(j):
	var m=g.layout
	if j<0 or not Layout.building(m.plots[j][0]) or j==first_door:
		notify("请选择另一个建筑入口")
		return
	if first_door<0:
		first_door=j
		return
	g.commute.refresh(g)
	var route=g.commute.path(m,m.zone,m.plots[first_door][2],m.plots[j][2])
	if not route:
		notify("没有通路，试试移开沿途的障碍")
		return
	var before=m.plots.duplicate()
	var steps=ceili(route.get_baked_length()/28.)
	for k in steps+1:
		var anchor=route.sample_baked(route.get_baked_length()*k/steps)+Vector2(0,14)
		var kind=Layout.ROAD+m.zone
		var message=m.blocked(kind,anchor)
		if message=="这里已经铺过路了": continue
		if message or not m.put(kind,anchor,-1,false):
			m.plots=before
			notify("路面不够，整段已取消")
			return
	m.history(before)
	g.commute.refresh(g)
	g.save()
	var district_info=g.estate.district(g,m.zone)
	notify("道路连通 %d 栋，点下一栋继续，右键收笔"%district_info.connected)
	first_door=j

const TURF=[Color("9db86d"),Color("ebcf92"),Color("e9e3fd")]

func ground_tile(kind,box):
	var center=box.get_center()
	if kind>=Layout.STREAM:
		var source={Layout.STREAM:Ridge.REEDS,Layout.HILL:Ridge.HILL,Layout.BRIDGE:Ridge.BRIDGE}[kind]
		var w=minf(box.size.x,box.size.y*1.65)
		var dims=Vector2(w,w*source.size.y/source.size.x)
		draw_texture_rect_region(Ridge.PROPS,Rect2(center-dims*.5,dims),source)
		return
	var tint=TURF[kind-Layout.GROUND]
	for j in 12:
		var angle=TAU*j/12.
		var p=center+Vector2(cos(angle)*box.size.x*.286,sin(angle)*box.size.y*.149)
		dot(p.x,p.y,box.size.y*.37,Color(tint,.43))
	var plant=PLANTS[kind-Layout.GROUND]
	var width=box.size.x*.72
	var size=Vector2(width,width*plant.size.y/plant.size.x)
	draw_texture_rect_region(LANE,Rect2(center-size*Vector2(.5,.66),size),plant)
	for j in 5:
		var seed_pos=box.position.x*7.+j*62.07
		var pt=center+Vector2(sin(seed_pos)*box.size.x*.33,cos(seed_pos*4.)*box.size.y*.32)
		line(pt.x,pt.y,pt.x+4.,pt.y-2.,Color(tint.lightened(.53),.67),2.)

# Paint the banks in passes so adjacent strokes share a continuous surface.
func draw_creek(points):
	if points.is_empty(): return
	var joins=[]
	var bins={}
	for p in points:
		var cell=Vector2i((p/60.).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				for q in bins.get(cell+Vector2i(x,y),[]):
					if p.distance_squared_to(q)<3136.: joins.append([p,q])
		if not bins.has(cell): bins[cell]=[]
		bins[cell].append(p)
	var winter=g.layout.zone==0 and Climate.Village.season(g.day)==0
	var tones=[Color("967773"),Color("e8e1fc" if winter else "d9b179"),Color("fff5eb"),Color("93dad3"),Color("4bafbf"),Color("348aa9")]
	for layer in tones.size():
		var dy=[2,0,0,0,-1,-3][layer]
		var r=[46,45,42,40,36,31][layer]
		for pair in joins:
			line(pair[0].x,pair[0].y+dy,pair[1].x,pair[1].y+dy,tones[layer],r*2.)
		for p in points:
			dot(p.x,p.y+dy,r,tones[layer])
	for p in points:
		for k in 4:
			var phase=p.y*.82+p.x*.17+k*7.1
			var x=p.x+sin(phase)*21.+sin(tick*.81+phase)*6.
			var y=p.y+cos(phase*2.1)*24.
			line(x,y,x+7.+4.*cos(tick+phase),y-1.,Color(.83,1.,1.,.52+.34*sin(tick*1.5+phase)),1.6)
		var side=1. if sin(p.x*.43+p.y*.05)>0. else -1.
		var edge=p+Vector2(side*42.,0)
		if posmod(roundi(p.y+p.x),4)==1:
			draw_texture_rect_region(Ridge.PROPS,Rect2(edge-Vector2(28,27),Vector2(56,39)),Ridge.REEDS)
		else:
			for k in 3:
				var rock=edge+Vector2(sin(p.y+k*4.)*4.,k*7.-9.)
				var r=3.5+1.8*sin(p.x+k)
				dot(rock.x,rock.y+1.,r,Color("837071"))
				dot(rock.x,rock.y-1.,r*.87,Color("fffbff" if winter else "d1b791"))

func road_bed(ids):
	var bins={}
	for j in ids:
		var plot=g.layout.plots[j]
		if not Layout.road(plot[0]) or moving==j: continue
		var p=plot[2]-Vector2(0,15)
		var cell=Vector2i((p/64.).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				for q in bins.get(cell+Vector2i(x,y),[]):
					if p.distance_squared_to(q)>4096.: continue
					var tone=[Color("ceb299"),Color("b97f57"),Color("ead598")][plot[0]-22]
					line(p.x,p.y+3,q.x,q.y+3,Color("663b2540"),30.)
					line(p.x,p.y,q.x,q.y,Color(tone,.87),27.)
		if not bins.has(cell): bins[cell]=[]
		bins[cell].append(p)

func art(kind):
	if kind in Layout.STORES:
		var slot=Layout.STORES.find(kind)
		return [FRONTS,Rect2((slot%3)*512+1,floori(slot/3.)*512+1,510,510)]
	if STREET_ART.has(kind): return [LANE,STREET_ART[kind]]
	if kind>=Layout.SIGHT: return [LANDMARKS,[Rect2(0,0,715,724),Rect2(720,0,732,724),Rect2(1509,0,623,724)][kind-Layout.SIGHT]]
	if kind in [4,5] and Climate.Village.season(g.day)>0:
		if kind==5: return [FLORAL,CUTS[1]]
		return [FLORAL,CUTS[Climate.Village.season(g.day)+5]]
	if kind==36:
		var season=Climate.Village.season(g.day)
		return art(4) if season==0 else [FLORAL,CUTS[season+5]]
	if kind>=32: return [FLORAL,CUTS[kind-32]]
	if kind in [Layout.FARM,Layout.PARK]: return [MANORS,Rect2((kind-30)*627,627,627,627)]
	if kind==Layout.APARTMENT: kind=0
	if kind==Layout.LIFT: return [CABIN,Rect2(132,0,933,1312)]
	if kind<4: return [HOUSES,Rect2((kind%2)*627,(kind>>1)*627,627,627)]
	if kind<13:
		var idx=kind-4
		var region_rect=Rect2((idx%3)*418,floori(idx/3.)*418,418,418)
		if idx in [1,6,7,8]: region_rect=region_rect.grow_individual(0,-42,0,0)
		return [GARDEN,region_rect]
	var box=[
		Rect2(0,0,418,397),Rect2(419,0,417,397),Rect2(837,0,417,391),
		Rect2(0,401,418,384),Rect2(419,403,417,385),Rect2(839,391,415,402),
		Rect2(0,792,418,462),Rect2(418,800,418,454),Rect2(837,796,417,458)][kind-13]
	return [ISLANDS,box]

func draw_icon(kind,box,modulate_color=Color.WHITE):
	if kind>=Layout.GROUND:
		ground_tile(kind,box)
		return
	if Layout.road(kind):
		var c=[Color("ce9274"),Color("986047"),Color("f6cf79")][kind-Layout.ROAD]
		var center=box.get_center()
		var size=box.size.x
		if kind==23:
			for n in 2:
				var y=center.y+(n-.5)*size*.3
				rect(center.x-size*.5,y-size*.14,size,size*.29,3,c,INK,.7)
				line(center.x-size*.39,y-2,center.x+size*.32,y-2,GOLD,1.)
		else:
			var seed_angle=sin(center.x*9.93+center.y*41.2)
			for j in 4:
				var r=size*(.205+.041*sin(seed_angle*7+j*3.5))
				var p=center+Vector2((j-1.5)*size*.24,cos(j*3.1+seed_angle)*size*.13)
				var base=Color("cda38b") if kind==22 else Color("f8c75e")
				var hue=base.lightened(.23+.18*sin(j+seed_angle))
				for n in 3:
					var shape=PackedVector2Array()
					for k in 12:
						var t=k*TAU/12.+seed_angle
						var v=Vector2(cos(t),sin(t)*.69)*r*(1.+.098*sin(4*t+j))
						shape.append(p+v*(1.-n*.084)+Vector2(0,2.-n))
					draw_colored_polygon(shape,[Color(.35,.15,.12,.23),base.darkened(.22),hue][n])
				line(p.x-r*.53,p.y-r*.29,p.x+r*.12,p.y-r*.51,Color(1.,.97,.88,.7),1.4)
		return
	var regions=art(kind)
	var src=regions[1]
	var scale_factor=minf(box.size.x/src.size.x,box.size.y/src.size.y)
	var dims=src.size*scale_factor
	draw_texture_rect_region(regions[0],Rect2(box.position+(box.size-dims)*.5,dims),src,modulate_color)

func draw_front(j,box,tint):
	var view=Front.house(g,j,box)
	var lobby=view.lobby
	var season=Climate.Village.season(g.day)
	var roof_style=0 if g.layout.zone==0 and season==0 else 1
	var night=1.-smoothstep(5.,8.,g.hour)+smoothstep(17.,20.,g.hour)
	var hot=-1
	var pointer=map_point(world_cursor)
	if not editing and not framing and not g.visiting and magnify>=1.18 and box.has_point(pointer):
		hot=Front.window_at(g,j,pointer)
	draw_texture_rect_region(Front.BAYS,lobby,Front.TRIM[3],tint)
	for bay in view.windows:
		var area=bay.area
		var c=tint
		var src=Front.TRIM[bay.style]
		# Center crop on narrow wings, leaving the mullions vertical.
		var trim=maxf(0.,(src.size.x-src.size.y*area.size.x/area.size.y)*.5)
		src=src.grow_individual(-trim,0,-trim,0)
		if not bay.lit:
			c*=Color("d8d5de").lerp(Color("646994"),night)
		draw_texture_rect_region(Front.BAYS,area,src,c)
		var center=area.get_center()
		if bay.lit and night>.05:
			for n in 5:
				dot(center.x,center.y,area.size.y*(.23+.12*n),Color(1.,.62,.16,.046*night))
		if hot==bay.unit:
			draw_rect(area.grow(-1.),Color("ffdb8d"),false,2.)
			var title=("%d 楼"%(-hot-1)) if hot<0 else (("东翼" if hot<3 else "西翼")+" %d 楼"%(hot%3+1) if j==0 else "%d 楼"%(hot+1))
			window_tip=[title+("  ·  进屋" if bay.occupied else "  ·  空房"),screen_point(Vector2(center.x,area.position.y))]
	for roof in view.roofs:
		draw_texture_rect_region(Ridge.GABLE,roof,Ridge.CROWN[roof_style],tint*[Color.WHITE,Color("affaff"),Color("dec2ff")][g.layout.zone])

func visit_window(j,unit):
	if unit==-1 or g.visiting:
		visit_item(j)
		return
	remember_view(j)
	if unit<0:
		act("home")
		g.zoom=maxf(1.,g.framing()/9.4)
		g.pan.y=(-2-unit+.5-g.floors*.5)*g.H-.74-1.82*int(g.layout.home_level==2)
		g.confine()
	else:
		enter_room(j)
		g.ui.select_suite(unit)
		g.ui.overview=false
		g.ui.frame_floor()
		g.ui.place_lens(1.)

func storefront(box,plot):
	if g.visiting: return
	var state=Front.store_state(g,plot)
	var width=box.size.x
	var p=Vector2(box.get_center().x,box.end.y)
	var left=false
	var right=false
	for item in state.items:
		var on_left=item[1]<490
		if (left if on_left else right): continue
		if on_left: left=true
		else: right=true
		var side=-1. if on_left else 1.
		var size=width*(.17 if item[0]==5 else .24)
		var y=-width*.53 if item[0]==5 else -size*.36
		prop(item[0],p+Vector2(side*width*.39,y),Vector2.ONE*size)
	if state.level>1:
		for k in state.level:
			var x=p.x+(k-(state.level-1)*.5)*8.
			dot(x,p.y-8.,3.8,Color("985729"))
			dot(x,p.y-8.6,2.9,Color("ffe48b"))

func render_item(kind,p,selected=false,valid=true,index=-1):
	var stage=g.layout.grade(index)
	var box=g.layout.footprint(index,p) if index>=0 else Layout.bounds(kind,p)
	if kind==19 and not editing:
		box.position.y+=6.*sin(tick*1.24+p.x)
	if kind==20 and not editing:
		box.position.y+=3.*sin(tick*.86+p.x)
	var w=box.size.x
	if Layout.road(kind) or kind>=Layout.GROUND:
		draw_icon(kind,box)
		return
	var tint=Color.WHITE
	if selected:
		tint=Color(.88,1.,.89,.86) if valid else Color(1.,.42,.39,.76)
		draw_set_transform(screen_point(p-Vector2(0,9)),0.,Vector2(1.,.32)*magnify)
		dot(0,0,w*.54,Color(tint,.34))
		draw_arc(Vector2.ZERO,w*.53,0.,TAU,56,TEAL if valid else CORAL,3.,true)
	else:
		draw_set_transform(screen_point(p-Vector2(0,7)),0.,Vector2(1.,.24)*magnify)
		for j in 7: dot(0,0,w*(.54-j*.041),Color(.17,.085,.16,.052))
	draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)
	if Layout.building(kind) and g.layout.zone!=0:
		draw_icon(17 if g.layout.zone==1 else 20,Rect2(p.x-w*.68,p.y-w*.68,w*1.36,w*1.23),tint)
		box.position.y-=w*.055
	# Match the opaque silhouette to the footprint, allowing for atlas gutters.
	var scale_fix=1.04
	if kind in [0,Layout.APARTMENT]: scale_fix=1.06
	if kind in [4,6,9,12,19]: scale_fix=1.1
	var dimensions=art(kind)[1].size
	var ratio=maxf(box.size.x/dimensions.x,box.size.y/dimensions.y)
	if STREET_ART.has(kind): ratio=minf(box.size.x/dimensions.x,box.size.y/dimensions.y)
	if kind in [4,5] and Climate.Village.season(g.day)>0: ratio=minf(box.size.x/dimensions.x,box.size.y/dimensions.y)
	var size=dimensions*ratio*scale_fix
	var origin=Vector2(p.x-size.x*.5,box.end.y-size.y*.966)
	if kind in [5,10,11,12,17,20]: origin.y+=size.y*.065
	if kind in Layout.STORES and not selected:
		var plant=PLANTS[g.layout.zone]
		var width=w*.26
		var patch=Vector2(width,width*plant.size.y/plant.size.x)
		for side in [-1,1]:
			var corner=p+Vector2(w*.41*side,-3.)
			draw_texture_rect_region(LANE,Rect2(corner-patch*Vector2(.5,.91),patch),plant)
	if index==0 or (kind==Layout.APARTMENT and index>=4):
		draw_front(index,box,tint)
	elif index>=4 and kind==0 and Layout.Hotel.built(g.layout.plots[index]) and g.layout.plots[index][3].get("skin",0):
		draw_skin(g.layout.plots[index][3].skin,box,tint)
	elif index>=4 and kind==0 and Layout.Hotel.level(g.layout.plots[index]):
		var col=Layout.Hotel.level(g.layout.plots[index])-1
		draw_resort(col,g.layout.zone,box,tint)
	elif stage:
		draw_texture_rect_region(MANORS,box.grow(7),Rect2((stage-1)*627+2,0,623,599),tint)
	else: draw_icon(kind,Rect2(origin,size),tint)
	if kind in Layout.STORES and not selected and not editing and index>=0:
		storefront(box,g.layout.plots[index])
	if kind==6 or kind==18:
		var center=Vector2(p.x-w*.18,p.y-box.size.y*.68)
		for j in 5: dot(center.x,center.y,(13-j*2)*(1.+.07*sin(tick*3.)),Color(1.,.78,.24,.07))
	if not editing and Layout.building(kind) and not selected:
		var name=building_name(index)
		var store_at=g.town.outlet(g.layout.plots[index]) if kind in Layout.STORES else null
		var slot=Layout.STORES.find(kind)%3
		var ready=store_at and store_at.batch[slot]>0 and store_at.remaining[slot]<=0.
		if store_at and store_at.team.worker[slot]>=0:
			for j in 3:
				var t=fposmod(tick*.32+j*.333,1.)
				var puff=p+Vector2(w*(.18+.027*sin(TAU*t))+t*t*street_wind*48., -box.size.y+14.-t*45.)
				dot(puff.x,puff.y,3.+t*9.,Color(1.,.94,.83,.42*sin(PI*t)))
		if stage: name+=" · Lv.%d"%(stage+1)
		if ready: name="可收款"
		if not framing and (show_labels or ready or kind==Layout.APARTMENT or box.has_point(map_point(world_cursor))):
			var span=font.get_string_size(name,0,-1,17).x+34
			rect(p.x-span*.5,p.y+1,span,32,16,FACE,GOLD,1.8,5)
			word(p.x-span*.5,p.y+17,span,name,17)

func draw_resort(col,z,box,tint=Color.WHITE):
	var top=[0,416,805][z]
	var end=[415,804,1253][z]
	draw_texture_rect_region(RESORTS,box,Rect2(418*col+2,top,414,end-top),tint)

func map_seconds(): return tick

var walker_feet={}

func draw_walker(i,p):
	var t=fposmod(map_seconds()*[1.,1.09,.89][i]+i*3.,13.)
	var back=t>=6.5
	var phase=fposmod(t,6.5)
	var stride=Crew.stride_sample(phase/3.8,.073)
	var h=69.
	var grid=g.commute.lattice(g.layout,g.layout.zone)
	var root=g.commute.entrance(grid,p-Vector2(0,32))
	if root==null: return
	p=grid.get_point_position(root)
	var edges=[p.x,p.x]
	for side in 2:
		for k in range(1,4):
			var cell=root+Vector2i(k*(side*2-1),0)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): break
			edges[side]=grid.get_point_position(cell).x
	var span=edges[1]-edges[0]
	var blocked=span<25.
	var key="idle"
	var n=roundi(7.5-7.5*cos(phase*TAU/2.28))
	if not blocked:
		p.x=lerpf(edges[0],edges[1],1.-stride.x if back else stride.x)
		if phase<3.8:
			key="face_l" if back else "face_r"
			n=roundi(4.*stride.y)
			if stride.y>=1.:
				key="left" if back else "right"
				var cycles=roundi(span*PlushActor.HEIGHT*PlushActor.ROOM_SCALE/(PlushActor.STRIDE*h))
				n=posmod(roundi(stride.x*cycles*16.),16)
		elif phase>4.21 and phase<4.36:
			key="blink"
			n=int((phase-4.21)*20.)
	walker_feet[i]=p
	var tex=PlushActor.sequence(i,key)[n]
	var w=h*tex.get_width()/tex.get_height()
	draw_set_transform(screen_point(p),0.,Vector2(1.,.24)*magnify)
	dot(0,0,14,Color(.25,.13,.18,.22))
	draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)
	draw_texture_rect(tex,Rect2(p.x-w*.5,p.y-h*.938,w,h),false)

func panel_bounds():
	if panel=="世界地图": return Rect2(0,0,1440,810)
	return super.panel_bounds()

func draw_locals():
	pass

func building_name(index):
	if index<0: return ""
	var k=g.layout.plots[index][0]
	if k==Layout.APARTMENT:
		var units=g.layout.plots[index][3]
		var number=2
		for j in range(4,index):
			if g.layout.plots[j][0]==Layout.APARTMENT: number+=1
		var label="精灵公寓 %d 号楼"%number
		if not g.visiting and Layout.Flats.due(units): label+=" · 待续租"
		return label
	if index>=4 and k==0:
		var plot=g.layout.plots[index]
		var tier=Layout.Hotel.level(plot)
		if tier: return Layout.Hotel.TITLE[plot[1]][tier]
		return "精灵别馆"
	if index>=4 and k in Layout.STORES: return Layout.LABELS[k]+" · %d号店"%g.layout.plots[index][3]
	return Layout.LABELS[k]

func enter_room(j):
	indoor=j
	panel="屋内"

# Use a dedicated UV range for expanded backgrounds in illustration.gdshader.
func terrain_for(z):
	return Climate.picture(g.day,true,LAND[0]) if z==0 else LAND[z]

func landscape(z):
	var n=g.layout.sides[z]
	var light=Climate.light(g.day,g.hour,tick,z)
	var stain=Color.WHITE.lerp(Color("b0c9f8"),.66*light.night)
	if z==0: stain=stain.lerp(Color("95b5d8"),light.rain*.83)
	if editing: stain=Color.WHITE
	if n==1:
		draw_texture_rect(terrain_for(z),Rect2(Vector2.ZERO,Layout.BASE),false,stain)
		return
	var size=g.layout.extent()
	var uv=Vector2(n*4,4)
	var corners=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var points=PackedVector2Array()
	var coords=PackedVector2Array()
	for corner in corners:
		points.append(corner*size)
		coords.append(corner+uv)
	draw_colored_polygon(points,stain,coords,terrain_for(z))

func draw_navigator(y):
	var n=g.layout.sides[g.layout.zone]
	if n==1: return
	var x=1010
	navigator=Rect2(x,y-25,160,90)
	target("quarter",x,y-25,160,90)
	rect(x-5,y-30,170,100,13,FACE,GOLD,2,5)
	draw_texture_rect(terrain_for(g.layout.zone),navigator,false)
	var unit=navigator.size/g.layout.extent()
	for j in range(1,n):
		line(x+160.*j/n,y-25,x+160.*j/n,y+65,Color("8a645984"),1.5)
		line(x,y-25+90.*j/n,x+160,y-25+90.*j/n,Color("8a645984"),1.5)
	for plot in g.layout.plots:
		if plot[1]==g.layout.zone and Layout.building(plot[0]):
			var pos=navigator.position+unit*(plot[2]-Vector2(0,73))
			dot(pos.x,pos.y,3.,CORAL if plot[0]<4 else SKY_DOT)
	draw_rect(Rect2(navigator.position+(focus-CENTER/magnify)*unit,Layout.BASE/magnify*unit),Color("20635d"),false,2.5,true)

const SKY_DOT=Color("5546aa")

func lot_picker():
	if lot_point==null or editing or g.ui.overlay!="" or watch_id>=0: return
	var pt=screen_point(lot_point)
	if not Rect2(0,0,1440,810).has_point(pt):
		lot_point=null
		return
	draw_arc(pt,15,0.,TAU,30,FACE,3.,true)
	var x=clampf(pt.x-282.,212.,660.)
	var y=clampf(pt.y+31. if pt.y<570 else pt.y-113.,183.,600.)
	rect(x,y,564,76,24,Color("43302af5"),GOLD,2,4)
	var options=[Layout.APARTMENT,1,Layout.PARK,22+g.layout.zone]
	for k in options.size():
		button("lot"+str(options[k]),x+12+k*123,y+13,116,47,["建公寓","建烘焙屋","建花亭","铺路"][k],FACE,INK,18)
	button("lotBack",x+505,y+13,46,47,"×",TEAL,WHITE,22)

func dialog():
	if panel!="世界地图":
		super.dialog()
		return
	draw_world_scene()
	if g.visiting or watch_id>=0: return
	world_controls()

# Ground lighting is drawn before the buildings. Walking or dragging
# the camera keeps every shadow, puddle and reflection at its own door.
func cast_ground(ids,light):
	var m=g.layout
	var z=m.zone
	var beams=light.beam+.46*light.gold
	var vector=Vector2(-light.angle*(.16+.42*light.gold),.11+.14*light.gold)
	for j in ids:
		var plot=m.plots[j]
		var kind=plot[0]
		var building=Layout.building(kind)
		if not building and kind not in [4,6,35,36]: continue
		var box=m.footprint(j,plot[2])
		var foot=plot[2]-Vector2(0,6)
		if beams>.07:
			var reach=vector*box.size.y
			var width=Vector2(box.size.x*(.38 if building else .16),0.)
			var shade=Color("473664",.23*beams)
			var dim=Color(shade,.016*beams)
			draw_polygon(PackedVector2Array([foot-width,foot+width,foot+reach+.8*width,foot+reach-.8*width]),PackedColorArray([shade,shade,dim,dim]))
		if light.rain<=0. or not building: continue
		var src=art(kind)
		if j==0 or kind==Layout.APARTMENT: src=[Front.BAYS,Front.TRIM[3]]
		elif kind==0: continue
		# Separate horizontal bands pick up the wind at different depths.
		var strip=src[1].size.y/10.
		for k in 8:
			var y=src[1].end.y-strip*(k+1)
			var ripple=(.7+.29*k)*sin(tick*2.3+k*1.39+foot.x)
			var dest=Rect2(foot.x-box.size.x*.45+ripple,foot.y+5.+k*5.,box.size.x*.9,-4.65)
			draw_texture_rect_region(src[0],dest,Rect2(src[1].position.x,y,src[1].size.x,strip),Color(.72,.82,1.,.2*light.rain*(1.-k*.114)))
		for n in 5:
			var phase=fposmod(tick*.84+n*.7563+foot.x,1.)
			var p=foot+Vector2(sin(n*52.+foot.y)*box.size.x*.51,16.+n*8.)
			draw_set_transform(screen_point(p),0.,Vector2(1.,.3)*magnify)
			draw_arc(Vector2.ZERO,1.+phase*13.,0.,TAU,18,Color(.87,.95,1.,.68*(1.-phase)),1.45,true)
		draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)

func draw_world_scene():
	window_tip=[]
	var layout=g.layout
	var z=layout.zone
	draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)
	landscape(z)
	var light=Climate.light(g.day,g.hour,tick,z)
	var night=light.night
	street_wind=light.wind
	var sorted=sorted_items()
	var streams=[]
	var bridges=[]
	for j in sorted:
		var ground=layout.plots[j]
		if ground[0]<Layout.GROUND: break
		if j==moving: continue
		if ground[0]==Layout.STREAM: streams.append(ground[2]-Vector2(0,40))
		elif ground[0]==Layout.BRIDGE: bridges.append(ground[2])
		else: ground_tile(ground[0],Layout.bounds(ground[0],ground[2]))
	road_bed(sorted)
	for j in sorted:
		if Layout.road(layout.plots[j][0]) and moving!=j: render_item(layout.plots[j][0],layout.plots[j][2],false,true,j)
	draw_creek(streams)
	for p in bridges: ground_tile(Layout.BRIDGE,Layout.bounds(Layout.BRIDGE,p))
	if not editing and not g.economy: cast_ground(sorted,light)
	for j in sorted:
		if layout.plots[j][0]>=Layout.GROUND or Layout.road(layout.plots[j][0]): continue
		if moving==j: continue
		var item=layout.plots[j]
		render_item(item[0],item[2],false,true,j)
	if not editing:
		draw_rect(Rect2(Vector2.ZERO,layout.extent()),Color(.055,.047,.24,night*.36))
		for j in sorted:
			var item=layout.plots[j]
			var pos=item[2]
			if item[0] in [6,18,35] and night>0:
				var bulb=pos-Vector2(12,79) if item[0]==6 else pos-Vector2(0,Layout.SIZE[item[0]].y*.71)
				for r in 10: dot(bulb.x,bulb.y,9.+r*6.,Color(1.,.67,.17,night*.057))
				dot(bulb.x,bulb.y,6.,Color(1.,.98,.7,night))
			if night>0 and Layout.building(item[0]):
				var warm=night*(.93+.07*sin(tick*1.7+pos.x))
				for r in 9: dot(pos.x,pos.y-58.,13.+r*7.,Color(1.,.61,.18,warm*.028))
				draw_set_transform(screen_point(pos+Vector2(0,6)),0.,Vector2(1.,.23)*magnify)
				for r in 8: dot(0,0,12.+r*8.,Color(1.,.65,.24,warm*.065))
				draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)
			if z==0 and Climate.Village.season(g.day)==0 and item[0] in [33,34]:
				var width=Layout.SIZE[item[0]].x
				for k in 13: dot(pos.x+width*(k-6)*.066,pos.y-5.-sin(k*7.)*1.4,3.+sin(k*3.),Color("fffafa"))
	walker_feet.clear()
	if not editing and tool<0:
		for i in g.tenants:
			if not g.visiting and (g.daily.action(i+15) or g.hour<6 or g.hour>=22): continue
			var shop=layout.plots[i+1]
			var building=shop if g.town.level[i] else layout.plots[0]
			if building[1]!=z:
				if shop[1]!=z: continue
				building=shop
			var feet=building[2]+Vector2(-18.+(i*76. if building==layout.plots[0] else 0.),51.)
			feet.y=minf(layout.extent().y-43.,feet.y)
			draw_walker(i,feet)
		draw_locals()
		if not editing: stroll.paint(self)
	draw_set_transform(Vector2.ZERO)
	if not editing: street_light(z,night)
	if z==0:
		if snow: snowfall(0,0,1440,810,128)
	else:
		for j in 57:
			var pos=Vector2(fposmod(j*127.9+sin(tick+j)*5.,1440.),810.-fposmod(j*83.67+tick*(9+j%19),810.))
			if z==1:
				draw_arc(pos,1.9+j%6,0.,TAU,15,Color(1.,1.,1.,.44),1.2,true)
				dot(pos.x-1,pos.y-1,1,WHITE)
			else: dot(pos.x,pos.y,1.65+sin(j+tick),Color(1.,1.,.86,.86))

# Use a screen-space gradient so exposure stays constant as the camera moves.
func street_light(z,night):
	var light=Climate.light(g.day,g.hour,tick,z)
	var rain=light.rain>0.
	var sunset=light.gold
	var daylight=light.beam
	var tint=Color("6885b2") if rain else [Color("ffc581"),Color("61fff3"),Color("ffdfeb")][z]
	var strength=.21*light.rain if rain else .085*daylight+.22*sunset
	var top=Color(tint,strength)
	var clear=Color(tint,0.)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1440,0),Vector2(1440,635),Vector2(0,520)]),PackedColorArray([top,top,clear,clear]))
	if z==1 or z==2:
		for j in 6:
			var u=fposmod(tick*.017+j*.179,1.)
			var x=u*2060.-370.-focus.x*.056
			var y=601.+128.*sin(j*73.+tick*.17)
			var tone=Color("baffef" if z==1 else "fff8fe",.033+.033*night)
			for layer in 3:
				draw_set_transform(Vector2(x+layer*51.,y+9.*sin(j+layer)),0.,Vector2(2.6,.36))
				dot(0,0,64.+28.*layer,tone)
		draw_set_transform(Vector2.ZERO)
	if not rain and daylight+sunset>.04:
		for j in 5:
			var x=188.+j*307.+sin(tick*.14+j)*52.-focus.x*.025
			var drift=172.+48.*sin(tick*.32+j) if z==1 else -248.*light.angle
			var w=54.+44.*sin(j*11.8)
			var beam=Color(tint,(.11 if z==1 else .068)*(daylight+sunset))
			draw_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+w,0),Vector2(x+w*2.+drift,624),Vector2(x+drift,624)]),PackedColorArray([beam,beam,clear,clear]))
	if framing:
		for j in 18:
			var u=fposmod(tick*.046+j*.139,1.)
			var px=720.+(662.+sin(tick*.3+j)*49.)*(-1 if j%2 else 1)
			dot(px,810.-810.*u,6.+j%4*4.,Color(tint,.18*sin(u*PI)))

func world_controls():
	if window_tip and at(world_cursor)=="":
		var point=window_tip[1]
		rect(point.x-79,point.y-39,158,33,14,Color("452d27f0"),GOLD,1)
		word(point.x-79,point.y-23,158,window_tip[0],17,FACE)
	var layout=g.layout
	var z=layout.zone
	var accent=SHADES[z]
	if fresh_drop==null and tool>=0 and not stroke_tool() and world_cursor.y>83 and (world_cursor.y<632 or folded or gesture=="moving"):
		var anchor=ghost_pos(world_cursor)
		draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)
		render_item(tool,anchor,true,layout.blocked(tool,anchor,moving)=="",moving)
		draw_set_transform(Vector2.ZERO)
	if editing and moving<0 and tool>=Layout.STREAM and tool!=ERASE and valid_field(world_cursor) and at(world_cursor)=="":
		var r={Layout.STREAM:42,Layout.HILL:66,Layout.BRIDGE:63,LEVEL:56}[tool]*magnify
		var invalid=tool!=LEVEL and layout.blocked(tool,map_point(world_cursor)+Vector2(0,40))!=""
		draw_arc(world_cursor,r,0.,TAU,52,CORAL if invalid else FACE,2.5,true)
	lot_picker()
	button("home",24,23,142,48,"返回公寓",FACE,INK,19)
	rect(494,16,452,62,29,FACE,GOLD,2,6)
	for j in 3:
		button("zone"+str(j),502+147*j,23,142,44,Layout.REGIONS[j],accent if z==j else FACE,WHITE if z==j else INK,19)
	var n=layout.sides[z]
	if n<Layout.FREE_SIDE:
		button("expandLand",959,23,102 if editing else 161,46,("扩地 ×%d" if editing else "免费扩地至 %d 倍")%((n+1)*(n+1)),Color("ffda92"),INK,17)
	else:
		rect(957,24,101,45,17,FACE)
		word(957,46,101,"面积 ×%d"%(n*n),17,accent)
	if not editing:
		button("manage",1141,22,124,48,"店铺经营",FACE,INK,18)
		button("design",1277,22,139,48,"布置世界",accent,WHITE,20)
		if g.ui.overlay=="" and tracker<0 and tool<0 and not g.ui.riding:
			button("frameView",336,737,74,46,"取景",FACE,INK,18)
			button("streetTour",418,737,86,46,"沿街游",TEAL,WHITE,18)
		button("labels",25,737,137,46,"隐藏地名" if show_labels else "显示地名",FACE,INK,18)
	else:
		button("undo",1072,23,91,45,"撤销",FACE,INK,18)
		button("redo",1173,23,91,45,"重做",FACE,INK,18)
		button("design",1276,22,138,47,"完成",accent,WHITE)
		if gesture!="moving":
			button("fold",179,23,130,48,"展开素材" if folded else "隐藏素材",FACE,INK,18)
			if not folded: tray(accent)
	if gesture!="moving":
		var y=559 if editing and not folded else 723
		draw_navigator(y)
		button("farther",1194,y,48,45,"−",FACE,INK,23)
		button("resetMap",1250,y,104,45,"%d%%"%roundi(magnify*100),FACE,INK,17)
		button("closer",1362,y,48,45,"+",FACE,INK,23)
	if editing or tool>=0:
		var hint="直接拖动场景里的物件，或选下方素材放置"
		if linking: hint="点击起点建筑，再点目标建筑自动铺路" if first_door<0 else "从"+Layout.LABELS[layout.plots[first_door][0]]+"出发 · 点下一栋建筑，右键结束"
		elif tool==ERASE: hint="拖过摆件或小路即可收起，电梯会三站一起收起"
		elif tool==LEVEL: hint="刷平地形，保留道路、建筑和摆件"
		elif tool==Layout.STREAM: hint="拖动挖溪，淹没的路需要架桥才可通行"
		elif tool==Layout.HILL: hint="拖动堆起花草丘，精灵会优先走平路"
		elif tool==Layout.BRIDGE: hint="沿东西方向架桥，跨过山溪连接两岸"
		elif tool>=Layout.GROUND: hint="按住拖动铺设"+Layout.LABELS[tool]+"，松手后可以整笔撤销"
		elif stroke_tool(): hint="按住拖动铺路"
		elif tool>=0: hint=Layout.LABELS[tool]+"    ·    点地面放置，右键取消"
		if tool==0 or tool in Layout.STORES:
			if moving>=0: hint="搬迁原建筑    ·    在空地上点击放下"
			else: hint="新建精灵别馆    ·    可连续放置，右键取消" if tool==0 else "新建分店    ·    独立开业、招聘、进货与结算"
		if tool==Layout.APARTMENT and moving<0: hint="新建精灵公寓    ·    可连续放置，完成布置后进楼招租"
		if tool in range(Layout.SIGHT,Layout.SIGHT+3): hint="在"+Layout.REGIONS[tool-Layout.SIGHT]+"布置 · 点击建筑开园，同区共用一个景点"
		if tool==Layout.LIFT and moving<0: hint="选择空地免费安装，另两个领地自动设站"
		if gesture=="moving": hint="松开鼠标放置   ·   红色位置不可用"
		if folded and tool<0: hint="拖动物件，或展开素材选择新物件"
		if fresh_drop==null and tool>=0 and not stroke_tool() and valid_field(world_cursor):
			var obstacle=layout.blocked(tool,ghost_pos(world_cursor),moving)
			if obstacle!="": hint=obstacle
		var w=font.get_string_size(hint,0,-1,17).x+40
		rect(720-w/2,91,w,36,18,Color("472e29dc"))
		word(720-w/2,109,w,hint,17,WHITE)

func tray(accent):
	rect(72,633,1296,161,26,FACE,GOLD,2,7)
	for j in CATEGORIES.size():
		button("tray"+str(j),85+j*89,644,85,36,CATEGORIES[j],accent if shelf==j else Color("f4dfc0"),WHITE if shelf==j else INK,17)
	if shelf==4:
		button("connectLane",730,644,213,36,"选两栋建筑自动铺路",accent,WHITE,17)
		button("gradeSoil",951,644,119,36,"平整地形",accent if tool==LEVEL else Color("f4dfc0"),WHITE if tool==LEVEL else INK,17)
	if shelf==0:
		button("newCopy",714,644,151,36,"＋ 新建",accent if not relocate else Color("f4dfc0"),WHITE if not relocate else INK,17)
		button("moveMain",874,644,163,36,"搬迁主建筑",accent if relocate else Color("f4dfc0"),WHITE if relocate else INK,17)
	button("clear",1082,644,123,36,"移动",accent if tool<0 else Color("f4dfc0"),WHITE if tool<0 else INK,17)
	button("remove",1215,644,124,36,"收起",CORAL if tool==ERASE else Color("f4dfc0"),WHITE if tool==ERASE else INK,17)
	var list=TRAYS[shelf]
	if shelf==0 and not relocate: list=[Layout.APARTMENT]+list
	var left=720-list.size()*67
	for j in list.size():
		var k=list[j]
		var x=left+j*134
		var lit=target("kind"+str(k),x,692,126,91) or tool==k
		rect(x,692,126,91,15,Color("fce5bd") if lit else Color("fffaf0"),accent if tool==k else Color("efd4af"),2)
		draw_icon(k,Rect2(x+32,694,62,62))
		var name=Layout.LABELS[k]
		if shelf==0 and not relocate and k<4: name=["精灵别馆","烘焙分店","花铺分店","书屋分店"][k]
		word(x,767,126,name,16)

func draw_skin(skin,box,tint=Color.WHITE):
	var n=skin-1
	var crop=Rect2((n%2)*627+2,0 if n<2 else 620,623,615)
	draw_texture_rect_region(FACADES,box,crop,tint)

func fair_prop(n,point,size):
	var area=[Rect2(63,4,549,580),Rect2(645,0,579,571),Rect2(29,596,619,615),Rect2(757,574,356,657)][n]
	var dims=area.size*(size/area.size.y)
	draw_texture_rect_region(FAIR,Rect2(point-Vector2(dims.x*.5,dims.y),dims),area)
