extends RefCounted

const Day=preload("res://game/daily.gd")
const Map=preload("res://game/layout.gd")
const TEA=6
const READ=7
const THANKS=[
	"草莓塔的最后一颗莓，我留给你了。","昨天那束雏菊，今天又开了一朵！",
	"我照着星图找到了屋顶那颗星。","杯子洗好啦，里面还闻得到榛果香。",
	"昨晚做梦，我又吃了一碗面。","新椅子太舒服，我差点睡在上面。",
	"昨天那壶茶好香，下次换我来泡。","书签还夹在那里，下次接着读吧。"]
# One shared moment per day. Only the outcome is durable. A pending
# invitation never reserves inventory, coins or an actor across a reload.
var date=0
var friend=-1
var memory=-1
var opened=0

func restore(g,cfg):
	var row=cfg.get_value("daybook","moment",[])
	if row is Array and row.size()==3 and row.all(func(x): return x is int):
		if row[0]>0 and row[0]<=g.day and row[1] in range(Day.BASE+g.tenants) and row[2] in range(THANKS.size()):
			date=row[0]
			friend=row[1]
			memory=row[2]
	var n=cfg.get_value("daybook","opened",0)
	if n is int and n in range(g.day+1): opened=n

func write(cfg):
	cfg.set_value("daybook","moment",[date,friend,memory] if date else [])
	cfg.set_value("daybook","opened",opened)

func has_letter(g):
	return date==g.day-1 and date>opened and g.hour>=6.

func available(g,i):
	return date<g.day and free_now(g,i)

func free_now(g,i):
	if g.visiting or g.hour<6. or g.hour>=22.: return false
	if i<Day.BASE:
		var bank=g.town.money
		return g.social.can_meet(g,i) and not bank.village.unavailable(i,g.day) and g.trains.passenger_line(i)<0
	if i>=Day.BASE+g.tenants or g.daily.occupied(g,i) or g.daily.action(i) or g.daily.resting(i): return false
	var pet=g.pets[i-Day.BASE]
	return g.town.requested[i-Day.BASE]<0 and pet.visible and pet.rest<.1 and pet.goal!=2 and ("journal" not in pet or not pet.journal.night(pet.idx,g.hour))

func quote(g,i,t,k):
	var bank=g.town.money
	if g.hour<8. or i>=Day.BASE or bank.last_day[i]>=g.day or not t.level[k]: return {}
	var item=t.menu(k)
	if item==5 and bank.chairs[i]: return {}
	var price=t.sales(k,1)
	if price+g.community.reserve(g,i)>bank.balance(i): return {}
	var supply=t.material(k) if t.stock[k]==0 else 0
	if supply>g.coins: return {}
	return {"who":i,"shop":t.branch_id,"trade":k,"item":item,"price":price,
		"supply":supply,"cost":supply if supply else t.materials(k,1),"day":g.day}

func invite(g):
	if date>=g.day or g.visiting or g.hour<6. or g.hour>=22.: return {}
	var bank=g.town.money
	var best={}
	var score=0
	var shops=[]
	for plot in g.layout.plots:
		if plot[0] not in Map.STORES: continue
		var t=g.town.outlet(plot)
		if t: shops.append([t,Map.STORES.find(plot[0])%3,plot[1]])
	if shops and g.hour>=8.:
		for j in Day.BASE:
			var i=(j+g.day)%Day.BASE
			if bank.last_day[i]>=g.day or bank.balance(i)<=0 or not available(g,i): continue
			var d=g.household.progress.get(i)
			for shop in shops:
				if bank.home_region(g,i)!=shop[2]: continue
				var item=shop[0].menu(shop[1])
				var interest=4*int(item==bank.desired(i))
				if item==0 and 14.<=g.hour and g.hour<17.: interest+=2
				if d and d.full<55 and item in [0,4]: interest+=8
				if d and d.energy<45 and item==3: interest+=6
				if not interest: continue
				interest+=int(shop[0].stock[shop[1]]>0)+int(i!=friend)
				if interest<=score: continue
				var order=quote(g,i,shop[0],shop[1])
				if order:
					best=order
					score=interest
	if best: return best
	# Give the loneliest resident first pick, rotating ties between days.
	var need=-INF
	for j in g.tenants:
		var i=Day.BASE+(j+g.day)%g.tenants
		if not available(g,i): continue
		var weight=100-g.daily.company[i]+(12 if i!=friend else 0)
		if weight>need:
			need=weight
			best={"who":i,"item":TEA if g.pets[i-Day.BASE].needs.x<60 or (g.day+i)%2 else READ,"day":g.day}
	return best

func respond(g,offer,choice):
	if not offer or offer.day!=g.day or not available(g,offer.who): return false
	var i=offer.who
	if choice<TEA:
		if not offer.has("shop"): return false
		# Re-check the exact outlet, budget, availability and quoted margin.
		if offer!=invite(g) or choice!=offer.item: return false
		var t=g.town if offer.shop==0 else g.town.branches.get(offer.shop)
		var k=offer.trade
		if offer.supply:
			var paid=t.restock(k,1,g.coins,g.day)
			if not paid: return false
			g.coins-=paid
		g.coins+=g.town.money.purchase(g,i,t,k)
	elif choice in [TEA,READ]:
		g.daily.boost(g,i,15 if choice==TEA else 0,4 if choice==TEA else 12,10)
		g.daily.company[i]=mini(100,g.daily.company[i]+25)
		g.daily.note(g,i,"和房东一起喝了茶" if choice==TEA else "和房东读完一篇小故事")
	else: return false
	date=g.day
	friend=i
	memory=choice
	g.save()
	return true
