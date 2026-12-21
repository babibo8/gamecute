extends RefCounted

const People=preload("res://game/travellers.gd")

# A building owns its rooms, even if earlier plots are removed or reordered.
# Each row holds decor, resident, daily rent, term, remaining days and next charge.
const Lease=preload("res://game/leases.gd")
const Plan=preload("res://game/interior.gd")
const KIND=26
const COST=[0,320,480]
const STYLE=0
const TENANT=1
const RATE=2
const TERM=3
const LEFT=4
const NEXT=5

# Optional furniture travels with the unit, including checkout and renewal.
# Store millimetres in JSON so a cloud round trip preserves grid alignment.
static func furniture(row):
	if not row.back() is Array: return Plan.DEFAULTS[row[STYLE]].duplicate()
	return row.back().map(func(p): return null if p==null else Vector2(p[0],p[1])*.001)

static func furnish(row,spots):
	if not Plan.valid(spots): return false
	var layout=spots.map(func(p): return null if p==null else [roundi(p.x*1000.),roundi(p.y*1000.)])
	if row.size()==6: row.append(layout)
	else: row[6]=layout
	return true

static func display(row):
	return row.slice(0,2)+row.slice(6)

static func empty(style):
	return [style,-1,0,0,0,0]

# The original three residents keep their animated home. The main plot's
# optional fourth field holds the new wings, never a second copy of them.
const PAGE=3

static func residential(plot):
	return plot[0]==KIND or (plot[0]==0 and plot.size()==4 and plot[3] is Array)

static func add_wing(plot,preview=false):
	if plot.size()==3: plot.append([])
	for i in PAGE:
		var room=empty((i+plot[1])%PAGE)
		plot[3].append(display(room) if preview else room)

static func valid(units,seen,preview=false):
	if not units is Array or units.is_empty() or units.size()>9: return false
	for i in units.size():
		var row=units[i]
		var width=2 if preview else 6
		if not row is Array or row.size() not in [width,width+1]: return false
		if not row.slice(0,width).all(func(n): return n is int): return false
		if row.size()>width:
			var layout=row[width]
			if not layout is Array or layout.size()!=Plan.HOME.size(): return false
			for p in layout:
				if p==null: continue
				if not p is Array or p.size()!=2 or not p.all(func(v): return v is int and absi(v)<=7000): return false
			if not Plan.valid(furniture(row)): return false
		if row[STYLE]<0 or row[STYLE]>2: return false
		if row[TENANT]==-1:
			if not preview and row.slice(0,6)!=empty(row[STYLE]): return false
			continue
		if row[TENANT]<0 or row[TENANT]>=People.COUNT or seen.has(row[TENANT]): return false
		seen[row[TENANT]]=true
		if preview: continue
		if not Lease.new().acceptable(i%PAGE,row[RATE],row[TERM],3): return false
		if row[LEFT]<0 or row[LEFT]>row[TERM] or row[NEXT]<1 or row[NEXT]>1000001: return false
	return true

static func available(plots):
	var pool=range(People.COUNT)
	for plot in plots:
		if residential(plot):
			for room in plot[3]: pool.erase(room[TENANT])
	return pool

static func sign(plots,room,level,who,price,days,bond,day,hour):
	if room[LEFT]>0 or who<0 or who>=People.COUNT: return false
	if room[TENANT]!=who and (room[TENANT]!=-1 or who not in available(plots)): return false
	var lease=Lease.new()
	if not lease.acceptable(level%PAGE,price,days,bond): return false
	room.assign([room[STYLE],who,price,days,days,lease.next_day(day,hour)]+room.slice(6))
	return true

# A preview never changes the next collection date. Saves and repeated
# calls to dawn on the same date cannot trigger a second payment.
static func rent(plots,day=-1,bank=null):
	var amount=0
	for plot in plots:
		if not residential(plot): continue
		for row in plot[3]:
			if row[LEFT]<=0: continue
			if day>=0:
				if row[NEXT]>day: continue
				if bank: amount+=bank.pay_rent(row[TENANT],row[RATE],day)
				row[NEXT]=day+1
				row[LEFT]-=1
			if not bank: amount+=row[RATE]
			elif day<0: amount+=row[RATE]-bank.rent_quote(row[TENANT],row[RATE])[2]
	return amount

static func occupied(units):
	return units.any(func(row): return row[TENANT]>=0)

static func due(units):
	return units.any(func(row): return row[TENANT]>=0 and row[LEFT]==0)

# A purchased chair can occupy a spare footprint, never displace furniture.
static func install_chair(row):
	var spots=furniture(row)
	if spots[Plan.CHAIR]!=null: return true
	for depth in [.18,.42,.76,-.21,-.65,-1.25]:
		for step in 96:
			var point=Vector2(-5.95+.1*step,depth)
			if Plan.problem(spots,Plan.CHAIR,point)!="": continue
			spots[Plan.CHAIR]=point
			return furnish(row,spots)
	return false
