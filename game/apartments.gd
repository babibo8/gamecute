extends RefCounted

# A building owns its rooms, even if earlier plots are removed or reordered.
# Each row holds decor, resident, daily rent, term, remaining days and next charge.
const Lease=preload("res://game/leases.gd")
const KIND=26
const COST=[0,450,800]
const STYLE=0
const TENANT=1
const RATE=2
const TERM=3
const LEFT=4
const NEXT=5

static func empty(style):
	return [style,-1,0,0,0,0]

static func valid(units,seen,preview=false):
	if not units is Array or units.size() not in [1,2,3]: return false
	for i in units.size():
		var row=units[i]
		if not row is Array or row.size()!=(2 if preview else 6) or not row.all(func(n): return n is int): return false
		if row[STYLE]<0 or row[STYLE]>2: return false
		if row[TENANT]==-1:
			if not preview and row!=empty(row[STYLE]): return false
			continue
		if row[TENANT]<0 or row[TENANT]>8 or seen.has(row[TENANT]): return false
		seen[row[TENANT]]=true
		if preview: continue
		if not Lease.new().acceptable(i,row[RATE],row[TERM],3): return false
		if row[LEFT]<0 or row[LEFT]>row[TERM] or row[NEXT]<1 or row[NEXT]>1000001: return false
	return true

static func available(plots):
	var pool=range(9)
	for plot in plots:
		if plot[0]==KIND:
			for room in plot[3]: pool.erase(room[TENANT])
	return pool

static func sign(plots,room,level,who,price,days,bond,day,hour):
	if room[LEFT]>0 or who<0 or who>=9: return false
	if room[TENANT]!=who and (room[TENANT]!=-1 or who not in available(plots)): return false
	var lease=Lease.new()
	if not lease.acceptable(level,price,days,bond): return false
	room.assign([room[STYLE],who,price,days,days,lease.next_day(day,hour)])
	return true

# A preview never changes the next collection date. Saves and repeated
# calls to dawn on the same date cannot trigger a second payment.
static func rent(plots,day=-1):
	var amount=0
	for plot in plots:
		if plot[0]!=KIND: continue
		for row in plot[3]:
			if row[LEFT]<=0: continue
			if day>=0:
				if row[NEXT]>day: continue
				row[NEXT]=day+1
				row[LEFT]-=1
			amount+=row[RATE]
	return amount

static func occupied(units):
	return units.any(func(row): return row[TENANT]>=0)

static func due(units):
	return units.any(func(row): return row[TENANT]>=0 and row[LEFT]==0)
