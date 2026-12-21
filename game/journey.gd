extends RefCounted

const People=preload("res://game/travellers.gd")
const City=preload("res://game/city.gd")
const GIFTS=["草莓果酱罐","鲸鲨水晶球","旋转木马八音盒"]
const PRICES=[8,10,12]
const KEYS=["plans","rides","shelves","cards"]
const LIMIT=36
const PHOTO=78
const SHOP=100
# Queue [departure minute, destination, host, companion]. No cash is reserved.
var plans=[[],[],[]]
# [host, companion, destination, entry mask, pose, shopping mask].
# -1 means the relevant activity hasn't happened yet.
var rides=[[],[],[]]
var shelves=People.filled(0)
# Most recent first. [day, departure, destination, host, companion, pose, shopping mask, read]
var cards=[]

func unread():
	return cards.filter(func(row):return not row[7]).size()

func active():
	for i in 3:
		if plans[i] or rides[i]: return i
	return -1

func waiting(who):
	for q in plans:
		if q and who in q.slice(2): return true
	return false

func release(g,i):
	var q=plans[i]
	if not q: return
	for who in q.slice(2): g.town.money.village.touring.erase(who)
	plans[i]=[]

func affordable(g,i,who):
	var rail=g.trains
	var z=rail.ends(i)[1]
	return rail.bought[who]!=g.day and g.town.money.balance(who)>=rail.FARES[rail.lines[i].fare]+City.PRICES[g.city.tariff[z]]

func current(g,i):
	var q=plans[i]
	var rail=g.trains
	if not q or not rail.enabled(g) or not rail.installed(g) or rail.trips[i]: return false
	if rail.ends(i)[1]!=q[1] or not g.city.active(g,q[1]): return false
	if not rail.lines[i].level or q[0]/60 not in rail.HOURS.slice(0,rail.lines[i].frequency): return false
	for who in q.slice(2):
		if not affordable(g,i,who) or g.town.money.home_region(g,who)!=rail.ends(i)[0]: return false
	return true

func cancel_changed(g):
	for i in 3:
		if plans[i] and not current(g,i): release(g,i)

func invite(g,i,due):
	var rail=g.trains
	var z=rail.ends(i)[1]
	var src=rail.ends(i)[0]
	if not g.city.active(g,z) or rail.trips[i] or not rail.lines[i].level: return false
	var pool=[]
	var free=0
	for n in People.COUNT:
		var who=(g.day+int(due/60)+i+n)%People.COUNT
		if g.town.money.home_region(g,who)!=src or not rail.available(g,who): continue
		free+=1
		if not affordable(g,i,who): continue
		var route=g.city.choice(g,who,src,due/60)
		if route in [-1,i]: pool.append(who)
	if free<3 or pool.size()<2: return false
	var best=-1
	var pair=[]
	for a in pool:
		for b in pool:
			if a==b: continue
			var score=mini(g.ties.level(a,b),5)*3+int(g.ties.couple(a,b))*5
			score+=int(g.city.likes(a,z))*3+int(g.city.likes(b,z))
			if score>best:
				best=score
				pair=[a,b]
	plans[i]=[due,z]+pair
	g.town.money.village.touring.append_array(pair)
	var note=People.NAMES[pair[0]]+"约"+People.NAMES[pair[1]]+"去"+City.TITLE[z]
	rail.record(g,i,note)
	g.town.log_entry(g.day,note)
	return true

func prepare(g,now):
	var rail=g.trains
	cancel_changed(g)
	if not rail.enabled(g) or not rail.built or not g.city.level.max() or not rail.installed(g): return false
	var changed=false
	for i in 3:
		if plans[i] or rail.trips[i]: continue
		for hour in rail.HOURS.slice(0,rail.lines[i].frequency):
			if now>=hour*60-40 and now<hour*60 and invite(g,i,hour*60): changed=true
	return changed

func board(g,i,ids):
	var z=g.trains.ends(i)[1]
	if ids.size()<2 or not g.city.active(g,z): return
	if not affordable(g,i,ids[0]) or not affordable(g,i,ids[1]): return
	rides[i]=[ids[0],ids[1],z,0,-1,-1]

func entered(who,z):
	for r in rides:
		if not r or r[2]!=z: continue
		for j in 2:
			if who==r[j]: r[3]|=1<<j

func progress(g,i,trip,age):
	var r=rides[i]
	if not r or age<60: return false
	if r[3]!=3:
		rides[i]=[]
		return true
	var z=r[2]
	var changed=false
	if age>=PHOTO and r[4]<0:
		r[4]=(g.day+r[0]+r[1]+trip.start/60)%3
		g.trains.record(g,i,People.NAMES[r[0]]+"和"+People.NAMES[r[1]]+"拍了合影")
		changed=true
	if age>=SHOP and r[5]<0:
		r[5]=0
		if g.city.active(g,z):
			var bank=g.town.money
			for j in 2:
				var who=r[j]
				if (shelves[who]&(1<<z)) or bank.balance(who)<PRICES[z]: continue
				bank.spent[who]+=PRICES[z]
				bank.record(g.day,who,GIFTS[z],-PRICES[z])
				g.coins+=PRICES[z]
				g.city.post(g,z,[0,0,0,0,PRICES[z],0,0,0])
				g.trains.record(g,i,People.NAMES[who]+"买了"+GIFTS[z]+"  "+str(PRICES[z])+" 金币")
				r[5]|=1<<j
		changed=true
	if age>=180:
		g.estate.remember(g,r[0],r[1],"去"+City.TITLE[z]+"拍了合影")
		for j in 2:
			if r[5]&(1<<j):
				shelves[r[j]]|=1<<z
				g.household.note({"data":g.household.state(r[j])},g,"把"+GIFTS[z]+"摆上收藏架")
		cards.push_front([g.day,trip.start,z,r[0],r[1],r[4],r[5],false])
		if cards.size()>LIMIT: cards.pop_back()
		g.social.post(g,g.social.TRIP,r[0],r[1],z,r[4])
		g.social.wishes(g)
		var msg=People.NAMES[r[0]]+"和"+People.NAMES[r[1]]+"寄来了旅行明信片"
		g.town.log_entry(g.day,msg)
		if g.ui: g.ui.notify(msg)
		rides[i]=[]
		changed=true
	return changed

func write(g,cfg):
	cancel_changed(g)
	if not cards and active()<0: return
	for k in KEYS: cfg.set_value("journey",k,get(k).duplicate(true))

func ints(a,n):
	return a is Array and a.size()==n and a.all(func(v):return v is int)

func valid(g):
	if not g.trains.unlocked(g) or not ints(shelves,People.COUNT) or shelves.min()<0 or shelves.max()>7: return false
	if not cards is Array or cards.size()>LIMIT or not plans is Array or plans.size()!=3 or not rides is Array or rides.size()!=3: return false
	for c in cards:
		if not c is Array or c.size()!=8 or not ints(c.slice(0,7),7) or not c[7] is bool: return false
		if c[0]<1 or c[0]>g.day or c[1]<360 or c[1]>=1260 or c[2] not in range(3): return false
		if c[3] not in range(People.COUNT) or c[4] not in range(People.COUNT) or c[3]==c[4] or c[5] not in range(3) or c[6] not in range(4): return false
		for j in 2:
			if (c[6]&(1<<j)) and not (shelves[c[3+j]]&(1<<c[2])): return false
	var seen=[]
	var now=floori(g.hour*60.)
	for i in 3:
		var q=plans[i]
		var r=rides[i]
		if not q is Array or not r is Array: return false
		if q:
			if not ints(q,4) or q[0]%60 or now<q[0]-40 or now>=q[0] or q[1] not in range(3): return false
			for who in q.slice(2):
				if who not in range(People.COUNT) or who in seen or g.town.money.busy(who) or g.commute.trips.has(who): return false
				seen.append(who)
			if not current(g,i): return false
		if r:
			var t=g.trains.trips[i]
			if not ints(r,6) or not t or r.slice(0,2)!=t.riders.slice(0,2) or r[2]!=t.to: return false
			var age=now-t.start
			if r[3]!=(3 if t.arrived else 0): return false
			if (r[4] not in range(3) if age>=PHOTO else r[4]!=-1): return false
			if (r[5] not in range(4) if age>=SHOP else r[5]!=-1): return false
	return true

func restore(g,cfg):
	if not cfg.has_section("journey"): return
	var copy=get_script().new()
	for k in KEYS: copy.set(k,cfg.get_value("journey",k,null))
	if not copy.valid(g): return
	for k in KEYS: set(k,copy.get(k))
	for q in plans:
		if q: g.town.money.village.touring.append_array(q.slice(2))
