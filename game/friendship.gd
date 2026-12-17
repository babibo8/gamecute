extends RefCounted

# A pair has one shared history, independent of the landlord's affection.
# IDs 0..8 are travellers, 9..11 are the original apartment residents.
const COUNT=12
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
	cfg.set_value("friendship","pairs",pairs.duplicate(true))
	cfg.set_value("friendship","last_visit",last_visit)

func restore(cfg):
	pairs.clear()
	var date=cfg.get_value("friendship","last_visit",0)
	last_visit=date if date is int and date>=0 else 0
	var data=cfg.get_value("friendship","pairs",{})
	if not data is Dictionary: return
	for id in data:
		if not id is int or id<0 or id>=COUNT*COUNT or floori(id/float(COUNT))>=id%COUNT: continue
		var row=data[id]
		if row is Array and row.size()==3 and row.all(func(v):return v is int and v>=0):
			if row[0]>0 and row[1]>=row[0] and row[2]<=3: pairs[id]=row.duplicate()
