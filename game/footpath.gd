extends RefCounted

# Camera travels in map space. Keep the last actual footfall when redirecting
# mid-walk, or visiting an interior and returning to its doorway.
const Map=preload("res://game/layout.gd")
var zone=-1
var feet=Vector2.ZERO
var route:Curve2D
var dest=-1
var window=-1
var elevator_to=-1
var distance=0.
var elapsed=0.
var entry=0.
var iris=0.
var revision=0

func stop():
	zone=-1
	route=null
	elevator_to=-1
	iris=0.
	entry=0.

func begin(ui,at):
	stop()
	var g=ui.g
	g.commute.refresh(g)
	var grid=g.commute.lattice(g.layout,g.layout.zone)
	var cell=g.commute.entrance(grid,at-Vector2(0,32))
	if cell==null:
		ui.notify("这里没有落脚点，请移到路边")
		return
	feet=grid.get_point_position(cell)
	zone=g.layout.zone
	revision=g.commute.revision
	ui.lot_point=null
	ui.riding=false
	ui.end_chat(3.)

func walk(ui,index,point,unit=-1):
	var g=ui.g
	var m=g.layout
	if zone!=m.zone: return false
	g.commute.refresh(g)
	if revision!=g.commute.revision: begin(ui,feet)
	if zone<0: return false
	if index>=0 and not Map.building(m.plots[index][0]): index=-1
	var target=m.plots[index][2] if index>=0 else point-Vector2(0,32)
	var path=g.commute.path(m,zone,feet,target,true)
	if not path or (index<0 and path.sample_baked(path.get_baked_length()).distance_to(point)>35.):
		ui.notify("这条路走不通，试试在山溪上架桥")
		return false
	dest=index
	window=unit
	route=path
	elapsed=0.
	distance=0.
	entry=0.
	elevator_to=-1
	return true

func transfer(ui,z):
	if z==zone: return
	var m=ui.g.layout
	var line=0
	var shortest=INF
	var selected=-1
	while m.station(zone,line)>=0:
		var j=m.station(zone,line)
		if m.station(z,line)>=0:
			var path=ui.g.commute.path(m,zone,feet,m.plots[j][2],true)
			if path and path.get_baked_length()<shortest:
				shortest=path.get_baked_length()
				selected=j
		line+=1
	if selected<0:
		ui.notify("步行跨区需要可达的星铃电梯，结束步行可直接切换")
	elif walk(ui,selected,Vector2.ZERO): elevator_to=z

func advance(ui,dt):
	iris=maxf(0.,iris-dt*4.)
	if not route: return
	var g=ui.g
	if zone!=g.layout.zone or revision!=g.commute.revision:
		stop()
		return
	if ui.gesture!="" or ui.overlay!="": return
	var length=route.get_baked_length()
	elapsed+=dt
	var speed=clampf(length*.36,183.,520.)
	distance=minf(length,distance+dt*speed*smoothstep(0.,.24,elapsed)*lerpf(.3,1.,smoothstep(0.,75.,length-distance)))
	feet=route.sample_baked(distance)
	var arriving=dest>=0 and distance>=length
	var aim=feet.lerp(route.sample_baked(minf(length,distance+46.)),.32)-Vector2(0,52)
	if arriving:
		entry+=dt
		aim=aim.lerp(g.layout.plots[dest][2]-Vector2(0,60),smoothstep(0.,.33,entry))
		iris=smoothstep(.15,.42,entry)
	var t=1.-exp(-dt*8.)
	ui.focus=ui.focus.lerp(aim,t)
	ui.magnify=lerpf(ui.magnify,1.54+.72*smoothstep(0.,.4,entry),t)
	ui.limit_view()
	if distance<length or (arriving and entry<.42): return
	route=null
	if dest<0: return
	ui.visit_window(dest,window)
	if elevator_to>=0 and ui.overlay=="station":
		ui.passenger=-1
		ui.start_ride(elevator_to)
	elevator_to=-1

func paint(ui):
	if zone<0: return
	if route:
		var length=route.get_baked_length()
		var d=length
		while d>distance:
			var p=route.sample_baked(d)
			ui.dot(p.x,p.y,3.5,Color("87563dba"))
			ui.dot(p.x,p.y-1,2.7,Color("fff3ac"))
			d-=27.
	var pulse=sin(elapsed*9.)
	ui.draw_arc(feet,14.+pulse,0.,TAU,40,Color("714224"),3.,true)
	ui.dot(feet.x,feet.y,13.+pulse,Color("ffefc7"))
	ui.dot(feet.x,feet.y+3.,5.,Color("c17343"))
	for i in 3:
		ui.dot(feet.x+(i-1)*5.,feet.y-5.+abs(i-1)*2,2.3,Color("c17343"))
