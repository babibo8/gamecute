extends RefCounted

const People=preload("res://game/travellers.gd")
const Trait=preload("res://game/temperament.gd")
const Village=preload("res://game/neighborhood.gd")
const Species=["雪翼猫","樱花垂耳兔","薄荷海豚","枫叶小熊猫"]
const NAMES=["霜铃","樱桃酥","沁泡","枫糖"]
const SEASON=["冬","春","夏","秋"]
const ZONE=[2,0,1,0]
const STAGE=["幼崽","成长期","成年"]
const FOOD=["雪梨","樱花蜜","海盐果冻","枫糖饼"]
const PLANS=["雪地茶会","花园下午茶","海风冰饮会","丰收晚餐"]
var found=[0,0,0,0]
var guardian=[-1,-1,-1,-1]
var care=[0,0,0,0]
var last=[0,0,0,0]
var gifts=[0,0,0,0,0]
var caller=-1
var called=0
var received=0
var party_day=0
var group=[]
var history=[]
var expedition=[0,0]
var stamp=-1
var invited=0
var eating=[0.,0.,0.,0.]

func age(k):
	return 2 if care[k]>=5 else (1 if care[k]>=2 else 0)

func record(g,msg):
	history.push_front("第 %d 天   "%g.day+msg)
	if history.size()>6: history.pop_back()

func discover(g,k):
	if g.visiting or k!=Village.season(g.day) or g.layout.zone!=ZONE[k] or found[k]: return false
	found[k]=g.day
	record(g,"在野外遇见了"+Species[k]+"「"+NAMES[k]+"」")
	return true

func hosts(g,k):
	var options=[]
	for who in g.household.tenants:
		if guardian[k]==who or who not in guardian: options.append(who)
	options.sort()
	return options

func adopt(g,k,who):
	if g.visiting or not found[k] or who not in hosts(g,k) or guardian[k]==who: return false
	guardian[k]=who
	record(g,NAMES[k]+"搬进了"+People.NAMES[who]+"的家")
	g.household.note(g.household.tenants[who],g,"欢迎"+NAMES[k]+"加入家庭")
	return true

func partner(g,k):
	var who=guardian[k]
	if who<0: return -1
	var bond=g.ties.circle(who)
	if not bond: return -1
	for i in bond.slice(0,3):
		if i>=0 and i!=who and i in g.household.tenants: return i
	return -1

func tend(g,k,helper=-1):
	if g.visiting or guardian[k] not in g.household.tenants or last[k]==g.day or care[k]>=5: return false
	if helper>=0 and (helper not in [guardian[k],partner(g,k)] or not available_now(g,helper)): return false
	var stage=age(k)
	care[k]+=1
	last[k]=g.day
	eating[k]=3.8
	var who=guardian[k] if helper<0 else helper
	var p=g.household.tenants[who]
	p.data.mood=minf(100.,p.data.mood+5.)
	g.household.note(p,g,"陪"+NAMES[k]+"吃了"+FOOD[k])
	var text=("房东" if helper<0 else People.NAMES[helper])+"给"+NAMES[k]+"喂了"+FOOD[k]
	if stage!=age(k): text+="，进入"+STAGE[age(k)]
	record(g,text)
	if helper>=0 and partner(g,k)>=0: g.estate.remember(g,guardian[k],partner(g,k),"一起照顾"+NAMES[k])
	return true

func available_now(g,i):
	if g.town.money.busy(i) or i in g.commute.trips or g.town.money.village.trip_member(i): return false
	var p=g.household.tenants.get(i)
	return not p or (not p.busy and not p.away and p.goal!=g.household.NAP)

func daily_visitor(g):
	var chosen=-1
	var best=-100
	for i in People.COUNT:
		if not available_now(g,i): continue
		var score=posmod(19*i+g.day*13,31)+mini(7,g.friends.affection[i])
		if i in g.household.tenants: score+=10
		if Trait.KIND[i]==Trait.LIVELY: score+=4
		if i==caller: score-=50
		if score>best:
			best=score
			chosen=i
	return chosen

# The first visit can arrive mid-day after upgrading an old save. A visitor
# leaves a parcel if their shift starts before the landlord answers.
func step(g):
	var current=g.day*24+int(g.hour)
	if g.visiting or stamp==current: return ""
	stamp=current
	var message=""
	if g.hour>=9. and g.hour<21. and called!=g.day:
		var who=daily_visitor(g)
		if who>=0:
			caller=who
			called=g.day
			message=People.NAMES[who]+"来敲门了，点「邻里生活」看看"
	if g.hour>=19. and g.hour<23.:
		for k in 4:
			var host=guardian[k]
			if host not in g.household.tenants: continue
			var mate=partner(g,k)
			var helper=mate if mate>=0 and available_now(g,mate) and (g.day%2==0 or not available_now(g,host)) else host
			if tend(g,k,helper): message=history[0]
	if g.hour>=16. and g.hour<21. and party_day!=g.day and invited!=g.day and not message:
		invited=g.day
		message="邻居们想办"+PLANS[Village.season(g.day)]+"，来邻里生活坐坐吧"
	return message

func finish_route(g,z,who):
	if g.visiting or z not in [1,2] or expedition[z-1]==g.day or who<0 or who>=People.COUNT: return false
	if People.HOME[who]!=z or g.friends.location[who]!=z or g.town.money.busy(who) or who in g.commute.trips or g.town.money.village.trip_member(who): return false
	expedition[z-1]=g.day
	gifts[4]+=1
	record(g,People.NAMES[who]+"从"+("海底" if z==1 else "云端")+"带回了星砂")
	g.household.note({"data":g.household.state(who)},g,"和房东一起收集星砂")
	return true

func receive(g):
	if g.visiting or caller<0 or called!=g.day or received==g.day: return false
	received=g.day
	var t=Trait.KIND[caller]
	gifts[t]+=1
	g.household.state(caller).mood=minf(100.,g.household.state(caller).mood+6.)
	g.household.note({"data":g.household.state(caller)},g,"给房东送了"+Trait.PRESENT[t])
	record(g,People.NAMES[caller]+"送来"+Trait.PRESENT[t])
	return true

func party_guests(g):
	var guests=[]
	for n in People.COUNT:
		var who=(n+g.day*7)%People.COUNT
		if not available_now(g,who): continue
		if who in g.household.tenants: guests.push_front(who)
		else: guests.append(who)
	return guests.slice(0,4)

func celebrate(g,with_gift):
	if g.visiting or party_day==g.day or g.hour<16. or g.hour>=21.: return false
	var guests=party_guests(g)
	if guests.size()<2: return false
	if with_gift:
		var index=gifts.find(gifts.max())
		if gifts[index]<=0: return false
		gifts[index]-=1
	group=guests
	party_day=g.day
	for j in group.size():
		var i=group[j]
		var d=g.household.state(i)
		d.full=minf(100.,d.full+15.)
		if with_gift: d.mood=minf(100.,d.mood+15.)
		if j>0: g.estate.remember(g,group[j-1],i,"参加了"+PLANS[Village.season(g.day)])
	if group.size()>2: g.estate.remember(g,group.back(),group.front(),"一起合影")
	record(g,"%d 位邻居参加了%s"%[group.size(),PLANS[Village.season(g.day)]])
	return true

const KEYS=["expedition","found","guardian","care","last","gifts","caller","called","received","party_day","group","history"]
func write(cfg):
	for k in KEYS:
		var v=get(k)
		cfg.set_value("ecology",k,v.duplicate() if v is Array else v)

func restore(g,cfg):
	for k in KEYS:
		if not cfg.has_section_key("ecology",k): continue
		var v=cfg.get_value("ecology",k)
		if k=="history":
			if v is Array: history=v.filter(func(s):return s is String and s.length()<80).slice(0,6)
		elif k=="group":
			if v is Array and v.size()<=4 and v.all(func(i):return i is int and i>=0 and i<People.COUNT): group=v.duplicate()
		elif get(k) is Array:
			var cap=People.COUNT-1 if k=="guardian" else (5 if k=="care" else (g.day*3 if k=="gifts" else g.day))
			var low=-1 if k=="guardian" else 0
			if v is Array and v.size()==get(k).size() and v.all(func(i):return i is int and i>=low and i<=cap): set(k,v.duplicate())
		elif v is int and v>=(-1 if k=="caller" else 0) and v<=(People.COUNT-1 if k=="caller" else g.day): set(k,v)
	for k in 4:
		if not found[k] or guardian.find(guardian[k])!=k: guardian[k]=-1
