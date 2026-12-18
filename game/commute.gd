extends RefCounted

# Reconstruct paths from stable outlets and apartment leases. Only route
# endpoints and elapsed time belong in a save, never navigation resources.
const Map=preload("res://game/layout.gd")
const Crew=preload("res://game/crew.gd")
const STEP=20.
var trips={}
var grids={}
var revision=0

func lattice(m,z):
	if grids.has(z): return grids[z]
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i(1,1),Vector2i(m.extent(z)/STEP)-Vector2i(1,1))
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	# A cost of one on paths keeps the heuristic admissible.
	grid.fill_weight_scale_region(grid.region,2.4)
	for j in m.plots.size():
		var p=m.plots[j]
		if p[1]!=z: continue
		if Map.road(p[0]):
			grid.fill_weight_scale_region(Rect2i(Vector2i((p[2]/STEP).round())-Vector2i.ONE,Vector2i(3,3)),1.)
		elif Map.building(p[0]) or p[0] in [4,8,12,17]:
			var box=m.footprint(j,p[2]).grow(10.)
			var lo=Vector2i((box.position/STEP).ceil())
			grid.fill_solid_region(Rect2i(lo,Vector2i((box.end/STEP).floor())-lo+Vector2i.ONE))
	grids[z]=grid
	return grid

func entrance(grid,point):
	var cell=Vector2i(((point+Vector2(0,32))/STEP).round())
	for ring in 12:
		for y in range(-ring,ring+1):
			for x in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring: continue
				var q=cell+Vector2i(x,y)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q): return q
	return null

func path(m,z,start,end):
	var grid=lattice(m,z)
	var a=entrance(grid,start)
	var b=entrance(grid,end)
	if a==null or b==null: return null
	var cells=grid.get_point_path(a,b)
	if cells.size()<2: return null
	var curve=Curve2D.new()
	for cell in cells: curve.add_point(cell)
	return curve

func route(g,who,job,back,elapsed=0.):
	var m=g.layout
	var zone=g.town.money.home_region(g,who)
	var origin=m.plots[0][2] if m.plots[0][1]==zone else Vector2(680+who%3*63,604)
	var shop=null
	for plot in m.plots:
		if plot[0]==Map.APARTMENT:
			for row in plot[3]:
				if row[1]==who:
					origin=plot[2]
					zone=plot[1]
		if plot[0] in Map.STORES and plot.size()==4 and plot[3]==job[0]: shop=plot
	if job[0]==0: shop=m.plots[job[1]+1]
	if not shop or not g.town.outlet(shop): return false
	var z=shop[1] if back else zone
	var dest=zone if back else shop[1]
	var start=shop[2] if back else origin
	var end=origin if back else shop[2]
	var first
	var last
	var split=1.
	if z==dest:
		first=path(m,z,start,end)
	else:
		if m.station(z)<0 or m.station(dest)<0: return false
		var distance=INF
		var line=0
		while m.station(z,line)>=0:
			var a=m.plots[m.station(z,line)][2]
			var b=m.plots[m.station(dest,line)][2]
			var d=start.distance_to(a)+end.distance_to(b)
			if d<distance:
				var left=path(m,z,start,a)
				var right=path(m,dest,b,end)
				if left and right:
					first=left
					last=right
					distance=d
			line+=1
		if not last: return false
		split=clampf(.81*first.get_baked_length()/(first.get_baked_length()+last.get_baked_length()),.14,.67)
	if not first: return false
	trips[who]={"job":job,"back":back,"time":elapsed,"start":z,"end":dest,
		"first":first,"last":last,"split":split,"title":g.town.outlet(shop).title(job[1])}
	return true

func refresh(g):
	var key=hash([g.layout.plots,g.layout.grades(),g.layout.sides,g.friends.location])
	if revision==key: return
	revision=key
	grids.clear()
	var old=trips
	trips={}
	for who in old:
		var trip=old[who]
		if route(g,who,trip.job,trip.back,trip.time):
			trips[who].outing=trip.get("outing",false)
		elif not trip.back:
			g.town.money.departures.erase(who)

func advance(g,dt):
	for who in trips.keys():
		var trip=trips[who]
		trip.time+=dt
		if trip.time>=1.-.000001 or g.town.money.busy(who): trips.erase(who)

func dispatch(g,clock):
	var bank=g.town.money
	if clock in [7,13]:
		bank.morning(g,true,false,int(clock==13))
		refresh(g)
		for who in bank.departures.keys():
			if trips.has(who) or not route(g,who,bank.departures[who],false):
				bank.departures.erase(who)
				continue
			var p=g.household.tenants.get(who)
			if p: g.household.note(p,g,"出发去"+trips[who].title+("上早班" if clock==7 else "上晚班"))
	if not bank.returns.is_empty():
		refresh(g)
		for who in bank.returns:
			if not bank.busy(who): route(g,who,bank.returns[who],true)
		bank.returns.clear()

func sample(who):
	var t=trips[who]
	var u=clampf(t.time,0.,1.)
	# Purchases settle once when ordered. For pickup, traverse the return
	# path backwards, pause at the till and carry the goods home.
	var shopping=t.back and t.job.size()>2 and t.job[2]>=0
	var collecting=shopping and u>=.45 and u<=.55
	var outward=shopping and u<.45
	if shopping: u=clampf((absf(u-.5)-.05)/.45,0.,1.)
	var ride=t.last!=null and u>=t.split and u<t.split+.19
	var second=t.last!=null and u>=t.split+.19
	var path_now=t.last if second else t.first
	var z=t.end if second else t.start
	var progress=(u-t.split-.19)/(.81-t.split) if second else minf(1.,u/t.split)
	# Ease in and out without sliding the feet. Both animation and position
	# sample the same distance, even when the game clock is accelerated.
	var v=progress-.08*sin(TAU*progress)
	var length=path_now.get_baked_length()
	var d=length*v
	var point=path_now.sample_baked(d)
	var tangent=path_now.sample_baked(minf(length,d+13.))-path_now.sample_baked(maxf(0.,d-13.))
	var size=75. if who<3 else 85.
	var left=(tangent.x<0)!=outward
	var step=Crew.step_index(who,v,length,size,22.*(t.split if not second else .81-t.split))
	var action="回家" if t.back else ("去聚餐" if t.get("outing",false) else "上班")
	if shopping: action="去取货" if outward else ("取货中" if collecting else "购物归来")
	if ride: action="乘梯去"+Map.REGIONS[t.start if outward else t.end]
	return {"zone":z,"pos":point,"left":left,"frame":step,"size":size,"action":action,"ride":ride,
		"collecting":collecting,"goods":t.job[2] if shopping and not outward else -1,
		"lift":clampf((u-t.split)/.19,0.,1.)}

func write(cfg):
	var saved=[]
	for who in trips:
		var t=trips[who]
		saved.append([who,t.job,t.back,t.time])
	cfg.set_value("careers","routes",saved)

func restore(g,cfg):
	var rows=cfg.get_value("careers","routes",[])
	if not rows is Array: return
	refresh(g)
	for entry in rows.slice(0,9):
		if not entry is Array or entry.size()!=4 or not entry[0] is int or entry[0] not in range(9): continue
		var job=entry[1]
		if not job is Array or job.size() not in [2,3] or not job.all(func(n):return n is int) or job[1] not in [0,1,2]: continue
		if not entry[2] is bool or typeof(entry[3]) not in [TYPE_FLOAT,TYPE_INT] or entry[3]<0 or entry[3]>=1: continue
		if route(g,entry[0],job,entry[2],entry[3]) and not entry[2]:
			if g.town.money.village.trip_member(entry[0]): trips[entry[0]].outing=true
			else: g.town.money.departures[entry[0]]=job
