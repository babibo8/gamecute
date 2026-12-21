extends "res://game/chapters_ui.gd"

const HANDBOOK="房东手册目录"
const VISIT_CARD="来坐坐"
const EVENING="枕边账本"
const Moments=preload("res://game/daybook.gd")
const SHELVES=[
	[["招租","招租公告"],["扩建","扩建公寓"],["装修","自由装修"],["租客","我的租客"],["contracts","商量租约"]],
	[["街区","店铺经营"],["books","经营报表"],["weekly","经营周报"],["liveHome","住宅生活"],["streetBrowse","街区漫步"]],
	[["story","归家的星灯"],["railEnter","海底列车"],["streetPhone","精灵手机"],["moments","朋友圈"],["tripJournal","旅行手帐"]],
	[["planet","我的星球"],["信箱","公寓信箱"],["view","切换远近"],["hide","沉浸模式"],["help","操作帮助"]]]
var day_home=false
var day_index=0
var helping=-1
var day_cards=[]
var day_stamp=""
var day_offer={}
var visit_offer={}
var visit_start=0.
var visit_result=-1
var day_refresh=0.
var night_balance=-1

func show_guest_bubble():
	return not (day_home and compact)

func day_name(i):
	return FRIENDS.NAMES[i] if i<Day.BASE else g.Spirit.NAMES[i-Day.BASE]

func day_line(o):
	if o.item<Moments.TEA: return "房东，我想买一"+["块","束","本","杯","碗","把"][o.item]+Town.GOODS[o.item]+"。"
	if o.item==Moments.READ: return "房东，陪我把这页故事读完吧？"
	return "房东，茶刚泡好，来坐一会儿？"

func story_card():
	var b=g.beacon
	var k=b.chapter(g)
	if k==Story.DOOR or (k==Story.CHART and g.tenants<3):
		var building_room=g.tenants==g.floors
		return [Day.BASE+g.tenants,"门口的来客","房东，我想住进你家的小阁楼。" if building_room else "那间亮着灯的房间，还空着吗？","看看加盖方案" if building_room else "商量租约","nextGuest"]
	if k==Story.TEA:
		if b.shared: return [15,"茶桌上的草图","房东，帮我们挑一盏回家的灯吧。","挑灯罩","story"]
		if tea_busy(): return [15,"一楼的茶桌","等栗栗坐好，我们一起画灯罩。","看茶桌","story"]
		return [15,"两个人的茶桌","栗栗好像有点想家，陪我们坐坐？","看留言" if need_note() else "邀栗栗喝茶","storyTable"]
	if k==Story.CHART: return [17,"屋顶的形状","房东，快看！这五颗星能连起来。","去观星","storyScope"]
	if k==Story.MAIL: return [17,"远方的回信","让远方的朋友也有个落脚处吧。","看回信","story"]
	if k==Story.LIGHT: return [b.traveler,"点灯之夜","今晚，能一起点亮屋顶的灯吗？","去点灯","storyRoof"]
	if g.railway.stage!=Rail.RETURNED: return [4,"消失的海底列车","房东，海底的站台有了新线索！","去站台","railEnter"]
	if -1 in b.replies: return [b.traveler,"灯下回信","房东，信箱里还有没读的信。","读一读","story"]
	return []

# Let an existing tenant's wish lead to a product, a shop and a real
# worker. Derive the next step from live state, including work done offscreen.
func errand_card():
	var t=g.town
	for i in g.tenants:
		if t.ready[i] and t.claimed_day[i]!=g.day:
			return [Day.BASE+i,"留在信箱里的谢礼","谢谢你陪我！去信箱看看吧。","拆礼物","wishGift"+str(i)]
	for n in g.tenants:
		var i=((helping if helping>=0 else g.day-1)+n)%g.tenants
		if not g.daybook.free_now(g,Day.BASE+i): continue
		if t.claimed_day[i]!=g.day:
			var wish="房东，"+Town.LETTERS[t.wish(i)]
			return [Day.BASE+i,"今天的小心愿",wish,"陪它去","wishPlay"+str(i)]
		if not t.level[i] and g.coins>=t.price(i):
			return [Day.BASE+i,"开店的点子",["我们开间烘焙屋，让大家都尝尝吧！","想把花送给邻居，能开间花铺吗？","想找人一起看星星，开间书屋吧？"][i],"看看店面","wishShop"+str(i)]
		if t.level[i] and t.team.worker[i]<0 and not t.batch[i]:
			return [Day.BASE+i,Town.SHOPS[i],"今天谁来帮忙看店呢？","看看应聘者","wishHire"+str(i)]
	return []

func day_agenda():
	var d=g.daybook
	var c=g.community
	var k=c.event(g)
	day_cards.clear()
	var night=g.hour>=22. or g.hour<6.
	if receipt:
		var delta="余额 %d"%g.coins if night_balance<0 else "睡前至今 %+d"%(g.coins-night_balance)
		day_cards.append([-1,"清晨结算   ·   "+delta,"租金 %+d   设施净收 %+d"%[receipt[0],receipt[1]],"开始新一天","finishMorning"])
	if g.leases.pending(g.tenants) or g.layout.pending_rent():
		day_cards.append([-1,"到期的租约","有租客等你商量续租的事。","谈谈租约","contracts"])
	if night: day_cards.append([-1,"夜深了","把灯留给晚归的朋友，明早再见。","睡前看账","evening"])
	if d.has_letter(g): day_cards.append([d.friend,"枕边的便签",Moments.THANKS[d.memory],"收好便签","keepNote"])
	if k:
		for i in c.scene.slice(3):
			if c.attending(g,i):
				day_cards.append([i,STREET_LABELS[k+1],["","晚饭做好啦，给你留了个位子！","来浅湾一起踩水吧！","夜市亮灯了，陪我逛一圈吧？"][k],"一起去","joinFair"])
				break
	if awaiting_rent: day_cards.append([-1,"新邻居安顿好了","明早六点收租，今晚也可以陪陪大家。","看看收支","evening"])
	var tale=story_card()
	var first=tale and (g.day==1 or g.beacon.chapter(g)==Story.TEA or (g.tenants<3 and g.hour>=14.)) and not awaiting_rent
	if first: day_cards.append(tale)
	day_offer=d.invite(g)
	if day_offer:
		var sale=day_offer.item<Moments.TEA
		day_cards.append([day_offer.who,"顺路捎一份" if sale else "留给你的时间",day_line(day_offer),"去柜台" if sale else "去看看","visitCard"])
	if tale and not first: day_cards.append(tale)
	if g.tenants==3 and g.board.notices.any(func(a):return not a.ids.is_empty()):
		day_cards.append([-1,"门口的信封","有精灵看了公告，想来这里住。","看申请","招租"])
	var e=g.nature
	if e.caller>=0 and e.called==g.day and e.received!=g.day and g.hour<21. and e.available_now(g,e.caller):
		day_cards.append([e.caller,"远道而来的朋友","房东，我来串门啦！","去开门","visitor30"])
	if not night:
		var request=errand_card()
		if request:
			var following=helping==request[0]-Day.BASE and request[4].left(8) in ["wishShop","wishHire"]
			if not receipt and (request[4].begins_with("wishGift") or following): day_cards.push_front(request)
			else: day_cards.append(request)
	if not day_cards:
		day_cards.append([-1,"今天的小镇","去街上走走，看看邻居们在忙什么。","去散步","streetBrowse"])
	day_index=posmod(day_index,day_cards.size())
	day_refresh=tick+.8

func bar():
	if not day_home or not compact or watch_id>=0:
		super.bar()
		return
	draw_time()
	rect(1230,22,186,56,28,FACE,GOLD,2,6)
	icon("coin",1264,50)
	word(1284,50,119,str(g.coins),23)
	target("books",1230,22,186,56)
	if g.building: return
	draw_room_visits()
	draw_gifts()
	draw_milestone()
	var stamp=str([g.day,int(g.hour),g.tenants,g.floors,g.beacon.chapter(g),g.beacon.shared,g.community.event(g),g.daybook.date,receipt,awaiting_rent])
	if stamp!=day_stamp:
		day_stamp=stamp
		day_index=0
		day_refresh=0.
	if tick>=day_refresh: day_agenda()
	var card=day_cards[day_index]
	rect(24,681,812,107,32,FACE,GOLD,2,7)
	dot(85,734,42,Color("f5dfbd"))
	if card[0]>=0: room_sprite(card[0],Vector2(85,773),93.,"idle",tick*.4,false,false)
	else: icon("招租" if card[4]=="contracts" else "coin",85,734)
	var sender_name=day_name(card[0])+"   ·   " if card[0]>=0 else ""
	word(146,712,429,sender_name+card[1],18,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	word(146,753,429,card[2],21,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("dayGo",579,702,164,62,card[3]+"  ›",TEAL,WHITE,19)
	if day_cards.size()>1: button("dayNext",752,703,68,60,"%d/%d ›"%[day_index+1,day_cards.size()],HONEY,INK,16)
	for j in 4:
		var x=857+142*j
		var id=["world","装修","desk","evening"][j]
		var y=693 if target(id,x,695,130,89) else 697
		rect(x,y,130,85,24,FACE,GOLD,2,6)
		if j==0: planet_icon(x+65,y+28,18,g.planet.PAINT[g.planet.skin])
		elif j==3:
			dot(x+61,y+30,16,Color("b67336"))
			dot(x+69,y+24,14,FACE)
			sparkle(x+77,y+25,7,Color("dc9334"))
		else: icon("装修" if j==1 else "招租",x+65,y+28)
		word(x,y+62,130,["世界地图","装修","房东手册","休息"][j],19)
		if j==2 and (g.community.unread() or g.social.unseen or g.journey.unread()): dot(x+113,y+9,7,CORAL)

func panel_bounds():
	if panel==HANDBOOK: return Rect2(170,96,1100,620)
	if panel==EVENING: return Rect2(360,130,720,550)
	if panel==VISIT_CARD: return Rect2(0,0,1440,810)
	return super.panel_bounds()

func dialog():
	match panel:
		HANDBOOK: draw_desk()
		EVENING: draw_evening()
		VISIT_CARD: draw_invite()
		_: super.dialog()

func draw_desk():
	rect(170,96,1100,620,38,FACE,GOLD,3,12)
	word(223,154,270,"房东手册",32,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(503,154,447,g.planet.name+"   ·   Lv.%d"%g.planet.level(),21,TEAL)
	button("deskClose",1169,125,60,52,"×",HONEY,INK,26)
	for j in 4:
		var x=214+j*258
		word(x,229,236,["家与租客","小镇日常","故事与来信","星球与视角"][j],21,TEAL)
		for n in 5:
			var entry=SHELVES[j][n]
			var locked=entry[0]=="railEnter" and not g.railway.ready(g)
			var title="点灯后开启第二卷" if locked else entry[1]
			if entry[0]=="扩建" and g.tenants==3: title="管理侧翼" if g.layout.home_level else "升级加三间"
			if entry[0]=="streetPhone" and g.community.unread(): title+="  · "+str(g.community.unread())
			button("shelf"+str(j)+str(n),x,263+66*n,236,52,title,Color("f6e6ce") if locked else HONEY,BROWN if locked else INK,18)
	line(218,606,1219,606,GOLD,1.)
	word(221,652,641,"点房间里的精灵打招呼，也可以拖动画面、滚轮拉近。",18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("deskFull",962,626,248,52,"展开全部工具栏",TEAL,WHITE,18)

func draw_evening():
	var row=g.town.report_all(-1,g.day)
	var p=Town.Payroll
	rect(360,130,720,550,36,FACE,GOLD,3,10)
	word(390,192,660,"第 %d 天   ·   枕边账本"%g.day,30)
	var lines=[["店铺营业额与小费",row[p.SALES]+row[p.TIPS]],["材料与进货",-row[p.COST]],["精灵工资",-row[p.PAY]],["店铺经营净额",p.profit(row)]]
	for j in 4:
		var y=259+j*52
		if j==3: line(425,y-28,1015,y-28,GOLD,1.)
		word(433,y,310,lines[j][0],20,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(760,y,240,"%+d 金币"%lines[j][1],22,TEAL if lines[j][1]>=0 else BERRY,HORIZONTAL_ALIGNMENT_RIGHT)
	word(405,485,630,"当前余额 %d   ·   下次收租 06:00"%g.coins,21)
	word(396,529,648,"睡到收租时，店铺照常经营。建造费和租金单独结算。",17,BROWN)
	button("deskClose",422,579,226,60,"再待一会儿",HONEY,INK,20)
	button("nightSkip",670,579,348,60,"睡到清晨 06:00",TEAL,WHITE,21)

func draw_invite():
	var o=visit_offer
	var sale=o.item<Moments.TEA
	var elapsed=tick-visit_start
	var done=visit_result>=0
	var art=INTERIOR[o.item] if sale else CEDAR_ROOM
	draw_texture_rect(art,Rect2(0,0,1440,810),false)
	var foot=Vector2(385,682)
	if elapsed<1.35 and not done:
		cross_room(o.who,Vector2(74,682),foot,clampf(elapsed/1.35,0.,1.),400.,1.35)
	else:
		var anim="idle" if not done else ["taste","cheer","book","sip","taste","cheer","sip","book"][visit_result]
		if sale and done and elapsed<.54 and visit_result==o.item: anim="idle"
		room_sprite(o.who,foot,400.,anim,maxf(0.,elapsed-(.54 if sale and done else 0.))*.42)
	# The sip and reading sequences already carry a prop. Pass the item
	# from the counter into the pose, then let the animation take over.
	if sale and (not done or (visit_result==o.item and elapsed<.68)):
		var u=smoothstep(0.,.68,elapsed) if done else 0.
		var pos=Vector2(624,COUNTER_Y[o.item]-38).lerp(foot+Vector2(18,-166),u)-Vector2(0,40*sin(u*PI))
		var size=126.*(1.-smoothstep(.43,1.,u))
		if u<.3: shadow_at(Vector2(624,COUNTER_Y[o.item]+10),46.*(1.-u*3.))
		draw_texture_rect_region(GOODS_ATLAS if o.item<3 else WARES,Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(4,418*(o.item%3)+3,410,410))
	if done and elapsed<2.:
		for j in 6:
			var pos=foot+Vector2.from_angle(-PI*.9+j*.49)*(208.+elapsed*23.)-Vector2(0,171)
			sparkle(pos.x,pos.y,10.*sin(PI*elapsed*.5),PAPER_GOLD)
	rect(747,164,605,488,35,FACE,GOLD,3,12)
	var place="公寓客厅"
	if sale: place=Town.SHOPS[o.item]+(" · %d号店"%o.shop if o.shop else " · 总店")
	word(774,226,551,place,20,TEAL)
	word(774,286,551,day_name(o.who),32)
	word(774,352,551,day_line(o) if not done else ["好甜！我想慢慢吃完。","明早，窗台上就有花啦！","今晚我要去屋顶认星星。","好香，捧在手里暖乎乎的。","连最后一口汤也喝完啦！","回家就把它放在窗边。","你也捧着杯子，手就暖了。","再翻一页，好不好？"][visit_result],23)
	if done:
		var outcome="精力和心情都好些了" if visit_result==Moments.READ else "一起喝了热茶，肚子暖暖的"
		if visit_result<Moments.TEA: outcome="已付 %d 金币   ·   本次入账 %+d"%[o.price,o.price-o.cost]
		word(786,441,526,outcome,20,TEAL)
		button("deskClose",850,531,399,64,"明天见",TEAL,WHITE,21)
		return
	if sale:
		word(767,417,562,"售价 %d   ·   %s   ·   入账 %+d"%[o.price,"补货 −%d"%o.supply if o.supply else "材料 −%d"%o.cost,o.price-o.cost],19,BROWN)
	else: word(767,417,562,"喝茶能填填肚子，读故事能恢复精力。",19,BROWN)
	button("dayTea" if sale or o.item==Moments.READ else "dayRead",793,482,233,64,"请你喝茶" if sale else ("一起喝茶" if o.item==Moments.READ else "读个故事"),HONEY,INK,20)
	button("dayAccept",1041,482,265,64,("进一份货并交付" if o.supply else "卖给你") if sale else ("读个故事" if o.item==Moments.READ else "一起喝茶"),TEAL,WHITE,20)
	button("deskClose",980,575,140,44,"晚点再说",FACE,BROWN,17)

func day_action(id):
	panel=""
	toast_time=0.
	day_refresh=0.
	if id.begins_with("wish"):
		var i=int(id.right(1))
		if i>=g.tenants: return
		helping=i
		if id.begins_with("wishGift"):
			super.act("信箱")
			mail=i
		elif not g.daybook.free_now(g,Day.BASE+i):
			notify("它已经在忙别的事了，等会儿再来吧。")
		elif id.begins_with("wishPlay"):
			send_to(i,g.town.wish(i))
		else:
			shop_plot=-1
			district=i
			super.act("街区")
			if id.begins_with("wishHire"):
				helping=-1
				super.act("staffNow")
		return
	match id:
		"扩建":
			if g.tenants==3: super.act("annex" if g.layout.home_level else "upgradeMain")
			else: super.act(id)
		"desk": panel=HANDBOOK
		"evening": panel=EVENING
		"nightSkip":
			helping=-1
			night_balance=g.coins
			super.act("skipRent")
		"keepNote":
			g.daybook.opened=g.daybook.date
			g.save()
		"joinFair":
			var event=g.community.event(g)
			if event: street_open(event+1)
		"visitCard":
			if day_offer!=g.daybook.invite(g):
				notify("计划变了，看看大家现在在做什么吧。")
				return
			visit_offer=day_offer
			visit_start=tick
			visit_result=-1
			panel=VISIT_CARD
		"deskClose": pass
		"deskFull": super.act("toggleHome")
		"railEnter":
			if g.railway.ready(g): super.act(id)
			else: super.act("story")
		"books":
			super.act(id)
			report_shop=-1
			local_book=false
		_: super.act(id)

func act(id):
	if not day_home or not compact or g.visiting or g.building or g.skipping() or watch_id>=0:
		super.act(id)
		return
	if panel==VISIT_CARD and id in ["dayTea","dayRead","dayAccept"]:
		if visit_result>=0: return
		var choice={"dayTea":Moments.TEA,"dayRead":Moments.READ}.get(id,visit_offer.item)
		if g.daybook.respond(g,visit_offer,choice):
			visit_result=choice
			visit_start=tick
			toast_time=0.
			g.chimes.ding([659,784,988])
		else:
			panel=""
			notify("这次邀约已结束。")
		day_refresh=0.
	elif panel==HANDBOOK and id.begins_with("shelf"):
		day_action(SHELVES[int(id[5])][int(id[6])][0])
	elif panel=="" and id=="dayNext":
		day_index=(day_index+1)%day_cards.size()
	elif panel=="" and id=="dayGo" and day_cards:
		var command=day_cards[day_index][4]
		day_index=0
		day_action(command)
	elif (panel=="" and id in ["desk","evening","books"]) or (panel in [HANDBOOK,EVENING,VISIT_CARD] and id in ["deskClose","nightSkip","deskFull"]):
		day_action(id)
	else:
		super.act(id)
		return
	buttons.clear()
	queue_redraw()
