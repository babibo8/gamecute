extends "res://game/line_ui.gd"

const City=preload("res://game/city.gd")
const TOKENS=preload("res://assets/city/tokens.png")
const VIEWS=[preload("res://assets/city/berry.png"),preload("res://assets/city/reef.png"),preload("res://assets/city/cloud.png")]
const HUE=[Color("ac4045"),Color("13677a"),Color("785280")]
const CITY="旅游城"
const CITY_TIPS=["摘下三颗发光的草莓","点三群小鱼，撒下鱼食","点亮三个不同的座舱"]
const CHAT=[["还想给邻居带一份！","奶油沾到胡子上啦。","闻到草莓的香味了吗？"],["它朝我游过来啦！","嘘，鲸鲨在打盹。","想把这片蓝记下来。"],["我看到自己的家啦！","下一圈坐粉色的吧。","云朵尝起来会甜吗？"]]
const WHEEL=Vector2(358,252)
var city_z=0
var city_from=""
var city_book=false
var city_confirm=false
var city_msg=""
var city_until=0.
var city_hit=[[],[],[]]
var city_day=0
var city_party=-10.
var city_who=-1
var city_cheer=-10.
var city_feed=Vector2.ZERO
var city_feed_time=-10.
var city_clock=0.

func bar():
	super.bar()
	if not g.visiting and not g.building and watch_id<0 and (not compact or shortcuts):
		button("cityOpen",26,(354 if g.trains.unlocked(g) else 295) if compact else (295 if g.trains.unlocked(g) else 235),174,48,"城市旅游  ›",HUE[(g.day-1)%3],WHITE,19)

func dialog():
	super.dialog()
	if panel=="世界地图" and not g.visiting and not editing and not folded and overlay=="" and watch_id<0 and tool<0:
		button("cityOpen",25,150 if g.trains.unlocked(g) else 93,157,46,"城市旅游",HUE[g.layout.zone],WHITE,19)

func visit_item(j):
	if j>=0 and g.layout.plots[j][0] in range(Layout.SIGHT,Layout.GROUND):
		if not g.visiting: city_open(g.layout.plots[j][1])
	else: super.visit_item(j)

func city_open(z):
	city_from=panel
	if panel=="世界地图": end_chat(3.6)
	panel=CITY
	city_select(z)
	buttons.clear()

func city_select(z):
	city_z=z
	city_book=false
	city_confirm=false
	city_until=0.
	city_cheer=-10.
	city_party=-10.
	city_feed_time=-10.

func city_notice(msg):
	city_msg=msg
	city_until=tick+3.3

func city_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: act("cityBack")
		if e.keycode==KEY_SPACE: act("cityTime")
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT: act("cityBack")
		elif e.button_index==MOUSE_BUTTON_LEFT and not e.double_click:
			var id=at(e.position)
			if id: act(id)

func act(id):
	if id=="cityOpen" and not g.visiting:
		city_open(g.layout.zone if panel=="世界地图" else (g.day-1)%3)
		return
	if panel!=CITY:
		super.act(id)
		return
	if g.visiting or (city_confirm and id not in ["cityBack","cityYes"]): return
	var z=city_z
	var c=g.city
	match id:
		"cityBack":
			if city_confirm: city_confirm=false
			elif city_book: city_book=false
			else: panel=city_from
		"city0","city1","city2": city_select(int(id.right(1)))
		"cityTime": g.speed=(g.speed+1)%4
		"cityMap":
			open_world()
			region(z)
			var j=c.plot(g,z)
			if j>=0: center_plot(j)
			else:
				editing=true
				shelf=5
				tool=Layout.SIGHT+z
		"cityBuild": city_confirm=true
		"cityYes":
			city_confirm=false
			city_notice(c.open_site(g,z))
		"cityPrice":
			c.tariff[z]=(c.tariff[z]+1)%4
			city_notice("票价越低，旅行团越大。新价格从下次入园起生效。")
			g.save()
		"cityBook": city_book=not city_book
		_:
			if id.begins_with("sightPet"):
				city_who=int(id.trim_prefix("sightPet"))
				city_cheer=tick
				g.chimes.ding([659,784])
			elif id.begins_with("sightHit") and c.active(g,z) and c.stamp[z]!=g.day:
				var n=int(id.right(1))
				if n in city_hit[z]: return
				if z==1:
					city_feed=buttons[id].get_center()
					city_feed_time=city_clock
				city_hit[z].append(n)
				var count=city_hit[z].size()
				g.chimes.ding([[523],[659],[784,988,1047]][count-1])
				if count==3 and c.collect(g,z):
					city_party=city_clock
					city_notice("三枚纪念章集齐！今天全城人气提升" if c.stamp.min()==g.day else "获得"+City.BADGE[z]+"纪念章，今天这里人气提升")
	buttons.clear()
	queue_redraw()

func _process(dt):
	super._process(dt)
	if panel==CITY and g.speed>0: city_clock+=dt

func _draw():
	if panel!=CITY:
		super._draw()
		return
	if city_day!=g.day:
		city_day=g.day
		city_hit=[[],[],[]]
	buttons.clear()
	var c=g.city
	var z=city_z
	var active=c.active(g,z)
	var grade=c.level[z]
	var hue=HUE[z]
	draw_texture_rect(VIEWS[z],Rect2(0,-19,1440,613),false)
	var night=1.-smoothstep(5.,8.,g.hour)+smoothstep(17.,20.,g.hour)
	draw_rect(Rect2(0,0,1440,574),Color(.12,.06,.28,night*.34))
	match z:
		0: market_scene()
		1: tank_scene()
		2: wheel_scene()
	if z==2 and active and night>.3:
		for j in 44:
			sparkle(53.+(j*179)%893,94.+(j*43)%225,1.+2.*absf(sin(city_clock*1.6+j)),Color(WHITE,night))
	if active and (city_clock-city_party<2.8 or (z==2 and night>.7 and c.theme(g.day,z))):
		celebrate_city()
	draw_city_cast(z,active)
	button("cityBack",25,23,125,50,"‹  返回",FACE,INK,20)
	button("cityMap",161,23,144,50,"地图选址" if c.plot(g,z)<0 else "查看建筑",hue,WHITE,18)
	rect(384,15,672,69,30,Color("442730dc"),GOLD,2,7)
	for i in 3:
		var x=396+218*i
		button("city"+str(i),x,24,213,48,City.TITLE[i],FACE if z==i else HUE[i],HUE[i] if z==i else WHITE,20)
		if c.stamp[i]==g.day: sparkle(x+188,48,11.,GOLD)
	rect(1110,23,136,50,23,FACE,GOLD,2)
	icon("coin",1134,48)
	word(1152,48,86,str(g.coins),18)
	var m=floori(g.hour*60.)
	button("cityTime",1258,23,156,50,"%02d:%02d   %s"%[m/60,m%60,["暂停","1×","3×","8×"][g.speed]],hue,WHITE,19)
	rect(0,573,1440,237,0,hue)
	rect(0,572,1440,5,0,PAPER_GOLD)
	var focus=(g.day-1)%3
	word(26,606,374,"第 %d 天   ·   今日主题   %s"%[g.day,City.FEATURE[focus]],19,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	var hint="开园后可以参加集章活动"
	if active:
		hint=CITY_TIPS[z]+"   %d / 3"%city_hit[z].size()
		if c.stamp[z]==g.day: hint=City.BADGE[z]+"章已收集   ·   今日集章 %d / 3"%c.stamp.count(g.day)
	if city_book: hint=c.advice(g,z)
	word(410,606,611,city_msg if tick<city_until else hint,20,PAPER_GOLD)
	button("cityBook",1222,586,183,38,"回到经营" if city_book else "旅行账本  ›",FACE,INK,18)
	rect(21,638,1398,152,24,FACE,GOLD,2,5)
	if city_book: draw_city_book(z)
	else: draw_city_panel(z,grade,active)
	if city_confirm: draw_city_confirm(z,grade,active)

func draw_city_panel(z,grade,active):
	var c=g.city
	var left=HORIZONTAL_ALIGNMENT_LEFT
	var color=HUE[z]
	var row=c.total_today(g,z)
	draw_icon(Layout.SIGHT+z,Rect2(37,648,125,125))
	word(177,675,302,c.rank_name()+"   ·   %d 人次"%c.rated(),21,color,left)
	word(177,716,318,c.advance_hint(),17,INK,left)
	word(177,753,326,"旅行团   10:00   /   15:00   /   20:00",17,BROWN,left)
	line(505,658,505,770,GOLD,2.)
	if not active:
		word(537,680,570,City.TITLE[z]+("   ·   暂停营业" if grade else "   ·   预览"),23,color,left)
		word(537,723,578,["手作甜点和草莓灯，贪吃的精灵最喜欢。","在鲸鲨身边看鱼群，慢热的精灵喜欢来这里。","乘摩天轮穿过晚霞，活泼的精灵最喜欢。"][z],18,INK,left)
		word(537,757,589,"可在地图上自由选址，也可由系统代选空地。",16,BROWN,left)
		button("cityBuild",1134,680,247,63,"恢复营业" if grade else "免费开园",color,WHITE,22)
		return
	word(536,675,530,"Lv.%d    今日 %d 人    ·    铁路 %d 人    ·    人气 %d"%[grade,row[0],row[1],c.attraction(g,z)],21,color,left)
	word(536,715,565,"门票 +%d     运营 −%d     消费 +%d     住宿 +%d"%[row[2],row[6],row[4],row[5]],18,INK,left)
	var hint="接待 %d / %d 人可扩建"%[c.totals[z][0],City.NEED[grade]] if grade<3 else "最高等级"
	if grade<3 and c.totals[z][0]>=City.NEED[grade]: hint="已达到扩建条件"
	word(536,753,544,hint+"    ·    低票价吸引更多游客",17,BROWN,left)
	button("cityPrice",1110,656,274,48,"门票   %d 金币   ›"%City.PRICES[c.tariff[z]],HONEY,INK,20)
	if grade<3: button("cityBuild",1110,718,274,49,"扩建   −%d"%City.COST[grade],color,WHITE,20)
	else: word(1110,742,274,"三星景点",21,color)

func draw_city_confirm(z,grade,active):
	buttons.clear()
	draw_rect(Rect2(0,0,1440,810),Color("28142c88"))
	rect(360,176,720,452,34,FACE,GOLD,3,15)
	draw_icon(Layout.SIGHT+z,Rect2(632,194,176,166))
	word(384,393,672,City.TITLE[z]+"   ·   "+("扩建至 %d 级"%(grade+1) if active else "恢复营业" if grade else "免费开园"),26,HUE[z])
	var note="系统将自动寻找空地，之后可在世界地图移动。"
	if g.city.plot(g,z)>=0: note="使用已放置的建筑，同一领地共用经营账本。"
	if active: note="需要累计接待 %d 人，扩建费用 %d 金币。"%[City.NEED[grade],City.COST[grade]]
	word(376,451,688,note,20)
	word(376,491,688,"人气越高，旅行团越大，附近商店和酒店的客源也会增加。",18,BROWN)
	button("cityBack",445,536,248,58,"再想想",HONEY,INK)
	button("cityYes",740,536,248,58,"确认扩建" if active else "确认开园",HUE[z],WHITE)

func draw_city_book(z):
	var c=g.city
	var a=c.totals[z]
	var rows=c.book[z]
	word(54,673,444,"累计 %d 人次  ·  门票净收 %d"%[a[0],a[2]-a[6]],22,HUE[z])
	word(47,714,460,"游客消费 %d   ·   订房 %d 间 / %d 金币"%[a[4],a[7],a[5]],17)
	word(47,750,460,"消费含餐饮，已计入店铺和酒店营收。",16,BROWN)
	for j in 7:
		var x=529+j*124
		var d=g.day-6+j
		var n=rows.find_custom(func(r):return r[0]==d)
		var val=rows[n][1] if n>=0 else c.empty()
		rect(x,653,114,121,14,Color("f4dfbf") if j!=6 else HUE[z])
		if d<1: continue
		var shade=WHITE if j==6 else INK
		word(x,679,114,"第 %d 天"%d,16,shade)
		word(x,713,114,"%d 人"%val[0],19,shade)
		word(x,748,114,"净收 %d"%(val[2]-val[6]),16,shade)

func celebrate_city():
	for j in 3:
		var f=fposmod((city_clock-city_party)*.36+j*.37,1.)
		var base=Vector2(260.+460.*j,175.+66.*(j%2))
		var tint=Color([Color("ffbc75"),Color("fff9be"),Color("ffb0ca")][j],1.-smoothstep(.48,.98,f))
		for k in 21:
			var dir=Vector2.from_angle(TAU*k/21.)
			var p=base+dir*(2.*f-f*f)*(77.+k%3*16.)+Vector2(0,86.*f*f)
			var tail=dir*10.*(1.-f)+Vector2(0,9.*f)
			draw_line(p-tail,p,tint,2.,true)
			sparkle(p.x,p.y,3.+1.5*cos(k+f*4.),tint)

func marker(n,p,r):
	if panel!=CITY: return
	if not g.city.active(g,city_z) or g.city.stamp[city_z]==g.day or n in city_hit[city_z]: return
	var hot=target("sightHit"+str(n),p.x-r-9,p.y-r-9,2*r+18,2*r+18)
	var glow=sin(tick*3.+n)
	for j in 4:
		draw_arc(p,r+2*j+glow*2,0.,TAU,48,Color(1.,.92,.58,.78 if not j else .14),3. if hot else 2.,true)
	sparkle(p.x+r*.69,p.y-r*.72,9.+glow*3,PAPER_GOLD)

func market_scene():
	snowfall(0,0,1440,431,88)
	for i in 3:
		var p=Vector2([277,723,1192][i],180.+i%2*59+sin(city_clock*1.9+i)*5)
		if i in city_hit[0] or g.city.stamp[0]==g.day: continue
		line(p.x,0,p.x,p.y-25,Color("75422c"),3.)
		for n in 6: dot(p.x,p.y,36.+7.*n,Color(1.,.7,.25,.08))
		draw_texture_rect_region(TOKENS,Rect2(p-Vector2(47,49),Vector2(94,94)),Rect2(0,0,627,627))
		marker(i,p,46.)

func tank_scene():
	var t=city_clock
	for n in 46:
		var f=fposmod(n*.233+t*(.05+.013*(n%4)),1.)
		var p=Vector2(192+fposmod(n*381.,1044.)+sin(t+n)*9,395-316*f)
		draw_arc(p,2.+n%6,0,TAU,16,Color(1.,1.,1.,.6*sin(f*PI)),1.3,true)
	for j in 3:
		var side=1. if cos(.56*t+j)>=0. else -1.
		var center=Vector2(321+406*j+sin(.56*t+j)*105,202+75*(j%2)+32*sin(.94*t+j))
		var feeding=j in city_hit[1] and center.distance_to(city_feed)<198. and t-city_feed_time<3.
		if feeding:
			var u=(t-city_feed_time)/3.
			center=center.lerp(city_feed+Vector2(0,53.*u),sin(PI*u))
			for k in 11: dot(city_feed.x+sin(24*k)*31,city_feed.y+u*60-k*4,3.*(1.-u),PAPER_GOLD)
		for k in 5:
			var phase=t*3.8+k*7.
			var offset=Vector2((k-2)*32.,(k%2-.5)*38.+sin(phase)*7.)
			var p=center+offset*(.65 if feeding else 1.)
			var size=43.+cos(2.7*k)*10.
			var src=Rect2((j+1)%2*627,(j+1)/2*627,627,627)
			var face=side if not feeding else signf(city_feed.x-p.x)
			draw_set_transform(p,.12*sin(phase),Vector2(face,1.))
			draw_texture_rect_region(TOKENS,Rect2(-size*.5,-size*.5,size,size),src)
		draw_set_transform(Vector2.ZERO)
		marker(j,center,72.)

func wheel_scene():
	var t=city_clock
	var frame=Color("ad543a")
	var gold=Color("ffca77")
	var ivory=Color("fff1bc")
	for side in [-1.,1.]:
		for width in [26,20,9]:
			line(WHEEL.x,WHEEL.y,WHEEL.x+side*111,433,[frame,gold,ivory][[26,20,9].find(width)],width)
	rect(213,416,291,26,10,gold,frame,4,6)
	for radius in [147.,133.,48.]:
		draw_arc(WHEEL,radius,0,TAU,112,frame,8.,true)
		draw_arc(WHEEL,radius,0,TAU,112,ivory,4.,true)
	for i in 10:
		var dir=Vector2.from_angle(t*.144+i*TAU/10.)
		var p=WHEEL+dir*147.
		for off in [-.31,.31]:
			var base=WHEEL+dir.rotated(off)*45.
			line(base.x,base.y,p.x,p.y,frame,4.)
			line(base.x,base.y,p.x,p.y,gold,2.)
		for j in 6:
			var a=WHEEL+dir.rotated(.10472*j)*140.
			dot(a.x,a.y,3.5,WHITE if sin(t*4+i+j)>.0 else gold)
	for i in 10:
		var point=WHEEL+Vector2.from_angle(t*.144+i*TAU/10.)*147.
		var x=point.x
		var y=point.y+24.
		var lit=i in city_hit[2] or g.city.stamp[2]==g.day
		if lit:
			for k in 5: dot(x,y,33.+k*6.,Color(1.,.79,.35,.11))
		var tint=gold if lit else [Color("e25a59"),TEAL,Color("926397"),Color("e48962"),Color("4885a0")][i%5]
		line(x,y-27,x,y,frame,6.)
		rect(x-27,y-17,54,49,17,ivory,frame,3,3)
		rect(x-22,y-10,44,27,9,Color("ffe5a4") if lit else Color("7f4640"))
		if i%2==0:
			var who=FRIENDS.GROUPS[2][i/2]
			if not g.town.money.busy(who): paint_actor(Crew.resting(who,t),Vector2(x,y+6),41.)
		rect(x-27,y+10,54,23,11,tint,frame,2)
		rect(x-30,y-22,60,14,7,tint,frame,2)
		dot(x,y+21,6.,gold)
		dot(x-1,y+20,3.,WHITE)
		marker(i,Vector2(x,y+5),39.)
	for n in 4: dot(WHEEL.x,WHEEL.y,46.-n*5.,[frame,gold,ivory,Color("e98843")][n])
	sparkle(WHEEL.x,WHEEL.y,27.,ivory)

func draw_city_cast(z,active):
	var t=city_clock
	var group=[]
	# Preserve the identities of the actual rail guests for their stopover.
	if active:
		for trip in g.trains.trips:
			if not trip or trip.to!=z or not trip.arrived or g.hour*60.-trip.start>=120: continue
			for j in trip.riders.size():
				if ["尝了草莓塔","看了鲸鲨","坐了摩天轮"][z] in trip.visits[j]: group.append(trip.riders[j])
	var rail=group.size()
	var actors=[[0,10,9,1,2],[5,12,4,3,11],[2,0,9,10,1]][z]
	for id in actors:
		if group.size()>=3+int(active and g.city.level[z]>1): break
		if id not in group and not g.town.money.busy(id): group.append(id)
	var count=mini(group.size(),6)
	if count>0 and z==0 and active and g.city.theme(g.day,z):
		for n in 22:
			var f=fposmod(t*.17+n*.313,1.)
			var x=88.+(n*381)%1270+sin(t+n)*23.
			draw_set_transform(Vector2(x,f*385+88),sin(4.*f+n),Vector2.ONE)
			draw_rect(Rect2(-3,-6,6,12),Color([PAPER_GOLD,CORAL,FACE][n%3],.73*sin(PI*f)))
		draw_set_transform(Vector2.ZERO)
	for j in count:
		var who=group[j]
		var size=216. if count<=4 else 176.
		if FRIENDS.HOME[who]==1: size*=1.12
		var x=720.+(j-(count-1)*.5)*minf(330.,1190./count)
		var foot=Vector2(x,504.+j%2*47)
		var tex
		var flip=false
		var shift=0.
		var phase=t*Crew.TEMPO[who]+j*.89
		var happy=city_who==who and tick-city_cheer<2.
		# Cycle through complete gestures, with time between repetitions.
		if (j==0 and z!=0) or j==3:
			var pose=Crew.patrol(who,t+j,size)
			foot.x+=pose[1]
			tex=pose[0]
			flip=pose[2]
			shift=pose[3]
		else:
			var clip=[["taste","sip","lantern"],["book","cheer","sip"],["lantern","cheer","checkin"]][z][j%3]
			if j<rail and z==0: clip="taste"
			var u=fposmod(phase,6.6)
			tex=Crew.cycle(who,clip,u/3.8) if u<3.8 else Crew.resting(who,t)
		if happy:
			tex=Crew.cycle(who,"cheer",(tick-city_cheer)*.5)
			flip=false
			shift=0.
		shadow_at(foot,size*.24)
		var lift=0. if FRIENDS.HOME[who]==0 else 9.+sin(phase*2.3)*5.
		paint_actor(tex,foot+Vector2(shift,.5-Crew.FEET[who])*size-Vector2(0,lift),size,flip)
		target("sightPet"+str(who),foot.x-78,foot.y-147,156,147)
		if happy:
			var bx=clampf(foot.x-139,20.,1142.)
			var by=foot.y-215
			rect(bx,by,278,51,23,FACE,GOLD,2,6)
			word(bx,by+25,278,CHAT[z][who%3],18)
		elif j<rail:
			rect(foot.x-62,foot.y-19,124,32,15,SEA,GOLD,1)
			word(foot.x-62,foot.y-3,124,FRIENDS.NAMES[who]+" · 旅客",15,WHITE)
