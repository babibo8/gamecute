extends RefCounted

enum { ARRIVAL, SEARCH, WHALE, ECHO, CURRENT, DIVE, SEAL, STORM, TRACK, NARWHAL, ROUTE, RETURNED }
const CHOICES=[WHALE,CURRENT,SEAL,STORM,NARWHAL]
const CAST=[4,5,12]
const ROUTES=["珍珠快线","潮汐邮局","鲸歌夜航"]
const FARES=[55,35,45]
const RESULT=[
	"清晨的第一班车载着赶集的邻居。蓝鲸糖吹响了久违的汽笛。",
	"每扇车窗都亮起一盏灯。雪团终于把最后一封信交到收信人手里。",
	"星汐把列车交给了潮水。鲸群在窗外领航，再也没有谁需要独自守夜。"]
const LETTERS=[
	["第一张早班票","房东，今天我又唱错了最后一声。","妈妈在站台上接了一句，满车的乘客都跟着唱了起来。","我把第一张票留给了你。明早也来一起唱吗？"],
	["邮袋里的小纸条","房东，今天最后一封信是姐姐亲手交给我的。","她在信封背面画了两只海豹，手里各捧着一杯热可可。","我刚读到这里，她就端着两杯可可敲门了。"],
	["夜班交接簿","房东，昨晚，小鲸鱼们在窗外排成了一长串。","我关掉汽笛，听它们唱完一首歌，才轻轻开过那段弯道。","下班时，蓝鲸糖和雪团已经提着灯在等我啦。"]]
# The two incidents are sampled without replacement and persisted before display.
const INCIDENTS=[
	["搁浅的小水母","小水母把旧路灯当成了月亮，不肯离开。","给它撑一盏灯","请灯塔引路"],
	["走散的鱼群","车灯映在玻璃上，银鱼们绕着倒影打转。","陪它们游出去","借用反光镜"],
	["寄居蟹搬家","一排小螃蟹背着新房子，堵在岔道口。","等最后一只过桥","借它们的近路"],
	["无主的行李","一只蓝箱子在水里打转，里面传来叮咚声。","系上失物卡","听铃声辨方向"],
	["沉睡的珊瑚","几枝珊瑚长进了道岔，轻轻一碰就会缩起来。","用海草包好枝梢","找旧线路图"],
	["风暴前的钟声","潮汐钟忽然响了，岸上的渔船还没有靠港。","先送出平安信号","用钟声校准仪表"]]
const AFTERMATH=[
	["小水母跟着灯光回了家。","灯塔照亮了水下的暗礁。"],
	["小鱼排成一列向你道谢。","反光镜把光送到了海床。"],
	["最后一只小蟹朝你挥了挥钳子。","小蟹在沙地上画出了近路。"],
	["失物卡上多了一枚湿漉漉的爪印。","铃声指向了旧站。"],
	["枝梢冒出了粉色的花苞。","线路图上还留着铅笔标记。"],
	["岸边的渔船一盏盏亮起了灯。","指针终于停止了摇晃。"]]
const TALES=[
	["蓝鲸糖的第一声汽笛","我跟妈妈一起给列车唱过开车歌。那晚我唱错了最后一声，","车就没回来。我一直以为，是我的错。房东，你能陪我再唱一遍吗？","陪它慢慢唱","点亮音阶提示"],
	["雪团没送出的信","这封信是写给我的。姐姐说她会坐末班车回家。","我在站台等了好久，后来干脆当了邮差，想去每一站找她。","一起读完这封信","先看信封背面的图"],
	["星汐的值班簿","是我把车开进了旧隧道。那夜一群小鲸鱼睡在了主线上。","乘客都被接走了，雪团的姐姐也平安。可我没敢再把车开出来。","一起为小鲸鱼留路","把真相广播出去"]]
# Entry is west of the top left tile. Exit is east of the bottom right.
# Direction bits clockwise from north. A continuous route must visit all 9.
const SOLUTIONS=[[10,10,12,6,10,9,3,10,10],[12,6,12,5,5,5,3,9,3]]
const PATHS=[[0,1,2,5,4,3,6,7,8],[0,3,6,7,4,1,2,5,8]]
const START=[1,0,2,3,1,0,2,0,1]
const KEYS=["stage","clues","answers","incidents","melody","echo","cargo","turns","ending","album","paid","folded","pattern","pearl"]
var pattern=0
var pearl=false
var stage=ARRIVAL
var clues=0
var answers=[0,0,0,0,0]
var incidents=[]
var melody=[]
var echo=0
var cargo=0
var turns=START.duplicate()
var ending=0
var album=0
var paid=0
var folded=false

func ready(g):
	return not g.visiting and g.beacon.lit_day>0

func begin(g):
	if not ready(g) or stage!=ARRIVAL: return
	var pool=range(INCIDENTS.size())
	pool.shuffle()
	incidents=pool.slice(0,2)
	melody=[0,1,2]
	melody.shuffle()
	melody.append((melody.back()+randi_range(1,2))%3)
	# Scramble a known route, leaving at least three turns even after assistance.
	pattern=randi_range(0,1)
	var order=PATHS[pattern].duplicate()
	order.shuffle()
	turns.fill(0)
	for i in order.slice(0,randi_range(6,8)):
		turns[i]=randi_range(1,period(i)-1)
	stage=SEARCH
	g.save()

func answer(g,pick):
	var slot=CHOICES.find(stage)
	if not ready(g) or slot<0 or pick not in [1,2]: return
	answers[slot]=pick
	if stage==STORM and pick==2:
		var remaining=3
		for i in PATHS[pattern]:
			if turns[i]==0: continue
			turns[i]=0
			remaining-=1
			if not remaining: break
	stage+=1
	g.save()

func find_item(g,i):
	if not ready(g) or stage not in [SEARCH,DIVE] or i not in range(3): return
	var key="clues" if stage==SEARCH else "cargo"
	if get(key)&(1<<i): return
	set(key,get(key)|(1<<i))
	g.save()

func proceed(g):
	if not ready(g): return
	if (stage==SEARCH and clues==7) or (stage==DIVE and cargo==7) or (stage==ECHO and echo==4) or (stage==TRACK and solved()):
		stage+=1
		g.save()

func sing(g,n):
	if not ready(g) or stage!=ECHO or echo>=4 or n!=melody[echo]: return false
	echo+=1
	g.save()
	return true

func salvage(g):
	if not ready(g) or stage!=DIVE or not cargo or pearl: return
	pearl=true
	g.save()

func period(i):
	return 2 if SOLUTIONS[pattern][i] in [5,10] else 4

func mask(i):
	var m=SOLUTIONS[pattern][i]
	var shift=turns[i]
	return ((m<<shift)|(m>>(4-shift)))&15

func rotate(g,i):
	if not ready(g) or stage!=TRACK or i not in range(9) or solved(): return
	turns[i]=(turns[i]+1)%period(i)
	g.save()

func connected():
	var path=[]
	var at=0
	var entry=3
	while at in range(9) and at not in path:
		var m=mask(at)
		if not (m&(1<<entry)): break
		path.append(at)
		var exit_dir=[1,2,4,8].find(m^(1<<entry))
		if (exit_dir==1 and at%3==2) or (exit_dir==3 and at%3==0): break
		at+=[-3,1,3,-1][exit_dir]
		entry=(exit_dir+2)%4
	return path

func solved():
	return connected().size()==9 and mask(8)&2!=0

func hint():
	for i in PATHS[pattern]:
		if mask(i)!=SOLUTIONS[pattern][i]: return i
	return -1

func warmth():
	return answers.count(1)+int(pearl)

func finish(g,route):
	if not ready(g) or stage!=ROUTE or route not in [1,2,3]: return
	if route==3 and warmth()<3: return
	ending=route
	album|=1<<(route-1)
	stage=RETURNED
	# Companions keep their friendship outside the story. The same pair can
	# only gain one shared memory per day, including encounters in town.
	for j in 2:
		if answers[1+j*2]!=1: continue
		if g.ties.remember(CAST[j],CAST[j+1],g.day,5):
			g.planet.mark("friend")
			g.town.log_entry(g.day,["蓝鲸糖和雪团","雪团和星汐"][j]+"  一起帮助了旅途中的朋友")
	g.town.log_entry(g.day,ROUTES[route-1]+"  恢复通车")
	g.save()

func dispatch(g):
	if not ready(g) or stage!=RETURNED or paid>=g.day or g.trains.built: return false
	paid=g.day
	var price=FARES[ending-1]
	g.coins+=price
	if ending==2:
		for pet in g.pets: pet.needs.z=minf(100.,pet.needs.z+12.)
	g.town.log_entry(g.day,ROUTES[ending-1]+"  车票 +%d"%price)
	g.save()
	return true

func replay(g):
	if not ready(g) or stage!=RETURNED: return
	# Keep today's settlement guard across all routes, including a second run.
	var fresh=get_script().new()
	for key in KEYS:
		if key not in ["album","paid"]: set(key,fresh.get(key))
	g.save()

func write(cfg):
	for key in KEYS:
		var value=get(key)
		cfg.set_value("railway",key,value.duplicate() if value is Array else value)

func valid(day):
	for k in ["stage","clues","echo","cargo","ending","album","paid"]:
		if not get(k) is int: return false
	if not pattern is int or pattern not in [0,1] or not pearl is bool or (pearl and not cargo): return false
	if not folded is bool or stage not in range(RETURNED+1) or paid<0 or paid>day or album not in range(8): return false
	for k in ["answers","incidents","melody","turns"]:
		if not get(k) is Array or not get(k).all(func(v):return v is int): return false
	if answers.size()!=5 or turns.size()!=9 or not turns.all(func(v):return v in range(4)): return false
	for i in 5:
		if answers[i] not in ([1,2] if stage>CHOICES[i] else [0]): return false
	if (paid and not album) or (stage<SEARCH and clues) or (stage<DIVE and cargo) or (stage<ECHO and echo): return false
	if clues not in range(8) or cargo not in range(8) or echo not in range(5): return false
	if (stage>SEARCH and clues!=7) or (stage>DIVE and cargo!=7) or (stage>ECHO and echo!=4) or (stage>TRACK and not solved()): return false
	if stage<RETURNED and ending!=0: return false
	if stage==RETURNED and (ending not in [1,2,3] or not (album&(1<<(ending-1))) or (ending==3 and warmth()<3)): return false
	if not stage: return not melody and not incidents
	if melody.size()!=4 or melody[2]==melody[3] or not melody.all(func(i):return i in range(3)): return false
	for i in 3:
		if i not in melody.slice(0,3): return false
	return incidents.size()==2 and incidents[0]!=incidents[1] and incidents.all(func(i):return i in range(INCIDENTS.size()))

func restore(g,cfg):
	if not ready(g) or not cfg.has_section("railway"): return
	var data=get_script().new()
	for key in KEYS:
		if key in ["pattern","pearl"] and not cfg.has_section_key("railway",key): continue
		data.set(key,cfg.get_value("railway",key,null))
	if data.valid(g.day):
		for key in KEYS: set(key,data.get(key))
