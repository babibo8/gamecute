extends "res://game/railway_ui.gd"

const Transit=preload("res://game/rail_service.gd")
const TERMINAL="铁路局"
const RAIL_ZONES=["雪松森林","珊瑚海","云上花园"]
const WOOD=Color("86452c")
var rail_index=0
var rail_from=""
var rail_log=false
var rail_page=0
var line_message=""
var line_until=0.
var line_confirm=false

func bar():
	super.bar()
	if (not compact or shortcuts) and g.trains.unlocked(g) and not g.building and watch_id<0:
		button("lineOpen",26,295 if compact else 235,174,48,"鲸歌铁路局  ›",TEAL,WHITE,18)

func dialog():
	super.dialog()
	if panel=="世界地图" and g.trains.unlocked(g) and not editing and overlay=="" and watch_id<0 and tool<0:
		button("lineOpen",25,93,157,46,"鲸歌铁路局",SEA,FACE,18)

func render_item(kind,p,chosen=false,valid=true,index=-1):
	super.render_item(kind,p,chosen,valid,index)
	if not g.trains.built or editing or kind!=Layout.LIFT or index<0 or index!=g.layout.station(g.layout.zone): return
	var name=["雪松站","珍珠站","云顶站"][g.layout.zone]
	rect(p.x-58,p.y-40,116,34,14,SEA,PAPER_GOLD,2,4)
	word(p.x-58,p.y-23,116,name,16,FACE)
	draw_texture_rect(ENGINE,Rect2(p.x-70,p.y-9,136,58),false)
	for trip in g.trains.trips:
		if not trip or not trip.arrived or trip.to!=g.layout.zone or g.hour*60.-trip.start>=120: continue
		for j in trip.riders.size():
			var who=trip.riders[j]
			var pose=Crew.patrol(who,tick+who,64.)
			var foot=p+Vector2(62*(j-(trip.riders.size()-1)*.5)+pose[1]*.35,64+j%2*13)
			dot(foot.x,foot.y,10.,Color(INK,.15))
			paint_actor(pose[0],foot+Vector2(pose[3],.5-Crew.FEET[who])*64.,64.,pose[2])

func rail_watch(route):
	rail_index=route
	rail_log=false
	line_confirm=false
	line_until=0.
	panel=TERMINAL
	buttons.clear()

func draw_ending(r):
	super.draw_ending(r)
	if not confirm_trip and not g.trains.built: button("lineOpen",965,25,138,49,"开通铁路",TEAL,WHITE,18)

func line_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: act("lineBack")
		elif e.keycode==KEY_SPACE: act("lineSpeed")
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT: act("lineBack")
		elif e.button_index==MOUSE_BUTTON_LEFT:
			var id=at(e.position)
			if id and not e.double_click: act(id)

func line_notice(msg):
	line_message=msg
	line_until=tick+4.

func act(id):
	var netw=g.trains
	if id=="lineOpen" and netw.unlocked(g):
		rail_from=panel
		if panel==RAIL_VIEW: scenery.leave()
		if panel=="世界地图": end_chat(3.6)
		panel=TERMINAL
		line_confirm=false
		rail_log=false
		rail_page=0
		line_until=0.
		buttons.clear()
		return
	if panel!=TERMINAL or watch_id>=0:
		super.act(id)
		return
	var idx=rail_index
	var l=netw.lines[idx]
	if line_confirm and id not in ["lineBack","lineBuildYes"]: return
	match id:
		"lineBack":
			if line_confirm: line_confirm=false
			elif rail_log: rail_log=false
			elif rail_from==RAIL_VIEW: rail_open()
			else: panel=rail_from
		"lineSpeed": g.speed=(g.speed+1)%4
		"lineMaps":
			open_world()
			var trip=netw.trips[idx]
			region(trip.to if trip and trip.arrived and g.hour*60.-trip.start<120 else netw.ends(idx)[0])
			var stop=g.layout.station(g.layout.zone)
			if stop>=0: center_plot(stop)
		"lineLog":
			rail_log=not rail_log
			rail_page=0
		"lineOlder": rail_page+=1
		"lineNewer": rail_page=maxi(0,rail_page-1)
		"line0","line1","line2":
			rail_index=int(id.right(1))
			line_until=0.
			rail_page=0
		"lineBuild": line_confirm=true
		"lineBuildYes":
			line_confirm=false
			line_notice(netw.construct(g,idx))
		"lineInstall":
			if netw.install(g):
				g.save()
				line_notice("三座换乘站已恢复")
			else: line_notice("空地不足，请先在地图上布置电梯站")
		"lineExtra": line_notice(netw.depart(g,idx,true))
		"lineFare","lineFrequency","lineCargo","lineReverse":
			if not netw.enabled(g) or not l.level: return
			match id:
				"lineFare": l.fare=(l.fare+1)%4
				"lineFrequency": l.frequency=(l.frequency+1)%4
				"lineCargo":
					l.freight=not l.freight
					line_notice("下趟列车优先调货，余货不足时从产地采购。" if l.freight else "已停止接新货单，在途货物仍会送达。")
				"lineReverse":
					if netw.trips[idx]: line_notice("列车返站后才能对调始发站")
					else: l.reverse=not l.reverse
			g.save()
	buttons.clear()
	queue_redraw()

func _draw():
	if panel!=TERMINAL:
		super._draw()
		return
	buttons.clear()
	var service=g.trains
	var i=rail_index
	var route=service.ends(i)
	var l=service.lines[i]
	var trip=service.trips[i]
	var minutes=floori(g.hour*60.)
	var age=minutes-trip.start if trip else -1
	line_landscape(route,trip,age)
	button("lineBack",29,24,145,49,"‹  返回",FACE,INK,20)
	button("lineMaps",188,24,146,49,"查看车站",SEA,FACE,18)
	rect(445,17,553,67,29,SEA,GOLD,2,8)
	word(452,49,540,"鲸歌铁路    ·    "+RAIL_ZONES[route[0]]+"   ⇄   "+RAIL_ZONES[route[1]],24,FACE)
	rect(1019,24,148,49,22,FACE,GOLD,2)
	icon("coin",1043,49)
	word(1063,48,96,str(g.coins),19)
	button("lineSpeed",1180,24,231,49,"%d 日   %02d:%02d    %s"%[g.day,minutes/60,minutes%60,["暂停","1×","3×","8×"][g.speed]],TEAL,WHITE,19)
	rect(0,417,1440,403,0,SEA)
	for j in 3:
		var title=Transit.NAMES[j]+("   Lv.%d"%service.lines[j].level if service.lines[j].level else "   待建")
		button("line"+str(j),38+j*204,432,190,46,title,PAPER_GOLD if i==j else TEAL,INK if i==j else WHITE,18)
	var text="待发车" if l.level else "还未开通"
	if trip: text=["开往"+RAIL_ZONES[trip.to],"到站游览","返回"+RAIL_ZONES[trip.origin]][clampi(age/60,0,2)]+"   ·   "+FRIENDS.NAMES[trip.driver]+"值乘"
	elif l.level: text="今日班次    "+["停运","09:00","09:00 · 14:00","09:00 · 14:00 · 19:00"][l.frequency]
	if tick<line_until:
		word(667,455,545,line_message,17,PAPER_GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	else: word(667,455,545,text,20,FACE,HORIZONTAL_ALIGNMENT_LEFT)
	button("lineLog",1222,432,173,46,"回到调度" if rail_log else "运营记录",FACE,INK,18)
	rect(35,497,1370,282,26,FACE,GOLD,2,8)
	if rail_log: line_history(service)
	elif not service.enabled(g):
		word(122,610,1196,"重玩主线期间暂停新班次，完成第二卷即可恢复营业。",23)
		word(122,666,1196,"已上车的乘客会照常抵达并返程。",19,BROWN)
	elif not l.level: build_line(service,i)
	else: dispatch_board(service,l,trip,route,i)
	if watch_id>=0:
		buttons.clear()
		button("stopWatch",29,24,145,49,"结束跟拍",PAPER_GOLD,INK,20)
		button("changeWatch",188,24,146,49,"下一位",SEA,FACE,18)
		button("watchSpeed",1180,24,231,49,"跟拍 "+FRIENDS.NAMES[watch_id]+"   "+["暂停","1×","3×","8×"][g.speed],TEAL,WHITE,18)
	if line_confirm:
		buttons.clear()
		draw_rect(Rect2(0,0,1440,810),Color("06233c99"))
		rect(340,213,760,385,34,FACE,GOLD,3,12)
		word(365,277,710,("扩建" if l.level else "开通")+Transit.NAMES[i],29,TEAL)
		word(366,346,708,"费用 %d 金币    ·    %d 个客座    ·    货舱 %d 件"%[service.cost(i),2*l.level+2,2*l.level+2],22)
		word(367,403,706,"新线路每天 9 点、14 点自动运营，货运默认关闭。" if not l.level else "本次升级从下一班起生效。",19,BROWN)
		word(367,443,706,"开通后替代主线每日手动发车，按实际客流结算。" if not service.built else "车站与星铃电梯共用，位置可在世界地图调整。",18,BROWN)
		button("lineBack",480,490,209,58,"再想想",HONEY,INK)
		button("lineBuildYes",752,490,209,58,"确认建设",TEAL,WHITE)

func line_landscape(route,trip,age):
	var at_station=age<0 or age in range(60,120)
	var zone=route[0]
	var img=LAND[zone]
	var elapsed=g.hour*60.-trip.start if trip else 0.
	var travel=smoothstep(7.,60.,elapsed)-smoothstep(120.,173.,elapsed)
	var w=1640.
	var h=w*img.get_height()/img.get_width()
	draw_texture_rect(img,Rect2(-200.*travel,-h*.26,w,h),false)
	if travel>0.:
		var other=LAND[route[1]]
		draw_texture_rect(other,Rect2(-200.*travel,-h*.26,w,h),false,Color(1.,1.,1.,smoothstep(.33,.68,travel)))
	draw_rect(Rect2(0,0,1440,418),Color("0c354323"))
	for n in 39:
		var x=fposmod(n*105.-travel*2460.,1480.)-15.
		line(x,331,x-24,381,WOOD,14.)
		line(x,331,x-24,381,GOLD,3.)
	for y in [337,364]:
		line(0,y,1440,y,INK,13.)
		line(0,y-3,1440,y-3,PAPER_GOLD,4.)
	for n in 5:
		rect(0,371+10*n,1440,10,0,WOOD.lightened(.045*n),INK,1)
	var u=smoothstep(0.,1.,travel)
	var x=334.+80.*u
	var returning=age>=120
	var bob=0. if at_station or g.speed==0 else sin(tick*11.)*1.6
	draw_texture_rect(ENGINE,Rect2(x,87+bob,-640 if returning else 640,273),false)
	for j in 15:
		var phase=fposmod(tick*.35+j/15.,1.)
		var px=x+(104. if returning else 536.)+(1. if returning else -1.)*phase*67.+sin(j+tick)*11.
		dot(px,150.-phase*137.,6.+14.*phase,Color(WHITE,.38*(1.-phase)))
	if trip:
		var ids=trip.riders
		var size=176. if ids.size()>4 else 216.
		for j in ids.size():
			var who=ids[j]
			var foot=Vector2(727.+(j-(ids.size()-1)*.5)*size*.84,406)
			var walk=Crew.patrol(who,tick+j,size)
			if age<8 or age>=172:
				foot.x+=walk[1]
				shadow_at(foot,size*.24)
				paint_actor(walk[0],foot+Vector2(walk[3],.5-Crew.FEET[who])*size,size,walk[2])
			elif age>=60 and age<120:
				shadow_at(foot,size*.25)
				var clip="taste" if "点了" in trip.visits[j] else ["sip","book","cheer"][who%3]
				var tex=Crew.cycle(who,clip,tick*.29+j*.23)
				paint_actor(tex,foot+Vector2(0,.5-Crew.FEET[who])*size,size)
			else:
				var col=j%3
				var row=j/3
				var px=x+(555.-col*76. if returning else 85.+col*76.)
				var py=212. if ids.size()<=3 else 185.+row*53.
				paint_actor(Crew.resting(who,tick),Vector2(px,py),99. if ids.size()<=3 else 77.)
		var driver=trip.driver
		paint_actor(Crew.resting(driver,tick),Vector2(x+(306 if returning else 334),201),115.)
		if age<60 or age>=120:
			var tx=183 if returning else 1236
			rect(tx-116,170,232,105,24,SEA,GOLD,2,5)
			word(tx-108,202,216,("返程" if returning else "去程")+"   ·   "+["雪松站","珍珠站","云顶站"][route[0] if returning else route[1]],19,FACE)
			line(tx-88,240,tx+88,240,TEAL,6.)
			var pos=tx-88+176*(1.-travel if returning else travel)
			line(tx-88,240,pos,240,PAPER_GOLD,6.)
			dot(pos,240,9.,PAPER_GOLD)
		if trip.cargo and not trip.arrived:
			for j in mini(4,trip.cargo[3]): draw_salvage(3,Vector2(1110+j*65,369),.84)
	else:
		for j in 2:
			var who=FRIENDS.GROUPS[zone][j]
			var size=230.
			var p=Vector2(237+965*j,405)
			shadow_at(p,65.)
			paint_actor(Crew.cycle(who,"checkin" if j==0 else "lantern",tick*.28),p+Vector2(0,.5-Crew.FEET[who])*size,size)
	for side in [-1,1]:
		var x0=720+side*658
		line(x0,0,x0,135,INK,5.)
		for j in 5: dot(x0,161,25.+7.*j,Color(PAPER_GOLD,.10))
		rect(x0-18,127,36,62,16,GOLD,INK,3)
		dot(x0,159,14,WHITE)

func build_line(service,i):
	word(85,548,815,Transit.NAMES[i]+"   ·   "+("首条线路免费" if not service.built else "建设费 120 金币"),26,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	word(85,609,865,"三地共用星铃电梯站。没有车站时，开通线路会自动寻找空地。",20,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(85,652,865,"精灵自付往返票，下车后会游览、用餐或购物。每趟支付 5 金币工资。",20,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(85,707,865,"旅程约 3 小时。时间暂停时，点右上角时钟恢复运行。",19,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("lineBuild",1018,594,303,73,"开通"+Transit.NAMES[i],TEAL,WHITE,22)

func dispatch_board(service,l,trip,route,i):
	var left=HORIZONTAL_ALIGNMENT_LEFT
	var cap=2*l.level
	line(703,522,703,755,GOLD,2.)
	word(69,535,613,"往返调度    ·    "+RAIL_ZONES[route[0]]+"出发    ·    %d 座"%cap,21,TEAL,left)
	button("lineReverse",67,567,181,48,"对调起点",HONEY,INK,18)
	button("lineFare",259,567,189,48,"票价   %d 金币"%Transit.FARES[l.fare],HONEY,INK,18)
	button("lineFrequency",459,567,211,48,"自动   %d 班 / 日"%l.frequency,HONEY,INK,18)
	button("lineCargo",67,630,181,49,"货运   "+("开" if l.freight else "关"),TEAL if l.freight else HONEY,WHITE if l.freight else INK,18)
	if l.level<3: button("lineBuild",259,630,189,49,"扩建   −%d"%service.cost(i),HONEY,INK,18)
	else: word(259,654,189,"车厢已满级",18,BROWN)
	if not service.installed(g): button("lineInstall",459,630,211,49,"恢复换乘站",CORAL,WHITE,18)
	elif trip: word(459,654,211,"行程中",18,BROWN)
	elif l.extra==g.day: word(459,654,211,"今日已加开",18,BROWN)
	else: button("lineExtra",459,630,211,49,"加开一班",TEAL,WHITE,19)
	var hint="每天可加开 1 班，发车时间 06:00 至 21:00。"
	if l.freight:
		var order=trip.cargo if trip else service.waybill(g,i)
		hint="目的地暂无合适的缺货店铺"
		if order: hint="货单    "+g.town.GOODS[order[0]]+" × %d   ·   "%order[3]+("店间调拨" if order[1]>=0 else "产地采购")
	word(68,715,620,hint,17,INK,left)
	word(68,749,622,"货运补到 6 件，优先调拨。采购按原料价的 75% 结算。",16,BROWN,left)
	word(737,536,610,"累计   %d 趟    ·    %d 人次    ·    配送 %d 件"%[l.runs,l.riders,l.goods],22,TEAL,left)
	word(737,586,627,"车票 +%d    工资 −%d    运营净收 %d    进货 −%d"%[l.income,l.wages,l.income-l.wages,l.materials],18,INK,left)
	if trip:
		var names=[]
		for who in trip.riders: names.append(FRIENDS.NAMES[who])
		word(737,644,620,"旅客    "+("、".join(names) if names else "货运专列"),18,INK,left)
		var m=trip.start+180
		word(737,691,630,"预计 %02d:%02d 返站    ·    %s"%[m/60,m%60,trip.visits[int(tick/3.)%trip.visits.size()] if trip.visits else "到站后安排自由活动"],17,BROWN,left)
	else:
		var pool=service.candidates(g,i)
		word(737,650,613,"当前候车   %d 人     ·     "%pool[1].size()+("有空闲列车员" if pool[0]>=0 else "没有空闲列车员"),19,INK,left)
		word(737,694,626,"钱包不足时可开免费班车。每位精灵每天最多买一张往返票。",17,BROWN,left)
	if g.journey.plans[i] or g.journey.rides[i]:
		word(737,742,340,"两位伙伴结伴出游",17,TEAL,left)
	else: word(737,742,629,"车票按实收结算，购物、餐饮与进货计入对应店铺。",16,BROWN,left)

func line_history(service):
	var rows=service.history.filter(func(row):return row[2]==rail_index)
	var pages=maxi(1,ceili(rows.size()/5.))
	rail_page=clampi(rail_page,0,pages-1)
	if not rows: word(121,640,811,"这里将记录旅客、车费、工资和货单。",21,BROWN)
	for j in 5:
		var n=rail_page*5+j
		if n>=rows.size(): break
		var item=rows[n]
		word(71,543+j*48,265,"第 %d 天    %02d:%02d"%[item[0],item[1]/60,item[1]%60],18,TEAL)
		word(347,543+j*48,684,item[3],19,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("lineNewer",1116,544,207,51,"上一页",HONEY,INK)
	word(1116,640,207,"%d / %d"%[rail_page+1,pages],19,TEAL)
	button("lineOlder",1116,686,207,51,"下一页",HONEY,INK)
