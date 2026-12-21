extends RefCounted

const People=preload("res://game/travellers.gd")

const Map=preload("res://game/layout.gd")
var days=[]
var lodging=[]
var last_day=0
var investment=0
var receipts=0
var expenses=0
var memories=[]
var celebrated=People.filled(0)
var last_outing=0
var daily_fish=0

func write(cfg):
	for field in ["days","lodging","last_day","investment","receipts","expenses","memories","celebrated","last_outing","daily_fish"]:
		var val=get(field)
		cfg.set_value("estate",field,val.duplicate(true) if val is Array else val)

func restore(cfg):
	for field in ["last_day","investment","receipts","expenses","last_outing","daily_fish"]:
		var val=cfg.get_value("estate",field,0)
		if val is int and val>=0: set(field,val)
	var dates=cfg.get_value("estate","celebrated",[])
	if dates is Array and dates.size() in [People.LEGACY,People.COUNT] and dates.all(func(d):return d is int and d>=0):
		for i in dates.size(): celebrated[i]=dates[i]
	var rows=cfg.get_value("estate","days",[])
	if rows is Array:
		for row in rows.slice(0,7):
			if row is Array and row.size()==5 and row.all(func(a):return a is int and a>=0): days.append(row)
	var hotels=cfg.get_value("estate","lodging",[])
	if hotels is Array:
		for row in hotels.slice(0,7):
			if row is Array and row.size()==3 and row.all(func(v):return v is int and v>=0): lodging.append(row)
	var album=cfg.get_value("estate","memories",[])
	if album is Array:
		for row in album.slice(0,24):
			if row is Array and row.size()==4 and row[0] is int and row[1] in range(People.COUNT) and row[2] in range(People.COUNT) and row[3] is String:
				memories.append(row)

# Keep receipts even when an empty starter lodge is removed from the map.
func hotel_entry(day,income,wages):
	if not lodging or lodging[0][0]!=day:
		lodging.push_front([day,0,0])
		if lodging.size()>7: lodging.pop_back()
	lodging[0][1]+=income
	lodging[0][2]+=wages

func occupancy(g,j,due=false):
	var n=0
	if j==0:
		for i in g.tenants:
			if g.leases.remaining[i]!=0 and (not due or g.day>=g.leases.first_day[i]): n+=1
	if Map.Flats.residential(g.layout.plots[j]):
		for r in g.layout.plots[j][3]:
			if r[4]>0 and (not due or g.day>=r[5]): n+=1
	return n

func forecast(g,due=false):
	var result=[0,0]
	for z in 3:
		if g.layout.sides[z]==Map.MAX_SIDE: result[0]+=district(g,z).bonus
	for row in g.layout.grades():
		result[0]+=occupancy(g,row[0],due)*Map.SERVICES[row[1]]
		result[1]+=Map.UPKEEP[row[1]]
	return result

func ledger(day):
	if not days or days[0][0]!=day:
		days.push_front([day,0,0,0,0])
		if days.size()>7: days.pop_back()
	return days[0]

func upgrade(g,index):
	if g.visiting: return "参观时不能施工"
	var reason=g.layout.permit(index)
	if reason!="": return reason
	var cost=Map.INVEST[g.layout.grade(index)+1]
	if g.coins<cost: return "还差 %d 金币"%(cost-g.coins)
	if not g.layout.improve(index): return "暂时无法施工"
	g.coins-=cost
	investment+=cost
	ledger(g.day)[4]+=cost
	g.town.log_entry(g.day,Map.ESTATE_NAMES[g.layout.grade(index)]+"升级 −%d"%cost)
	return ""

# An occupied apartment earns a service payment from the town. Contract
# amounts and the renter's personal contribution are never repriced.
func settle(g,rent,today):
	if last_day>=g.day: return 0
	last_day=g.day
	var gross=today[0]
	var cost=mini(g.coins+gross,today[1])
	var record=ledger(g.day)
	record[1]=rent
	record[2]=gross
	record[3]=cost
	receipts+=gross
	expenses+=cost
	g.coins+=gross-cost
	if gross or cost: g.town.log_entry(g.day,"设施 +%d   维护 −%d"%[gross,cost])
	return gross-cost

func birthday(who):
	return 1+(who*3)%28

func record_memory(g,a,b,what):
	memories.push_front([g.day,a,b,what])
	if memories.size()>24: memories.pop_back()

func remember(g,a,b,what):
	record_memory(g,a,b,what)
	g.daily.socialized(a,b)
	if g.ties.remember(a,b,g.day,3): g.planet.mark("friend")
	for who in [a,b]:
		var d=g.household.state(who)
		d.mood=minf(100.,d.mood+10.)
		g.household.note({"data":d},g,"和"+g.friends.NAMES[b if who==a else a]+what)

const PRICE=900
# Group neighbouring paving stones. Only entrances sharing a continuous path
# with another address earn connectivity points.
func district(g,z):
	var map=g.layout
	var roads=AStar2D.new()
	var terrain=map.relief(z)
	var doors=[]
	var homes=[]
	var bins={}
	var gardens={}
	var levels=0
	for j in map.plots.size():
		var p=map.plots[j]
		if p[1]!=z: continue
		if (p[0]>=32 and p[0]<Map.GROUND) or p[0] in [6,7,10]: gardens[p[0]]=true
		if j==0 or p[0]==Map.APARTMENT: homes.append(j)
		if Map.building(p[0]):
			doors.append(p[2]+Vector2(0,25))
			levels+=map.grade(j)+Map.Hotel.level(p)
		if not Map.road(p[0]) and p[0]!=Map.BRIDGE: continue
		var pt=p[2]-Vector2(0,40 if p[0]==Map.BRIDGE else 14)
		if terrain.get(Map.cell(pt))==Map.STREAM: continue
		var cell=Vector2i((pt/64.).floor())
		roads.add_point(j,pt)
		for x in range(-1,2):
			for y in range(-1,2):
				for n in bins.get(cell+Vector2i(x,y),[]):
					var other=roads.get_point_position(n)
					if pt.distance_to(other)<=64. and Map.dry(terrain,pt,other): roads.connect_points(j,n)
		if not bins.has(cell): bins[cell]=[]
		bins[cell].append(j)
	var addresses=[]
	for door in doors:
		var near=roads.get_closest_point(door)
		if near>=0 and roads.get_point_position(near).distance_to(door)<=98. and Map.dry(terrain,door,roads.get_point_position(near)): addresses.append(near)
	var groups={}
	var counts={}
	for root in addresses:
		if not groups.has(root):
			var queue=[root]
			groups[root]=root
			while queue:
				var id=queue.pop_back()
				for other in roads.get_point_connections(id):
					if not groups.has(other):
						queue.append(other)
						groups[other]=root
		var label=groups[root]
		counts[label]=counts.get(label,0)+1
	var connected=0
	for amount in counts.values():
		if amount>1: connected+=amount
	var points=[mini(35,connected*7),mini(25,gardens.size()*5),mini(25,levels*5),mini(15,doors.size()*3)]
	var score=points.reduce(func(a,b):return a+b,0)
	var bonus=score/5*3 if map.sides[z]==Map.MAX_SIDE else 0
	return {"homes":homes,"doors":doors.size(),"connected":connected,"points":points,"score":score,"bonus":bonus}

func purchase(g,z):
	if g.visiting or z!=g.layout.zone or g.layout.sides[z]!=Map.FREE_SIDE: return "请先免费扩地至 9 倍"
	if g.coins<PRICE: return "还差 %d 金币"%(PRICE-g.coins)
	g.layout.sides[z]+=1
	g.coins-=PRICE
	investment+=PRICE
	ledger(g.day)[4]+=PRICE
	g.town.log_entry(g.day,Map.REGIONS[z]+"购地 −%d"%PRICE)
	return ""
