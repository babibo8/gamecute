extends RefCounted

# All timers are in game hours. Each resident brings one trade to the village.
const Map=preload("res://game/layout.gd")
const Payroll=preload("res://game/payroll.gd")
var team=Payroll.new()
var receipts_changed=false
const SHOPS=["草莓烘焙屋","山谷花铺","星光书屋","松果咖啡馆","暖暖面馆","橡木家具店"]
const PLACES=["莓果镇","风铃谷","月见湖"]
const GOODS=["草莓塔","雏菊束","星图册","榛果拿铁","汤面","软绒扶手椅"]
const JOBS=[1,4,5]
const GIFTS=["小莓夜灯","雏菊花车","星月挂饰"]
const COSTS=[160,230,320,210,260,360]
const PRICES=[48,65,85,26,38,112]
const MAX_LEVEL=3
const CAP=12
const REQUESTS=[[1,3,4,5,2],[4,5,1,3,2],[5,2,3,4,1]]
const LETTERS=["","想吃一颗甜甜的草莓。","可以帮我掖一下被角吗？","想读窗边那本故事书。","陪我给小花浇点水吧。","想看看窗外的雪。"]
const NOTES=["第一炉草莓塔，给房东留了一块。","第一朵小雏菊，送给房东。","今晚最亮的星星，我画进了书里。"]
const KEYS=["bond","ready","claimed_day","stock","cooldown","level","batch","remaining","sold","served","tips","position","decor","requested","quoted","supplies"]
var bond=[0,0,0]
var ready=[false,false,false]
var claimed_day=[0,0,0]
var stock=[0,0,0]
var cooldown=[0.,0.,0.]
var level=[0,0,0]
var quoted=[0,0,0]
var supplies=[0,0,0]
var batch=[0,0,0]
var remaining=[0.,0.,0.]
var sold=[0,0,0]
var served=[0,0,0]
var tips=[0,0,0]
var position=[1,1,1]
var decor=[-1,-1,-1]
var ledger=[]
# Requests are credited only after the resident performs the requested action.
var requested=[-1,-1,-1]
var active=[0.,0.,0.]
var produced=[false,false,false]
var last=[-1,-1,-1]

const Economy=preload("res://game/economy.gd")
const STOCK_FIELDS=["level","stock","prepaid","batch","quoted","supplies","remaining","sold","served","tips"]
var prepaid=[0,0,0]
var daily=[false,false,false]
var local_units=[0,0,0]
var local_sales=[0,0,0]
var money=Economy.new()
var branches={}
var branch_id=0
var trade=-1
# Branches have one active register. The first three registers on the
# root Town still belong to the original tenant shops.
var category=-1

func menu(i):
	return category if branch_id else i

func material(i):
	return Payroll.MATERIAL[menu(i)]

func rate(i,who):
	return Payroll.WAGE[who]+money.grade(who,menu(i))+money.chapters.titles[who][menu(i)]

func _init():
	money.desks[0]=team

func title(i):
	return SHOPS[menu(i)]+(" · %d号店"%branch_id if branch_id else " · 总店")

func outlet(plot):
	return self if plot.size()==3 else branches.get(plot[3])

func prepare_branch(plot):
	var local=get_script().new()
	local.branch_id=plot[3]
	local.category=Map.STORES.find(plot[0])
	local.trade=local.category%3
	local.money=money
	local.bond=bond
	local.ledger=ledger
	return local

func register(local):
	branches[local.branch_id]=local
	money.desks[local.branch_id]=local.team

func has_store():
	return not branches.is_empty() or level.max()>0

func report_all(i,day=0):
	var row=team.report(i,day)
	for local in branches.values():
		if i>=0 and i!=local.category: continue
		var extra=local.team.report(local.trade,day)
		for key in row.size(): row[key]+=extra[key]
	return row

func pack_branch():
	var i=trade
	var data={"id":branch_id,"trade":category,"daily":daily[i],"local_units":local_units[i],"local_sales":local_sales[i],"since":team.since,"totals":team.report(i),"days":[]}
	for key in STOCK_FIELDS: data[key]=get(key)[i]
	for key in ["worker","hours","prep","auto_sell"]: data[key]=team.get(key)[i]
	for day in team.days: data.days.append([day,team.report(i,day)])
	return data

func load_branch(row):
	var i=trade
	if row.get("trade")!=category or not row.get("level") in [1,2,3]: return false
	for key in STOCK_FIELDS:
		var value=row.get(key)
		if not (value is int or (key=="remaining" and value is float)) or value<0 or value>1e12: return false
		get(key)[i]=value
	daily[i]=row.get("daily")==true
	if row.get("local_units") is int: local_units[i]=clampi(row.local_units,0,sold[i])
	if row.get("local_sales") is int: local_sales[i]=maxi(0,row.local_sales)
	if stock[i]>CAP or prepaid[i]>stock[i] or batch[i]>4 or served[i]>batch[i]: return false
	if not team.valid_row(row.get("totals")) or not row.get("since") is int: return false
	team.totals[i]=row.totals.duplicate()
	team.since=row.since
	if not row.get("days") is Array or row.days.size()>7: return false
	for entry in row.days:
		if not entry is Array or entry.size()!=2 or not entry[0] is int or not team.valid_row(entry[1]): return false
		team.days[entry[0]]=[Payroll.EMPTY.duplicate(),Payroll.EMPTY.duplicate(),Payroll.EMPTY.duplicate()]
		team.days[entry[0]][i]=entry[1].duplicate()
	var who=row.get("worker")
	if who is int and who>=0 and who<Payroll.PEOPLE.COUNT and not money.busy(who):
		if not (row.get("hours") is int or row.get("hours") is float) or not (row.hours>0 and row.hours<=8): return false
		if not (row.get("prep") is int or row.get("prep") is float) or not (row.prep>=0 and row.prep<=1): return false
		team.worker[i]=who
		team.hours[i]=float(row.hours)
		team.prep[i]=float(row.prep)
		team.auto_sell[i]=row.get("auto_sell")==true
	return true

func bind_layout(layout,cfg):
	layout.branches=branches
	var saved={}
	var records=cfg.get_value("commerce","branches",[])
	if records is Array:
		for row in records:
			if row is Dictionary and row.get("id") is int: saved[row.id]=row
	for j in range(4,layout.plots.size()):
		var plot=layout.plots[j]
		if plot[0] not in Map.STORES: continue
		var local=prepare_branch(plot)
		if saved.has(plot[3]):
			if local.load_branch(saved[plot[3]]): register(local)
		elif not cfg.has_section("commerce") and not cfg.has_section("postcard") and level[local.trade]>0:
			# Legacy copies shared opening status. Never clone money or goods.
			local.level[local.trade]=level[local.trade]
			register(local)

func restock(i,count,coins,day):
	if not level[i] or count<=0 or stock[i]+count>CAP: return 0
	var cost=count*material(i)
	if coins<cost: return 0
	stock[i]+=count
	prepaid[i]+=count
	team.record(i,day,Payroll.COST,cost)
	log_entry(day,title(i)+"进货  −%d"%cost)
	return cost

func materials(i,count):
	return maxi(0,count-prepaid[i])*material(i)

func consume(i,count):
	var cost=materials(i,count)
	prepaid[i]=maxi(0,prepaid[i]-count)
	stock[i]-=count
	return cost

func write(cfg):
	money.write(cfg)
	money.village.write(cfg)
	for key in ["prepaid","daily","local_units","local_sales"]:
		cfg.set_value("commerce",key,get(key).duplicate())
	cfg.set_value("commerce","branches",branches.values().map(func(t): return t.pack_branch()))
	team.write(cfg)
	for key in KEYS: cfg.set_value("town",key,get(key).duplicate())
	cfg.set_value("town","ledger",ledger.duplicate())

func restore(cfg):
	for key in KEYS:
		var saved=cfg.get_value("town",key,[])
		if saved is Array and saved.size()==3: set(key,saved.duplicate())
	team.restore(cfg,level)
	money.restore(cfg)
	money.village.restore(cfg)
	for key in ["prepaid","daily","local_units","local_sales"]:
		var values=cfg.get_value("commerce",key,[])
		if not values is Array or values.size()!=3: continue
		for i in 3:
			if key=="daily": daily[i]=values[i]==true
			elif values[i] is int:
				var limit=stock[i] if key=="prepaid" else (sold[i] if key=="local_units" else 1000000000000)
				get(key)[i]=clampi(values[i],0,limit)
	ledger=cfg.get_value("town","ledger",[]).duplicate()

func log_entry(day,text):
	ledger.push_front(money.village.date(day)+"    "+text)
	if ledger.size()>6: ledger.pop_back()

func wish(i):
	return REQUESTS[i][bond[i]%REQUESTS[i].size()]

func reward(i):
	return 90+10*mini(6,bond[i])

func claim(i,day):
	if not ready[i] or claimed_day[i]==day: return 0
	var pay=reward(i)
	claimed_day[i]=day
	bond[i]+=1
	ready[i]=false
	if bond[i]==1 and decor[i]==-1: decor[i]=i
	log_entry(day,["奶芙","栗栗","星眠"][i]+"的谢礼    +%d"%pay)
	return pay

func price(i):
	return COSTS[menu(i)]*(level[i]+1)

func upgrade(i,coins,tenants,day=1):
	if (menu(i)<3 and i>=tenants) or level[i]>=MAX_LEVEL or batch[i]>0 or coins<price(i): return 0
	var cost=price(i)
	team.record(i,day,Payroll.BUILD,cost)
	level[i]+=1
	return cost

func hire(i,who,duration,coins,day,automatic=true):
	if who<0 or who>=Payroll.PEOPLE.COUNT or i<0 or i>=3 or level[i]==0 or money.busy(who): return 0
	if money.chapters.retired[who] or money.village.unavailable(who,day): return 0
	var wage=team.hire(i,who,duration,coins,day,automatic,rate(i,who))
	if wage>0:
		money.earned[who]+=wage
		money.record(day,who,title(i),wage)
		log_entry(day,title(i)+" · "+Payroll.PEOPLE.NAMES[who]+"工资  −%d"%wage)
	return wage

func quantity(i):
	return mini(stock[i],level[i]+1)

func sales(i,n):
	var base=PRICES[menu(i)]+(level[i]-1)*18+mini(bond[i],5)*3
	return n*roundi(base*money.village.PRICING[money.village.site(self,i).price]/100.)

func start(i):
	if not level[i] or team.worker[i]<0 or batch[i]>0 or stock[i]<=0: return false
	served[i]=0
	tips[i]=0
	batch[i]=quantity(i)
	quoted[i]=sales(i,batch[i])
	supplies[i]=consume(i,batch[i])
	remaining[i]=.75+.25*batch[i]
	return true

# Direct wallet purchases must not advance a guest already at the counter.
func counter_units(i):
	return sold[i]-local_units[i]-money.village.site(self,i).extra

func customer(i):
	return (i+1+(counter_units(i)+served[i])%2)%3

func preference(i):
	return (i*7+level[i]+(counter_units(i)+served[i])*2)%3

func serve(i,pick):
	if not batch[i] or remaining[i]<=0 or served[i]>=batch[i]: return -1
	var bonus=12+level[i]*4 if preference(i)==pick else 0
	var s=money.village.site(self,i)
	s.rep=clampi(s.rep+(2 if bonus else -1),20,100)
	tips[i]+=bonus
	served[i]+=1
	if served[i]==batch[i]: remaining[i]=0.
	return bonus

func goods_value(i):
	# Old saves can contain an already posted batch with no input costs.
	return quoted[i] if quoted[i]>0 else sales(i,batch[i])

func proceeds(i):
	return goods_value(i)+tips[i]-supplies[i]

func collect(i,day):
	if batch[i]<=0 or remaining[i]>0.: return 0
	var pay=proceeds(i)
	team.record(i,day,Payroll.SALES,goods_value(i))
	team.record(i,day,Payroll.TIPS,tips[i])
	team.record(i,day,Payroll.COST,supplies[i])
	team.record(i,day,Payroll.UNITS,batch[i])
	quoted[i]=0
	supplies[i]=0
	tips[i]=0
	served[i]=0
	sold[i]+=batch[i]
	batch[i]=0
	log_entry(day,title(i)+"净收款    +%d"%pay)
	return pay

# Split at each preparation, checkout and shift boundary so acceleration
# cannot skip wages, create extra stock, or duplicate a receipt.
func advance(hours,day=1):
	var payout=0
	for local in branches.values():
		if local.team.worker[local.trade]<0 and not local.remaining[local.trade]: continue
		payout+=local.advance(hours,day)
		if local.receipts_changed:
			receipts_changed=true
			local.receipts_changed=false
	for i in 3:
		cooldown[i]=maxf(0.,cooldown[i]-hours)
		var left=hours
		while left>0. and team.worker[i]>=0:
			if team.auto_sell[i] and batch[i]>0 and remaining[i]==0.:
				payout+=collect(i,day)
				receipts_changed=true
			if team.auto_sell[i] and batch[i]==0 and stock[i]>0:
				if team.hours[i]+.000001>=.75+.25*quantity(i): start(i)
			if team.prep[i]<=0.: team.prep[i]=team.interval(i,money.grade(team.worker[i],menu(i)))
			var dt=minf(left,minf(team.hours[i],team.prep[i]))
			if remaining[i]>0.: dt=minf(dt,remaining[i])
			left-=dt
			money.learn(team.worker[i],menu(i),dt)
			team.hours[i]-=dt
			team.prep[i]-=dt
			remaining[i]=maxf(0.,remaining[i]-dt)
			if team.prep[i]<.000001:
				stock[i]=mini(CAP,stock[i]+1)
				team.prep[i]=team.interval(i,money.grade(team.worker[i],menu(i)))
			if team.auto_sell[i] and batch[i]>0 and remaining[i]<.000001:
				remaining[i]=0.
				payout+=collect(i,day)
				receipts_changed=true
			if team.hours[i]<.000001:
				var name=Payroll.PEOPLE.NAMES[team.worker[i]]
				money.returns[team.worker[i]]=[branch_id,i,-1]
				money.village.finish_shift(self,i,team.worker[i],day)
				team.release(i)
				log_entry(day,name+"结束了"+title(i)+"的班次")
				receipts_changed=true
		# Honouring an order posted before closing is allowed. The owner
		# collects it manually after the employee leaves.
		remaining[i]=maxf(0.,remaining[i]-left)
	return payout

func order(i,a):
	requested[i]=a
	active[i]=0.
	produced[i]=false

func observe(i,action,hours,day):
	if last[i]!=action:
		active[i]=0.
		last[i]=action
		produced[i]=false
	active[i]+=hours
	if action==0 or active[i]<.065: return ""
	var event=""
	if action==JOBS[i] and not produced[i] and cooldown[i]==0. and stock[i]<CAP:
		stock[i]+=1
		cooldown[i]=.6
		produced[i]=true
		event=GOODS[i]+" +1"
	if requested[i]==action:
		requested[i]=-1
		if action==wish(i) and claimed_day[i]!=day and not ready[i]:
			ready[i]=true
			event+=("   ·   " if event else "")+"心愿完成，去信箱收谢礼吧"
	return event

func has_mail(day,tenants):
	for i in tenants:
		if claimed_day[i]!=day: return true
	return false
