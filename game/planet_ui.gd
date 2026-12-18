extends "res://game/design_ui.gd"

const Postcard=preload("res://game/postcard.gd")
const STAR="我的星球"
const SKY=Color("24234e")
const STARDUST=Color("ffda87")
const LILAC=Color("c7ceff")
const TASK_ICONS={"care":"租客","design":"装修","travel":"扩建","friend":"租客","sold":"coin","wish":"招租"}
var starmap
var nebula
var globe
var tab_index=0
var badge_page=0
var form=""
var name_box
var alert=""
var turning_planet=false
var turn_x=0.
var gain_time=0.
var gain_text=""
var flash_start=-5.
var switching=false

func reward(points,promoted):
	gain_text=("升到 Lv.%d   ·   "%g.planet.level() if promoted else "")+"星球经验 +%d"%points
	gain_time=3.1
	if promoted: g.chimes.ding([659,830,988,1319])

func _process(dt):
	super._process(dt)
	gain_time=maxf(0.,gain_time-dt)
	if panel==STAR and globe: globe.animate(tick,dt,turning_planet)

func open_star():
	panel=STAR
	toast_time=0.
	form=""
	tab_index=0
	badge_page=0
	g.pressed=false
	g.dragging=false
	if not g.online: g.galaxy.refresh(g.planet)
	if not nebula:
		nebula=GradientTexture2D.new()
		nebula.width=768
		nebula.height=432
		nebula.fill=GradientTexture2D.FILL_RADIAL
		nebula.fill_from=Vector2(.23,.46)
		nebula.fill_to=Vector2(.665,.46)
		nebula.gradient=Gradient.new()
		nebula.gradient.colors=PackedColorArray([Color("5e69b3"),Color("363975"),Color("18183c")])
		nebula.gradient.offsets=PackedFloat32Array([0.,.43,1.])
	starmap=SubViewport.new()
	starmap.own_world_3d=true
	starmap.transparent_bg=true
	starmap.size=Vector2i(828,828)
	starmap.msaa_3d=Viewport.MSAA_2X if g.economy else Viewport.MSAA_4X
	add_child(starmap)
	globe=preload("res://game/orbit.gd").new()
	starmap.add_child(globe)
	globe.create(g)

func close_star():
	panel=""
	form=""
	turning_planet=false
	if name_box:
		name_box.queue_free()
		name_box=null
	if starmap:
		starmap.queue_free()
		starmap=null
		globe=null

func start_form(mode):
	form=mode
	alert=""
	name_box=LineEdit.new()
	name_box.position=Vector2(709,354)
	name_box.size=Vector2(492,65)
	name_box.placeholder_text="在这里粘贴 STAR1- 开头的邀请码" if mode=="invite" else "输入星球名字"
	name_box.max_length=Postcard.MAX_CODE+1 if mode=="invite" else 10
	name_box.alignment=HORIZONTAL_ALIGNMENT_CENTER
	name_box.add_theme_font_override("font",font)
	name_box.add_theme_font_size_override("font_size",19 if mode=="invite" else 25)
	name_box.add_theme_color_override("font_color",INK)
	name_box.add_theme_color_override("font_placeholder_color",BROWN)
	name_box.add_theme_color_override("caret_color",INK)
	var style=StyleBoxFlat.new()
	style.bg_color=WHITE
	style.set_corner_radius_all(15)
	style.set_border_width_all(2)
	style.border_color=GOLD
	for key in ["normal","focus"]: name_box.add_theme_stylebox_override(key,style)
	name_box.text=g.planet.name if mode=="rename" else ""
	name_box.text_changed.connect(func(_s): alert="")
	name_box.text_submitted.connect(func(_s): confirm_form())
	add_child(name_box)
	name_box.grab_focus()
	name_box.select_all()

func cancel_form():
	name_box.queue_free()
	name_box=null
	form=""
	alert=""

func confirm_form():
	if switching or form=="": return
	var label=name_box.text.strip_edges()
	if form=="invite":
		var card=Postcard.decode(label)
		if not card:
			alert="邀请码无效，请粘贴完整的星球邀请函"
			return
		if g.save()!=OK:
			alert="保存失败，暂时不能出发"
			return
		switching=true
		g.get_tree().set_meta("postcard",card)
		g.get_tree().reload_current_scene.call_deferred()
		return
	alert=g.galaxy.name_error(label,g.galaxy.active if form=="rename" else -1)
	if alert!="": return
	if form=="rename":
		var old=g.planet.name
		g.planet.name=label
		if g.save()!=OK:
			g.planet.name=old
			alert="改名没有保存，请检查磁盘空间"
			return
		cancel_form()
		return
	if g.save()!=OK:
		alert="当前进度保存失败，未新建星球"
		return
	var slot=g.galaxy.create(label)
	if slot<0:
		alert="未能新建，请检查存档位置"
		return
	cancel_form()
	change_slot(slot)

func change_slot(slot):
	if switching: return
	if g.save()!=OK or not g.galaxy.choose(slot):
		notify("切换失败，仍留在当前星球")
		g.galaxy.refresh(g.planet)
		return
	switching=true
	g.get_tree().reload_current_scene.call_deferred()

func star_input(e):
	if switching: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if form!="": cancel_form()
		else: close_star()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and turning_planet:
		globe.spin+=(e.position.x-turn_x)*.011
		turn_x=e.position.x
	if not e is InputEventMouseButton: return
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		if form!="": cancel_form()
		else: close_star()
		return
	if e.button_index!=MOUSE_BUTTON_LEFT: return
	turning_planet=false
	if not e.pressed: return
	var id=at(e.position)
	if form!="" and id not in ["submit","cancelName","starClose"]: return
	if id!="": star_action(id)
	elif Rect2(59,124,514,426).has_point(e.position):
		turn_x=e.position.x
		turning_planet=true

func act(id):
	if id=="planet":
		open_star()
		return
	super.act(id)

func star_action(id):
	var p=g.planet
	var n=int(id.right(1))
	if id=="starClose": close_star()
	elif id in ["rename","create","invite"]: start_form(id)
	elif id=="example":
		start_form("invite")
		name_box.text=Postcard.example()
		confirm_form()
	elif id=="share":
		var code=Postcard.encode(g)
		if code.is_empty(): notify("星球太大，暂时无法生成邀请函")
		else:
			DisplayServer.clipboard_set(code)
			notify("邀请函已复制，发给朋友就可以了")
	elif id=="cancelName": cancel_form()
	elif id=="submit": confirm_form()
	elif id.begins_with("tab"): tab_index=n
	elif id=="page": badge_page=1-badge_page
	elif id.begins_with("choose"): change_slot(n)
	elif id.begins_with("tour"):
		if g.save()!=OK: return
		switching=true
		g.get_tree().set_meta("tour_slot",n)
		g.get_tree().reload_current_scene.call_deferred()
	elif id.begins_with("paint"):
		if p.level()>=p.SKIN_AT[n]:
			p.skin=n
			globe.paint_ocean(p)
			g.save()
		else: notify("升到 Lv.%d 解锁%s"%[p.SKIN_AT[n],p.SKINS[n]])
	elif id.begins_with("badge"):
		if p.equip(n):
			g.save()
			flash_start=tick
			g.chimes.ding([988,1319])
	elif id.begins_with("claim"):
		var pay=p.collect(n)
		if pay:
			g.coins+=pay
			g.save()
			notify("收到每日奖励   +%d 金币"%pay)
			g.chimes.ding([784,988])
			flash_start=tick
	elif id.begins_with("task"):
		var key=p.daily[n]
		close_star()
		match key:
			"design": selected=0; act("装修")
			"care": g.reset_camera()
			"travel","friend": act("world")
			"wish": act("信箱")
			"sold": act("街区")
		notify(p.TASKS[key][1])

func sparkle(x,y,r,color):
	var path=PackedVector2Array()
	for j in 8:
		var a=j*PI/4.
		path.append(Vector2(x,y)+Vector2(sin(a),cos(a))*r*(1. if j%2==0 else .294))
	draw_colored_polygon(path,color)

func planet_icon(x,y,r,c):
	dot(x,y,r,c.darkened(.24))
	dot(x-.06*r,y-.105*r,r*.888,c)
	dot(x-.28*r,y-.46*r,.19*r,c.lightened(.55))
	draw_set_transform(Vector2(x,y),-.377,Vector2(1.,.354))
	draw_arc(Vector2.ZERO,1.386*r,-.683,PI+.692,42,STARDUST,2.81,true)
	draw_set_transform(Vector2.ZERO)

func bar():
	super.bar()
	var p=g.planet
	var hovering=target("planet",923,21,249,59)
	rect(923,23,249,55,26,SKY.lightened(.13) if hovering else SKY,STARDUST,2,6)
	planet_icon(960,49,17,p.PAINT[p.skin])
	var heading="我的星球"
	if g.online: heading="云端星球" if g.net.problem=="" else "同步暂停"
	word(990,44,160,heading+"   Lv.%d"%p.level(),18,WHITE if heading!="同步暂停" else STARDUST)
	rect(997,60,145,6,3,Color("515076"))
	rect(997,60,maxf(6.,145.*ratio()),6,3,STARDUST)
	if p.pending():
		dot(1157,29,10,WHITE)
		dot(1157,29,8,CORAL)
	if gain_time>0.:
		var w=font.get_string_size(gain_text,0,-1,17).x+30.
		rect(1045-w*.5,89,w,38,18,SKY)
		word(1045-w*.5,108,w,gain_text,17,STARDUST)

func ratio():
	var p=g.planet
	var rank=p.level()
	if rank==p.LIMIT: return 1.
	return float(p.xp()-p.threshold(rank))/(p.threshold(rank+1)-p.threshold(rank))

func _draw():
	if g.visiting:
		draw_tour()
		return
	if panel!=STAR:
		super._draw()
		return
	buttons.clear()
	var p=g.planet
	draw_texture_rect(nebula,Rect2(0,0,1440,810),false)
	for k in 128:
		var x=posmod(k*2537,1439)
		var y=posmod(k*k*173+53,809)
		var scale_star=1.+.24*sin(tick*1.46+k)
		if k%6==1: sparkle(x,y,scale_star*(4+k%5),STARDUST)
		else: dot(x,y,scale_star*(1.+k%3*.42),Color("c2ceffb4"))
	for j in 2:
		draw_set_transform(Vector2(308,335),-.385,Vector2(1.,.486))
		draw_arc(Vector2.ZERO,285.+j*13.,0,TAU,146,Color("ccd5ff3a"),1.25,true)
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect(starmap.get_texture(),Rect2(36,57,554,554),false)
	if tick-flash_start<1.1:
		var t=(tick-flash_start)/1.1
		for i in 17:
			var v=Vector2.from_angle(i*TAU/17.)
			var loc=Vector2(311,353)+v*(126.+t*152.)
			sparkle(loc.x,loc.y,12.*(1.-t),STARDUST)
	word(44,52,545,p.name,33,WHITE)
	button("rename",489,33,77,38,"改名",Color("494779"),WHITE,16)
	word(92,566,439,"左右拖动旋转星球",16,LILAC)
	word(65,619,500,"Lv.%d    %s"%[p.level(),p.title()],28,STARDUST)
	rect(106,650,418,14,7,Color("514e78"))
	rect(106,650,maxf(14.,418.*ratio()),14,7,STARDUST)
	var to_go="已达满级" if p.level()==p.LIMIT else "还差 %d 升级"%(p.threshold(p.level()+1)-p.xp())
	word(56,690,515,"%d 经验    ·    %s"%[p.xp(),to_go],18,WHITE)
	for k in p.PAINT.size():
		var x=191+k*62
		var locked=p.level()<p.SKIN_AT[k]
		var hi=target("paint"+str(k),x-24,713,48,68)
		dot(x,739,22,STARDUST if p.skin==k else (WHITE if hi else SKY))
		dot(x,739,18,p.PAINT[k].darkened(.32 if locked else 0.))
		if locked:
			draw_arc(Vector2(x,736),4.6,PI,TAU,18,WHITE,2.,true)
			rect(x-6.5,736,13,10,3,WHITE)
		word(x-31,776,62,"Lv.%d"%p.SKIN_AT[k] if locked else p.SKINS[k],14,LILAC)
	rect(601,52,749,704,34,FACE,GOLD,3,14)
	button("starClose",1275,76,46,44,"×",Color("f3d9b4"),INK,25)
	var tabs=["每日任务","成就称号","全球榜","好友","云存档"] if g.online else ["每日任务","成就称号","本机星球榜","星球邀请函","星球广场"]
	for j in tabs.size():
		var on=tab_index==j
		var fill=TEAL if on else (Color("ffda95") if j==4 else Color("f5dfbf"))
		button("tab"+str(j),632+j*127,93,118,52,tabs[j],fill,WHITE if on else INK,18)
	if p.finished.size()>p.claimed.size(): dot(741,100,7,CORAL)
	for i in p.BADGES.size():
		if p.earned(i) and i not in p.medals:
			dot(868,100,7,CORAL)
			break
	if form!="": draw_form()
	elif tab_index==0: draw_daily(p)
	elif tab_index==1: draw_badges(p)
	else: draw_social_tab()
	if toast_time>0:
		rect(680,10,575,45,22,TEAL)
		word(680,32,575,toast,18,WHITE)

func draw_social_tab():
	if tab_index==2: draw_ranks()
	else: draw_invites()

func draw_daily(p):
	word(647,199,380,Climate.Village.date(g.day)+"    ·    已完成 %d / 3"%p.finished.size(),22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	icon("coin",1185,198)
	word(1206,198,92,str(g.coins),21)
	for i in 3:
		var key=p.daily[i]
		var info=p.TASKS[key]
		var y=238+i*131
		var done=key in p.finished
		var paid=key in p.claimed
		rect(640,y,668,114,21,Color("fffaf0"),Color("ecd0aa"),2)
		dot(697,y+57,36,PALE[i])
		icon(TASK_ICONS[key],697,y+57)
		word(750,y+34,368,info[0],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(750,y+77,376,("已获得" if done else "+")+"%d 经验    ·    %d 金币"%[info[2],info[3]],17,TEAL if done else BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		if paid: word(1116,y+56,161,"已领取  ✓",19,TEAL)
		else: button(("claim" if done else "task")+str(i),1118,y+30,160,53,"领金币" if done else "去完成",Color("ffbe6a") if done else TEAL,INK if done else WHITE,19)
	word(636,665,671,"经验自动到账，金币请在游戏时间零点前领取。",18,BROWN)
	word(636,705,671,"扩建、签约、经营店铺和结交伙伴也能获得经验。",17,BROWN)

func draw_badges(p):
	for j in 4:
		var i=j+4*badge_page
		var a=p.BADGES[i]
		var y=180+j*117
		var ok=p.earned(i)
		rect(641,y,666,103,19,Color("fffbf1"),Color("efd9ba"),2)
		dot(696,y+52,33,Color("f9ce88") if ok else Color("e8dcca"))
		sparkle(696,y+52,24,Color("d68037") if ok else Color("ac9474"))
		word(750,y+31,362,a[2]+"   ·   "+a[4],20,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(750,y+71,363,a[3],17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		if ok:
			var equipped=p.title_id==i
			button("badge"+str(i),1124,y+25,151,51,"取消佩戴" if equipped else ("佩戴" if i in p.medals else "领取并佩戴"),TEAL if equipped else Color("ffcf83"),WHITE if equipped else INK,18)
		else: word(1125,y+52,149,"%d / %d"%[p.totals.get(a[0],0),a[1]],20,BROWN)
	word(650,692,332,"称号  %d / 8     ·     第 %d 页"%[p.medals.size(),badge_page+1],18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("page",1118,665,164,48,"下一页" if not badge_page else "上一页",Color("f4daba"),INK,18)

func draw_ranks():
	word(648,192,608,"本机独立存档    ·    按累计经验排名",19,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	var place=0
	var previous=-1
	for i in g.galaxy.rows.size():
		var row=g.galaxy.rows[i]
		var current=row[0]==g.galaxy.active
		var p=row[1]
		var y=224+i*69
		if p.xp()!=previous: place=i+1
		previous=p.xp()
		rect(642,y,665,61,15,Color("d7ece0") if current else Color("fffaf0"))
		word(649,y+30,48,str(place),21,BROWN)
		planet_icon(728,y+30,16,p.PAINT[p.skin])
		word(763,y+30,188,p.name,17,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(937,y+30,76,"Lv.%d"%p.level(),18,TEAL)
		word(1014,y+30,104,"%d 经验"%p.xp(),16,BROWN)
		if current: word(1180,y+30,104,"当前",18,TEAL)
		else:
			button("tour"+str(row[0]),1129,y+9,75,40,"参观",Color("ffda95"),INK,17)
			button("choose"+str(row[0]),1214,y+9,78,40,"进入",TEAL,WHITE,17)
	if g.galaxy.rows.size()==1:
		word(645,435,655,"邀请家人或朋友在这台设备上建一颗星球吧。",19,BROWN)
	word(647,694,424,"参观只读，进入可继续经营。",17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	if g.galaxy.free_slot()>=0: button("create",1100,667,198,51,"＋ 新建星球",TEAL,WHITE,20)
	else: word(1099,694,204,"已建满 6 颗星球",18,BROWN)

func draw_invites():
	rect(643,194,664,217,24,Color("fffaf0"),Color("efcb9c"),2)
	planet_icon(720,274,37,g.planet.PAINT[g.planet.skin])
	word(794,252,430,"邀请朋友来做客",25,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(794,297,442,"把邀请码发给朋友，分享此刻的公寓和领地。",18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("share",792,333,366,52,"复制我的星球邀请函",TEAL,WHITE,20)
	rect(643,432,664,212,24,Color("fffaf0"),Color("efcb9c"),2)
	rect(675,482,90,63,12,Color("ffe6a3"),Color("cd8b55"),3,4)
	for side in [-1,1]:
		line(720+side*40,539,720,507,Color("eeb977"),3)
		line(720+side*42,488,720,518,Color("cd8b55"),3)
	dot(720,516,15,Color("b85642"))
	dot(720,514,14,CORAL)
	sparkle(720,514,10,STARDUST)
	word(794,486,430,"去朋友的星球",25,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(794,531,454,"收到邀请码后，粘贴到这里就能出发。",18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("invite",792,563,366,52,"用邀请码参观",Color("ffda95"),INK,20)
	word(641,695,433,"离线快照  ·  只读参观，不占名额，不参与排名",17,BROWN)
	button("example",1083,671,221,46,"参观示范星球「松饼星」",Color("f3d9b4"),INK,17)

func draw_form():
	if form=="invite":
		word(640,252,628,"打开星球邀请函",30)
		word(640,307,628,"粘贴朋友发来的完整邀请码，参观后可返回自己的星球。",18,BROWN)
		word(640,463,628,alert,17,CORAL)
		button("cancelName",713,528,219,55,"取消",Color("f4dbbb"))
		button("submit",971,528,219,55,"出发参观",TEAL,WHITE)
		return
	var create=form=="create"
	word(640,252,628,"创建独立星球" if create else "为星球改名",30)
	word(640,307,628,"每颗星球拥有独立的房屋、金币、租客与等级。" if create else "更换名字会保留现有进度。",18,BROWN)
	word(640,463,628,alert,17,CORAL)
	button("cancelName",713,528,219,55,"取消",Color("f4dbbb"))
	button("submit",971,528,219,55,"创建并进入" if create else "确认改名",TEAL,WHITE)

# Visitors use the same renderer and a separate input path. The active
# slot on disk never changes and the visited scene cannot write a save.
func draw_tour():
	buttons.clear()
	if panel in ["世界地图","屋内"]: super.dialog()
	if panel=="世界地图": draw_navigator(704)
	if panel=="屋内":
		button("outRoom",543,733,354,53,"‹  返回"+Layout.REGIONS[g.layout.zone],FACE,INK,20)
	rect(21,20,385,54,26,SKY,STARDUST,2)
	var rank=g.postcard_rank if g.postcard_rank else g.planet.level()
	var label="好友" if g.visiting_friend else ("邀请函" if g.postcard_rank else "参观中")
	word(27,47,372,"%s   ·   %s   Lv.%d"%[label,g.planet.name,rank],19,WHITE)
	for j in 4:
		var active=panel=="" if j==0 else panel!="" and g.layout.zone==j-1
		button("viewZone"+str(j),430+155*j,22,146,48,["公寓","雪松森林","珊瑚海","云上花园"][j],TEAL if active else FACE,WHITE if active else INK,19)
	button("returnHome",1238,22,176,48,"返回我的星球",FACE,INK,18)
	if panel=="" and g.layout.home_level: button("tourAnnex",1060,22,155,48,"公寓侧翼",TEAL,WHITE,18)
	if panel!="屋内":
		rect(465,745,510,45,23,SKY)
		word(465,767,510,"只读参观   ·   点建筑进入，滚轮缩放，拖动查看",17,WHITE)

func tour_input(e):
	if switching: return
	var id=""
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE: id="outRoom" if panel=="屋内" else "returnHome"
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if not e.pressed:
				if panel=="世界地图" and g.pressed and start.distance_to(e.position)<5.:
					var j=hit_map(map_point(e.position))
					if j==0: panel=""
					elif j>0 and Layout.building(g.layout.plots[j][0]) and g.layout.plots[j][0]!=Layout.LIFT:
						remember_view(j)
						enter_room(j)
				g.pressed=false
				return
			start=e.position
			id=at(e.position)
			g.pressed=id=="" and panel!="屋内"
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			tour_zoom(e.position,1.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.15)
	if e is InputEventMagnifyGesture: tour_zoom(e.position,e.factor)
	if e is InputEventMouseMotion and g.pressed:
		if panel=="":
			g.pan+=e.relative*Vector2(-1,1)*g.camera.size/810.
			g.confine()
		else:
			focus-=e.relative/magnify
			limit_view()
	if id=="tourAnnex":
		open_world()
		region(g.layout.plots[0][1])
		enter_room(0)
	if (id=="showBlock" or id.begins_with("unit") or id.begins_with("wingPage")) and in_apartment(): act(id)
	if id.begins_with("viewZone"): release_suite()
	if id=="outRoom":
		resume_view()
	elif id=="quarter": go_to_quarter(e.position)
	elif id=="returnHome":
		switching=true
		g.get_tree().remove_meta("tour_slot")
		g.get_tree().reload_current_scene.call_deferred()
	elif id.begins_with("viewZone"):
		var z=int(id.right(1))-1
		if z<0:
			panel=""
			g.reset_camera()
		else:
			open_world()
			region(z)

func tour_zoom(p,factor):
	if panel=="": g.scale_at(p,factor)
	else: zoom_map(p,factor)
