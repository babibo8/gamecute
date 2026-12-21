extends RefCounted

# One register per lodge, attached to its plot like farm beds. Prices change
# future bookings only. The guest list holds one receipt per occupied bed.
const Holiday=preload("res://game/holiday.gd")
const Extras=preload("res://game/hotel_services.gd")
const Stay=preload("res://game/hotel_day.gd")
const CAP=[1,3,6,12]
const COST=[0,360,840,1680]
const TITLE=[["森林小木屋","玫瑰花园民宿","枫林温泉别馆","雪松度假庄园"],
	["珊瑚小屋","珍珠花园民宿","星贝温泉别馆","深海水晶宫"],
	["云上小屋","云朵花园民宿","月光温泉别馆","星穹度假庄园"]]
const ROOMS=["单人房","双人房","家庭房","豪华套房"]
const SIZE=Stay.PARTY
const PREMIUM=[0,-3,-5,15]
const ROLES=["前台","保洁","厨师"]
const PAY=[24,18,30]
const Names=preload("res://game/travellers.gd")

static func built(p):
	return p[0]==0 and p.size()==4 and p[3] is Dictionary

static func level(p):
	return p[3].level if built(p) else 0

static func fresh():
	return {"level":0,"price":36,"rep":75,"staff":[-1,-1,-1],"pals":[],"guests":[],"book":[],"review":"","favorite":-1}

static func register(g,index):
	var p=g.layout.plots[index]
	if not built(p):
		var h=fresh()
		if p.size()==4: h.favorite=p.pop_back()
		p.append(h)
		g.layout.undo_stack.clear()
		g.layout.redo_stack.clear()
	return p[3]

static func integer(x,lo,hi):
	return x is int and x>=lo and x<=hi

static func valid(h,seen):
	if not h is Dictionary or not integer(h.get("level"),0,3) or not integer(h.get("price"),24,84): return false
	if not integer(h.get("rep"),0,100) or not integer(h.get("favorite"),-1,Names.COUNT-1): return false
	if not h.get("review") is String or h.review.length()>80: return false
	if not h.get("staff") is Array or h.staff.size()!=3: return false
	for who in h.staff:
		if not integer(who,-1,Names.COUNT-1) or seen.has(who): return false
		if who>=0: seen[who]=true
	if not h.get("book") is Array or h.book.size()>7: return false
	for r in h.book:
		if not r is Array or r.size()!=5 or not r.all(func(n):return integer(n,0,1000000)): return false
	if not h.get("pals") is Array or h.pals.size()>Names.COUNT: return false
	for who in h.pals:
		if not integer(who,0,Names.COUNT-1) or h.pals.count(who)>1: return false
	if not h.get("guests") is Array or h.guests.size()+h.pals.size()>CAP[h.level]: return false
	if not integer(h.get("service",0),0,3): return false
	for a in h.guests:
		if not a is Dictionary or not integer(a.get("who"),0,Names.COUNT-1) or not integer(a.get("kind"),0,3): return false
		if a.has("room"):
			if not integer(a.room,201,503) or a.room%100 not in [1,2,3]: return false
			if not integer(a.get("day"),1,1000000) or not integer(a.get("arrival"),0,1404) or not integer(a.get("span"),1,42): return false
		if not integer(a.get("cost"),0,99) or not integer(a.get("zone"),0,2) or not integer(a.get("fare"),0,196): return false
		if not a.get("origin") is String or a.origin.length()>10 or not a.get("shop") is String or a.shop.length()>40: return false
		if not a.get("paid") is bool or a.paid!=(a.fare>0): return false
	return Stay.valid_parties(h.guests) and Extras.valid(h,CAP[h.level],seen) and Holiday.valid(h,seen)

static func ledger(h,day):
	if not h.book or h.book[0][0]!=day:
		h.book.push_front([day,0,0,0,0]) # day, accommodation, wages, upgrades, guest count
		if h.book.size()>7: h.book.pop_back()
	return h.book[0]

static func peak(day,z):
	return floori((day-1)/7.)%4==[0,2,1][z]

static func demand(h,day,z,appeal=0):
	var factor=.84+(.24 if peak(day,z) else 0.)+(h.rep-75)*.011+(36-h.price)*.019
	factor+=.055*appeal
	factor+=.045*(Extras.stars(h)-1)
	return clampi(roundi(CAP[h.level]*factor),0,CAP[h.level])

static func quote(h,kind):
	return (h.price+PREMIUM[kind])*SIZE[kind]

static func upgrade(g,index):
	var p=g.layout.plots[index]
	var stage=level(p)
	if stage==3: return "已经是最高等级"
	var reason=g.layout.expansion_space(index,g.layout.footprint(index,p[2],stage+1))
	if reason!="": return reason
	var cost=COST[stage+1]
	if g.coins<cost: return "还差 %d 金币"%(cost-g.coins)
	var h=register(g,index)
	h.level+=1
	ledger(h,g.day)[3]+=cost
	g.coins-=cost
	g.town.log_entry(g.day,TITLE[p[1]][h.level]+"升级 −%d"%cost)
	g.layout.undo_stack.clear()
	g.layout.redo_stack.clear()
	return ""

static func invited(g,who):
	for p in g.layout.plots:
		if built(p) and who in p[3].pals: return true
	return false

static func invite(g,index,who):
	var p=g.layout.plots[index]
	if who in g.town.money.village.touring: return "伙伴正在旅行，回来后可以送回"
	if built(p) and who in p[3].pals:
		p[3].pals.erase(who)
		return ""
	if invited(g,who): return "伙伴已经在另一家别馆做客"
	if who not in g.friends.locals(p[1]) or g.town.money.busy(who) or g.town.money.village.trip_member(who) or g.commute.trips.has(who): return "伙伴正在忙，稍后再来吧"
	var h=register(g,index)
	if h.guests.size()+h.pals.size()>=CAP[h.level]: return "没有空位了，先扩建或等到明天吧"
	h.pals.append(who)
	return ""

static func candidates(g,z):
	var bank=g.town.money
	var v=bank.village
	return g.friends.locals(z).filter(func(w):
		return not bank.chapters.retired[w] and not invited(g,w) and not bank.busy(w) and not v.unavailable(w,g.day) and v.contract_for(w)=="" and not g.commute.trips.has(w) and not bank.departures.has(w) and not bank.returns.has(w))

static func hire(g,index,role,who):
	var p=g.layout.plots[index]
	if g.hour>=22: return "今晚已停止招聘"
	if built(p) and p[3].staff[role]>=0: return "该岗位已有员工"
	if who not in candidates(g,p[1]): return "请选本地空闲的精灵"
	if g.coins<PAY[role]: return "金币不足"
	var h=register(g,index)
	var bank=g.town.money
	h.staff[role]=who
	bank.village.hotel_jobs[who]=role
	g.coins-=PAY[role]
	bank.earned[who]+=PAY[role]
	bank.record(g.day,who,"酒店 · "+ROLES[role],PAY[role])
	ledger(h,g.day)[2]+=PAY[role]
	g.estate.hotel_entry(g.day,0,PAY[role])
	g.town.log_entry(g.day,Names.NAMES[who]+" · "+ROLES[role]+"工资 −%d"%PAY[role])
	return ""

static func book(g,index,kind,origin,hosts=[]):
	if g.hour<9.: return "早上 9 点退房后开始接待"
	if g.hour>=22: return "今晚已停止接待"
	var p=g.layout.plots[index]
	var h=p[3] if built(p) else fresh()
	if kind==3 and h.level<2: return "温泉别馆解锁套房"
	var count=SIZE[kind]
	if h.guests.size()+h.pals.size()+count>CAP[h.level]: return "剩余床位不足"
	if hosts:
		if kind not in [1,2] or hosts.size()!=count or not g.ties.couple(hosts[0],hosts[1]): return "请先选择一对恋人"
		if kind==2 and hosts[2]!=g.ties.circle(hosts[0])[2]: return "请先加入一位家人"
		if not hosts.all(func(who):return who in candidates(g,p[1])): return "请让全员在本地空闲，先结束做客或工作"
	elif h.guests.size()+count>demand(h,g.day,p[1],g.city.attraction(g,p[1])): return "今日客源不足，试试降价或接待小团"
	h=register(g,index)
	var cost=0 if hosts else quote(h,kind)
	var v=g.town.money.village
	var assignment=Stay.stamp(h,g)
	for n in count:
		var who=(g.day+origin.length()+index+h.guests.size())%Names.COUNT
		var guest={"origin":origin,"who":who,"zone":p[1],"paid":false,"shop":"","fare":0,
			"cost":h.price+PREMIUM[kind],"kind":kind}
		if hosts:
			guest.who=hosts[n]
			guest.hosted=true
			guest.cost=0
			v.touring.append(hosts[n])
		guest.merge(assignment)
		h.guests.append(guest)
		if n==0: v.guest=guest
	v.last_guest=g.day
	g.coins+=cost
	var row=ledger(h,g.day)
	row[1]+=cost
	g.estate.hotel_entry(g.day,cost,0)
	row[4]+=count
	g.town.log_entry(g.day,TITLE[p[1]][h.level]+" · "+ROOMS[kind]+" +%d"%cost)
	v.log_event(g,origin+"的 %d 位旅客入住"%count+TITLE[p[1]][h.level])
	return ""

static func services(g,before):
	for p in g.layout.plots:
		if not built(p): continue
		if Extras.step(g,p[3],before): ledger(p[3],g.day)
		Holiday.finish(g,p[3])

static func close_shift(g):
	for p in g.layout.plots:
		if not built(p): continue
		var h=p[3]
		if h.guests: h.service=int(h.staff[1]>=0)+2*int(h.staff[2]>=0)
		h.staff.fill(-1)
		h.pals.clear()
		if h.has("trip"):
			for who in h.trip.slice(0,2): g.town.money.village.touring.erase(who)
			h.erase("trip")
	g.town.money.village.hotel_jobs.clear()

static func checkout(g):
	for p in g.layout.plots:
		if not built(p): continue
		var h=p[3]
		if h.guests and h.guests[0].day<g.day:
			var avg=0.
			for a in h.guests:
				if not a.get("hosted",false):
					avg+=a.cost-PREMIUM[a.kind]
					continue
				avg+=36
				g.town.money.village.touring.erase(a.who)
				for b in h.guests:
					if b.room==a.room and b.who>a.who: g.estate.remember(g,a.who,b.who,"一起住进了"+ROOMS[a.kind])
			avg/=h.guests.size()
			var clean=(h.get("service",0)&1)!=0
			var breakfast=(h.get("service",0)&2)!=0
			var points=76+h.level*3+int(clean)*12+int(breakfast)*10-roundi((avg-36)*.86)
			if h.guests.size()>3 and not clean: points-=18
			var decorated=0
			var orders=0
			for a in h.guests:
				if Extras.room_data(h,a.room)[4]: decorated+=1
				for o in a.get("orders",{}).values():
					if o[1]>0: orders+=1
			points+=mini(8,decorated*2+orders)
			h.stays=h.get("stays",0)+1
			var comment="窗外的风景很美，下次还来！"
			if avg>54: comment="房费有点贵，想等淡季再来。"
			elif not clean and h.guests.size()>3: comment="客人好多，希望有人收拾房间。"
			elif decorated: comment="房里的小摆设好可爱，想再住一晚！"
			elif orders: comment="特色服务很贴心，下次还想再来！"
			elif breakfast: comment="厨师做的莓果早餐真好吃！"
			elif clean: comment="小窝很干净，睡得真香。"
			h.rep=clampi(roundi(.55*h.rep+.45*points),0,100)
			h.review=h.guests[0].origin+"  ·  "+comment
			h.guests.clear()
			h.erase("service")

static func preview(stage):
	var h=fresh()
	h.level=stage
	return h
