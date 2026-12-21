extends RefCounted

const People=preload("res://game/travellers.gd")
const Map=preload("res://game/layout.gd")
const Flats=Map.Flats
const Climate=preload("res://game/neighborhood.gd")
const N=People.COUNT
const WARES=["星星沙发","阅读灯","旅行矮柜"]
const PRICES=[48,24,36]
const SNACKS=["草莓可丽饼","蜂蜜烤串","星星花灯"]
const TICKET=[6,8,12]
const MOVE_COST=60
enum { HELLO, PURCHASE, REQUEST, MOVED, SUPPER, SWIM, NIGHT, CHAIR, SAVING, CHAPTER, REVIEW, STROLL }
enum { FREE, DINNER, BEACH, MARKET }
const KEYS=["owned","moves","snacks","bought","last","messages","scene"]
# Only expenditures that did not already pass through an outlet are recorded here.
var owned=People.filled(0)
# One initial relocation. Code 1 uses a fitted room, 2..5 include tenant-funded work.
var moves=People.filled(0)
var snacks=[]
var bought=People.filled(0)
var last=0
# [day, hour, sender, kind, detail, answer, opened]. Newest first.
var messages=[]
# [event, absolute start minute, end minute, guests ...]. Never settles a payment on load.
var scene=[]

func _init():
	for i in N: snacks.append([0,0,0])

func unread():
	return messages.filter(func(row):return not row[6]).size()

func mail(g,i,kind,detail=0):
	if g.visiting or i<0 or i>=N: return
	for r in messages:
		if r[0]<g.day: break
		if r[2]==i and r[3]==kind: return
	messages.push_front([g.day,mini(23,int(g.hour)),i,kind,detail,0,0])
	if messages.size()>48: messages.pop_back()

func body(g,r):
	var i=r[2]
	var n=r[4]
	match r[3]:
		STROLL: return "散步时遇到了"+People.NAMES[n]+"！\n我收到了"+g.social.GIFT[n]+"，想摆在家里。"
		REVIEW: return "房东，我的"+g.town.money.VOCATIONS[n]+"工时够啦！\n可以帮我看看晋升申请吗？"
		CHAPTER: return ["我升职啦！下次上班就能加薪。","我们在湖边许下了婚约！","花架下的誓言，我会一直记得。","房东，来看看家里的小兔吧！","我们全家都搬好了！","我调整了自己的退休计划。"][n]+"\n在精灵人生里看看吧。"
		PURCHASE: return "房东，我用工资买了"+WARES[n]+"。\n来我家看看摆在哪里吧！"
		REQUEST: return "房东，我存够搬家费啦。\n有更宽敞的空房，可以留给我吗？"
		MOVED: return "已经搬进"+g.daily.PLANS[n]+"啦！\n我把喜欢的家具也带来了。"
		SUPPER: return People.NAMES[n]+"来敲门了，还带了"+g.social.GIFT[n]+"。\n今晚一起做"+g.social.DISH[i]+"！"
		SWIM: return "浅湾的水好暖！我在找贝壳。\n房东，要来海边看看吗？"
		NIGHT: return "刚在夜市买了"+SNACKS[n]+"！\n星灯亮起来，整条街都好漂亮。"
		CHAIR: return "下班去木匠铺买到了阅读椅！\n这下有地方慢慢看书了。"
		SAVING: return "房东，我在攒钱买"+WARES[n]+"。\n会给自己留好下一次的房租。"
	match n:
		0: return "房东，早安。外面飘着小雪，\n围巾戴好啦，出发！"
		1: return "下雨啦，我带了小伞。\n听雨滴落在屋檐上，像在弹琴。"
		2: return "楼下飘来了草莓的香气。\n晚上一起去逛夜市吧？"
	return "房东，今天也辛苦啦。\n路过我家的时候，来坐坐吧！"

func event(g):
	if not scene: return FREE
	var t=g.daily.now(g)
	return scene[0] if t>=scene[1] and t<scene[2] else FREE

func attending(g,i):
	return event(g)!=FREE and scene.find(i,3)>=3 and not g.town.money.busy(i) and not g.commute.trips.has(i) and not g.town.money.village.trip_member(i)

func settle(g):
	if scene and not event(g): scene=[]

func start(g,k,ids,minutes):
	if not ids or event(g): return false
	var t=g.daily.now(g)
	scene=[k,t,t+minutes]+ids
	return true

func dinner(g,a,b):
	if start(g,DINNER,[a,b],48): mail(g,a,SUPPER,b)

func reserve(g,i):
	var p=g.household.tenants.get(i)
	if not p or p.sharing: return 12
	var bank=g.town.money
	return ceili(p.block[p.level][Flats.RATE]*(.30 if bank.rent_days[i]<bank.GRACE else .70))+12

func debit(g,i,price,label):
	var bank=g.town.money
	if g.visiting or i not in range(N) or price<=0 or bank.balance(i)<price+reserve(g,i): return false
	bank.spent[i]+=price
	bank.record(g.day,i,label,-price)
	return true

func wishlist(g,i):
	for k in 3:
		var item=(i+k)%3
		if item==0 and g.town.money.chairs[i]: continue
		if not (owned[i] & (1<<item)): return item
	return -1

func shop_home(g,i):
	var p=g.household.tenants.get(i)
	if not p or bought[i]>=g.day or g.daily.occupied(g,i) or g.daily.action(i): return
	var item=wishlist(g,i)
	var furnished=owned[i]!=0 or g.town.money.chairs[i]>0
	if furnished and not p.sharing and g.daily.tier(g,i)<4 and not moves[i]:
		var target=destination(g,i)
		var savings=target[3] if target else MOVE_COST
		var enough=g.town.money.balance(i)>=reserve(g,i)+savings
		var pending=messages.any(func(r):return r[2]==i and r[3]==REQUEST and (not r[5] or g.day-r[0]<3))
		if enough and not pending: mail(g,i,REQUEST)
		if not enough or not pending or g.town.money.balance(i)<reserve(g,i)+savings+48: return
	if item<0: return
	if not debit(g,i,PRICES[item],"家具 · "+WARES[item]):
		if (i+g.day)%4==0: mail(g,i,SAVING,item)
		return
	bought[i]=g.day
	owned[i]|=1<<item
	g.daily.boost(g,i,0,0,12)
	g.daily.note(g,i,"自己买了"+WARES[item])
	mail(g,i,PURCHASE,item)

func room_grade(g,block,level):
	for r in g.daily.rooms:
		if is_same(r[0],block) and r[1]==level: return r[2]
	return 0

# Offer an actual larger, vacant unit, not a rent reset. An advertised unit is reserved.
func destination(g,i):
	var units=vacancies(g,i,false)
	return units[0] if units else []

func vacancies(g,i,shared):
	var p=g.household.tenants.get(i)
	if not p or (moves[i] and not shared) or p.sharing or p.block[p.level][Flats.LEFT]<=0: return []
	var grade=g.daily.tier(g,i)
	var option=[]
	var homes=[]
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if not Flats.residential(plot) or plot[1]!=p.block_zone: continue
		for level in plot[3].size():
			var unit=plot[3][level]
			if unit[1]>=0 or g.board.find_room(unit): continue
			var next=room_grade(g,plot[3],level)
			if not g.leases.acceptable(level%3,p.block[p.level][2],p.block[p.level][3],3): continue
			if shared:
				var wanted=maxi(next,maxi(grade,3))
				var remodel=0
				for step in range(next+1,wanted+1): remodel+=g.daily.COST[step]
				homes.append([j,level,wanted,remodel])
				continue
			if next>grade: return [[j,level,next,MOVE_COST]]
			if next==grade and grade<4 and not option:
				option=[j,level,grade+1,MOVE_COST+g.daily.COST[grade+1]]
	return homes if shared else [option] if option else []

func transfer(g,i,target):
	if g.visiting or not target or destination(g,i)!=target: return false
	var mate=g.social.mate(i)
	for who in [i,mate]:
		if who>=0 and (g.daily.occupied(g,who) or g.daily.action(who)): return false
	if not debit(g,i,target[3],"搬家服务"): return false
	moves[i]=1+target[2] if target[3]>MOVE_COST else 1
	rehouse(g,i,target)
	mail(g,i,MOVED,target[2])
	return true

func rehouse(g,i,target):
	var p=g.household.tenants[i]
	var old=p.block[p.level]
	var unit=g.layout.plots[target[0]][3][target[1]]
	for n in range(1,6):
		unit[n]=old[n]
		old[n]=-1 if n==1 else 0
	if target[2]>room_grade(g,g.layout.plots[target[0]][3],target[1]):
		var block=g.layout.plots[target[0]][3]
		var existing=g.daily.rooms.find_custom(func(row):return is_same(row[0],block) and row[1]==target[1])
		if existing<0: g.daily.rooms.append([block,target[1],target[2]])
		else: g.daily.rooms[existing][2]=target[2]
	g.layout.undo_stack.clear()
	g.layout.redo_stack.clear()
	g.board.signed(unit,i)
	if g.town.money.chairs[i]: Flats.install_chair(unit)
	g.household.sync(g)
	g.daily.note(g,i,"搬进了"+g.daily.PLANS[target[2]])

func reply(g,r,answer,target=[]):
	if g.visiting or not messages.any(func(x):return is_same(r,x)) or r[5] or answer not in [1,2]: return false
	if r[3]==REQUEST and answer==1:
		if not transfer(g,r[2],target): return false
	elif answer==1:
		g.daily.company[r[2]]=mini(100,g.daily.company[r[2]]+10)
		g.daily.boost(g,r[2],0,0,4)
	r[5]=answer
	r[6]=1
	return true

func outing(g,kind,h):
	if event(g): return
	var ids=[]
	var bank=g.town.money
	for n in N:
		var i=(n+h+g.day*3)%N
		if not g.social.can_meet(g,i) or bank.village.unavailable(i,g.day): continue
		if g.layout.Hotel.invited(g,i) or g.trains.passenger_line(i)>=0: continue
		var z=bank.home_region(g,i)
		if kind==BEACH and z!=1 and g.layout.station(z)<0: continue
		if kind==MARKET and z!=0 and g.layout.station(z)<0: continue
		# A pending moving request takes priority over small discretionary purchases.
		var saving=messages.any(func(r):return r[2]==i and r[3]==REQUEST and not r[5])
		if kind==MARKET and not saving and snacks[i].reduce(func(a,b):return a+b,0)<g.day:
			var item=(g.day+i)%3
			if not messages.any(func(r):return r[0]==g.day and r[2]==i and r[3]==NIGHT) and debit(g,i,TICKET[item],"夜市 · "+SNACKS[item]):
				snacks[i][item]+=1
				g.daily.boost(g,i,12 if item!=2 else 0,0,8)
				mail(g,i,NIGHT,item)
		ids.append(i)
		if ids.size()==3: break
	if not start(g,kind,ids,52): return
	if kind==BEACH:
		mail(g,ids[0],SWIM)
		for i in ids:
			g.daily.boost(g,i,0,-3,12)
			g.daily.note(g,i,"去浅湾游泳")
	if ids.size()>1: g.daily.socialized(ids[0],ids[1])

func hourly(g):
	if g.visiting: return
	var h=int(g.hour)
	var key=(g.day-1)*24+h
	if key<=last or h>=24: return
	last=key
	settle(g)
	if h==9 or (not messages and h<22):
		var weather=Climate.weather(g.day)
		mail(g,(g.day-1)%N,HELLO,0 if weather==0 else 1 if weather in [4,7] else 2+g.day%2)
	if h in [9,13,20]:
		for i in g.household.tenants: shop_home(g,i)
	if h in [12,14] and Climate.season(g.day)==2: outing(g,BEACH,h)
	if h in [18,19,20,21]: outing(g,MARKET,h)

func write(g,cfg):
	settle(g)
	for key in KEYS: cfg.set_value("community",key,get(key).duplicate(true) if get(key) is Array else get(key))

func restore(g,cfg):
	if not cfg.has_section("community"): return
	for key in ["owned","moves","bought"]:
		var a=cfg.get_value("community",key,[])
		if g.daily.vector(a,N,0,7 if key=="owned" else 5 if key=="moves" else g.day): set(key,a.duplicate())
	var counts=cfg.get_value("community","snacks",[])
	if counts is Array and counts.size()==N and counts.all(func(r):return g.daily.vector(r,3,0,g.day)): snacks=counts.duplicate(true)
	var hour=cfg.get_value("community","last",0)
	if hour is int and hour>=0 and hour<=g.day*24: last=hour
	var rows=cfg.get_value("community","messages",[])
	if rows is Array:
		for r in rows.slice(0,48):
			if not g.daily.vector(r,7,0,maxi(23,g.day)) or r[0]<1 or r[0]>g.day or r[1]>23 or r[2]>=N or r[3]>STROLL: continue
			if r[4]>[3,2,0,4,14,0,2,0,2,5,5,14][r[3]] or r[5]>2 or r[6]>1: continue
			messages.append(r.duplicate())
	var a=cfg.get_value("community","scene",[])
	if a is Array and a.size() in [4,5,6] and g.daily.vector(a,a.size(),0,g.daily.now(g)+52):
		if a[0] not in [DINNER,BEACH,MARKET] or a[2]-a[1]!=(48 if a[0]==DINNER else 52): return
		if a[0]==DINNER and a.size()!=5: return
		for n in range(3,a.size()):
			if a[n]>=N or a.find(a[n],3)!=n: return
		scene=a.duplicate()
		settle(g)
