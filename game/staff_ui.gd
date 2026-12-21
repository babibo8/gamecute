extends "res://game/town_ui.gd"

const FRIENDS=preload("res://game/travellers.gd")
const Payroll=preload("res://game/payroll.gd")
const Crew=preload("res://game/crew.gd")
const JOB_LABELS=["烘焙","花艺","图书"]
const INTRO=["我会把蜂蜜烤进塔皮里。","可以让我照顾窗边的小花吗？","我最会把新书归类了。","我带来了珊瑚色的丝带！","想把海底的故事读给大家听。","今天的奶油打得像雪一样。","我可以帮忙把蛋糕送出去！","夜里的书屋最安静。","我知道怎么让花苞早点开。",
	"我揉面时会慢慢把气泡压出来。","先插枝叶，再放上最亮的花。","我调的奶泡像小鱼游过水面。","书架上的航海故事就交给我吧。","我来烤第一炉面包！","我来给每把椅子磨圆边角。"]
var cheer_until=0.
var staff_from=""
var candidate=0
var duration_choice=4
var delegate_sales=true
var report_shop=-1
var offset_days=-1
var choice_time=0.
var overview_from=""
var overview_page=0
var flow_page=0
var local_book=false
var profile_id=0
var tracker=-1
const OFFICE=["职业手帐","店员","经营报表","门店总览","精灵钱包"]

func find_outlet(kind,id):
	if not id: return kind+1
	for j in range(4,g.layout.plots.size()):
		var plot=g.layout.plots[j]
		if plot[0] in [kind+1,kind+27] and plot[3]==id: return j
	return -1

func off_duty(z):
	return g.friends.locals(z).filter(func(i):return not g.community.attending(g,i) and not g.town.money.busy(i) and not g.commute.trips.has(i) and not g.town.money.village.trip_member(i))

func paint_actor(tex,center,size,flip=false):
	draw_texture_rect(tex,Rect2(center-Vector2.ONE*size*.5,Vector2(-size if flip else size,size)),false)

func shift_clock(i):
	var mins=ceili(store().team.hours[i]*60.)
	return "剩 %d:%02d"%[floori(mins/60.),mins%60]

func panel_bounds():
	if panel in OFFICE: return Rect2(148,66,1144,679)
	return super.panel_bounds()

func open_staff():
	if not store().level[district]: return
	staff_from=panel
	panel="店员"
	toast_time=0.
	duration_choice=4
	delegate_sales=true
	candidate=store().team.worker[district]
	if candidate<0:
		candidate=0
		for i in FRIENDS.COUNT:
			if g.town.money.busy(i): continue
			candidate=i
			if g.town.money.application(g,i)==active_shop(district): break
	choice_time=tick

func act(id):
	var i=district
	var crew=store().team
	if panel=="精灵钱包" and id.begins_with("profile"):
		profile_id=int(id.trim_prefix("profile"))
		panel="职业手帐"
		return
	if panel=="职业手帐":
		if id in ["staffBack","wallets"]:
			panel="精灵钱包"
			return
		if id=="careerVisit":
			var bank=g.town.money
			var job=bank.workplace(profile_id)
			if not job and g.commute.trips.has(profile_id):
				g.ui.open_world()
				tracker=profile_id
				return
			shop_plot=find_outlet(job[0],job[1]) if job else bank.application(g,profile_id)
			if shop_plot<0: return
			district=Town.Map.STORES.find(g.layout.plots[shop_plot][0])%3
			panel="店内"
			cheer_until=0.
			if not job:
				open_staff()
				candidate=profile_id
			return
	if id in ["outlets","wallets"]:
		if panel not in ["门店总览","精灵钱包"]:
			overview_from=panel
			overview_page=0
		flow_page=0
		panel="门店总览" if id=="outlets" else "精灵钱包"
		toast_time=0.
		return
	if panel in ["门店总览","精灵钱包"]:
		if id=="staffBack": panel=overview_from
		elif id=="prevOutlet": overview_page=maxi(0,overview_page-1)
		elif id=="nextOutlet": overview_page+=1
		elif id=="flowPage": flow_page=1-flow_page
		elif id.begins_with("enterStore"):
			shop_plot=int(id.trim_prefix("enterStore"))
			district=Town.Map.STORES.find(g.layout.plots[shop_plot][0])%3
			panel="店内"
			cheer_until=0.
		return
	if id in ["staff","staffNow"]:
		open_staff()
		return
	if id=="books":
		staff_from=panel
		local_book=panel!="账本"
		report_shop=-1 if panel=="账本" else i
		offset_days=-1
		panel="经营报表"
		toast_time=0.
		return
	if panel not in OFFICE:
		super.act(id)
		return
	match id:
		"staffBack","staffDone": panel=staff_from
		"hire":
			if panel!="店员" or g.town.money.busy(candidate): return
			if g.town.money.village.unavailable(candidate,g.day):
				notify("今天正在休假或赴约")
				return
			var wage=store().hire(i,candidate,duration_choice,g.coins,g.day,delegate_sales)
			if wage<=0:
				notify("还差 %d 金币才能预付工资"%(duration_choice*store().rate(i,candidate)-g.coins))
				return
			g.coins-=wage
			g.save()
			g.chimes.ding([659,784,988])
			notify(FRIENDS.NAMES[candidate]+"上班啦    ·    工资 −%d 金币"%wage)
			if not g.speed: g.speed=1
			panel="店内"
		"dailyShift":
			var t=store()
			t.daily[i]=not t.daily[i]
			g.save()
			notify("每天 %d 点按排班开工"%g.town.money.village.SHIFT[g.town.money.village.site(t,i).shift] if t.daily[i] else "已停止自动招聘，当前班次不受影响")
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
				candidate=int(id.trim_prefix("pickWorker"))
				choice_time=tick
			if id.begins_with("reportShop"):
				local_book=false
				report_shop=int(id.right(1))-1
			if id=="localBook": local_book=true

func dialog():
	if panel not in OFFICE:
		super.dialog()
		return
	rect(148,66,1144,679,32,FACE,GOLD,3,16)
	button("staffBack",1215,93,48,43,"×",Color("f2d7b5"),INK,25)
	icon("coin",1035,116)
	word(1056,116,130,str(g.coins),22)
	if panel=="职业手帐": career_card()
	elif panel=="经营报表": results()
	elif panel=="门店总览": store_overview()
	elif panel=="精灵钱包": wallets()
	else: recruitment()

func recruitment():
	var i=district
	var a=candidate
	var team=store().team
	var hired=team.worker[i]>=0
	var booked=g.town.money.workplace(a)
	var auto=team.auto_sell[i] if hired else delegate_sales
	var accent=TINT[i]
	word(191,117,740,store().title(i)+("    ·    当班店员" if hired else "    ·    招聘店员"),30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	for j in FRIENDS.COUNT:
		var x=185+j%3*191
		var y=166+floori(j/3.)*105
		var job=Payroll.TRADE[j]
		var busy=g.town.money.chapters.retired[j] or g.town.money.busy(j) or g.town.money.village.unavailable(j,g.day)
		var lit=j==a
		if not hired: lit=target("pickWorker"+str(j),x,y,180,96) or lit
		rect(x,y,180,96,17,PALE[job] if lit else PAPER,TINT[job] if lit else Color("f0d4ab"),2)
		paint_actor(Crew.resting(j,tick),Vector2(x+44,y+48),90. if FRIENDS.HOME[j]==1 else 82.)
		word(x+80,y+23,98,FRIENDS.NAMES[j],18)
		var reason="已退休" if g.town.money.chapters.retired[j] else "旅行中" if j in g.town.money.village.touring else "赴约中" if g.town.money.village.trip_member(j) else ("值班中" if g.town.money.busy(j) else "休假中")
		word(x+80,y+48,98,reason if busy else ("✦ " if job==i else "")+JOB_LABELS[job],16,TINT[job])
		word(x+80,y+73,98,"%d 金币 / 时"%store().rate(i,j),15,BROWN)
	word(183,710,561,"✦  擅长本店的精灵备货更快，职业升级还会进一步提速",16,BROWN)
	rect(773,165,482,544,24,PAPER,Color("efd9b0"),2)
	var phase=tick-choice_time
	var portrait=Crew.perform(a,phase,true) if phase<1. else Crew.resting(a,tick)
	paint_actor(portrait,Vector2(1014,251),173. if FRIENDS.HOME[a]==1 else 157.)
	word(788,346,452,FRIENDS.NAMES[a]+"   ·   "+FRIENDS.SPECIES[a],23,accent)
	var specialty=store().menu(i)
	var grade=g.town.money.grade(a,specialty)
	var applied=g.town.money.application(g,a)==active_shop(i)
	var role=g.town.money.VOCATIONS[specialty]
	word(788,380,452,("主动应聘  ·  " if applied else "")+role+" Lv.%d   ·   时薪 %d 金币"%[grade+1,store().rate(i,a)],18,BROWN)
	if hired:
		word(783,436,462,"正在值班    ·    "+shift_clock(i),22,accent)
	else:
		for k in 2:
			var on=duration_choice==Payroll.SHIFT[k]
			button(["shortShift","longShift"][k],799+k*222,412,208,45,"%d 小时    ·    %d 金币"%[Payroll.SHIFT[k],store().rate(i,a)*Payroll.SHIFT[k]],accent if on else Color("f6e3c6"),WHITE if on else INK,18)
	for k in 2:
		var on=auto==(k==0)
		button(["autoMode","manualMode"][k],799+k*222,475,208,44,["委托经营","手动上架"][k],accent if on else Color("f6e3c6"),WHITE if on else INK,18)
	var daily=store().daily[i]
	var shift_id=g.town.money.village.site(store(),i).shift
	button("dailyShift",799,535,180,43,["每日早班  ","每日晚班  "][shift_id]+("开" if daily else "关"),TEAL if daily else Color("f6e3c6"),WHITE if daily else INK,17)
	word(982,557,264,"%d 点开工  ·  56~120 金币"%g.town.money.village.SHIFT[shift_id],16,BROWN)
	word(785,600,458,"钱包 %d 金币   ·   "%g.town.money.balance(a)+("店员自动上架和收款" if auto else "由房东上架和收款"),16,BROWN)
	if hired:
		button("staffDone",799,628,430,55,"已预付本班工资   ·   返回",accent,WHITE,19)
	elif g.town.money.chapters.retired[a]:
		word(785,652,458,"已退休 · 可在精灵人生中复工",18,BROWN)
	elif booked:
		word(785,652,458,"正在"+work_title(booked)+"值班",20,CORAL)
	else:
		button("hire",799,628,430,55,"立即开班    ·    预付工资 %d 金币"%(store().rate(i,a)*duration_choice),accent,WHITE,20)

func results():
	var team=store().team
	word(194,117,401,"经营报表",30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(420,117,512,"按实际收付款记账   ·   金额单位为金币",17,BROWN)
	for j in 7:
		var on=not local_book and report_shop==j-1
		button("reportShop"+str(j),187+j*134,165,127,48,"全部店铺" if not j else Town.SHOPS[j-1],TEAL if on else Color("f4dfbe"),WHITE if on else INK,17)
	if staff_from!="账本":
		button("localBook",1126,165,125,48,"仅本店",TEAL if local_book else Color("f4dfbe"),WHITE if local_book else INK,19)
	var total=offset_days<0
	var date=0 if total else g.day-offset_days
	var row=team.report(district,date) if local_book else g.town.report_all(report_shop,date)
	var profit=Payroll.profit(row)
	button("totalTime",189,240,118,42,"累计",TEAL if total else Color("f4dfbe"),WHITE if total else INK,18)
	button("today",320,240,118,42,"今天",TEAL if offset_days==0 else Color("f4dfbe"),WHITE if offset_days==0 else INK,18)
	if not total:
		if offset_days<mini(g.day-1,6): button("earlier",469,240,48,42,"‹",HONEY)
		word(520,261,158,Climate.Village.date(g.day-offset_days),19)
		if offset_days>0: button("later",680,240,48,42,"›",HONEY)
	else: word(455,261,360,store().title(district) if local_book else "所有门店合并统计",18,BROWN)
	word(883,261,358,"收款商品    %d 份"%row[Payroll.UNITS],20,TEAL)
	rect(188,307,515,357,22,PAPER,Color("efd4a8"),2)
	for k in 4:
		var y=355+59*k
		word(225,y,201,["商品收入","顾客小费","进货与材料","店员工资"][k],21,INK,HORIZONTAL_ALIGNMENT_LEFT)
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
	var note="工资与进货当场记账，店员自制商品在收款时扣材料费。支持查看最近七天。"
	if local_book and total:
		note="商品收入含精灵钱包消费 %d 份，共 %d 金币。进货时已付材料费的商品，售出后不再扣费。"%[store().local_units[district],store().local_sales[district]]
	word(176,702,1088,note,17,BROWN)

func store_overview():
	var shops=[]
	for j in g.layout.plots.size():
		if g.layout.plots[j][0] in Town.Map.STORES: shops.append(j)
	word(192,117,350,"门店总览",30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(363,117,365,"%d 家门店    ·    今天的经营情况"%shops.size(),18,BROWN)
	button("wallets",790,94,186,44,"精灵钱包",TEAL,WHITE,19)
	for k in 4: word([194,514,713,862][k],178,[304,184,112,176][k],["门店与领地","当班店员","库存","营收 / 利润"][k],17,BROWN)
	for j in 5:
		var n=j+5*overview_page
		if n>=shops.size(): break
		var index=shops[n]
		var plot=g.layout.plots[index]
		var menu=Town.Map.STORES.find(plot[0])
		var i=menu%3
		var t=g.town.outlet(plot)
		var open=t and t.level[i]>0
		var worker=t.team.worker[i] if open else -1
		var y=204+j*89
		rect(184,y,1070,80,18,PAPER,Color("efd4a8"),1.5)
		rect(193,y+7,94,66,12,PALE[i])
		word(193,y+40,94,("%d号店"%plot[3] if index>=4 else "总店"),18,TINT[i])
		word(309,y+26,211,Town.SHOPS[menu],21,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(309,y+55,211,g.layout.REGIONS[plot[1]]+("   ·   %d 级"%t.level[i] if open else "   ·   筹备中"),16,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		if worker>=0:
			paint_actor(Crew.resting(worker,tick),Vector2(550,y+38),71.)
			word(588,y+39,110,FRIENDS.NAMES[worker],18)
		else: word(514,y+40,184,("已约早班" if t.daily[i] else "等待排班") if open else "—",18,BROWN)
		word(713,y+40,112,"%d / 12"%t.stock[i] if open else "—",18)
		var row=t.team.report(i,g.day) if open else Payroll.EMPTY
		var profit=Payroll.profit(row)
		word(852,y+40,190,"%d  /  %d"%[row[0]+row[1],profit],19,CORAL if profit<0 else TEAL)
		var ready=open and t.batch[i]>0 and not t.remaining[i]
		button("enterStore"+str(index),1076,y+17,155,46,"去收款" if ready else ("管理" if open else "去开店"),TINT[i],WHITE,18)
	word(189,689,650,"从世界地图新建分店，每家店独立排班、进货和收款。",17,BROWN)
	if overview_page: button("prevOutlet",914,667,69,44,"‹",HONEY)
	word(989,690,170,"%d / %d"%[overview_page+1,ceili(shops.size()/5.)],18)
	if (overview_page+1)*5<shops.size(): button("nextOutlet",1164,667,69,44,"›",HONEY)

func wallets():
	var bank=g.town.money
	word(192,117,360,"精灵钱包",30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(385,117,370,"开班领工资   ·   下班去逛店",18,BROWN)
	button("outlets",790,94,186,44,"门店总览",TEAL,WHITE,19)
	for who in FRIENDS.COUNT:
		var x=182+202*(who%3)
		var y=162+floori(who/3.)*99
		var job=Payroll.TRADE[who]
		var hot=target("profile"+str(who),x,y,191,92)
		rect(x,y,191,92,18,PALE[job] if hot else PAPER,TINT[job] if hot else Color("efd4a8"),2)
		paint_actor(Crew.resting(who,tick),Vector2(x+41,y+44),78.)
		word(x+77,y+23,112,FRIENDS.NAMES[who],18)
		word(x+76,y+48,112,"%d 金币"%bank.balance(who),17,TINT[job])
		word(x+61,y+72,128,"赚 %d · 花 %d"%[bank.earned[who],bank.spent[who]+bank.rent_paid[who]],13,BROWN)
	rect(798,170,462,474,21,Color("f6e6cc"))
	word(818,206,155,"钱包明细",21)
	if bank.recent.size()>6: button("flowPage",1106,186,129,40,"更早" if not flow_page else "最新",FACE,INK,17)
	for j in 6:
		var n=j+6*flow_page
		if n>=bank.recent.size(): break
		var event=bank.recent[n]
		var y=238+j*66
		var salary=event[3]>0
		var rent=event[2].begins_with("房租")
		line(820,y,1238,y,GOLD,1.)
		word(821,y+18,296,Climate.Village.date(event[0])+"   ·   %s%s"%[FRIENDS.NAMES[event[1]],"交房租" if rent else ("取回储蓄" if event[2]=="领取退休储蓄" else "领工资" if salary else "支出")],16,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		word(821,y+45,308,event[2],18,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(1110,y+32,122,"%+d"%event[3],22,TEAL if salary else CORAL,HORIZONTAL_ALIGNMENT_RIGHT)
	if bank.recent.is_empty(): word(805,417,448,"给第一位店员发工资后，明细会出现在这里",16,BROWN)
	word(178,692,1085,"点击精灵查看职业、心愿和求职申请    ·    每天 8 至 21 点可到委托经营的店铺购物",17,BROWN)

func work_title(job):
	if job[1]==0: return g.town.title(job[0])
	return g.town.branches[job[1]].title(job[0])

func career_card():
	var who=profile_id
	var bank=g.town.money
	var job=bank.workplace(who)
	var offer=bank.application(g,who)
	var resident=g.household.tenants.get(who)
	word(192,117,510,"职业手帐    ·    "+FRIENDS.NAMES[who],29,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("wallets",802,94,162,43,"精灵钱包",TEAL,WHITE,18)
	rect(184,162,399,543,22,PAPER,Color("f0d3a4"),2)
	paint_actor(Crew.resting(who,tick),Vector2(383,276),217.)
	word(196,394,375,g.household.PROFILE[who],18,BROWN)
	word(196,438,375,"积蓄    %d 金币"%bank.balance(who),24,TEAL)
	var rows=[["累计工资",bank.earned[who]],["购物与出游",bank.spent[who]],["自付房租",bank.rent_paid[who]],["住房补贴",bank.aid[who]],["累计租金减免",bank.relief[who]]]
	for j in rows.size():
		var y=476+34*j
		word(224,y,185,rows[j][0],18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		word(405,y,130,str(rows[j][1]),19,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	var wish="已经有心爱的扶手椅啦" if bank.chairs[who] else bank.GOALS[who]
	if resident and bank.chairs[who] and resident.spots[g.layout.Flats.Plan.CHAIR]==null: wish="椅子已收纳，装修时可摆出"
	word(193,663,380,"心愿  ·  "+wish,17,CORAL)
	for k in 6:
		var x=608+324*(k%2)
		var y=162+119*floori(k/2.)
		var grade=bank.grade(who,k)
		var hours=bank.training[who][k]
		var cap=bank.HOURS[mini(3,grade+1)]
		var accent=TINT[k%3]
		rect(x,y,309,107,19,PAPER,Color("efd4a8"),1.5)
		word(x+17,y+26,146,bank.VOCATIONS[k]+("  ★" if k==bank.LIKES[who] else ""),20,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(x+162,y+26,126,"Lv.%d  %s"%[grade+1,bank.RANKS[grade]],18,accent,HORIZONTAL_ALIGNMENT_RIGHT)
		rect(x+18,y+50,272,8,4,PALE[k%3])
		if hours>0.: rect(x+18,y+50,maxf(7.,272.*minf(1.,hours/cap)),8,4,accent)
		word(x+18,y+80,272,("%.1f / %d 小时"%[hours,cap] if grade<3 else "已满级")+"    ·    时薪 %d"%(Payroll.WAGE[who]+grade+bank.chapters.titles[who][k]),16,BROWN)
	var state=g.household.state(who)
	var status="正在休息"
	if job: status=work_title(job)+"上班中"
	elif g.commute.trips.has(who): status=g.commute.sample(who).action+"途中"
	elif offer>=0: status="想去"+g.ui.building_name(offer)+"工作"
	status+="    ·    饱腹 %d    精力 %d    心情 %d"%[state.full,state.energy,state.mood]
	word(603,554,638,status,17,TEAL)
	word(605,593,635,"按实际工时升级，每级时薪加 1 金币，备货快 3 分钟",17,BROWN)
	if job or offer>=0 or g.commute.trips.has(who):
		var text="去探班" if job else ("跟随出行" if g.commute.trips.has(who) else "查看求职申请")
		button("careerVisit",642,628,554,56,text,TEAL,WHITE,21)
	else: word(615,658,620,"附近没有招聘中的门店，开店或安装电梯试试",18,BROWN)
