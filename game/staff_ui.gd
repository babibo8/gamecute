extends "res://game/town_ui.gd"

const FRIENDS=preload("res://game/travellers.gd")
const Payroll=preload("res://game/payroll.gd")
const Crew=preload("res://game/crew.gd")
const JOB_LABELS=["烘焙","花艺","图书"]
const INTRO=["我会把蜂蜜烤进塔皮里。","可以让我照顾窗边的小花吗？","我最会把新书归类了。","我带来了珊瑚色的丝带！","想把海底的故事读给大家听。","今天的奶油打得像雪一样。","我可以帮忙把蛋糕送出去！","夜里的书屋最安静。","我知道怎么让花苞早点开。"]
var staff_from=""
var candidate=0
var duration_choice=4
var delegate_sales=true
var report_shop=-1
var offset_days=-1
var choice_time=0.

func off_duty(z):
	return g.friends.locals(z).filter(func(i):return not i in g.town.team.worker)

func paint_actor(tex,center,size,flip=false):
	draw_texture_rect(tex,Rect2(center-Vector2.ONE*size*.5,Vector2(-size if flip else size,size)),false)

func shift_clock(i):
	var mins=ceili(g.town.team.hours[i]*60.)
	return "剩 %d:%02d"%[floori(mins/60.),mins%60]

func panel_bounds():
	if panel in ["店员","经营报表"]: return Rect2(148,66,1144,679)
	return super.panel_bounds()

func open_staff():
	if not g.town.level[district]: return
	staff_from=panel
	panel="店员"
	toast_time=0.
	duration_choice=4
	delegate_sales=true
	candidate=g.town.team.worker[district]
	if candidate<0:
		for i in 9:
			if i in g.town.team.worker: continue
			candidate=i
			if Payroll.TRADE[i]==district: break
	choice_time=tick

func act(id):
	var i=district
	var crew=g.town.team
	if id in ["staff","staffNow"]:
		open_staff()
		return
	if id=="books":
		staff_from=panel
		report_shop=-1 if panel=="账本" else i
		offset_days=-1
		panel="经营报表"
		toast_time=0.
		return
	if panel not in ["店员","经营报表"]:
		super.act(id)
		return
	match id:
		"staffBack","staffDone": panel=staff_from
		"hire":
			if panel!="店员" or candidate in crew.worker: return
			var wage=g.town.hire(i,candidate,duration_choice,g.coins,g.day,delegate_sales)
			if wage<=0:
				notify("还差 %d 金币才能预付工资"%(duration_choice*Payroll.WAGE[candidate]-g.coins))
				return
			g.coins-=wage
			g.save()
			g.chimes.ding([659,784,988])
			notify(FRIENDS.NAMES[candidate]+"上班啦    ·    工资 −%d 金币"%wage)
			if not g.speed: g.speed=1
			panel="店内"
		"shortShift": duration_choice=4
		"longShift": duration_choice=8
		"autoMode","manualMode":
			if crew.worker[i]>=0:
				crew.auto_sell[i]=id=="autoMode"
				g.save()
			else: delegate_sales=id=="autoMode"
		"totalTime": offset_days=-1
		"today": offset_days=0
		"earlier": offset_days=mini(mini(6,g.day-1),offset_days+1)
		"later": offset_days=maxi(0,offset_days-1)
		_:
			if id.begins_with("pickWorker") and crew.worker[i]<0:
				candidate=int(id.right(1))
				choice_time=tick
			if id.begins_with("reportShop"): report_shop=int(id.right(1))-1

func dialog():
	if panel not in ["店员","经营报表"]:
		super.dialog()
		return
	rect(148,66,1144,679,32,FACE,GOLD,3,16)
	button("staffBack",1215,93,48,43,"×",Color("f2d7b5"),INK,25)
	icon("coin",1035,116)
	word(1056,116,130,str(g.coins),22)
	if panel=="经营报表": results()
	else: recruitment()

func recruitment():
	var i=district
	var a=candidate
	var team=g.town.team
	var hired=team.worker[i]>=0
	var booked=team.worker.find(a)
	var auto=team.auto_sell[i] if hired else delegate_sales
	var accent=TINT[i]
	word(191,117,740,Town.SHOPS[i]+("    ·    当班店员" if hired else "    ·    招聘店员"),30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	for j in 9:
		var x=185+j%3*191
		var y=170+floori(j/3.)*177
		var job=Payroll.TRADE[j]
		var busy=j in team.worker
		var lit=j==a
		if not hired: lit=target("pickWorker"+str(j),x,y,178,164) or lit
		rect(x,y,178,164,19,PALE[job] if lit else PAPER,TINT[job] if lit else Color("f0d4ab"),2)
		if not busy and job==i: word(x+130,y+24,38,"✦",23,Color("db8b2f"))
		paint_actor(Crew.resting(j,tick),Vector2(x+88,y+54),109. if j in [3,4,5] else 101.)
		word(x,y+113,178,FRIENDS.NAMES[j],20)
		word(x,y+142,178,"值班中" if busy else "%s   ·   %d 金币 / 时"%[JOB_LABELS[job],Payroll.WAGE[j]],16,TINT[job])
	word(183,710,561,"✦  擅长本店的精灵每 45 分钟备一份货，其他店员每小时一份",16,BROWN)
	rect(773,165,482,544,24,PAPER,Color("efd9b0"),2)
	var phase=tick-choice_time
	var portrait=Crew.perform(a,phase,true) if phase<1. else Crew.resting(a,tick)
	paint_actor(portrait,Vector2(1014,251),173. if a in [3,4,5] else 157.)
	word(788,346,452,FRIENDS.NAMES[a]+"   ·   "+FRIENDS.SPECIES[a],23,accent)
	word(788,380,452,INTRO[a],18,BROWN)
	if hired:
		word(783,436,462,"正在值班    ·    "+shift_clock(i),22,accent)
	else:
		for k in 2:
			var on=duration_choice==Payroll.SHIFT[k]
			button(["shortShift","longShift"][k],799+k*222,412,208,45,"%d 小时    ·    %d 金币"%[Payroll.SHIFT[k],Payroll.WAGE[a]*Payroll.SHIFT[k]],accent if on else Color("f6e3c6"),WHITE if on else INK,18)
	for k in 2:
		var on=auto==(k==0)
		button(["autoMode","manualMode"][k],799+k*222,475,208,44,["委托经营","手动上架"][k],accent if on else Color("f6e3c6"),WHITE if on else INK,18)
	word(785,557,458,"店员自动备货、上架和收款" if auto else "店员负责备货，房东负责上架和收款",18)
	word(785,590,458,"每份材料 %d 金币，收款时扣除"%Payroll.MATERIAL[i],17,BROWN)
	if hired:
		button("staffDone",799,628,430,55,"已预付本班工资   ·   返回",accent,WHITE,19)
	elif booked>=0:
		word(785,652,458,"正在"+Town.SHOPS[booked]+"值班",20,CORAL)
	else:
		button("hire",799,628,430,55,"立即开班    ·    预付工资 %d 金币"%(Payroll.WAGE[a]*duration_choice),accent,WHITE,20)

func results():
	var team=g.town.team
	word(194,117,401,"经营报表",30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(420,117,512,"按实际收付款记账   ·   金额单位为金币",17,BROWN)
	for j in 4:
		var on=report_shop==j-1
		button("reportShop"+str(j),187+j*270,165,254,48,"全部店铺" if not j else Town.SHOPS[j-1],TEAL if on else Color("f4dfbe"),WHITE if on else INK,19)
	var total=offset_days<0
	var row=team.report(report_shop,0 if total else g.day-offset_days)
	var profit=Payroll.profit(row)
	button("totalTime",189,240,118,42,"累计",TEAL if total else Color("f4dfbe"),WHITE if total else INK,18)
	button("today",320,240,118,42,"今天",TEAL if offset_days==0 else Color("f4dfbe"),WHITE if offset_days==0 else INK,18)
	if not total:
		if offset_days<mini(g.day-1,6): button("earlier",469,240,48,42,"‹",HONEY)
		word(520,261,158,"冬 %d 日"%(g.day-offset_days),19)
		if offset_days>0: button("later",680,240,48,42,"›",HONEY)
	else: word(455,261,291,"从冬 %d 日起"%team.since if team.since else "暂无收支",18,BROWN)
	word(883,261,358,"收款商品    %d 份"%row[Payroll.UNITS],20,TEAL)
	rect(188,307,515,357,22,PAPER,Color("efd4a8"),2)
	for k in 4:
		var y=355+59*k
		word(225,y,201,["商品收入","顾客小费","材料费","店员工资"][k],21,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(419,y,246,("+" if k<2 else "−")+str(row[k]),24,TEAL if k<2 else CORAL,HORIZONTAL_ALIGNMENT_RIGHT)
	line(218,576,672,576,GOLD,2.)
	word(225,618,202,"经营利润",23,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(411,618,254,str(profit),27,TEAL if profit>=0 else CORAL,HORIZONTAL_ALIGNMENT_RIGHT)
	rect(723,307,528,357,22,Color("f4e3c7"))
	for k in 4:
		var amount=[row[0]+row[1],row[2]+row[3],row[4],profit-row[4]][k]
		var y=364+k*76
		word(757,y,280,["总营收（含小费）","经营支出","开店与扩建投入","店铺净现金流"][k],20,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(1017,y,198,str(amount),25,TEAL if k==3 and amount>=0 else INK,HORIZONTAL_ALIGNMENT_RIGHT)
	word(176,702,1088,"工资在开班时计入支出，售出未收款的商品暂不入账。可按天查看最近七天。",17,BROWN)
