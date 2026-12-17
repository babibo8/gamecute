extends RefCounted

# All timers are in game hours. Each resident brings one trade to the village.
const SHOPS=["草莓烘焙屋","山谷花铺","星光书屋"]
const PLACES=["莓果镇","风铃谷","月见湖"]
const GOODS=["草莓塔","雏菊束","星图册"]
const JOBS=[1,4,5]
const GIFTS=["小莓夜灯","雏菊花车","星月挂饰"]
const COSTS=[160,230,320]
const PRICES=[48,65,85]
const MAX_LEVEL=3
const CAP=12
const REQUESTS=[[1,3,4,5,2],[4,5,1,3,2],[5,2,3,4,1]]
const LETTERS=["","想吃一颗甜甜的草莓。","可以帮我掖一下被角吗？","想读窗边那本故事书。","陪我给小花浇点水吧。","想看看窗外的雪。"]
const NOTES=["第一炉草莓塔，给房东留了一块。","第一朵小雏菊，送给房东。","今晚最亮的星星，我画进了书里。"]
const KEYS=["bond","ready","claimed_day","stock","cooldown","level","batch","remaining","sold","served","tips","position","decor"]
var bond=[0,0,0]
var ready=[false,false,false]
var claimed_day=[0,0,0]
var stock=[0,0,0]
var cooldown=[0.,0.,0.]
var level=[0,0,0]
var batch=[0,0,0]
var remaining=[0.,0.,0.]
var sold=[0,0,0]
var served=[0,0,0]
var tips=[0,0,0]
var position=[1,1,1]
var decor=[-1,-1,-1]
var ledger=[]
var last_rent=0
# Requests are credited only after the resident performs the requested action.
var requested=[-1,-1,-1]
var active=[0.,0.,0.]
var produced=[false,false,false]
var last=[-1,-1,-1]

func write(cfg):
	for key in KEYS: cfg.set_value("town",key,get(key).duplicate())
	cfg.set_value("town","ledger",ledger.duplicate())
	cfg.set_value("town","last_rent",last_rent)

func restore(cfg):
	for key in KEYS:
		var saved=cfg.get_value("town",key,[])
		if saved is Array and saved.size()==3: set(key,saved.duplicate())
	ledger=cfg.get_value("town","ledger",[]).duplicate()
	last_rent=cfg.get_value("town","last_rent",0)

func log_entry(day,text):
	ledger.push_front("冬 %d 日    %s"%[day,text])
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
	return COSTS[i]*(level[i]+1)

func upgrade(i,coins,tenants):
	if i>=tenants or level[i]>=MAX_LEVEL or batch[i]>0 or coins<price(i): return 0
	var cost=price(i)
	level[i]+=1
	return cost

func quantity(i):
	return mini(stock[i],level[i]+1)

func sales(i,n):
	return n*(PRICES[i]+(level[i]-1)*18+mini(bond[i],5)*3)

func start(i):
	if not level[i] or batch[i]>0 or stock[i]<=0: return false
	served[i]=0
	tips[i]=0
	batch[i]=quantity(i)
	stock[i]-=batch[i]
	remaining[i]=.75+.25*batch[i]
	return true

func customer(i):
	return (i+1+(sold[i]+served[i])%2)%3

func preference(i):
	return (i*7+level[i]+(sold[i]+served[i])*2)%3

func serve(i,pick):
	if not batch[i] or remaining[i]<=0 or served[i]>=batch[i]: return -1
	var bonus=12+level[i]*4 if preference(i)==pick else 0
	tips[i]+=bonus
	served[i]+=1
	if served[i]==batch[i]: remaining[i]=0.
	return bonus

func proceeds(i):
	return sales(i,batch[i])+tips[i]

func collect(i,day):
	if batch[i]<=0 or remaining[i]>0.: return 0
	var pay=proceeds(i)
	tips[i]=0
	served[i]=0
	sold[i]+=batch[i]
	batch[i]=0
	log_entry(day,SHOPS[i]+"    +%d"%pay)
	return pay

func advance(hours):
	for i in 3:
		cooldown[i]=maxf(0.,cooldown[i]-hours)
		remaining[i]=maxf(0.,remaining[i]-hours)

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
	if requested[i]==action and action==wish(i) and claimed_day[i]!=day and not ready[i]:
		ready[i]=true
		requested[i]=-1
		event+=("   ·   " if event else "")+"心愿完成，去信箱收谢礼吧"
	return event

func has_mail(day,tenants):
	for i in tenants:
		if claimed_day[i]!=day: return true
	return false
