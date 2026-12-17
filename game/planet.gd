extends RefCounted

# Local progression is a projection of each save's lifetime counters. Unlocks
# never disappear when a building is moved, a lamp is sold or a ride is undone.
const LIMIT=100
const TITLE_AT=[1,2,3,5,8,12,20,30,40,50,75,100]
const TITLES=["新手房东","星光房东","暖屋管家","温暖小屋","松林筑梦师","精灵村长","海洋探索者","云端建造师","星光城主","梦幻星主","银河漫游者","星河守护者"]
const SKINS=["雪松蓝","草莓粉","薄荷绿","星云紫","蜂蜜金"]
const PAINT=[Color("569fdc"),Color("ed8396"),Color("58b99a"),Color("9381d9"),Color("e8a047")]
const SKIN_AT=[1,2,3,5,10]
const POINTS={"floor":50,"lease":45,"wish":25,"shop":40,"sold":4,"friend":12,"travel":8,"lift":40,"design":20,"care":10}
# key, requirement, name, description, collectible title
const BADGES=[
	["wish",1,"第一封回信","收下 1 份心愿谢礼","心愿邮差"],
	["design",1,"暖居新装","改变家具布局并保存","软装设计师"],
	["lease",1,"楼上的朋友","邀请第 2 位租客入住","好邻居"],
	["shop",1,"开张大吉","开设第 1 家店铺","见习店长"],
	["friend",3,"松林茶话会","累计获得 3 点精灵友情","友谊大使"],
	["lift",1,"星铃响起","安装星铃电梯","星铃领航员"],
	["sold",30,"人气小店","累计出售 30 份商品","金牌店长"],
	["wish",10,"一叠手写信","累计收下 10 份心愿谢礼","知心房东"]]
# Three accessible tasks every game day. XP is immediate. Coins are optional.
const TASKS={
	"care":["摸摸一位租客的头","点击公寓里的租客",15,10],
	"wish":["完成一封心愿信","到信箱收下谢礼",25,20],
	"travel":["和旅行伙伴打招呼","在世界地图里亲近一位伙伴",20,15],
	"design":["给房间换个布局","移动家具后完成布置",20,15],
	"friend":["见证精灵交朋友","在地图约伙伴见面，获得友情",20,15],
	"sold":["迎来一笔生意","售出商品并完成结算",25,20]}
var name="雪松星"
var skin=0
var title_id=-1
var totals={}
var date=0
var daily=[]
var finished=[]
var claimed=[]
var medals=[]
var bonus=0

static func threshold(rank):
	var n=rank-1
	return n*60+4*n*(n-1)

func xp():
	var value=bonus
	for key in POINTS: value+=POINTS[key]*totals.get(key,0)
	return value

func level():
	var score=xp()
	var rank=1
	while rank<LIMIT and score>=threshold(rank+1): rank+=1
	return rank

func title():
	if title_id in medals: return BADGES[title_id][4]
	var rank=level()
	for i in range(TITLE_AT.size()-1,-1,-1):
		if rank>=TITLE_AT[i]: return TITLES[i]
	return TITLES[0]

func earned(i):
	return i>=0 and i<BADGES.size() and totals.get(BADGES[i][0],0)>=BADGES[i][1]

func pending():
	if finished.size()>claimed.size(): return true
	for i in BADGES.size():
		if earned(i) and not i in medals: return true
	return false

func collect(i):
	if i<0 or i>=daily.size(): return 0
	var key=daily[i]
	if key not in finished or key in claimed: return 0
	claimed.append(key)
	return TASKS[key][3]

func equip(i):
	if not earned(i): return false
	if i not in medals: medals.append(i)
	title_id=-1 if i==title_id else i
	return true

func next_day(day,can_sell):
	if date==day: return
	date=day
	finished=[]
	claimed=[]
	var other=["travel","friend","design"]
	daily=["care" if day%2 else "design","wish",other[(day-1)%3]]
	if daily[0]==daily[2]: daily[2]="travel"
	if can_sell and day%3==0: daily[2]="sold"

func mark(key):
	if key in daily and not key in finished:
		finished.append(key)
		bonus+=TASKS[key][2]

func event(key):
	# Repeated pats and toggling between layouts must not farm XP.
	if key not in ["design","care"]: return
	totals[key]=1
	mark(key)

func sync(g,loading=false):
	next_day(g.day,g.town.has_store())
	var values={"floor":g.floors-1,"lease":g.tenants-1,"lift":int(g.layout.station(0)>=0),
		"wish":0,"shop":0,"sold":0,"travel":0,"friend":0}
	for i in 3:
		values.wish+=g.town.bond[i]
		values.shop+=g.town.level[i]
		values.sold+=g.town.sold[i]
	for local in g.town.branches.values():
		values.shop+=local.level[local.trade]
		values.sold+=local.sold[local.trade]
	for points in g.friends.affection: values.travel+=points
	for pair in g.ties.pairs.values(): values.friend+=pair[0]
	for key in values:
		if values[key]>totals.get(key,0):
			totals[key]=values[key]
			if not loading and key!="travel": mark(key)

func write(cfg):
	for key in ["name","skin","title_id","totals","date","daily","finished","claimed","medals","bonus"]:
		cfg.set_value("planet",key,get(key))

func restore(cfg):
	var label=cfg.get_value("planet","name",name)
	if label is String and not label.strip_edges().is_empty(): name=label.strip_edges().left(10)
	var data=cfg.get_value("planet","totals",{})
	if data is Dictionary:
		for key in POINTS:
			var n=data.get(key,0)
			if n is int and n>0: totals[key]=mini(n,100000000)
	for key in ["date","bonus","skin","title_id"]:
		var n=cfg.get_value("planet",key,get(key))
		if n is int: set(key,clampi(n,0,100000000) if key!="title_id" else n)
	for key in ["daily","finished","claimed","medals"]:
		var ids=cfg.get_value("planet",key,[])
		if not ids is Array: continue
		for id in ids:
			if id in get(key): continue
			if key=="medals":
				if id is int and earned(id): medals.append(id)
			elif key=="daily" and id in TASKS: daily.append(id)
			elif key=="finished" and id in daily: finished.append(id)
			elif key=="claimed" and id in finished: claimed.append(id)
	if daily.size()!=3: date=0
	if title_id not in medals: title_id=-1
	if skin>=SKINS.size() or level()<SKIN_AT[skin]: skin=0
