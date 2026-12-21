extends RefCounted

const People=preload("res://game/travellers.gd")
const N=People.COUNT
const TOPICS=["职业晋升","恋爱求婚","湖畔婚礼","宝宝成长","家庭搬迁","退休计划"]
const TITLES=["见习","正式","资深","首席"]
const STAGES=["摇篮期","学步期","上学啦"]
const KIDS=["豆芽","棉花","小杏","奶糖","米粒","团子","星豆","松果","小葵","糖梨","泡芙","小莓","云朵","布丁","糯糯"]
const KEYS=["titles","reserve","saving","retired","families","last"]
const FUND=40
const LIMIT=120
var titles=[]
var reserve=People.filled(0)
var saving=People.filled(0)
var retired=People.filled(0)
# First two columns match the original bond order. Child and move persist
# independently of the lease, including an interval between two tenancies.
enum { FIRST, SECOND, BORN, CARE, TENDED, MOVED }
var families=[]
var last=0
var reviews={}

func _init():
	for i in N: titles.append([0,0,0,0,0,0])

func family(i):
	for r in families:
		if i==r[FIRST] or i==r[SECOND]: return r
	return []

func ensure_family(g,a,b):
	var row=family(a)
	if row: return row
	row=g.ties.circle(a).slice(0,2)+[0,0,0,0]
	families.append(row)
	return row

func other(g,i):
	var r=g.ties.circle(i)
	if not r or i not in r.slice(0,2): return -1
	return r[1] if r[0]==i else r[0]

func announce(g,i,topic,msg):
	g.community.mail(g,i,g.community.CHAPTER,topic)
	g.daily.note(g,i,msg)
	if g.ui: g.ui.notify(People.NAMES[i]+" · "+msg)

func promote(g,i,job):
	var bank=g.town.money
	if g.visiting or retired[i]: return "退休期间不用参加评审"
	var grade=bank.grade(i,job)
	if grade<=titles[i][job]: return "继续在对应商店工作，积累工时吧"
	titles[i][job]=grade
	if reviews.get(i)==job: reviews.erase(i)
	announce(g,i,0,"晋升为"+TITLES[grade]+bank.VOCATIONS[job])
	return ""

func together(g,a,b):
	return g.social.can_meet(g,a) and g.social.can_meet(g,b) and g.town.money.home_region(g,a)==g.town.money.home_region(g,b)

func meet(g,a,b):
	if g.visiting or a==b: return "请选择两位伙伴"
	if not together(g,a,b): return "请等两位在同一领地空闲时再来"
	if g.ties.couple(a,b):
		var heart=g.daily.profile(g,a,b)
		if heart[3]>heart[4]:
			g.daily.apologize(g,a,b)
			return ""
		if not g.social.date(g,a,b): return "今天已经约会过啦"
		return ""
	if g.ties.circle(a) or g.ties.circle(b): return "已有伴侣或家庭，请选择其他伙伴"
	if g.ties.level(a,b)>=g.daily.required(a,b): return g.daily.confess(g,a,b)
	if g.ties.pairs.get(g.ties.key(a,b),[0,0])[1]>=g.day: return "今天已经相聚过，明天再来吧"
	g.estate.remember(g,a,b,"一起去湖边散步")
	return ""

func wedding(g,a,b):
	if g.visiting or not g.ties.couple(a,b): return "成为恋人后，多约会几次吧"
	if g.ties.wed_day(a,b): return "婚礼已记录，可以免费重温"
	if not g.social.story(g,a,b)[5]: return "约会足够多天后，精灵会主动求婚"
	if g.daily.phase(g,a,b)=="闹别扭": return "先聊一聊，解开心结吧"
	if not together(g,a,b): return "请等两位在同一领地空闲时再来"
	if g.coins<120: return "婚礼还差 %d 金币"%(120-g.coins)
	g.coins-=120
	g.ties.weddings.append([a,b,g.day])
	g.estate.remember(g,a,b,"在玫瑰花架下交换誓言")
	g.town.log_entry(g.day,"湖畔婚礼 −120")
	announce(g,a,2,"和"+People.NAMES[b]+"结婚啦")
	return ""

func welcome(g,a,b):
	if g.visiting or not g.ties.wed_day(a,b) or g.daily.partner(g,a)!=b: return "请先结婚并搬到一起"
	if g.daily.tier(g,a)<3: return "住宅升到家庭住宅后就有儿童房啦"
	if family(a) and family(a)[BORN]: return "宝宝已经到家了"
	if not together(g,a,b): return "等两位家长都有空，一起接宝宝回家吧"
	var r=ensure_family(g,a,b)
	r[BORN]=g.day
	g.estate.remember(g,a,b,"接小兔"+KIDS[r[0]]+"回家")
	announce(g,a,3,"家里多了一双小拖鞋")
	return ""

func stage(g,r):
	if not r or not r[BORN]: return -1
	var age=g.day-r[BORN]
	if age>=8 and r[CARE]>=6: return 2
	return int(age>=3 and r[CARE]>=2)

func play(g,i):
	var r=family(i)
	if g.visiting or not r or not r[BORN] or r[TENDED]>=g.day: return false
	if g.daily.action(r[0])==g.daily.PLAY or g.daily.action(r[1])==g.daily.PLAY: return false
	if g.daily.partner(g,i)<0 or g.daily.tier(g,i)<3: return false
	for who in [i,other(g,i)]:
		if g.social.can_meet(g,who) and g.daily.begin(g,who,g.daily.PLAY): return true
	return false

func finish_story(g,i):
	var r=family(i)
	if not r or not r[BORN] or r[TENDED]>=g.day or g.daily.partner(g,i)<0: return
	var before=stage(g,r)
	r[TENDED]=g.day
	r[CARE]+=1
	if stage(g,r)>before: announce(g,i,3,KIDS[r[0]]+" · "+STAGES[stage(g,r)])

func options(g,a,b):
	if not g.ties.wed_day(a,b) or g.daily.partner(g,a)!=b: return []
	if family(a) and family(a)[MOVED]: return []
	var host=g.social.story(g,a,b)[6]
	return g.community.vacancies(g,host,true)

func relocate(g,a,b,offer):
	if g.visiting or not offer or offer not in options(g,a,b): return "房源已变动，请重新选房"
	if not together(g,a,b): return "等两位都空闲再搬家吧"
	var heart=g.daily.profile(g,a,b)
	if heart[5]<FUND: return "共同存款还差 %d 金币"%(FUND-heart[5])
	if g.coins<offer[3]: return "房东升级房源还差 %d 金币"%(offer[3]-g.coins)
	var host=g.social.story(g,a,b)[6]
	if offer[3]:
		g.coins-=offer[3]
		g.estate.investment+=offer[3]
		g.estate.ledger(g.day)[4]+=offer[3]
		g.town.log_entry(g.day,"家庭房改建 −%d"%offer[3])
	heart[5]-=FUND
	ensure_family(g,a,b)[MOVED]=g.day
	g.community.rehouse(g,host,offer)
	g.estate.remember(g,a,b,"全家搬进了新居")
	announce(g,a,4,"共同账户付了搬家费")
	return ""

func pension(g,i):
	if g.visiting: return "仅房东可办理"
	var bank=g.town.money
	if retired[i]:
		retired[i]=0
		saving[i]=0
		reserve[i]=0
		announce(g,i,5,"重新开放应聘，余款已转回钱包")
		return ""
	if not saving[i]:
		saving[i]=g.day
		contribute(g,i)
		return ""
	if bank.training[i].reduce(func(x,y):return x+y,0.)<47.999999 or reserve[i]<30: return "累计店铺工作 48 小时，预存至少 30 金币"
	if bank.busy(i) or g.commute.trips.has(i) or bank.departures.has(i) or bank.returns.has(i): return "请等本次行程或班次结束"
	var key=bank.village.contract_for(i)
	if key!="":
		var shop=g.town if key.get_slice("-",0)=="0" else g.town.branches.get(int(key.get_slice("-",0)))
		if not shop: return "请先结束长期合约"
		bank.village.end_contract(shop,int(key.get_slice("-",1)))
	retired[i]=g.day
	announce(g,i,5,"退休啦，明早开始领取积蓄")
	return ""

func cancel_saving(g,i):
	if g.visiting or retired[i] or not saving[i]: return "请先查看当前退休计划"
	saving[i]=0
	reserve[i]=0
	return ""

func contribute(g,i):
	var free=g.town.money.balance(i)-g.community.reserve(g,i)
	reserve[i]+=clampi(free,0,mini(10,LIMIT-reserve[i]))

func hourly(g):
	if g.visiting: return
	for i in reviews:
		if not retired[i]: g.community.mail(g,i,g.community.REVIEW,reviews[i])
	reviews.clear()
	var h=int(g.hour)
	if h==7 and last<g.day:
		last=g.day
		for i in N:
			if retired[i]:
				if retired[i]>=g.day: continue
				var released=mini(6,reserve[i])
				reserve[i]-=released
				if released: g.town.money.record(g.day,i,"领取退休储蓄",released)
			elif saving[i] and saving[i]<g.day: contribute(g,i)
		for r in families:
			if r[BORN] and ((g.day-r[BORN]==3 and r[CARE]>=2) or (g.day-r[BORN]==8 and r[CARE]>=6)):
				announce(g,r[0],3,KIDS[r[0]]+" · "+STAGES[stage(g,r)])
	if h in [10,16,19]:
		for r in families: play(g,r[h%2])
	if h==11:
		for i in N:
			if retired[i] and g.social.can_meet(g,i):
				g.daily.begin(g,i,g.daily.WATER if g.daily.tier(g,i)>=4 else g.daily.READ)

func write(g,cfg):
	families=families.filter(func(r):return g.ties.wed_day(r[0],r[1])>0)
	for key in KEYS: cfg.set_value("chapters",key,get(key).duplicate(true) if get(key) is Array else get(key))

func restore(g,cfg):
	if not cfg.has_section("chapters"): return
	var bank=g.town.money
	var jobs=cfg.get_value("chapters","titles",[])
	if jobs is Array and jobs.size()==N:
		for i in N:
			if not g.daily.vector(jobs[i],6,0,3): continue
			for k in 6: titles[i][k]=mini(jobs[i][k],bank.grade(i,k))
	for key in ["saving","retired","reserve"]:
		var rows=cfg.get_value("chapters",key,[])
		if g.daily.vector(rows,N,0,LIMIT if key=="reserve" else g.day): set(key,rows.duplicate())
	for i in N:
		reserve[i]=mini(reserve[i],maxi(0,bank.earned[i]-bank.spent[i]-bank.rent_paid[i])) if saving[i] else 0
		if not saving[i] or retired[i]<saving[i]+2 or bank.training[i].reduce(func(x,y):return x+y,0.)<47.999999 or bank.workplace(i) or bank.village.hotel_jobs.has(i) or bank.village.contract_for(i)!="": retired[i]=0
	var d=cfg.get_value("chapters","last",0)
	if d is int and d>=0 and d<=g.day: last=d
	var homes=cfg.get_value("chapters","families",[])
	if not homes is Array: return
	for r in homes.slice(0,7):
		if not g.daily.vector(r,6,0,maxi(g.day,N)) or r.slice(2).max()>g.day or maxi(r[0],r[1])>=N or family(r[0]): continue
		var wed=g.ties.wed_day(r[0],r[1])
		if not wed or g.ties.circle(r[0]).slice(0,2)!=r.slice(0,2): continue
		if r[MOVED] and r[MOVED]<wed: continue
		if not r[BORN] and (r[CARE] or r[TENDED] or not r[MOVED]): continue
		if r[BORN] and (r[BORN]<wed or (r[CARE] and r[TENDED]<r[BORN]+r[CARE]-1) or (not r[CARE] and r[TENDED])): continue
		families.append(r.duplicate())
