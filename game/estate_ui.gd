extends "res://game/cloud_ui.gd"

const OUTSIDE=preload("res://assets/world/outdoors.png")
const PAGES=["整栋升级","经营周报","伙伴相册","农庄","郊游"]
var block_id=0
var old_unit=0
var from_annex=false
var field_plot=-1
var circle_id=0
var activity_id=0
var excursion=[]
var action_start=0.
var watch_begin=0.
var watch_scene=""
var switch_time=-5.
var cast_at=-1.

func bar():
	super.bar()
	button("album20",174,742,155,43,"伙伴相册",FACE,INK,18)
	if g.layout.home_level:
		var vacant=g.layout.plots[0][3].filter(func(r):return r[1]<0).size()
		button("annex",174,688,155,43,"侧翼 · %d 空房"%vacant if vacant else "查看侧翼",TEAL,WHITE,17)
	elif g.tenants==3:
		button("upgradeMain",174,688,155,43,"升级加 3 间",TEAL,WHITE,17)
	button("weekly",1101,742,156,43,"经营周报",FACE,INK,18)

func panel_bounds():
	if panel in PAGES: return Rect2(0,0,1440,810)
	return super.panel_bounds()

func back_home():
	if block_id or from_annex:
		release_suite()
		panel="屋内"
		enter_room(block_id)
		level_index=old_unit
		select_suite(old_unit)
		overview=true
		frame_floor()
		place_lens(1.)
	else:
		panel=""
		g.reset_camera()

func act(id):
	if id=="stopWatch":
		end_watch()
		return
	if id=="changeWatch":
		begin_watch((watch_id+1)%FRIENDS.COUNT)
		return
	if id=="watchSpeed":
		g.speed=(g.speed+1)%4
		return
	if watch_id>=0:
		watch_id=-1
		tracker=-1
	if id in ["upgradeMain","upgradeFlat"]:
		from_annex=id=="upgradeFlat" and indoor==0
		block_id=indoor if id=="upgradeFlat" else 0
		old_unit=level_index
		panel="整栋升级"
		toast_time=0.
		return
	if id=="weekly":
		panel="经营周报"
		return
	if id=="album20":
		panel="伙伴相册"
		return
	if panel not in PAGES:
		super.act(id)
		return
	match id:
		"annex": open_annex()
		"exit20":
			if panel=="整栋升级": back_home()
			elif panel in ["农庄","郊游"]: resume_view()
			else: panel=""
		"renovate":
			var result=g.estate.upgrade(g,block_id)
			if result!="":
				notify(result)
				return
			if not block_id: g.update_home()
			back_home()
			var floors=stories if (block_id or from_annex) else g.rooms
			for j in floors.size(): floors[j].veranda.unfold(j*.09)
			floors[0].roof_trim.unfold(floors.size()*.09)
			g.chimes.ding([523,659,784,1047])
			notify(Layout.ESTATE_NAMES[g.layout.grade(block_id)]+"建成啦，新增 3 间可出租房间")
			g.save()
		"oldFriend","newFriend": circle_id=posmod(circle_id+(1 if id=="newFriend" else -1),FRIENDS.COUNT)
		"meetNow": begin_watch(circle_id)
		"birthday":
			var buddy=g.ties.closest(circle_id)
			if buddy not in range(FRIENDS.COUNT): buddy=(circle_id+1)%FRIENDS.COUNT
			if g.estate.celebrated[circle_id]==g.day or (g.day-1)%28+1!=g.estate.birthday(circle_id): return
			if g.coins<15:
				notify("生日蛋糕需要 15 金币")
				return
			g.coins-=15
			g.estate.celebrated[circle_id]=g.day
			g.estate.remember(g,circle_id,buddy,"一起过生日")
			g.chimes.ding([659,784,1047])
			g.save()
		"seed20a","seed20b","seed20c": seed=["seed20a","seed20b","seed20c"].find(id)
		"bed20a","bed20b","bed20c":
			if panel!="农庄": return
			var beds=g.layout.plots[field_plot][3]
			var j=["bed20a","bed20b","bed20c"].find(id)
			if beds[j][0]==-1:
				neighborhood().plant(g,j,seed,beds)
				g.layout.undo_stack.clear()
				g.layout.redo_stack.clear()
			else:
				var n=neighborhood().harvest(g,j,beds)
				notify("收获 %d 份，已送往小镇仓库"%n if n else "还没成熟或仓库已满")
			g.save()
		"farmSupply":
			open_village()
			village_from="农庄"
			village_page=2
		"speed20": g.speed=(g.speed+1)%4
		"takeFish":
			var elapsed=tick-cast_at
			if panel=="郊游" and activity_id==4 and excursion and elapsed>=2. and elapsed<3.45 and g.estate.daily_fish!=g.day:
				g.estate.daily_fish=g.day
				g.coins+=18
				g.chimes.ding([659,880])
				g.save()
				notify("钓到银鳞鱼，集市收购 +18 金币")
			cast_at=tick
		_:
			if panel=="郊游" and id.begins_with("outing20"):
				activity_id=int(id.right(1))
				action_start=tick
				if activity_id==4: cast_at=tick
				if excursion.size()==2 and g.estate.last_outing!=g.day:
					g.estate.last_outing=g.day
					g.estate.remember(g,excursion[0],excursion[1],["在湖边野餐","在长椅聊天","拥抱了一下","牵手看湖","一起钓鱼","一起堆雪人"][activity_id])
					g.save()

func dialog():
	match panel:
		"整栋升级": estate_card()
		"经营周报": weekly_report()
		"农庄","郊游": field_scene()
		"伙伴相册": album_page()
		_: super.dialog()

func folio(heading,caption):
	rect(144,65,1152,675,33,FACE,GOLD,3,18)
	word(190,123,477,heading,30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(670,124,516,caption,19,BROWN,HORIZONTAL_ALIGNMENT_RIGHT)
	button("exit20",1215,97,49,47,"×",Color("f7dabb"),INK,23)
	line(191,171,1249,171,GOLD,1.4)

func estate_card():
	var level=g.layout.grade(block_id)
	var next=mini(2,level+1)
	var n=g.estate.occupancy(g,block_id)
	var reason=g.layout.permit(block_id)
	folio("整栋升级","持有 %d 金币     ·     %s"%[g.coins,building_name(block_id)])
	rect(190,205,463,464,23,Color("f6dfbc"),GOLD,1,7)
	draw_texture_rect_region(MANORS,Rect2(202,224,436,436),Rect2((next-1)*627+2,0,623,605))
	var x=694
	var w=548
	word(x,232,w,"Lv.%d   %s"%[next+1,Layout.ESTATE_NAMES[next]],32,TEAL)
	word(x,289,w,"双侧花廊  ·  玫瑰栏杆  ·  露台灯串" if next==1 else "玻璃暖房  ·  软垫茶座  ·  报时钟楼",21)
	var rooms_now=g.floors+3*level if block_id==0 else g.layout.plots[block_id][3].size()
	var count="已建 %d 间   ·   在租 %d 间"%[rooms_now,n] if level==2 else "新增 3 间   ·   %d → %d 间   ·   在租 %d 间"%[rooms_now,rooms_now+3,n]
	word(x,334,w,count,21,Color("a94e46"))
	rect(x,372,w,157,19,Color("f4e2c5"))
	var service=Layout.SERVICES[next]
	var fee=Layout.UPKEEP[next]
	var extra=n*(service-Layout.SERVICES[level])-fee+Layout.UPKEEP[level]
	word(x,410,w,"每日每间设施补助 +%d    ·    整栋维护 −%d"%[service,fee],19)
	word(x,451,w,"预计每日设施净收  %d 金币 / 天"%(n*service-fee),20,TEAL)
	var full_extra=extra+3*service+Lease.BASE.reduce(func(a,b):return a+b)
	var msg="新房按底租全租出后，每天多收 %d，约 %d 天回本"%[full_extra,ceili(float(Layout.INVEST[next])/full_extra)]
	word(x,493,w,msg if level<2 else "设施已全部开放",17,BROWN)
	var balance=g.coins-Layout.INVEST[next]
	var budget="升级后还剩 %d 金币"%balance if balance>=0 else "还差 %d 金币"%(-balance)
	word(x,571,w,"租约与家具保留   ·   "+budget if level<2 else "原租金、剩余租期和家具位置都保留",18,BROWN)
	if level==2 and block_id==0: button("annex",x+14,611,w-28,65,"进入侧翼管理房间",TEAL,WHITE,21)
	elif reason!="": word(x,645,w,reason,21,TEAL)
	else: button("renovate",x+14,611,w-28,65,"确认升级    −%d 金币"%Layout.INVEST[next],TEAL,WHITE,23)

func weekly_report():
	var e=g.estate
	var projected=e.forecast(g)
	var income=g.income()
	folio("经营周报","下次收租预计净收 %d    ·    现有 %d 金币"%[income+projected[0]-projected[1],g.coins])
	for k in 7:
		word(184+153*k,218,149,["日期","租金","设施补助","维护费用","商店与酒店","地产投资","经营净收"][k],18,BROWN)
	var total=0
	var invested=0
	for j in mini(7,g.day):
		var d=g.day-j
		var row=[d,0,0,0,0]
		for r in e.days:
			if r[0]==d: row=r
		var report=g.town.report_all(-1,d)
		var profit=g.town.Payroll.profit(report)
		for entry in e.lodging:
			if entry[0]==d: profit+=entry[1]-entry[2]
		var net=row[1]+row[2]-row[3]+profit
		total+=net
		invested+=row[4]
		var data=["第 %d 天"%d,row[1],row[2],-row[3],profit,-row[4],net]
		var y=269+j*49
		if j%2==0: rect(185,y-23,1070,46,12,Color("f7e7ce"))
		for k in 7:
			word(184+k*153,y,149,data[k],19,TEAL if k==6 and net>=0 else (CORAL if k and data[k]<0 else INK))
	word(194,637,1056,"近七天经营净收  %d     ·     整栋升级支出  %d     ·     扣除升级后  %d"%[total,invested,total-invested],21,TEAL)
	word(196,690,1050,"累计设施净收 %d   /   累计整栋升级 %d      ·      酒店含房费与服务净收，扣工资及装修，扩建另计。"%[e.receipts-e.expenses,e.investment],17,BROWN)

func album_page():
	var a=circle_id
	var d=g.estate.birthday(a)
	var today=(g.day-1)%28+1
	folio("伙伴相册","今天是第 %d 天    ·    每 28 天过一次生日"%today)
	rect(186,212,406,467,23,Color("f6e4c6"))
	paint_actor(Crew.cycle(a,"sit",tick/3.7),Vector2(389,357),271)
	button("oldFriend",206,329,48,48,"‹")
	button("newFriend",524,329,48,48,"›")
	word(193,522,392,FRIENDS.NAMES[a]+"   ·   生日 第 %d 天"%d,22)
	if d==today:
		trail_icon(3,Vector2(474,451),111)
		if g.estate.celebrated[a]!=g.day: button("birthday",222,555,340,42,"送生日蛋糕    −15",CORAL,WHITE,18)
		else: word(204,577,370,"生日快乐！",18,TEAL)
	else: word(204,577,370,"还有 %d 天过生日"%posmod(d-today,28),18,BROWN)
	button("meetNow",222,611,340,49,"跟拍一天",TEAL,WHITE,20)
	word(635,235,563,"我的朋友",23,TEAL)
	var group=range(FRIENDS.COUNT)
	group.erase(a)
	group.sort_custom(func(i,j):return g.ties.level(a,i)>g.ties.level(a,j))
	for j in group.size():
		var b=group[j]
		var x=646+(j%2)*303
		var y=274+32*floori(j/2.)
		var bond=g.ties.level(a,b)
		var label="挚友" if bond>=6 else ("好友" if bond>=3 else ("熟人" if bond else "初识"))
		var p=g.household.tenants.get(a)
		var q=g.household.tenants.get(b)
		if p and q and is_same(p.block,q.block): label="邻居"
		word(x,y,258,"%s  ·  %s   ♥ %d"%[FRIENDS.NAMES[b],label,bond],18,TEAL if bond else BROWN)
	line(645,489,1212,489,GOLD,1)
	word(630,530,580,"共同回忆",22)
	var count=0
	for row in g.estate.memories:
		if a in [row[1],row[2]]:
			word(626,578+40*count,603,"第 %d 天   %s和%s%s"%[row[0],FRIENDS.NAMES[row[1]],FRIENDS.NAMES[row[2]],row[3]],17,BROWN)
			count+=1
			if count==3: break
	if count==0: word(633,604,589,"去湖畔花亭，和朋友创造第一段回忆吧",19,BROWN)

func open_field(j):
	if g.visiting: return
	field_plot=j
	activity_id=0
	cast_at=-1.
	action_start=tick
	toast_time=0.
	var p=g.layout.plots[j]
	panel="农庄" if p[0]==Layout.FARM else "郊游"
	var pool=field_friends()
	excursion=[]
	if pool:
		var a=pool[(g.day-1)%pool.size()]
		excursion.append(a)
		var b=g.ties.partner(a,pool,g.day)
		if b>=0: excursion.append(b)

func field_friends():
	var z=g.layout.plots[field_plot][1]
	return off_duty(z).filter(func(i):
		var r=g.household.tenants.get(i)
		return not r or (not r.busy and not r.bed))

func field_scene():
	var v=neighborhood()
	var farm=panel=="农庄"
	var background=OUTSIDE
	if farm: background=preload("res://assets/world/hothouse.png")
	elif v.season(g.day)==0: background=preload("res://assets/world/snowpark.png")
	draw_texture_rect(background,Rect2(0,0,1440,810),false)
	if farm:
		var beds=g.layout.plots[field_plot][3]
		for j in 3:
			var x=291+407*j
			var crop=beds[j][0]
			var wait=maxf(0.,beds[j][1]-v.now(g))
			var height=352.-wait*12.
			var obj_size=height if crop>=0 else 236.
			shadow_at(Vector2(x,626),obj_size*.47)
			prop(6+(crop if crop>=0 else seed),Vector2(x,628-obj_size*.39),Vector2.ONE*obj_size,1. if crop>=0 else .72)
			var msg=("种"+v.CROPS[seed] if seed<2 else "放蜂箱") if crop<0 else ("收获"+v.CROPS[crop] if wait==0. else "%d 分钟成熟"%ceili(wait*60))
			button(["bed20a","bed20b","bed20c"][j],x-131,629,262,53,msg,CORAL if crop>=0 and wait==0. else FACE,WHITE if crop>=0 and wait==0. else INK,20)
			target("bed20"+["a","b","c"][j],x-140,387,280,295)
		for j in 3:
			button(["seed20a","seed20b","seed20c"][j],151+287*j,717,268,59,v.CROPS[j]+"  ·  仓库 %d"%v.pantry[j],TEAL if seed==j else FACE,WHITE if seed==j else INK)
		button("farmSupply",1015,717,268,59,"配送到门店   ›",TEAL,WHITE)
	else:
		var friends_here=field_friends()
		if (excursion.size()<2 and friends_here.size()>excursion.size()) or not excursion.all(func(who):return who in friends_here):
			excursion=friends_here.slice(0,2)
			action_start=tick
		if excursion: draw_picnic()
		else:
			rect(512,351,416,61,22,FACE,GOLD,2,5)
			word(517,383,406,"伙伴们都在忙，休息时再来吧",21)
		for j in 6:
			var active=activity_id==j
			if j==5 and v.season(g.day)!=0: continue
			if excursion.is_empty() or (excursion.size()==1 and j in [2,3]):
				rect(103+j*208,718,194,56,20,Color("efe4d3"),GOLD,1,3)
				word(103+j*208,746,194,"等待伙伴",17,BROWN)
				continue
			button("outing20"+str(j),103+j*208,718,194,56,["湖边野餐","长椅聊天","抱一抱","牵牵手","湖边钓鱼","堆雪人"][j],TEAL if active else FACE,WHITE if active else INK,20)
	if not farm: Climate.particles(self,0,0,1440,688,86)
	button("exit20",27,25,183,50,"‹   世界地图")
	rect(458,24,524,54,23,FACE,GOLD,2,6)
	word(463,51,514,Layout.REGIONS[g.layout.zone]+"    ·    "+("莓果农场" if farm else "湖畔花亭")+"    ·    "+v.date(g.day),21)
	button("speed20",1185,26,219,48,"%02d:%02d    %s"%[int(g.hour),int(g.hour*60)%60,["暂停","1×","3×","8×"][g.speed]],TEAL,WHITE,19)

func draw_picnic():
	var t=tick-action_start
	var u=clampf(t/2.8,0.,1.)
	var close=smoothstep(.03,.39,u)*(1.-smoothstep(.68,1.,u))
	var mode=activity_id
	if mode==1: trail_icon(6,Vector2(672,463),619)
	if mode==5: trail_icon(1,Vector2(969,493),312*smoothstep(0.,1.35,t))
	var spacing=[166.,126.,140.-57.*close,102.,143.,129.][mode]
	var base=Vector2(672,595)
	if mode==1: base.y-=51
	if mode==4: base=Vector2(799 if excursion.size()==2 else 1085,373)
	if mode==5: base.x=534
	for j in excursion.size():
		var who=excursion[j]
		var side=1 if j else -1
		var size=(331. if FRIENDS.HOME[who]==0 else 368.)*(.69 if mode==4 else 1.)
		var foot=base+Vector2(spacing*side,0)
		var tex=Crew.cycle(who,"sit",t*.35+j*.5)
		if mode==0:
			tex=Crew.cycle(who,"taste" if not j else "sip",t*.235+j*.51)
		elif mode==1 and int(t/3.)%2==j:
			tex=Crew.cycle(who,"link",t*.41)
		elif mode==2 and excursion.size()==2:
			tex=Crew.frame(who,"cuddle",roundi(11*u))
		elif mode==3 or mode==4:
			tex=Crew.cycle(who,"link",t*.43+j*.12)
		elif mode==5: tex=Crew.cycle(who,"cheer",t*.45+j*.24)
		var center=foot-Vector2(0,size*(Crew.FEET[who]-.5))
		if FRIENDS.HOME[who]!=0 and mode in [2,3,5]: center.y-=27.+6.*sin(3.*t+j)
		if mode!=1: shadow_at(foot,size*.31)
		if neighborhood().weather(g.day) in [4,7] and mode!=4:
			trail_icon(0,center-Vector2(69.*side,136),373)
		paint_actor(tex,center,size,j==1 and mode!=4)
	if mode==0: trail_icon(2,Vector2(690,603),170)
	if mode==1 and excursion.size()==2:
		var turn=int(t/3.)%2
		var x=438+turn*235
		rect(x,145,303,54,23,FACE,GOLD,1,5)
		word(x+5,172,293,["明天还来这里看日落吗？","好呀，我带两块草莓塔！"][turn],19)
	if mode==2 and excursion.size()==2: word(590,209-24*close,164,"♥",32,CORAL)
	if mode==4:
		var period=tick-cast_at
		var hook=Vector2(1222,398+5*sin(4*t))
		var tip=Vector2(1118,210+11*sin(t))
		line(1027,302,tip.x,tip.y,Color("63442a"),6)
		line(tip.x,tip.y,hook.x,hook.y,WHITE,1.5)
		var caught=g.estate.daily_fish==g.day
		var bite=period>=2. and period<3.45
		if not caught and period>=3.45: cast_at=tick
		trail_icon(8 if caught else 7,hook-Vector2(0,58 if caught else (14 if bite else 0)),134 if caught else 88)
		if caught: button("caughtFish",1034,514,286,56,"今日已收获银鳞鱼",FACE,INK,19)
		else: button("takeFish",1034,514,286,56,"有鱼了！收竿" if bite else "等浮漂跳起来",CORAL if bite else FACE,WHITE if bite else INK,19)

func begin_watch(who):
	watch_id=who
	watch_begin=neighborhood().now(g)
	watch_scene=""
	if not g.speed: g.speed=1
	watch_step()

func end_watch():
	shop_plot=-1
	map_shop=false
	watch_id=-1
	tracker=-1
	release_suite()
	panel=""
	g.reset_camera()

func home_open(_i):
	pass

func rail_watch(_route):
	pass

func watch_step():
	if g.visiting or watch_id<0: return
	if neighborhood().now(g)-watch_begin>=24.:
		end_watch()
		notify("今天的跟拍结束啦")
		return
	var bank=g.town.money
	var job=bank.workplace(watch_id)
	var p=g.household.tenants.get(watch_id)
	var next="散步"
	if g.commute.trips.has(watch_id): next="出行"
	elif bank.village.trip_member(watch_id) and bank.village.meet.sat: next="聚餐"
	elif g.trains.passenger_line(watch_id)>=0: next="火车旅行"
	elif watch_id in bank.village.touring: next="结伴旅行"
	elif bank.village.hotel_jobs.has(watch_id): next="酒店值班"
	elif job: next="上班"
	elif p: next="住宅生活" if g.daily.action(watch_id) else "在家"
	if next==watch_scene:
		if next=="散步" and anchors.has(watch_id):
			var point=street_positions.get(watch_id,anchors[watch_id])
			if meetup and watch_id in meetup.ids: point=meetup.actor(watch_id,point,tick)[1]
			focus=focus.lerp(point,.08)
			limit_view()
		return
	watch_scene=next
	switch_time=tick
	release_suite()
	tracker=-1
	match next:
		"火车旅行":
			open_world()
			rail_watch(g.trains.passenger_line(watch_id))
		"酒店值班","结伴旅行":
			for j in range(4,g.layout.plots.size()):
				var hotel=g.layout.plots[j]
				if Layout.Hotel.built(hotel) and (watch_id in hotel[3].staff or watch_id in hotel[3].get("trip",[]) or hotel[3].guests.any(func(a):return a.get("hosted",false) and a.who==watch_id)):
					open_world()
					region(hotel[1])
					enter_room(j)
					break
		"上班":
			district=job[0]
			shop_plot=find_outlet(job[0],job[1])
			panel="店内"
			cheer_until=0.
		"聚餐":
			var table=bank.village.meet
			var place=find_outlet(table.slot,table.id)
			if place>=0: pick_shop(place)
			lounge_start=tick
			panel="同桌"
		"住宅生活":
			home_open(watch_id)
		"在家":
			for j in g.layout.plots.size():
				var plot=g.layout.plots[j]
				if Flats.residential(plot) and is_same(plot[3],p.block):
					open_world()
					region(plot[1])
					enter_room(j)
					focus_suite(p.level)
					break
		_:
			open_world()
			if next=="出行": tracker=watch_id
			else:
				region(g.friends.location[watch_id])
				plan_trails(g.layout.zone)
				magnify=2.1
				focus=anchors.get(watch_id,g.layout.extent()*.5)
				limit_view()

func _process(dt):
	super._process(dt)
	if watch_id>=0:
		if panel=="": end_watch()
		else: watch_step()

func _draw():
	super._draw()
	if watch_id<0: return
	draw_watch_bar()

func draw_watch_bar():
	buttons.clear()
	var fade=1.-smoothstep(0.,.52,tick-switch_time)
	if fade>0: draw_rect(Rect2(0,0,1440,810),Color(.16,.10,.16,fade*.66))
	rect(300,719,840,75,28,Color("492d27"),GOLD,2,7)
	word(312,756,373,"跟拍  ·  "+FRIENDS.NAMES[watch_id]+"   /   "+watch_scene+"   %02d:%02d"%[int(g.hour),int(g.hour*60)%60],20,FACE)
	button("watchSpeed",698,732,93,46,["Ⅱ","1×","3×","8×"][g.speed],HONEY,INK,18)
	button("changeWatch",801,732,144,46,"下一位",FACE,INK,18)
	button("stopWatch",956,732,161,46,"结束跟拍",TEAL,WHITE,18)
