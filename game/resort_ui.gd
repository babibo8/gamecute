extends "res://game/estate_ui.gd"

const Inn=preload("res://game/resort.gd")
const SPA=[preload("res://assets/resort/forest.png"),preload("res://assets/resort/sea.png"),preload("res://assets/resort/cloud.png")]
const DESK="酒店经营"
var inn_tab=0
var inn_kind=0
var inn_worker=0
var inn_greeting=-1
var inn_tea=-10.
var inn_mode=0
var inn_hint=""
var inn_arrival=-10.

func at_resort():
	return panel=="屋内" and indoor>=4 and indoor<g.layout.plots.size() and g.layout.plots[indoor][0]==0

func enter_room(j):
	super.enter_room(j)
	inn_mode=0
	inn_kind=0
	inn_worker=0
	inn_greeting=-1
	inn_tea=-10.
	inn_arrival=tick

func panel_bounds():
	if panel==DESK: return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func act(id):
	if g.visiting:
		super.act(id)
		return
	if id=="innDesk" and at_resort():
		inn_tab=0
		inn_hint=""
		panel=DESK
		toast_time=0.
		return
	if at_resort():
		if id=="innClock":
			g.speed=(g.speed+1)%4
			return
		if id.begins_with("innMode"):
			inn_mode=int(id.right(1))
			return
		if id.begins_with("innPet"):
			inn_greeting=int(id.trim_prefix("innPet"))
			inn_tea=tick
			g.chimes.ding([659,784])
			return
		if id=="innTea":
			inn_greeting=0
			inn_tea=tick
			g.chimes.ding([659,784])
			return
	if panel!=DESK:
		super.act(id)
		return
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	inn_hint=""
	if id=="innClose":
		enter_room(indoor)
		return
	if id.begins_with("innTab"):
		inn_tab=int(id.right(1))
		return
	if id.begins_with("innPal"):
		inn_hint=Inn.invite(g,indoor,int(id.right(1)))
		if inn_hint=="": g.save()
		return
	if id.begins_with("innType"):
		inn_kind=int(id.right(1))
		return
	var result=""
	match id:
		"innDown","innUp":
			var price=clampi(h.price+(-6 if id=="innDown" else 6),24,84)
			Inn.register(g,indoor).price=price
		"innBook":
			var v=neighborhood()
			var origin=v.contact if v.contact!="" else v.GUEST_STARS[(g.day+h.guests.size())%3]
			result=Inn.book(g,indoor,inn_kind,origin)
			if result=="":
				inn_hint="%d 位旅客已入住，房费 +%d"%[Inn.SIZE[inn_kind],Inn.quote(h,inn_kind)]
				g.chimes.ding([659,784,988])
		"innBuild":
			result=Inn.upgrade(g,indoor)
			if result=="":
				g.chimes.ding([523,659,784,1047])
				inn_hint="已建成"+building_name(indoor)+"，可住 %d 位"%Inn.CAP[p[3].level]
				inn_tab=0
		"innPrev","innNext":
			inn_worker+=1 if id=="innNext" else -1
			return
		_:
			if not id.begins_with("innHire"): return
			var pool=Inn.candidates(g,p[1])
			if not pool: return
			var who=pool[posmod(inn_worker,pool.size())]
			var role=int(id.right(1))
			result=Inn.hire(g,indoor,role,who)
			if result=="": inn_hint=FRIENDS.NAMES[who]+"已到岗，工资已发放"
	if result!="": inn_hint=result
	else: g.save()

func dialog():
	if panel!=DESK:
		super.dialog()
		return
	var p=g.layout.plots[indoor]
	var z=p[1]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	var cap=Inn.CAP[h.level]
	var n=h.guests.size()
	var wanted=mini(cap-h.pals.size(),Inn.demand(h,g.day,z))
	draw_texture_rect(SPA[z],Rect2(Vector2.ZERO,Layout.BASE),false,Color("a89086"))
	rect(107,52,1226,705,34,FACE,GOLD,3,14)
	word(156,108,462,"Lv.%d   "%(h.level+1)+Inn.TITLE[z][h.level],29,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(626,108,564,"已留位 %d / %d     ·     口碑 %d     ·     %d 金币"%[n+h.pals.size(),cap,h.rep,g.coins],21,TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	button("innClose",1232,82,56,48,"×",HONEY,INK,24)
	for j in 5:
		button("innTab"+str(j),154+229*j,160,215,54,["接待旅客","扩建酒店","员工排班","收支与评价","邀请伙伴"][j],TEAL if j==inn_tab else Color("f4dfbf"),WHITE if j==inn_tab else INK,21)
	rect(154,243,407,408,25,Color("f6e2c3"))
	var tier=mini(3,h.level+int(inn_tab==1))
	if inn_tab==2:
		var pool=Inn.candidates(g,z)
		if pool:
			var who=pool[posmod(inn_worker,pool.size())]
			paint_actor(Crew.resting(who,tick),Vector2(358,412),268)
			word(215,562,285,FRIENDS.NAMES[who],24,INK)
			button("innPrev",185,536,56,48,"‹")
			button("innNext",474,536,56,48,"›")
		else: word(163,451,390,"本地暂时没有空闲精灵",22)
		word(164,617,385,Layout.REGIONS[z]+"  ·  可应聘 %d 位"%pool.size(),18,TEAL)
	else:
		if tier: draw_resort(tier-1,z,Rect2(200,259,316,308))
		else: draw_icon(0,Rect2(208,254,300,310))
		word(168,587,379,Inn.TITLE[z][tier],24)
		word(164,622,386,Layout.REGIONS[z]+"   ·   可住 %d 位"%Inn.CAP[tier],18,BROWN)
	match inn_tab:
		0:
			word(589,278,274,"每位基础房价",22)
			button("innDown",874,251,61,49,"−",HONEY)
			word(934,278,196,"%d 金币"%h.price,23,TEAL)
			button("innUp",1130,251,61,49,"＋",HONEY)
			word(584,339,683,"%s   ·   预计可再接待 %d 位   ·   入住率 %d%%"%["旺季" if Inn.peak(g.day,z) else "平季",maxi(0,wanted-n),roundi(100.*n/cap)],19,BROWN)
			for j in 4:
				var label=Inn.ROOMS[j]+"   %d 位  ·  %d 金币"%[Inn.SIZE[j],Inn.quote(h,j)]
				if j==3 and h.level<2: label="豪华套房   ·   三级解锁"
				button("innType"+str(j),610+(j%2)*330,383+floori(j/2.)*78,313,60,label,HONEY if inn_kind==j else Color("f5e6cf"),INK,19)
			if n+h.pals.size()==cap: word(605,592,646,"今晚客满啦，明天再来吧",24,TEAL)
			else: button("innBook",611,563,642,65,"接待一组    ·    +%d 金币"%Inn.quote(h,inn_kind),TEAL,WHITE,23)
		1:
			word(600,303,661,"Lv.%d   "%(tier+1)+Inn.TITLE[z][tier],30,TEAL)
			word(600,377,661,["","双人房和家庭房，接待结伴出游的旅客","开放温泉浴池和豪华套房","扩建双层休息区，迎接大型旅行团"][tier],21)
			word(600,443,661,"接待容量   %d  →  %d 位"%[cap,Inn.CAP[tier]],23)
			word(600,506,661,"保留住客、员工、房价和历史收入",18,BROWN)
			if tier==h.level: word(600,588,661,"已是最高等级",23,TEAL)
			else: button("innBuild",610,558,643,65,"确认扩建   −%d 金币"%Inn.COST[tier],TEAL,WHITE,22)
		2:
			for j in 3:
				var y=295+j*126
				var worker=h.staff[j]
				word(607,y,202,Inn.ROLES[j]+"   ·   %d 金币"%Inn.PAY[j],21)
				word(616,y+43,380,["每小时自动接待一组旅客","客满时保持整洁，改善评价","供应早餐和茶点，提升口碑"][j],18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
				if worker>=0: word(1018,y+15,224,FRIENDS.NAMES[worker]+" 值班中",20,TEAL)
				elif Inn.candidates(g,z): button("innHire"+str(j),1046,y-14,192,55,"聘用至午夜",TEAL,WHITE,18)
				if j<2: line(618,y+87,1245,y+87,GOLD,1)
		3:
			for j in 6: word(594+j*112,268,110,["日期","入住","房费","工资","扩建","净收"][j],18,BROWN)
			for i in h.book.size():
				var r=h.book[i]
				var data=[str(r[0])+" 日",r[4],r[1],-r[2],-r[3],r[1]-r[2]-r[3]]
				for j in 6: word(594+j*112,311+i*39,110,data[j],18,TEAL if j==5 else INK)
			if not h.book: word(600,408,661,"还没有入住记录",21,BROWN)
			rect(606,573,646,72,15,Color("f6e2c3"))
			word(615,607,628,h.review if h.review!="" else "客人会在午夜退房后留下评价",18)
		4:
			word(598,277,660,"在本地选几位伙伴一起玩   ·   已邀请 %d 位"%h.pals.size(),21,TEAL)
			var locals=g.friends.locals(z)
			var slot=0
			for who in 9:
				if who not in locals and who not in h.pals: continue
				var x=613+slot%3*219
				var y=313+floori(slot/3.)*105
				slot+=1
				var chosen=who in h.pals
				var label="送回" if chosen else ("邀请" if who in off_duty(z) else "忙碌")
				button("innPal"+str(who),x,y,205,93,"",TEAL if chosen else Color("f4dfbf"))
				paint_actor(Crew.resting(who,tick),Vector2(x+47,y+45),89)
				word(x+91,y+34,104,FRIENDS.NAMES[who],18,WHITE if chosen else INK)
				word(x+91,y+63,104,label,16,FACE if chosen else BROWN)
			if slot==0: word(600,421,652,"用星铃电梯带伙伴到这里来吧",20)
	var guide=["22 点前可入住，午夜退房。降价能吸引更多客人，调价只影响新订单。","酒店会占用更多土地，升级前请留出空地。","工资即时发放，员工当天不会再去其他店铺上班。","最近七个营业日的净收已扣除工资和扩建费用。","免费做客到午夜，每位留一个床位，忙碌时会暂时离开。再点一次可送回。"]
	word(155,704,1130,inn_hint if inn_hint!="" else guide[inn_tab],20,TEAL if inn_hint!="" else BROWN)

func draw_room():
	if not at_resort():
		super.draw_room()
		return
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	var present=h.guests.duplicate()
	var z=p[1]
	for who in h.pals:
		if who in off_duty(z): present.append({"who":who,"local":true})
	var n=present.size()
	var cap=Inn.CAP[h.level]
	if not h.level and not n and h.staff.max()<0:
		if tourist_origin!="": enter_room(indoor)
		super.draw_room()
		if not g.visiting: button("innDesk",1098,24,311,51,"酒店经营   ·   扩建到 3 位",TEAL,WHITE,19)
		return
	draw_texture_rect(SPA[z] if h.level>=2 else ROOMS[0],Rect2(Vector2.ZERO,Layout.BASE),false)
	var pool=h.level>=2
	var bathing=pool and (inn_mode==2 or (inn_mode==0 and g.hour>=15.))
	var food=inn_mode==1 or (inn_mode==0 and g.hour>=6. and g.hour<11.)
	var bathers=mini(6,n) if bathing else 0
	if pool:
		for j in 22:
			var t=fposmod(j*.42+tick*.26,1.)
			dot(289+j*39+14.*sin(t*4.+j),402.-130.*t,t*26.,Color(1.,.94,.83,.09*sin(PI*t)))
	for j in n:
		var a=present[j]
		var who=a.who
		var t=tick*.26+j*.367
		var wet=j<bathers
		var row=1 if j>=6 else 0
		var count=mini(n-row*6,6)
		var spacing=minf(264.,1030./count)
		var x=720+(j%6-(count-1)*.5)*spacing
		var y=649. if n<=6 else 510.+row*164.
		var size=minf(339.,spacing*1.28) if n<=6 else 208.
		var clip="sip" if j%2 else "sit"
		if food: clip="taste" if h.staff[2]>=0 or j%2 else "sip"
		elif not bathing and (g.hour>=21. or g.hour<6.): clip="nap"
		var tex=Crew.cycle(who,clip,t)
		var elapsed=tick-inn_arrival-j*.13
		if not wet and elapsed<1.35 and watch_id<0 and not g.visiting:
			var left=x>720
			var distance=minf(182.,size*.59)
			var u=smoothstep(0.,1.05,elapsed)
			var walk_x=x+(1.-u)*(distance if left else -distance)
			var turn=roundi(4.*(1.-smoothstep(1.05,1.35,elapsed)))
			var shift=Crew.PIVOT_X[who] if elapsed<1.05 else Crew.turn_shift(who,turn)
			tex=Crew.frame(who,"move",Crew.step_index(who,u,distance,size,1.05)) if elapsed<1.05 else Crew.frame(who,"turn",turn)
			var alpha=smoothstep(-.1,.24,elapsed)
			if alpha>0.:
				var center=Vector2(walk_x+shift*size*(1. if left else -1.),y-(Crew.FEET[who]-.5)*size)
				if who>=3: center.y-=size*.076+4.*sin(t*6.)
				if alpha>.35: shadow_at(Vector2(walk_x,y),size*.31)
				draw_texture_rect(tex,Rect2(center-Vector2.ONE*size*.5,Vector2(-size if left else size,size)),false,Color(1,1,1,alpha))
		elif wet:
			var water=[429.,411.,389.][z]
			size=204. if n<=6 else 177.
			x=720+(j-(bathers-1)*.5)*minf(225.,900./bathers)
			y=water+4.*sin(t*5.)
			tex=Crew.resting(who,tick+j)
			var cut=.706+.016*sin(t*6.)
			draw_texture_rect_region(tex,Rect2(x-size*.5,y-size*cut,size,size*cut),Rect2(Vector2.ZERO,tex.get_size()*Vector2(1.,cut)))
			for k in 3:
				var wave=fposmod(t+k/3.,1.)
				draw_set_transform(Vector2(x,y),0.,Vector2(1.,.12))
				draw_arc(Vector2.ZERO,size*(.31+.24*wave),0.,TAU,40,Color(1.,1.,1.,.7-wave*.7),2.,true)
			draw_set_transform(Vector2.ZERO)
		else:
			shadow_at(Vector2(x,y),size*.31)
			var center=Vector2(x,y-(Crew.FEET[who]-.5)*size)
			if who>=3: center.y-=size*.076+4.*sin(t*6.)
			if tick-inn_tea<2.7 and inn_greeting==j: tex=Crew.cycle(who,"sip",(tick-inn_tea)/2.7)
			paint_actor(tex,center,size,j%2==1)
		target("innPet"+str(j),x-spacing*.43,y-size*.71,spacing*.86,size*.71)
	for role in 3:
		var w=h.staff[role]
		if w<0: continue
		var foot=[Vector2(106,666),Vector2(1330,650),Vector2(1307,431)][role]
		var motion=Crew.cycle(w,["work","polish","knead"][role],tick*.34)
		shadow_at(foot,52)
		paint_actor(motion,foot-Vector2(0,70),198,role>0)
		rect(foot.x-71,foot.y-2,142,32,13,FACE,GOLD,1,3)
		word(foot.x-71,foot.y+14,142,Inn.ROLES[role]+" · "+FRIENDS.NAMES[w],15)
	if g.visiting or watch_id>=0: return
	button("mapBack",25,24,160,49,"‹  世界地图",FACE,INK,20)
	rect(434,24,572,54,25,FACE,GOLD,2,6)
	word(441,51,558,"Lv.%d  %s    ·    到店 %d / %d"%[h.level+1,Inn.TITLE[z][h.level],n,cap],22)
	button("innClock",1188,24,227,49,"%02d:%02d  ·  %s"%[int(g.hour),int(g.hour*60)%60,["暂停","1×","3×","8×"][g.speed]],TEAL,WHITE,19)
	if inn_greeting in range(n) and tick-inn_tea<3.6:
		var a=present[inn_greeting]
		rect(424,99,592,56,22,FACE,GOLD,2,5)
		if a.get("local",false): word(431,127,578,FRIENDS.NAMES[a.who]+"   ·   "+FRIENDS.GREET[a.who],18)
		else: word(431,127,578,"%s  ·  %s  ·  %s  ·  房费 %d"%[a.origin,FRIENDS.SPECIES[a.who],Inn.ROOMS[a.kind],a.cost],19)
	elif not n:
		rect(473,473,494,64,25,FACE,GOLD,2,5)
		word(478,505,484,"打开酒店经营，接待今天的第一组旅客",21)
	for j in (3 if pool else 2):
		button("innMode"+str(j),53+j*176,728,161,53,["随时间","早餐茶点","温泉时光"][j],TEAL if j==inn_mode else FACE,WHITE if j==inn_mode else INK,19)
	if n: button("innTea",623,728,185,53,"请喝热茶",FACE,INK,20)
	button("innDesk",1016,722,376,61,"酒店经营   ·   "+("接待与扩建" if h.level<3 else "查看今日收支"),TEAL,WHITE,21)
