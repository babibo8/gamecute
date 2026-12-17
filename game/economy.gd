extends RefCounted

# One labour market across all three regions. It owns payroll references only,
# so outlets can share it without retaining their parent Town.
const Pay=preload("res://game/payroll.gd")
var desks={}
var earned=[0,0,0,0,0,0,0,0,0]
var spent=[0,0,0,0,0,0,0,0,0]
var last_day=[0,0,0,0,0,0,0,0,0]
var recent=[]

func balance(who):
	return earned[who]-spent[who]

func workplace(who):
	for id in desks:
		var i=desks[id].worker.find(who)
		if i>=0: return [i,id]
	return []

func busy(who):
	return not workplace(who).is_empty()

func workers():
	var result=[]
	for desk in desks.values(): result.append_array(desk.worker)
	return result

func record(day,who,store,amount):
	recent.push_front([day,who,store,amount])
	if recent.size()>12: recent.pop_back()

func write(cfg):
	for key in ["earned","spent","last_day","recent"]:
		cfg.set_value("commerce",key,get(key).duplicate(true))

func restore(cfg):
	for key in ["earned","spent","last_day"]:
		var row=cfg.get_value("commerce",key,[])
		if row is Array and row.size()==9 and row.all(func(x): return x is int and x>=0):
			set(key,row.duplicate())
	for i in 9: spent[i]=mini(spent[i],earned[i])
	var events=cfg.get_value("commerce","recent",[])
	if events is Array:
		for row in events.slice(0,12):
			if row is Array and row.size()==4 and row[0] is int and row[1] is int and row[1]>=0 and row[1]<9 and row[2] is String and row[2].length()<30 and row[3] is int:
				recent.append(row.duplicate())

# At most one purchase per spirit per day. A posted order is already
# reserved, so only spare shelf stock may be sold to a local customer.
func shop(g,hour):
	if hour<8 or hour>21: return 0
	var payout=0
	var choices=[]
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if plot[0] not in [1,2,3]: continue
		var t=g.town.outlet(plot)
		var i=plot[0]-1
		if t and t.team.worker[i]>=0 and t.team.auto_sell[i] and t.stock[i]>0:
			choices.append([t,i,plot[1]])
	if choices.is_empty(): return 0
	for k in 9:
		var who=(hour+g.day+k)%9
		if last_day[who]>=g.day or balance(who)<=0 or busy(who): continue
		var resident=g.household.tenants.get(who)
		if resident and (resident.busy or resident.goal==g.household.NAP): continue
		var region=resident.block_zone if resident else g.friends.location[who]
		var best=null
		var score=-1
		for option in choices:
			var t=option[0]
			var i=option[1]
			if not t.stock[i] or balance(who)<t.sales(i,1): continue
			if option[2]!=region and g.layout.station(region)<0: continue
			var weight=4*int(region==option[2])+2*int(Pay.TRADE[who]==i)
			if resident and resident.data.full<55 and i==0: weight+=6
			if weight>score:
				best=option
				score=weight
		if not best: continue
		var store=best[0]
		var trade=best[1]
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
		payout+=price-cost
		var title=store.title(trade)
		record(g.day,who,title,-price)
		var msg="在%s买了%s  −%d"%[title,store.GOODS[trade],price]
		g.town.log_entry(g.day,Pay.PEOPLE.NAMES[who]+"消费  +%d"%(price-cost))
		if resident:
			if trade==0: resident.data.full=minf(100.,resident.data.full+22.)
			resident.data.mood=minf(100.,resident.data.mood+12.)
			g.household.note(resident,g,msg)
		g.ui.notify(Pay.PEOPLE.NAMES[who]+msg)
	return payout

# Optional morning shift. Never replace an active worker or settle an
# outstanding manual order on behalf of the player.
func morning(g):
	var count=0
	var wages=0
	for plot in g.layout.plots:
		if plot[0] not in [1,2,3]: continue
		var store=g.town.outlet(plot)
		var i=plot[0]-1
		if not store or not store.daily[i] or not store.level[i]: continue
		if store.team.worker[i]>=0 or store.batch[i]: continue
		var best=-1
		var best_score=-1e20
		for who in 9:
			if busy(who) or Pay.WAGE[who]*8>g.coins: continue
			var resident=g.household.tenants.get(who)
			if resident and resident.busy: continue
			var zone=resident.block_zone if resident else g.friends.location[who]
			# Prefer local specialists, then rotate to those with fewer wages.
			var score=80*int(zone==plot[1])+64*int(Pay.TRADE[who]==i)-earned[who]
			if score>best_score:
				best=who
				best_score=score
		if best<0: continue
		var wage=store.hire(i,best,8,g.coins,g.day,true)
		if wage:
			g.coins-=wage
			count+=1
			wages+=wage
	if count: g.ui.notify("早班开工啦   ·   %d 家店发放工资 %d 金币"%[count,wages])
	return count>0
