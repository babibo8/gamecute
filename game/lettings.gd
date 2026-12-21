extends RefCounted

const Flats=preload("res://game/apartments.gd")
const People=Flats.People
const Trait=preload("res://game/temperament.gd")
const LIFE=3*1440
const LIMIT=4
var notices=[]
var last_minute=-1
var story=-1

static func now(g):
	return (g.day-1)*1440+floori(g.hour*60.+.00001)

# Reference the unit itself while playing. Positions and plot indices can change
# on a move or undo. Only serialize indices against the matching plot snapshot.
func find_room(row):
	for ad in notices:
		if is_same(ad.unit,row): return ad
	return {}

func take_down(row):
	var ad=find_room(row)
	if ad: notices.erase(ad)

func publish(g,j,level,rent,term,region):
	if g.visiting or j<0 or j>=g.layout.plots.size(): return false
	var plot=g.layout.plots[j]
	if not Flats.residential(plot) or level<0 or level>=plot[3].size(): return false
	var row=plot[3][level]
	var delta=rent-Flats.Lease.BASE[level%3]
	if row[1]>=0 or term not in Flats.Lease.TERMS or delta%5 or delta< -30 or delta>60 or region not in [-1,0,1,2]: return false
	take_down(row)
	notices.append({"unit":row,"rent":rent,"term":term,"region":region,"posted":now(g),"next":now(g)+10,"ids":[],"declined":[]})
	return true

static func budget(g,who,level,term):
	var t=Trait.KIND[who]
	var cap=g.leases.limit(level%3,term,g.friends.affection[who])
	return maxi(Flats.Lease.BASE[level%3],cap-5*((who+1)%3 if term!=Trait.TERM[t] else 0))

func best(g,ad,level,z,available,minute):
	var selected=-1
	var high=-INF
	for who in available:
		if who in ad.ids or who in ad.declined: continue
		if ad.region>=0 and People.HOME[who]!=ad.region: continue
		if g.town.money.busy(who) or who in g.commute.trips or g.town.money.village.trip_member(who): continue
		var t=Trait.KIND[who]
		var max_pay=budget(g,who,level,ad.term)
		if ad.rent>max_pay+10: continue
		var score=posmod(who*17+ad.posted+minute,13)+mini(6,g.friends.affection[who])
		if g.friends.location[who]==z: score+=9
		if Trait.DECOR[t]==ad.unit[0]: score+=8
		if Trait.TERM[t]==ad.term: score+=7
		if ad.rent>max_pay: score-=9
		if t==Trait.SHY and level>0: score+=5
		if score>high:
			high=score
			selected=who
	return selected

func reject(ad,who,g):
	if not ad or who not in ad.ids: return
	ad.ids.erase(who)
	ad.declined.append(who)
	ad.next=now(g)+10

func signed(row,who):
	take_down(row)
	for ad in notices: ad.ids.erase(who)

func locate(g,row):
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if not Flats.residential(plot): continue
		for i in plot[3].size():
			if is_same(row,plot[3][i]): return [j,i]
	return []

func step(g):
	if not notices or g.visiting: return 0
	var count=0
	var minute=now(g)
	if minute==last_minute: return 0
	last_minute=minute
	var pool=Flats.available(g.layout.plots)
	for r in g.social.stories:
		if r[6]>=0: pool.erase(g.social.mate(r[6]))
	for ad in notices.duplicate():
		var at=locate(g,ad.unit)
		if not at or ad.unit[1]>=0 or minute-ad.posted>=LIFE:
			notices.erase(ad)
			continue
		ad.ids=ad.ids.filter(func(w):return w in pool)
		while ad.next<=minute and ad.ids.size()<LIMIT:
			var who=best(g,ad,at[1],g.layout.plots[at[0]][1],pool,ad.next)
			ad.next+=30
			if who<0:
				ad.next=minute+30
				break
			ad.ids.append(who)
			count+=1
	return count

func write(g,cfg):
	var records=[]
	for ad in notices:
		var at=locate(g,ad.unit)
		if at and ad.unit[1]<0:
			records.append(at+[ad.rent,ad.term,ad.region,ad.posted,ad.next,ad.ids,ad.declined])
	cfg.set_value("lettings","notices",records.duplicate(true))
	cfg.set_value("lettings","story",story)

func restore(g,cfg):
	notices.clear()
	last_minute=-1
	story=g.tenants if cfg.get_value("lettings","story",-1)==g.tenants and g.tenants<g.floors else -1
	var rows=cfg.get_value("lettings","notices",[])
	if not rows is Array: return
	for row in rows:
		if not row is Array or row.size()!=9 or not row.slice(0,7).all(func(n):return n is int): continue
		if row[5]<0 or row[5]>now(g) or now(g)-row[5]>=LIFE or row[6]<row[5] or row[6]>now(g)+30: continue
		if not row[7] is Array or not row[8] is Array or row[7].size()>LIMIT or row[8].size()>People.COUNT: continue
		if not (row[7]+row[8]).all(func(w):return w is int and w>=0 and w<People.COUNT): continue
		if not publish(g,row[0],row[1],row[2],row[3],row[4]): continue
		var ad=notices.back()
		ad.posted=row[5]
		ad.next=row[6]
		for w in row[8]:
			if w not in ad.declined: ad.declined.append(w)
		for w in row[7]:
			if w not in ad.declined and w not in ad.ids: ad.ids.append(w)
	step(g)
