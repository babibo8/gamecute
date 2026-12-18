extends RefCounted

const Plan=preload("res://game/interior.gd")
const WAKE=[6.5,6.,8.]
const BEDTIME=[21.5,22.,23.5]
const HOBBY=[1,4,5]
const PROFILE=["喜欢早起做点心，夜里早早钻进被窝。","天刚亮就惦记窗边的花，午后爱读书。","总想再看一会儿星星，第二天起得最晚。"]
const THOUGHTS=[
	["刚出炉的最香！","晚安，明早见。","这里夹着一片花瓣。","喝饱水，快长大。","好像糖霜呀。","爪爪暖和了。"],
	["想分给朋友一半。","尾巴也盖好啦。","读到森林那一页了。","又冒新芽了！","雪地里有脚印。","尾巴也烤一烤。"],
	["给月亮留一口。","梦里也有星星。","这一页是星图。","叶子上有小星星。","找到最亮的那颗了。","火星也会飞呢。"]
]
var entries=[]
var done={}
var thought=""
var remaining=0.
var noted=false

func restore(cfg,i):
	var notes=cfg.get_value("journal",str(i),[])
	if notes is Array:
		for row in notes.slice(0,12):
			if row is Array and row.size()==3 and row[0] is int and row[1] is String and row[2] is String:
				entries.append(row)
	var stamps=cfg.get_value("habits",str(i),{})
	if stamps is Dictionary:
		for key in stamps:
			if key is String and stamps[key] is int: done[key]=stamps[key]

func write(cfg,i):
	cfg.set_value("journal",str(i),entries)
	cfg.set_value("habits",str(i),done)

func log_event(day,hour,message):
	var time="%02d:%02d"%[floori(hour),floori(60*hour)%60]
	if entries.size() and entries[0][0]==day and entries[0][2]==message: return
	entries.push_front([day,time,message])
	if entries.size()>12: entries.pop_back()

func night(i,hour):
	return hour<WAKE[i] or hour>=BEDTIME[i]

func meal(i,hour):
	if hour>=WAKE[i] and hour<10.: return "早餐"
	if hour>=11.75+i*.25 and hour<14.: return "午餐"
	if hour>=17.5+i*.5 and hour<20.25: return "晚餐"
	return ""

# Scheduled intentions are only checked off once the animation actually runs.
# Reaching a new day, interrupting a walk or editing a room cannot earn credit.
func has_gift():
	return done.has("留礼") and not done.has("已答谢")

func preparing(day):
	return done.has("乔迁") and day>=done["乔迁"] and not done.has("留礼")

func choose(pet,hour,day,plan):
	var i=pet.idx
	if pet.needs.x<24.: return 1
	if night(i,hour) or pet.needs.y<20.: return 2
	var dish=meal(i,hour)
	if i==1 and dish=="早餐" and preparing(day): return 1
	if dish!="" and done.get(dish)!=day and pet.needs.x<92.: return 1
	if hour>=18. and plan.spots[Plan.FIRE]!=null and done.get("烤火")!=day: return 6
	if hour>=[9.,7.,19.][i] and done.get("爱好")!=day: return HOBBY[i]
	if hour>=13. and hour<17. and plan.spots[Plan.CHAIR]!=null and done.get("阅读")!=day: return 3
	var next=pet.life.choose(pet.needs,hour,pet.previous,i)
	if next==2 and pet.needs.y>55.: return 3
	return next

func arrived(pet,hour,day):
	var a=pet.action
	var i=pet.idx
	if noted or a==0 or pet.phase<.65 or pet.social_clip!="": return
	noted=true
	if a==HOBBY[i]: done["爱好"]=day
	var note=""
	match a:
		1:
			var dish=meal(i,hour)
			if dish!="": done[dish]=day
			note="在桌边吃"+(dish if dish!="" else "点心")
		2: note="钻进被窝，准备睡到天亮" if night(i,hour) else "回床上打个盹"
		3:
			done["阅读"]=day
			note="窝在阅读椅里看故事" if pet.seated>.5 else "从书柜挑了本故事书"
		4: note="给桌花浇水" if pet.furniture==Plan.TABLE else ("照顾花篮里的雏菊" if pet.furniture==Plan.BLOOM else "给小花盆浇水")
		5: note="用望远镜寻找星星" if pet.furniture==Plan.TABLE else "趴在窗边看雪"
		6:
			done["烤火"]=day
			note="靠着壁炉暖爪爪"
	thought=THOUGHTS[i][a-1]
	if preparing(day) and ((i==1 and a==1 and meal(i,hour)=="早餐") or (i==2 and a==5 and hour>=19. and pet.furniture==Plan.TABLE)):
		done["留礼"]=day
		note="给房东留了一份莓果早餐" if i==1 else "把今晚的星星画下来送给房东"
		thought="给房东的那份放在桌上啦。"
	log_event(day,hour,note)
	remaining=2.8
