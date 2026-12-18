extends RefCounted

const Stay=preload("res://game/hotel_day.gd")
const EVENTS=["雪夜灯会","春日花宴","盛夏水祭","秋日丰收节"]
const SKINS=["原有外观","草莓钟楼","珍珠贝宫","月光星塔","翡翠温室"]
const PRICES=[0,120,160,180,210]
const FEE=48

static func current(h,day):
	var events=h.get("events",[])
	for event in events:
		if event[0]==day: return event
	return []

static func open(h,day,hour):
	return hour>=18. and hour<21. and not current(h,day).is_empty()

static func route(h,a,day,hour):
	var r=Stay.sample(a,day,hour,h.level)
	if open(h,day,hour) and r[1] in ["吃晚餐","泡温泉","读绘本"]:
		return [Stay.FAIRGROUND,EVENTS[floori((day-1)/7.)%4],r[2]]
	return r

static func hold(g,h):
	if current(h,g.day): return "今天已安排过活动"
	if g.hour>=18.: return "请在当天 18 点前筹办"
	if g.coins<FEE: return "筹办需要 48 金币"
	if not h.has("events"): h.events=[]
	h.events.push_front([g.day,-1,0,0]) # settlement income (-1 pending), attendees, hand-lit lanterns
	if h.events.size()>7: h.events.pop_back()
	g.coins-=FEE
	g.estate.hotel_entry(g.day,0,FEE)
	g.town.log_entry(g.day,EVENTS[g.town.money.village.season(g.day)]+"筹办 −48")
	return ""

static func finish(g,h):
	var row=current(h,g.day)
	if not row or row[1]>=0 or g.hour<21.: return false
	# Only guests who reached the festival before closing count towards sales.
	var count=0
	for a in h.guests:
		if a.get("hosted",false): continue
		var at=maxf(18.,(a.arrival+1.221*a.span)/60.)
		if route(h,a,g.day,at)[0]==Stay.FAIRGROUND: count+=1
	row[2]=count
	row[1]=count*14+row[3]*8
	g.coins+=row[1]
	h.rep=mini(100,h.rep+mini(5,count+row[3]))
	g.estate.hotel_entry(g.day,row[1],0)
	g.town.log_entry(g.day,EVENTS[g.town.money.village.season(g.day)]+"摊位收入 +%d"%row[1])
	g.town.receipts_changed=true
	return true

static func skin_cost(h,skin):
	return 0 if skin==0 or skin in h.get("styles",[]) else PRICES[skin]

static func change_skin(g,h,skin):
	var price=skin_cost(h,skin)
	if g.coins<price: return "还差 %d 金币"%(price-g.coins)
	if price:
		g.coins-=price
		if not h.has("styles"): h.styles=[]
		h.styles.append(skin)
		g.estate.hotel_entry(g.day,0,price)
		g.town.log_entry(g.day,SKINS[skin]+"外观 −%d"%price)
	h.skin=skin
	return ""

static func valid(h,seen):
	var rides=h.get("rides",[])
	if not rides is Array or rides.size()>2: return false
	for k in rides:
		if not k is int or k not in [0,1] or rides.count(k)!=1: return false
	var tickets=h.get("tickets",[])
	if not tickets is Array or tickets.size()>7: return false
	for row in tickets:
		if not row is Array or row.size()!=3 or not row.all(func(n):return n is int and n>=0) or row[0]<1: return false
		for k in 2:
			if row[k+1] and (k not in rides or row[k+1]%TICKET[k] or row[k+1]>12*TICKET[k]): return false
	var styles=h.get("styles",[])
	if not styles is Array or styles.size()>4: return false
	for n in styles:
		if not n is int or n<1 or n>4 or styles.count(n)!=1: return false
	if not h.get("skin",0) is int or (h.get("skin",0)!=0 and h.skin not in styles): return false
	var rows=h.get("events",[])
	if not rows is Array or rows.size()>7: return false
	for r in rows:
		if not r is Array or r.size()!=4 or not r.all(func(n):return n is int): return false
		if r[0]<1 or r[2]<0 or r[2]>12 or r[3]<0 or r[3]>3 or r[1] not in [-1,r[2]*14+r[3]*8]: return false
	var rooms={}
	for a in h.guests:
		if not a.get("hosted",false) is bool: return false
		if not a.has("room"):
			if a.get("hosted",false): return false
			continue
		if rooms.get(a.room,a.get("hosted",false))!=a.get("hosted",false): return false
		rooms[a.room]=a.get("hosted",false)
		if not a.get("hosted",false): continue
		if a.kind not in [1,2] or a.cost!=0 or a.who in h.pals or seen.has(a.who): return false
		seen[a.who]=true
	return true

const BUILD=[230,160]
const RIDES=["玫瑰摩天轮","湖畔观光列车"]
const TICKET=[12,8]

static func can_ride(g,a):
	return a.day==g.day and g.hour<Stay.bedtime_for(a.room) and Stay.progress(a,g.day,g.hour)>=1.22

static func take_ride(g,h,k):
	if k not in h.get("rides",[]): return 0
	if not h.has("tickets"): h.tickets=[]
	var patrons=h.guests.filter(func(a):return not a.get("hosted",false) and can_ride(g,a))
	if not h.tickets or h.tickets[0][0]!=g.day:
		if not patrons: return 0
		h.tickets.push_front([g.day,0,0])
		if h.tickets.size()>7: h.tickets.pop_back()
	var row=h.tickets[0]
	if row[k+1]>0: return -1
	row[k+1]=patrons.size()*TICKET[k]
	var total=row[k+1]
	if total:
		g.coins+=total
		g.estate.hotel_entry(g.day,total,0)
		g.town.log_entry(g.day,RIDES[k]+"门票 +%d"%total)
	return total

static func ticket_income(h,day):
	for row in h.get("tickets",[]):
		if row[0]==day: return row[1]+row[2]
	return 0
