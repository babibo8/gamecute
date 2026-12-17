extends "res://game/travel_ui.gd"

const Plan=preload("res://game/interior.gd")
const ICONS=preload("res://assets/furnishings.png")
const EDIT="自由布置"
var draft=[]
var history=[]
var future=[]
var chosen=-1
var holding=false
var offset=Vector2.ZERO
var start_at=Vector2.ZERO
var pending=null
var warning=""
var old_view=[]
var old_light=false
var floor_room

func act(id):
	if id=="furnish":
		begin_room()
		return
	super.act(id)

func begin_room():
	panel=EDIT
	floor_room=g.rooms[selected]
	draft=floor_room.plan.spots.duplicate()
	history.clear()
	future.clear()
	clear_piece()
	old_view=[g.follow,g.pan,g.zoom,g.camera.rotation.x]
	old_light=floor_room.lit
	floor_room.lights(true)
	g.pressed=false
	g.dragging=false
	for room in g.rooms: room.visible=room==floor_room
	for pet in g.pets: pet.visible=false
	if g.guest: g.guest.visible=false
	g.rooms[0].exterior.visible=false
	g.roof.visible=false
	floor_room.foreground.visible=false
	g.camera.rotation.x=-.505
	g.follow=-1
	g.zoom=maxf(11.34,7.04*g.floors+3.29)/9.68
	g.pan=Vector2(0,g.H*(selected-g.floors*.5)+1.96)
	g.frame(2.)
	queue_redraw()

func end_room(accept):
	if accept and not Plan.valid(draft):
		warning="请把床、桌子、书柜和小花盆放回房间"
		return
	if accept:
		floor_room.plan.spots=draft.duplicate()
		g.furnishing_changed(selected)
	floor_room.arrange(floor_room.plan.spots)
	floor_room.lights(old_light)
	for room in g.rooms: room.visible=true
	for pet in g.pets: pet.visible=true
	if g.guest: g.guest.visible=true
	g.rooms[0].exterior.visible=true
	g.roof.visible=true
	floor_room.foreground.visible=true
	g.follow=old_view[0]
	g.pan=old_view[1]
	g.zoom=old_view[2]
	g.camera.rotation.x=old_view[3]
	g.frame(2.)
	panel=""
	clear_piece()
	if accept:
		g.chimes.ding([659,784,988])
		notify("%d 楼布置好了，精灵会去新的位置活动"%(selected+1))
		g.save()
	queue_redraw()

func clear_piece():
	chosen=-1
	holding=false
	pending=null
	warning=""
	floor_room.arrange(draft if panel==EDIT else floor_room.plan.spots)

func revise(next):
	if next!=draft:
		history.append(draft)
		if history.size()>60: history.pop_front()
		future.clear()
		draft=next
	clear_piece()

func design_action(id):
	match id:
		"apply": end_room(true)
		"discard": end_room(false)
		"nook": revise(Plan.NOOK.duplicate())
		"default": revise(Plan.HOME.duplicate())
		"stash":
			if chosen<0 or draft[chosen]==null: return
			var next=draft.duplicate()
			next[chosen]=null
			revise(next)
		"back","forward":
			var source=history if id=="back" else future
			if not source.is_empty():
				var dest=future if id=="back" else history
				dest.append(draft)
				draft=source.pop_back()
			clear_piece()

func project(p,y=0.):
	return g.camera.unproject_position(Vector3(p.x,selected*g.H+y,p.y))

func coords(k,mouse):
	var ray=g.camera.project_ray_normal(mouse)
	var a=g.camera.project_ray_origin(mouse)-Vector3.UP*g.H*selected
	if Plan.wall(k):
		var point=a+ray*((-2.33-a.z)/ray.z)
		return Vector2(point.x,point.y)
	var point=a-ray*a.y/ray.y
	return Vector2(point.x,point.z)

func outline(k,p):
	var shape=PackedVector2Array()
	var area=Plan.footprint(k,p)
	for corner in [area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y),area.position]:
		shape.append(project(Vector2(corner.x,-2.33),corner.y) if Plan.wall(k) else project(corner))
	return shape

func pick_piece(mouse):
	var closest=-1
	var depth=-99.
	for k in draft.size():
		if draft[k]==null: continue
		var area=Rect2()
		var points=outline(k,draft[k])
		area.position=points[0]
		for pt in points: area=area.expand(pt)
		if not Plan.wall(k):
			area=area.expand(project(draft[k],Plan.HEIGHT[k]))
		var z=-2.33 if Plan.wall(k) else (-5. if k==Plan.RUG else draft[k].y)
		if area.has_point(mouse) and z>depth:
			closest=k
			depth=z
	return closest

func preview_piece(mouse):
	var p=(coords(chosen,mouse)+offset).snapped(Vector2(.05,.05))
	if chosen==Plan.BOOKS: p.y=-2.03
	elif not Plan.wall(chosen):
		var near=-2.46+Plan.BACK[chosen]
		var far=(2.73 if chosen==Plan.RUG else 1.65)-Plan.FRONT[chosen]
		if p.y>=near-.45 and p.y<=far+.45: p.y=clampf(p.y,near,far)
	warning=Plan.problem(draft,chosen,p)
	pending=p
	var look=draft.duplicate()
	if warning=="": look[chosen]=p
	floor_room.arrange(look)

func design_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if chosen>=0: clear_piece()
			else: end_room(false)
		if e.keycode==KEY_Z and (e.meta_pressed or e.ctrl_pressed):
			design_action("forward" if e.shift_pressed else "back")
		return
	if e is InputEventMouseMotion:
		if holding and (pending!=null or e.position.distance_to(start_at)>4.): preview_piece(e.position)
		return
	if not e is InputEventMouseButton: return
	if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
		clear_piece()
		return
	if e.button_index!=MOUSE_BUTTON_LEFT: return
	var p=e.position
	if e.pressed:
		var id=at(p)
		start_at=p
		offset=Vector2.ZERO
		if id.begins_with("item"):
			clear_piece()
			chosen=int(id.substr(4))
		elif id!="":
			design_action(id)
			return
		elif p.y<82 or p.y>684: return
		else:
			var hit=pick_piece(p)
			if chosen<0: chosen=hit
			if chosen<0: return
			if hit==chosen: offset=draft[chosen]-coords(chosen,p)
			else: preview_piece(p)
		holding=true
	elif holding:
		holding=false
		if pending==null: return
		preview_piece(p)
		if warning=="" and p.y>82 and p.y<684:
			var next=draft.duplicate()
			next[chosen]=pending
			revise(next)
		else:
			pending=null
			floor_room.arrange(draft)

func _draw():
	if panel!=EDIT:
		super._draw()
		return
	buttons.clear()
	var dark=Color("492b2ae8")
	rect(38,17,1364,62,24,FACE,GOLD,2,7)
	word(52,48,224,"%d 楼  ·  自由布置"%(selected+1),24)
	button("back",283,27,91,42,"撤销",Color("f6dcb6"),INK if history else BROWN,18)
	button("forward",385,27,91,42,"重做",Color("f6dcb6"),INK if future else BROWN,18)
	button("default",487,27,132,42,"恢复初始",Color("f6dcb6"),INK,18)
	button("stash",886,27,170,42,"暂时收起" if chosen<4 else "收回家具",Color("f6dcb6"),INK if chosen>=0 else BROWN,18)
	button("discard",1081,27,111,42,"取消",Color("f6dcb6"),INK,18)
	button("apply",1204,27,177,42,"完成布置",TEAL,WHITE,20)
	button("nook",634,27,151,42,"壁炉小屋",Color("ffcb89"),INK,18)
	if chosen>=0:
		var p=pending if pending!=null else draft[chosen]
		if p!=null:
			var boundary=outline(chosen,p)
			var color=Color("66ffce") if warning=="" else Color("ff655e")
			draw_polyline(boundary,INK,5.,true)
			draw_polyline(boundary,color,3.,true)
			for point in boundary: dot(point.x,point.y,4.,color)
	var info="拖动屋内家具，或把下方物品拖进房间   ·   前排是精灵走道"
	if chosen>=0: info=Plan.NAMES[chosen]+"   ·   在地面放下，右键取消选择"
	if chosen==Plan.BOOKS: info="书柜自动靠墙，可放在窗户左侧或右侧"
	if Plan.wall(chosen): info="移动到窗户两侧的空白墙面"
	if warning!="": info=warning
	rect(373,636,694,38,18,dark if warning=="" else CORAL)
	word(373,655,694,info,18,WHITE)
	rect(38,688,1364,105,24,FACE,GOLD,2,8)
	for k in draft.size():
		var x=56+k*121
		var active=chosen==k
		var hi=target("item"+str(k),x,699,115,83)
		rect(x,699,115,83,16,TEAL if active else (Color("ffdda3") if hi else Color("f7e2c2")))
		var fg=WHITE if active else INK
		draw_texture_rect_region(ICONS,Rect2(x+28,700,59,59),Rect2(k*192,0,192,192))
		word(x,767,115,Plan.NAMES[k],17,fg)
		if draft[k]==null:
			dot(x+96,716,11,CORAL if k<4 else WHITE)
			word(x+85,716,22,"!" if k<4 else "+",16,WHITE if k<4 else TEAL)
