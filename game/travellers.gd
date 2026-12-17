extends RefCounted

# Stable passport IDs, grouped by home habitat.
const NAMES=["蜜团","菇菇","榛果","桃泡","蓝鲸糖","雪团","啾啾","月绒","芽芽"]
const SPECIES=["小棕熊","蘑菇刺猬","赤松鼠","六角螈","小蓝鲸","小海豹","飞行小鸡","雪鸮","薄荷龙"]
const GREET=[
	"房东，我给你留了一勺蜂蜜。","嘘，帽子下面藏了一朵春天。","我埋的松果，长成树了吗？",
	"房东，来数数我吹的泡泡吧。","听！我学会了海浪的歌。","这块贝壳，摸起来像雪一样。",
	"飞过那朵云，就能看见彩虹！","月亮升起的时候，叫醒我哦。","今天的风，有薄荷的香味。"]
const PET=["揉揉耳朵","拍拍菇帽","梳梳尾巴","吹泡泡","一起哼歌","拍拍鳍","整理围巾","摸摸头","挠挠下巴"]
const THANKS=["蜂蜜也没有这么甜！","呀，孢子都蹦出来啦！","尾巴蓬松得像云朵！","最大的泡泡送给房东！","呜——海星也在听呢。","啪嗒啪嗒！再来一次！","围巾系好，准备起飞！","呼噜……再睡五分钟。","嘿嘿，我吐出小星星了！"]
const LEVELS=[0,-1,1]
const ORDER=[2,0,1]
var location=[0,0,0,1,1,1,2,2,2]
var visited=[1,1,1,2,2,2,4,4,4]
var affection=[0,0,0,0,0,0,0,0,0]
var last_pet=[0,0,0,0,0,0,0,0,0]

static func name_of(id):
	return NAMES[id] if id<9 else ["奶芙","栗栗","星眠"][id-9]

func locals(z):
	var ids=[]
	for i in location.size():
		if location[i]==z: ids.append(i)
	return ids

func pet(i,day):
	if i<0 or i>=NAMES.size() or day<=last_pet[i]: return false
	last_pet[i]=day
	affection[i]+=1
	return true

func arrive(i,source,destination):
	if i<0 or i>=NAMES.size() or location[i]!=source: return 0
	if destination not in ORDER or destination==source: return 0
	location[i]=destination
	var stamp=1<<destination
	if visited[i]&stamp: return 0
	visited[i]|=stamp
	affection[i]+=1
	return 40 if visited[i]==7 else 20

func write(cfg):
	for key in ["location","visited","affection","last_pet"]:
		cfg.set_value("travellers",key,get(key).duplicate())

func restore(cfg):
	for key in ["location","visited","affection","last_pet"]:
		var data=cfg.get_value("travellers",key,[])
		if not data is Array or data.size()!=NAMES.size(): continue
		for i in data.size():
			if not data[i] is int or data[i]<0: continue
			if key=="location" and data[i]>2: continue
			if key=="visited" and data[i]>7: continue
			get(key)[i]=data[i]
	for i in NAMES.size():
		visited[i]|=(1<<floori(i/3.))|(1<<location[i])
