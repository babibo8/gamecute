extends "res://game/ecology_ui.gd"

const PLAN="加盖方案"
var compact=false
var shortcuts=false
var awaiting_rent=false
var receipt=[]
var show_terms_after_build=false
var construction_start=-10.
const LETTER="乔迁小礼"
var sender=0

func configure_home(simple):
	compact=simple
	receipt.clear()
	awaiting_rent=false
	if compact and g.tenants>1:
		var last=g.pets.back()
		if "journal" in last:
			awaiting_rent=last.journal.done.get("乔迁",0)>g.leases.last_paid

func quiet_visit():
	return compact and (g.tenants<3 or awaiting_rent)

func show_receipt(rent,services):
	receipt=[rent,services]
	awaiting_rent=false
	toast_time=0.

func floor_ready():
	if show_terms_after_build:
		show_terms_after_build=false
		accept_request()
	else:
		notify("新房间准备好了，点招租邀请精灵")

func accept_request():
	var i=g.tenants
	if i>=g.floors: return
	g.board.story=i
	begin_terms(i)
	# Only the applicant's own preferred offer is pre-approved. Any edit
	# returns to the normal offer / counteroffer flow.
	phase=Phase.ACCEPTED

func bar():
	if not compact:
		super.bar()
		button("toggleHome",25,688,126,43,"简洁首页",FACE,INK,17)
	else:
		draw_time()
		rect(1084,24,159,55,27,FACE,GOLD,2,6)
		icon("coin",1118,51)
		word(1138,51,94,str(g.coins),23)
		button("toggleHome",1256,25,156,50,"全部功能",FACE,INK,19)
		if not g.building:
			button("world",898,25,170,49,"世界地图  ›",TEAL,WHITE,19)
			if g.tenants>=3 or g.social.posts or g.social.letters or g.trains.unlocked(g):
				var count=g.social.unseen+g.social.pending(g.day)+g.journey.unread()
				button("shortcutToggle",26,238,174,48,"收起动态" if shortcuts else "邻里动态"+("  ·  %d"%count if count else "  ›"),TEAL,WHITE,18)
			draw_next_step()
			button("view",29,722,127,46,"近看" if g.zoom<1.01 else "全景",FACE,INK,18)
			button("hide",1287,722,125,46,"沉浸",FACE,INK,18)
	if not g.building and watch_id<0:
		draw_gifts()
		draw_milestone()

func draw_next_step():
	var i=g.tenants
	var title=""
	var desc=""
	var action=""
	var command="nextGuest"
	var portrait=false
	if receipt:
		title="清晨结算   %+d 金币"%(receipt[0]+receipt[1])
		desc="房租 %d   ·   "%receipt[0]
		if receipt[1]: desc+="设施净收 %+d   ·   "%receipt[1]
		desc+="余额 %d 金币"%g.coins
		action="看看下一位" if i<3 else "继续经营"
		command="finishMorning"
	elif awaiting_rent:
		title="下次收租  06:00  ·  %d 金币"%g.income()
		desc="可点精灵陪它玩。快进时店铺也会营业。"
		action="快进到收租"
		command="skipRent"
	elif g.leases.pending(i) or g.layout.pending_rent():
		title="有租约到期了"
		desc="续约后，下一次清晨就能继续收租。"
		command="contracts"
		action="查看租约"
	elif i<3:
		portrait=true
		title=g.Spirit.NAMES[i]+"想住进"+("二楼" if i==1 else "三楼")
		desc="住 %d 天 · 日租 %d · 点门口的精灵洽谈"%[Lease.PREFERRED[i],Lease.BASE[i]]
		action="看看加盖方案" if i==g.floors else "商量租约"
	elif g.layout.home_level or g.layout.plots.any(func(plot):return Flats.residential(plot)):
		var vacant=0
		for plot in g.layout.plots:
			if Flats.residential(plot):
				for unit in plot[3]:
					if unit[1]<0: vacant+=1
		title="还有 %d 间空房"%vacant if vacant else "所有房间都住满啦"
		desc="发公告，让精灵来申请入住。" if vacant else "点地图上的精灵，去它家里坐坐。"
		command="招租" if vacant else "街区"
		action="查看公告" if vacant else "去街区"
	else:
		title="主楼住满啦，东翼可再添 3 间"
		desc="玫瑰花廊 %d 金币   ·   预计房租 %d / 天"%[Layout.INVEST[1],g.income()]
		action="看看侧翼"
		command="upgradeMain"
	rect(279,698,882,98,30,FACE,GOLD,3,9)
	dot(347,747,40,Color("f6dfba"))
	if portrait: draw_texture_rect(PORTRAITS[i],Rect2(302,702,90,90),false)
	elif command in ["upgradeMain","招租","contracts"]: icon("扩建" if command=="upgradeMain" else "招租",347,747)
	else: icon("coin",347,747)
	word(411,729,451,title,23,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(411,767,456,desc,18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button(command,878,715,245,64,action,TEAL,WHITE,21)
	if i==3 and not receipt and not awaiting_rent:
		button("skipRent",1171,722,108,46,"到收租日",TEAL,WHITE,17)

func _draw():
	if g.skipping():
		buttons.clear()
		draw_rect(Rect2(0,0,1440,810),Color("292042ee"))
		rect(490,357,460,96,32,FACE,GOLD,2,8)
		icon("coin",548,405)
		word(585,405,338,"快进到清晨   ·   %02d:%02d"%[int(g.hour),int(g.hour*60)%60],24)
		return
	super._draw()

func panel_bounds():
	if panel==LETTER: return Rect2(295,168,850,474)
	if panel==PLAN: return Rect2(301,161,838,493)
	return super.panel_bounds()

func dialog():
	if panel==LETTER:
		draw_letter()
		return
	if panel!=PLAN:
		super.dialog()
		return
	var i=g.tenants
	var enough=g.coins>=g.cost()
	var who=g.Spirit.NAMES[i]
	rect(301,161,838,493,32,FACE,GOLD,3,14)
	rect(323,184,302,444,24,WASH[i])
	draw_texture_rect(PORTRAITS[i],Rect2(327,240,297,297),false)
	word(324,568,300,who+"   ·   "+g.Spirit.KINDS[i],22,ACCENT[i])
	word(666,239,425,"加盖第 %d 层   ·   "%(i+1)+STYLES[g.themes[i]],27,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(661,303,431,"“"+WISH[i]+"”",19,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	line(665,341,1090,341,GOLD,1.5)
	word(665,384,430,"建造花费 %d，建好后还剩 %d 金币"%[g.cost(),g.coins-g.cost()] if enough else "还差 %d 金币，可以先等收租"%(g.cost()-g.coins),20,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(665,437,431,"意向租金 %d 金币 / 天，租 %d 天"%[Lease.BASE[i],Lease.PREFERRED[i]],20,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	word(665,488,430,"签约后每天 06:00 结算，房租可再商量。",17,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("close",660,539,136,61,"再想想",HONEY,INK,18)
	button("addStory" if enough else "skipRent",808,539,286,61,"花 %d 金币加盖"%g.cost() if enough else "快进到收租",TEAL,WHITE,20)

func act(id):
	if g.visiting:
		super.act(id)
		return
	if g.building or g.skipping(): return
	if id=="shortcutToggle":
		shortcuts=not shortcuts
		return
	if id=="toggleHome":
		compact=not compact
		receipt.clear()
		awaiting_rent=false
		g.arrive()
		toast_time=0.
		g.save()
		return
	if panel==LETTER:
		if id=="thank":
			receive_gift(sender)
			panel=""
		elif id=="close": panel=""
		return
	if id.begins_with("keepsake"):
		sender=int(id.right(1))
		panel=LETTER
		toast_time=0.
		return
	if compact:
		match id:
			"addStory":
				if panel==PLAN and g.coins>=g.cost() and g.floors==g.tenants:
					show_terms_after_build=true
					super.act("raise")
				return
			"skipRent":
				panel=""
				g.skip_to_rent()
				return
			"finishMorning":
				receipt.clear()
				g.arrive()
				return
			"nextGuest","招租申请":
				if g.tenants>=3: return
				if g.floors==g.tenants: panel=PLAN
				else: accept_request()
				return
			"backLease":
				if negotiating==g.tenants:
					panel=""
					return
	super.act(id)

func draw_milestone():
	var age=tick-construction_start
	if age<0. or age>2.3: return
	var roof=g.screen(g.roof,.3)
	for side in [-1,1]:
		for j in 9:
			var t=(age-.058*j)/1.65
			if t<=0. or t>=1.: continue
			var wave=sin(t*PI)
			if wave<.1: continue
			var center=roof+Vector2(side*(55.+j*24.+60.*t),54.+j%3*23.-wave*66.+t*40.)
			sparkle(center.x,center.y,10.*wave,Color("ffdf8b"))

func draw_gifts():
	for i in range(1,g.tenants):
		var pet=g.pets[i]
		if not "journal" in pet or not pet.journal.has_gift(): continue
		var table=g.rooms[i].pieces[g.Room.Plan.TABLE]
		var p=g.screen(table,3.14)
		if p.x<103 or p.x>1337 or p.y<129 or p.y>650: continue
		var y=p.y+3.*sin(tick*2.1)
		var text="栗栗的早餐" if i==1 else "星眠的星图"
		button("keepsake"+str(i),p.x-84,y-24,168,45,"      "+text,FACE,INK,18)
		rect(p.x-66,y-11,28,19,4,Color("ffd198"),BROWN,1)
		line(p.x-65,y-10,p.x-52,y,BROWN,1.5)
		line(p.x-52,y,p.x-39,y-10,BROWN,1.5)
		dot(p.x-52,y,4,CORAL)

func draw_letter():
	var berry=sender==1
	var tint=ACCENT[sender]
	var name_tag=g.Spirit.NAMES[sender]
	rect(295,168,850,474,33,FACE,GOLD,3,18)
	rect(316,189,326,432,25,Color("ffdbb4") if berry else Color("333460"))
	var ink=INK if berry else Color("ffeab6")
	word(319,249,320,"莓果松饼" if berry else "手绘星图",28,ink)
	for k in 8:
		var point=Vector2(479,409)+Vector2.from_angle(k*TAU/8.)*142.
		sparkle(point.x,point.y,6.+2.*sin(tick*2.+k),Color("fff5cd"))
	if berry: special(0,Vector2(479,405),235.)
	else: draw_texture_rect_region(GOODS_ATLAS,Rect2(365,291,228,228),Rect2(422,839,410,410))
	word(319,574,320,"入住纪念   ·   "+Climate.Village.date(g.pets[sender].journal.done["留礼"]),17,ink)
	draw_texture_rect(PORTRAITS[sender],Rect2(677,212,105,105),false)
	word(796,265,270,"来自 "+name_tag+" 的便笺",24,tint,HORIZONTAL_ALIGNMENT_LEFT)
	line(693,330,1090,330,GOLD,1.5)
	var lines=["房东，早呀！","今天的莓果特别甜，","第一块松饼给你留着啦。"] if berry else ["房东，我看见流星啦！","沿着这几颗星星连一连，","像不像咱们家的屋顶？"]
	for k in lines.size(): word(697,374+k*44,395,lines[k],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("close",1038,202,66,43,"×",HONEY,INK,23)
	button("thank",691,526,393,63,"谢谢"+name_tag,tint,WHITE,23)

func receive_gift(i):
	if i<1 or i>=g.tenants: return
	var pet=g.pets[i]
	if not pet.journal.has_gift(): return
	pet.journal.done["已答谢"]=g.day
	pet.journal.remaining=0.
	pet.journal.log_event(g.day,g.hour,"房东收下了我的"+("莓果早餐" if i==1 else "手绘星图"))
	pet.needs.z=minf(100.,pet.needs.z+12.)
	if pet.visible and pet.rest<=0. and not pet.social_clip and pet.goal==0:
		pet.affection=1.21
		feedback.append([pet,1.15])
	g.chimes.ding([659,784,988])
	notify(g.Spirit.NAMES[i]+"收到了房东的谢意，心情变好啦。")
	g.save()
