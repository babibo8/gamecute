extends "res://game/district_ui.gd"

const PARK_VIEW="星光游乐园"
const VOW_VIEW="湖畔婚礼"
const ATTRACTIONS=preload("res://assets/village/rides.png")
const BOARDWALK=preload("res://assets/village/park.png")
const ARCHWAY=preload("res://assets/village/vows.png")
const MOTIFS=[Rect2(33,25,568,559),Rect2(634,36,608,584),Rect2(69,642,497,579),Rect2(598,689,653,488)]
var wedding_start=-20.
var park_started=0.
var ride_kind=0
var ride_guests=[]
var park_note=""

func panel_bounds():
	if panel in [PARK_VIEW,VOW_VIEW]: return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func dialog():
	match panel:
		PARK_VIEW: draw_boardwalk()
		VOW_VIEW: draw_vows()
		_: super.dialog()

func draw_promenade():
	super.draw_promenade()
	button("parkRides",717,22,168,50,"星光游乐园",WINE,WHITE,19)

func draw_bonds():
	var footer=super.draw_bonds()
	var who=pair_ids[0]
	var mate=pair_ids[1]
	if g.ties.couple(who,mate):
		var date=g.ties.wed_day(who,mate)
		button("vows",1060,163,247,52,"重温婚礼  ·  第 %d 天"%date if date else "筹备湖畔婚礼",WINE,WHITE,18)
	return footer

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	if panel==PROMENADE and id=="parkRides":
		panel=PARK_VIEW
		park_started=tick
		ride_kind=0
		park_note=""
		gather_riders()
		return
	if panel==VILLAGE_DESK and id=="vows":
		panel=VOW_VIEW
		wedding_start=tick if g.ties.wed_day(pair_ids[0],pair_ids[1]) else -20.
		park_note=""
		return
	if panel==VOW_VIEW:
		match id:
			"signVows":
				var a=pair_ids[0]
				var b=pair_ids[1]
				if g.ties.wed_day(a,b): return
				if a not in available() or b not in available():
					park_note="请等双方在本区空闲时再来"
					return
				if g.coins<120:
					park_note="婚礼需要 120 金币"
					return
				if not g.ties.couple(a,b): return
				g.coins-=120
				g.ties.weddings.append([a,b,g.day])
				g.estate.record_memory(g,a,b,"在湖畔花园举办婚礼")
				g.town.log_entry(g.day,"湖畔婚礼 −120")
				g.save()
				wedding_start=tick
				g.chimes.ding([523,659,784,1047,1319])
			"closeVows": open_guide(0)
			"repeatVows": wedding_start=tick
		return
	if panel==PARK_VIEW:
		match id:
			"closePark": panel=PROMENADE
			"chooseWheel","chooseTrain":
				ride_kind=int(id=="chooseTrain")
				park_note=""
				park_started=tick
				gather_riders()
			"openRide":
				var h=Inn.register(g,indoor)
				var k=ride_kind
				var cost=Holiday.BUILD[k]
				if k not in h.get("rides",[]):
					if g.coins<cost:
						park_note="还差 %d 金币"%(cost-g.coins)
						return
					g.coins-=cost
					if not h.has("rides"): h.rides=[]
					h.rides.append(k)
					Inn.ledger(h,g.day)[3]+=cost
					g.estate.hotel_entry(g.day,0,cost)
					g.town.log_entry(g.day,Holiday.RIDES[k]+"建设 −%d"%cost)
					park_note="已建成，现在可以检票了"
				else:
					gather_riders()
					park_started=tick
					var result=Holiday.take_ride(g,h,k)
					if result>0: Inn.ledger(h,g.day)
					park_note="今日票房 +%d 金币"%result if result>0 else ("今日已检票，免费重温" if result<0 else "本地伙伴免费乘坐")
				g.chimes.ding([523,659,784])
				g.save()
		return
	super.act(id)

func gather_riders():
	ride_guests=[]
	for a in lodge_data().guests:
		if Holiday.can_ride(g,a): ride_guests.append(a.who)
	for who in available():
		if who not in ride_guests: ride_guests.append(who)

func emblem(k,point,width,angle=0.):
	var region=MOTIFS[k]
	var size=region.size*(width/region.size.x)
	draw_set_transform(point,angle)
	draw_texture_rect_region(ATTRACTIONS,Rect2(-size*.5,size),region)
	draw_set_transform(Vector2.ZERO)

func draw_boardwalk():
	var h=lodge_data()
	var elapsed=tick-park_started
	var built=ride_kind in h.get("rides",[])
	draw_texture_rect(BOARDWALK,Rect2(0,0,1440,810),false)
	var phase=elapsed*(.19 if ride_kind==0 else .09)
	var hub=Vector2(720,312) if ride_kind==0 else Vector2(925,339)
	var radius=203. if ride_kind==0 else 151.
	shadow_at(hub+Vector2(0,1.34*radius),radius*.96)
	emblem(1,hub+Vector2(0,radius*.565),radius*1.65)
	emblem(0,hub,radius*2.07,phase)
	var cabins=12 if ride_guests.size()>10 else 10
	for j in cabins:
		var angle=j*TAU/cabins+phase
		var hinge=hub+Vector2(cos(angle),sin(angle))*radius
		var width=radius*(.43 if cabins==12 else .46)
		var seat=hinge+Vector2(1.7*sin(2.*phase+angle),width*.53)
		emblem(2,seat,width)
		if built and ride_kind==0 and j<ride_guests.size():
			var pic=Crew.resting(ride_guests[j],tick+j*.27)
			paint_actor(pic,seat+Vector2(0,width*.025),width*.73,j>=5)
			# The lower sill sits in front of each passenger.
			var crop=MOTIFS[2]
			var height=crop.size.y*width/crop.size.x
			draw_texture_rect_region(ATTRACTIONS,Rect2(seat.x-width*.5,seat.y+height*.2,width,height*.3),Rect2(crop.position+Vector2(0,crop.size.y*.7),Vector2(crop.size.x,crop.size.y*.3)))
	dot(hub.x,hub.y,14,GOLD)
	dot(hub.x,hub.y,9,FACE)
	var scale_train=1. if ride_kind==1 else .62
	var x=fposmod(548.+elapsed*64.,2320.)-105.
	if ride_kind==1:
		# Start at the platform, coast out and brake for a five-second stop.
		var q=fposmod(elapsed+10.,25.)
		x=lerpf(-170.,1010.,smoothstep(0.,10.,q)) if q<10. else 1010.+1510.*smoothstep(15.,25.,q)
	var y=682.
	for j in 50:
		var left=j*31.
		line(left,y-15,left-10,y+7,Color("70452e"),10.)
	for hrail in [y-14,y]:
		line(0,hrail,1440,hrail,Color("573833"),6.)
		line(0,hrail-2,1440,hrail-2,Color("f4c785"),2.)
	var bob=sin(tick*5.1)*1.1
	for j in (4 if ride_guests.size()>9 else 3):
		var cx=x-(221.+j*207.)*scale_train
		var cy=y-75.*scale_train+bob
		draw_texture_rect_region(FLORAL,Rect2(cx-105.*scale_train,cy-75.*scale_train,210.*scale_train,150.*scale_train),CUTS[5])
		for slot in 3:
			var n=j*3+slot
			if ride_kind!=1 or not built or n>=ride_guests.size(): continue
			var who=ride_guests[n]
			paint_actor(Crew.resting(who,tick+n*.24),Vector2(cx+(slot-1)*53.,cy-18),68.,slot==1)
	emblem(3,Vector2(x,y-91.*scale_train+bob),251.*scale_train)
	for j in 7:
		var u=fposmod(tick*.78+j/7.,1.)
		dot(x+(74.-u*104.+6.*sin(j+u*4.))*scale_train,y-(165.+u*96.)*scale_train,(7.+14.*u)*scale_train,Color(1.,.99,.93,.55*(1.-u)))
	button("closePark",25,24,170,50,"‹  回度假村",FACE,INK,19)
	rect(460,22,520,54,25,FACE,GOLD,2,4)
	word(460,49,520,"星光游乐园   ·   "+("营业中" if built else "建设预览")+"   ·   %d 金币"%g.coins,20,WINE)
	for i in 2: button(["chooseWheel","chooseTrain"][i],35+i*212,721,201,57,Holiday.RIDES[i],TEAL if i==ride_kind else FACE,WHITE if i==ride_kind else INK,20)
	var price=Holiday.TICKET[ride_kind]
	var note="每日每项检票一次   ·   外来旅客每位 %d 金币"%price
	if not built: note="每栋酒店独立建设，建成后可邀请旅客乘坐"
	rect(467,721,556,57,25,FACE,GOLD,2)
	word(467,750,556,park_note if park_note else note,18,INK)
	var caption="建设   ·   %d 金币"%Holiday.BUILD[ride_kind]
	if built: caption="检票发车" if ride_kind else "检票乘坐"
	button("openRide",1043,721,354,57,caption,WINE,WHITE,20)

func draw_vows():
	var a=pair_ids[0]
	var b=pair_ids[1]
	var date=g.ties.wed_day(a,b)
	var u=maxf(0.,tick-wedding_start) if date else 0.
	draw_texture_rect(ARCHWAY,Rect2(0,0,1440,810),false)
	for j in 2:
		var who=pair_ids[j]
		var sign=1.-j*2
		var t=smoothstep(0.,3.,u)
		var foot=Vector2(720.-sign*(355.-247.*t),643.+15.*t)
		if u<3. and date: walk_to(who,foot,344.,247.*t,j==1,false)
		else:
			var f=smoothstep(3.,4.2,u)*(1.-smoothstep(6.2,7.1,u))
			shadow_at(foot,96.)
			var tex=Crew.frame(who,"cuddle",roundi(f*6.)) if f>0 else Crew.resting(who,tick*.78)
			paint_actor(tex,foot-Vector2(0,(Crew.FEET[who]-.5+(.076 if FRIENDS.HOME[who]!=0 else 0.))*344.),344.,j==1)
	if u>3.:
		party_sky(1)
		for j in 3:
			var t=fposmod(u*.48+j*.33,1.)
			word(691+43*sin(t*5.+j),349.-t*118.,58,"♥",23+4*j,CORAL)
	button("closeVows",25,23,166,50,"‹  精灵关系",FACE,INK,19)
	rect(396,20,648,60,28,FACE,GOLD,3,5)
	word(396,50,648,FRIENDS.NAMES[a]+"   ♥   "+FRIENDS.NAMES[b]+("     ·     第 %d 天结婚"%date if date else "    ·    湖畔婚礼"),25,WINE)
	if date:
		button("repeatVows",529,715,382,59,"重温仪式",WINE,WHITE,21)
	else:
		rect(213,712,631,61,28,FACE,GOLD,2)
		word(213,743,631,park_note if park_note else "两位伙伴在本区空闲即可举行婚礼",19,BROWN)
		button("signVows",865,712,369,61,"举办婚礼   ·   120 金币",WINE,WHITE,21)
