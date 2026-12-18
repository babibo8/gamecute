extends RefCounted

const People=preload("res://game/travellers.gd")

# A pair has one shared history, independent of the landlord's affection.
# Apartment residents follow the passport list in the pair matrix.
const COUNT=People.COUNT+3
const TALK=[
	["刚烤好，给你留了一块。","好香！下次我带果酱来。"],
	["这朵雏菊，跟你很配！","我把它插在窗边吧。"],
	["要听月亮迷路的故事吗？","好呀，我来翻下一页！"],
	["今天的点心，一人一半？","最大那颗草莓给你。"],
	["闻闻看，有春天的味道。","等花开了，我们再来。"],
	["这里有一张寻宝图！","我认得这棵树，跟我来！"]]
var pairs={}
var last_visit=0

func key(a,b):
	return mini(a,b)*COUNT+maxi(a,b)

func level(a,b):
	return pairs.get(key(a,b),[0])[0]

func remember(a,b,day,kind):
	if a==b or mini(a,b)<0 or maxi(a,b)>=COUNT or day<1: return false
	var id=key(a,b)
	var old=pairs.get(id,[0,0,-1])
	if old[1]>=day: return false
	pairs[id]=[old[0]+1,day,kind]
	return true

func closest(a):
	var chosen=-1
	for b in COUNT:
		if level(a,b)>0 and (chosen<0 or level(a,b)>level(a,chosen)): chosen=b
	return chosen

func partner(a,group,day):
	var best=-1
	var score=INF
	for b in group:
		if a==b: continue
		var history=pairs.get(key(a,b),[0,0,-1])
		var rank=history[1]*1000+history[0]*10+posmod(b-a-day,COUNT)
		if rank<score:
			best=b
			score=rank
	return best

func write(cfg):
	cfg.set_value("friendship","width",COUNT)
	cfg.set_value("friendship","pairs",pairs.duplicate(true))
	cfg.set_value("friendship","last_visit",last_visit)
	cfg.set_value("friendship","bonds",bonds.duplicate(true))
	cfg.set_value("friendship","weddings",weddings.duplicate(true))

func restore(cfg):
	pairs.clear()
	weddings.clear()
	bonds.clear()
	var date=cfg.get_value("friendship","last_visit",0)
	last_visit=date if date is int and date>=0 else 0
	var data=cfg.get_value("friendship","pairs",{})
	if not data is Dictionary: return
	var width=cfg.get_value("friendship","width",People.LEGACY+3)
	if width not in [People.LEGACY+3,COUNT]: return
	for id in data:
		if not id is int or id<0 or id>=width*width: continue
		var a=floori(id/float(width))
		var b=id%width
		if a>=b: continue
		if a>=width-3: a+=COUNT-width
		if b>=width-3: b+=COUNT-width
		var row=data[id]
		if row is Array and row.size()==3 and row.all(func(v):return v is int and v>=0):
			if row[0]>0 and row[1]>=row[0] and row[2]<=3: pairs[key(a,b)]=row.duplicate()
	load_bonds(cfg.get_value("friendship","bonds",[]))
	var dates=cfg.get_value("friendship","weddings",[])
	if dates is Array:
		for r in dates.slice(0,People.COUNT >> 1):
			if not r is Array or r.size()!=3 or not r.all(func(a):return a is int): continue
			if couple(r[0],r[1]) and r[2]>=circle(r[0])[3] and not wed_day(r[0],r[1]): weddings.append(r.duplicate())

# Resident IDs in a household are unique. The third member is family by
# choice, with their own friendships, never an inferred child or partner.
var bonds=[]

func circle(who):
	for row in bonds:
		if who==row[0] or who==row[1] or who==row[2]: return row
	return []

func couple(a,b):
	var row=circle(a)
	return row and a!=b and a in row.slice(0,2) and b in row.slice(0,2)

func title(a,b):
	if couple(a,b): return "已婚伴侣" if wed_day(a,b) else "恋人"
	if circle(a) and circle(a)==circle(b): return "家人"
	return ["初识","熟人","朋友","知己"][mini(level(a,b),3)]

func promise(a,b,day):
	if a==b or mini(a,b)<0 or maxi(a,b)>=People.COUNT: return "请选择两位不同的伙伴"
	if circle(a) or circle(b): return "已有伴侣或家庭"
	if level(a,b)<3: return "至少在三个不同的日子相聚，成为知己后再来吧"
	bonds.append([a,b,-1,day])
	return ""

func join_family(a,b,c):
	if not couple(a,b): return "请先选择一对恋人"
	var row=circle(a)
	if row[2]>=0 or c<0 or c>=People.COUNT or circle(c): return "请选择还没有家庭的伙伴"
	if level(a,c)<1 or level(b,c)<1: return "第三位伙伴要分别与两位恋人有过共同回忆"
	row[2]=c
	return ""

func load_bonds(data):
	bonds.clear()
	if not data is Array: return
	for row in data:
		if not row is Array or row.size()!=4 or not row.all(func(n): return n is int): continue
		var a=row[0]
		var b=row[1]
		if row[3]<1 or promise(a,b,row[3])!="": continue
		if row[2]>=0: join_family(a,b,row[2])

var weddings=[]

func wed_day(a,b):
	for row in weddings:
		if key(a,b)==key(row[0],row[1]): return row[2]
	return 0
