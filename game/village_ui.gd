extends "res://game/shop_ui.gd"

const PARLOR=preload("res://assets/world/parlor.png")
const OBJECTS=preload("res://assets/world/furnishings.png")
const TABS=["店务","排班","农场","聚餐","旅行"]
const VILLAGE="小镇生活"
var village_page=0
var village_from=""
var resort_index=0
var offer_id=0
var seed=0
var decor_draft=[]
var furniture_tool=-1
var drag_index=-1
var furniture_history=[]
var saved_drag=[]
var drag_at=Vector2.ZERO
var lounge_start=0.

func neighborhood():
	return g.town.money.village

func prop(kind,pos,size,alpha=1.):
	var uv=Vector2(kind%3*418,floori(kind/3.)*418)
	draw_texture_rect_region(OBJECTS,Rect2(pos-size*.5,size),Rect2(uv+Vector2(3,3),Vector2(412,412)),Color(1,1,1,alpha))

func bar():
	super.bar()
	var v=neighborhood()
	var label="小镇  ·  "+v.WEATHER[v.weather(g.day)]
	if v.meet: label="小镇  ·  朋友聚餐"
	button("village",690,27,178,47,label,TEAL,WHITE,18)

func panel_bounds():
	if panel in [VILLAGE,"同桌","店铺布置"]: return Rect2(0,0,1440,810)
	return super.panel_bounds()

func managed_sites():
	var entries=[]
	for j in g.layout.plots.size():
		var p=g.layout.plots[j]
		if p[0] not in Town.Map.STORES: continue
		var t=g.town.outlet(p)
		var i=Town.Map.STORES.find(p[0])%3
		if t and t.level[i]: entries.append(j)
	return entries

func pick_shop(j):
	shop_plot=j
	district=Town.Map.STORES.find(g.layout.plots[j][0])%3
	var s=neighborhood().site(store(),district)
	offer_id=maxi(0,s.contract)
	if s.contract<0 and store().team.worker[district]>=0: offer_id=store().team.worker[district]

func open_village():
	village_from=panel
	var entries=managed_sites()
	village_page=0 if entries else 2
	if entries:
		var j=active_shop(district)
		pick_shop(j if j in entries else entries[0])
	if neighborhood().meet: village_page=3
	panel=VILLAGE
	toast_time=0.

func act(id):
	if id=="village":
		open_village()
		return
	if panel=="同桌":
		match id:
			"returnTea": panel=VILLAGE
			"giveBerry":
				if neighborhood().gift(g):
					g.save()
					g.chimes.ding([784,988,1175])
				else: notify("农场收获一份草莓就可以分享")
			_: super.act(id)
		return
	if panel!=VILLAGE:
		super.act(id)
		return
	var v=neighborhood()
	var entries=managed_sites()
	var i=district
	var t=store()
	var on_duty=active_shop(i) in entries
	var result=""
	if id.begins_with("vt"):
		village_page=int(id.right(1))
		return
	if id.begins_with("seed"):
		seed=int(id.right(1))
		return
	if id.begins_with("field"):
		var n=int(id.right(1))
		if v.fields[n][0]<0:
			v.plant(g,n,seed)
		elif not v.harvest(g,n): result="还没成熟，或仓库已满"
	elif id=="leaveVillage":
		panel=village_from
		return
	elif id=="openStores":
		panel="街区"
		shop_plot=-1
		act("outlets")
		return
	elif id in ["prevResort","nextResort","openResort"]:
		var group=resort_list()
		if not group: return
		if id!="openResort":
			resort_index=posmod(resort_index+(-1 if id=="prevResort" else 1),group.size())
		else:
			var j=group[resort_index%group.size()]
			g.ui.open_world()
			g.ui.region(g.layout.plots[j][1])
			g.ui.center_plot(j)
			g.ui.remember_view(j)
			g.ui.enter_room(j)
			g.ui.act("innDesk")
		return
	elif id=="arriveStar":
		result=v.lodge(g,v.contact if v.contact!="" else v.GUEST_STARS[g.day%3])
	elif id=="visitGuest" and v.guest_room(g)>=0:
		var j=v.guest_room(g)
		g.ui.open_world()
		g.ui.region(v.guest.zone)
		g.ui.center_plot(j)
		g.ui.remember_view(j)
		g.ui.enter_room(j)
		g.ui.room_key=v.guest.room
		return
	elif id=="seeTea" and v.meet:
		if v.meet.sat:
			panel="同桌"
			lounge_start=tick
		else:
			g.ui.open_world()
			if not g.speed: g.speed=1
			tracker=v.meet.ids[0]
		return
	elif on_duty:
		var s=v.site(t,i)
		match id:
			"nextOutlet","prevOutlet":
				var k=entries.find(active_shop(i))
				pick_shop(entries[posmod(k+(1 if id=="nextOutlet" else -1),entries.size())])
				return
			"toStore": panel="店内"
			"price0","price1","price2": s.price=int(id.right(1))
			"toDecor":
				decor_draft=s.decor.duplicate(true)
				furniture_history.clear()
				furniture_tool=-1
				drag_index=-1
				panel="店铺布置"
				return
			"rosterNext","rosterPrev":
				offer_id=posmod(offer_id+(1 if id=="rosterNext" else -1),FRIENDS.COUNT)
				return
			"signJob":
				if t.money.chapters.retired[offer_id]: result="这位伙伴已退休，可以在精灵人生里复工"
				elif not v.sign(t,i,offer_id): result="已有长期工作或满意度过低"
			"endJob": v.end_contract(t,i)
			"changeShift":
				s.shift=1-s.shift
				t.daily[i]=true
			"restDay": s.rest=0 if s.rest==g.day+1 else g.day+1
			"supply":
				var n=v.deliver(g,t,i)
				result="送到门店 %d 份"%n if n else "没有可配送的原料或库存已满"
			"invitePair":
				result=v.invite(g,t,i,g.layout.plots[active_shop(i)][1],false)
				if result=="" and not g.speed: g.speed=1
	if result!="": notify(result)
	g.save()

func dialog():
	if panel=="店铺布置":
		decor_frame()
		return
	if panel=="同桌":
		tea_room()
		return
	if panel!=VILLAGE:
		super.dialog()
		if panel=="店内" and watch_id<0:
			button("village",1010,751,392,44,"小镇生活   ·   定价 / 排班 / 布置",TEAL,WHITE,18)
		return
	var v=neighborhood()
	var entries=managed_sites()
	var t=store()
	var i=district
	var ready=active_shop(i) in entries
	draw_texture_rect(PARLOR,Rect2(0,0,1440,810),false,Color("a48072"))
	rect(115,57,1210,698,33,FACE,GOLD,3,18)
	word(154,112,237,VILLAGE,34,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(356,114,355,"%s    %02d:%02d   ·   %s"%[v.date(g.day),int(g.hour),int(g.hour*60)%60,v.WEATHER[v.weather(g.day)]],20,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	icon("coin",1060,112)
	word(1088,112,119,g.coins,23)
	button("leaveVillage",1230,86,56,48,"×",Color("f6d9bb"),INK,26)
	for j in 5:
		button("vt"+str(j),155+j*229,164,213,51,TABS[j],TEAL if j==village_page else Color("f4ddbb"),WHITE if j==village_page else INK,21)
	if ready:
		button("prevOutlet",157,241,54,42,"‹",PALE[1],INK,24)
		word(222,263,399,t.title(i),22)
		button("nextOutlet",638,241,54,42,"›",PALE[1],INK,24)
		word(708,263,364,"%s   ·   现货 %d / 12"%[Town.Map.REGIONS[g.layout.plots[active_shop(i)][1]],t.stock[i]],18,BROWN)
		button("toStore",1109,239,167,45,"进入门店",TEAL,WHITE,18)
	else:
		word(160,263,872,"从街区开店，或在世界地图建一家新分店",20,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		button("openStores",1109,239,167,45,"门店总览",TEAL,WHITE,18)
	line(155,307,1284,307,GOLD,1.4)
	if not ready and village_page in [0,1]:
		prop(4,Vector2(720,457),Vector2.ONE*208)
		word(300,614,840,"开业后可以定价、装修、签约和排班",23,BROWN)
		return
	match village_page:
		0: operations(t,i)
		1: contracts(t,i)
		2: farm(t,i,ready)
		3: invitation(t,i,ready)
		4: tourism()

func operations(t,i):
	var v=neighborhood()
	var s=v.site(t,i)
	var flow=v.traffic(g,t,i,g.layout.plots[active_shop(i)])
	rect(157,336,515,362,25,Color("f6e5c9"))
	word(180,381,462,"额外客流    %.2f 人 / 时"%(flow[0]*.01),25,TEAL)
	var labels=["道路与邻里","天气","用餐时段","定价","布置","景点引流","商圈与供求"]
	for j in 7:
		var y=420+32*j
		word(202,y,240,labels[j],19,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(476,y,145,"%+.2f"%(flow[j+1]*.01),20,TEAL if flow[j+1]>=0 else CORAL,HORIZONTAL_ALIGNMENT_RIGHT)
	word(179,660,472,"基础 0.40   ·   口碑 %+0.2f"%((s.rep-60)*.01),17,BROWN)
	word(716,368,550,"每份 %d 金币    ·    口碑 %d / 100"%[t.sales(i,1),s.rep],23)
	for j in 3:
		button("price"+str(j),724+j*182,411,169,54,["优惠 85%","原价","精品 120%"][j],TEAL if j==s.price else PALE[1],WHITE if j==s.price else INK,18)
	word(716,511,550,"路过 %d   ·   缺货 %d   ·   旅客消费 %d 次"%[s.visits,s.missed,s.tourist],19)
	word(716,561,550,"有意购买 %d 人    ·    同类库存 %d    ·    周边业态 %d"%[flow[8],flow[9],flow[10]],17,BROWN)
	button("toDecor",731,612,519,60,"自由布置店面    ›",TEAL,WHITE,22)

func contracts(t,i):
	var v=neighborhood()
	var s=v.site(t,i)
	var who=s.contract if s.contract>=0 else offer_id
	rect(156,334,448,362,22,Color("f2e3cb"))
	paint_actor(Crew.resting(who,tick),Vector2(379,459),231)
	if s.contract<0:
		button("rosterPrev",179,450,49,48,"‹")
		button("rosterNext",532,450,49,48,"›")
	word(173,606,412,FRIENDS.NAMES[who]+"   ·   满意度 %d"%v.morale[who],22)
	word(173,653,412,"时薪 %d    ·    每班预付 %d 金币"%[t.rate(i,who),8*t.rate(i,who)],18,BROWN)
	word(639,370,624,"长期雇员" if s.contract>=0 else "选择一位固定店员",25)
	button("changeShift",661,421,581,57,["早班    08:00 — 16:00","晚班    14:00 — 22:00"][s.shift],PALE[1])
	if s.contract>=0:
		button("restDay",661,502,278,52,"取消明日休假" if s.rest==g.day+1 else "明天放假",TEAL,WHITE,19)
		button("endJob",954,502,288,52,"解除长期合约",PALE[0],INK,19)
	else: button("signJob",661,502,581,52,"签约并开启每日排班",TEAL,WHITE,20)
	var label="今日休假" if s.rest==g.day else ("每日排班已开启" if t.daily[i] else "每日排班关闭")
	word(632,609,639,label+"   ·   开班前一小时出发，需有通路",18,BROWN)
	word(632,656,639,"每班满意度 −12，休假恢复 32，低于 25 会辞职",18,BROWN)

func farm(t,i,ready):
	var v=neighborhood()
	for j in 3:
		var x=157+j*382
		var n=v.fields[j][0]
		var left=maxf(0.,v.fields[j][1]-v.now(g))
		var kind=n if n>=0 else seed
		button("seed"+str(j),x,327,361,45,v.CROPS[j]+"   仓库 %d"%v.pantry[j],TEAL if seed==j else PALE[1],WHITE if seed==j else INK,18)
		rect(x,389,361,226,21,Color("f5e4c8"),GOLD,1,4)
		var scale=157.-left*6.
		prop(6+kind,Vector2(x+181,467),Vector2.ONE*scale,.37 if n<0 else 1.)
		var label="种植"+v.CROPS[seed] if seed!=2 else "放置蜂箱"
		if n>=0: label="还需 %d 分钟"%ceili(left*60) if left>0 else "收获"+v.CROPS[n]
		button("field"+str(j),x+37,552,287,45,label,CORAL if n>=0 and left==0 else FACE,WHITE if n>=0 and not left else INK,18)
	var which=v.INPUT[t.menu(i)] if ready else -1
	if which>=0:
		word(146,673,736,"%s  →  %s    ·    累计配送 %d 份"%[v.CROPS[which],Town.GOODS[t.menu(i)],v.site(t,i).delivered],20)
		button("supply",909,644,363,55,"原料送到本店",TEAL,WHITE,20)
	else: word(155,674,1131,"选种类，再点空地。草莓送烘焙屋，小麦送面馆，蜂蜜送咖啡馆。",19,BROWN)

func invitation(t,i,ready):
	var v=neighborhood()
	if v.meet:
		var m=v.meet
		var a=m.ids[0]
		var b=m.ids[1]
		for j in 2: paint_actor(Crew.resting(m.ids[j],tick+1.2*j),Vector2(352+248*j,489),272)
		word(196,652,550,FRIENDS.NAMES[a]+"   ♥ "+str(g.ties.level(a,b))+"   "+FRIENDS.NAMES[b],23)
		var shop=g.town if not m.id else g.town.branches[m.id]
		word(728,409,518,shop.title(m.slot),24)
		var paid="各付 %d 金币"%m.price if m.price else "房东请客"
		if m.get("treat",false): paid=FRIENDS.NAMES[a]+"请客   ·   %d 金币"%(m.price*2)
		word(728,474,518,paid,21,BROWN)
		button("seeTea",790,553,391,60,"坐到窗边看看" if m.sat else "跟随赴约",TEAL,WHITE)
		return
	prop(0,Vector2(382,492),Vector2.ONE*354)
	word(602,385,641,"每天一次   ·   08:00 到 20:00",24)
	word(602,447,641,"伙伴会在 11、15、18 点尝试约饭，费用各自承担。",18,BROWN)
	word(602,486,641,"房东也能请客，消耗两份现货，备好草莓还能送礼。",18,BROWN)
	if v.last_date==g.day: word(602,599,641,"今天的聚餐结束了，明天再约吧",21,TEAL)
	elif ready and t.menu(i) in [0,3,4]: button("invitePair",712,564,411,61,"请两位伙伴来吃饭",TEAL,WHITE)
	else: word(602,599,641,"请选择开业的烘焙屋、咖啡馆或面馆",20,TEAL)

func resort_list():
	var group=[]
	for j in range(4,g.layout.plots.size()):
		if g.layout.plots[j][0]==0: group.append(j)
	return group

func tourism():
	var v=neighborhood()
	var origin=v.contact if v.contact!="" else v.GUEST_STARS[g.day%3]
	var a=v.guest
	rect(157,335,432,362,22,Color("f4e2c5"))
	paint_actor(Crew.resting(a.who if a else (g.day+origin.length())%FRIENDS.COUNT,tick),Vector2(374,461),246)
	word(168,582 if a else 609,409,"来自 "+(a.origin if a else origin),21)
	if not a: button("arriveStar",221,635,302,45,"邀请住进别馆",TEAL,WHITE,18)
	else:
		word(163,618,418,"住宿 +%d    ·    消费 %d"%[a.cost,a.fare],17,TEAL)
		if v.guest_room(g)>=0:
			button("visitGuest",181,641,185,41,"去别馆探望",TEAL,WHITE,17)
			button("arriveStar",378,641,181,41,"再接一位",HONEY,INK,17)
	word(636,362,630,"旅行手记",26)
	var rooms=0
	var count=0
	for j in range(4,g.layout.plots.size()):
		var p=g.layout.plots[j]
		if p[0]!=0: continue
		rooms+=Town.Map.Hotel.CAP[Town.Map.Hotel.level(p)]
		if Town.Map.Hotel.built(p): count+=p[3].guests.size()
	word(636,408,630,"已入住 %d / %d 位  ·  进别馆可升级、接团或招聘前台"%[count,rooms],17,BROWN)
	var inns=resort_list()
	if inns:
		var choice=resort_index%inns.size()
		var house=g.layout.plots[inns[choice]]
		var title=Town.Map.Hotel.TITLE[house[1]][Town.Map.Hotel.level(house)]
		button("prevResort",640,628,60,54,"‹",HONEY)
		button("openResort",714,628,464,54,"%d / %d    %s   ·   经营"%[choice+1,inns.size(),title],TEAL,WHITE,19)
		button("nextResort",1191,628,60,54,"›",HONEY)
	for j in mini(4,v.journal.size()):
		word(638,466+48*j,629,v.journal[j],17,INK,HORIZONTAL_ALIGNMENT_LEFT)

func tea_room():
	var v=neighborhood()
	draw_texture_rect(PARLOR,Rect2(0,0,1440,810),false)
	if watch_id<0: button("returnTea",32,26,153,48,"‹   回小镇")
	if not v.meet:
		rect(381,273,678,139,28,FACE,GOLD,2,7)
		word(412,344,616,"吃饱啦，伙伴们已经结伴回家了",24)
		return
	var m=v.meet
	var clerk=g.town if not m.id else g.town.branches[m.id]
	var meal=clerk.menu(m.slot)
	var time=tick-lounge_start
	var ids=m.ids
	var text=[["一人一半，给你留了草莓。","下次我来带蜂蜜！"],["窗边好暖，尝尝我的拿铁？","闻起来像烤榛子！"],["刚出锅的，慢慢吹一吹。","最喜欢这样热乎乎的面了。"]][0 if meal==0 else meal-2]
	if m.get("treat",false): text=["我发工资啦，今天我请客！","谢谢你，下回换我来。"]
	if m.gift: text=["是房东种的草莓呀！","我挑了最甜的一颗给你。"]
	var turn=int(time/3.65)%2
	for j in 2:
		var who=ids[j]
		var x=525+390*j
		var size=373 if FRIENDS.HOME[who]==0 else 414
		var u=fposmod(time+3.65*j,7.3)
		var tex=Crew.cycle(who,"sit",u/3.65)
		if u>3.65: tex=Crew.cycle(who,"taste" if meal==0 or m.gift else "sip",(u-3.65)/3.65)
		elif u<1.17: tex=Crew.perform(who,u/1.17,true)
		var foot=Vector2(x,523)
		shadow_at(foot,134.)
		paint_actor(tex,foot-Vector2(0.,size*(Crew.FEET[who]-.5)),size,j==1)
		if turn==j:
			rect(x-178,113,356,57,25,FACE,GOLD,2,6)
			word(x-174,142,348,text[j],20)
	shadow_at(Vector2(720,729),350)
	prop(0,Vector2(720,545),Vector2(793,673))
	for j in 2:
		var loc=Vector2(548+344*j,489)
		shadow_at(loc,56)
		var atlas=WARES if meal>=3 else GOODS_ATLAS
		draw_texture_rect_region(atlas,Rect2(loc-Vector2(67,111),Vector2(134,134)),Rect2(418*j+3,418*(meal%3)+3,411,411))
	if m.gift: prop(6,Vector2(720,428),Vector2.ONE*148)
	rect(419,24,602,49,21,FACE,GOLD,1,4)
	word(423,49,594,FRIENDS.NAMES[ids[0]]+"  和  "+FRIENDS.NAMES[ids[1]]+"     ·     "+clerk.title(m.slot),20)
	if watch_id>=0: return
	button("speed",1319,26,91,47,["暂停","1×","3×","8×"][g.speed],TEAL,WHITE,17)
	if not m.gift: button("giveBerry",581,720,278,57,"送一份农场草莓  × %d"%v.pantry[0],CORAL,WHITE,19)

const WIDTHS=[210,157,188,211,203,144]
func object_shape(item):
	var size=WIDTHS[item[0]]
	return Rect2(Vector2(item[1],item[2])-Vector2.ONE*size*.5,Vector2.ONE*size)

func can_place(item,skip=-1):
	var bounds=object_shape(item)
	if not Rect2(5,83,970,683).encloses(bounds): return false
	if item[0]==5:
		if item[2]>284 or item[1]>525: return false
	elif bounds.end.y<594: return false
	for j in decor_draft.size():
		if j!=skip and bounds.grow(-12).intersects(object_shape(decor_draft[j]).grow(-12)): return false
	return true

func shop_extras(t,i):
	if not t.level[i]: return
	var objects=decor_draft if panel=="店铺布置" else neighborhood().site(t,i).decor
	for item in objects:
		var pos=Vector2(item[1],item[2])
		var w=WIDTHS[item[0]]
		if item[0]!=5: shadow_at(pos+Vector2(0,w*[.25,.39,.4,.47,.30,0.][item[0]]),w*.39)
		prop(item[0],pos,Vector2.ONE*w)
	if panel=="店铺布置" and furniture_tool>=0 and drag_index<0 and pointer.x<975:
		var ok=can_place([furniture_tool,int(pointer.x),int(pointer.y)])
		prop(furniture_tool,pointer,Vector2.ONE*WIDTHS[furniture_tool],.85 if ok else .37)

func pickup_x(t,i):
	# Keep the guest clear of the main queue and choose the open side of a lamp or seat.
	var chosen=769.
	var best=-INF
	for x in [769.,694.,638.,836.,889.]:
		var score=0.
		for item in neighborhood().site(t,i).decor:
			if item[0]==5: continue
			var radius=WIDTHS[item[0]]*(.21 if item[0]==3 else .38)
			score-=maxf(0,80.+radius-absf(item[1]-x))
		if score>best:
			best=score
			chosen=x
	return chosen

func walk_in(t,i,front):
	var v=neighborhood()
	var entry=v.arrivals.get(v.key(t,i))
	if not entry: return
	var age=v.now(g)-entry.time
	if age<0 or age>=.46: return
	var who=entry.who
	while who==t.team.worker[i] or who+3==front: who=(who+4)%FRIENDS.COUNT
	var entering=age<.12
	var leaving=age>.33
	var u=minf(age/.12,1.)
	if leaving: u=clampf((.46-age)/.13,0.,1.)
	var size=227. if FRIENDS.HOME[who]==0 else 249.
	var stop=pickup_x(t,i)
	var foot=Vector2(lerpf(1144.,stop,u),676.)
	var pos=foot-Vector2(0,size*(Crew.FEET[who]-.5)+(29 if FRIENDS.HOME[who]!=0 else 0))
	var tex=Crew.resting(who,tick)
	if entering or leaving:
		var step=u if entering else 1.-u
		tex=Crew.frame(who,"move",Crew.step_index(who,step,1144.-stop,size,2.7))
		pos.x+=Crew.PIVOT_X[who]*size*(1 if entering else -1)
	elif entry.sold and age>.22: tex=Crew.perform(who,(age-.22)/.11,true)
	shadow_at(foot,size*.32)
	paint_actor(tex,pos,size,entering)
	if age>.22 and entry.sold: product(i,who%3,pos+Vector2(16,50),68)
	if entering or leaving: return
	rect(stop-129,407,258,46,21,FACE,GOLD,1.7,4)
	var label="谢谢，打包带走！" if entry.sold else "卖完啦，下次早点来。"
	if entry.origin!="": label="从"+entry.origin+"来尝鲜！"
	word(stop-128,430,256,label,17)

func decor_frame():
	draw_texture_rect(INTERIOR[store().menu(district)],Rect2(0,0,1440,810),false)
	shop_extras(store(),district)
	rect(1000,24,413,759,29,FACE,GOLD,3,11)
	word(1025,74,366,"布置  ·  "+store().title(district),22)
	for k in 6:
		var x=1027+(k%2)*185
		var y=110+floori(k/2.)*144
		rect(x,y,172,131,19,PALE[1] if furniture_tool==k else Color("f3e1c4"))
		target("prop"+str(k),x,y,172,131)
		prop(k,Vector2(x+86,y+53),Vector2.ONE*106)
		word(x,y+113,172,neighborhood().DECOR[k],17)
	word(1016,566,377,"选家具点地面，拖动可调整，右键收起",17,BROWN)
	word(1016,604,377,"挂画放在左墙  ·  已放 %d / 12"%decor_draft.size(),17,BROWN)
	button("undoObject",1028,640,170,47,"撤销",PALE[0],INK,18)
	button("discardDecor",1210,640,170,47,"取消",PALE[0],INK,18)
	button("applyDecor",1028,703,352,54,"保存布置",TEAL,WHITE)
	rect(176,23,622,48,21,FACE,GOLD,1,4)
	word(179,48,616,"中间是顾客通道，家具尽量靠两侧摆放",18)

func remember_decor(old):
	furniture_history.append(old)
	if furniture_history.size()>30: furniture_history.pop_front()

func decor_input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		panel=VILLAGE
		return
	if e is InputEventMouseMotion and drag_index>=0:
		var p=e.position+drag_at
		var item=decor_draft[drag_index]
		item[1]=roundi(p.x)
		item[2]=roundi(p.y)
		return
	if not e is InputEventMouseButton: return
	if not e.pressed:
		if drag_index>=0 and e.button_index==MOUSE_BUTTON_LEFT:
			if can_place(decor_draft[drag_index],drag_index):
				if saved_drag!=decor_draft: remember_decor(saved_drag)
			else:
				decor_draft=saved_drag
				notify("这个位置放不下")
			drag_index=-1
		return
	if drag_index>=0: return
	var p=e.position
	var id=at(p)
	if id.begins_with("prop"):
		furniture_tool=int(id.right(1))
		return
	match id:
		"applyDecor":
			neighborhood().site(store(),district).decor=decor_draft.duplicate(true)
			panel="店内"
			g.save()
			return
		"undoObject":
			if furniture_history: decor_draft=furniture_history.pop_back()
			return
		"discardDecor":
			panel=VILLAGE
			return
	for j in range(decor_draft.size()-1,-1,-1):
		if not object_shape(decor_draft[j]).has_point(p): continue
		furniture_tool=-1
		if e.button_index==MOUSE_BUTTON_RIGHT:
			remember_decor(decor_draft.duplicate(true))
			decor_draft.remove_at(j)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			saved_drag=decor_draft.duplicate(true)
			drag_index=j
			drag_at=object_shape(decor_draft[j]).get_center()-p
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:
		furniture_tool=-1
		return
	if furniture_tool<0 or p.x>=980: return
	var item=[furniture_tool,int(p.x),int(p.y)]
	if decor_draft.size()>=12 or not can_place(item):
		notify("请避开已有家具，把挂画放在左墙，其余摆到地面")
		return
	remember_decor(decor_draft.duplicate(true))
	decor_draft.append(item)
	furniture_tool=-1
