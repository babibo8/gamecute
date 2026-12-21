extends RefCounted

# Shop keys use persistent branch IDs and registers, never editable map indices.
const Map=preload("res://game/layout.gd")
const Names=preload("res://game/travellers.gd")
const SEASONS=["冬","春","夏","秋"]
const WEATHER=["落雪","晴朗","樱吹雪","暖阳","阵雨","晴热","落叶","秋雨"]
const CROPS=["草莓","小麦","蜂蜜"]
const HARVEST=[4,6,5]
const INPUT=[0,-1,-1,2,1,-1]
const HOURS=[6,8,10]
const DECOR=["茶几","扶手椅","书架","落地灯","矮柜","挂画"]
const SHIFT=[8,14]
const PRICING=[85,100,120]
const GUEST_STARS=["松饼星","月桂星","海盐星"]
var sites={}
var fields=[[-1,0],[-1,0],[-1,0]]
var pantry=[0,0,0]
var morale=Names.filled(85)
var meet={}
var last_date=0
const Hotel=Map.Hotel
var hotel_jobs={}
var touring=[]
var guest={}
var last_guest=0
var contact=""
var journal=[]
# The animation is transient. Save the receipt, never replay it on load.
var arrivals={}

static func season(day):
	return floori((day-1)/7.)%4

static func date(day):
	return SEASONS[season(day)]+" %d 日"%day

static func weather(day):
	return season(day)*2+((day-1)%7)%2

static func now(g):
	return (g.day-1)*24.+g.hour

static func key(t,i):
	return str(t.branch_id)+"-"+str(i)

func site(t,i):
	var k=key(t,i)
	if not sites.has(k):
		var settings={"price":1,"rep":60,"traffic":0.,"visits":0,"missed":0,"extra":0,
			"contract":-1,"shift":0,"rest":0,"decor":[],"delivered":0,"tourist":0}
		# An unopened plot can be previewed and removed. Never persist a
		# register before the shop has a durable commerce record.
		if not t.level[i]: return settings
		sites[k]=settings
	return sites[k]

func log_event(g,msg):
	journal.push_front("%s  %02d时   %s"%[date(g.day),int(g.hour),msg])
	if journal.size()>8: journal.pop_back()

func write(cfg):
	for field in ["sites","fields","pantry","morale","meet","last_date","guest","last_guest","contact","journal"]:
		var v=get(field)
		cfg.set_value("village",field,v.duplicate(true) if v is Array or v is Dictionary else v)

func restore(cfg):
	if not cfg.has_section("village"): return
	for field in ["sites","fields","pantry","morale","meet","last_date","guest","last_guest","contact","journal"]:
		var v=cfg.get_value("village",field,null)
		if typeof(v)!=typeof(get(field)): return
		if field=="morale" and v.size()==Names.LEGACY: v=v+morale.slice(Names.LEGACY)
		if field in ["morale","fields","pantry"] and v.size()!=get(field).size(): return
		set(field,v.duplicate(true) if v is Array or v is Dictionary else v)

func plant(g,n,crop,beds=null):
	if beds==null: beds=fields
	if beds[n][0]!=-1: return false
	var duration=HOURS[crop]
	if weather(g.day) in [4,7] and crop!=2: duration-=2
	beds[n]=[crop,now(g)+duration]
	return true

func harvest(g,n,beds=null):
	if beds==null: beds=fields
	var crop=beds[n][0]
	if crop<0 or now(g)<beds[n][1]: return 0
	var qty=HARVEST[crop]+(2 if season(g.day)==[1,3,2][crop] else 0)
	qty=mini(99-pantry[crop],qty)
	if qty<=0: return 0
	pantry[crop]+=qty
	beds[n]=[-1,0]
	log_event(g,"收获%s × %d"%[CROPS[crop],qty])
	return qty

func deliver(g,t,i):
	var item=INPUT[t.menu(i)]
	if item<0 or not t.level[i]: return 0
	var n=mini(pantry[item],t.CAP-t.stock[i])
	if n<=0: return 0
	pantry[item]-=n
	t.stock[i]+=n
	# Harvested stock has no later cash cost, just like pre-paid deliveries.
	t.prepaid[i]+=n
	site(t,i).delivered+=n
	log_event(g,t.title(i)+" 收到%s × %d"%[CROPS[item],n])
	return n

func contract_for(who):
	for k in sites:
		if sites[k].contract==who: return k
	return ""

func sign(t,i,who):
	if t.money.chapters.retired[who]: return false
	if who in touring or hotel_jobs.has(who) or not t.level[i] or contract_for(who)!="" or morale[who]<30: return false
	var s=site(t,i)
	if s.contract>=0: return false
	s.contract=who
	t.daily[i]=true
	return true

func end_contract(t,i):
	var s=site(t,i)
	s.contract=-1
	s.rest=0
	s.shift=0
	t.daily[i]=false

func finish_shift(t,i,who,day):
	var s=site(t,i)
	if s.contract!=who: return
	morale[who]=maxi(0,morale[who]-12)
	if morale[who]<25:
		t.log_entry(day,Names.NAMES[who]+"辞去"+t.title(i)+"的工作")
		end_contract(t,i)

func new_day(g):
	for bond in g.ties.bonds:
		var together=g.day-bond[3]
		if together>0 and together%7==0:
			var memory="相恋 %d 天纪念日"%together
			g.estate.record_memory(g,bond[0],bond[1],memory)
			log_event(g,Names.NAMES[bond[0]]+"和"+Names.NAMES[bond[1]]+"的"+memory)
	for who in Names.COUNT:
		var k=contract_for(who)
		if k=="" or sites[k].rest==g.day-1:
			morale[who]=mini(100,morale[who]+(32 if k!="" else 8))
	Hotel.close_shift(g)

func trip_member(who):
	return not meet.is_empty() and who in meet.ids

func unavailable(who,day):
	if who in touring or trip_member(who) or hotel_jobs.has(who): return true
	var k=contract_for(who)
	return k!="" and sites[k].rest==day

func traffic(g,t,i,p):
	var s=site(t,i)
	var roads=0
	var homes=0
	var rivals=0
	var mix={}
	var competing_stock=0
	for q in g.layout.plots:
		if p[1]!=q[1] or p[2].distance_squared_to(q[2])>360.*360.: continue
		if Map.road(q[0]) and p[2].distance_to(q[2])<165.: roads+=1
		if q[0] in [0,Map.APARTMENT,Map.LIFT]: homes+=1
		if q==p or q[0] not in Map.STORES: continue
		var nearby=g.town.outlet(q)
		var slot=Map.STORES.find(q[0])%3
		if not nearby or not nearby.level[slot]: continue
		if q[0]!=p[0]: mix[q[0]]=true
		else:
			rivals+=1
			if nearby.team.worker[slot]>=0: competing_stock+=nearby.stock[slot]
	var access=mini(20,roads*4)+mini(20,homes*10)-mini(25,rivals*10)
	var food=t.menu(i) in [0,3,4]
	var climate=0
	match weather(g.day):
		0,4,7: climate=18 if t.menu(i) in [3,4] else -8
		2,3: climate=18 if t.menu(i)==1 else 6
		5: climate=18 if t.menu(i)==3 else -4
		6: climate=15 if t.menu(i)==2 else 5
	var peak=24 if food and int(g.hour) in [8,12,13,15,18,19] else 0
	var price=[18,0,-24][s.price]
	var charm=mini(12,s.decor.size()*2)
	var sight=g.city.attraction(g,p[1])*5
	# A busy shopping street draws visitors. Competing shelf stock shares
	# that traffic. Residents still buy from their own wallets via shop().
	var interest=0
	var bank=g.town.money
	for who in Names.COUNT:
		if bank.busy(who) or bank.last_day[who]>=g.day or bank.home_region(g,who)!=p[1]: continue
		if bank.balance(who)>=t.sales(i,1) and bank.desired(who)==t.menu(i): interest+=1
	var supply=t.stock[i]+competing_stock
	var market=mini(18,mix.size()*6)+clampi(interest*5-supply*2,-22,22)
	return [clampi(40+access+climate+peak+price+s.rep-60+charm+sight+market,5,150),access,climate,peak,price,charm,sight,market,interest,supply,mix.size()]

# Extra walk-ins are separate from the reserved counter queue. Every sale
# consumes real spare stock and is entered once into the register.
func sale(t,i,n,day,local):
	var price=t.sales(i,n)
	var cost=t.consume(i,n)
	t.sold[i]+=n
	if local:
		t.local_units[i]+=n
		t.local_sales[i]+=price
	else: site(t,i).extra+=n
	t.team.record(i,day,t.Payroll.SALES,price)
	t.team.record(i,day,t.Payroll.COST,cost)
	t.team.record(i,day,t.Payroll.UNITS,n)
	t.receipts_changed=true
	return price-cost

func arrive(g,t,i,p):
	if t.team.worker[i]<0 or not t.team.auto_sell[i]: return 0
	var s=site(t,i)
	s.traffic+=traffic(g,t,i,p)[0]/100.
	var count=floori(s.traffic)
	s.traffic-=count
	s.visits+=count
	var units=mini(count,t.stock[i])
	s.missed+=count-units
	if count: s.rep=clampi(s.rep+(1 if units==count else -2),20,100)
	if count and arrivals.get(key(t,i),{}).get("time",-1)!=now(g):
		arrivals[key(t,i)]={"time":now(g),"who":(s.visits+g.day+t.menu(i))%Names.COUNT,"sold":units>0,"origin":""}
	if not units: return 0
	return sale(t,i,units,g.day,false)

func diners(g,t,i,z,paid):
	var bank=t.money
	var pool=[]
	var neighbors=[]
	for who in Names.COUNT:
		var p=g.household.tenants.get(who)
		if bank.busy(who) or unavailable(who,g.day) or g.commute.trips.has(who) or bank.returns.has(who) or bank.departures.has(who): continue
		if p and (p.busy or p.goal==g.household.NAP): continue
		if bank.home_region(g,who)!=z and g.layout.station(z)<0: continue
		neighbors.append(who)
		if paid and bank.balance(who)<t.sales(i,1): continue
		pool.append(who)
	if paid and pool.size()==1:
		var giver=pool[0]
		var pal=g.ties.closest(giver)
		if pal in neighbors and bank.balance(giver)>=t.sales(i,2)+20: return [giver,pal]
	if pool.size()<2: return []
	var host=pool[(g.day+i)%pool.size()]
	var friend=g.ties.closest(host)
	if friend not in pool: friend=g.ties.partner(host,pool,g.day)
	return [host,friend]

func invite(g,t,i,z,paid):
	if not meet.is_empty() or last_date==g.day: return "今天已经约过啦"
	if g.hour<8 or g.hour>=20: return "每天 8 到 20 点可以约饭"
	if t.menu(i) not in [0,3,4] or t.team.worker[i]<0: return "需要餐饮店员在岗"
	if t.stock[i]<2: return "至少要有两份未上架的现货"
	var ids=diners(g,t,i,z,paid)
	if not ids: return "还没有两位有空的伙伴"
	var cost=t.materials(i,2)
	if not paid and cost>g.coins: return "材料费不足"
	g.commute.refresh(g)
	for who in ids:
		if not g.commute.route(g,who,[t.branch_id,i],false):
			for a in ids: g.commute.trips.erase(a)
			return "暂时找不到到店的路"
	for who in ids: g.commute.trips[who].outing=true
	var price=t.sales(i,1) if paid else 0
	var treat=paid and t.money.balance(ids[1])<price
	if paid:
		g.coins+=sale(t,i,2,g.day,true)
		for who in ids:
			t.money.last_day[who]=g.day
			if treat and who==ids[1]: continue
			var charge=price*2 if treat else price
			t.money.spent[who]+=charge
			t.money.record(g.day,who,t.title(i)+("请客" if treat else "聚餐"),-charge)
	else:
		g.coins-=t.consume(i,2)
		t.team.record(i,g.day,t.Payroll.COST,cost)
	last_date=g.day
	meet={"id":t.branch_id,"slot":i,"ids":ids,"start":now(g),"price":price,"treat":treat,"gift":false,"sat":false}
	log_event(g,Names.NAMES[ids[0]]+"约"+Names.NAMES[ids[1]]+"去"+t.title(i))
	return ""

func reunion(g):
	if meet.is_empty(): return
	var ids=meet.ids
	if now(g)+.000001>=meet.start+1. and not meet.sat:
		meet.sat=true
		g.estate.record_memory(g,ids[0],ids[1],"一起吃了顿饭")
		if g.ties.remember(ids[0],ids[1],g.day,3): g.planet.mark("friend")
		for who in ids:
			var d=g.household.state(who)
			d.full=minf(100.,d.full+32.)
			d.mood=minf(100.,d.mood+12.)
			g.household.note({"data":d},g,"和"+Names.NAMES[ids[1-ids.find(who)]]+"一起吃饭")
	if now(g)+.000001>=meet.start+2.:
		for who in ids: g.town.money.returns[who]=[meet.id,meet.slot,-1]
		meet={}

func gift(g):
	if meet.is_empty() or not meet.sat or meet.gift or pantry[0]<1: return false
	pantry[0]-=1
	meet.gift=true
	for who in meet.ids:
		var d=g.household.state(who)
		d.mood=minf(100.,d.mood+8.)
		g.household.note({"data":d},g,"和朋友分享农场的草莓")
	log_event(g,"给同桌的两位朋友送了一碟草莓")
	return true

func bind_hotels(g):
	hotel_jobs.clear()
	touring.clear()
	var legacy=-1
	var latest={}
	for j in range(4,g.layout.plots.size()):
		var p=g.layout.plots[j]
		if Hotel.built(p):
			for role in 3:
				var id=p[3].staff[role]
				if id>=0: hotel_jobs[id]=role
			for a in p[3].guests:
				if a.get("hosted",false): touring.append(a.who)
				if not latest or a==guest: latest=a
			Hotel.Stay.migrate(p[3],g.day)
			if p[3].has("trip"): touring.append_array(p[3].trip.slice(0,2))
		elif p[0]==0 and p.size()==3 and guest and p[1]==guest.zone: legacy=j
	if not latest and guest and legacy>=0:
		# The old single booking was paid on arrival.
		latest=guest
		latest.kind=0
		latest.cost=36
		var h=Hotel.register(g,legacy)
		h.guests.append(latest)
		Hotel.Stay.migrate(h,g.day)
		h.book.append([g.day,36,0,0,1])
		g.estate.hotel_entry(g.day,36,0)
	guest=latest

func guest_room(g):
	if guest:
		for j in range(4,g.layout.plots.size()):
			var p=g.layout.plots[j]
			if Hotel.built(p) and p[3].guests.any(func(a):return is_same(a,guest)): return j
	return -1

func lodge(g,origin):
	for j in range(4,g.layout.plots.size()):
		var p=g.layout.plots[j]
		if p[0]!=0 or (p.size()==4 and not Hotel.built(p)): continue
		if Hotel.book(g,j,0,origin)=="": return ""
	if g.hour<9: return "早上 9 点退房后开始接待"
	return "今晚已结束接待" if g.hour>=22 else "没有空位或客源，请扩建别馆或调整房价"

func travellers(g,hour):
	var party=[]
	for j in range(4,g.layout.plots.size()):
		var p=g.layout.plots[j]
		if not Hotel.built(p): continue
		var h=p[3]
		# Let the first tour group request a room before the morning walk-ins.
		if h.staff[0]>=0 and hour>=9 and hour<22 and not (hour==9 and g.city.active(g,p[1])):
			var open=mini(Hotel.CAP[h.level]-h.pals.size(),Hotel.demand(h,g.day,p[1],g.city.attraction(g,p[1])))-h.guests.size()
			if open>0:
				var kind=2 if open>=3 else open-1
				if Hotel.book(g,j,kind,GUEST_STARS[(hour+j)%3])=="": g.town.receipts_changed=true
		for a in h.guests:
			if not a.paid and not a.get("hosted",false): party.append(a)
	return party

func hourly(g,hour):
	if hour==9:
		Hotel.checkout(g)
		if guest and last_guest<g.day: guest={}
		g.town.receipts_changed=true
	if hour<8 or hour>22: return
	var visitors=travellers(g,hour)
	var stores=[]
	for p in g.layout.plots:
		if p[0] not in Map.STORES: continue
		var t=g.town.outlet(p)
		var i=Map.STORES.find(p[0])%3
		if t and t.team.worker[i]>=0: stores.append([t,i,p])
	if hour in [11,15,18] and last_date!=g.day:
		for entry in stores:
			var t=entry[0]
			var i=entry[1]
			if t.team.auto_sell[i] and invite(g,t,i,entry[2][1],true)=="":
				g.ui.notify("朋友约好去"+t.title(i)+" • 小镇里可以跟随")
				break
	for entry in stores:
		var t=entry[0]
		var i=entry[1]
		var p=entry[2]
		for traveller in visitors:
			if not t.stock[i] or not t.team.auto_sell[i]: break
			if traveller.paid or traveller.zone!=p[1]: continue
			traveller.paid=true
			arrivals[key(t,i)]={"time":now(g),"who":traveller.who,"sold":true,"origin":traveller.origin}
			traveller.shop=t.title(i)
			traveller.fare=t.sales(i,1)
			g.coins+=sale(t,i,1,g.day,false)
			site(t,i).tourist+=1
			log_event(g,traveller.origin+"的旅客在"+traveller.shop+"消费 %d"%traveller.fare)
			break
		g.coins+=arrive(g,t,i,p)
