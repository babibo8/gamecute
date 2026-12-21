extends RefCounted

# The lift in each region doubles as a terminus. Tickets include the return.
const Map=preload("res://game/layout.gd")
const People=preload("res://game/travellers.gd")
const LINKS=[[0,1],[1,2],[2,0]]
const NAMES=["森海线","海天线","云林线"]
const HOURS=[9,14,19]
const FARES=[0,4,6,10]
const PAY=5
const ORIGIN=[0,0,2,2,1,1]
const KEYS=["lines","trips","bought","history","tickets","meals","built"]
# direction, departure minute, driver, passengers, delivery, arrival, activities
var lines=[]
var trips=[]
var bought=People.filled(0)
var history=[]
var tickets=0
var meals=0
var built=0

func _init():
	for i in 3:
		lines.append({"level":0,"reverse":false,"fare":2,"frequency":2,"freight":false,"extra":0,"last":0,"runs":0,"riders":0,"goods":0,"income":0,"wages":0,"materials":0})
		trips.append({})

func unlocked(g):
	return not g.visiting and g.railway.album>0

func installed(g):
	return g.layout.station(0)>=0 and g.layout.station(1)>=0 and g.layout.station(2)>=0

func enabled(g):
	return unlocked(g) and g.railway.ending!=0

func ends(i):
	return [LINKS[i][1],LINKS[i][0]] if lines[i].reverse else LINKS[i]

func record(g,i,text):
	history.push_front([g.day,floori(g.hour*60.),i,text])
	if history.size()>36: history.pop_back()

func cost(i):
	return [0 if not built else 120,160,260,0][lines[i].level]

func install(g):
	if installed(g): return true
	var site=g.layout.free_site(g.layout.zone,Vector2(1312,477))
	return site!=null and g.layout.put(Map.LIFT,site)

func construct(g,i):
	if not enabled(g) or i not in range(3): return "请先完成第二卷"
	var line=lines[i]
	if line.level>=3: return "已经满级了"
	var fee=cost(i)
	if g.coins<fee: return "还差 %d 金币"%(fee-g.coins)
	if not install(g): return "三地需要空地，请先在地图上安排电梯站"
	if not line.level: built+=1
	line.level+=1
	g.coins-=fee
	var msg=NAMES[i]+("开通" if line.level==1 else "升级")+"  −%d"%fee
	record(g,i,msg)
	g.town.log_entry(g.day,msg)
	g.save()
	return "已开通，每日自动发车，可调整班次" if line.level==1 else "车厢已扩建，可载 %d 位乘客"%(2*line.level)

func available(g,who):
	var bank=g.town.money
	var v=bank.village
	if bank.busy(who) or v.unavailable(who,g.day) or v.contract_for(who)!="": return false
	if g.commute.trips.has(who) or bank.departures.has(who) or bank.returns.has(who): return false
	if Map.Hotel.invited(g,who): return false
	var resident=g.household.tenants.get(who)
	return not resident or (not resident.busy and resident.goal!=g.household.NAP)

func passenger_line(who):
	for j in trips.size():
		var t=trips[j]
		if t and (who==t.driver or who in t.riders): return j
	return -1

func candidates(g,i):
	var bank=g.town.money
	var src=ends(i)[0]
	var price=FARES[lines[i].fare]
	var pool=[]
	for k in People.COUNT:
		var who=(g.day+int(g.hour)+i+k)%People.COUNT
		if bank.home_region(g,who)!=src or not available(g,who): continue
		pool.append(who)
	var riders=g.journey.plans[i].slice(2)
	var deferred=[]
	var z=ends(i)[1]
	if g.city.active(g,z):
		pool.sort_custom(func(a,b):return g.city.likes(a,z) and not g.city.likes(b,z))
	for who in pool:
		if riders.size()>=lines[i].level*2: break
		if bought[who]==g.day or bank.balance(who)<price: continue
		var choice=g.city.choice(g,who,src)
		if choice>=0 and choice!=i:
			deferred.append(who)
			continue
		if price>6 and choice<0 and (who+g.day+i)%3==0: continue
		riders.append(who)
		if riders.size()==lines[i].level*2: break
	var driver=-1
	for who in pool:
		if not bank.chapters.retired[who] and who not in riders and who not in deferred:
			driver=who
			break
	if driver<0 and riders and not g.journey.plans[i]:
		for who in range(riders.size()-1,-1,-1):
			if not bank.chapters.retired[riders[who]]:
				driver=riders.pop_at(who)
				break
	return [driver,riders]

func shops(g,z):
	var result=[]
	for plot in g.layout.plots:
		if plot[1]!=z: continue
		var job=Map.STORES.find(plot[0])
		if job<0: continue
		var store=g.town.outlet(plot)
		if store and store.level[job%3]: result.append([store,job%3])
	return result

# A waybill reserves no stock or cash. Recheck both ends on arrival, including
# stable branch IDs, since the player may move a building while in transit.
func waybill(g,i):
	if not lines[i].freight: return []
	var path=ends(i)
	var suppliers=shops(g,path[0])
	var best=[]
	var low=6
	for pair in shops(g,path[1]):
		var shop=pair[0]
		var k=pair[1]
		if shop.stock[k]>=low: continue
		var job=shop.menu(k)
		var n=mini(2*lines[i].level,6-shop.stock[k])
		var sender=-1
		for source in suppliers:
			var t=source[0]
			if t.menu(source[1])==job and t.stock[k]>6:
				sender=t.branch_id
				n=mini(n,t.stock[k]-6)
				break
		if sender<0 and ORIGIN[job]!=path[0]: continue
		low=shop.stock[k]
		best=[job,sender,shop.branch_id,n]
	return best

func find_shop(g,z,id,job):
	for pair in shops(g,z):
		if pair[0].branch_id==id and pair[0].menu(pair[1])==job: return pair[0]
	return null

func deliver(g,i,trip):
	if not trip.cargo: return
	var order=trip.cargo
	var job=order[0]
	var slot=job%3
	var receiver=find_shop(g,trip.to,order[2],job)
	var sender=find_shop(g,trip.origin,order[1],job) if order[1]>=0 else null
	if not receiver or (order[1]>=0 and not sender):
		record(g,i,"店址已变更，取消配送，未扣款")
		return
	var n=mini(order[3],6-receiver.stock[slot])
	if sender: n=mini(n,sender.stock[slot]-6)
	var rate=receiver.material(slot)
	if not sender: rate=maxi(1,roundi(rate*.75))
	var prepaid=sender.prepaid[slot] if sender else 0
	n=mini(n,prepaid+floori(float(g.coins)/rate))
	if n<=0:
		record(g,i,"货源、空位或金币不足，未进货")
		return
	var cost_paid=sender.consume(slot,n) if sender else rate*n
	receiver.stock[slot]+=n
	receiver.prepaid[slot]+=n
	receiver.team.record(slot,g.day,receiver.Payroll.COST,cost_paid)
	g.coins-=cost_paid
	lines[i].goods+=n
	lines[i].materials+=cost_paid
	var msg=receiver.title(slot)+"  "+("调拨" if sender else "产地进货")+" ×%d  −%d"%[n,cost_paid]
	record(g,i,msg)
	g.town.log_entry(g.day,msg)

func depart(g,i,manual=false):
	if not enabled(g) or i not in range(3) or not lines[i].level: return "请先开通线路"
	if not installed(g): return "换乘站已收起，请恢复车站"
	var line=lines[i]
	var minute=floori(g.hour*60.)
	if minute<360 or minute>=1260: return "营业时间 06:00 至 21:00"
	if trips[i]: return "这趟车还没回来"
	if manual and line.extra==g.day: return "今天已经加开过了"
	if not manual and (int(g.hour) not in HOURS or HOURS.find(int(g.hour))>=line.frequency): return "当前没有计划班次"
	if not manual and line.last>=g.day*1440+minute: return "本班已处理"
	if not manual: line.last=g.day*1440+minute
	g.journey.cancel_changed(g)
	var pool=candidates(g,i)
	g.journey.release(g,i)
	var driver=pool[0]
	var riders=pool[1]
	var order=waybill(g,i)
	var fare=FARES[line.fare]
	var income=riders.size()*fare
	var reason=""
	if driver<0: reason="始发站没有空闲列车员"
	elif not riders and not order: reason="暂无乘客或货单，可调低票价"
	elif g.coins+income<PAY: reason="支付列车员工资还差 %d 金币"%(PAY-income-g.coins)
	if reason:
		if not manual: record(g,i,reason+"，本班停开")
		return reason
	var path=ends(i)
	var bank=g.town.money
	trips[i]={"origin":path[0],"to":path[1],"start":minute,"driver":driver,"riders":riders,"cargo":order,"arrived":false,"visits":[]}
	g.journey.board(g,i,riders)
	if manual: line.extra=g.day
	for who in riders:
		bank.spent[who]+=fare
		bank.record(g.day,who,NAMES[i]+"往返票",-fare)
		bought[who]=g.day
	bank.earned[driver]+=PAY
	bank.record(g.day,driver,NAMES[i]+"值乘",PAY)
	bank.village.touring.append_array(riders+[driver])
	tickets+=income
	line.income+=income
	line.wages+=PAY
	line.runs+=1
	line.riders+=riders.size()
	g.coins+=income-PAY
	var msg="%s值乘  %d 人  车票 +%d  工资 −%d"%[People.NAMES[driver],riders.size(),income,PAY]
	record(g,i,msg)
	g.town.log_entry(g.day,NAMES[i]+"  "+msg)
	if manual: g.save()
	return "已发车，约一小时后到站"

func visit(g,who,z):
	var bank=g.town.money
	var name=People.NAMES[who]
	var activity=g.city.enter(g,z,who)
	if activity: name+=activity+"，"
	# Day visitors use the lodge's existing menu, price and restaurant books.
	for p in g.layout.plots:
		if p[1]!=z or not Map.Hotel.built(p): continue
		var h=p[3]
		if not h.get("menu",0): continue
		var service=Map.Hotel.Extras
		var prices=h.get("prices",service.DEFAULT)
		for k in 3:
			var dish=(who+g.day+k)%3
			var bill=prices[dish]
			if not h.menu&(1<<dish) or bank.balance(who)<bill: continue
			var food=service.COST[dish]-int(h.staff[2]>=0)
			var totals=service.totals(h,g.day,true)
			totals[1]+=bill
			totals[3]+=food
			totals[5]+=1
			h.served=h.get("served",0)+1
			bank.spent[who]+=bill
			bank.record(g.day,who,"旅途餐厅",-bill)
			meals+=bill
			if activity: g.city.post(g,z,[0,0,0,0,bill,0,0,0])
			g.coins+=bill-food
			g.estate.hotel_entry(g.day,bill,food)
			Map.Hotel.ledger(h,g.day)
			return name+"点了"+service.DISH[dish]+"  "+str(bill)+" 金币"
	if bank.last_day[who]<g.day:
		for pair in shops(g,z):
			var store=pair[0]
			var k=pair[1]
			if store.team.worker[k]<0 or not store.team.auto_sell[k] or not store.stock[k]: continue
			var price=store.sales(k,1)
			if bank.balance(who)<price or store.menu(k)==5: continue
			g.coins+=bank.village.sale(store,k,1,g.day,true)
			bank.spent[who]+=price
			if activity: g.city.post(g,z,[0,0,0,0,price,0,0,0])
			bank.last_day[who]=g.day
			bank.last_item[who]=store.menu(k)
			bank.record(g.day,who,store.title(k),-price)
			return name+"买了"+store.GOODS[store.menu(k)]+"  "+str(price)+" 金币"
	if activity: return name.trim_suffix("，")
	return name+["沿雪松小径散步","在珊瑚礁看鱼","去云端拍了照"][z]

func step(g,before):
	if not unlocked(g): return false
	var changed=false
	var now=floori(g.hour*60.)
	for i in 3:
		var trip=trips[i]
		if not trip: continue
		var elapsed=now-trip.start
		if elapsed>=60 and not trip.arrived:
			trip.arrived=true
			deliver(g,i,trip)
			for who in trip.riders:
				var msg=visit(g,who,trip.to)
				trip.visits.append(msg)
				record(g,i,msg)
				var needs=g.household.progress.get(who)
				if needs:
					needs.mood=minf(100.,needs.mood+8.)
					g.household.note({"data":needs},g,msg)
			changed=true
		if g.journey.progress(g,i,trip,elapsed): changed=true
		if elapsed>=180:
			for who in trip.riders+[trip.driver]: g.town.money.village.touring.erase(who)
			record(g,i,"全员平安返站")
			trips[i]={}
			changed=true
	if enabled(g) and installed(g) and floori(before)!=floori(g.hour) and int(g.hour) in HOURS:
		for i in 3:
			if lines[i].frequency>HOURS.find(int(g.hour)) and lines[i].level:
				depart(g,i)
				changed=true
	if g.journey.prepare(g,now): changed=true
	return changed

func write(cfg):
	for key in KEYS:
		var value=get(key)
		cfg.set_value("transit",key,value.duplicate(true) if value is Array else value)

func valid(g):
	if not lines is Array or lines.size()!=3 or not trips is Array or trips.size()!=3: return false
	if not bought is Array or bought.size()!=People.COUNT or not bought.all(func(d):return d is int and d>=0 and d<=g.day): return false
	if not history is Array or history.size()>36: return false
	for row in history:
		if not row is Array or row.size()!=4 or not row[0] is int or row[0]<1 or row[0]>g.day or not row[1] is int or row[1] not in range(1440) or not row[2] is int or row[2] not in range(3) or not row[3] is String or row[3].length()>80: return false
	var count=0
	var total=0
	var passengers=0
	var seen={}
	var now=floori(g.hour*60.)
	for i in 3:
		var l=lines[i]
		if not l is Dictionary or not l.get("reverse") is bool or not l.get("freight") is bool: return false
		for k in ["level","fare","frequency","extra","last","runs","riders","goods","income","wages","materials"]:
			if not l.get(k) is int or l[k]<0 or l[k]>1e12: return false
		if l.level>3 or l.fare>3 or l.frequency>3 or l.extra>g.day or l.last>g.day*1440+now: return false
		if l.runs>(4*g.day if l.level else 0) or l.wages!=PAY*l.runs: return false
		if l.riders>2*l.level*l.runs or l.income>10*l.riders or l.goods>2*l.level*l.runs: return false
		passengers+=l.riders
		count+=int(l.level>0)
		total+=l.income
		var t=trips[i]
		if not t is Dictionary: return false
		if not t: continue
		if not l.runs or [t.get("origin"),t.get("to")]!=ends(i): return false
		if not t.get("start") is int or t.start<360 or t.start>=1260 or now<t.start or now-t.start>=180 or t.get("arrived")!=(now-t.start>=60): return false
		if not t.get("riders") is Array or t.riders.size()>mini(l.riders,2*l.level) or not t.get("visits") is Array: return false
		if t.visits.size()!=(t.riders.size() if t.arrived else 0) or not t.visits.all(func(v):return v is String and v.length()<=80): return false
		for who in t.riders+[t.get("driver")]:
			if not who is int or who not in range(People.COUNT) or seen.has(who): return false
			if who!=t.driver and bought[who]!=g.day: return false
			seen[who]=true
		var order=t.get("cargo")
		if not order is Array or order.size() not in [0,4] or not order.all(func(n):return n is int): return false
		if not order and not t.riders: return false
		if order and (order[0] not in range(6) or order[1]< -1 or order[2]<0 or order[3] not in range(1,2*l.level+1) or (order[1]<0 and ORIGIN[order[0]]!=t.origin)): return false
	return built is int and count==built and tickets is int and tickets==total and meals is int and meals>=0 and meals<=passengers*30

func restore(g,cfg):
	if not unlocked(g) or not cfg.has_section("transit"): return
	var copy=get_script().new()
	for k in KEYS: copy.set(k,cfg.get_value("transit",k,null))
	if not copy.valid(g): return
	for k in KEYS: set(k,copy.get(k))
	for trip in trips:
		if trip: g.town.money.village.touring.append_array(trip.riders+[trip.driver])
