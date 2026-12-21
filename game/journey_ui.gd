extends "res://game/city_ui.gd"

const Journal=preload("res://game/journey.gd")
const PLATFORM_ART=preload("res://assets/journey/station.png")
const GIFTS_ART=preload("res://assets/journey/gifts.png")
const SHELF_ART=preload("res://assets/journey/home.png")
const JOURNAL="旅行手帐"
const POST_RED=Color("923e39")
const HEADS=["同行中","明信片","收藏架"]
const VOICES=[
	["山路上飘着草莓的香味。","摊主多送了一颗，刚好一人一半。"],
	["鲸鲨从头顶慢慢游过去，","我们都忘了要按快门。"],
	["摩天轮升到最高的那一刻，","我们找到了公寓的屋顶！"]]
var journal_from=""
var journal_tab=0
var journal_line=0
var journal_page=0
var journal_owner=0
var journal_turn=false
var journal_reveal=-10.
var journal_watched=[]
var journal_time=0.

func bar():
	super.bar()
	if (compact and not shortcuts) or g.visiting or g.building or watch_id>=0 or not g.trains.unlocked(g): return
	var n=g.journey.unread()
	var label="旅行手帐  ›"
	if n>0: label="明信片   "+str(n)
	if g.journey.active()>=0: label="结伴旅行中  ›"
	button("tripJournal",26,414 if compact else 354,174,49,label,POST_RED,WHITE,18)

func letter():
	super.letter()
	var n=g.journey.unread()
	button("tripMail",660,163,237,43,"旅行明信片"+("  ·  %d 封未读"%n if n else ""),POST_RED,WHITE,18)

func draw_resident(p,scale_factor):
	var i=p.level-suite_base
	if not g.visiting and i>=0 and i<stories.size() and stories[i].visible and not p.sharing and g.journey.shelves[p.id]:
		var point=suite_to_screen(Vector3(-4.53,i*Suite.HEIGHT+3.52,-1.64))
		var w=scale_factor*2.9
		rect(point.x-w*.5,point.y,w,scale_factor*.14,3,Color("b27143"),INK,1)
		for z in 3:
			if g.journey.shelves[p.id]&(1<<z):
				draw_keepsake(z,point+Vector2((z-1)*w*.306,-.15*w),w*.33)
	super.draw_resident(p,scale_factor)

func draw_room():
	super.draw_room()
	if in_apartment() and not g.visiting and watch_id<0 and not overview and not diary_open and not suite_edit:
		var id=g.layout.plots[indoor][3][level_index][Flats.TENANT]
		if id>=0 and g.journey.shelves[id]:
			button("tripShelf"+str(id),28,148,197,44,"旅行收藏  ›",POST_RED,WHITE,18)

func dispatch_board(service,l,trip,route,i):
	super.dispatch_board(service,l,trip,route,i)
	if g.journey.plans[i] or g.journey.rides[i]:
		button("tripBoard",1088,721,289,43,"跟随这趟旅行  ›",POST_RED,WHITE,18)

func journal_open(tab):
	journal_from=panel
	panel=JOURNAL
	journal_line=maxi(0,g.journey.active())
	journal_owner=maxi(0,g.journey.shelves.find_custom(func(n):return n>0))
	journal_watched=[]
	journal_switch(tab)
	buttons.clear()

func journal_switch(tab):
	journal_tab=tab
	journal_turn=false
	if tab==1:
		journal_page=maxi(0,g.journey.cards.find_custom(func(row):return not row[7]))
		if g.journey.cards: journal_owner=g.journey.cards[journal_page][3]
	if tab==2: journal_reveal=tick

func journey_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: act("journalBack")
		elif e.keycode==KEY_SPACE and journal_tab==0: act("journalSpeed")
		elif e.keycode==KEY_LEFT: act("journalPrev")
		elif e.keycode==KEY_RIGHT: act("journalNext")
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT: act("journalBack")
		elif e.button_index==MOUSE_BUTTON_LEFT and not e.double_click:
			var id=at(e.position)
			if id: act(id)

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	var j=g.journey
	if id in ["tripJournal","tripMail","tripBoard"] or id.begins_with("tripShelf"):
		if id.begins_with("tripShelf"):
			journal_open(2)
			journal_owner=int(id.trim_prefix("tripShelf"))
		elif id=="tripBoard":
			journal_open(0)
			journal_line=rail_index
		else: journal_open(1 if id=="tripMail" or (j.cards and j.active()<0) else 0)
		return
	if panel!=JOURNAL:
		super.act(id)
		return
	match id:
		"journalBack": panel=journal_from
		"journal0","journal1","journal2": journal_switch(int(id.right(1)))
		"journalSpeed": g.speed=(g.speed+1)%4
		"journalLine0","journalLine1","journalLine2":
			journal_line=int(id.right(1))
			journal_watched=[]
		"journalNext","journalPrev":
			var d=1 if id=="journalNext" else -1
			if journal_tab==1 and j.cards:
				journal_page=posmod(journal_page+d,j.cards.size())
				journal_turn=false
				journal_owner=j.cards[journal_page][3]
			elif journal_tab==2:
				journal_owner=posmod(journal_owner+d,FRIENDS.COUNT)
				journal_reveal=tick
		"journalRead":
			if not j.cards: return
			journal_turn=not journal_turn
			if journal_turn and not j.cards[journal_page][7]:
				j.cards[journal_page][7]=true
				g.chimes.ding([659,784])
				g.save()
		"journalHost","journalFriend":
			var card=j.cards[journal_page]
			journal_owner=card[3 if id=="journalHost" else 4]
			journal_switch(2)
		"journalRail":
			panel=""
			super.act("lineOpen")
		"journalCity":
			panel=""
			city_open((g.day-1)%3)
		_:
			if id.begins_with("showOwner"):
				journal_owner=int(id.trim_prefix("showOwner"))
				journal_reveal=tick
	buttons.clear()
	queue_redraw()

func _process(dt):
	super._process(dt)
	if panel!=JOURNAL or journal_tab!=0: return
	if g.speed:
		journal_time+=dt
		city_clock+=dt
	var j=g.journey
	var r=j.rides[journal_line]
	if r:
		var trip=g.trains.trips[journal_line]
		journal_watched=[g.day,trip.start,r[2],r[0],r[1]]
	elif journal_watched:
		# Multiple trains can arrive in one frame. Follow the pair on screen.
		var index=j.cards.find_custom(func(c):return c.slice(0,5)==journal_watched)
		journal_watched=[]
		if index<0: return
		var card=j.cards[index]
		journal_switch(2 if card[6] else 1)
		journal_page=index
		journal_owner=card[3] if card[6]!=2 else card[4]
		g.chimes.ding([523,659,784,1047])

func _draw():
	if panel!=JOURNAL:
		super._draw()
		return
	buttons.clear()
	var j=g.journey
	draw_rect(Rect2(0,0,1440,810),SEA)
	match journal_tab:
		0: journal_live(j)
		1: journal_mail(j)
		2: journal_shelf(j)
	button("journalBack",28,22,146,50,"‹  返回",FACE,INK,20)
	rect(410,15,620,66,27,Color("402522e3"),GOLD,2,6)
	for i in 3:
		var title=HEADS[i]
		if i==1 and j.unread(): title+="  "+str(j.unread())
		button("journal"+str(i),420+i*203,24,194,45,title,FACE if i==journal_tab else TEAL,INK if i==journal_tab else WHITE,19)
	if journal_tab==0:
		var m=floori(g.hour*60.)
		button("journalSpeed",1176,22,236,49,"%d 日   %02d:%02d    %s"%[g.day,m/60,m%60,["暂停","1×","3×","8×"][g.speed]],TEAL,WHITE,19)

func draw_keepsake(z,center,size):
	draw_texture_rect_region(GIFTS_ART,Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(z*724,0,724,724))

func journal_actor(who,foot,size,tex,flip=false,offset=0.):
	var lift=0. if FRIENDS.HOME[who]==0 else 8.+4.*sin((journal_time*2. if journal_tab==0 else 0.)+who)
	shadow_at(foot,size*.245)
	paint_actor(tex,foot+Vector2(offset,.5-Crew.FEET[who])*size-Vector2(0,lift),size,flip)

func journal_live(j):
	var i=journal_line
	var q=j.plans[i]
	var r=j.rides[i]
	var phase="等待相约"
	var info="开通前往景点的班次，精灵会在发车前 40 分钟相约。"
	var title=Transit.NAMES[i]
	var z=g.trains.ends(i)[1]
	var now=g.hour*60.
	draw_texture_rect(PLATFORM_ART,Rect2(0,0,1440,600),false)
	if q:
		title=FRIENDS.NAMES[q[2]]+"  &  "+FRIENDS.NAMES[q[3]]
		var left=q[0]-now
		phase="相约出发" if left>27 else "排队买票"
		info="每人往返 %d 金币    ·    %02d:00 发车时付款"%[Transit.FARES[g.trains.lines[i].fare],q[0]/60]
		draw_queue(q,left)
	elif r:
		title=FRIENDS.NAMES[r[0]]+"  &  "+FRIENDS.NAMES[r[1]]
		var trip=g.trains.trips[i]
		var age=now-trip.start
		if age<60. or age>=120.:
			phase="去程" if age<60. else "返程"
			var eta=trip.start+180
			info="两张往返票已结算   ·   预计 %02d:%02d 回家"%[eta/60,eta%60]
			line_landscape(g.trains.ends(i),trip,int(age))
			rect(0,417,1440,158,0,Color("0d3142"))
			paint_actor(Crew.resting(r[0],journal_time),Vector2(281,491),128.)
			paint_actor(Crew.resting(r[1],journal_time),Vector2(1159,491),128.,true)
			var talk="房东会喜欢我们的合影吗？" if age>=120. else "等到站了，我们一起拍张照片吧！"
			rect(408,460,624,68,30,FACE,GOLD,2,5)
			word(416,493,608,talk,23,INK)
		else:
			draw_texture_rect(VIEWS[z],Rect2(0,-16,1440,613),false)
			if z==2: wheel_scene()
			elif z==1: tank_scene()
			else: snowfall(0,0,1440,431,70)
			if age<86.:
				draw_photo_pair(r[0],r[1],r[4],Vector2(710,511),305.,journal_time)
			else:
				for n in 2:
					var who=r[n]
					var pose=Crew.patrol(who,journal_time+n*2.,288.)
					var pos=Vector2(527+n*321+pose[1],507+24*n)
					journal_actor(who,pos,288.,pose[0],pose[2],pose[3])
			if age<86.:
				phase="准备合影" if age<Journal.PHOTO else "合影留念"
				info="靠近一点，我们一起说茄子！" if r[4]<0 else "合影已拍好，回家后会寄给房东。"
				var flash=clampf(1.-absf(age-Journal.PHOTO)/1.3,0.,1.)
				if flash>0.: draw_rect(Rect2(0,0,1440,573),Color(WHITE,.62*flash))
				for side in [-1.,1.]:
					for up in [-1.,1.]:
						var p=Vector2(710+side*396,328+up*204)
						draw_line(p,p-Vector2(0,up*57),WHITE,5.,true)
						draw_line(p,p-Vector2(side*57,0),WHITE,5.,true)
			else:
				phase="纪念品小铺"
				info="先逛一逛，看看有没有喜欢的纪念品。" if r[5]<0 else gift_note(r[0],r[1],r[5],z)
				rect(1110,213,254,318,23,FACE,GOLD,3,8)
				draw_keepsake(z,Vector2(1238,335),210.)
				word(1117,457,240,Journal.GIFTS[z],19,POST_RED)
				word(1117,498,240,"%d 金币"%Journal.PRICES[z],19)
	else:
		if not g.trains.unlocked(g): info="第二卷通车后，开通前往景点的线路即可结伴旅行。"
		elif not g.city.active(g,z): info="目的地尚未营业，先把"+City.TITLE[z]+"开起来吧。"
		elif not g.trains.lines[i].level: info="请先在铁路局开通"+title+"，或选择其他线路。"
		elif not g.trains.installed(g): info="请在铁路局恢复换乘站。"
		elif not g.trains.lines[i].frequency: info="请在铁路局开启自动班次。"
		else: info="发车前 40 分钟相约。需要两位空闲旅客、足够的车费和门票。"
		if g.trains.unlocked(g): button("journalRail",1082,474,286,59,"前往铁路局  ›",TEAL,WHITE)
		button("journalCity",785,474,278,59,"城市旅游  ›",FACE,INK)
	rect(0,575,1440,235,0,SEA)
	line(0,575,1440,575,GOLD,4.)
	for k in 3:
		var status="排队中" if j.plans[k] else "旅行中" if j.rides[k] else "候车"
		button("journalLine"+str(k),34+k*253,595,236,48,Transit.NAMES[k]+"   ·   "+status,PAPER_GOLD if i==k else TEAL,INK if i==k else WHITE,18)
	word(826,619,568,City.TITLE[z]+"    /    "+phase,22,FACE)
	rect(30,666,1380,120,26,FACE,GOLD,2)
	word(52,726,396,title,27,POST_RED)
	line(463,691,463,761,GOLD,2)
	word(478,726,901,info,21,INK)

func draw_queue(q,left):
	var f=clampf((40.-left)/40.,0.,1.)
	for n in 2:
		var who=q[n+2]
		var u=clampf((f-.08-n*.11)/.52,0.,1.)
		var edge=minf(u,1.-u)
		var eased=(edge*edge/.24 if edge<.12 else edge-.06)/.88
		u=eased if u<.5 else 1.-eased
		var foot=Vector2(816+n*246-443*u,510+n*36)
		var size=254.
		var tex=Crew.resting(who,journal_time)
		var shift=0.
		var flip=false
		if u<=0.:
			var turn=clampf((f-n*.11)/.08,0.,1.)
			var frame=roundi(turn*(Crew.COUNTS.turn-1))
			tex=Crew.frame(who,"turn",frame)
			flip=true
			shift=Crew.turn_shift(who,frame)
		elif u<1.:
			flip=true
			tex=Crew.frame(who,"move",Crew.step_index(who,u,443.,size,7.6))
			shift=Crew.PIVOT_X[who]
		else:
			var elapsed=f-.60-n*.11
			if elapsed<.055:
				var frame=roundi((1.-elapsed/.055)*(Crew.COUNTS.turn-1))
				flip=true
				tex=Crew.frame(who,"turn",frame)
				shift=Crew.turn_shift(who,frame)
			else: tex=Crew.cycle(who,"checkin",clampf((elapsed-.055)*3.,0.,1.))
		journal_actor(who,foot,size,tex,flip,shift)
	var msg=FRIENDS.NAMES[q[3]]+"，一起去"+City.TITLE[q[1]]+"吧！"
	if f>.27: msg="好呀！我来排队，你选靠窗的位置。"
	if f>.68: msg="两张去"+RAIL_ZONES[q[1]]+"的往返票，谢谢！"
	rect(533,127,559,65,28,FACE,GOLD,2,7)
	word(540,158,545,msg,22)

func draw_photo_pair(a,b,pose,center,size,time):
	for n in 2:
		var who=a if n==0 else b
		var foot=center+Vector2((n-.5)*size*.69,0)
		var tex=Crew.resting(who,time) if pose<0 else Crew.frame(who,["cheer","link","lantern"][pose],[9,6,11][pose])
		journal_actor(who,foot,size,tex,n==1)

func gift_note(a,b,mask,z):
	if mask<=0: return "这次只带走了合影，留点零钱下次再来。"
	var buyers="两人各" if mask==3 else FRIENDS.NAMES[a if mask==1 else b]
	return buyers+"花了 %d 金币，买了%s。"%[Journal.PRICES[z],Journal.GIFTS[z]]

func journal_mail(j):
	draw_texture_rect(SHELF_ART,Rect2(0,0,1440,810),false,Color("9a8580"))
	rect(95,108,1250,568,19,Color("fff3da"),GOLD,4,14)
	if not j.cards:
		word(162,360,1116,"信箱里还没有旅行明信片",31,POST_RED)
		word(162,425,1116,"两位伙伴一起入园、拍照并返站后，就会寄来第一封信。",22,BROWN)
		button("journal0",565,506,310,58,"查看同行计划  ›",TEAL,WHITE)
		return
	var c=j.cards[journal_page]
	var z=c[2]
	var a=c[3]
	var b=c[4]
	var signature=FRIENDS.NAMES[a]+"  &  "+FRIENDS.NAMES[b]
	if not journal_turn:
		var src=VIEWS[z].get_size()
		var crop=Vector2(src.x,src.x*457./1178.)
		draw_texture_rect_region(VIEWS[z],Rect2(131,134,1178,457),Rect2((src-crop)*.5,crop))
		draw_photo_pair(a,b,c[5],Vector2(720,558),355.,0.)
		rect(154,155,232,49,22,HUE[z],FACE,2)
		word(154,179,232,City.TITLE[z],23,WHITE)
		word(135,630,537,signature,28,POST_RED,HORIZONTAL_ALIGNMENT_LEFT)
		word(666,630,624,"第 %d 天    ·    %02d:%02d 出发    ·    "%[c[0],c[1]/60,c[1]%60]+("已读" if c[7] else "有新留言"),20,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		line(853,157,853,625,GOLD,2.)
		word(161,193,600,"亲爱的房东，",30,POST_RED,HORIZONTAL_ALIGNMENT_LEFT)
		var lines=VOICES[z].duplicate()
		lines.append(gift_note(a,b,c[6],z))
		lines.append(["下次也一起去吧。","这张照片，留给房东收藏。","等我们回来，讲给你听。"][c[5]])
		for k in lines.size():
			var y=286+62*k
			line(160,y+27,791,y+27,Color("e5c599"),1.4)
			word(164,y,635,lines[k],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(154,582,621,signature,25,POST_RED,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_icon(Layout.SIGHT+z,Rect2(1106,145,170,166))
		draw_arc(Vector2(1058,246),63,0.,TAU,64,POST_RED,3.,true)
		draw_arc(Vector2(1058,246),56,0.,TAU,64,POST_RED,1.,true)
		word(1003,246,110,"第 %d 天"%c[0],17,POST_RED)
		word(884,364,411,City.TITLE[z]+"   ·   寄往雪松公寓",21)
		word(884,420,411,"房东  收",27,POST_RED)
		button("journalHost",923,485,333,55,"看"+FRIENDS.NAMES[a]+"的收藏",TEAL,WHITE,19)
		button("journalFriend",923,554,333,55,"看"+FRIENDS.NAMES[b]+"的收藏",TEAL,WHITE,19)
	button("journalPrev",99,710,211,56,"‹  上一封",FACE,INK)
	word(324,740,182,"%d / %d"%[journal_page+1,j.cards.size()],21,WHITE)
	button("journalRead",516,704,407,65,"看看合影" if journal_turn else "翻面读信",POST_RED,WHITE,23)
	word(928,740,199,"保留最近 36 封",18,WHITE)
	button("journalNext",1132,710,211,56,"下一封  ›",FACE,INK)

func journal_shelf(j):
	var who=journal_owner
	var mask=j.shelves[who]
	draw_texture_rect(SHELF_ART,Rect2(0,0,1440,600),false)
	var elapsed=tick-journal_reveal
	var owned=0
	for z in 3:
		var x=536+z*313
		var has=mask&(1<<z)
		if has:
			owned+=1
			var f=smoothstep(.06*z,.68+.06*z,elapsed)
			shadow_at(Vector2(x,470),96.*f)
			draw_keepsake(z,Vector2(x,353-65*(1.-f)),239.*f)
			if f>.8: sparkle(x+71.,269.,7.+sin(tick*3.+z)*4.,WHITE)
		else:
			for n in 12:
				draw_arc(Vector2(x,358),83,n*TAU/12.,(n+.65)*TAU/12.,7,Color(1.,.96,.79,.72),3.,true)
			word(x-86,359,172,"未收藏",20,FACE)
		rect(x-131,492,262,50,19,FACE,GOLD,2,5)
		word(x-130,517,260,Journal.GIFTS[z] if has else City.TITLE[z],19,HUE[z])
	var tex=Crew.cycle(who,"cheer",elapsed*.5) if elapsed<2. and owned else Crew.resting(who,tick)
	journal_actor(who,Vector2(253,517),279.,tex)
	word(54,640,492,FRIENDS.NAMES[who]+"的收藏架   ·   %d / 3"%owned,26,FACE)
	word(555,640,830,"精灵会在景点买下还没收藏的纪念品，回家后自动摆好。",19,FACE)
	button("journalPrev",25,710,115,55,"‹ 上一位",FACE,INK,17)
	for id in FRIENDS.COUNT:
		var x=154+76*id
		rect(x,684,71,101,16,FACE if id==who else TEAL,GOLD if id==who else TEAL,2)
		target("showOwner"+str(id),x,684,71,101)
		paint_actor(Crew.resting(id,tick),Vector2(x+36,723),73.)
		word(x,768,71,FRIENDS.NAMES[id],15,INK if id==who else WHITE)
		if j.shelves[id]: dot(x+62,695,5.,PAPER_GOLD)
	button("journalNext",1304,710,112,55,"下一位 ›",FACE,INK,17)
