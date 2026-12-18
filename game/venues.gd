extends "res://game/world_ui.gd"

const ROOMS={
	0:preload("res://assets/world/lodge.png"),
	16:preload("res://assets/world/shell.png"),
	18:preload("res://assets/world/beacon.png"),
	21:preload("res://assets/world/mill.png")}
const ACTIVITY={0:"请喝热茶",16:"敲响贝壳",18:"点亮航灯",21:"磨一袋麦粉"}
const HOTSPOT={0:Vector2(210,400),16:Vector2(145,422),18:Vector2(963,202),21:Vector2(339,345)}
const GREETING={0:"这里暖暖的，想坐一会儿。",16:"听，海浪在唱歌。",18:"远方的船能看见我们吗？",21:"今天的风闻起来像麦子。"}
const THANKS={0:"热茶里还加了蜂蜜！",16:"这首曲子送给你，房东。",18:"看！海面亮起来啦。",21:"好香，想吃刚出炉的草莓塔。"}
var room_guest=-1
var tourist_origin=""
var action_at=-10.
var song=0

func enter_room(j):
	super.enter_room(j)
	toast_time=0.
	action_at=-10.
	var plot=g.layout.plots[j]
	var pool=off_duty(plot[1])
	room_guest=-1
	tourist_origin=""
	if Layout.Hotel.built(plot) and plot[3].guests:
		var a=neighborhood().guest if neighborhood().guest_room(g)==j else plot[3].guests[0]
		room_guest=a.who
		tourist_origin=a.origin
		return
	if not pool.is_empty():
		var liked=plot[3].favorite if Layout.Hotel.built(plot) else (plot[3] if plot.size()==4 else -1)
		room_guest=liked if liked in pool else pool[j%pool.size()]

func act(id):
	if panel!="屋内" or id=="mapBack":
		super.act(id)
		return
	if g.visiting: return
	var plot=g.layout.plots[indoor]
	var kind=plot[0]
	if id in ["changeGuest","previousGuest"]:
		if tourist_origin!="": return
		var ids=off_duty(plot[1])
		if ids.size()<2: return
		room_guest=ids[posmod(ids.find(room_guest)+(1 if id=="changeGuest" else -1),ids.size())]
		action_at=-10.
		if kind==0:
			if Layout.Hotel.built(plot): plot[3].favorite=room_guest
			else: g.layout.plots[indoor]=plot.slice(0,3)+[room_guest]
			g.save()
		return
	if id not in ["hostAction","roomObject","roomGuest"] or tick-action_at<.65: return
	action_at=tick
	var result=""
	match kind:
		0: g.chimes.ding([523,659,784])
		16:
			song=(song+1)%3
			g.chimes.ding([[523,659,784,1047],[587,880,740,659],[784,659,587,523]][song])
		18: g.chimes.ding([392,523,784])
		21:
			g.chimes.ding([523,587,659,784])
			if g.layout.milled_day==g.day: result="今天的麦粉已经送到烘焙屋啦"
			elif g.town.stock[0]>=g.town.CAP: result="烘焙屋库存已满"
			else:
				g.layout.milled_day=g.day
				g.town.stock[0]+=1
				result="麦粉送到烘焙屋，草莓塔库存 +1"
	if tourist_origin=="" and room_guest>=0 and g.friends.pet(room_guest,g.day):
		g.planet.mark("travel")
		result+=("   ·   " if result!="" else "")+FRIENDS.NAMES[room_guest]+" 亲密度 +1"
	if result!="": notify(result)
	g.save()

func panel_bounds():
	if panel=="屋内": return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func dialog():
	if panel=="屋内": draw_room()
	else: super.dialog()

func draw_room():
	var plot=g.layout.plots[indoor]
	var k=plot[0]
	var z=plot[1]
	if k in Layout.STORES:
		# Only used by read-only visitors. No payroll, order or cash widgets.
		shop_plot=indoor
		district=Layout.STORES.find(k)%3
		scene(district,0,false,false)
		return
	draw_texture_rect(ROOMS[k],Rect2(Vector2.ZERO,Layout.BASE),false)
	var time=tick-action_at
	var enjoying=time<2.5
	var spot=HOTSPOT[k]
	if k==16:
		for j in 28:
			var a=fposmod(tick*.135+j*.217,1.)
			var q=Vector2(537+fposmod(j*97.,370.)+11*sin(a*7.+j),377.-a*248.)
			draw_arc(q,2.+j%5,0,TAU,20,Color(1.,1.,1.,.58*sin(a*PI)),1.4,true)
	if k==18 and time<6.:
		var ray=Vector2.from_angle(PI+.18+.34*sin(time*3.))
		var end=spot+ray*1250.
		var side=ray.orthogonal()*170.
		draw_colored_polygon(PackedVector2Array([spot,end+side,end-side]),Color(1.,.91,.53,.28*(1.-time/6.)))
	for j in 10:
		dot(spot.x,spot.y,(10-j)*(14. if enjoying else 9.),Color(1.,.77,.35,(.05 if enjoying else .015)+.007*sin(tick*3.)))
	if enjoying:
		for j in 15:
			var f=fposmod(time*.54+j*.33,1.)
			var p=spot+Vector2(sin(j*17.+time)*126.,-156.*f)
			word(p.x-20,p.y,40,"♪" if k==16 else "✦",17+j%4*3,Color(1.,.95,.71,sin(f*PI)))
	if room_guest>=0:
		var size=365.
		var foot=Vector2(720,664)
		var y=foot.y-size*(Crew.FEET[room_guest]-.5)
		if room_guest>=3: y+=sin(tick*2.7)*7.-49.
		shadow_at(foot,126.)
		paint_actor(Crew.perform(room_guest,time if enjoying else tick,enjoying),Vector2(foot.x,y),size)
		var message=THANKS[k] if enjoying else GREETING[k]
		if tourist_origin!="" and not enjoying: message="我从"+tourist_origin+"来旅行！"
		var h=y-size*.5-33.
		rect(539,h-26,362,52,23,FACE,GOLD,2,6)
		word(539,h,362,message,20)
	if g.visiting: return
	target("roomObject",spot.x-112,spot.y-108,224,216)
	if room_guest>=0: target("roomGuest",550,313,340,369)
	button("mapBack",25,24,160,49,"‹  世界地图",FACE,INK,20)
	rect(542,22,356,54,26,FACE,GOLD,2,7)
	word(542,49,356,Layout.REGIONS[z]+"    ·    "+building_name(indoor),22)
	var accent=SHADES[z]
	rect(419,703,602,82,32,FACE,GOLD,2,8)
	if room_guest>=0:
		word(500,744,139,"旅行客人" if tourist_origin!="" else FRIENDS.NAMES[room_guest],23)
		if tourist_origin=="" and off_duty(z).size()>1:
			button("previousGuest",439,718,54,49,"‹",Color("f3dbba"),INK,28)
			button("changeGuest",646,718,54,49,"›",Color("f3dbba"),INK,28)
	else: word(430,744,275,"伙伴们还在忙",19,BROWN)
	button("hostAction",735,717,263,51,ACTIVITY[k],accent,WHITE,21)
