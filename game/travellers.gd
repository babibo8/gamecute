extends RefCounted

# Passport IDs are append-only. Habitat is independent of current location.
const NAMES=["蜜团","菇菇","榛果","桃泡","蓝鲸糖","雪团","啾啾","月绒","芽芽","竹圆","栗穗","锦鲤糖","星汐","晴羽","绒灯"]
const SPECIES=["小棕熊","蘑菇刺猬","赤松鼠","六角螈","小蓝鲸","小海豹","飞行小鸡","雪鸮","薄荷龙","大熊猫","梅花鹿","锦鲤","独角鲸","蓝山雀","月光蛾"]
const GREET=[
	"房东，我给你留了一勺蜂蜜。","嘘，帽子下面藏了一朵春天。","我埋的松果，长成树了吗？",
	"房东，来数数我吹的泡泡吧。","听！我学会了海浪的歌。","这块贝壳，摸起来像雪一样。",
	"飞过那朵云，就能看见彩虹！","月亮升起的时候，叫醒我哦。","今天的风，有薄荷的香味。",
	"房东，竹筒里的米饭刚蒸好。","林间的小路，今天开满了花。","要把愿望写在荷叶上吗？","潮水退去，星星还留在海湾里。","房东，我带来了清晨的第一声鸟鸣！","窗边的小灯，给晚归的人留着。"]
const PET=["揉揉耳朵","拍拍菇帽","梳梳尾巴","吹泡泡","一起哼歌","拍拍鳍","整理围巾","摸摸头","挠挠下巴","揉揉圆耳朵","戴上花环","轻点鱼鳍","碰碰小角","梳理冠羽","点亮触须"]
const THANKS=["蜂蜜也没有这么甜！","呀，孢子都蹦出来啦！","尾巴蓬松得像云朵！","最大的泡泡送给房东！","呜——海星也在听呢。","啪嗒啪嗒！再来一次！","围巾系好，准备起飞！","呼噜……再睡五分钟。","嘿嘿，我吐出小星星了！",
	"好舒服，想再眯一会儿。","花瓣落在你肩上啦！","给你一颗好运泡泡！","嘘，听见海底的回声了吗？","啾啾！这是我新学的曲子。","看，一对小星星！"]
const LEVELS=[0,-1,1]
const ORDER=[2,0,1]
const HOME=[0,0,0,1,1,1,2,2,2,0,0,1,1,2,2]
const COUNT=15
const LEGACY=9
const GROUPS=[[0,1,2,9,10],[3,4,5,11,12],[6,7,8,13,14]]

static func filled(value):
	var data=[]
	data.resize(COUNT)
	data.fill(value)
	return data

var location=HOME.duplicate()
var visited=HOME.map(func(h):return 1<<h)
var affection=filled(0)
var last_pet=filled(0)

static func name_of(id):
	return NAMES[id] if id<COUNT else ["奶芙","栗栗","星眠"][id-COUNT]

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
		if not data is Array or data.size() not in [LEGACY,COUNT]: continue
		for i in data.size():
			if not data[i] is int or data[i]<0: continue
			if key=="location" and data[i]>2: continue
			if key=="visited" and data[i]>7: continue
			get(key)[i]=data[i]
	for i in NAMES.size():
		visited[i]|=(1<<HOME[i])|(1<<location[i])
