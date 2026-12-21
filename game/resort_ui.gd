extends "res://game/estate_ui.gd"

const Inn=preload("res://game/resort.gd")
const Club=Inn.Extras
const SPA=[preload("res://assets/resort/forest.png"),preload("res://assets/resort/sea.png"),preload("res://assets/resort/cloud.png")]
const DESK="酒店经营"
var inn_tab=0
var inn_kind=0
var inn_worker=0
var inn_greeting=-1
var inn_tea=-10.
var inn_mode=0
var inn_hint=""
var booked_room=0

func at_resort():
	return panel=="屋内" and indoor>=4 and indoor<g.layout.plots.size() and g.layout.plots[indoor][0]==0

func enter_room(j):
	super.enter_room(j)
	inn_mode=0
	inn_kind=0
	inn_worker=0
	inn_greeting=-1
	inn_tea=-10.
	booked_room=0

func panel_bounds():
	if panel==DESK: return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func act(id):
	if g.visiting:
		super.act(id)
		return
	if id=="innDesk" and at_resort():
		inn_tab=0
		booked_room=0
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
		inn_hint=Inn.invite(g,indoor,int(id.trim_prefix("innPal")))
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
				booked_room=p[3].guests.back().room
				inn_hint="%d 室已留好，房费 +%d。关闭经营页可跟随旅客。"%[booked_room,Inn.quote(h,inn_kind)]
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
	var wanted=mini(cap-h.pals.size(),Inn.demand(h,g.day,z,g.city.attraction(g,z)))
	draw_texture_rect(SPA[z],Rect2(Vector2.ZERO,Layout.BASE),false,Color("a89086"))
	rect(107,52,1226,705,34,FACE,GOLD,3,14)
	word(156,108,462,"Lv.%d   "%(h.level+1)+Inn.TITLE[z][h.level],29,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(626,108,564,"已留位 %d / %d     ·     口碑 %d     ·     %d 金币"%[n+h.pals.size(),cap,h.rep,g.coins],21,TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	button("innClose",1232,82,56,48,"×",HONEY,INK,24)
	for j in 7:
		button("innTab"+str(j),153+163*j,160,155,54,["接待旅客","扩建酒店","员工排班","收支与评价","结伴旅行","星级与服务","度假村"][j],TEAL if j==inn_tab else Color("f4dfbf"),WHITE if j==inn_tab else INK,21)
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
		if h.get("skin",0): draw_skin(h.skin,Rect2(200,259,316,308))
		elif tier: draw_resort(tier-1,z,Rect2(200,259,316,308))
		else: draw_icon(0,Rect2(208,254,300,310))
		word(168,587,379,Inn.TITLE[z][tier],24)
		word(164,622,386,"%d 星   ·   "%Club.stars(h)+Layout.REGIONS[z]+"   ·   可住 %d 位"%Inn.CAP[tier],18,BROWN)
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
			if g.hour<9.: word(605,592,646,"9 点退房后可接待新旅客",24,TEAL)
			elif g.hour>=22.: word(605,592,646,"今晚停止接待，明早 9 点再来吧",24,TEAL)
			elif n+h.pals.size()==cap: word(605,592,646,"今晚客满啦，明天再来吧",24,TEAL)
			else: button("innBook",611,563,642,65,"接待一组    ·    +%d 金币"%Inn.quote(h,inn_kind),TEAL,WHITE,23)
		1:
			word(600,303,661,"Lv.%d   "%(tier+1)+Inn.TITLE[z][tier],30,TEAL)
			word(600,377,661,["","双人房和家庭房，接待结伴出游的旅客","开放温泉浴池和豪华套房","扩建客房与休息区，迎接大型旅行团"][tier],21)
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
			for j in 9: word(589+j*76,268,74,["日期","房费","餐饮","温泉","材料","工资","建设","活动","净收"][j],17,BROWN)
			for i in h.book.size():
				var r=h.book[i]
				var e=Club.totals(h,r[0])
				var fair=Inn.Holiday.current(h,r[0])
				var event_income=maxi(0,fair[1])-Inn.Holiday.FEE if fair else 0
				event_income+=Inn.Holiday.ticket_income(h,r[0])
				var data=[str(r[0])+" 日",r[1],e[1],e[2],-e[3],-r[2],-r[3]-e[4],event_income,event_income+r[1]-r[2]-r[3]+e[1]+e[2]-e[3]-e[4]]
				for j in 9: word(589+j*76,311+i*39,74,data[j],16,TEAL if j==8 else INK)
			if not h.book: word(600,408,661,"还没有入住记录",21,BROWN)
			rect(606,573,646,72,15,Color("f6e2c3"))
			word(615,607,628,h.review if h.review!="" else "客人会在次日退房后留下评价",18)
		4:
			var pair="请先邀请两位伙伴"
			if h.pals.size()>=2: pair=FRIENDS.NAMES[h.pals[0]]+"  ×  "+FRIENDS.NAMES[h.pals[1]]
			word(591,269,336,pair,21,TEAL)
			button("goTrail",936,241,316,53,"跟随旅伴" if h.has("trip") else "结伴出发   ·   3 小时",TEAL,WHITE,20)
			var locals=g.friends.locals(z)
			var slot=0
			for who in FRIENDS.COUNT:
				if who not in locals and who not in h.pals: continue
				var x=613+slot%3*219
				var y=307+floori(slot/3.)*71
				slot+=1
				var chosen=who in h.pals
				var label="旅行中" if who in neighborhood().touring else "送回" if chosen else ("邀请" if who in off_duty(z) else "忙碌")
				button("innPal"+str(who),x,y,205,64,"",TEAL if chosen else Color("f4dfbf"))
				paint_actor(Crew.resting(who,tick),Vector2(x+39,y+32),69)
				word(x+72,y+20,126,FRIENDS.NAMES[who],18,WHITE if chosen else INK)
				word(x+72,y+45,126,label,16,FACE if chosen else BROWN)
			if slot==0: word(600,421,652,"用星铃电梯带伙伴到这里来吧",20)
	var guide=["9 至 22 点可入住，次日 9 点退房。降价能吸引更多客人，调价只影响新订单。","酒店会占用更多土地，升级前请留出空地。","工资即时发放，员工当天不会再去其他店铺上班。","建设含装修、扩建和游乐设施。活动列含节庆净额与游乐园门票。","每天 8 至 20 点可组织一次旅行。前两位受邀伙伴同行，免费留床至午夜。"]
	word(155,704,1130,inn_hint if inn_hint!="" else guide[inn_tab],20,TEAL if inn_hint!="" else BROWN)
