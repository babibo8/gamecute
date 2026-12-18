extends "res://game/hotel_ui.gd"

const STUDIO="客房布置"
const WINE=Color("813e39")
const PAGES23=["星级评定","特色餐厅","温泉服务","客房装修"]
var club_tab=0
var studio_index=0
var suite_plan=[]
var undo_decor=[]
var grabbing=false
var drag_gap=Vector2.ZERO
var picked=-1
var return_desk=false

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	if at_resort():
		if id=="editSuite":
			begin_studio(false)
			return
		if id=="followTrail":
			room_key=-1
			inn_mode=0
			directory=false
			return
		if id in ["quickMeal","quickBath"]:
			club_tab=2 if id=="quickBath" else 1
			super.act("innDesk")
			inn_tab=5
			return
	if panel==DESK:
		if id=="goTrail":
			var p=g.layout.plots[indoor]
			var h=Inn.register(g,indoor)
			inn_hint="" if h.has("trip") else Club.travel(g,h,p[1])
			if not inn_hint:
				g.save()
				enter_room(indoor)
				room_key=-1
				g.chimes.ding([523,659,784])
			return
		if id=="innTab5": club_tab=0
		if inn_tab==5 and id.begins_with("club"):
			club_action(id)
			return
	super.act(id)

func club_action(id):
	inn_hint=""
	if id=="clubBack":
		inn_tab=0
		return
	if id.begins_with("clubPage"):
		club_tab=int(id.right(1))
		if club_tab==3: begin_studio(true)
		return
	var h=Inn.register(g,indoor)
	var k=int(id.right(1))
	if id.begins_with("clubDish"):
		h.menu=h.get("menu",0)^(1<<k)
	elif id.begins_with("clubBath"):
		if h.level<2: return
		h.bath=k
	elif id.begins_with("clubPlus") or id.begins_with("clubLess"):
		if not h.has("prices"): h.prices=Club.DEFAULT.duplicate()
		h.prices[k]=clampi(h.prices[k]+(1 if id.begins_with("clubPlus") else -1),Club.COST[k]+1,30)
	else: return
	g.chimes.ding([784])
	g.save()

func dialog():
	if panel==STUDIO: draw_studio()
	elif panel==DESK and inn_tab==5: draw_club()
	else: super.dialog()

func draw_club():
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	var bath=club_tab==2
	var bg=[FOYER,CAFE,BATHS[p[1]]][club_tab]
	draw_texture_rect(bg,Rect2(Vector2.ZERO,Layout.BASE),false)
	rect(0,0,1440,810,0,Color("31122462"))
	rect(103,53,1234,703,37,FACE,GOLD,4,14)
	button("clubBack",143,88,166,52,"‹  酒店经营",Color("f5dbaf"),INK,20)
	var stars=Club.stars(h)
	word(341,111,725,Inn.TITLE[p[1]][h.level]+"     ·     "+"★".repeat(stars)+"☆".repeat(5-stars),29,WINE)
	button("innClose",1236,86,59,52,"×",Color("f5dbaf"),INK,23)
	for j in 4:
		button("clubPage"+str(j),158+j*285,167,269,55,PAGES23[j],TEAL if j==club_tab else Color("f4dfbf"),WHITE if j==club_tab else INK,22)
	if club_tab==0:
		draw_grades(h,p[1],stars)
		return
	var prices=h.get("prices",Club.DEFAULT)
	for j in 3:
		var n=3+j if bath else j
		var x=157+j*380
		var chosen=h.get("bath",0)==j if bath else bool(h.get("menu",0)&(1<<j))
		var locked=bath and h.level<2
		rect(x,252,360,366,26,Color("f9e5c5"),TEAL if chosen and not locked else GOLD,3 if chosen else 1,4)
		special(n,Vector2(x+180,339),154.)
		word(x,439,360,(Club.BATH if bath else Club.DISH)[j],25,WINE)
		if n==3: word(x,499,360,"包含在房费内",21,TEAL)
		else:
			var cost=Club.COST[n]-int(not bath and h.staff[2]>=0)
			word(x,476,360,"材料 %d    ·    每份净收 %d"%[cost,prices[n]-cost],17,BROWN)
			if not locked:
				button("clubLess"+str(n),x+46,493,48,38,"−",FACE,INK,22)
				button("clubPlus"+str(n),x+267,493,48,38,"＋",FACE,INK,22)
			word(x+97,512,166,"%d 金币"%prices[n],21,INK)
		if locked: word(x,572,360,"三级温泉别馆解锁",20,BROWN)
		else:
			var note=("正在供应" if chosen else "选用套餐") if bath else ("已上架  ·  撤下" if chosen else "加入菜单")
			button(("clubBath" if bath else "clubDish")+str(j),x+46,548,269,48,note,TEAL if chosen else WINE,WHITE,20)
	var today=Club.totals(h,g.day)
	word(150,662,1140,"今日售出 %d 份   ·   营收 %d 金币   ·   价格调整仅影响新订单"%[today[6 if bath else 5],today[2 if bath else 1]],21,TEAL)
	word(151,708,1138,"每位旅客每次入住最多购买一次升级服务，超出预算仍可免费泡清泉。" if bath else "午餐、晚餐和次日早餐可点招牌菜。旅客按口味与预算选购，厨师在岗每份省 1 金币。",18,BROWN)

func draw_grades(h,z,stars):
	rect(156,257,390,380,30,Color("f6dfba"))
	if h.get("skin",0): draw_skin(h.skin,Rect2(225,269,255,257))
	elif h.level: draw_resort(h.level-1,z,Rect2(206,269,292,257))
	else: draw_icon(0,Rect2(216,273,270,250))
	var score=Club.score(h)
	word(159,553,382,"%d 星   ·   综合 %d 分"%[stars,score],27,WINE)
	word(162,601,375,"距离下一星还差 %d 分"%(Club.CUT[stars]-score) if stars<5 else "已获五星荣誉",19,TEAL)
	var pts=Club.rating(h)
	var titles=["住客口碑","建筑规模","房间布置","退房天数","特色订单"]
	var hints=["退房评价","扩建酒店","每室至多 10 分","每晚 3 分","每份 1 分"]
	for i in 5:
		var maximum=[35,15,20,15,15][i]
		var y=287+i*74
		word(580,y,138,titles[i],21)
		rect(731,y-8,273,16,8,Color("efdab7"))
		if pts[i]: rect(731,y-8,273.*pts[i]/maximum,16,8,TEAL if i%2==0 else Color("dc844d"))
		word(1006,y,107,"%d / %d"%[pts[i],maximum],19,TEAL)
		word(1117,y,171,hints[i],17,BROWN)
	word(151,690,1138,"每升一星可增加客源。布置房间、供应招牌菜和温泉套餐，也能改善退房评价。",20,BROWN)

func begin_studio(from_desk):
	return_desk=from_desk
	panel=STUDIO
	var p=g.layout.plots[indoor]
	var cap=Inn.CAP[Inn.level(p)]
	studio_index=0
	for i in cap:
		if Stay.number(i)==room_key: studio_index=i
	load_decor()

func load_decor():
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	suite_plan=Club.room_data(h,Stay.number(studio_index)).duplicate(true)
	picked=-1
	undo_decor.clear()
	inn_hint=""
	grabbing=false

func stash_decor():
	undo_decor.append(suite_plan.duplicate(true))
	if undo_decor.size()>32: undo_decor.pop_front()
	inn_hint=""

func close_studio():
	panel=DESK if return_desk else "屋内"
	club_tab=0
	inn_hint=""
	grabbing=false

func studio_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		close_studio()
		return
	if event is InputEventMouseMotion and grabbing:
		var point=event.position-drag_gap
		if picked<0:
			suite_plan[1]=clampi(roundi(point.x),-250,250)
			suite_plan[2]=clampi(roundi(point.y),-115,20)
		else:
			var o=suite_plan[4][picked]
			o[1]=clampi(roundi(point.x),o[3]/2,1440-o[3]/2)
			o[2]=clampi(roundi(point.y),93+o[3]/2,706-o[3]/2)
		return
	if not event is InputEventMouseButton: return
	if not event.pressed:
		grabbing=false
		return
	if event.button_index!=MOUSE_BUTTON_LEFT: return
	var id=at(event.position)
	if id!="":
		studio_action(id)
		return
	picked=-1
	for layer in [1,0]:
		for k in range(suite_plan[4].size()-1,-1,-1):
			var o=suite_plan[4][k]
			var pos=Vector2(o[1],o[2])
			if layer==o[4] and Rect2(pos-Vector2.ONE*o[3]*.5,Vector2.ONE*o[3]).has_point(event.position):
				picked=k
				drag_gap=event.position-pos
				break
		if picked>=0: break
	if picked<0: drag_gap=event.position-Vector2(suite_plan[1],suite_plan[2])
	stash_decor()
	grabbing=true

func studio_action(id):
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	var key=Stay.number(studio_index)
	if id=="decorCancel":
		close_studio()
	elif id=="decorSave":
		var cost=Club.furniture_cost(h,key,suite_plan)
		if cost>g.coins:
			inn_hint="还差 %d 金币"%(cost-g.coins)
			return
		h=Inn.register(g,indoor)
		inn_hint=Club.decorate(g,h,key,suite_plan)
		if inn_hint=="":
			if cost: Inn.ledger(h,g.day)
			g.save()
			load_decor()
			inn_hint="%d 室已保存"%key
			g.chimes.ding([659,988])
	elif id in ["decorPrev","decorNext"]:
		if suite_plan!=Club.room_data(h,key):
			inn_hint="请先保存或还原"
			return
		studio_index=posmod(studio_index+(1 if id=="decorNext" else -1),Inn.CAP[h.level])
		load_decor()
	elif id=="decorReload": load_decor()
	elif id=="decorUndo":
		if undo_decor:
			suite_plan=undo_decor.pop_back()
			picked=-1
			inn_hint=""
	else:
		stash_decor()
		if id.begins_with("placeItem"):
			if suite_plan[4].size()>=10:
				inn_hint="每间最多 10 件"
				return
			picked=suite_plan[4].size()
			suite_plan[4].append([int(id.right(1)),202+picked%5*245,485-157*int(picked>=5),204,1])
		elif id=="decorTheme": suite_plan[0]=(suite_plan[0]+1)%3
		elif id=="decorRemove" and picked>=0:
			suite_plan[4].remove_at(picked)
			picked=-1
		elif id=="decorLayer" and picked>=0:
			suite_plan[4][picked][4]=1-suite_plan[4][picked][4]
		elif id in ["decorUp","decorDown"]:
			var delta=1 if id=="decorUp" else -1
			if picked<0: suite_plan[3]=clampi(suite_plan[3]+delta*5,65,100)
			else:
				var obj=suite_plan[4][picked]
				obj[3]=clampi(obj[3]+delta*20,80,340)
				obj[1]=clampi(obj[1],obj[3]/2,1440-obj[3]/2)
				obj[2]=clampi(obj[2],93+obj[3]/2,706-obj[3]/2)

func draw_studio():
	var p=g.layout.plots[indoor]
	var h=p[3] if Inn.built(p) else Inn.fresh()
	var key=Stay.number(studio_index)
	var party=h.guests.filter(func(a):return a.room==key)
	draw_bedroom([],[],maxi(1,party.size()),party and party[0].kind==3,[3,"布置",0.],-1,suite_plan)
	if picked>=0:
		var o=suite_plan[4][picked]
		rect(o[1]-o[3]*.5,o[2]-o[3]*.5,o[3],o[3],19,Color("ffffed13"),FACE,3,4)
	rect(21,17,1398,66,24,FACE,GOLD,2,6)
	button("decorCancel",33,27,113,43,"‹  退出")
	button("decorPrev",156,27,52,43,"‹",Color("f2d8b2"))
	word(212,48,110,"%d 室"%key,23)
	button("decorNext",325,27,52,43,"›",Color("f2d8b2"))
	button("decorTheme",390,27,179,43,["随房型","草莓暖房","月光套房"][suite_plan[0]]+"  ↻",Color("f2d8b2"),INK,18)
	button("decorUndo",581,27,94,43,"撤销")
	button("decorReload",679,27,94,43,"还原")
	word(782,49,365,inn_hint if inn_hint else "拖动摆件或床组  ·  余额 %d"%g.coins,18,TEAL)
	button("decorSave",1155,25,248,46,"保存   ·   %d 金币"%Club.furniture_cost(h,key,suite_plan),TEAL,WHITE,20)
	rect(15,709,1410,95,22,FACE,GOLD,2,5)
	for k in 9:
		var x=30+104*k
		if target("placeItem"+str(k),x,715,100,86): rect(x,715,100,82,15,Color("f6d49e"))
		decoration(k,Vector2(x+50,745),53)
		word(x,783,100,Club.DECOR[k],15)
	word(978,733,428,("床组   ·   %d%%"%suite_plan[3]) if picked<0 else Club.DECOR[suite_plan[4][picked][0]]+"   ·   点空白处选床",17)
	button("decorDown",1001,750,55,40,"−",Color("f1d4ad"))
	button("decorUp",1063,750,55,40,"＋",Color("f1d4ad"))
	if picked>=0:
		button("decorLayer",1125,750,145,40,"移到床后" if suite_plan[4][picked][4] else "移到床前",TEAL,WHITE,17)
		button("decorRemove",1278,750,111,40,"移除",WINE,WHITE,18)
