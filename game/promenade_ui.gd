extends "res://game/getaway_ui.gd"

const Holiday=Inn.Holiday
const PROMENADE="漫步"
const VILLAGE_DESK="度假村"
const SITES=[280.,846.,1410.,1980.,2540.]
const STATIONS=["花园餐厅","酒店大堂","玫瑰花亭","星泉广场","温泉庭院"]
const GUIDE=["精灵关系","节日活动","建筑外观"]
var resort_page=0
var pair_ids=[0,1,2]
var editor_notice=""
var confirm_split=false
var walker=0
var path_pos=Vector2(856,642)
var path_target=path_pos
var path_speed=Vector2.ZERO
var path_distance=0.
var path_left=false
var keys_held=false
var scroll_x=126.
var arrival_action=""
var playmate=-1
var wave_at=-20.
var wave_spot=Vector2.ZERO
var villagers=[]
var stroll_phase={}
var promenade_help=""
var help_until=0.

func lodge_data():
	var p=g.layout.plots[indoor]
	return p[3] if Inn.built(p) else Inn.fresh()

func panel_bounds():
	if panel in [PROMENADE,VILLAGE_DESK]: return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func draw_room():
	super.draw_room()
	if not at_resort() or g.visiting or watch_id>=0: return
	button("resortPark",1033,24,142,49,"度假村",TEAL,WHITE,19)
	var h=lodge_data()
	if Holiday.open(h,g.day,g.hour) and not directory:
		button("joinFair",25,158,192,47,Holiday.EVENTS[neighborhood().season(g.day)]+"  ›",WINE,WHITE,18)
	if inn_mode in [0,3] and room_key>0 and not directory:
		for a in h.guests:
			if a.room!=room_key: continue
			if a.kind in [1,2] and (inn_mode==3 or Holiday.route(h,a,g.day,g.hour)[0]==Stay.ROOM):
				var note="♥  情侣入住" if a.kind==1 else "♥  家庭入住"
				rect(28,96,204,46,21,FACE,GOLD,2,4)
				word(28,119,204,note,20,WINE)
			break

func dialog():
	match panel:
		PROMENADE: draw_promenade()
		VILLAGE_DESK: draw_village_desk()
		_: super.dialog()

func open_guide(page):
	panel=VILLAGE_DESK
	resort_page=page
	editor_notice=""
	confirm_split=false
	toast_time=0.

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	if (at_resort() and id in ["resortPark","joinFair"]) or (panel==DESK and id=="innTab6"):
		start_walk(id=="joinFair")
		return
	if panel==PROMENADE:
		keys_held=false
		if id=="parkBack": enter_room(indoor)
		elif id=="parkClock": g.speed=(g.speed+1)%4
		elif id=="parkNext":
			var ids=available()
			if ids: walker=ids[posmod(ids.find(walker)+1,ids.size())]
			cancel_walk()
		elif id.begins_with("guide"):
			if id=="guide0":
				var base=g.layout.plots[indoor][1]*3
				pair_ids=[base,base+1,base+2]
				if walker>=0: choose_pair(0,walker)
				if playmate>=0 and playmate!=walker: choose_pair(1,playmate)
			open_guide(int(id.right(1)))
		elif id.begins_with("site") or id.begins_with("jumpSite"):
			var n=int(id.right(1))
			path_target=Vector2(SITES[n],682)
			arrival_action="site"+str(n)
			playmate=-1
		elif id.begins_with("meetPal"): seek_friend(int(id.trim_prefix("meetPal")))
		return
	if panel==VILLAGE_DESK:
		guide_action(id)
		return
	super.act(id)

func choose_pair(slot,who):
	var old=pair_ids.find(who)
	if old>=0: pair_ids[old]=pair_ids[slot]
	pair_ids[slot]=who

func guide_action(id):
	var h=lodge_data()
	var a=pair_ids[0]
	var b=pair_ids[1]
	var c=pair_ids[2]
	var ties=g.ties
	editor_notice=""
	if id!="splitBond": confirm_split=false
	if id=="guideClose":
		panel=PROMENADE
		return
	if id.begins_with("pagePark"):
		open_guide(int(id.right(1)))
		return
	if id.begins_with("partner"):
		var slot=int(id.right(1))
		var dir=-1 if id.contains("Prev") else 1
		var who=posmod(pair_ids[slot]+dir,FRIENDS.COUNT)
		choose_pair(slot,who)
		return
	if id.begins_with("bondRow"):
		var row=ties.bonds[int(id.right(1))]
		for j in 3:
			if row[j]>=0: choose_pair(j,row[j])
		return
	match id:
		"meetPair":
			if a not in available() or b not in available(): editor_notice="请让两位伙伴都在本区空闲"
			else:
				walker=a
				panel=PROMENADE
				update_villagers()
				seek_friend(b)
			return
		"promise":
			editor_notice=ties.promise(a,b,g.day)
			if not editor_notice:
				g.estate.record_memory(g,a,b,"在玫瑰花亭成为恋人")
				editor_notice="今天是两位伙伴的纪念日"
		"splitBond":
			if not ties.couple(a,b): return
			if not confirm_split:
				confirm_split=true
				editor_notice="再次确认会解除伴侣和家庭关系，共同回忆保留"
				return
			ties.weddings=ties.weddings.filter(func(r):return ties.key(r[0],r[1])!=ties.key(a,b))
			ties.bonds.erase(ties.circle(a))
			g.social.reconcile(g)
			g.daily.reconcile(g)
			g.household.sync(g)
			confirm_split=false
			editor_notice="两位伙伴回到朋友关系"
		"familyJoin":
			editor_notice=ties.join_family(a,b,c)
			if not editor_notice:
				g.estate.record_memory(g,a,c,"成为一家人")
				editor_notice="三位伙伴现在可以一起入住家庭房了"
		"sleepPair","sleepFamily":
			var family=id=="sleepFamily"
			var members=[a,b]
			if family:
				if not ties.couple(a,b) or ties.circle(a)[2]<0: return
				members.append(ties.circle(a)[2])
			editor_notice=Inn.book(g,indoor,2 if family else 1,"房东招待",members)
			if not editor_notice:
				enter_room(indoor)
				room_key=lodge_data().guests.back().room
		"holdFair":
			if g.coins<Holiday.FEE: editor_notice="筹办需要 48 金币"
			else:
				h=Inn.register(g,indoor)
				editor_notice=Holiday.hold(g,h)
				if not editor_notice:
					Inn.ledger(h,g.day)
					editor_notice="筹办成功，18 点在度假村点亮花灯"
		"visitFair":
			start_walk(true)
			return
		_:
			if not id.begins_with("pickSkin"): return
			var n=int(id.right(1))
			var cost=Holiday.skin_cost(h,n)
			h=Inn.register(g,indoor)
			editor_notice=Holiday.change_skin(g,h,n)
			if not editor_notice:
				if cost:
					Inn.ledger(h,g.day)
					Club.totals(h,g.day,true)[4]+=cost
				editor_notice="已换上"+Holiday.SKINS[n]+"，原来的客房和住客已保留"
	g.save()
	g.chimes.ding([659,784])

func draw_village_desk():
	var h=lodge_data()
	var z=g.layout.plots[indoor][1]
	draw_texture_rect(PLAZAS[z],Rect2(Vector2.ZERO,Layout.BASE),false)
	rect(0,0,1440,810,0,Color("1b103d5a"))
	rect(80,51,1280,704,40,FACE,GOLD,4,14)
	button("guideClose",121,86,171,51,"‹   返回漫步",Color("f5dbaf"),INK,19)
	for j in 3:
		button("pagePark"+str(j),319+j*252,85,234,54,GUIDE[j],TEAL if j==resort_page else Color("f4dfbf"),WHITE if j==resort_page else INK,21)
	word(1082,113,239,"%d 金币"%g.coins,21,TEAL)
	var note=""
	match resort_page:
		0: note=draw_bonds()
		1: note=draw_event_page(h)
		2:
			for i in 5:
				var x=116+243*i
				var chosen=h.get("skin",0)==i
				rect(x,207,232,421,25,Color("f9e6c7"),TEAL if chosen else GOLD,3 if chosen else 1,5)
				var box=Rect2(x+10,254,212,212)
				if i: draw_skin(i,box)
				elif h.level: draw_resort(h.level-1,z,box)
				else: draw_icon(0,box)
				word(x,507,232,Holiday.SKINS[i],23,WINE)
				var price=Holiday.skin_cost(h,i)
				var label="%d 金币解锁"%price if price else "换上"
				button("pickSkin"+str(i),x+21,549,190,51,"使用中" if chosen else label,TEAL if chosen else WINE,WHITE,19)
			note="外观按酒店解锁，购买后免费切换。世界地图和来访好友都能看到。"
	word(100,704,1240,editor_notice if editor_notice else note,19,TEAL if editor_notice else BROWN)

func draw_bonds():
	var ties=g.ties
	var a=pair_ids[0]
	var b=pair_ids[1]
	var c=pair_ids[2]
	var couple=ties.couple(a,b)
	var family=couple and ties.circle(a)[2]>=0
	var day_text="共同回忆  %d 天"%ties.level(a,b)
	if couple: day_text+="   ·   第 %d 天相恋   ·   相伴 %d 天"%[ties.circle(a)[3],g.day-ties.circle(a)[3]+1]
	word(117,190,1206,ties.title(a,b)+"   ·   "+day_text,24,WINE)
	for j in 3:
		var x=128+j*399
		var who=ties.circle(a)[2] if j==2 and family else pair_ids[j]
		rect(x,228,384,266,24,Color("f8e5c8"),GOLD,2,4)
		paint_actor(Crew.resting(who,tick),Vector2(x+192,344),220,j==1)
		if j!=2 or not family:
			button("partnerPrev"+str(j),x+20,324,51,50,"‹")
			button("partnerNext"+str(j),x+312,324,51,50,"›")
		var label=FRIENDS.NAMES[who]+"   ·   "+Layout.REGIONS[g.friends.location[who]]
		if j==2: label=("家人" if family else "家庭候选")+"   ·   "+FRIENDS.NAMES[who]
		word(x,461,384,label,20)
	button("meetPair",129,517,253,52,"一起散步",TEAL,WHITE)
	if couple:
		button("sleepPair",395,517,246,52,"招待情侣入住",WINE,WHITE,19)
		button("splitBond",654,517,245,52,"确认解除" if confirm_split else "回到朋友关系",Color("f5dbaf"),INK,18)
		if family: button("sleepFamily",913,517,394,52,"招待家庭入住   ·   3 位",TEAL,WHITE,20)
		else: button("familyJoin",913,517,394,52,"邀请"+FRIENDS.NAMES[c]+"成为家人",TEAL,WHITE,20)
	else:
		button("promise",395,517,246,52,"确认恋人关系",WINE,WHITE,19)
		word(650,543,650,"在花亭由房东牵线，至少要有 3 天共同回忆",19,BROWN)
	if ties.bonds:
		for i in ties.bonds.size():
			var row=ties.bonds[i]
			button("bondRow"+str(i),130+297*(i%4),580+47*floori(i/4.),278,42,FRIENDS.NAMES[row[0]]+"  ♥  "+FRIENDS.NAMES[row[1]],Color("f5dbaf"),INK,18)
	else: word(134,624,1170,"在同一区域选择两位空闲伙伴，散步相遇后会留下回忆。",20,TEAL)
	if family: return "9 至 22 点可免费招待，全员需在本区空闲。次日 9 点退房后记入相册。"
	if couple: return "家庭候选与两位恋人各需 1 天回忆，当前为 %d 天和 %d 天。招待入住免房费。"%[ties.level(a,c),ties.level(b,c)]
	return "每对伙伴每天积累 1 次回忆，散步、结伴旅行、聚餐和串门都能增进感情。"

func draw_event_page(h):
	var row=Holiday.current(h,g.day)
	var k=neighborhood().season(g.day)
	var labels=["雪夜提灯，和伙伴一起赏雪","花瓣随风，在花亭下相聚","海风送来闪亮的泡泡","金叶纷飞，一起逛丰收集市"]
	rect(131,186,515,448,27,Color("f7dfbe"))
	fair_prop([3,1,2,0][k],Vector2(391,573),349)
	word(138,603,500,labels[k],18,BROWN)
	word(676,221,622,Holiday.EVENTS[k]+"    ·    第 %d 天"%g.day,30,WINE)
	word(677,288,620,"18:00 开场     21:00 结束并自动结算",20)
	word(679,342,617,"每位到场付费旅客贡献 14 金币，点灯另有奖励",19,BROWN)
	word(679,383,617,"依次前往餐厅、花亭、星泉，点亮三盏灯",19,BROWN)
	if not row:
		button("holdFair",732,435,516,62,"筹办活动   ·   48 金币" if g.hour<18 else "已截止   ·   明日再来",TEAL,WHITE)
	elif row[1]>=0:
		word(684,468,613,"到场 %d 位   ·   收入 %d    ·   净收 %+d"%[row[2],row[1],row[1]-Holiday.FEE],21,TEAL)
	elif g.hour<18: word(682,468,615,"已安排，傍晚 18 点到广场参加吧",21,TEAL)
	else: button("visitFair",735,435,510,60,"前往灯会   ·   已点亮 %d / 3"%row[3],TEAL,WHITE)
	for j in 4:
		word(665+j*160,567,159,Holiday.EVENTS[j],18,WINE if j==k else BROWN)
		word(665+j*160,606,159,"本季" if j==k else "第 %d 天起"%(28*floori((g.day-1)/28.)+7*j+1),16,TEAL)
	return "每家酒店每天可办一场。每点亮一盏灯增加 8 金币，活动也会提升口碑。"

func available():
	return off_duty(g.layout.plots[indoor][1]).filter(func(w):return not Inn.invited(g,w))

func start_walk(festive=false):
	panel=PROMENADE
	directory=false
	toast_time=0.
	var ids=available()
	walker=ids[0] if ids else -1
	path_pos=Vector2(1390 if festive else 846,648)
	scroll_x=path_pos.x-720.
	stroll_phase.clear()
	cancel_walk()
	update_villagers()
	help_until=0.
	if not festive: park_tip("点地面或用方向键、WASD 漫步，点精灵打招呼")

func park_tip(s):
	promenade_help=s
	help_until=tick+3.4

func cancel_walk():
	keys_held=false
	path_target=path_pos
	path_speed=Vector2.ZERO
	arrival_action=""
	playmate=-1

func update_villagers():
	var free=available()
	if walker not in free and (walker>=0 or free):
		walker=free[0] if free else -1
		cancel_walk()
	villagers=free.filter(func(w):return w!=walker)
	if playmate>=0 and playmate not in villagers: cancel_walk()

func phase_for(w):
	return stroll_phase.get(w,w*2.13)

func wander_position(w):
	if w==playmate: return wave_spot
	var j=villagers.find(w)
	var center=1150.+[0,-624,590,-822,992,-282,317,1273][j]
	var u=phase_for(w)
	if Holiday.open(lodge_data(),g.day,g.hour): return Vector2(center,595.+(j%2)*76.)
	return Vector2(maxf(226.,center+96.*sin(u)),minf(695.,586.+(j%3)*58.+13.*cos(u)))

func seek_friend(w):
	if w not in villagers: return
	wave_spot=wander_position(w).clamp(Vector2(226,520),Vector2(2730,695))
	playmate=w
	wave_at=-20.
	path_target=wave_spot+Vector2(-136,0)
	arrival_action="wave"

func promenade_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: enter_room(indoor)
		elif e.keycode==KEY_SPACE: act("parkClock")
	if not e is InputEventMouseButton or not e.pressed: return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		enter_room(indoor)
		return
	if e.button_index!=MOUSE_BUTTON_LEFT: return
	keys_held=false
	var id=at(e.position)
	# Frontmost companion gets the tap where its ears overlap a doorway.
	for w in villagers:
		var key="meetPal"+str(w)
		if buttons.has(key) and buttons[key].has_point(e.position): id=key
	if id!="":
		act(id)
		return
	arrival_action=""
	playmate=-1
	path_target=Vector2(clampf(e.position.x+scroll_x,90.,2730.),clampf(e.position.y,520.,707.))

func _process(dt):
	super._process(dt)
	if panel!=PROMENADE: return
	update_villagers()
	var axis=Vector2(
		int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)))
	walk_step(minf(dt,.08),axis)

func walk_step(dt,axis):
	# Pause the companion’s own stride during a greeting so they resume
	# from the same spot when the two separate.
	for w in villagers:
		if w!=playmate: stroll_phase[w]=phase_for(w)+dt*.60
	if axis!=Vector2.ZERO:
		keys_held=true
		arrival_action=""
		playmate=-1
		path_target=(path_pos+axis.normalized()*124.).clamp(Vector2(90,520),Vector2(2730,707))
	elif keys_held:
		keys_held=false
		path_target=(path_pos+path_speed*.075).clamp(Vector2(90,520),Vector2(2730,707))
	var delta=path_target-path_pos
	var speed=minf(350.,sqrt(delta.length()*3100.))
	path_speed=path_speed.move_toward(delta.normalized()*speed,dt*1690.)
	var next=(path_pos+path_speed*dt).clamp(Vector2(90,520),Vector2(2730,707))
	if delta.length()<maxf(1.4,path_speed.length()*dt):
		next=path_target
		path_speed=Vector2.ZERO
	path_distance+=path_pos.distance_to(next)
	if absf(path_speed.x)>1.: path_left=path_speed.x<0.
	path_pos=next
	scroll_x=lerpf(scroll_x,clampf(path_pos.x-720.,0.,1380.),1.-exp(-dt*6.))
	if path_pos==path_target and arrival_action!="":
		var job=arrival_action
		arrival_action=""
		arrive_at(job)
	if playmate>=0 and arrival_action=="" and tick-wave_at>4.: playmate=-1

func arrive_at(job):
	if job=="wave":
		if walker<0 or playmate<0: return
		wave_at=tick
		if g.ties.pairs.get(g.ties.key(walker,playmate),[0,0])[1]<g.day:
			g.estate.remember(g,walker,playmate,"在度假村散步")
			g.save()
		park_tip("%s 和 %s   ·   %s   ·   共同回忆 %d 天"%[FRIENDS.NAMES[walker],FRIENDS.NAMES[playmate],g.ties.title(walker,playmate),g.ties.level(walker,playmate)])
		g.chimes.ding([659,784])
		return
	var n=int(job.right(1))
	var h=lodge_data()
	if Holiday.open(h,g.day,g.hour):
		var event=Holiday.current(h,g.day)
		if event[3]<3 and n==[0,2,3][event[3]]:
			event[3]+=1
			park_tip("花灯已点亮   ·   %d / 3   ·   结算奖励 +8"%event[3])
			g.chimes.ding([659,784,988])
			g.save()
			return
	match n:
		0,1,4:
			if n==4 and h.level<2:
				park_tip("三级温泉别馆开放庭院")
				return
			enter_room(indoor)
			inn_mode=[1,4,0,0,2][n]
		2:
			var base=g.layout.plots[indoor][1]*3
			pair_ids=[base,base+1,base+2]
			open_guide(0)
		3: open_guide(1)

func draw_promenade():
	var p=g.layout.plots[indoor]
	var z=p[1]
	var h=lodge_data()
	var lit=Holiday.open(h,g.day,g.hour)
	var night=1.-smoothstep(5.,8.,g.hour)+smoothstep(17.,20.,g.hour)
	draw_texture_rect(PLAZAS[z],Rect2(-scroll_x*.272,0,1816,810),false,WHITE.lerp(Color("9d90c8"),night*.7))
	var event=Holiday.current(h,g.day)
	var goal=[0,2,3][event[3]] if lit and event[3]<3 else -1
	if lit:
		for j in 32:
			var x=j*94.-scroll_x
			var next=x+94.
			var y=95.+43.*sin(j*.69)
			line(x,y,next,95.+43.*sin((j+1)*.69),INK,2.)
			dot(x,y+8,8,Color("fff19f"))
			for r in 6: dot(x,y+8,12.+r*4.,Color(1.,.68,.15,.08))
	for n in 5:
		var x=SITES[n]-scroll_x
		if x< -290 or x>1730: continue
		var size=[357.,452.,369.,271.,387.][n]
		shadow_at(Vector2(x,489),size*.49)
		if n==1:
			var box=Rect2(x-size*.5,496-size,size,size)
			if h.get("skin",0): draw_skin(h.skin,box)
			elif h.level: draw_resort(h.level-1,z,box)
			else: draw_icon(0,box)
		elif n==4:
			draw_skin([4,2,3][z],Rect2(x-193,103,386,386))
		else: fair_prop([0,0,1,2,0][n],Vector2(x,493),size)
		var station=[0,2,3].find(n)
		if lit and station>=0 and station<event[3]:
			for j in 3:
				var fire=Vector2(x+(j-1)*71.,341.+12.*sin(tick*2.+j))
				for r in 6: dot(fire.x,fire.y,12.+r*7.,Color(1.,.65,.13,.095))
				dot(fire.x,fire.y,8.,Color("fff5b6"))
		var tag="点灯  ✦  "+STATIONS[n] if goal==n else STATIONS[n]
		var label_y=clampf(485.-size,118.,179.)
		rect(x-106,label_y-20,212,39,17,WINE if n==goal else FACE,GOLD,2,4)
		word(x-106,label_y,212,tag,19,WHITE if goal==n else INK)
		var roof_line=label_y-20.
		target("site"+str(n),x-size*.47,roof_line,size*.94,509.-roof_line)
	for j in 4:
		var x=565.+j*564.-scroll_x
		shadow_at(Vector2(x,498),60)
		fair_prop(3,Vector2(x,502),254)
		if lit: dot(x,312,62,Color(1.,.73,.22,.14))
	if path_pos.distance_to(path_target)>10.:
		draw_arc(path_target-Vector2(scroll_x,0),14+3*sin(tick*6),0,TAU,28,FACE,3.,true)
	var actors=[[path_pos,walker,true]]
	for w in villagers: actors.append([wander_position(w),w,false])
	if lit:
		var count=0
		for a in h.guests:
			if Holiday.route(h,a,g.day,g.hour)[0]!=Stay.FAIRGROUND: continue
			var cx=280.+(count%6)*427.+floori(count/6.)*136.
			actors.append([Vector2(cx,532.+floori(count/6.)*114.),a.who,false,true])
			count+=1
	actors.sort_custom(func(a,b):return a[0].y<b[0].y)
	for actor in actors: draw_stroller(actor,lit)
	if lit: party_sky(neighborhood().season(g.day))
	button("parkBack",25,22,164,50,"‹   回酒店")
	for i in 3: button("guide"+str(i),211+i*170,22,155,50,GUIDE[i],TEAL if i!=1 or not lit else WINE,WHITE,19)
	button("parkNext",948,22,215,50,("向导" if walker<0 else FRIENDS.NAMES[walker])+"  ·  换一位",FACE,INK,18)
	button("parkClock",1180,22,235,50,"%02d:%02d  ·  %s"%[int(g.hour),int(g.hour*60)%60,["暂停","1×","3×","8×"][g.speed]],TEAL,WHITE,19)
	var tip="点击地面或用方向键漫步，点精灵相聚"
	if lit: tip=Holiday.EVENTS[neighborhood().season(g.day)]+"   ·   "+("已点亮全部花灯" if goal<0 else "下一站  "+STATIONS[goal]+"   %d / 3"%event[3])
	if tick<help_until: tip=promenade_help
	rect(352,739,736,50,23,Color("533028eb"),GOLD,2,4)
	word(352,763,736,tip,19,FACE)
	button("jumpSite0",23,737,210,50,"‹   花园餐厅",FACE,INK,18)
	button("jumpSite4",1205,737,210,50,"温泉庭院   ›",FACE,INK,18)

func draw_stroller(actor,lit):
	var who=actor[1]
	var mine=actor[2]
	var point=actor[0]-Vector2(scroll_x,0)
	if point.x< -140 or point.x>1580: return
	var size=lerpf(185.,264.,(point.y-510.)/205.)
	var guest=not mine and actor.size()==4
	var id=who
	var walking=path_speed.length()>1. if mine else false
	var greet=playmate>=0 and arrival_action=="" and (mine or who==playmate) and not guest
	if mine:
		draw_set_transform(point,0.,Vector2(1.,.21))
		draw_arc(Vector2.ZERO,size*.356,0.,TAU,48,Color("ffe897"),4.,true)
		draw_set_transform(Vector2.ZERO)
	if who<0:
		var key=("left" if path_left else "right") if walking else "idle"
		var frames=PlushActor.sequence(2,key)
		var index=int(path_distance/6.)%16 if walking else roundi(7.5+7.5*sin(tick*2.7))
		var tex=frames[index]
		var height=size*1.03
		var width=height*tex.get_width()/tex.get_height()
		shadow_at(point,size*.26)
		draw_texture_rect(tex,Rect2(point.x-width*.5,point.y-height*.938,width,height),false)
		return
	if walking:
		walk_to(id,point,size,path_distance,path_left,false)
	elif greet:
		var u=smoothstep(0.,.85,tick-wave_at)*(1.-smoothstep(2.8,3.9,tick-wave_at))
		var foot=point+Vector2((1 if mine else -1)*12*u,0)
		shadow_at(foot,size*.27)
		var center=foot-Vector2(0,size*(Crew.FEET[id]-.5+(.076 if FRIENDS.HOME[id]!=0 else 0.)))
		paint_actor(Crew.frame(id,"cuddle",roundi(u*5.4)),center,size,not mine)
		if mine: word(foot.x+31,foot.y-size*.87,64,"♥",29,CORAL)
	elif lit:
		hotel_pose(id,"lantern",point.x,point.y,size,id%2==1)
	elif not mine and absf(cos(phase_for(who)))>.24:
		var u=phase_for(who)
		walk_to(who,point,size,96.*(1.+sin(u)),cos(u)<0,false)
	else:
		shadow_at(point,size*.28)
		paint_actor(Crew.resting(id,tick),point-Vector2(0,(Crew.FEET[id]-.5+(.076 if FRIENDS.HOME[id]!=0 else 0.))*size),size,path_left if mine else false)
	if not mine and not guest: target("meetPal"+str(id),point.x-size*.34,point.y-size*.73,size*.68,size*.74)
