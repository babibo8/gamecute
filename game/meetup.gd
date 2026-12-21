extends RefCounted

# Map coordinates, apart from the dialogue and handoff which are screen pixels.
const Layout=preload("res://game/layout.gd")
const Crew=preload("res://game/crew.gd")
const Friendship=preload("res://game/friendship.gd")
const SIZE=[52.,56.,59.,78.,83.,80.,61.,61.,61.,53.,57.,78.,83.,61.,64.]
const SPACING=40.
const GRID=Layout.STEP
const CHAT=8.
var ids=[]
var paths=[]
var center=Vector2.ZERO
var zone=-1
var kind=0
var conversation=[]
var time=0.
var duration=0.
var gained=false
var exchanged=false
var map_key

func valid(ui):
	if zone!=ui.g.layout.zone or ui.editing or ui.panel!="世界地图": return false
	if hash(ui.g.layout.plots)!=map_key: return false
	var locals=ui.local_group()
	return ids[0] in locals and ids[1] in locals

func grid_id(point):
	return Vector2i((point/GRID).round())

func route(grid,origin,goal):
	var path=Curve2D.new()
	var start=grid_id(origin)
	var finish=grid_id(goal)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(finish): return null
	if grid.is_point_solid(start) or grid.is_point_solid(finish): return null
	var cells=grid.get_point_path(start,finish)
	if cells.is_empty(): return null
	path.add_point(origin)
	for n in range(1,cells.size()-1):
		path.add_point(cells[n])
	path.add_point(goal)
	return path

func plan(ui,a,b):
	if a==b or not a in ui.anchors or not b in ui.anchors: return false
	var g=ui.g
	zone=g.layout.zone
	map_key=hash(g.layout.plots)
	var grid=AStarGrid2D.new()
	var extent=g.layout.extent()
	grid.region=Rect2i(Vector2i(3,5),Vector2i((extent/GRID).floor())-Vector2i(5,8))
	grid.cell_size=Vector2.ONE*GRID
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cell in g.layout.relief(zone):
		if grid.is_in_boundsv(cell) and g.commute.lattice(g.layout,zone).is_point_solid(cell):
			grid.set_point_solid(cell)
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if plot[1]!=zone or not Layout.building(plot[0]): continue
		var box=g.layout.footprint(j,plot[2]).grow(26)
		var corner=Vector2i((box.position/GRID).ceil())
		grid.fill_solid_region(Rect2i(corner,Vector2i((box.end/GRID).floor())-corner+Vector2i.ONE))
	ids=[a,b] if ui.anchors[a].x<=ui.anchors[b].x else [b,a]
	var started=ui.tick
	var starts=[]
	for i in ids:
		var motion=Crew.patrol(i,started+i*2.53,SIZE[i])
		var start=ui.street_positions.get(i,ui.anchors[i]+Vector2(motion[1],0.))
		if grid.is_point_solid(grid_id(start)): start=ui.anchors[i]
		starts.append(start)
	var midpoint=(starts[0]+starts[1])*.5
	for n in 62:
		var candidate=midpoint+Vector2.from_angle(2.4*n)*sqrt(n)*43.
		center=candidate.clamp(Vector2(165,213),extent-Vector2(165,162))
		if grid.is_point_solid(grid_id(center)): continue
		var crowded=false
		for i in ui.anchors:
			if i not in ids and center.distance_to(ui.anchors[i])<143.: crowded=true
		if crowded: continue
		var first=route(grid,starts[0],center-Vector2(SPACING,0))
		var second=route(grid,starts[1],center+Vector2(SPACING,0))
		if first==null or second==null: continue
		paths=[first,second]
		duration=clampf(maxf(first.get_baked_length(),second.get_baked_length())/84.,1.6,6.4*g.layout.sides[zone])
		var previous=g.ties.level(a,b)
		kind=(zone+previous)%3
		conversation=Friendship.TALK[kind+(3 if previous%2 else 0)]
		return true
	return false

func step(g,dt):
	time+=dt
	if not exchanged and time>=duration+3.75:
		exchanged=true
		gained=g.ties.remember(ids[0],ids[1],g.day,kind)
		if gained:
			g.chimes.ding([784,988])
			g.save()
	return time>=duration*2.+CHAT

func actor(i,ordinary,now):
	var side=ids.find(i)
	var path=paths[side]
	var t=time-duration
	var left=side==1
	var point=path.get_point_position(path.point_count-1)
	var texture
	var shift=0.
	if t<0. or t>CHAT:
		var back=t>CHAT
		var u=clampf((t-CHAT)/duration if back else time/duration,0.,1.)
		var length=path.get_baked_length()
		var stride=Crew.stride_sample(u,minf(.15,.22/duration))
		var dist=length*(1.-stride.x if back else stride.x)
		point=path.sample_baked(dist)
		if back: point=point.lerp(ordinary,smoothstep(.9,1.,u))
		var bearing=Crew.heading(path,dist,back)*stride.y
		var pose=Crew.travel_pose(i,bearing,Crew.step_index(i,stride.x,length,SIZE[i]*1.22,duration))
		return [pose[0],point,pose[1],pose[2]]
	else:
		var reaction=t-(.35 if side==0 else 3.7)
		if reaction>=0. and reaction<1.45:
			texture=Crew.perform(i,reaction/1.45,true)
		else:
			var face=smoothstep(0.,.27,minf(t,CHAT-t))
			if reaction<0.: face*=smoothstep(0.,.22,-reaction)
			else: face*=smoothstep(1.45,1.68,reaction)
			var index=roundi(face*(3. if t<6.7 else 2.))
			texture=Crew.frame(i,"turn",index)
			shift=Crew.turn_shift(i,index)
			point.y-=1.6*sin(now*3.+side)
	return [texture,point,left,shift if left else -shift]

func draw(ui):
	var t=time-duration
	if t<0. or t>CHAT: return
	var side=0 if t<3.8 else 1
	var a=ui.friend_boxes[ids[0]].get_center()
	var b=ui.friend_boxes[ids[1]].get_center()
	var p=a if side==0 else b
	var mid=(a+b)*.5
	if not Rect2(0,90,1440,630).has_point(mid): return
	if t>1.85 and t<4.58:
		var u=smoothstep(2.19,3.76,t)
		var size=clampf(29.*ui.magnify,30.,68.)*smoothstep(1.85,2.16,t)*(1.-smoothstep(4.,4.58,t))
		var pos=a.lerp(b,u)+Vector2(0.,6.-sin(PI*u)*40.*ui.magnify)
		ui.product(kind,1,pos,size)
	if not ui.framing and t>.19 and t<7.8:
		var line=conversation[side]
		if t>6.35 and gained: line="♥  友情 +1"
		var w=ui.font.get_string_size(line,0,-1,18).x+35.
		var x=clampf(p.x-w*.5,18.,1422.-w)
		var y=clampf(minf(a.y,b.y)-ui.magnify*43.-57.,91.,643.)
		ui.rect(x,y,w,45,19,ui.FACE,ui.GOLD,1.6,5)
		var tip=Vector2(clampf(p.x,x+21,x+w-21),y+43)
		ui.draw_colored_polygon(PackedVector2Array([tip-Vector2(10,2),tip+Vector2(0,13),tip+Vector2(10,-2)]),ui.FACE)
		ui.word(x,y+22,w,line,18,ui.CORAL if gained and t>6.35 else ui.INK)
