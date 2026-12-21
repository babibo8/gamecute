extends RefCounted
# Transport only ordinary JSON. Nothing on the wire becomes an engine object
# or a file path. Conversion of vector and integer-keyed fields is explicit.
const Card=preload("res://game/postcard.gd")

static func plain(x):
	if x is Vector2: return [x.x,x.y]
	if x is Vector3: return [x.x,x.y,x.z]
	if x is Array: return x.map(plain)
	if x is Dictionary:
		var data={}
		for k in x: data[str(k)]=plain(x[k])
		return data
	return x

static func encode(cfg):
	var data={"format":1}
	for s in cfg.get_sections():
		data[s]={}
		for key in cfg.get_section_keys(s): data[s][key]=plain(cfg.get_value(s,key))
	return data

static func restore_numbers(x,depth=0):
	if depth>12: return null
	if x is float and is_finite(x) and absf(x)<9e15 and x==floor(x): return int(x)
	if x is Array:
		for j in x.size(): x[j]=restore_numbers(x[j],depth+1)
	if x is Dictionary:
		for key in x: x[key]=restore_numbers(x[key],depth+1)
	return x

static func decode(raw):
	if not raw is Dictionary or raw.get("format")!=1: return null
	var d=restore_numbers(raw.duplicate(true))
	for section in ["home","planet","town","world","travellers","friendship","rooms","lights","needs","routine","payroll","leases"]:
		if not d.get(section) is Dictionary: return null
	var h=d.home
	if not Card.whole(h.get("floors"),1,3) or not Card.whole(h.get("day"),1,1000000) or not Card.whole(h.get("coins"),0,1e12): return null
	var floors=[]
	for i in h.floors: floors.append([d.lights.get(str(i)),d.rooms.get(str(i))])
	var plots=[]
	if not d.world.get("plots") is Array: return null
	for row in d.world.plots:
		if not row is Array or row.size() not in [3,4] or not row[2] is Array or row[2].size()!=2: return null
		plots.append([row[0],row[1],row[2][0],row[2][1]]+row.slice(3))
	var cfg=Card.validate({"name":d.planet.get("name"),"rank":1,"hour":h.get("hour"),"tenants":h.get("tenants"),
		"themes":h.get("themes"),"level":d.town.get("level"),"position":d.town.get("position"),
		"decor":d.town.get("decor"),"location":d.travellers.get("location"),"floors":floors,"plots":plots,"grades":d.world.get("grades",[]),"sides":d.world.get("sides",[1,1,1])},true)
	if not cfg: return null
	if h.get("compact") is bool: cfg.set_value("home","compact",h.compact)
	for key in ["day","coins","economy","muted"]:
		if h.has(key): cfg.set_value("home",key,h[key])
	cfg.set_value("world","zone",d.world.get("zone",0))
	cfg.set_value("world","milled_day",d.world.get("milled_day",0))
	for section in ["needs","routine"]:
		for i in h.tenants:
			var v=d[section].get(str(i))
			if not v is Array or v.size()!=3 or not v.all(func(x):return Card.number(x,-1e6,1e6)): return null
			if section=="routine" and not Card.whole(v[1],0,6): return null
			cfg.set_value(section,str(i),Vector3(v[0],v[1],v[2]))
	for key in Card.Town.KEYS:
		var items=d.town.get(key)
		if not items is Array or items.size()!=3: return null
		for item in items:
			if key=="ready":
				if not item is bool: return null
			elif not Card.number(item,-1,1e12): return null
	if not d.town.get("ledger") is Array: return null
	for section in ["daybook","chapters","community","living","circle","journey","city","transit","railway","beacon","lettings","ecology","estate","village","careers","commerce","household","using","journal","habits","payroll","town","leases","travellers","friendship","planet","automatic"]:
		var data=d.get(section,{})
		if not data is Dictionary: return null
		for key in data:
			var v=data[key]
			if (section=="payroll" and key=="days") or (section=="friendship" and key=="pairs"):
				if not v is Dictionary: return null
				var table={}
				for idx in v:
					if idx.is_valid_int(): table[int(idx)]=v[idx]
				v=table
			elif section=="payroll" and key in ["hours","prep"]:
				if not v is Array: return null
				v=v.map(func(n):return float(n) if n is int or n is float else 0.)
			cfg.set_value(section,key,v)
	return cfg
