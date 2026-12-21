extends RefCounted

# A district may have several entrances. They share one licence, calendar and
# register. Closing the last entrance preserves upgrades and suspends trading.
const Map=preload("res://game/layout.gd")
const Temper=preload("res://game/temperament.gd")
const People=preload("res://game/travellers.gd")
const TITLE=["森林草莓节","海底水族馆","云端游乐园"]
const FEATURE=["草莓塔大赛","鲸鲨巡游","星光夜场"]
const PRICES=[0,4,8,12]
const SLOTS=[10,15,20]
const COST=[0,140,260]
const NEED=[0,6,18]
const BADGE=["草莓花","珍珠贝","星光轮"]
const PREF=[1,2,0,0,1]
const KEYS=["level","tariff","stamp","turn","totals","book"]
# Each row holds visits, rail passengers, gross admissions, residents' ticket
# spending, linked shop sales, room sales, operating costs and paid bookings.
enum { VISITS, RAIL, GATE, LOCAL, SHOP, ROOMS, EXPENSE, BEDS }
var level=[0,0,0]
var tariff=[1,1,1]
var stamp=[0,0,0]
var turn=[0,0,0]
var totals=[]
var book=[[],[],[]]

func _init():
	for z in 3: totals.append(empty())

func empty():
	return [0,0,0,0,0,0,0,0]

func plot(g,z):
	return g.layout.plots.find_custom(func(p):return p[0]==Map.SIGHT+z and p[1]==z)

func active(g,z):
	return level[z]>0 and plot(g,z)>=0

func rated():
	var n=0
	for row in totals: n+=row[VISITS]
	return n

func rank_name():
	var n=rated()
	if n>=100 and level.min()>=2: return "星光度假城"
	if n>=36 and level.min()>0: return "三地旅行城"
	if n>=12: return "人气小镇"
	return "旅行小村"

func advance_hint():
	if rated()<12: return "接待 %d 人升为人气小镇"%(12-rated())
	if level.min()==0 or rated()<36: return "开放三地并累计接待 36 人"
	if level.min()<2 or rated()<100: return "三地升到二级并接待 100 人"
	return "最高城市称号已达成"

func theme(day,z):
	return (day-1)%3==z

func attraction(g,z):
	if not active(g,z): return 0
	return maxi(1,level[z]+int(theme(g.day,z))*2+int(stamp[z]==g.day)+int(stamp.min()==g.day)+1-tariff[z])

func open_site(g,z):
	if g.visiting or z not in range(3): return "无法建设"
	var grade=level[z]
	var missing=plot(g,z)<0
	var restore=missing and grade>0
	if not restore:
		if grade>=3: return "景点已满级"
		if totals[z][VISITS]<NEED[grade]: return "再接待 %d 位游客即可扩建"%(NEED[grade]-totals[z][VISITS])
		if g.coins<COST[grade]: return "还差 %d 金币"%(COST[grade]-g.coins)
	if missing:
		var m=g.layout
		var kind=Map.SIGHT+z
		var spot=m.free_site(z,[Vector2(136,724),Vector2(191,697),Vector2(247,503)][z],kind)
		if spot==null: return "没有足够空地，请先在世界地图扩地或移开建筑"
		var old=m.zone
		m.zone=z
		var placed=m.put(kind,spot)
		m.zone=old
		if not placed: return "此处无法建设，请在地图上选址"
	if not restore:
		g.coins-=COST[grade]
		level[z]+=1
	var result=TITLE[z]+("恢复营业" if restore else "开园啦" if grade==0 else "升级至 %d 级"%level[z])
	g.town.log_entry(g.day,result)
	g.save()
	return result

func collect(g,z):
	if g.visiting or not active(g,z) or stamp[z]==g.day: return false
	stamp[z]=g.day
	g.town.log_entry(g.day,"集章 · "+BADGE[z]+("  三地集齐" if stamp.min()==g.day else ""))
	g.save()
	return true

func total_today(g,z):
	var rows=book[z]
	return rows[0][1] if rows and rows[0][0]==g.day else empty()

func post(g,z,entry):
	var rows=book[z]
	if not rows or rows[0][0]!=g.day:
		rows.push_front([g.day,empty()])
		if rows.size()>7: rows.pop_back()
	for k in entry.size():
		totals[z][k]+=entry[k]
		rows[0][1][k]+=entry[k]

func likes(who,z):
	return PREF[Temper.KIND[who]]==z

# Prefer the most appealing train leaving from home at the same hour.
func choice(g,who,src,hour=-1):
	if hour<0: hour=int(g.hour)
	var selected=-1
	var best=0
	for i in 3:
		var l=g.trains.lines[i]
		var route=g.trains.ends(i)
		if route[0]!=src or not l.level or g.trains.trips[i]: continue
		if hour not in g.trains.HOURS.slice(0,l.frequency): continue
		var z=route[1]
		var value=attraction(g,z)
		if not value or g.town.money.balance(who)<g.trains.FARES[l.fare]+PRICES[tariff[z]]: continue
		value+=4*int(likes(who,z))
		if value>best:
			best=value
			selected=i
	return selected

func enter(g,z,who):
	if g.visiting or not active(g,z): return ""
	var price=PRICES[tariff[z]]
	var bank=g.town.money
	if bank.balance(who)<price: return ""
	if price:
		bank.spent[who]+=price
		bank.record(g.day,who,TITLE[z],-price)
		g.coins+=price
	post(g,z,[1,1,price,price,0,0,0,0])
	g.journey.entered(who,z)
	var state=g.household.progress.get(who)
	if state and likes(who,z): state.mood=minf(100.,state.mood+5.)
	return ["尝了草莓塔","看了鲸鲨","坐了摩天轮"][z]

func advice(g,z):
	if not active(g,z): return "开园后旅行团会在本地购物、寻找住宿"
	var shop="请开店并安排员工"
	for pair in g.trains.shops(g,z):
		var t=pair[0]
		var k=pair[1]
		if t.team.worker[k]<0 or not t.team.auto_sell[k]: continue
		if t.stock[k]>0:
			shop="商店有货"
			break
		shop="商店缺货，请补货"
	var room="请安排酒店前台"
	for p in g.layout.plots:
		if p[1]!=z or not Map.Hotel.built(p) or p[3].staff[0]<0: continue
		var h=p[3]
		if h.guests.size()+h.pals.size()>=Map.Hotel.CAP[h.level]:
			room="客房已满"
		elif h.guests.size()>=Map.Hotel.demand(h,g.day,z,attraction(g,z)):
			room="客源不足，试试调低房价"
		else:
			room="酒店可接待"
			break
	return shop+"   ·   "+room

# Visiting groups come from other planets. They use real stock and spare
# beds. Shop and hotel revenue is recorded by their registers exactly once.
func excursion(g,z):
	var appeal=attraction(g,z)
	var guests=clampi(appeal+int(int(g.hour)==15),1,9)
	var entry=empty()
	entry[VISITS]=guests
	entry[GATE]=guests*PRICES[tariff[z]]
	entry[EXPENSE]=mini(g.coins+entry[GATE],level[z]+1)
	g.coins+=entry[GATE]-entry[EXPENSE]
	var outlets=g.trains.shops(g,z)
	for j in outlets.size():
		var pair=outlets[(g.day+int(g.hour)+j)%outlets.size()]
		var t=pair[0]
		var k=pair[1]
		if t.team.worker[k]<0 or not t.team.auto_sell[k] or t.stock[k]<=0: continue
		var n=mini(t.stock[k],ceili(guests/3.))
		entry[SHOP]=t.sales(k,n)
		g.coins+=g.town.money.village.sale(t,k,n,g.day,false)
		g.town.money.village.site(t,k).tourist+=n
		break
	for j in range(4,g.layout.plots.size()):
		var p=g.layout.plots[j]
		if p[1]!=z or not Map.Hotel.built(p) or p[3].staff[0]<0: continue
		if Map.Hotel.book(g,j,0,TITLE[z])=="":
			entry[ROOMS]=p[3].price
			entry[BEDS]=1
			break
	post(g,z,entry)
	g.town.log_entry(g.day,"%s  %d 人 · 门票 +%d  运营 −%d"%[TITLE[z],guests,entry[GATE],entry[EXPENSE]])

func hourly(g):
	if g.visiting or int(g.hour) not in SLOTS: return false
	var key=g.day*24+int(g.hour)
	var changed=false
	for z in 3:
		if turn[z]>=key or not active(g,z): continue
		turn[z]=key
		excursion(g,z)
		changed=true
	return changed

func write(cfg):
	if not level.max(): return
	for key in KEYS: cfg.set_value("city",key,get(key).duplicate(true))

func valid_entry(a):
	if not a is Array or a.size()!=8 or not a.all(func(v):return v is int and v>=0 and v<=1e12): return false
	return a[RAIL]<=a[VISITS] and a[LOCAL]<=a[GATE] and a[LOCAL]<=12*a[RAIL] and a[GATE]-a[LOCAL]<=12*(a[VISITS]-a[RAIL]) and a[BEDS]<=a[VISITS]-a[RAIL] and a[ROOMS]>=24*a[BEDS] and a[ROOMS]<=84*a[BEDS]

func valid(g):
	for key in KEYS:
		var a=get(key)
		if not a is Array or a.size()!=3: return false
	for z in 3:
		for n in [level[z],tariff[z],stamp[z],turn[z]]:
			if not n is int or n<0: return false
		if level[z]>3 or tariff[z]>3 or stamp[z]>g.day or turn[z]>24*g.day+int(g.hour): return false
		if not valid_entry(totals[z]) or not book[z] is Array or book[z].size()>7: return false
		if not level[z] and (stamp[z] or turn[z] or totals[z]!=empty() or book[z]): return false
		if level[z] and totals[z][VISITS]<NEED[level[z]-1]: return false
		var last=g.day+1
		var sum=empty()
		for row in book[z]:
			if not row is Array or row.size()!=2 or not row[0] is int or row[0]<1 or row[0]>=last or not valid_entry(row[1]): return false
			last=row[0]
			for k in sum.size(): sum[k]+=row[1][k]
		for k in sum.size():
			if sum[k]>totals[z][k] or (book[z].size()<7 and sum[k]!=totals[z][k]): return false
	return true

func restore(g,cfg):
	if not cfg.has_section("city"): return
	var copy=get_script().new()
	for key in KEYS: copy.set(key,cfg.get_value("city",key,null))
	if copy.valid(g):
		for key in KEYS: set(key,copy.get(key))
