extends RefCounted

# Residents belong to leases, not to a camera. Only physical movement and
# visits are transient. Meals, sleep, social credit and memories survive reload.
const Family=preload("res://game/travellers.gd")
const Flats=preload("res://game/apartments.gd")
const Plan=preload("res://game/interior.gd")
const Cast=preload("res://game/crew.gd")
const WAKE=[6.5,7.,6.,7.5,8.,6.5,5.5,9.,7.]
const BEDTIME=[21.,21.5,22.,22.5,23.,21.,20.5,23.75,22.]
const PROFILE=["慢性子，最爱蜂蜜热奶","爱安静，随身带一本花草图鉴","喜欢热闹，总惦记请人喝茶","好奇心强，爱听邻居讲故事","慢悠悠地读海底游记","喜欢午睡，醒来先喝热奶","天刚亮就起来看日出","夜猫子，爱读星座故事","喜欢交朋友，最爱分享点心"]
const LABELS=["休息","喝热奶","读书","睡觉","看风景","去串门","下午茶","烤火"]
enum { IDLE, SIP, BOOK, NAP, WINDOW, DOOR, TEA, WARM }
const WALK_TURN=.22
var tenants={}
var progress={}
var meetings=[]
var refresh=0.

func state(who):
	if not progress.has(who):
		progress[who]={"full":75.,"energy":84.,"mood":74.,"meal":-1,"visited":0,"log":[]}
	return progress[who]

func write(cfg):
	for who in progress: cfg.set_value("household",str(who),progress[who].duplicate(true))

func restore(cfg):
	for who in 9:
		if not cfg.has_section_key("household",str(who)): continue
		var source=cfg.get_value("household",str(who))
		if not source is Dictionary: continue
		var data=state(who)
		for key in ["full","energy","mood"]:
			var v=source.get(key)
			if (v is int or v is float) and is_finite(v): data[key]=clampf(v,0.,100.)
		for key in ["meal","visited"]:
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
	var present={}
	for plot in g.layout.plots:
		if not Flats.residential(plot): continue
		for level in plot[3].size():
			var row=plot[3][level]
			var who=row[Flats.TENANT]
			if who<0: continue
			var fresh=not tenants.has(who)
			var p=tenants.get(who)
			if fresh:
				p={"id":who,"data":state(who),"x":1.62,"target":1.62,"turn":0.,"speed":0.,
					"facing":1,"stride":0.,"goal":IDLE,"elapsed":0.,"remaining":0.,"clock":who*.74,
					"busy":false,"away":false,"seat":0.,"bed":false,"happy":0.,"recorded":false,"cycle":0,
					"floor":level,"level":level,"pause":0.,"fade":1.}
			p.block=plot[3]
			p.block_zone=plot[1]
			if fresh and not g.visiting and g.town.money.chairs[who]: Flats.install_chair(row)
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
						p.seat=1.
						p.bed=true
						p.elapsed=1.
				else: p.target=clampf(destination(p,p.goal),-5.65,5.48)
			present[who]=p
	tenants=present
	refresh=1.

func destination(p,goal):
	var spots=p.spots
	match goal:
		SIP: return spots[Plan.TABLE].x+.22
		BOOK: return spots[Plan.CHAIR].x if spots[Plan.CHAIR]!=null else spots[Plan.BOOKS].x
		NAP: return spots[Plan.BED].x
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
	var meal=g.day*3+(0 if h<11.75 else (1 if h<17.5 else 2))
	p.cycle+=1
	if night(p,h) or data.energy<18.:
		direct(p,NAP,10.)
	elif data.full<30. or (data.meal!=meal and data.full<96.):
		direct(p,SIP,6.)
	elif p.goal!=IDLE:
		direct(p,IDLE,2.3+(p.id%4)*.46,p.x)
	elif h>18. and p.spots[Plan.FIRE]!=null and p.cycle%3==0:
		direct(p,WARM,8.)
	elif (p.id==5 and h>=13. and h<14.) or data.energy<33.:
		direct(p,NAP,9.)
	elif (p.cycle+g.day+p.id)%5 in [0,2] or p.id in [1,4,7] and p.cycle%3!=0:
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
	var sits=p.goal==NAP or (p.goal==BOOK and p.spots[Plan.CHAIR]!=null)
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
		var wanted=minf(1.89*Cast.TEMPO[p.id],sqrt(2.*7.5*absf(dx)))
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
	if not p.recorded and p.elapsed>=1.25:
		p.recorded=true
		match p.goal:
			SIP:
				p.data.meal=g.day*3+(0 if g.hour<11.75 else (1 if g.hour<17.5 else 2))
				p.data.full=minf(100.,p.data.full+35.)
				note(p,g,"喝了一杯热奶")
			NAP: note(p,g,"回床上休息")
			BOOK: note(p,g,"翻开了"+["花草图鉴","海底游记","星座故事"][floori(p.id/3.)])
			WARM: note(p,g,"在炉火边暖爪爪")
	if p.elapsed>=p.remaining:
		if p.goal==NAP and night(p,g.hour): p.remaining+=3.
		else: choose(p,g)

func partner(p,g):
	var ids=[]
	for q in tenants.values():
		if q.id!=p.id and is_same(p.block,q.block) and not q.busy and not q.away and q.goal!=NAP: ids.append(q.id)
	return g.ties.partner(p.id,ids,g.day)

func invite(id,g,automatic=false):
	if g.visiting or not tenants.has(id): return false
	var host=tenants[id]
	if host.busy or host.away or host.goal==NAP or night(host,g.hour): return false
	var guest_id=partner(host,g)
	if guest_id<0: return false
	var guest=tenants[guest_id]
	if night(guest,g.hour) or (automatic and guest.data.visited==g.day): return false
	var table=clampf(host.spots[Plan.TABLE].x,-3.7,3.7)
	meetings.append({"a":host,"b":guest,"stage":0,"time":0.,"seat":table+1.55})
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
				note(host,g,"请"+Family.NAMES[guest.id]+"来喝茶")
				note(guest,g,"和"+Family.NAMES[host.id]+"一起读绘本")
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
	for who in 9:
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
		if p.away: continue
		if not p.busy and p.data.visited!=g.day and (g.hour>=14.+p.id*.08 and g.hour<15.5 or g.hour>=19. and g.hour<20.):
			invite(p.id,g,true)
	var steps=maxi(1,ceili(seconds*30.))
	for k in steps:
		for p in tenants.values():
			if not p.away: motion(p,seconds/steps,g)
		for pair in meetings.duplicate():
			if meeting(pair,g,seconds/steps): meetings.erase(pair)

func label(p):
	if p.away: return "出门了" if p.travelling else "上班中"
	if p.floor!=p.level: return "串门中"
	if p.busy:
		for pair in meetings:
			if pair.a.id==p.id and pair.stage==2: return "招待邻居"
		return "等邻居" if p.goal==TEA else "去串门"
	if not settled(p): return "去"+LABELS[p.goal]
	return LABELS[p.goal]

# The prop is rendered in the same rig as both hands. Complete an entire
# loop before the next action, and keep the walk cycle locked to distance.
func pose(p):
	var who=p.id
	var flip=p.facing<0
	if p.seat>0. and p.bed:
		var breath=absf(fposmod(p.elapsed*.64,2.)-1.)
		var frame=roundi(7.*p.seat+6.*(1.-breath)*smoothstep(.85,1.,p.seat))
		return [Cast.frame(who,"nap",frame),false,0.]
	if p.happy>0.: return [Cast.cycle(who,"cheer",1.-p.happy),false,0.]
	if p.turn>0.:
		if p.turn<WALK_TURN:
			var index=roundi(4.*p.turn/WALK_TURN)
			return [Cast.frame(who,"turn",index),flip,Cast.turn_shift(who,index)]
		var stride=(Cast.STRIDE[who]*3.12 if who<3 else 1.33)
		return [Cast.cycle(who,"move",p.stride/stride),flip,Cast.PIVOT_X[who]]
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
			if local<4.6: return [Cast.cycle(who,"sip",(local-1.2)/3.4),false,0.]
			return [Cast.cycle(who,"book",(local-4.6)/4.7),false,0.]
	return [Cast.resting(who,p.clock),false,0.]

func speech(p):
	for pair in meetings:
		if pair.stage!=2: continue
		if pair.a.id==p.id and pair.time>1. and pair.time<3.5: return "给你留了一杯热奶。"
		if pair.b.id==p.id and pair.time>3.65 and pair.time<6.4: return "我带了新绘本！"
		if pair.a.id==p.id and pair.time>7. and pair.time<9.8: return "我们一起看吧。"
	return ""
