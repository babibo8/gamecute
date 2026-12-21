extends RefCounted

const People=preload("res://game/travellers.gd")
const Flats=preload("res://game/apartments.gd")
const Trait=preload("res://game/temperament.gd")
const House=preload("res://game/household.gd")
const BASE=People.COUNT
const COUNT=BASE+3
const PLANS=["单身小窝","温馨一居","双人公寓","家庭住宅","花园别墅"]
const COST=[0,180,320,480,720]
const FEATURES=["卧室与客厅","独立厨房和浴室","双人起居与露台","儿童房与亲子活动","花园与露天温泉"]
const ROOMS=["起居室","厨房","浴室","露台","儿童房","温泉花园"]
const UNLOCK=[0,1,1,2,3,4]
enum { IDLE, BED, READ, SWEEP, COOK, DISH, BATH, DRESS, TEA, PLAY, WATER, SPA, RECOVER, DREAM, LATE }
const TASK=["发呆","盖被子睡觉","读绘本","扫地","准备饭菜","洗碗","泡泡浴","换衣服","露台茶会","讲故事","浇花","泡温泉","请假休养","噩梦惊醒","赖床"]
const MINUTES=[0,50,24,18,36,16,25,12,28,27,20,35,55,13,36]
const ROOM=[0,0,0,0,1,1,2,2,3,4,5,5,0,0,0]
const BUTTONS=[[BED,READ,SWEEP],[COOK,DISH],[BATH,DRESS],[TEA],[PLAY],[WATER,SPA]]
const KEYS=["clean","company","health","outfit","tasks","hearts","deposits"]
var clean=[]
var company=[]
var health=[]
var outfit=[]
# Each appointment owns one interval of absolute game minutes. No rewards on entry.
var tasks=[]
# Expansion keys use the same block identity as the lease and furniture.
var rooms=[]
# [partners, anniversary, last disagreement, mended, balance, last deposit, decoration]
var hearts=[]
var deposits=People.filled(0)

func _init():
	for i in COUNT:
		clean.append(84)
		company.append(76)
		health.append(94)
		outfit.append(0)
		tasks.append([])

static func now(g):
	return (g.day-1)*1440+floori(g.hour*60.+.00001)

func dwelling(g,i):
	if i>=BASE: return [null,i-BASE] if i<BASE+g.tenants else []
	var p=g.household.tenants.get(i)
	return [p.block,p.level] if p else []

func tier(g,i):
	var home=dwelling(g,i)
	if not home: return -1
	for row in rooms:
		if row[1]==home[1] and is_same(home[0],row[0]): return row[2]
	return 0

func upgrade(g,i,expected):
	var home=dwelling(g,i)
	if g.visiting or not home or expected!=tier(g,i)+1 or expected not in range(1,5): return false
	var amount=COST[expected]
	if g.coins<amount: return false
	var row=[]
	for r in rooms:
		if is_same(r[0],home[0]) and r[1]==home[1]: row=r
	if row: row[2]=expected
	else: rooms.append(home+[expected])
	g.coins-=amount
	g.estate.investment+=amount
	g.estate.ledger(g.day)[4]+=amount
	g.town.log_entry(g.day,"住宅升级 · "+PLANS[expected]+"  −"+str(amount))
	g.layout.undo_stack.clear()
	g.layout.redo_stack.clear()
	return true

func vitals(g,i):
	if i>=BASE:
		var d=g.pets[i-BASE].needs
		return [d.x,d.y,d.z]
	var d=g.household.state(i)
	return [d.full,d.energy,d.mood]

func boost(g,i,food,energy,mood):
	if i>=BASE:
		var pet=g.pets[i-BASE]
		pet.needs=(pet.needs+Vector3(food,energy,mood)).clamp(Vector3.ZERO,Vector3.ONE*100.)
	else:
		var d=g.household.state(i)
		d.full=clampf(d.full+food,0.,100.)
		d.energy=clampf(d.energy+energy,0.,100.)
		d.mood=clampf(d.mood+mood,0.,100.)

func note(g,i,msg):
	if i>=BASE:
		var pet=g.pets[i-BASE]
		if "journal" in pet: pet.journal.log_event(g.day,g.hour,msg)
	else: g.household.note({"data":g.household.state(i)},g,msg)

func occupied(g,i):
	if i>=BASE: return i>=BASE+g.tenants or (g.visit!=null and g.visit.includes(i-BASE)) or (g.outing!=null and g.outing.actor.idx==i-BASE)
	var v=g.town.money.village
	var p=g.household.tenants.get(i)
	return g.community.attending(g,i) or g.town.money.busy(i) or g.commute.trips.has(i) or v.trip_member(i) or g.layout.Hotel.invited(g,i) or (p and (p.busy or p.away))

func action(i):
	return tasks[i][0] if tasks[i] else IDLE

func in_bed(i):
	return action(i) in [BED,RECOVER,LATE]

func resting(i):
	return action(i) in [BED,RECOVER,DREAM,LATE] or health[i]<30

func begin(g,i,k):
	if g.visiting or i not in range(COUNT) or k not in range(1,TASK.size()): return false
	if i>=BASE and g.town.requested[i-BASE]>=0: return false
	if tasks[i] or occupied(g,i) or tier(g,i)<UNLOCK[ROOM[k]]: return false
	var start=now(g)
	tasks[i]=[k,start,start+MINUTES[k]]
	return true

func finish(g,i,k):
	match k:
		BED,LATE,RECOVER:
			boost(g,i,0,26,5)
			health[i]=mini(100,health[i]+24)
		DREAM: boost(g,i,0,-6,-8)
		READ: boost(g,i,0,3,12)
		SWEEP,DISH:
			clean[i]=mini(100,clean[i]+24)
			boost(g,i,0,-2,6)
		COOK:
			boost(g,i,48,0,8)
			var mate=partner(g,i)
			if mate>=0 and not occupied(g,mate) and action(mate) in [IDLE,TEA]:
				boost(g,mate,32,0,8)
				company[mate]=mini(100,company[mate]+20)
				company[i]=mini(100,company[i]+20)
		BATH,SPA:
			clean[i]=100
			health[i]=mini(100,health[i]+10)
			boost(g,i,0,12 if k==BATH else 23,14)
		DRESS:
			outfit[i]=(outfit[i]+1)%3
			clean[i]=mini(100,clean[i]+10)
		TEA,PLAY:
			company[i]=mini(100,company[i]+32)
			boost(g,i,0,5,12)
			var child=g.nature.guardian.find(i)
			if k==PLAY: g.town.money.chapters.finish_story(g,i)
			if k==PLAY and child>=0: g.nature.tend(g,child,i)
			var mate=partner(g,i)
			if mate>=0 and not occupied(g,mate) and action(mate) in [IDLE,k]:
				company[mate]=mini(100,company[mate]+32)
				g.estate.remember(g,i,mate,"一起"+TASK[k])
		WATER: boost(g,i,0,0,17)
	note(g,i,TASK[k]+"，忙完啦")

func settle(g):
	var changed=false
	var t=now(g)
	for i in COUNT:
		var work=tasks[i]
		if not work: continue
		var k=work[0]
		if occupied(g,i) or tier(g,i)<UNLOCK[ROOM[k]]:
			tasks[i]=[]
			changed=true
		elif t>=work[2]:
			tasks[i]=[]
			finish(g,i,k)
			if k==COOK: begin(g,i,DISH)
			elif k==BED:
				var h=g.hour
				var night=House.BEDTIME[i] if i<BASE else 22.
				var early=House.WAKE[i] if i<BASE else 7.
				if (h>=night or h<early) and fposmod(early-h,24.)>=MINUTES[BED]/60.:
					begin(g,i,BED)
			changed=true
	return changed

func choose(g,i,h):
	var v=vitals(g,i)
	var level=tier(g,i)
	if level<0: return IDLE
	var early=House.WAKE[i] if i<BASE else 7.
	var night=House.BEDTIME[i] if i<BASE else 22.
	var nature=Trait.KIND[i] if i<BASE else [Trait.FOODIE,Trait.LIVELY,Trait.DREAMER][i-BASE]
	if h<early or h>=night:
		if h==3 and (g.day+i)%12==0 and v[2]<60.: return DREAM
		return BED
	if health[i]<30: return RECOVER
	if h==ceili(early) and v[1]<42.: return LATE
	if v[1]<22.: return BED
	if level and (v[0]<36 or (h in [8,12,18] and v[0]<83)): return COOK
	if level and clean[i]<44: return SPA if level==4 and h>=16 else BATH
	if clean[i]<32 or (nature==Trait.TIDY and h==10): return SWEEP
	if level and h==ceili(early)+1: return DRESS
	if level>=3 and h==18 and (g.nature.guardian.has(i) or company[i]<53): return PLAY
	if level==4 and h==10 and g.town.money.village.weather(g.day) not in [4,7]: return WATER
	if level>=2 and company[i]<43 and h>=14: return TEA
	if nature==Trait.DREAMER and h==20: return READ
	# Quiet hours between appointments. Act on a partner's needs, too.
	var mate=partner(g,i)
	if mate>=0 and not occupied(g,mate) and not action(mate):
		if level and vitals(g,mate)[0]<48. and v[1]>45.: return COOK
		if level>=2 and h>=14 and company[mate]<36: return TEA
	if h in [11,15,19] and v[1]>38. and (g.day+i+h)%3==0:
		if nature==Trait.FOODIE and level and v[0]<72: return COOK
		if nature==Trait.TIDY and clean[i]<89: return SWEEP
		if nature==Trait.LIVELY and level>=2 and company[i]<70: return TEA
		if nature==Trait.SHY or g.town.money.village.weather(g.day) in [4,7]: return READ
	if h==15 and g.town.money.village.weather(g.day) in [4,7]: return READ
	return IDLE

func hourly(g):
	var h=int(g.hour)%24
	for i in BASE+g.tenants:
		var busy=occupied(g,i)
		var asleep=resting(i) or h<6 or h>=23
		var v=vitals(g,i)
		clean[i]=maxi(0,clean[i]-(1 if asleep else 5 if busy else 3))
		company[i]=maxi(0,company[i]-(1 if asleep else 4 if i<BASE and Trait.KIND[i]==Trait.LIVELY else 2))
		var strain=int(clean[i]<28)+int(v[1]<20.)+int(v[0]<20.)
		health[i]=clampi(health[i]+(-5*strain if strain else 3 if asleep else 1),0,100)
		if company[i]<16: boost(g,i,0,0,-2)
		if i<BASE and not g.household.tenants.has(i):
			if not busy and (clean[i]<40 or health[i]<30):
				clean[i]=98
				health[i]=mini(100,health[i]+20)
			continue
		if not busy and not tasks[i]:
			var k=choose(g,i,h)
			if k: begin(g,i,k)
	if h==10: domestic(g)
	if h==15:
		for i in BASE:
			if company[i]>=34 or occupied(g,i) or resting(i): continue
			var b=g.social.guest(g,i,true)
			if b>=0 and g.social.supper(g,i,b): break

func socialized(a,b):
	for i in [a,b]: company[i]=mini(100,company[i]+35)

func partner(g,i):
	if i>=BASE: return -1
	var r=g.ties.circle(i)
	if not r or i not in r.slice(0,2): return -1
	var other=r[1] if i==r[0] else r[0]
	return other if g.social.mate(i)==other or g.social.mate(other)==i else -1

func profile(g,a,b):
	for r in hearts:
		if a in r.slice(0,2) and b in r.slice(0,2): return r
	if not g.ties.couple(a,b): return []
	var row=g.ties.circle(a).slice(0,2)+[g.ties.circle(a)[3],0,0,0,0,0]
	hearts.append(row)
	return row

func required(a,b):
	var x=Trait.KIND[a]
	var y=Trait.KIND[b]
	return 4+int(x!=y)+int(Trait.SHY in [x,y])

func phase(g,a,b):
	if g.ties.couple(a,b):
		var r=profile(g,a,b)
		if r[3]>r[4]: return "闹别扭"
		if g.ties.wed_day(a,b): return "已婚伴侣"
		for s in g.social.stories:
			if a in s.slice(0,2) and b in s.slice(0,2) and s[5]: return "已订婚"
		return "恋人"
	if g.ties.circle(a) or g.ties.circle(b): return g.ties.title(a,b)
	return ["初识","熟悉","朋友","心动","暗恋","暧昧"][mini(5,g.ties.level(a,b))]

func confess(g,a,b):
	if g.ties.level(a,b)<required(a,b): return "再相处 %d 天，让感情慢慢升温"%(required(a,b)-g.ties.level(a,b))
	if not g.social.can_meet(g,a) or not g.social.can_meet(g,b): return "等两位都有空再表白吧"
	return g.ties.promise(a,b,g.day)

func reconcile(g):
	hearts=hearts.filter(func(r):return g.ties.couple(r[0],r[1]) and g.ties.circle(r[0])[3]==r[2])

func apologize(g,a,b):
	var r=profile(g,a,b)
	if not r or r[3]<=r[4]: return false
	r[4]=g.day
	g.estate.remember(g,a,b,"说开了心事，和好如初")
	return true

func domestic(g):
	reconcile(g)
	for bond in g.ties.bonds:
		var a=bond[0]
		var b=bond[1]
		var r=profile(g,a,b)
		var anniversary=g.ties.wed_day(a,b)
		var days=g.day-(anniversary if anniversary else r[2])
		if days>0 and days%7==0:
			g.social.give(g,a,b)
			g.estate.remember(g,a,b,"庆祝纪念日，交换小礼物")
			if g.ui: g.ui.notify(People.NAMES[a]+"和"+People.NAMES[b]+"的纪念日到了")
		elif r[3]>r[4]:
			if g.day-r[3]>=2: apologize(g,a,b)
		elif days>=3 and (company[a]<20 or company[b]<20 or minf(vitals(g,a)[2],vitals(g,b)[2])<26):
			r[3]=g.day
			for i in [a,b]: note(g,i,"最近见面太少，有点吃醋")
		if not anniversary or r[6]>=g.day: continue
		r[6]=g.day
		var bank=g.town.money
		for i in [a,b]:
			if bank.balance(i)<25: continue
			bank.spent[i]+=5
			deposits[i]+=5
			r[5]+=5
			bank.record(g.day,i,"家庭共同账户",-5)

func decorate(g,a,b):
	var r=profile(g,a,b)
	if not r or not g.ties.wed_day(a,b) or r[5]<10 or partner(g,a)!=b: return false
	r[5]-=10
	r[7]=(r[7]+1)%3
	g.estate.remember(g,a,b,"用共同存款布置新家")
	return true

func write(g,cfg):
	reconcile(g)
	# A tenant can move out from the contract screen before another clock tick.
	for i in COUNT:
		if tasks[i] and tier(g,i)<UNLOCK[ROOM[action(i)]]: tasks[i]=[]
	var units=[]
	for row in rooms:
		if row[0]==null: units.append([-1,row[1],row[2]])
		else:
			var index=g.layout.plots.find_custom(func(p):return Flats.residential(p) and is_same(p[3],row[0]))
			if index>=0 and row[1]<row[0].size(): units.append([index,row[1],row[2]])
	cfg.set_value("living","units",units)
	for k in KEYS: cfg.set_value("living",k,get(k).duplicate(true))

func vector(arr,n,low,high):
	return arr is Array and arr.size()==n and arr.all(func(v):return v is int and v>=low and v<=high)

func restore(g,cfg):
	if not cfg.has_section("living"): return
	for k in ["clean","company","health","outfit","deposits"]:
		var a=cfg.get_value("living",k,[])
		if vector(a,BASE if k=="deposits" else COUNT,0,g.day*5 if k=="deposits" else 2 if k=="outfit" else 100): set(k,a.duplicate())
	var units=cfg.get_value("living","units",[])
	if units is Array:
		var seen=[]
		for r in units:
			if not vector(r,3,-1,maxi(9,g.layout.plots.size())) or r[2] not in range(1,5) or r[1]<0 or r.slice(0,2) in seen: continue
			if r[0]==-1:
				if r[1]>=g.floors: continue
				rooms.append([null,r[1],r[2]])
			else:
				if r[0]>=g.layout.plots.size(): continue
				var plot=g.layout.plots[r[0]]
				if not Flats.residential(plot) or r[1]>=plot[3].size(): continue
				rooms.append([plot[3],r[1],r[2]])
			seen.append(r.slice(0,2))
	var jobs=cfg.get_value("living","tasks",[])
	if jobs is Array and jobs.size()==COUNT:
		for i in COUNT:
			var r=jobs[i]
			if not vector(r,3,0,now(g)+60) or r[0] not in range(1,TASK.size()): continue
			if r[1]<=now(g) and now(g)<r[2] and r[2]-r[1]==MINUTES[r[0]] and tier(g,i)>=UNLOCK[ROOM[r[0]]]: tasks[i]=r.duplicate()
	var pairs=cfg.get_value("living","hearts",[])
	if pairs is Array:
		for r in pairs.slice(0,7):
			if not vector(r,8,0,g.day*10+15) or not g.ties.couple(r[0],r[1]) or r[7]>2: continue
			if g.ties.circle(r[0])[3]==r[2] and not hearts.any(func(row):return row[0]==r[0]): hearts.append(r.duplicate())
