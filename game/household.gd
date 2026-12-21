extends RefCounted

# Residents belong to leases, not to a camera. Only physical movement and
# visits are transient. Meals, sleep, social credit and memories survive reload.
const Family=preload("res://game/travellers.gd")
const Flats=preload("res://game/apartments.gd")
const Plan=preload("res://game/interior.gd")
const Cast=preload("res://game/crew.gd")
const WAKE=[6.5,7.,6.,7.5,8.,6.5,5.5,9.,7.,7.5,6.,7.,8.5,5.,9.5]
const BEDTIME=[21.,21.5,22.,22.5,23.,21.,20.5,23.75,22.,21.5,20.5,22.,23.,20.,23.8]
const PROFILE=["慢性子，最爱蜂蜜热奶","爱安静，随身带一本花草图鉴","喜欢热闹，总惦记请人喝茶","好奇心强，爱听邻居讲故事","慢悠悠地读海底游记","喜欢午睡，醒来先喝热奶","天刚亮就起来看日出","夜猫子，爱读星座故事","喜欢交朋友，最爱分享点心",
	"午后爱打盹，醒来找点心","早起看花，爱读花草图鉴","好奇又爱热闹，喜欢窗边看雨","爱听潮汐，睡前翻一会儿书","天没亮就想去窗边唱歌","喜欢灯火，傍晚爱在壁炉边看书"]
const LABELS=["休息","喝热奶","读书","睡觉","看风景","去串门","下午茶","烤火","","整理书架","尝点心"]
enum { IDLE, SIP, BOOK, NAP, WINDOW, DOOR, TEA, WARM, HOBBY, SORT, SNACK }
# A free window, not an appointment. Work, travel, sleep and meals take priority.
enum { TABLE_SEAT, SILL, ENTRY }
const HOBBIES=[
	{ "start":16, "end":18, "name":"喝蜂蜜奶", "log":"在窗边喝了一杯蜂蜜奶", "place":SILL, "clip":"sip", "seconds":6. },
	{ "start":10, "end":13, "name":"照料花草", "log":"把林间捡来的小花插好", "place":SILL, "clip":"arrange", "seconds":6. },
	{ "start":15, "end":18, "name":"吃点心", "log":"尝了新做的果仁团子", "place":TABLE_SEAT, "clip":"taste", "seconds":5.6 },
	{ "start":11, "end":14, "name":"吹泡泡", "log":"吹了三颗彩虹泡泡", "place":SILL, "clip":"bubbles", "seconds":5.8 },
	{ "start":17, "end":21, "name":"唱鲸歌", "log":"朝着窗外哼起大海的歌", "place":SILL, "clip":"song", "seconds":8.6 },
	{ "start":15, "end":18, "name":"吃点心", "log":"午睡后吃了一碗小团子", "place":TABLE_SEAT, "clip":"taste", "seconds":6.8 },
	{ "start":6, "end":9, "name":"唱晨曲", "log":"第一缕阳光落在了翅膀上", "place":SILL, "clip":"song", "seconds":5.2 },
	{ "start":21, "end":23, "name":"读星图", "log":"在星图上找到了北斗七星", "place":TABLE_SEAT, "clip":"book", "seconds":10.5 },
	{ "start":19, "end":21, "name":"点灯", "log":"在门口挂起一盏小灯", "place":ENTRY, "clip":"lantern", "seconds":6.9 },
	{ "start":14, "end":17, "name":"吃点心", "log":"吃了一碗草莓团子", "place":TABLE_SEAT, "clip":"taste", "seconds":6.4 },
	{ "start":7, "end":11, "name":"插花", "log":"给花瓶添了朵小雏菊", "place":SILL, "clip":"arrange", "seconds":5.2 },
	{ "start":10, "end":16, "name":"吹泡泡", "log":"数着泡泡看窗外", "place":SILL, "clip":"bubbles", "seconds":7. },
	{ "start":19, "end":22, "name":"读游记", "log":"读到海底游记的鲸歌那一页", "place":TABLE_SEAT, "clip":"book", "seconds":9.45 },
	{ "start":5, "end":9, "name":"唱晨曲", "log":"在窗台唱了一首晨曲", "place":SILL, "clip":"song", "seconds":6.6 },
	{ "start":18, "end":22, "name":"点灯", "log":"提灯迎接晚归的邻居", "place":ENTRY, "clip":"lantern", "seconds":7.8 }
]
const Trait=preload("res://game/temperament.gd")
const WALK_TURN=.22
var tenants={}
var progress={}
var meetings=[]
var refresh=0.

func state(who):
	if not progress.has(who):
		progress[who]={"full":75.,"energy":84.,"mood":74.,"meal":-1,"visited":0,"hobby":0,"log":[]}
	return progress[who]

func write(cfg):
	for who in progress: cfg.set_value("household",str(who),progress[who].duplicate(true))

func restore(cfg):
	for who in Family.COUNT:
		if not cfg.has_section_key("household",str(who)): continue
		var source=cfg.get_value("household",str(who))
		if not source is Dictionary: continue
		var data=state(who)
		for key in ["full","energy","mood"]:
			var v=source.get(key)
			if (v is int or v is float) and is_finite(v): data[key]=clampf(v,0.,100.)
		for key in ["meal","visited","hobby"]:
			if source.get(key) is int: data[key]=source[key]
		if source.get("log") is Array:
			for entry in source.log.slice(0,6):
				if entry is String and entry.length()<72: data.log.append(entry)

func note(p,g,text):
	var logbook=p.data.log
	if logbook and logbook[0].ends_with(text): return
	logbook.push_front(g.town.money.village.date(g.day)+"   %02d:%02d    %s"%[int(g.hour),int(g.hour*60)%60,text])
	if logbook.size()>6: logbook.pop_back()

func sync(g):
	g.social.reconcile(g)
	var present={}
	for plot in g.layout.plots:
		if not Flats.residential(plot): continue
		for level in plot[3].size():
			var row=plot[3][level]
			var who=row[Flats.TENANT]
			if who<0: continue
			sync_member(g,present,plot,level,who,false)
			var mate=g.social.mate(who)
			if mate>=0:
				sync_member(g,present,plot,level,mate,true)
				space_pair(present[who],present[mate])
	tenants=present
	refresh=1.

# Keep resting places distinct, but let them pass each other on the way.
func space_pair(host,mate):
	if host.away or mate.away or mate.busy or host.floor!=mate.floor: return
	if absf(host.target-mate.target)<2.52:
		mate.target=host.target+(-2.65 if host.target>0. else 2.65)

func sync_member(g,present,plot,level,who,sharing):
	var row=plot[3][level]
	var fresh=not tenants.has(who)
	var p=tenants.get(who)
	if fresh:
		p={"id":who,"data":state(who),"x":-1.62 if sharing else 1.62,"target":-1.62 if sharing else 1.62,"turn":0.,"speed":0.,
			"facing":1,"stride":0.,"goal":IDLE,"elapsed":0.,"remaining":0.,"clock":who*.74,
			"busy":false,"away":false,"seat":0.,"bed":false,"happy":0.,"recorded":false,"cycle":0,
			"floor":level,"level":level,"pause":0.,"fade":1.}
	p.sharing=sharing
	p.block=plot[3]
	p.block_zone=plot[1]
	if fresh and not sharing and not g.visiting and g.town.money.chairs[who]: Flats.install_chair(row)
	p.spots=Flats.furniture(row)
	p.level=level
	var on_shift=(g.town.money.village.trip_member(who) or g.town.money.busy(who) or g.commute.trips.has(who)) and not g.visiting
	if p.away and not on_shift:
		p.x=5.46
		p.seat=0.
		direct(p,IDLE,.6,5.46)
		note(p,g,"回到家啦")
	p.away=on_shift
	p.travelling=g.commute.trips.has(who) or g.town.money.village.trip_member(who)
	if not p.busy:
		p.floor=level
		if fresh:
			choose(p,g)
			if p.goal==NAP:
				p.x=p.target
				p.seat=0. if sharing else 1.
				p.bed=not sharing
				p.elapsed=1.
		else: p.target=clampf(destination(p,p.goal),-5.65,5.48)
	present[who]=p

func destination(p,goal):
	# Both residents walk independently. Leave the main bed and chair to the leaseholder.
	if p.sharing:
		match goal:
			NAP: return 3.68
			SIP,SNACK: return p.spots[Plan.TABLE].x-1.55
			BOOK,HOBBY: return -1.94
			WINDOW: return .62
			WARM: return -2.6
	var spots=p.spots
	match goal:
		SORT: return spots[Plan.BOOKS].x
		SIP,SNACK: return spots[Plan.TABLE].x+.22
		BOOK: return spots[Plan.CHAIR].x if spots[Plan.CHAIR]!=null else spots[Plan.BOOKS].x
		NAP: return spots[Plan.BED].x
		HOBBY:
			match HOBBIES[p.id].place:
				TABLE_SEAT: return spots[Plan.CHAIR].x if spots[Plan.CHAIR]!=null else spots[Plan.TABLE].x+.22
				ENTRY: return 4.05
				SILL: return -1.36
		WINDOW: return -1.36
		DOOR: return 5.46
		WARM: return spots[Plan.FIRE].x if spots[Plan.FIRE]!=null else 0.
	return p.target

func direct(p,goal,duration,x=null):
	p.goal=goal
	p.target=clampf(destination(p,goal) if x==null else x,-5.65,5.48)
	p.elapsed=0.
	p.recorded=false
	p.remaining=duration

func night(p,hour):
	return hour<WAKE[p.id] or hour>=BEDTIME[p.id]

func choose(p,g):
	var h=g.hour
	var data=p.data
	var hobby=HOBBIES[p.id]
	var temperament=Trait.KIND[p.id]
	var meal=g.day*3+(0 if h<11.75 else (1 if h<17.5 else 2))
	p.cycle+=1
	if night(p,h) or data.energy<18.:
		direct(p,NAP,10.)
	elif data.full<30. or (data.meal!=meal and data.full<96.):
		direct(p,SIP,6.)
	elif p.goal!=IDLE:
		direct(p,IDLE,2.3+(p.id%4)*.46,p.x)
	elif data.hobby!=g.day and h>=hobby.start and h<hobby.end:
		direct(p,HOBBY,hobby.seconds)
	elif temperament==Trait.TIDY and p.cycle%5==0:
		direct(p,SORT,5.7)
	elif temperament==Trait.FOODIE and data.full<83. and p.cycle%3!=0:
		direct(p,SNACK,5.6)
	elif temperament==Trait.DREAMER and h>=18. and p.cycle%3==0:
		direct(p,WINDOW,7.6)
	elif p.id==11 and g.town.money.village.weather(g.day) in [4,7] and p.cycle%3==0:
		direct(p,WINDOW,6.2)
	elif h>18. and p.spots[Plan.FIRE]!=null and (p.cycle%3==0 or p.id==14 and p.cycle%4==1):
		direct(p,WARM,8.)
	elif (p.id in [5,9] and h>=13. and h<14.) or data.energy<33.:
		direct(p,NAP,9.)
	elif (p.cycle+g.day+p.id)%5 in [0,2] or p.id in [1,4,7,10,12,14] and p.cycle%3!=0:
		direct(p,BOOK,9.45)
	elif p.id==0 and data.full<70.:
		direct(p,SIP,6.)
	else:
		direct(p,WINDOW,5.4+float(p.id%4))

func settled(p):
	return absf(p.x-p.target)<.001 and p.turn<=0. and p.pause<=0.

func motion(p,dt,g):
	p.clock+=dt
	p.happy=maxf(0.,p.happy-dt)
	if p.pause>0.:
		p.pause=maxf(0.,p.pause-dt)
		p.fade=absf(p.pause-.28)/.28
		return
	p.fade=1.
	var dx=p.target-p.x
	var reading=p.goal==BOOK or (p.goal==HOBBY and HOBBIES[p.id].place==TABLE_SEAT)
	var sits=not p.sharing and (p.goal==NAP or (reading and p.spots[Plan.CHAIR]!=null))
	if settled(p) and sits: p.bed=p.goal==NAP
	p.seat=move_toward(p.seat,1. if settled(p) and sits else 0.,dt/.68)
	if p.seat>0. and not (sits and settled(p)): return
	if p.happy>0.: return
	if absf(dx)>.001:
		var direction=int(signf(dx))
		if p.facing!=direction and p.turn>0.:
			p.turn=maxf(0.,p.turn-dt)
			p.speed=0.
			return
		p.facing=direction
		p.turn=minf(WALK_TURN,p.turn+dt)
		if p.turn<WALK_TURN: return
		var wanted=minf(1.89*Cast.TEMPO[p.id]*Trait.PACE[Trait.KIND[p.id]],sqrt(2.*7.5*absf(dx)))
		p.speed=move_toward(p.speed,wanted,dt*7.5)
		var distance=minf(absf(dx),dt*p.speed)
		p.x+=direction*distance
		p.stride+=distance
		return
	p.speed=0.
	p.turn=maxf(0.,p.turn-dt)
	if p.turn>0.: return
	p.elapsed+=dt
	if p.busy: return
	var record_at=p.remaining*.65 if p.goal==HOBBY else 1.25
	if not p.recorded and p.elapsed>=record_at:
		p.recorded=true
		match p.goal:
			SIP:
				p.data.meal=g.day*3+(0 if g.hour<11.75 else (1 if g.hour<17.5 else 2))
				p.data.full=minf(100.,p.data.full+35.)
				note(p,g,"喝了一杯热奶")
			SORT:
				p.data.mood=minf(100.,p.data.mood+2.)
				note(p,g,"把绘本按颜色排好了")
			SNACK:
				p.data.full=minf(100.,p.data.full+12.)
				note(p,g,"尝了一颗甜团子")
			NAP: note(p,g,"回床上休息")
			BOOK: note(p,g,"翻开了"+["花草图鉴","海底游记","星座故事"][Family.HOME[p.id]])
			WARM: note(p,g,"在炉火边暖爪爪")
			HOBBY:
				p.data.hobby=g.day
				p.data.mood=minf(100.,p.data.mood+5.)
				if HOBBIES[p.id].clip in ["taste","sip"]: p.data.full=minf(100.,p.data.full+12.)
				note(p,g,HOBBIES[p.id].log)
	if p.elapsed>=p.remaining:
		if p.goal==NAP and night(p,g.hour): p.remaining+=3.
		else: choose(p,g)

func partner(p,g):
	var ids=[]
	for q in tenants.values():
		if not g.community.attending(g,q.id) and not g.daily.action(q.id) and q.id!=p.id and q.level!=p.level and is_same(p.block,q.block) and not q.busy and not q.away and q.goal not in [NAP,HOBBY]: ids.append(q.id)
	# A friend who is asleep, exhausted or already in a scheduled event
	# cannot accept. Try another neighbour instead of dropping the visit.
	var best=-1
	var highest=-INF
	for id in ids:
		var q=tenants[id]
		if night(q,g.hour) or q.data.energy<20.: continue
		var history=g.ties.pairs.get(g.ties.key(p.id,id),[0,0])
		var score=float(100-g.daily.company[id])+mini(history[0],5)*5
		if history[1]==g.day: score-=120.
		if Trait.KIND[p.id]==Trait.KIND[id]: score+=15.
		if score>highest:
			highest=score
			best=id
	return best

func invite(id,g,automatic=false):
	if g.visiting or not tenants.has(id) or g.community.attending(g,id) or g.daily.action(id): return false
	var host=tenants[id]
	if host.busy or host.away or host.goal==NAP or (automatic and host.goal==HOBBY) or night(host,g.hour): return false
	var guest_id=partner(host,g)
	if guest_id<0: return false
	var guest=tenants[guest_id]
	if automatic and Trait.KIND[id]==Trait.SHY and g.ties.level(id,guest_id)==0: return false
	if night(guest,g.hour) or (automatic and guest.data.visited==g.day): return false
	var table=clampf(host.spots[Plan.TABLE].x,-3.7,3.7)
	var topic=0
	if minf(host.data.full,guest.data.full)<59 or Trait.FOODIE in [Trait.KIND[id],Trait.KIND[guest_id]]: topic=1
	elif g.town.money.village.weather(g.day) in [4,7] or Trait.DREAMER in [Trait.KIND[id],Trait.KIND[guest_id]]: topic=2
	meetings.append({"a":host,"b":guest,"stage":0,"time":0.,"seat":table+1.55,"topic":topic})
	host.busy=true
	guest.busy=true
	direct(host,TEA,18.,table-1.55)
	direct(guest,DOOR,18.)
	return true

func finish(pair):
	for p in [pair.a,pair.b]:
		p.busy=false
		p.floor=p.level
		p.fade=1.
		p.pause=0.
		direct(p,IDLE,1.7,p.x)

func meeting(pair,g,dt):
	var host=pair.a
	var guest=pair.b
	if not is_same(tenants.get(host.id),host) or not is_same(tenants.get(guest.id),guest) or host.away or guest.away or not is_same(host.block,guest.block):
		finish(pair)
		return true
	pair.time+=dt
	match pair.stage:
		0,3:
			if settled(guest):
				pair.stage+=1
				guest.pause=.56
				pair.time=0.
		1,4:
			if pair.time>=.28:
				guest.floor=host.level if pair.stage==1 else guest.level
				if pair.stage==1:
					direct(guest,TEA,18.,pair.seat)
					pair.stage=2
					pair.time=0.
				elif guest.pause<=0.:
					finish(pair)
					return true
		2:
			if not settled(host) or not settled(guest): pair.time=0.
			elif pair.time>=10.:
				for p in [host,guest]:
					p.data.mood=minf(100.,p.data.mood+14.)
					p.data.visited=g.day
					if pair.topic==1: p.data.full=minf(100.,p.data.full+9.)
				g.daily.socialized(host.id,guest.id)
				var what=["分享热奶和绘本","分着吃了刚出炉的饼干","一起翻看旅行图册"][pair.topic]
				note(host,g,"和"+Family.NAMES[guest.id]+what)
				note(guest,g,"和"+Family.NAMES[host.id]+what)
				if g.ties.remember(host.id,guest.id,g.day,3):
					g.planet.mark("friend")
					if g.ui.in_apartment(): g.ui.notify(Family.NAMES[host.id]+"和"+Family.NAMES[guest.id]+"   ·   友情 +1")
				direct(guest,DOOR,12.)
				pair.stage=3
	return false

func advance(g,hours):
	var seconds=hours*22.
	refresh-=seconds
	if refresh<=0.: sync(g)
	for who in Family.COUNT:
		if tenants.has(who): continue
		var d=state(who)
		var working=g.town.money.busy(who)
		var asleep=not working and (g.hour<WAKE[who] or g.hour>=BEDTIME[who])
		d.energy=clampf(d.energy+hours*(10. if asleep else (-6. if working else -3.)),0.,100.)
		d.full=maxf(0.,d.full-hours*(4.5 if working else 3.))
		var activity=IDLE
		if asleep: activity=NAP
		elif not working:
			var meal=g.day*3+(0 if g.hour<11.75 else (1 if g.hour<17.5 else 2))
			if d.full<45. and d.meal!=meal:
				activity=SIP
				d.meal=meal
				d.full=minf(100.,d.full+32.)
				note({"data":d},g,"在散步时喝热奶")
			elif (int(g.hour)+who)%5==0: activity=BOOK
			elif d.energy<20.: activity=NAP
		if activity==NAP and not asleep: d.energy=minf(100.,d.energy+hours*8.)
		d.mood=clampf(d.mood+hours*(6. if activity==BOOK else (-1.7 if working else .2)),0.,100.)
		if activity==SIP: d.sip_until=g.hour+.24
		if not asleep and g.hour<d.get("sip_until",0.) and d.sip_until-g.hour<=.24: activity=SIP
		g.town.money.activity[who]=activity
	if tenants.is_empty(): return
	for p in tenants.values():
		if p.travelling!=(g.commute.trips.has(p.id) or g.town.money.village.trip_member(p.id)) or p.away!=(g.town.money.busy(p.id) or p.travelling):
			sync(g)
			break
	for p in tenants.values():
		var d=p.data
		d.full=maxf(0.,d.full-hours*(5.4 if p.away else 4.1))
		var sleeping=not p.away and p.goal==NAP and settled(p)
		d.energy=clampf(d.energy+hours*(11. if sleeping else (-6. if p.away else -3.9)),0.,100.)
		d.mood=clampf(d.mood+hours*(5. if p.goal in [BOOK,WARM] and settled(p) else -1.7),0.,100.)
		if p.away or g.daily.action(p.id) or g.community.attending(g,p.id): continue
		if not p.busy and p.data.visited!=g.day and (g.hour>=(13.5 if Trait.KIND[p.id]==Trait.LIVELY else 14.+p.id*.08) and g.hour<15.5 or g.hour>=19. and g.hour<20.):
			invite(p.id,g,true)
	var steps=maxi(1,ceili(seconds*30.))
	for k in steps:
		for p in tenants.values():
			if p.away: continue
			var task=g.daily.action(p.id)
			if task:
				var aim=NAP if g.daily.in_bed(p.id) else BOOK if task==g.daily.READ else -1
				if aim<0: continue
				if p.goal!=aim: direct(p,aim,2.)
				p.remaining=maxf(p.remaining,p.elapsed+.2)
			motion(p,seconds/steps,g)
		for pair in meetings.duplicate():
			if meeting(pair,g,seconds/steps): meetings.erase(pair)

func label(p):
	if p.away: return "出门了" if p.travelling else "上班中"
	if p.floor!=p.level: return "串门中"
	if p.busy:
		for pair in meetings:
			if pair.a.id==p.id and pair.stage==2: return "招待邻居"
		return "等邻居" if p.goal==TEA else "去串门"
	if p.goal==HOBBY: return ("" if settled(p) else "去")+HOBBIES[p.id].name
	if not settled(p): return "去"+LABELS[p.goal]
	return LABELS[p.goal]

# The prop is rendered in the same rig as both hands. Complete an entire
# loop before the next action, and keep the walk cycle locked to distance.
func pose(p):
	var who=p.id
	var flip=p.facing<0
	if p.sharing and p.goal==NAP and settled(p): return [Cast.frame(who,"nap",8+roundi(2.*sin(p.elapsed))),false,0.]
	if p.seat>0. and p.bed:
		var breath=absf(fposmod(p.elapsed*.64,2.)-1.)
		var frame=roundi(7.*p.seat+6.*(1.-breath)*smoothstep(.85,1.,p.seat))
		return [Cast.frame(who,"nap",frame),false,0.]
	if p.happy>0.: return [Cast.cycle(who,"cheer",1.-p.happy),false,0.]
	if p.turn>0.:
		if p.turn<WALK_TURN:
			var index=roundi(4.*p.turn/WALK_TURN)
			return [Cast.frame(who,"turn",index),flip,Cast.turn_shift(who,index)]
		var stride=(Cast.STRIDE[who]*3.12 if Family.HOME[who]==0 else 1.33)
		return [Cast.cycle(who,"move",p.stride/stride),flip,Cast.PIVOT_X[who]]
	# A pending destination must not show props before the first step.
	if not settled(p): return [Cast.resting(who,p.clock),false,0.]
	if p.goal==HOBBY:
		var u=clampf(p.elapsed/p.remaining,0.,1.)
		match HOBBIES[who].clip:
			"sip": return [Cast.cycle(who,"sip",2.*u),false,0.]
			"taste": return [Cast.cycle(who,"taste",2.*u),false,0.]
			"arrange": return [Cast.frame(who,"arrange",roundi(17*clampf((u-.09)/.76,0.,1.))),false,0.]
			"bubbles": return [Cast.cycle(who,"idle",u*3.),false,0.]
			"book": return [Cast.cycle(who,"book",u*3.),false,0.]
			"song":
				var beat=fposmod(u*2.,1.)
				if beat<.62: return [Cast.cycle(who,"cheer",beat/.62),false,0.]
				return [Cast.breathe(who,(beat-.62)/.38*2.16),false,0.]
			"lantern": return [Cast.cycle(who,"lantern",u*3.),false,0.]
	if p.goal==SORT: return [Cast.frame(who,"shelve",roundi(17.*clampf(p.elapsed/p.remaining,0.,1.))),false,0.]
	if p.goal==SNACK: return [Cast.cycle(who,"taste",p.elapsed/2.8),false,0.]
	if p.goal==SIP: return [Cast.cycle(who,"sip",p.elapsed/3.),false,0.]
	if p.goal==BOOK: return [Cast.cycle(who,"book",p.elapsed/3.15),false,0.]
	if p.goal==WINDOW and p.elapsed>.4 and p.elapsed<p.remaining-.4:
		var look=clampf(minf(p.elapsed-.4,p.remaining-p.elapsed-.4)/.3,0.,1.)
		var frame=roundi(2.*look)
		return [Cast.frame(who,"turn",frame),true,Cast.turn_shift(who,frame)]
	if p.busy:
		for pair in meetings:
			if pair.stage!=2 or pair.time<=0. or (p.id!=pair.a.id and p.id!=pair.b.id): continue
			var local=pair.time-(.67 if p.id==pair.b.id else 0.)
			if local<0.: break
			if local<1.2: return [Cast.cycle(who,"cheer",local/1.2),false,0.]
			if local<4.6: return [Cast.cycle(who,"taste" if pair.topic==1 else "sip",(local-1.2)/3.4),false,0.]
			return [Cast.cycle(who,"book",(local-4.6)/4.7),false,0.]
	return [Cast.resting(who,p.clock),false,0.]

func speech(p):
	for pair in meetings:
		if pair.stage!=2: continue
		if pair.a.id==p.id and pair.time>1. and pair.time<3.5: return ["给你留了一杯热奶。","闻到饼干香了吗？","上次旅行的照片洗好啦！"][pair.topic]
		if pair.b.id==p.id and pair.time>3.65 and pair.time<6.4: return ["我带了新绘本！","留一半给你呀。","这张拍到流星了！"][pair.topic]
		if pair.a.id==p.id and pair.time>7. and pair.time<9.8: return ["我们一起看吧。","下次试试书里的食谱！","我们再一起去吧。"][pair.topic]
	return ""
