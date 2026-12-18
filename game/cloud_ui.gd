extends "res://game/planet_ui.gd"

var account
var password
var registering=false
var waiting=false
var prompt=""
var rows=[]
var page_no=0
var more=false
var placement=0
var request_count=0
var remove_name=""
var invite_tab=false

func input_box(x,y,w,placeholder,limit):
	var field=LineEdit.new()
	field.position=Vector2(x,y)
	field.size=Vector2(w,56)
	field.max_length=limit
	field.placeholder_text=placeholder
	field.add_theme_font_override("font",font)
	field.add_theme_font_size_override("font_size",19)
	field.add_theme_color_override("font_color",INK)
	field.add_theme_color_override("font_placeholder_color",BROWN)
	field.add_theme_color_override("caret_color",INK)
	var style=StyleBoxFlat.new()
	style.bg_color=WHITE
	style.set_corner_radius_all(15)
	style.set_border_width_all(2)
	style.content_margin_left=16
	style.border_color=GOLD
	for key in ["normal","focus"]: field.add_theme_stylebox_override(key,style)
	add_child(field)
	field.text_changed.connect(func(_text): prompt="")
	return field

func clear_boxes():
	for field in [account,password]:
		if field:
			field.text=""
			field.hide()
			field.queue_free()
	account=null
	password=null

func close_star():
	clear_boxes()
	super.close_star()

func start_form(mode):
	clear_boxes()
	super.start_form(mode)

func cancel_form():
	super.cancel_form()
	populate_fields()

func populate_fields():
	if tab_index==4 and not g.online:
		account=input_box(725,317,502,"账号  ·  3 到 16 位字母、数字或下划线",16)
		password=input_box(725,392,502,"密码  ·  至少 8 个字符",128)
		password.secret=true
		account.text_submitted.connect(func(_s): password.grab_focus())
		password.text_submitted.connect(func(_s): connect_account())
	elif tab_index==3 and g.online:
		account=input_box(646,175,350,"输入房东账号",16)
		account.text_submitted.connect(func(_s): send_invite())

func star_input(e):
	if waiting: return
	super.star_input(e)

func star_action(id):
	if waiting or switching: return
	if id.begins_with("tab"):
		clear_boxes()
		tab_index=int(id.right(1))
		invite_tab=false
		prompt=""
		remove_name=""
		page_no=0
		populate_fields()
		if g.online and tab_index in [2,3]: refresh()
	elif id=="authMode":
		registering=not registering
		prompt=""
		password.clear()
	elif id=="sign": connect_account()
	elif id=="send": send_invite()
	elif id=="push": manual_sync()
	elif id=="leave": log_off(false)
	elif id=="leaveAnyway": log_off(true)
	elif id=="again": refresh()
	elif id=="forward" or id=="back":
		page_no=maxi(0,page_no+(1 if id=="forward" else -1))
		refresh()
	elif id=="showCards":
		invite_tab=true
	elif id=="cancelRemove":
		remove_name=""
		populate_fields()
	elif id=="confirmRemove":
		var target_name=remove_name
		remove_name=""
		contact("remove",target_name)
	elif id.begins_with("link_"):
		var args=id.split("_")
		var i=int(args[2])
		if i>=rows.size(): return
		var friend_name=rows[i].name
		if args[1]=="remove" and rows[i].relation=="friend":
			remove_name=friend_name
			clear_boxes()
		else: contact(args[1],friend_name)
	else: super.star_action(id)

func change_scene():
	switching=true
	g.get_tree().reload_current_scene.call_deferred()

func connect_account():
	if waiting or switching or g.online: return
	if g.save()!=OK: return
	waiting=true
	prompt=""
	var err=await g.net.authenticate("register" if registering else "login",account.text.strip_edges(),password.text,g.galaxy.root)
	password.clear()
	waiting=false
	if err!="":
		prompt=g.net.message(err)
		return
	clear_boxes()
	change_scene()

func manual_sync():
	if g.save()!=OK: return
	waiting=true
	var ok=await g.net.flush()
	waiting=false
	notify("已同步到云端" if ok else g.net.message(g.net.problem))

func log_off(force):
	waiting=true
	if not force:
		if g.save()!=OK or not await g.net.flush():
			waiting=false
			return
	await g.net.sign_out()
	change_scene()

func send_invite():
	if waiting or not account: return
	contact("request",account.text.strip_edges())

func contact(action,who):
	waiting=true
	var res=await g.net.call_api(action,{"name":who})
	waiting=false
	if res.has("error"):
		notify(g.net.message(res.error))
		return
	if action=="visit":
		var cfg=Postcard.validate(res.get("view"))
		if not cfg:
			notify("这颗星球的快照暂时无法打开")
			return
		g.town.money.village.contact=res.view.name
		if g.save()!=OK: return
		cfg.set_value("postcard","friend",true)
		g.get_tree().set_meta("postcard",cfg)
		change_scene()
		return
	notify({"request":"申请已经寄出","accept":"你们成为好友了","remove":"已更新好友列表"}[action])
	if account: account.clear()
	if tab_index==3 and not account: populate_fields()
	refresh()

func refresh():
	waiting=true
	prompt=""
	rows=[]
	more=false
	var route="board" if tab_index==2 else "friends"
	var res=await g.net.call_api(route,{"page":page_no})
	waiting=false
	if res.has("error"):
		prompt=g.net.message(res.error)
		return
	rows=res.rows
	placement=int(res.place)
	request_count=int(res.pending)
	more=res.more
	if page_no>0 and rows.is_empty():
		page_no-=1
		refresh()

func draw_social_tab():
	if not g.online:
		if tab_index==4: draw_login()
		else: super.draw_social_tab()
	elif tab_index==4:
		if invite_tab: draw_invites()
		else: draw_account()
	else: draw_members()
	if waiting:
		word(665,719,615,"正在连接星球服务…",16,TEAL)

func draw_login():
	planet_icon(738,226,35,Color("84a6ed"))
	word(808,209,426,"创建房东账号" if registering else "欢迎回到星球广场",27,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(808,253,475,"每个账号拥有一颗独立星球，本机存档保留。",17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	word(675,481,603,prompt,17,CORAL)
	button("authMode",724,512,215,57,"已有账号 · 登录" if registering else "注册新账号",Color("f5dfbf"),INK,19)
	button("sign",956,512,270,57,"注册并进入" if registering else "登录云端星球",TEAL,WHITE,20)
	word(634,610,679,"全球榜展示账号、星球名、等级与经验。好友可参观最新布置。",17,BROWN)
	word(634,652,679,"请记好账号与密码，退出游戏后需重新登录。",16,BROWN)
	if not waiting: word(646,703,652,"本机联调  ·  仅此服务器内可见" if g.net.base.begins_with("http://") else "已设置远程服务器",16,TEAL)

func draw_account():
	var net=g.net
	rect(646,189,659,198,24,Color("fffcf2"),Color("efce97"),2)
	planet_icon(726,279,39,g.planet.PAINT[g.planet.skin])
	word(802,240,450,"@"+net.username+"   ·   "+g.planet.name,22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var status="等待同步" if net.dirty else "已同步"
	if net.pushing: status="同步中"
	var time=net.uploaded_at if net.uploaded_at!="" else "登录时读取"
	word(802,288,454,"%s    ·    版本 %d    ·    %s"%[status,net.revision,time],18,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	word(802,336,469,"每 10 秒自动保存，重要操作后同步。",17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	var trouble=net.problem!=""
	word(651,440,648,net.message(net.problem) if trouble else "好友只能参观布置，金币、租约和账本仅自己可见。",19,CORAL if trouble else BROWN)
	button("push",688,494,262,55,"立即同步",TEAL,WHITE,20)
	button("showCards",992,494,262,55,"离线邀请函",Color("ffda95"),INK,20)
	if trouble and net.problem!="disk":
		word(650,598,648,"退出后仍保留本机副本。版本冲突时下次登录以云端为准。",16,BROWN)
		button("leaveAnyway",798,634,346,51,"保留副本并退出账号",Color("ffd1bd"),INK,18)
	else:
		word(650,598,648,"退出账号后，回到上次经营的本机星球。",17,BROWN)
		button("leave",798,634,346,51,"同步并退出账号",Color("f3dbbc"),INK,18)

func draw_members():
	if remove_name!="":
		word(646,313,650,"解除与 @"+remove_name+" 的好友关系？",25)
		word(646,375,650,"解除后，双方都无法再访问对方的云端星球。",18,BROWN)
		button("cancelRemove",726,475,220,56,"取消",TEAL,WHITE)
		button("confirmRemove",966,475,220,56,"解除好友",Color("ffd1bd"))
		return
	if tab_index==3:
		button("send",1007,176,142,52,"添加好友",TEAL,WHITE,18)
		button("again",1161,176,142,52,"刷新",Color("ffda95"),INK,18)
	else:
		word(646,199,496,"我的排名  %d     ·     全服累计经验    ·    同分并列"%placement,18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		button("again",1161,176,142,52,"刷新",Color("ffda95"),INK,18)
	if rows.is_empty() and not waiting:
		var empty="还没有好友，在全球榜向其他房东打个招呼吧。" if tab_index==3 else "还没有同步的星球，请稍后刷新。"
		word(645,416,660,prompt if prompt!="" else empty,19,CORAL if prompt!="" else BROWN)
	for i in rows.size():
		var row=rows[i]
		var y=248+i*76
		var me=row.relation=="self"
		rect(643,y,664,68,16,Color("d7ece0") if me else Color("fffaf0"))
		word(647,y+34,55,str(int(row.place)),18,BROWN)
		planet_icon(732,y+34,17,g.planet.PAINT[int(row.skin)])
		word(774,y+21,232,row.planet,19,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(774,y+48,238,"@"+row.name,15,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		word(971,y+21,119,"Lv.%d"%int(row.level),17,TEAL)
		word(957,y+48,147,"%d 经验"%int(row.xp),15,BROWN)
		match row.relation:
			"self": word(1118,y+34,163,"我的星球",17,TEAL)
			"none": button("link_request_"+str(i),1120,y+11,166,44,"＋ 加好友",Color("ffda95"),INK,17)
			"sent": button("link_remove_"+str(i),1120,y+11,166,44,"撤回申请",Color("f3dfc4"),INK,17)
			"received","friend":
				var friend=row.relation=="friend"
				button(("link_visit_" if friend else "link_accept_")+str(i),1114,y+11,82,44,"参观" if friend else "同意",TEAL,WHITE,17)
				button("link_remove_"+str(i),1204,y+11,82,44,"解除" if friend else "拒绝",Color("f3dfc4"),INK,17)
	word(648,671,324,"第 %d 页    ·    %d 条好友申请"%[page_no+1,request_count],17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	if page_no>0: button("back",989,647,144,46,"上一页",Color("f3dfc4"),INK,17)
	if more: button("forward",1148,647,144,46,"下一页",Color("f3dfc4"),INK,17)
