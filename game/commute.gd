extends RefCounted

const People=preload("res://game/travellers.gd")

# Reconstruct paths from stable outlets and apartment leases. Only route
# endpoints and elapsed time belong in a save, never navigation resources.
const Map=preload("res://game/layout.gd")
const Crew=preload("res://game/crew.gd")
const STEP=Map.STEP
const Trait=preload("res://game/temperament.gd")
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
	grid.fill_weight_scale_region(grid.region,3.1)
	for j in m.plots.size():
		var p=m.plots[j]
		if p[1]!=z: continue
		if Map.road(p[0]):
			var center=Vector2i(((p[2]-Vector2(0,14))/STEP).round())
			for dx in range(-1,2):
				for dy in range(-1,2):
					var cell=center+Vector2i(dx,dy)
					if grid.is_in_boundsv(cell):
						grid.set_point_weight_scale(cell,minf(grid.get_point_weight_scale(cell),1.+.23*(abs(dx)+abs(dy))))
		elif Map.building(p[0]) or p[0] in [4,8,12,17,32,33,34,35,36]:
			var box=m.footprint(j,p[2]).grow(10.)
			if not Map.building(p[0]) and p[0]!=12:
				box.position.y=box.end.y-42.
				box.size.y=42.
			var lo=Vector2i((box.position/STEP).ceil())
			grid.fill_solid_region(Rect2i(lo,Vector2i((box.end/STEP).floor())-lo+Vector2i.ONE))
	var terrain=m.relief(z)
	for id in terrain:
		if not grid.is_in_boundsv(id): continue
		match terrain[id]:
			Map.STREAM: grid.set_point_solid(id)
			Map.HILL: grid.set_point_weight_scale(id,grid.get_point_weight_scale(id)*1.65)
			Map.BRIDGE: grid.set_point_weight_scale(id,1.)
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

func path(m,z,start,end,actual=false):
	var grid=lattice(m,z)
	var a=entrance(grid,start-Vector2(0,32) if actual else start)
	var b=entrance(grid,end)
	if a==null or b==null: return null
	var cells=grid.get_point_path(a,b)
	if not cells or (cells.size()==1 and not actual): return null
	var curve=Curve2D.new()
	if actual and cells[0].distance_to(start)>.01: curve.add_point(start)
	for k in cells.size():
		var cell=cells[k]
		if k==0 or k==cells.size()-1: curve.add_point(cell)
		else:
			# Round corners inside a free cell. Never cut across a solid tile.
			var entry=cell.lerp(cells[k-1],.30)
			var leave=cell.lerp(cells[k+1],.30)
			curve.add_point(entry,Vector2.ZERO,(cell-entry)*.66)
			curve.add_point(leave,(cell-leave)*.66)
	return curve

func route(g,who,job,back,elapsed=0.):
	var m=g.layout
	var zone=g.town.money.home_region(g,who)
	var origin=m.plots[0][2] if m.plots[0][1]==zone else Vector2(680+who%3*63,604)
	var shop=null
	for plot in m.plots:
		if Map.Flats.residential(plot):
			for row in plot[3]:
				if row[1]==who or (row[1]>=0 and g.social.mate(row[1])==who):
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
	var geometry=[]
	for p in g.layout.plots:
		geometry.append([p[0],p[1],p[2],Map.Hotel.level(p)])
	var key=hash([geometry,g.layout.grades(),g.layout.sides,g.friends.location])
	if revision==key: return
	revision=key
	grids.clear()
	var old=trips
	trips={}
	for who in old:
		var trip=old[who]
		if trip.has("peer"):
			replan_stroll(g,who,trip)
		elif route(g,who,trip.job,trip.back,trip.time):
			trips[who].outing=trip.get("outing",false)
			var leg=trips[who]
			if not trip.last and not leg.last and trip.start==leg.start and trip.time>0.:
				var old_frame=work_frame(who,trip)
				var collecting=trip.back and trip.job.size()>2 and trip.job[2]>=0
				var outward=collecting and trip.time<.45
				if not old_frame.collecting:
					var end=leg.first.sample_baked(0. if outward else leg.first.get_baked_length())
					var segment=path(g.layout,leg.start,old_frame.pos,end-Vector2(0,32),true)
					if segment and segment.get_baked_length()>.1:
						leg.detour=segment
						leg.depart=trip.time
						leg.arrive=.45 if outward else 1.
		elif not trip.back:
			g.town.money.departures.erase(who)

func advance(g,dt):
	for who in trips.keys():
		var trip=trips[who]
		if trip.has("peer") and trip.time<.40 and trip.time+dt>=.40:
			var other=trip.peer
			if other<0 and trip.target[0] in [9,10,30,33,36]:
				var note="把包裹送进信箱" if trip.target[0]==9 else "照料了街角的花草"
				g.household.note({"data":g.household.state(who)},g,note)
				g.daily.boost(g,who,0,-2,6)
			if other<0 and trip.target[0] in [7,8,14,18,19,20,34,Map.PARK]:
				g.daily.boost(g,who,0,10,5)
				g.daily.note(g,who,"在"+Map.LABELS[trip.target[0]]+"歇了歇")
			if who<other and trips.has(other) and trips[other].get("peer",-1)==who and trips[other].target==trip.target and not g.town.money.busy(who) and not g.town.money.busy(other):
				var what=occasion(g,who,other,Map.APARTMENT if Map.Flats.residential(trip.target) else trip.target[0])
				var first_today=g.ties.pairs.get(g.ties.key(who,other),[0,0])[1]<g.day
				# Only newly shared memories create a keepsake. Returning from a
				# saved walk must never replay the handoff.
				if first_today and not trip.date:
					var giver=other if (who+g.day)%2 else who
					var receiver=other if giver==who else who
					if not (g.social.keeps[receiver] & (1<<giver)):
						g.social.give(g,receiver,giver)
						g.community.mail(g,receiver,g.community.STROLL,giver)
				g.estate.remember(g,who,other,what)
				g.town.money.village.log_event(g,g.friends.NAMES[who]+"和"+g.friends.NAMES[other]+what)
				g.town.receipts_changed=true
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
	if clock in [11,16,19]: strolls(g,clock)
	elif clock in [10,15,18]: errands(g,clock)

func sample(who):
	var t=trips[who]
	if t.has("peer"): return sample_stroll(who,t)
	return work_frame(who,t)

func work_frame(who,t):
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
	var detour=t.has("detour") and t.time<t.arrive
	if detour:
		path_now=t.detour
		progress=inverse_lerp(t.depart,t.arrive,t.time)
	var walking=Crew.stride_sample(progress,.055)
	var v=walking.x
	var length=path_now.get_baked_length()
	var d=length*v
	var point=path_now.sample_baked(d)
	var reverse=outward and not detour
	var size=75. if People.HOME[who]==0 else 85.
	var bearing=Crew.heading(path_now,d,reverse)*walking.y
	var step=Crew.step_index(who,1.-v if reverse else v,length,size,22.*(t.split if not second else .81-t.split))
	var action="回家" if t.back else ("去聚餐" if t.get("outing",false) else "上班")
	if shopping: action="去取货" if outward else ("取货中" if collecting else "购物归来")
	if ride: action="乘梯去"+Map.REGIONS[t.start if outward else t.end]
	return {"zone":z,"pos":point,"left":bearing<0.,"bearing":bearing,"frame":step,"size":size,"action":action,"ride":ride,
		"collecting":collecting,"goods":t.job[2] if shopping and not outward else -1,
		"lift":clampf((u-t.split)/.19,0.,1.)}

func write(cfg):
	var saved=[]
	var walks=[]
	for who in trips:
		var t=trips[who]
		if t.has("peer"):
			walks.append([who,t.peer,t.target[0],t.start,t.target[2].x,t.target[2].y,t.time])
		else: saved.append([who,t.job,t.back,t.time])
	cfg.set_value("careers","walks",walks)
	cfg.set_value("careers","routes",saved)

func restore(g,cfg):
	var rows=cfg.get_value("careers","routes",[])
	if not rows is Array: return
	refresh(g)
	for entry in rows.slice(0,People.COUNT):
		if not entry is Array or entry.size()!=4 or not entry[0] is int or entry[0] not in range(People.COUNT): continue
		var job=entry[1]
		if not job is Array or job.size() not in [2,3] or not job.all(func(n):return n is int) or job[1] not in [0,1,2]: continue
		if not entry[2] is bool or typeof(entry[3]) not in [TYPE_FLOAT,TYPE_INT] or entry[3]<0 or entry[3]>=1: continue
		if route(g,entry[0],job,entry[2],entry[3]) and not entry[2]:
			if g.town.money.village.trip_member(entry[0]): trips[entry[0]].outing=true
			else: g.town.money.departures[entry[0]]=job
	var walks=cfg.get_value("careers","walks",[])
	if not walks is Array: return
	for r in walks.slice(0,People.COUNT):
		if not r is Array or r.size()!=7 or not r.all(func(x):return x is int or x is float): continue
		if not r[0] in range(People.COUNT) or r[1] not in range(-1,People.COUNT) or r[0]==r[1] or r[6]<0 or r[6]>=1 or trips.has(r[0]): continue
		for p in g.layout.plots:
			if p[0]==r[2] and p[1]==r[3] and p[2]==Vector2(r[4],r[5]):
				start_stroll(g,int(r[0]),int(r[1]),p,r[6])
				break

func doorstep(g,who,z):
	for p in g.layout.plots:
		if Map.Flats.residential(p) and p[1]==z and p[3].any(func(r):return r[1]==who or (r[1]>=0 and g.social.mate(r[1])==who)): return p[2]
	if g.layout.plots[0][1]==z: return g.layout.plots[0][2]
	for p in g.layout.plots:
		if p[1]==z and p[0] in [16,21,Map.LIFT]: return p[2]
	return Vector2(680+who%3*63,604)

func occasion(g,who,other,kind):
	if kind==Map.APARTMENT: return "登门拜访"
	if g.ties.couple(who,other): return "在"+Map.LABELS[kind]+"约会"
	return "在"+Map.LABELS[kind]+"交换礼物"

func start_stroll(g,who,peer,p,elapsed=0.):
	if trips.has(who) or g.town.money.busy(who) or g.town.money.home_region(g,who)!=p[1]: return false
	var home=doorstep(g,who,p[1])
	var curve=path(g.layout,p[1],home,p[2])
	var host=home==p[2] and Map.Flats.residential(p) and peer>=0
	if host:
		var guest_path=path(g.layout,p[1],doorstep(g,peer,p[1]),p[2])
		if not guest_path: return false
		var entrance_pt=guest_path.sample_baked(guest_path.get_baked_length())
		curve=Curve2D.new()
		curve.add_point(entrance_pt+Vector2(0,-12))
		curve.add_point(entrance_pt)
	if not curve: return false
	trips[who]={"first":curve,"last":curve,"time":elapsed,"start":p[1],"home":home,"target":p,
		"host":host,"peer":peer,"date":peer>=0 and g.ties.couple(who,peer),"from":0.,"returning":false}
	return true

func replan_stroll(g,who,t):
	if t.target not in g.layout.plots or g.town.money.home_region(g,who)!=t.start: return
	if t.host:
		start_stroll(g,who,t.peer,t.target,t.time)
		return
	var point=sample_stroll(who,t).pos
	var home=doorstep(g,who,t.start)
	var dest=t.target[2]
	var back=t.time>=.60
	var curve=path(g.layout,t.start,point,home if back else dest,true)
	var reverse=path(g.layout,t.start,home,dest)
	if not curve or not reverse: return
	t.first=curve if t.time<.40 else reverse
	t.last=curve if back else reverse
	t.returning=back
	t.from=t.time
	trips[who]=t

func initiative(g,i,clock):
	var kind=Trait.KIND[i]
	var social=100-g.daily.company[i]
	var rest=g.household.state(i).energy
	return social+rest*.26+([0,22,7,4,15 if clock==19 else 2][kind])+posmod(i*7+clock+g.day,15)

func choose_pal(g,a,pool):
	var best=-1
	var score=-INF
	for i in pool:
		if i==a: continue
		var days=g.ties.level(a,i)
		if Trait.KIND[a]==Trait.SHY and not days and g.daily.company[a]>45: continue
		var affinity=mini(days,6)*5+int(Trait.KIND[a]==Trait.KIND[i])*9
		var recent=g.ties.pairs.get(g.ties.key(a,i),[0,0])[1]
		var value=affinity+(100-g.daily.company[i])*.35+int(g.ties.couple(a,i))*24-30*int(recent==g.day)
		if value>score:
			best=i
			score=value
	return best

func destination_score(g,i,p,clock):
	var kind=Trait.KIND[i]
	var favourite=[[7,14,34],[Map.PARK,19,20],[0,Map.PARK],[8,34,Map.PARK],[8,18,19,20]][kind]
	var score=25*int(p[0] in favourite)-doorstep(g,i,p[1]).distance_to(p[2])*.018
	if g.household.state(i).energy<45 and p[0] in [7,34]: score+=45
	if clock==19 and p[0] in [8,18]: score+=10
	return score+posmod(int(p[2].x)+g.day*7,19)

func strolls(g,clock):
	refresh(g)
	var bank=g.town.money
	for z in 3:
		var pool=[]
		for n in People.COUNT:
			var w=(n+g.day+clock)%People.COUNT
			if not g.social.can_meet(g,w) or g.household.state(w).energy<18: continue
			if bank.home_region(g,w)!=z or bank.busy(w) or trips.has(w) or bank.village.unavailable(w,g.day): continue
			if Map.Hotel.invited(g,w) or bank.village.contract_for(w)!="" or bank.departures.has(w): continue
			var resident=g.household.tenants.get(w)
			if resident and (resident.busy or resident.goal==g.household.NAP): continue
			pool.append(w)
		if not pool: continue
		pool.sort_custom(func(x,y):return initiative(g,x,clock)>initiative(g,y,clock))
		var spots=[]
		for p in g.layout.plots:
			if p[1]!=z: continue
			if p[0] in [7,8,14,18,19,20,34,Map.PARK] or (p[0]==0 and Map.Hotel.built(p)): spots.append(p)
			if clock==16 and Map.Flats.residential(p) and pool.size()>1:
				var hosts=pool.filter(func(w):return p[3].any(func(row):return row[1]==w))
				var guests=pool.filter(func(w):return w not in hosts and doorstep(g,w,z)!=p[2])
				if hosts and guests and start_stroll(g,guests[0],hosts[0],p):
					if start_stroll(g,hosts[0],guests[0],p):
						spots.clear()
						break
					trips.erase(guests[0])
		if not spots: continue
		var a=pool[0]
		var wants_company=clock==16 or g.daily.company[a]<45 or Trait.KIND[a]==Trait.LIVELY
		var b=choose_pal(g,a,pool) if wants_company else -1
		if clock==19:
			for bond in g.ties.bonds:
				if bond[0] in pool and bond[1] in pool:
					a=bond[0]
					b=bond[1]
					break
		var scores={}
		for p in spots: scores[p[2]]=destination_score(g,a,p,clock)
		spots.sort_custom(func(x,y):return scores[x[2]]>scores[y[2]])
		for p in spots:
			if not start_stroll(g,a,b,p): continue
			if b<0 or start_stroll(g,b,a,p): break
			trips.erase(a)

func sample_stroll(who,t):
	var back=t.time>=.60
	var pause=t.time>=.40 and not back
	var path_now=t.last if back else t.first
	var u=1.-(t.time-.6)/.4 if back else clampf(inverse_lerp(minf(.39999,t.from),.4,t.time),0.,1.)
	if t.returning: u=inverse_lerp(t.from,1.,t.time)
	# Vary stride cadence, but share arrival/departure times with the companion.
	var pace=Trait.PACE[Trait.KIND[who]]
	var progress=clampf(u-sin(u*TAU)/TAU+(pace-1.)*.35*pow(sin(u*PI),2.),0.,1.)
	var length=path_now.get_baked_length()
	var d=length*progress
	var point=path_now.sample_baked(d)
	var reverse=back and not t.returning
	var bearing=Crew.heading(path_now,d,reverse)*smoothstep(0.,.095,minf(u,1.-u))
	var left=bearing<0.
	var size=94. if People.HOME[who]==0 else 101.
	var action="回家" if back else "去"+Map.LABELS[t.target[0]]
	if t.host: action="回家" if back else "等朋友"
	if pause:
		left=who>t.peer
		action="小憩" if t.peer<0 else ("串门" if Map.Flats.residential(t.target) else ("约会" if t.date else "送礼"))
	if t.peer<0 and not back:
		match t.target[0]:
			9: action="投递包裹" if pause else "送快递"
			10,30,33,36: action="浇花" if pause else "去照料花草"
			1,2,3,27,28,29: action="看招聘公告" if pause else "去找工作"
	return {"zone":t.start,"pos":point,"left":left,"bearing":bearing,"frame":Crew.step_index(who,1.-progress if reverse else progress,length,size,8.8),
		"size":size,"action":action,"ride":false,"collecting":pause or t.host,"goods":-1,"peer":t.peer,"pose":(t.time-.4)*5.}

func errands(g,hour):
	refresh(g)
	var bank=g.town.money
	for z in 3:
		var applicants=[]
		for n in People.COUNT:
			var who=(g.day+hour+n)%People.COUNT
			if bank.home_region(g,who)!=z or g.daily.action(who) or not g.social.can_meet(g,who): continue
			if bank.village.contract_for(who)!="" or bank.village.unavailable(who,g.day): continue
			if bank.balance(who)<10: applicants.push_front(who)
			else: applicants.append(who)
		var used=[]
		for w in applicants:
			var seeking=bank.balance(w)<10 and bank.application(g,w)>=0
			var goals=[9,10,30,33,36] if hour!=15 else [30,33,36,10,9]
			if seeking: goals.push_front(g.layout.plots[bank.application(g,w)][0])
			var left=false
			for kind in goals:
				if kind in used: continue
				for p in g.layout.plots:
					if p[1]!=z or p[0]!=kind or not start_stroll(g,w,-1,p): continue
					used.append(kind)
					left=true
					break
				if left: break
			if used.size()>=2: break
