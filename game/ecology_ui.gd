extends "res://game/resort_fun.gd"

const ROUTE_VIEW="追逐星砂"
const NATURE="邻里生活"
const LISTINGS="招租公告"
const PICNIC=preload("res://assets/world/snowpark.png")
const SALON=preload("res://assets/world/parlor.png")
const WILD_TINT=[Color("526ba3"),Color("bd596a"),Color("227e84"),Color("b55c32")]
const WILD_SPOTS=[Vector2(342,256),Vector2(899,581),Vector2(533,456),Vector2(586,322)]
var nature_page=0
var wild_id=0
var host_index=0
var previous_map=false
var last_call=-1
var knock_time=0.
var nature_start=0.
var affection_start=-10.
var gathering=false
var ad_page=0
var wild_anchor=Vector2.ZERO
var wild_key=0

func panel_bounds():
	if panel in [NATURE,LISTINGS,ROUTE_VIEW]: return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func bar():
	super.bar()
	var e=g.nature
	button("neighbors",1101,688,155,43,NATURE,TEAL,WHITE,18)
	if e.caller>=0 and e.called==g.day and e.received!=g.day:
		dot(1247,693,9,WHITE)
		dot(1247,693,7,CORAL)
		if g.hour<21. and e.available_now(g,e.caller):
			var x=1333
			if last_call!=e.called:
				knock_time=tick
				last_call=e.called
			var t=tick-knock_time
			var lift=smoothstep(0.,1.4,t)
			var pos=Vector2(x+136*(1.-lift),593+5.*sin(t*3.))
			shadow_at(Vector2(pos.x,675),50)
			paint_actor(Crew.cycle(e.caller,"move",t*1.4) if lift<1. else Crew.resting(e.caller,t),pos,184,lift<1.)
			rect(1232,416,191,44,19,FACE,GOLD,2,4)
			word(1232,438,191,FRIENDS.NAMES[e.caller]+"来敲门啦",17)
			target("visitor30",1232,416,191,266)

func open_nature(page,k):
	previous_map=panel=="世界地图"
	if previous_map: overlay=""
	nature_page=page
	wild_id=k
	host_index=0
	gathering=false
	nature_start=tick
	affection_start=-10.
	panel=NATURE
	toast_time=0.

func wild_site(k):
	var id=hash([k,trail_key])
	if wild_key!=id:
		wild_key=id
		var origin_point=WILD_SPOTS[k]
		var score=INF
		for n in 40:
			var p=(origin_point+Vector2.from_angle(2.4*n)*sqrt(n)*66.).clamp(Vector2(166,195),Vector2(1264,616))
			var cost=p.distance_to(origin_point)
			for q in anchors.values():
				if p.distance_to(q)<177.: cost+=700.
			for j in g.layout.plots.size():
				var plot=g.layout.plots[j]
				if plot[1]==g.layout.zone and Layout.building(plot[0]) and g.layout.footprint(j,plot[2]).grow(58).has_point(p): cost+=900.
			if cost<score:
				wild_anchor=p
				score=cost
	return wild_anchor

func draw_locals():
	super.draw_locals()
	var e=g.nature
	var k=Climate.Village.season(g.day)
	if g.visiting or watch_id>=0 or editing or e.ZONE[k]!=g.layout.zone or e.guardian[k]>=0: return
	draw_set_transform(Vector2.ZERO)
	var anchor=wild_site(k)
	var phase=fposmod(tick*.103,1.)
	var u=fposmod(phase*2.,1.)
	var left=phase>=.5
	var f=smoothstep(.14,.65,u)
	var pos=anchor+Vector2(54.*(2.*f-1.)*(-1. if left else 1.),0.)
	var size=139.
	if k in [0,2]:
		var arc=Habitat.arc(e.ZONE[k],tick,88.,anchor.y)
		pos.y+=arc.x
		size*=1.-.19*arc.y
	var center=screen_point(pos)
	var s=magnify*size
	var tex=Habitat.sample(k,0,tick)
	var offset=0.
	if u<.14 or (u>=.65 and u<.79):
		var turn=clampf((u if u<.14 else .79-u)/.14,0.,1.)
		tex=Habitat.frame(k,0,"turn",roundi(turn*4))
		offset=.5-.5*cos(turn*PI)
	elif u<.65:
		tex=Habitat.sample(k,0,f*3.,"move")
		offset=1.
	var pivot=[.2,0.,.314,.54][k]/[3.88,3.96,3.99,4.05][k]
	if k!=2: shadow_at(screen_point(Vector2(pos.x,anchor.y+48)),s*.25)
	paint_actor(tex,center+Vector2((1 if left else -1)*offset*s*pivot,0),s,left)
	for j in 5:
		var a=tick*.7+TAU*j/5.
		var v=center+Vector2(cos(a),.78*sin(a))*s*.47
		word(v.x-14,v.y,28,"✦",18,Color(1.,.91,.54,.75+.25*sin(a*3.)))
	if not framing and center.y>100 and center.y<701:
		var y=center.y+s*.39
		rect(center.x-72,y,144,33,16,WILD_TINT[k],WHITE,1.6,3)
		word(center.x-72,y+16,144,e.NAMES[k] if e.found[k] else "✦   当季稀有",17,WHITE)
		if overlay=="": target("wildMeet",center.x-72,center.y-s*.39,144,s*.78+34)
	draw_set_transform(CENTER-focus*magnify,0.,Vector2.ONE*magnify)

func act(id):
	if g.visiting or watch_id>=0 or g.building:
		super.act(id)
		return
	var e=g.nature
	var current=Climate.Village.season(g.day)
	if panel==ROUTE_VIEW:
		if id=="leaveRoute":
			panel="世界地图"
			choose_friend(passenger)
		return
	if id=="explore30" and panel=="世界地图":
		open_route()
		return
	if id=="招租" and buildings().size()>1:
		panel=LISTINGS
		ad_page=0
		return
	if panel==LISTINGS:
		if id=="boardSpeed": g.speed=(g.speed+1)%4
		elif id=="leaveBoard": panel=""
		elif id=="mainAd": panel="招租"
		elif id=="moreAds": ad_page+=1
		elif id=="prevAds": ad_page=maxi(0,ad_page-1)
		elif id.begins_with("listing_"):
			var pair=id.split("_")
			var j=int(pair[1])
			var index=int(pair[2])
			open_world()
			region(g.layout.plots[j][1])
			center_plot(j)
			remember_view(j)
			enter_room(j)
			focus_suite(index)
			applicants_open=not g.board.find_room(g.layout.plots[j][3][index]).is_empty()
		return
	if id=="neighbors" or id=="visitor30":
		open_nature(2 if id=="visitor30" or e.called==g.day and e.received!=g.day else 0,current)
		return
	if id=="wildMeet" and panel=="世界地图":
		open_nature(0,current)
		if e.discover(g,current):
			affection_start=tick
			g.chimes.ding([523,659,784,1047])
			g.save()
		return
	if panel!=NATURE:
		super.act(id)
		return
	var k=wild_id
	var hosts=e.hosts(g,k)
	if id=="leaveNature":
		if gathering:
			gathering=false
			return
		panel="世界地图" if previous_map else ""
		return
	if id=="familyDetail": id="natureTab1"
	if id.begins_with("natureTab"):
		nature_page=int(id.trim_prefix("natureTab"))
		nature_start=tick
		return
	if id.begins_with("species"):
		wild_id=int(id.right(1))
		host_index=0
		affection_start=-10.
		return
	match id:
		"seekWild":
			if k!=current: return
			open_world()
			region(e.ZONE[k])
			plan_trails(g.layout.zone)
			focus=wild_site(k)
			magnify=1.34
			limit_view()
			notify("轻点带星光的"+e.Species[k]+"，收进图鉴")
			return
		"nextHost","prevHost":
			if hosts: host_index=posmod(host_index+(1 if id=="nextHost" else -1),hosts.size())
			return
		"adopt":
			if not hosts or not e.adopt(g,k,hosts[host_index%hosts.size()]): return
		"feedCub":
			if not e.tend(g,k): return
		"visitCub":
			var p=g.household.tenants.get(e.guardian[k])
			if not p: return
			for j in g.layout.plots.size():
				var plot=g.layout.plots[j]
				if Flats.residential(plot) and is_same(p.block,plot[3]):
					open_world()
					region(plot[1])
					remember_view(j)
					enter_room(j)
					focus_suite(p.level)
					return
			return
		"takeParcel":
			if not e.receive(g): return
		"hostParty","bringGift","replayParty":
			if id=="replayParty":
				if e.party_day!=g.day or not e.group: return
			elif not e.celebrate(g,id=="bringGift"): return
			gathering=true
			nature_start=tick
		_: return
	affection_start=tick
	g.chimes.ding([659,784,988])
	g.save()

func dialog():
	if panel==ROUTE_VIEW:
		draw_route()
	elif panel==LISTINGS:
		draw_notices()
	elif panel==NATURE:
		if gathering: party_scene()
		else: nature_book()
	else: super.dialog()

func draw_notices():
	var rooms_to_let=[]
	for j in g.layout.plots.size():
		var plot=g.layout.plots[j]
		if not Flats.residential(plot): continue
		for level in plot[3].size():
			var unit=plot[3][level]
			if unit[1]>=0: continue
			var ad=g.board.find_room(unit)
			var title=wing_title(j,level-level%3) if j==0 else building_name(j)
			title+="  ·  %d 楼"%((level%3 if j==0 else level)+1)
			rooms_to_let.append([j,level,title,ad])
	rooms_to_let.sort_custom(func(a,b):return a[3].get("ids",[]).size()>b[3].get("ids",[]).size())
	var pages=maxi(1,ceili(rooms_to_let.size()/5.))
	ad_page=clampi(ad_page,0,pages-1)
	rect(190,76,1060,658,32,FACE,GOLD,3,10)
	word(236,138,265,LISTINGS,32,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var speed_label=["已暂停，点此继续","收信中  1×","收信中  3×","收信中  8×"][g.speed]
	button("boardSpeed",500,114,302,50,"%02d:%02d   ·   "%[int(g.hour),int(g.hour*60)%60]+speed_label,TEAL,WHITE,18)
	if g.tenants<3: button("mainAd",851,114,279,51,"主楼  ·  "+g.Spirit.NAMES[g.tenants]+"在门口",HONEY,INK,18)
	button("leaveBoard",1161,113,49,47,"×",HONEY,INK,22)
	if not rooms_to_let: word(232,402,976,"侧翼和分楼暂无空房",24,BROWN)
	for slot in 5:
		var n=ad_page*5+slot
		if n>=rooms_to_let.size(): break
		var data=rooms_to_let[n]
		var ad=data[3]
		var y=192+slot*89
		rect(232,y,976,78,18,PAPER,Color("efd6ae"),2)
		word(257,y+39,364,data[2],20,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(620,y+39,355,"%d 金币 / 天   ·   %d 天   ·   %d 份申请"%[ad.rent,ad.term,ad.ids.size()] if ad else "空房可出租",18,BROWN)
		button("listing_%d_%d"%[data[0],data[1]],987,y+13,201,51,("查看申请" if ad.ids else "管理公告") if ad else "去发公告",TEAL,WHITE,18)
	if ad_page: button("prevAds",239,651,145,47,"‹ 上一页",HONEY,INK,18)
	if ad_page+1<pages: button("moreAds",1047,651,145,47,"下一页 ›",HONEY,INK,18)
	word(394,677,642,"共 %d 间空房    ·    第 %d / %d 页"%[rooms_to_let.size(),ad_page+1,pages],18,BROWN)

func nature_book():
	var e=g.nature
	var k=wild_id
	var current=Climate.Village.season(g.day)
	var tint=WILD_TINT[k] if nature_page<2 else TEAL
	var age=e.age(k)
	var visiting_today=e.called==g.day and e.caller>=0
	draw_rect(Rect2(0,0,1440,810),Color("31173394"))
	rect(88,55,1264,700,36,FACE,GOLD,3,16)
	word(143,117,265,NATURE,34,INK,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var active=i==nature_page
		button("natureTab"+str(i),571+i*221,92,207,50,["四季图鉴","家庭成长","拜访与聚会"][i],tint if active else HONEY,WHITE if active else INK,19)
	button("leaveNature",1260,92,49,48,"×",HONEY,INK,23)
	var bg=SALON if nature_page==2 else [LAND[2],OUTSIDE,LAND[1],OUTSIDE][k]
	rect(131,172,536,534,20,WHITE,GOLD,2,6)
	var width=bg.get_width()
	var height=bg.get_height()
	draw_texture_rect_region(bg,Rect2(142,184,514,414),Rect2((width-height*1.24)*.5,0,height*1.24,height))
	if k==3 and nature_page<2:
		draw_rect(Rect2(142,184,514,414),Color("ff931d33"))
		for j in 12:
			var p=Vector2(158+fposmod(112.*j+tick*14.,475.),204+fposmod(64.*j+tick*31.,353.))
			var d=Vector2.from_angle(j+tick)*6.
			draw_line(p-d,p+d,Color("df691d"),5.,true)
	var caption=""
	var subtitle=""
	var t=tick-nature_start
	var reaction=tick-affection_start
	var happy=reaction>=0 and reaction<1.
	if nature_page<2:
		var lift=14.*sin(t*2.) if k in [0,2] else 0.
		shadow_at(Vector2(400,544),134.)
		var tex=Habitat.sample(k,age,reaction if happy else t,"cheer" if happy else "idle")
		if e.eating[k]>0.: tex=Habitat.sample(k,age,1.-e.eating[k]/3.8,"taste")
		var size=382.+age*17.
		var y=544.-size*([.338,.351,.214,.322][k])+lift
		if k in [0,2]: y-=43
		var tone=WHITE if e.found[k] or current==k else Color("514866ed")
		draw_texture_rect(tex,Rect2(Vector2(400,y)-Vector2.ONE*size*.5,Vector2.ONE*size),false,tone)
		caption=e.NAMES[k]+"   ·   "+e.Species[k] if e.found[k] else e.SEASON[k]+"季限定   ·   "+e.Species[k]
		subtitle="第 %d 天相遇    ·    %s"%( [e.found[k],Layout.REGIONS[e.ZONE[k]]] ) if e.found[k] else "相遇地点   ·   "+Layout.REGIONS[e.ZONE[k]]
	else:
		if visiting_today:
			var who=e.caller
			shadow_at(Vector2(400,549),111.)
			paint_actor(Crew.perform(who,reaction if happy else t,happy),Vector2(400,411),364.)
			caption=FRIENDS.NAMES[who]+"    ·    "+Trait.NAME[Trait.KIND[who]]
			subtitle=Trait.HELLO[Trait.KIND[who]]
		else:
			caption="今天谁会来敲门呢？"
			subtitle="每天 9 点起，留意公寓门口"
	word(134,636,530,caption,25)
	word(136,676,526,subtitle,17,BROWN)
	if nature_page==2:
		social_page(e,visiting_today,current)
		return
	word(709,206,560,"当季   ·   "+e.SEASON[current]+"日寻踪",24,tint,HORIZONTAL_ALIGNMENT_LEFT)
	word(1081,206,212,"已相遇   %d / 4"%(4-e.found.count(0)),19,BROWN,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:
		var x=708+i*151
		var lit=i==k or hover=="species"+str(i)
		target("species"+str(i),x,247,136,170)
		rect(x,247,136,170,20,WILD_TINT[i].lightened(.83) if lit else PAPER,WILD_TINT[i] if lit else HONEY,3 if lit else 1.5)
		var c=WHITE if e.found[i] or i==current else Color("675477b0")
		draw_texture_rect(Habitat.sample(i,e.age(i),t+i*.38),Rect2(x-2,244,140,140),false,c)
		word(x,386,136,e.SEASON[i]+"  ·  "+(e.NAMES[i] if e.found[i] else "未遇见"),17,WILD_TINT[i])
		if e.found[i]: word(x+93,268,39,"✓",19,TEAL)
	if not e.found[k]:
		word(702,486,600,"跟着星光，轻点地图上的"+e.Species[k],23)
		word(702,541,600,"每季持续 7 天。相遇后，换季也能继续照顾。",18,BROWN)
		if k==current: button("seekWild",766,604,472,64,"去"+Layout.REGIONS[e.ZONE[k]]+"寻找",tint,WHITE,20)
		else:
			var wait=posmod(7*k-(g.day-1),28)
			word(702,628,600,"还有 %d 天进入%s季"%[wait,e.SEASON[k]],22,tint)
	elif nature_page==0:
		word(702,481,600,["会在晚霞里追星光，落地时把翅膀藏好。","喜欢迎着花香小跑，困了就垂下耳朵。","喜欢浅海的阳光，尾巴一摇就钻进水里。","把最漂亮的叶子藏在毛茸茸的尾巴里。"][k],19)
		word(702,540,600,"爱吃"+e.FOOD[k]+"   ·   "+e.STAGE[age],20,tint)
		button("familyDetail",766,604,472,64,"看看家庭与成长   ›",tint,WHITE,20)
	else: family_page(e,k,tint)

func family_page(e,k,tint):
	var hosts=e.hosts(g,k)
	var host=e.guardian[k]
	if host not in hosts:
		word(702,477,600,"为"+e.NAMES[k]+"找一个家   ·   不占用额外房间",21)
		if not hosts:
			word(702,565,600,"请先在侧翼或分楼招一位有空照顾幼崽的租客。",18,BROWN)
			return
		var who=hosts[host_index%hosts.size()]
		button("prevHost",772,521,62,48,"‹",HONEY,INK,24)
		word(834,546,338,FRIENDS.NAMES[who]+"   ·   "+Trait.NAME[Trait.KIND[who]],21,tint)
		button("nextHost",1172,521,62,48,"›",HONEY,INK,24)
		button("adopt",766,609,472,61,"和"+FRIENDS.NAMES[who]+"一起生活",tint,WHITE,20)
		return
	var mate=e.partner(g,k)
	var family=FRIENDS.NAMES[host]+("和"+FRIENDS.NAMES[mate] if mate>=0 else "")
	word(702,465,600,family+"的家    ·    "+e.STAGE[e.age(k)]+"   %d / 5"%e.care[k],22,tint)
	for i in 5: rect(735+i*111,501,101,12,6,tint if e.care[k]>i else HONEY)
	word(702,550,600,"每天喂一次，2 次进入成长期，5 次成年。" if e.care[k]<5 else "已经长大了，回家看看它吧！",18)
	word(702,580,600,"若还没吃饭，19 点起家人有空时会帮忙照顾。",17,BROWN)
	button("visitCub",719,623,230,56,"进屋看看",HONEY,INK,18)
	if e.care[k]<5 and e.last[k]!=g.day:
		button("feedCub",969,623,307,56,"喂"+e.FOOD[k],tint,WHITE,19)
	else: word(969,651,307,"已成年" if e.care[k]==5 else "今天吃饱啦",20,tint)

func social_page(e,here,season):
	word(712,207,565,"门口的礼物",23,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	if here:
		var item=Trait.PRESENT[Trait.KIND[e.caller]]
		if e.received!=g.day: button("takeParcel",1029,182,256,48,"收下"+item,TEAL,WHITE,19)
		else: word(1034,207,251,"已收下"+item,18,BROWN)
	for j in 5:
		var x=709+118*j
		rect(x,251,107,73,16,PAPER,HONEY,1.5)
		word(x,274,107,Trait.PRESENT[j],16,BROWN)
		word(x,302,107,str(e.gifts[j]),20,TEAL)
	word(712,371,561,e.PLANS[season]+"   ·   16–21 点",22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	if e.party_day==g.day:
		button("replayParty",709,415,572,54,"回看今天的聚会",TEAL,WHITE,19)
	elif g.hour>=16. and g.hour<21. and e.party_guests(g).size()>=2:
		button("hostParty",709,414,245,54,"请邻居入座",TEAL,WHITE,19)
		if e.gifts.max()>0:
			button("bringGift",970,414,311,54,"分享"+Trait.PRESENT[e.gifts.find(e.gifts.max())]+"   ·   心情 +15",HONEY,INK,18)
		else: word(968,443,320,"分享礼物能让大家更开心",16,BROWN)
	else: word(703,440,584,"16 点起，至少两位空闲邻居可以开席。",18,BROWN)
	line(712,504,1285,504,GOLD,1.5)
	word(712,546,557,"邻里日记",21,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	for i in mini(3,e.history.size()): word(712,587+37*i,582,e.history[i],17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)

func party_scene():
	var e=g.nature
	var season=Climate.Village.season(g.day)
	draw_texture_rect(PICNIC if season==0 else OUTSIDE,Rect2(Vector2.ZERO,Layout.BASE),false)
	var t=tick-nature_start
	var total=e.group.size()
	for j in total:
		var who=e.group[j]
		var seat=Vector2(720.+(j-(total-1)*.5)*269.,601.+22.*absf(j-(total-1)*.5))
		var time=maxf(0.,t-j*.37)
		var sign_x=-1 if j<total*.5 else 1
		var travel=450.*(1.-smoothstep(0.,2.5,time))
		var center=seat+Vector2(sign_x*travel,-108.)
		var tex=Crew.resting(who,time)
		var side=false
		if time<2.5:
			tex=Crew.cycle(who,"move",(450.-travel)/(266.*Crew.STRIDE[who] if Crew.STRIDE[who]>0. else 107.))
			side=sign_x>0
			center.x-=Crew.PIVOT_X[who]*266.*(-1 if side else 1)
		elif time<2.85:
			var index=roundi(4.*(2.85-time)/.35)
			tex=Crew.frame(who,"turn",index)
			side=sign_x>0
			center.x-=Crew.turn_shift(who,index)*266.*(-1 if side else 1)
		elif time<3.65: tex=Crew.frame(who,"sit",roundi(11.*(time-2.85)/.8))
		else:
			var phase=fposmod((time-3.65)/6.,1.)
			tex=Crew.cycle(who,"taste",phase*2.) if phase<.5 else Crew.frame(who,"sit",11)
			if j==int(t/3.)%total:
				rect(center.x-114,center.y-208,228,47,21,FACE,GOLD,2,4)
				word(center.x-114,center.y-185,228,["再坐一会儿吧。","下次去我家玩！","点心还有吗？","桌布我来收吧。","看，云像棉花糖！"][Trait.KIND[who]],18)
		shadow_at(seat+Vector2(sign_x*travel,0),91.)
		paint_actor(tex,center,266.,side)
		if time>3.6:
			rect(seat.x-65,seat.y+39,130,37,18,FACE)
			word(seat.x-65,seat.y+57,130,FRIENDS.NAMES[who],18)
	rect(437,45,566,91,25,FACE,GOLD,2,6)
	word(437,77,566,e.PLANS[season],26)
	word(437,112,566,"一起吃点心，聚会回忆已收进伙伴相册",17,TEAL)
	button("leaveNature",1208,42,176,51,"返回邻里生活",FACE,INK,18)

# A continuous steering exercise. Integrate in short steps so a low frame rate
# cannot skip a star or overshoot the turn into the next dive.
const STARS30=[Vector2(484,358),Vector2(738,608),Vector2(1162,484),Vector2(917,208),Vector2(366,226)]
var flight_pos=Vector2.ZERO
var flight_goal=Vector2.ZERO
var velocity30=Vector2.ZERO
var route_stars=[]
var route_time=0.
var route_turn=0.
var face_left=false
var route_prize=false
var trail30=[]
var last_spark=-5.

func open_route():
	var z=g.layout.zone
	if z==0 or passenger not in local_group() or FRIENDS.HOME[passenger]!=z: return
	end_chat(6.)
	overlay=""
	panel=ROUTE_VIEW
	route_stars=STARS30.duplicate()
	if z==2:
		for i in route_stars.size(): route_stars[i].y=810.-route_stars[i].y
	flight_pos=Vector2(193,407)
	flight_goal=flight_pos
	velocity30=Vector2.ZERO
	route_time=0.
	route_turn=0.
	last_spark=-5.
	route_prize=false
	face_left=false
	trail30.clear()

func aim_route(p):
	flight_goal=p.clamp(Vector2(113,144),Vector2(1327,670))

func _process(dt):
	super._process(dt)
	for k in 4:
		if g.nature.eating[k]>0.: g.nature.eating[k]=maxf(0.,g.nature.eating[k]-dt)
	if panel!=ROUTE_VIEW: return
	var steps=maxi(1,ceili(dt*90.))
	for n in steps: steer(dt/steps)
	trail30.push_front(flight_pos)
	if trail30.size()>25: trail30.pop_back()

func steer(dt):
	route_time+=dt
	var delta=flight_goal-flight_pos
	var target_v=delta.limit_length(108.)*3.65
	var turn_back=absf(delta.x)>18. and face_left!=(delta.x<0.)
	if turn_back: target_v=Vector2.ZERO
	velocity30=velocity30.move_toward(target_v,dt*940.)
	flight_pos+=dt*velocity30
	if velocity30.length()<12. and turn_back:
		route_turn=move_toward(route_turn,0.,dt*5.)
		if route_turn==0.: face_left=not face_left
	else: route_turn=move_toward(route_turn,1. if delta.length()>12. or velocity30.length()>32. else 0.,dt*5.)
	for item in route_stars:
		if item.distance_to(flight_pos)>62.: continue
		route_stars.erase(item)
		last_spark=route_time
		g.chimes.ding([523+95*(5-route_stars.size())])
		if route_stars.is_empty():
			route_prize=g.nature.finish_route(g,g.layout.zone,passenger)
			if route_prize: g.save()
		break

func draw_route():
	var z=g.layout.zone
	var sea=z==1
	var depth=clampf((flight_pos.y-144.)/526.,0.,1.)
	if not sea: depth=1.-depth
	draw_texture_rect(LAND[z],Rect2(Vector2.ZERO,Layout.BASE),false)
	if sea: draw_rect(Rect2(Vector2.ZERO,Layout.BASE),Color(.025,.14,.36,.12+.38*depth))
	for j in 42:
		var point=Vector2(fposmod(97.*j+sin(tick+j)*31.,1440.),810.-fposmod(113.*j+tick*(14.+j%19),810.))
		if sea: draw_arc(point,3+j%8,0.,TAU,20,Color(.74,.98,1.,.48),1.3,true)
		else: word(point.x,point.y,25,"✦",11+j%9,Color(1.,.94,.76,.61))
	for item in route_stars:
		var pos=item+Vector2(0.,7.*sin(tick*2.+item.x))
		for j in 9: dot(pos.x,pos.y,50-j*4,Color(1.,.9,.28,.071))
		dot(pos.x,pos.y,29,Color("fff4c2"))
		draw_arc(pos,28,0.,TAU,36,Color("b55a25"),2.,true)
		word(pos.x-28,pos.y-1,56,"★",34,Color("e9851b"))
	if flight_goal.distance_to(flight_pos)>48.:
		draw_arc(flight_goal,17.+3.*sin(tick*6.),0.,TAU,32,WHITE,2.,true)
	for j in range(1,trail30.size(),2):
		var alpha=(1.-j/25.)*minf(1.,velocity30.length()/215.)
		var p=trail30[j]+Vector2(0.,sin(tick*5.+j)*j*.6)
		if sea: draw_arc(p,4.+j*.33,0.,TAU,14,Color(1.,1.,1.,alpha),2.,true)
		else: dot(p.x,p.y,6.,Color(1.,.97,.77,alpha))
	var size=251.-57.*depth
	var center=flight_pos+Vector2(0,7.*sin(route_time*3.))
	var i=passenger
	var index=roundi(route_turn*4.)
	var side=-1. if face_left else 1.
	var tex=Crew.frame(i,"turn",index)
	var pivot=Crew.turn_shift(i,index)
	if route_turn>=1.:
		tex=Crew.cycle(i,"move",route_time*Crew.TEMPO[i]*1.24)
	elif route_turn<=0.:
		tex=Crew.resting(i,route_time)
		if route_stars.is_empty(): tex=Crew.cycle(i,"cheer",(route_time-last_spark)*.56)
	draw_set_transform(center,velocity30.y*.00113*side*route_turn)
	draw_texture_rect(tex,Rect2((-.5-side*pivot)*size,-.5*size,side*size,size),false,WHITE.lerp(Color("84d3ff"),depth*.29 if sea else 0.))
	draw_set_transform(Vector2.ZERO)
	var burst=route_time-last_spark
	if burst<.75:
		for j in 10:
			var p=center+Vector2.from_angle(j*TAU/10.)*(43.+burst*155.)
			word(p.x-18,p.y,36,"✦",24,Color(1.,1.,.63,1.-burst/.75))
	button("leaveRoute",26,25,186,51,"‹   返回手册",FACE,INK,19)
	rect(440,23,560,57,26,FACE,GOLD,2,5)
	word(440,51,560,FRIENDS.NAMES[i]+("  ·  潜入海底" if sea else "  ·  自由飞翔")+"      ★  %d / 5"%(5-route_stars.size()),21)
	rect(386,721,668,56,26,FACE,GOLD,2,5)
	var hint="轻点任意位置，带伙伴收集五颗星星"
	if not route_stars: hint="星砂 +1，聚会时可以分享给邻居" if route_prize else "收集完成！今天的星砂已经领过了"
	word(386,749,668,hint,19,TEAL)
