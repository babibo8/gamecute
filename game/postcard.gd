extends RefCounted

const People=preload("res://game/travellers.gd")

# Display data only. Never deserialize engine objects or load a save supplied
# by a visitor. The resulting ConfigFile lives in memory for one visit.
const Map=preload("res://game/layout.gd")
const Plan=preload("res://game/interior.gd")
const Town=preload("res://game/town.gd")
const PREFIX="STAR1-"
const MAX_CODE=393216
const MAX_DATA=1048576

static func encode(g):
	var floors=[]
	for room in g.rooms:
		var furniture=[]
		for spot in room.plan.spots:
			furniture.append(null if spot==null else [spot.x,spot.y])
		floors.append([room.lit,furniture])
	var plots=[]
	for item in g.layout.plots:
		var extra=[] if item[0]==Map.FARM else item.slice(3)
		if Map.Hotel.built(item):
			extra=[{"level":item[3].level}]
			if item[3].get("skin",0): extra[0].skin=item[3].skin
		if Map.Flats.residential(item): extra=[item[3].map(func(r): return Map.Flats.display(r))]
		plots.append([item[0],item[1],item[2].x,item[2].y]+extra)
	return pack({"name":g.planet.name,"rank":g.planet.level(),"hour":g.hour,"tenants":g.tenants,
		"themes":g.themes,"level":g.town.level,"position":g.town.position,"decor":g.town.decor,
		"location":g.friends.location,"floors":floors,"plots":plots,"grades":g.layout.grades(),"sides":g.layout.sides})

static func pack(data):
	var raw=JSON.stringify(data,"",true,true).to_utf8_buffer()
	if raw.size()>MAX_DATA: return ""
	var text=Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP))
	if text.length()+PREFIX.length()+12>MAX_CODE: return ""
	return PREFIX+text.sha256_text().left(12)+text

static func decode(code):
	code=code.strip_edges()
	if not code.begins_with(PREFIX) or code.length()>MAX_CODE: return null
	var body=code.substr(PREFIX.length()+12)
	if body.is_empty() or code.substr(PREFIX.length(),12)!=body.sha256_text().left(12): return null
	var zipped=Marshalls.base64_to_raw(body)
	if zipped.is_empty(): return null
	var bytes=zipped.decompress_dynamic(MAX_DATA,FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return null
	var parsed=JSON.new()
	if parsed.parse(bytes.get_string_from_utf8())!=OK: return null
	return validate(parsed.data)

static func number(n,low,high):
	return (n is float or n is int) and n>=low and n<=high

static func whole(n,low,high):
	return number(n,low,high) and n==int(n)

static func validate(d,private_save=false):
	if not d is Dictionary: return null
	var label=d.get("name")
	if not label is String or label.strip_edges()=="" or label.length()>10: return null
	for i in label.length():
		if label.unicode_at(i)<32: return null
	if not whole(d.get("rank"),1,100) or not number(d.get("hour"),0,24): return null
	var floors=d.get("floors")
	if not floors is Array or floors.size()<1 or floors.size()>3: return null
	if not whole(d.get("tenants"),1,floors.size()): return null
	var cfg=ConfigFile.new()
	cfg.set_value("planet","name",label)
	cfg.set_value("postcard","rank",int(d.rank))
	cfg.set_value("home","tenants",int(d.tenants))
	cfg.set_value("home","floors",floors.size())
	cfg.set_value("home","hour",float(d.hour))
	for field in [["themes","home",3,0,2],["level","town",3,0,Town.MAX_LEVEL],
			["position","town",3,0,2],["decor","town",3,-1,2],["location","travellers",People.COUNT,0,2]]:
		var items=d.get(field[0])
		if not items is Array: return null
		if items.size()!=field[2] and not (field[0]=="location" and items.size()==People.LEGACY): return null
		var values=[]
		for item in items:
			if not whole(item,field[3],field[4]): return null
			values.append(int(item))
		cfg.set_value(field[1],field[0],values)
	for i in floors.size():
		var room=floors[i]
		if not room is Array or room.size()!=2 or not room[0] is bool: return null
		if not room[1] is Array or room[1].size()!=Plan.HOME.size(): return null
		var spots=[]
		for xy in room[1]:
			if xy==null: spots.append(null)
			else:
				if not xy is Array or xy.size()!=2 or not number(xy[0],-7,7) or not number(xy[1],-3,5): return null
				spots.append(Vector2(xy[0],xy[1]))
		if not Plan.valid(spots): return null
		cfg.set_value("rooms",str(i),spots)
		cfg.set_value("lights",str(i),room[0])
	var sizes=d.get("sides",[1,1,1])
	if not sizes is Array or sizes.size()!=3: return null
	var sides=[]
	for n in sizes:
		if not whole(n,1,Map.MAX_SIDE): return null
		sides.append(int(n))
	cfg.set_value("world","sides",sides)
	var plots=d.get("plots")
	if not plots is Array or plots.size()<4 or plots.size()>Map.LIMIT: return null
	var placed=[]
	for item in plots:
		if not item is Array or item.size() not in [4,5]: return null
		if not whole(item[0],0,Map.LABELS.size()-1) or not whole(item[1],0,2): return null
		var edge=Map.BASE*sides[int(item[1])]
		if not number(item[2],0,edge.x) or not number(item[3],0,edge.y): return null
		var plot=[int(item[0]),int(item[1]),Vector2(item[2],item[3])]
		if plot[0]==Map.APARTMENT or (placed.is_empty() and item.size()==5):
			if item.size()!=5 or not item[4] is Array or item[4].is_empty() or item[4].size()>9: return null
			var units=[]
			for row in item[4]:
				var width=6 if private_save else 2
				if not row is Array or row.size() not in [width,width+1]: return null
				var core=row.slice(0,width)
				if not core.all(func(v): return whole(v,-1,1000001)): return null
				var unit=core.map(func(v): return int(v))
				if row.size()>width:
					if not row[width] is Array or row[width].size()!=Plan.HOME.size(): return null
					var decor=[]
					for point in row[width]:
						if point==null: decor.append(null)
						elif point is Array and point.size()==2 and point.all(func(v): return whole(v,-7000,7000)):
							decor.append([int(point[0]),int(point[1])])
						else: return null
					unit.append(decor)
				units.append(unit)
			plot.append(units)
		elif plot[0]==Map.FARM:
			if private_save:
				if item.size()!=5 or not item[4] is Array or item[4].size()!=3: return null
				var beds=[]
				for bed in item[4]:
					if not bed is Array or bed.size()!=2 or not whole(bed[0],-1,2) or not number(bed[1],0,24000010): return null
					beds.append([int(bed[0]),float(bed[1])])
				plot.append(beds)
			elif item.size()!=4: return null
		elif item.size()==5:
			if plot[0]==0 and item[4] is Dictionary:
				if placed.size()<4: return null
				if private_save:
					if not Map.Hotel.valid(item[4],{}): return null
					plot.append(item[4])
				else:
					if not whole(item[4].get("level"),0,3): return null
					if not whole(item[4].get("skin",0),0,4): return null
					plot.append(Map.Hotel.preview(int(item[4].level)))
					if item[4].get("skin",0):
						plot[3].skin=int(item[4].skin)
						plot[3].styles=[plot[3].skin]
				placed.append(plot)
				continue
			if plot[0] in Map.STORES:
				if not whole(item[4],1,100000000): return null
			elif not whole(item[4],0,People.COUNT-1): return null
			plot.append(int(item[4]))
		placed.append(plot)
	var grades=d.get("grades",[])
	if not grades is Array or grades.size()>placed.size(): return null
	var seen={}
	var verified=[]
	for row in grades:
		if not row is Array or row.size()!=2 or not whole(row[0],0,placed.size()-1) or not whole(row[1],1,2): return null
		var index=int(row[0])
		if seen.has(index) or (index!=0 and placed[index][0]!=Map.APARTMENT): return null
		seen[index]=true
		verified.append([index,int(row[1])])
	cfg.set_value("world","grades",verified)
	cfg.set_value("world","plots",placed)
	var layout=Map.new()
	layout.plots=[]
	if private_save: cfg.erase_section("postcard")
	layout.restore(cfg)
	if layout.plots.is_empty(): return null
	return cfg

# A built-in postcard so a single player can try visiting immediately.
static func example():
	var layout=Map.new()
	layout.put(Map.LIFT,Vector2(1324,418))
	layout.zone=1
	layout.put(2,Vector2(698,366),2)
	layout.zone=2
	layout.put(3,Vector2(1080,454),3)
	var g={"layout":layout,"hour":19.5,"tenants":3,"themes":[0,1,2],"rooms":[],
		"planet":preload("res://game/planet.gd").new(),"town":Town.new(),
		"friends":preload("res://game/travellers.gd").new()}
	g.planet.name="松饼星"
	g.town.level=[2,1,1]
	g.town.decor=[0,1,2]
	g.town.position=[0,1,2]
	for preset in Plan.DEFAULTS: g.rooms.append({"lit":true,"plan":{"spots":preset}})
	g.planet.sync({"day":1,"floors":3,"tenants":3,"layout":layout,"town":g.town,
		"friends":g.friends,"ties":{"pairs":{}}},true)
	return encode(g)
