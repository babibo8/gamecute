extends RefCounted

const People=preload("res://game/travellers.gd")

# One labour market across all three regions. It owns payroll references only,
# so outlets can share it without retaining their parent Town.
const Pay=preload("res://game/payroll.gd")
var chapters=preload("res://game/chapters.gd").new()
var village=preload("res://game/neighborhood.gd").new()
var desks={}
var earned=People.filled(0)
var spent=People.filled(0)
var last_day=People.filled(0)
var recent=[]

const Map=preload("res://game/layout.gd")
const VOCATIONS=["烘焙师","花艺师","图书员","咖啡师","面点师","木匠"]
const RANKS=["学徒","熟手","能手","大师"]
const HOURS=[0,8,24,48]
const LIKES=[3,1,5,4,2,0,3,2,1,4,1,3,2,0,5]
const GOALS=["买一张阅读椅","攒钱买一束雏菊","为小窝添一把椅子","想尝一碗热汤面","攒钱读新星图","想吃一块草莓塔","想喝一杯拿铁","想收藏一本星图","想把花带回家","下班想吃一碗汤面","买雏菊装点窗台","想尝尝草莓塔","寻找鲸歌的星图","喝一杯清晨的拿铁","想在阅读椅上看书"]
const WANTS=[5,1,5,4,2,0,3,2,1,4,1,0,2,3,5]
var training=[]
const GRACE=3
const MEAL_ALLOWANCE=38 # One bowl of noodles at the base price.
var rent_days=People.filled(0)
var relief=People.filled(0)
var rent_paid=People.filled(0)
var aid=rent_paid.duplicate()
var chairs=rent_paid.duplicate()
var last_item=People.filled(-1)
var departures={}
var returns={}
var activity={}

func _init():
	for who in People.COUNT: training.append([0.,0.,0.,0.,0.,0.])

func grade(who,job):
	var level=0
	while level<3 and training[who][job]+.000001>=HOURS[level+1]: level+=1
	return level

func learn(who,job,dt):
	var before=grade(who,job)
	training[who][job]=minf(1e8,training[who][job]+dt)
	if grade(who,job)>before: chapters.reviews[who]=job

# [tenant payment, municipal grant, amount waived by owner].
# The grace period follows the passport through moves and renewals.
func rent_quote(who,amount):
	var cap=ceili(amount*.3)
	var grace=rent_days[who]<GRACE
	var paid=mini(balance(who),cap) if grace else clampi(balance(who)-MEAL_ALLOWANCE,0,amount)
	var grant=amount-paid if grace else mini(cap,amount-paid)
	return [paid,grant,amount-paid-grant]

func pay_rent(who,amount,day):
	var bill=rent_quote(who,amount)
	rent_paid[who]+=bill[0]
	aid[who]+=bill[1]
	relief[who]+=bill[2]
	rent_days[who]+=1
	record(day,who,"房租 · 补贴 %d · 减免 %d"%[bill[1],bill[2]],-bill[0])
	return amount-bill[2]

func desired(who):
	if WANTS[who]==5 and chairs[who]: return 3
	return WANTS[who]

func home_region(g,who):
	var resident=g.household.tenants.get(who)
	return resident.block_zone if resident else g.friends.location[who]

# A candidate applies to one vacancy. Rank matching trades and short trips
# above unfamiliar work, with a rotating tie-breaker between similar outlets.
func application(g,who):
	if chapters.retired[who] or busy(who) or village.unavailable(who,g.day): return -1
	var zone=home_region(g,who)
	var best=-1
	var score=-INF
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		var job=Map.STORES.find(plot[0])
		if job<0: continue
		var t=g.town.outlet(plot)
		var slot=job%3
		if not t or not t.level[slot] or t.team.worker[slot]>=0: continue
		if zone!=plot[1] and g.layout.station(zone)<0: continue
		var weight=20*int(zone==plot[1])+32*int(LIKES[who]==job)+12*int(Pay.TRADE[who]==slot)
		weight+=t.rate(slot,who)*3+grade(who,job)*4+(j+who+g.day)%5
		if weight>score:
			best=j
			score=weight
	return best

func balance(who):
	return earned[who]-spent[who]-rent_paid[who]-chapters.reserve[who]

func workplace(who):
	for id in desks:
		var i=desks[id].worker.find(who)
		if i>=0: return [i,id]
	return []

func busy(who):
	return who in village.touring or village.hotel_jobs.has(who) or not workplace(who).is_empty()

func workers():
	var result=village.hotel_jobs.keys()+village.touring
	for desk in desks.values(): result.append_array(desk.worker)
	return result

func record(day,who,store,amount):
	recent.push_front([day,who,store,amount])
	if recent.size()>12: recent.pop_back()

func write(cfg):
	for key in ["training","rent_paid","aid","chairs","last_item","rent_days","relief"]:
		cfg.set_value("careers",key,get(key).duplicate(true))
	for key in ["earned","spent","last_day","recent"]:
		cfg.set_value("commerce",key,get(key).duplicate(true))

func restore(cfg):
	for key in ["earned","spent","last_day"]:
		var row=cfg.get_value("commerce",key,[])
		if row is Array and row.size() in [People.LEGACY,People.COUNT] and row.all(func(x): return x is int and x>=0):
			for i in row.size(): get(key)[i]=row[i]
	for i in People.COUNT: spent[i]=mini(spent[i],earned[i])
	for key in ["training","rent_paid","aid","chairs","last_item"]:
		var rows=cfg.get_value("careers",key,[])
		if not rows is Array or rows.size() not in [People.LEGACY,People.COUNT]: continue
		for i in rows.size():
			var n=rows[i]
			if key=="training":
				if n is Array and n.size()==6 and n.all(func(v): return (v is float or v is int) and v>=0 and v<=1e8):
					training[i]=n.duplicate()
			elif n is int:
				match key:
					"rent_paid": rent_paid[i]=clampi(n,0,earned[i]-spent[i])
					"aid": aid[i]=maxi(0,n)
					"chairs": chairs[i]=clampi(n,0,3)
					"last_item": last_item[i]=clampi(n,-1,5)
	for key in ["rent_days","relief"]:
		var counts=cfg.get_value("careers",key,[])
		var limit=cfg.get_value("home","day",1000000) if key=="rent_days" else 1000000000000
		if counts is Array and counts.size()==People.COUNT and counts.all(func(v):return v is int and v>=0 and v<=limit):
			set(key,counts.duplicate())
	var events=cfg.get_value("commerce","recent",[])
	if events is Array:
		for row in events.slice(0,12):
			if row is Array and row.size()==4 and row[0] is int and row[1] is int and row[1]>=0 and row[1]<People.COUNT and row[2] is String and row[2].length()<30 and row[3] is int:
				recent.append(row.duplicate())

# At most one purchase per spirit per day. A posted order is already
# reserved, so only spare shelf stock may be sold to a local customer.
func shop(g,hour,on_road={}):
	if hour<8 or hour>21: return 0
	var payout=0
	var choices=[]
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if plot[0] not in Map.STORES: continue
		var t=g.town.outlet(plot)
		var i=Map.STORES.find(plot[0])%3
		if t and t.team.worker[i]>=0 and t.team.auto_sell[i] and t.stock[i]>0:
			choices.append([t,i,plot[1],plot[2],village.site(t,i)])
	if choices.is_empty(): return 0
	for k in People.COUNT:
		var who=(hour+g.day+k)%People.COUNT
		if "daily" in g and g.daily.resting(who): continue
		if "community" in g and g.community.attending(g,who): continue
		if on_road.has(who) or village.unavailable(who,g.day) or last_day[who]>=g.day or balance(who)<=0 or busy(who): continue
		var resident=g.household.tenants.get(who)
		if resident and (resident.busy or resident.goal==g.household.NAP): continue
		var region=home_region(g,who)
		var needs=g.household.progress.get(who)
		var hungry=needs and needs.full<55
		var tired=needs and needs.energy<45
		var connected=g.layout.station(region)>=0
		var origin=g.commute.doorstep(g,who,region) if resident and "commute" in g else null
		var best=null
		var score=-INF
		var savings_target=INF
		for option in choices:
			var t=option[0]
			var i=option[1]
			if not t.stock[i] or (option[2]!=region and not connected): continue
			var job=t.menu(i)
			if job==5:
				if chairs[who]: continue
				savings_target=minf(savings_target,t.sales(i,1))
			var unit_price=t.sales(i,1)
			var budget=balance(who)
			if resident and not resident.sharing and rent_days[who]>=GRACE and not hungry:
				budget-=mini(budget,ceili(resident.block[resident.level][Map.Flats.RATE]*.7))
			if budget<unit_price: continue
			var weight=4*int(region==option[2])+2*int(Pay.TRADE[who]==i)+8*int(desired(who)==job)
			var local=option[4]
			weight+=(local.rep-60)*.065+(1-local.price)*3.0+minf(t.stock[i],4)*.24
			if origin!=null:
				weight-=minf(5.,origin.distance_to(option[3])*.004)
			if hungry and job in [0,4]: weight+=20
			if tired and job==3: weight+=16
			if job==last_item[who]: weight-=3
			if weight>score:
				best=option
				score=weight
		if desired(who)==5 and not hungry and not tired and savings_target<INF and balance(who)<savings_target: continue
		if not best: continue
		var store=best[0]
		var trade=best[1]
		payout+=purchase(g,who,store,trade)
	return payout

# Both automatic shopping and a landlord serving at the counter use the
# same ledger. The caller checks availability and credits the net once.
func purchase(g,who,store,trade):
	var resident=g.household.tenants.get(who)
	var needs=g.household.progress.get(who)
	var item=store.menu(trade)
	last_item[who]=item
	if item==5:
		chairs[who]=1+who%3
		if "community" in g: g.community.mail(g,who,g.community.CHAIR)
		if resident:
			var row=resident.block[resident.level]
			Map.Flats.install_chair(row)
			resident.spots=Map.Flats.furniture(row)
	returns[who]=[store.branch_id,trade,item]
	var price=store.sales(trade,1)
	var cost=store.consume(trade,1)
	store.sold[trade]+=1
	store.local_units[trade]+=1
	store.local_sales[trade]+=price
	store.team.record(trade,g.day,Pay.SALES,price)
	store.team.record(trade,g.day,Pay.COST,cost)
	store.team.record(trade,g.day,Pay.UNITS,1)
	spent[who]+=price
	last_day[who]=g.day
	var title=store.title(trade)
	record(g.day,who,title,-price)
	var msg="在%s买了%s  −%d"%[title,store.GOODS[item],price]
	g.town.log_entry(g.day,Pay.PEOPLE.NAMES[who]+"消费  +%d"%(price-cost))
	if needs:
		if item in [0,4]: needs.full=minf(100.,needs.full+(35. if item==4 else 22.))
		if item==3: needs.energy=minf(100.,needs.energy+24.)
		needs.mood=minf(100.,needs.mood+12.)
		g.household.note({"data":needs},g,msg)
	g.ui.notify(Pay.PEOPLE.NAMES[who]+msg)
	return price-cost

# Optional morning shift. Never replace an active worker or settle an
# outstanding manual order on behalf of the player.
func morning(g,preview=false,arrivals_only=false,shift=0):
	if preview: departures.clear()
	var planned=departures.duplicate()
	var funds=g.coins
	var count=0
	var wages=0
	var preferred={}
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if plot[0] not in Map.STORES: continue
		var store=g.town.outlet(plot)
		var i=Map.STORES.find(plot[0])%3
		if not store or not store.daily[i] or not store.level[i]: continue
		if store.team.worker[i]>=0 or store.batch[i]: continue
		var plan=village.site(store,i)
		if plan.shift!=shift: continue
		var best=-1
		var best_score=-1e20
		for who in People.COUNT:
			if chapters.retired[who] or village.unavailable(who,g.day): continue
			if "daily" in g and (g.daily.health[who]<30 or g.daily.action(who)==g.daily.LATE): continue
			if plan.contract>=0 and plan.contract!=who: continue
			if plan.contract<0 and village.contract_for(who)!="": continue
			if busy(who) or store.rate(i,who)*8>funds: continue
			if preview and (departures.has(who) or returns.has(who)): continue
			if arrivals_only and not planned.has(who): continue
			if not preview and planned.has(who) and planned[who]!=[store.branch_id,i]: continue
			var resident=g.household.tenants.get(who)
			if resident and resident.busy: continue
			var zone=resident.block_zone if resident else g.friends.location[who]
			# Prefer local specialists, then rotate to those with fewer wages.
			if zone!=plot[1] and g.layout.station(zone)<0: continue
			var score=80*int(zone==plot[1])+64*int(Pay.TRADE[who]==i)-earned[who]
			if LIKES[who]==store.menu(i): score+=32
			if balance(who)<10: score+=20
			if not preferred.has(who): preferred[who]=application(g,who)
			if preferred[who]==j: score+=24
			if rent_days[who]>=GRACE and resident and not resident.sharing:
				score+=mini(50,maxi(0,resident.block[resident.level][Map.Flats.RATE]-balance(who)))
			if planned.has(who) and not preview: score+=1e14
			if score>best_score:
				best=who
				best_score=score
		if best<0: continue
		if preview:
			departures[best]=[store.branch_id,i]
			funds-=store.rate(i,best)*8
			continue
		var wage=store.hire(i,best,8,g.coins,g.day,true)
		if wage:
			g.coins-=wage
			funds-=wage
			count+=1
			wages+=wage
	if not preview: departures.clear()
	if count: g.ui.notify("早班开工啦   ·   %d 家店发放工资 %d 金币"%[count,wages])
	return count>0
