extends RefCounted

const Stay=preload("res://game/hotel_day.gd")
const Holiday=preload("res://game/holiday.gd")
const DISH=["莓果松饼","星贝浓汤","云朵慕斯"]
const BATH=["清泉浴","柚香木汤","月光晶浴"]
const COST=[3,6,5,0,4,7]
const DEFAULT=[10,16,13,0,12,18]
const CUT=[0,35,53,70,88]
const DECOR=["莓果灯","珊瑚缸","月光灯","小茶几","软椅","书架","落地灯","矮柜","风景画"]
const INTERIOR=[0,0,0,100,[]] # bedding, bed offsets, scale, placed objects

static func rating(h):
	var comfort=0
	for room in h.get("interiors",{}).values():
		comfort+=mini(10,room[4].size()*3+int(room[0]>0)*2)
	return [roundi(h.rep*.35),h.level*5,mini(20,comfort),mini(15,h.get("stays",0)*3),mini(15,h.get("served",0))]

static func score(h):
	var sum=0
	for n in rating(h): sum+=n
	return sum

static func stars(h):
	var n=score(h)
	var grade=1
	while grade<5 and n>=CUT[grade]: grade+=1
	return grade

static func room_data(h,key):
	return h.get("interiors",{}).get(str(key),INTERIOR)

static func valid_room(d):
	if not d is Array or d.size()!=5: return false
	for i in 4:
		if not d[i] is int or d[i]<[0,-250,-115,65][i] or d[i]>[2,250,20,100][i]: return false
	if not d[4] is Array or d[4].size()>10: return false
	for o in d[4]:
		if not o is Array or o.size()!=5: return false
		for i in 5:
			if not o[i] is int or o[i]<[0,0,90,80,0][i] or o[i]>[8,1440,712,340,1][i]: return false
	return true

static func valid(h,capacity,seen):
	for key in ["served","stays","trip_day"]:
		if not h.get(key,0) is int or h.get(key,0)<0 or h.get(key,0)>100000000: return false
	if not h.get("interiors",{}) is Dictionary: return false
	for key in h.get("interiors",{}):
		if not key is String or not key.is_valid_int() or not valid_room(h.interiors[key]): return false
		var n=int(key)
		var order=(floori(n/100.)-2)*3+n%100-1
		if order<0 or order>=capacity or str(Stay.number(order))!=key: return false
	for key in ["menu","bath"]:
		var n=h.get(key,0)
		if not n is int or n<0 or n>(7 if key=="menu" else (2 if h.level>=2 else 0)): return false
	var prices=h.get("prices",DEFAULT)
	if not prices is Array or prices.size()!=6: return false
	for j in 6:
		if not prices[j] is int or (prices[j]!=0 if j==3 else prices[j]<=COST[j] or prices[j]>30): return false
	if not h.get("extras",[]) is Array or h.get("extras",[]).size()>7: return false
	for row in h.get("extras",[]):
		if not row is Array or row.size()!=7 or not row.all(func(n):return n is int and n>=0 and n<=100000000): return false
	if h.has("trip"):
		var t=h.trip
		if not t is Array or t.size()!=3 or not t[2] is int or t[2]<480 or t[2]>1200 or t[0]==t[1]: return false
		for i in 2:
			if t[i] not in h.pals or seen.has(t[i]): return false
			seen[t[i]]=true
	for a in h.guests:
		var orders=a.get("orders",{})
		if not orders is Dictionary: return false
		for slot in orders:
			var o=orders[slot]
			if slot not in ["0","1","2","3"] or not o is Array or o.size()!=2: return false
			if not o[0] is int or not o[1] is int or o[1]<0 or o[1]>30: return false
			if o==[-1,0]: continue
			if o[0] not in ([4,5] if slot=="3" else [0,1,2]) or o[1]<=COST[o[0]]: return false
	return true

# Keep the original five-column booking ledger compatible with v0.22.
static func totals(h,day,create=false):
	var row=[day,0,0,0,0,0,0] # day, food, baths, materials, furnishings, dishes, spa visits
	for saved in h.get("extras",[]):
		if saved[0]==day: return saved
	if create:
		if not h.has("extras"): h.extras=[]
		h.extras.push_front(row)
		if h.extras.size()>7: h.extras.pop_back()
	return row

static func furniture_cost(h,key,d):
	var old=room_data(h,key)
	var available=old[4].map(func(o):return o[0])
	var amount=20 if d[0] and d[0]!=old[0] else 0
	for obj in d[4]:
		if obj[0] in available: available.erase(obj[0])
		else: amount+=12
	return amount

static func decorate(g,h,key,d):
	if not valid_room(d): return "布置位置无效"
	var price=furniture_cost(h,key,d)
	if price>g.coins: return "还差 %d 金币，可以减少几件摆设"%[price-g.coins]
	if not h.has("interiors"): h.interiors={}
	h.interiors[str(key)]=d.duplicate(true)
	if price:
		g.coins-=price
		totals(h,g.day,true)[4]+=price
		g.estate.hotel_entry(g.day,0,price)
		g.town.log_entry(g.day,"%d 室装修 −%d"%[key,price])
	return ""

# First eligible visit locks the guest's choice. A declined upgrade means
# the included meal or spring, even if the owner later changes the price.
static func slot_for(a,day,hour,venue):
	if venue==Stay.SPRING: return "3"
	if venue!=Stay.DINING: return ""
	if day>a.day: return "2"
	if hour>=18.: return "1"
	return "0" if hour>=12. else ""

static func sell(h,a,slot,day):
	if slot=="" or a.get("orders",{}).has(slot): return
	var spa=slot=="3"
	if (spa and not h.get("bath",0)) or (not spa and not h.get("menu",0)): return
	if not a.has("orders"): a.orders={}
	a.orders[slot]=[-1,0]
	var prices=h.get("prices",DEFAULT)
	var pick=-1
	var preference=(a.who+a.zone+int(slot))%3
	var budget=12+(a.who*7+a.room+day)%10+int(a.kind==3)*5+stars(h)
	if spa:
		var upgrade=3+h.bath
		if prices[upgrade]<=budget: pick=upgrade
	else:
		for j in 3:
			var k=(preference+j)%3
			if (h.menu & (1<<k)) and prices[k]<=budget+int(k==a.zone)*3:
				pick=k
				break
	if pick<0: return
	var cost=COST[pick]-int(not spa and h.staff[2]>=0)
	a.orders[slot]=[pick,prices[pick]]
	var r=totals(h,day,true)
	r[2 if spa else 1]+=prices[pick]
	r[3]+=cost
	r[6 if spa else 5]+=1
	h.served=h.get("served",0)+1

static func travel(g,h,z):
	if h.has("trip") or h.get("trip_day",0)==g.day: return "今天已经组织过旅行了"
	if g.hour<8. or g.hour>20.: return "请在 8 至 20 点之间出发"
	if h.pals.size()<2: return "请先邀请两位伙伴，至少需要两张空床"
	var v=g.town.money.village
	var pair=h.pals.slice(0,2)
	for who in pair:
		if who not in g.friends.locals(z) or g.town.money.busy(who) or v.unavailable(who,g.day) or v.contract_for(who)!="" or g.commute.trips.has(who) or g.town.money.departures.has(who) or g.town.money.returns.has(who):
			return "伙伴有安排，请换两位有空的精灵"
	h.trip=pair+[floori(g.hour*60.)]
	h.trip_day=g.day
	v.touring.append_array(pair)
	v.log_event(g,g.friends.NAMES[pair[0]]+"和"+g.friends.NAMES[pair[1]]+"出发旅行")
	return ""

static func trip_route(h,hour):
	var minutes=hour*60.-h.trip[2]
	if minutes<60.: return [Stay.TRAIL,"结伴漫游",minutes/60.]
	if minutes<120.: return [Stay.DINING,"分享点心",0.]
	return [Stay.SPRING,"一起泡汤",0.] if h.level>=2 else [Stay.TRAIL,"湖边合影",.72]

static func step(g,h,start):
	if h.has("trip") and g.hour*60.>=h.trip[2]+180:
		var v=g.town.money.village
		var pair=h.trip.slice(0,2)
		for who in pair: v.touring.erase(who)
		g.estate.remember(g,pair[0],pair[1],"结伴去酒店旅行")
		v.log_event(g,"旅行结束，伙伴相册里多了一张合影")
		h.erase("trip")
		g.town.receipts_changed=true
	if not h.guests or not (h.get("menu",0) or h.get("bath",0)): return false
	var before=totals(h,g.day)
	var sales=before[1]+before[2]
	var materials=before[3]
	# Even a full-hour advance crosses every minute at which a group
	# might finish check-in. Always use the same clock as the itinerary.
	for minute in range(floori(start*60.)+1,floori(g.hour*60.)+1):
		var at=minute/60.
		for a in h.guests:
			if a.get("hosted",false): continue
			var route=Stay.sample(a,g.day,at,h.level)
			# Dinner is served outdoors during a festival. No spa visits then.
			if route[0]==Stay.SPRING and Holiday.open(h,g.day,at): continue
			sell(h,a,slot_for(a,g.day,at,route[0]),g.day)
	var after=totals(h,g.day)
	var income=after[1]+after[2]-sales
	if not income: return false
	var cost=after[3]-materials
	g.coins+=income-cost
	g.estate.hotel_entry(g.day,income,cost)
	g.town.log_entry(g.day,"酒店服务 +%d · 材料 −%d"%[income,cost])
	g.town.receipts_changed=true
	return true
