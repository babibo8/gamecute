extends "res://game/living_ui.gd"

const Community=preload("res://game/community.gd")
const STREET="邻里时光"
const BAZAAR=preload("res://assets/community/market.png")
const COVE=preload("res://assets/community/beach.png")
const STREET_PROPS=preload("res://assets/community/street.png")
const STREET_CUTS=[Rect2(0,85,509,360),Rect2(513,100,505,347),Rect2(1037,36,486,424),Rect2(18,490,470,514),Rect2(536,580,480,360),Rect2(1030,525,498,477)]
const STREET_LABELS=["精灵手机","街区漫步","邻居晚餐","珊瑚浅湾","星灯夜市","精灵人生"]
const MOSS=Color("215851")
var street_tab=0
var street_from=""
var street_zone=0
var street_page=0
var notice_until=0.
var street_reply="":
	set(value):
		street_reply=value
		notice_until=tick+3.8
var selected_chat=[]
var offered_unit=[]
var walking_from=false
var street_started=0.
var street_replay=[]
var browse_items=[]
var browse_page=0
var route_hash=-1
var bus_timer=0.
var bus_routes=[]
var riding=false

func street_prop(kind,pos,height,flip=false):
	var src=STREET_CUTS[kind]
	var size=Vector2(src.size.x/src.size.y,1.)*height
	draw_texture_rect_region(STREET_PROPS,Rect2(pos-size*.5,Vector2(-size.x if flip else size.x,size.y)),src)

func bar():
	super.bar()
	if g.visiting or g.building or watch_id>=0: return
	var n=g.community.unread()
	if compact and not g.community.messages: return
	button("streetPhone",26,535 if not compact or shortcuts else 299,174,49,"精灵手机"+("  ·  %d"%n if n else "  ›"),MOSS,WHITE,18)

func dialog():
	super.dialog()
	if g.visiting or watch_id>=0: return
	if panel=="世界地图" and not editing and overlay=="" and tool<0 and tracker<0:
		if not riding: button("walkStreet",196,92,164,47,"结束步行" if stroll.zone>=0 else "自由步行  ›",BERRY if stroll.zone>=0 else MOSS,WHITE,18)
		if stroll.zone>=0:
			rect(486,88,468,40,19,Color("423127e0"),GOLD,1)
			word(486,107,468,"点地面走动   ·   点建筑进门   ·   切换领地乘电梯",17,WHITE)
			return
		button("streetBrowse",1241,91,174,47,"街区漫步  ›",MOSS,WHITE,18)
		button("streetFair",1241,148,174,47,"星灯夜市  ›" if g.layout.zone!=1 else "珊瑚浅湾  ›",BERRY,WHITE,18)
		if g.layout.zone==0:
			button("streetRide",809,733,178,49,"环线巴士   ›",FACE,INK,18)
		if riding:
			button("streetAlight",523,658,394,48,"环线巴士    ·    沿途下车",MOSS,WHITE,19)
	elif walking_from and panel in ["屋内","店内"] and not suite_edit and not diary_open and not applicants_open:
		button("streetContinue",25,268,186,46,"继续漫步  ›",MOSS,WHITE,18)

func room_lights(night):
	super.room_lights(night)
	if home_area!=0 or home_id>=Community.N: return
	var mask=g.community.owned[home_id]
	if mask&1 or g.town.money.chairs[home_id]:
		shadow_at(Vector2(1211,486),92.)
		street_prop(5,Vector2(1211,395),196.)
	if mask&2:
		for j in 6: dot(1018,337,66.-j*8.,Color(1.,.79,.36,.065+.035*night))
		prop(3,Vector2(1018,393),Vector2(156,180))
	if mask&4: prop(4,Vector2(166,454),Vector2(196,167))

func draw_resident(p,scale_factor):
	if not g.visiting and g.community.attending(g,p.id):
		if p.level in range(suite_base,suite_base+3) and stories[p.level-suite_base].visible:
			var pos=suite_to_screen(Vector3(-1.9 if p.sharing else 1.9,(p.level-suite_base)*Suite.HEIGHT+2.43,2.))
			var id="communityGuest"+str(p.id)
			button(id,pos.x-87,pos.y-20,174,40,FRIENDS.NAMES[p.id]+" · "+STREET_LABELS[1+g.community.event(g)],FACE,INK,15)
		return
	super.draw_resident(p,scale_factor)

func watch_step():
	if watch_id>=0 and g.community.attending(g,watch_id) and neighborhood().now(g)-watch_begin<24.:
		if panel!=STREET or street_tab!=1+g.community.event(g):
			release_suite()
			watch_scene=STREET_LABELS[1+g.community.event(g)]
			street_open(1+g.community.event(g))
		return
	super.watch_step()

func street_open(tab):
	if g.visiting: return
	if panel!=STREET:
		street_from=panel
		street_zone=g.layout.zone
		if panel=="世界地图": end_chat(2.)
	riding=false
	panel=STREET
	street_tab=tab
	street_page=0
	street_started=house_time
	street_replay=[]
	street_reply=""
	if tab==0:
		if not g.community.messages:
			g.community.mail(g,0,Community.HELLO,3)
		select_chat(g.community.messages[0])
	if tab==1: refresh_street()
	buttons.clear()
	queue_redraw()

func select_chat(r):
	selected_chat=r
	r[6]=1
	offered_unit=g.community.destination(g,r[2]) if r[3]==Community.REQUEST else []
	street_reply=""

func refresh_street():
	browse_items=[]
	for j in g.layout.plots.size():
		var p=g.layout.plots[j]
		if p[1]!=street_zone: continue
		if j==0:
			for i in g.tenants: browse_items.append([j,15+i,FRIENDS.name_of(15+i)+"的家","主楼 · %d 楼"%(i+1)])
		if Flats.residential(p):
			for i in p[3].size():
				var who=p[3][i][1]
				var name="空房" if who<0 else FRIENDS.NAMES[who]+"的家"
				var mate=g.social.mate(who)
				if mate>=0: name=FRIENDS.NAMES[who]+"和"+FRIENDS.NAMES[mate]
				browse_items.append([j,who,name,("侧翼" if j==0 else building_name(j))+" · %d 楼"%(i+1),i])
		elif p[0] in Layout.STORES:
			var shop=g.town.outlet(p)
			var slot=Layout.STORES.find(p[0])%3
			var label="筹备中"
			if shop and shop.level[slot]:
				var w=shop.team.worker[slot]
				label=FRIENDS.NAMES[w]+"值班中" if w>=0 else "店员休息中"
			browse_items.append([j,-1,Layout.LABELS[p[0]],label+" · %d"%(j+1)])
		elif j!=0 and p[0] in [0,16,18,21]:
			browse_items.append([j,-1,Layout.LABELS[p[0]],"走进去看看"])
	browse_page=clampi(browse_page,0,maxi(0,(browse_items.size()-1)/6))

func enter_address(item):
	var j=item[0]
	var who=item[1]
	open_world()
	region(g.layout.plots[j][1])
	center_plot(j)
	remember_view(j)
	if who>=0:
		if who<15 and g.community.attending(g,who):
			street_open(1+g.community.event(g))
			return
		home_open(who)
	elif item.size()==5:
		enter_room(j)
		focus_suite(item[4])
	else: visit_item(j)
	walking_from=true
	buttons.clear()

func street_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: act("streetBack")
			KEY_SPACE: act("streetClock")
			KEY_LEFT: act("streetPrev")
			KEY_RIGHT: act("streetNext")
	elif e is InputEventMouseButton and e.pressed and not e.double_click:
		match e.button_index:
			MOUSE_BUTTON_RIGHT: act("streetBack")
			MOUSE_BUTTON_LEFT:
				var id=at(e.position)
				if id: act(id)
			MOUSE_BUTTON_WHEEL_UP: act("streetPrev")
			MOUSE_BUTTON_WHEEL_DOWN: act("streetNext")

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	if id=="streetPhone":
		street_open(0)
		return
	if id=="streetBrowse" or id=="streetContinue":
		if id=="streetContinue":
			release_suite()
			resume_view()
			walking_from=false
		street_open(1)
		return
	if id in ["streetFair","streetFairCart"]:
		street_open(3 if g.layout.zone==1 else 4)
		return
	if id=="streetRide" or id=="streetAlight":
		ride_bus(id=="streetRide")
		return
	if id.begins_with("communityGuest"):
		release_suite()
		resume_view()
		street_open(1+g.community.event(g))
		return
	if panel!=STREET:
		if riding and id not in ["streetSpeed","closer","farther"]: riding=false
		if walking_from and (id in ["mapBack","close"] or (id=="homeExit" and home_choice<0)):
			release_suite()
			resume_view()
			walking_from=false
			street_open(1)
			g.save()
			return
		if id=="homeFind" or panel=="世界地图": walking_from=false
		super.act(id)
		return
	var c=g.community
	if id.begins_with("streetTab"):
		street_open(int(id.trim_prefix("streetTab")))
	elif id.begins_with("streetZone"):
		street_zone=int(id.trim_prefix("streetZone"))
		browse_page=0
		refresh_street()
	elif id.begins_with("address"):
		enter_address(browse_items[int(id.trim_prefix("address"))])
	elif id.begins_with("chatRow"):
		select_chat(c.messages[int(id.trim_prefix("chatRow"))])
	elif id.begins_with("chatReply"):
		if c.reply(g,selected_chat,int(id.right(1)),offered_unit):
			street_reply="已送达" if selected_chat[3]!=Community.REQUEST or selected_chat[5]==2 else "搬家完成，旧房已腾空"
			g.save()
		else:
			offered_unit=c.destination(g,selected_chat[2])
			street_reply="请确认房源、存款，并等住户空闲"
	elif id.begins_with("stall"):
		var slot=int(id.right(1))
		street_reply=Community.SNACKS[slot]+"   ·   "+str(Community.TICKET[slot])+" 金币   ·   累计售出 %d 份"%stall_sales(slot)
	else:
		match id:
			"streetBack":
				panel=street_from
				g.save()
			"streetClock": g.speed=(g.speed+1)%4
			"streetNext","streetPrev":
				var delta=1 if id=="streetNext" else -1
				if street_tab==0:
					street_page=posmod(street_page+delta,maxi(1,ceili(c.messages.size()/5.)))
					select_chat(c.messages[street_page*5])
				elif street_tab==1: browse_page=posmod(browse_page+delta,maxi(1,ceili(browse_items.size()/6.)))
			"chatFind":
				var i=selected_chat[2]
				if c.attending(g,i): street_open(c.event(g)+1)
				elif selected_chat[3]==Community.SUPPER:
					var b=selected_chat[4]
					street_open(2)
					street_replay=[i,b]
				elif g.daily.tier(g,i)>=0:
					home_open(i)
				else: begin_watch(i)
			"streetInvite": invite_for_dinner()
			"streetAgain":
				street_started=house_time
				if c.event(g)==Community.DINNER: street_replay=c.scene.slice(3)
	buttons.clear()
	queue_redraw()

func invite_for_dinner():
	var c=g.community
	if c.event(g):
		street_reply="等这场活动结束再约吧"
		return
	if g.hour<6. or g.hour>=21.:
		street_reply="明天早上六点以后再约吧"
		return
	for i in Community.N:
		var a=(g.day+i)%Community.N
		if not g.social.can_meet(g,a): continue
		var b=g.social.guest(g,a,true)
		if b>=0 and g.social.supper(g,a,b):
			if not c.event(g): c.dinner(g,a,b)
			street_started=house_time
			street_reply=""
			street_replay=[]
			g.save()
			return
	street_reply="邻居们正在忙，稍后再约吧"

func stall_sales(k):
	var n=0
	for row in g.community.snacks: n+=row[k]
	return n

func _draw():
	if framing and panel=="世界地图":
		friend_boxes.clear()
		draw_world_scene()
		buttons.clear()
		return
	if panel!=STREET:
		super._draw()
		return
	buttons.clear()
	draw_street_page()
	if watch_id>=0:
		draw_watch_bar()
		return
	rect(179,17,1064,63,26,Color("452b24f3"),GOLD,2,6)
	for j in STREET_LABELS.size():
		button("streetTab"+str(j),189+174*j,25,165,45,STREET_LABELS[j],FACE if j==street_tab else MOSS,INK if j==street_tab else WHITE,19)
	button("streetBack",24,24,135,47,"‹  返回",FACE,INK,19)
	var m=Day.now(g)%1440
	button("streetClock",1261,24,154,47,"%02d:%02d   %s"%[m/60,m%60,["暂停","1×","3×","8×"][g.speed]],MOSS,WHITE,18)
	if street_reply and tick<notice_until:
		rect(436,92,568,49,20,PAPER,GOLD,2,4)
		word(437,117,566,street_reply,20,BERRY)

func draw_street_page():
	match street_tab:
		0: draw_phone()
		1: draw_addresses()
		2: draw_dinner()
		3: draw_cove()
		4: draw_bazaar()

func street_backdrop(tex):
	draw_texture_rect(tex,Rect2(0,0,1440,810),false)
	draw_rect(Rect2(0,0,1440,810),Color("2e162179"))

func flip_pages(x,y,w,page,total):
	button("streetPrev",x,y,98,45,"‹ 上页",HONEY,INK,18)
	word(x+100,y+22,w-200,"%d  /  %d"%[page+1,maxi(1,total)],18,BROWN)
	button("streetNext",x+w-98,y,98,45,"下页 ›",HONEY,INK,18)

func draw_phone():
	street_backdrop(ROOM_VIEWS[0])
	var c=g.community
	rect(110,109,1220,658,41,PAPER,GOLD,3,14)
	rect(587,133,709,603,36,Color("dcecdf"),Color("b6d2bd"),2)
	word(145,163,402,"邻里消息     ·     %d 条未读"%c.unread(),25,MOSS)
	var first=street_page*5
	for n in range(first,mini(first+5,c.messages.size())):
		var row=c.messages[n]
		var y=201+(n-first)*93
		var selected=is_same(row,selected_chat)
		var hot=target("chatRow"+str(n),143,y,410,84)
		rect(143,y,410,84,23,MOSS if selected else Color("ffe4bd") if hot else Color("f5e5ca"))
		paint_actor(Crew.resting(row[2],house_time),Vector2(192,y+42),83.)
		var label=FRIENDS.NAMES[row[2]]
		word(247,y+25,166,label,21,WHITE if selected else INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(399,y+25,129,"第 %d 天  %02d 时"%[row[0],row[1]],15,FACE if selected else BROWN)
		var topic=["日常问候","新家具","换房申请","乔迁之喜","敲门做客","浅湾游泳","逛夜市","新阅读椅","存钱计划","人生纪念","晋升申请","散步礼物"][row[3]]
		word(247,y+57,275,topic+("   ·   已回复" if row[5] else ""),17,FACE if selected else BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		if not row[6]: dot(530,y+57,7,CORAL)
	flip_pages(154,686,387,street_page,ceili(c.messages.size()/5.))
	var r=selected_chat
	if not r: return
	var i=r[2]
	var moving=r[3]==Community.REQUEST
	var funds=g.town.money.balance(i)
	word(618,181,650,FRIENDS.NAMES[i]+"    ·    "+FRIENDS.SPECIES[i],26,MOSS)
	paint_actor(Crew.resting(i,house_time),Vector2(715,298),201.)
	rect(815,228,451,129,24,Color("fffdf7"),Color("d2c6a8"),2,4)
	var lines=c.body(g,r).split("\n")
	for j in lines.size(): word(824,270+j*42,434,lines[j],20,INK)
	var furniture=c.owned[i] | int(g.town.money.chairs[i]>0)
	var summary="钱包 %d 金币     ·     家具 %d / 3"%[funds,range(3).filter(func(k):return furniture&(1<<k)).size()]
	word(628,399,630,summary,19,MOSS)
	if r[5]:
		rect(766,449,474,75,24,MOSS)
		var reply="同意搬家，欢迎来新家！" if moving else "谢谢你告诉我，今天也要开心呀！"
		if r[5]==2: reply="先等等，我们晚些再聊。"
		word(773,486,460,reply,21,WHITE)
		word(622,577,641,"已送达    ·    "+("心情和社交有所恢复" if r[5]==1 and not moving else "收到房东的答复了"),18,MOSS)
	else:
		if moving:
			if offered_unit:
				var j=offered_unit[0]
				var name="主楼侧翼" if not j else building_name(j)
				word(605,453,671,"%s · %d 楼   ›   %s"%[name,offered_unit[1]+1,Day.PLANS[offered_unit[2]]],21,INK)
				word(605,495,671,"住户支出 %d  ·  预留 %d  ·  租期与房租不变"%[offered_unit[3],c.reserve(g,i)],18,BROWN)
			else: word(605,470,671,"同一领地暂无适合的空房，招租中的房间会保留",19,BROWN)
		else: word(605,473,671,"房东，想怎么回复？",20,MOSS)
		if not moving or (offered_unit and funds>=offered_unit[3]+c.reserve(g,i)):
			button("chatReply1",643,542,293,56,"同意搬家" if moving else "送一句鼓励",BERRY,WHITE,19)
		elif offered_unit:
			word(643,569,293,"还需存 %d 金币"%(offered_unit[3]+c.reserve(g,i)-funds),18,BERRY)
		button("chatReply2",963,542,269,56,"晚些再聊",FACE,INK,19)
	button("chatFind",681,643,521,54,("翻开精灵人生   ›" if r[3] in [Community.CHAPTER,Community.REVIEW] else "去看"+FRIENDS.NAMES[i]+"   ›"),MOSS,WHITE,20)

func draw_addresses():
	street_backdrop(BAZAAR if g.hour>=18 else TERRACE)
	rect(101,115,1238,646,38,PAPER,GOLD,3,15)
	for z in 3:
		button("streetZone"+str(z),298+285*z,148,266,57,Layout.REGIONS[z],SHADES[z] if z==street_zone else HONEY,WHITE if z==street_zone else INK,22)
	var first=browse_page*6
	for k in range(first,mini(first+6,browse_items.size())):
		var item=browse_items[k]
		var x=145+588*((k-first)%2)
		var y=235+143*((k-first)/2)
		var hot=target("address"+str(k),x,y,559,127)
		rect(x,y,559,127,24,Color("ffe0ab") if hot else Color("f5e4c7"),Color("e3bc84"),2,3)
		draw_icon(g.layout.plots[item[0]][0],Rect2(x+15,y+8,114,111))
		word(x+144,y+42,315,item[2],23,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(x+144,y+85,318,item[3],18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		if item[1]>=0: room_sprite(item[1],Vector2(x+486,y+112),113.,"idle",house_time*.4)
		else: word(x+455,y+63,77,"进入 ›",19,MOSS)
	if not browse_items: word(243,420,956,"这里还没有能走访的店铺或住宅，去地图布置吧。",24,BROWN)
	flip_pages(430,683,580,browse_page,ceili(browse_items.size()/6.))

func live_guests(k):
	var c=g.community
	if c.event(g)!=k: return []
	return c.scene.slice(3).filter(func(i):return c.attending(g,i))

func draw_dinner():
	var ids=street_replay if street_replay else live_guests(Community.DINNER)
	var t=house_time-street_started
	if ids.size()!=2:
		moment_scene(HEARTH)
		moment_text("傍晚五点，邻居们会相约来做客")
		word(87,652,1266,"找两位同一领地、今天还没有一起用餐的邻居",25,MOSS)
		button("streetInvite",517,700,406,61,"现在约一桌饭",BERRY,WHITE,22)
		return
	var a=ids[0]
	var b=ids[1]
	if t<6.4:
		moment_scene(ROOM_VIEWS[0])
		moment_actor(a,Vector2(542,527),307.,t,"link" if t>4. else "",(t-4.)/2.4)
		if t<1.6:
			var knock=absf(sin(t*TAU*1.6))
			word(1056,261-knock*12.,235,"咚   咚   咚",26,GOLD)
			moment_text("门口传来轻轻的敲门声……")
		else:
			if t<4.53: arrival(b,Vector2(906,523),306.,t-1.6)
			else: moment_actor(b,Vector2(906,523),306.,t,"link",(t-4.53)/2.,true)
			var u=smoothstep(4.7,6.2,t)
			var x=lerpf(835.+446.*(1.-smoothstep(1.6,4.15,t)),615.,u)
			treat(1,Vector2(x,488.-38.*sin(u*PI)),104.)
			moment_text("我带来了"+Social.GIFT[b]+"，送给你！")
	else:
		var phase=t-6.4
		if phase>12.: phase=8.+fposmod(phase-12.,4.)
		play_moment([g.day,17,Social.SUPPER,a,b,0],phase+3.)
	word(48,640,1344,FRIENDS.NAMES[a]+"  和  "+FRIENDS.NAMES[b]+"    ·    "+Social.DISH[a],28,MOSS)
	word(64,731,856,("回忆重播" if street_replay else "正在做客")+"    ·    礼物和这次相聚已记进朋友圈",20,BROWN)
	button("streetAgain",983,695,349,60,"再看一遍",MOSS,WHITE,20)

func draw_cove():
	var t=house_time
	moment_scene(COVE)
	var ids=live_guests(Community.BEACH)
	for n in 83:
		var k=fposmod(t*.35+n*.173,1.)
		var x=145.+fposmod(n*437.12+18.*sin(t+n),1160.)
		var y=249.+fposmod(n*151.71,302.)
		line(x,y,x+6.+n%11,y+sin(n),Color(1.,1.,.95,.72*sin(PI*k)),1.6)
	for n in ids.size():
		var i=ids[n]
		var size=225.+n*11.
		var time=t*Crew.TEMPO[i]*.76+n*2.
		var center=Vector2(314+n*402+95.*sin(time*.55),330.+n*52.+8.*sin(time*2.2))
		var ring=center+Vector2(0,size*.206)
		var tex=STREET_CUTS[4]
		var w=size*.82
		var h=w*tex.size.y/tex.size.x
		var dest=Rect2(ring-Vector2(w,h)*.5,Vector2(w,h))
		for j in 3:
			var u=fposmod(time*.43+j*.3333,1.)
			draw_set_transform(ring,0.,Vector2(1.,.33))
			draw_arc(Vector2.ZERO,w*(.45+.4*u),0.,TAU,48,Color(1.,1.,1.,.87*(1.-u)),3.,true)
			draw_set_transform(Vector2.ZERO)
		draw_texture_rect_region(STREET_PROPS,dest,tex)
		paint_actor(Crew.cycle(i,"soak",time/2.75),center,size,cos(time*.55)<0)
		draw_texture_rect_region(STREET_PROPS,Rect2(ring-Vector2(w*.5,0),Vector2(w,h*.5)),Rect2(tex.position+Vector2(0,tex.size.y*.5),tex.size*Vector2(1.,.5)))
		for j in 8:
			var f=fposmod(time*.9+j*.161,1.)
			var pt=ring+Vector2((.38+f*.28)*w*(1 if j%2 else -1),-28.*sin(f*PI))
			dot(pt.x,pt.y,3.8*(1.-f),Color("e2ffff"))
	word(72,635,1296,"珊瑚浅湾    ·    "+("、".join(ids.map(func(i):return FRIENDS.NAMES[i]))+"在游泳" if ids else "潮水很轻，沙滩上静悄悄的"),26,MOSS)
	word(58,716,1324,"夏季中午十二点和下午两点，海边和开通电梯的领地会有精灵来消暑。",21,BROWN)

func draw_bazaar():
	moment_scene(BAZAAR)
	var ids=live_guests(Community.MARKET)
	var t=house_time
	for k in 3:
		var x=264.+k*458.
		for n in 6:
			var f=fposmod(t*.22+n*.371+k*.51,1.)
			var px=x+sin(n*57.+t*.5)*128.
			dot(px,446.-f*245.,2.+n*.35,Color(1.,.82,.43,.92*sin(PI*f)))
		if k<ids.size():
			var i=ids[k]
			var phase=fposmod(t*Crew.TEMPO[i]+k*3.1,13.)
			var back=phase>9.5
			var moving=phase<3.5 or back
			var u=smoothstep(0.,3.5,phase) if not back else 1.-smoothstep(9.5,13.,phase)
			var base=Vector2(x+lerpf(-123.,75.,u),537.+sin(PI*u)*6.)
			if moving:
				var foot=base-Vector2(0,198.*(Crew.FEET[i]-.5))
				shadow_at(base,48.)
				paint_actor(Crew.frame(i,"move",Crew.step_index(i,u,198.,198.,3.5)),foot,198.,back)
			else:
				var snack=g.community.messages.filter(func(r):return r[0]==g.day and r[2]==i and r[3]==Community.NIGHT)
				var clip=("lantern" if snack[0][4]==2 else "taste") if snack else "idle"
				moment_actor(i,base,198.,t,clip,(phase-3.5)/3.,true)
		var label=Community.SNACKS[k]+"    ·    %d 金币"%Community.TICKET[k]
		button("stall"+str(k),x-178,611,356,61,label,[BERRY,MOSS,SHADES[2]][k],WHITE,21)
		if g.hour>=18. and g.hour<22.: target("stallSpot"+str(k),x-175,183,350,361)
	var text="每天 18:00 – 22:00 亮灯营业    ·    现在是开市前的预览"
	if g.hour>=18. and g.hour<22.:
		text="星灯夜市    ·    "+("、".join(ids.map(func(i):return FRIENDS.NAMES[i]))+"正在逛街" if ids else "等候下一批客人")+"    ·    点摊位查看销量"
	word(45,731,1350,text,21,MOSS)

# Local shuttle follows the same obstacle grid as walkers. Each stop has a dwell time.
func plan_bus():
	g.commute.refresh(g)
	if route_hash==g.commute.revision: return
	route_hash=g.commute.revision
	bus_routes.clear()
	var stops=[]
	for j in g.layout.plots.size():
		var p=g.layout.plots[j]
		if p[1]==0 and (j<4 or p[0] in [Layout.PARK,Layout.SIGHT,Layout.APARTMENT,Layout.LIFT]):
			stops.append(j)
			if stops.size()>=9: break
	if stops.size()<2: return
	var plots=g.layout.plots
	for n in stops.size():
		var a=stops[n]
		var b=stops[(n+1)%stops.size()]
		var curve=g.commute.path(g.layout,0,plots[a][2],plots[b][2])
		if not curve:
			bus_routes.clear()
			return
		bus_routes.append([curve,maxf(1.,curve.get_baked_length()/99.),a,b])

func bus_pose():
	if not bus_routes: return []
	var duration=0.
	for r in bus_routes: duration+=r[1]+2.
	var time=fposmod(street_time,duration)
	for r in bus_routes:
		if time>=r[1]+2.:
			time-=r[1]+2.
			continue
		var u=clampf((time-2.)/r[1],0.,1.)
		var curve=r[0]
		var length=curve.get_baked_length()
		var distance=length*(u-.12*sin(TAU*u))
		var pos=curve.sample_baked(distance)
		var tangent=curve.sample_baked(minf(distance+18.,length))-curve.sample_baked(maxf(0.,distance-18.))
		return [pos,tangent.x<0,r[2],r[3],time<2.]
	return []

func ride_bus(on):
	riding=on
	if not riding: return
	plan_bus()
	var pose=bus_pose()
	if not pose or not (g.hour>=6. and g.hour<23.):
		riding=false
		notify("环线运营时间 06:00 – 23:00，请留出连通的道路")
		return
	end_chat(3.)
	tracker=-1
	magnify=maxf(magnify,1.54)
	focus=pose[0]-Vector2(0,57)
	limit_view()
	if not g.speed: g.speed=1

func _process(dt):
	super._process(dt)
	if panel=="世界地图" and not g.visiting and not editing and not framing and watch_id<0:
		stroll.advance(self,dt)
	else: stroll.iris=maxf(0.,stroll.iris-dt*4.)
	if panel!="世界地图" or g.visiting or g.layout.zone!=0 or editing or tool>=0 or overlay!="" or watch_id>=0 or g.hour<6. or g.hour>=23.:
		riding=false
		return
	bus_timer-=dt
	if bus_timer<=0. or route_hash!=g.commute.revision:
		plan_bus()
		bus_timer=.3
	if riding:
		var pose=bus_pose()
		if not pose: riding=false
		else:
			focus=focus.lerp(pose[0]-Vector2(0,57),1.-exp(-dt*8.))
			limit_view()

var cart_site
var cart_revision=-1

func cart_corner():
	if cart_revision==g.commute.revision: return cart_site
	cart_revision=g.commute.revision
	var base=g.layout.plots[0][2]
	cart_site=g.layout.free_site(0,base+Vector2(-169,87),Layout.LIFT)
	return cart_site

func draw_locals():
	if g.visiting:
		super.draw_locals()
		return
	if g.layout.zone==0:
		if g.hour>=18. and g.hour<22.:
			var here=cart_corner()
			if here!=null:
				street_shadow(here,62.)
				street_prop(3,here-Vector2(0,69),145.)
				if overlay=="" and watch_id<0:
					var center=screen_point(here-Vector2(0,69))
					target("streetFairCart",center.x-60*magnify,center.y-65*magnify,120*magnify,130*magnify)
		if g.hour>=6. and g.hour<23.:
			var pose=bus_pose()
			if pose and maxi(pose[2],pose[3])<g.layout.plots.size():
				var base=pose[0]
				street_shadow(base,61.)
				street_prop(0,base-Vector2(0,43),86.,pose[1])
				if riding:
					var label=("停靠  ·  " if pose[4] else "下一站  ·  ")+Layout.LABELS[g.layout.plots[pose[2] if pose[4] else pose[3]][0]]
					rect(base.x-89,base.y-126,178,33,15,FACE,GOLD,2)
					word(base.x-89,base.y-110,178,label,16,INK)
	super.draw_locals()

func canopy(center,size,who):
	var dx=1. if who%2 else -1.
	var tilt=.06*sin(street_time*2.1+who)
	draw_set_transform(center+Vector2(dx*size*.16,-size*.54),tilt)
	street_prop(2,Vector2.ZERO,size*.93,dx<0)
	draw_set_transform(Vector2.ZERO)

func ride_cycle(who,frame,point,size):
	if frame.zone!=0 or FRIENDS.HOME[who]!=0 or frame.collecting or frame.goods>=0 or frame.ride: return false
	if neighborhood().weather(g.day) in [4,7] or frame.action=="送快递" or frame.action=="投递包裹": return false
	if not frame.has("peer"):
		if frame.action not in ["上班","回家"] or g.commute.trips[who].first.get_baked_length()<480.: return false
		var h=size*1.22
		var bus=point-Vector2(0,h*.5)
		street_prop(0,bus,h,frame.left)
		var rider=bus+Vector2(h*(-.14 if frame.left else .14),-h*.073)
		paint_actor(Crew.resting(who,street_time),rider,h*.293,frame.left)
		return true
	if frame.peer>=0: return false
	var lean=sin(frame.frame*PI/6.)
	var center=point-Vector2(0,size*(.76+.019*lean))
	paint_actor(Crew.frame(who,"sit",9),center,size*.87,frame.left)
	street_prop(1,point-Vector2(0,size*.31),size*.65,frame.left)
	for j in [-1,1]:
		var hub=point+Vector2(j*.31,-.18)*size
		var spoke=Vector2.from_angle(frame.frame*PI/6.*(-1. if frame.left else 1.))*size*.106
		draw_line(hub-spoke,hub+spoke,Color(1.,.95,.76,.71),maxf(1.,size*.016),true)
	return true
