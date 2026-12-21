extends Control

const FACE=Color("fff4dc")
const WHITE=Color("fffdf5")
const GOLD=Color("e5b377")
const INK=Color("5b3328")
const BROWN=Color("9c6850")
const CORAL=Color("d4544e")
const TEAL=Color("387975")
const STYLES=["莓果奶油","薄荷森林","星空蓝莓"]
var font=SystemFont.new()
var g
var buttons={}
var panel=""
var watch_id=-1
var toast=""
var toast_time=0.
var tick=0.
var hover=""
const Climate=preload("res://game/seasons.gd")
var snow=true
var immersive=false
var selected=0
var feedback=[]
var pointer=Vector2.ZERO

func _ready():
	font.font_names=PackedStringArray(["PingFang SC","Hiragino Sans GB","Microsoft YaHei","Noto Sans CJK SC"])
	font.font_weight=650
	font.oversampling=2.
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if DisplayServer.get_name()=="headless": return
	material=ShaderMaterial.new()
	material.shader=preload("res://game/illustration.gdshader")

func rect(x,y,w,h,r,c,edge=Color.TRANSPARENT,line=0,shade=0):
	var sb=StyleBoxFlat.new()
	sb.bg_color=c
	sb.set_corner_radius_all(r)
	sb.set_border_width_all(line)
	sb.border_color=edge
	sb.shadow_size=shade
	sb.shadow_color=Color(.15,.052,.061,.24)
	sb.shadow_offset=Vector2(0,shade*.34)
	draw_style_box(sb,Rect2(x,y,w,h))

func word(x,y,w,s,sz=21,color=INK,align=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string(font,Vector2(x,y+sz*.353),str(s),align,w,sz,color)

func dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func line(x,y,x2,y2,c,w):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func target(id,x,y,w,h):
	buttons[id]=Rect2(x,y,w,h)
	return hover==id

func button(id,x,y,w,h,s,fill=FACE,fg=INK,sz=21):
	if target(id,x,y,w,h):
		fill=fill.lightened(.15) if fill!=FACE else Color("ffdfa4")
		y-=2
	rect(x,y+3,w,h,17,fill.darkened(.22))
	rect(x,y,w,h,17,fill)
	word(x,y+h*.5,w,s,sz,fg)

func icon(kind,x,y):
	draw_set_transform(Vector2(x,y))
	match kind:
		"招租":
			line(-8,10,9,-7,INK,11)
			line(-8,10,9,-7,GOLD,7)
			line(-7,9,-1,16,INK,8)
			line(-7,9,-1,16,GOLD,5)
			dot(8,-7,12,INK)
			dot(8,-7,10,Color("f9b43c"))
			dot(8,-7,5,INK)
			dot(8,-7,3,FACE)
		"扩建":
			rect(-15,-2,30,18,3,Color("e89950"),INK,2)
			rect(-5,4,10,12,2,INK)
			for w in [10,6]:
				var c=INK if w==10 else CORAL
				line(-19,1,2,-14,c,w)
				line(-2,-14,19,1,c,w)
			dot(14,-13,10,TEAL)
			line(14,-19,14,-7,WHITE,3)
			line(8,-13,20,-13,WHITE,3)
		"装修":
			rect(-14,-15,28,24,8,Color("f2887c"),INK,2)
			rect(-15,0,30,14,6,CORAL,INK,2)
			for i in [-1,1]:
				dot(i*14,4,7,INK)
				dot(i*14,4,5,Color("ffa38d"))
				rect(i*12-2,13,5,5,2,INK)
		"租客":
			for i in [-1,1]:
				dot(i*13,-2,5,BROWN)
				dot(i*5,-11,5,BROWN)
			dot(0,7,9,BROWN)
			for i in [-1,1]: dot(i*6,10,7,BROWN)
		"coin":
			dot(0,0,17,Color("ac6224"))
			dot(0,-1,15,Color("ffbd3c"))
			dot(0,-1,11,Color("eb8e26"))
			word(-15,-2,30,"✦",20,Color("fff2ab"))
		"snow":
			for i in 6:
				var p=Vector2.from_angle(i*PI/3)*16
				line(0,0,p.x,p.y,Color("4384b4"),3)
				dot(p.x,p.y,3,Color("4384b4"))
	draw_set_transform(Vector2.ZERO)

func notify(s):
	toast=s
	toast_time=3.

func at(p):
	for id in buttons:
		if buttons[id].has_point(p): return id
	return ""

func _process(dt):
	tick+=dt
	toast_time-=dt
	for fx in feedback.duplicate():
		fx[1]-=dt
		if fx[1]<=0: feedback.erase(fx)
	pointer=get_global_mouse_position()
	hover=at(pointer)
	var hand=hover!="" or (panel=="" and not immersive and g.hit(pointer)!="")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	queue_redraw()

func show_guest_bubble():
	return true

func _draw():
	buttons.clear()
	if snow and panel=="": Climate.particles(self,0,0,1440,810,118,true)
	if immersive: return
	if panel=="":
		bar()
		if g.guest and show_guest_bubble():
			var p=g.screen(g.guest,2.41)
			if p.y>134 and p.y<720 and p.x>0 and p.x<1440:
				var x=clampf(p.x-111,16,1200)
				rect(x,p.y-53,222,49,22,FACE,GOLD,2,5)
				word(x,p.y-29,222,"房东，还有空房吗？" if g.tenants==g.floors else "房东，我能入住吗？",20)
				draw_colored_polygon(PackedVector2Array([Vector2(x+100,p.y-8),Vector2(x+118,p.y-8),Vector2(x+108,p.y+5)]),FACE)
				target("招租申请",x,p.y-54,222,60)
		if g.outing and g.outing.inside:
			var going=g.outing.actor
			var where=g.screen(going,2.6)
			if where.y>148 and where.y<685:
				button("findTenant",clampf(where.x-121.,28.,1171.),where.y-28,241,43,going.NAMES[going.idx]+"在"+g.outing.place.title(g.outing.store)+"  ›",TEAL,WHITE,17)
		for pet in g.pets:
			if "journal" in pet and not pet.journal.has_gift() and pet.journal.remaining>0. and pet.action!=2 and not g.visit and not g.dragging and pet.affection<=0.:
				var tip_pos=g.screen(pet,3.06+pet.seated*.57)
				var thought=pet.journal.thought
				var wide=font.get_string_size(thought,0,-1,17).x+28
				var x=clampf(tip_pos.x-wide*.5,13,1427-wide)
				if tip_pos.y>143 and tip_pos.y<645 and tip_pos.x>0 and tip_pos.x<1440 and (not g.guest or g.screen(g.guest,2.41).distance_to(tip_pos)>210):
					rect(x,tip_pos.y-32,wide,36,17,FACE,GOLD,1,3)
					word(x,tip_pos.y-14,wide,thought,17)
			if pet.action==2:
				var p=g.screen(pet,2.17)
				word(p.x,p.y-12*sin(tick*1.9),78,"Z z z",22,WHITE)
		for fx in feedback:
			var p=g.screen(fx[0],2.03)
			word(p.x-68,p.y-60*(1.-fx[1]),136,"♥   ♥",34,CORAL)
		if hover=="" and not g.dragging:
			var tip=g.hint(pointer)
			if tip!="":
				var w=font.get_string_size(tip,0,-1,18).x+34
				var x=clampf(pointer.x-w/2,4,1436-w)
				rect(x,pointer.y-58,w,36,16,Color("563a39e8"))
				word(x,pointer.y-40,w,tip,18,WHITE)
	else:
		draw_rect(Rect2(0,0,1440,810),Color(.075,.045,.102,.41))
		dialog()
	if toast_time>0:
		var w=font.get_string_size(toast,0,-1,21).x+49
		var y=13 if panel=="招租公告" else 94
		rect(720-w/2,y,w,48,23,Color("58352bf2"))
		word(720-w/2,y+24,w,toast,21,FACE)

func draw_time():
	rect(23,22,301,58,29,FACE,GOLD,2,6)
	var season=Climate.Village.season(g.day)
	if season==0: icon("snow",55,51)
	else:
		for j in 6:
			var p=Vector2(55,51)+Vector2.from_angle(j*PI/3.)*10.
			dot(p.x,p.y,7,[CORAL,Color("e4919a"),TEAL,Color("d8812c")][season])
		dot(55,51,7,GOLD)
	word(76,50,91,Climate.Village.date(g.day),21)
	line(172,38,172,64,GOLD,2)
	word(181,49,82,"%02d:%02d"%[floori(g.hour),floori(g.hour*60)%60],22)
	button("speed",266,31,47,37,["Ⅱ","1×","3×","8×"][g.speed],TEAL,WHITE,17)

func bar():
	draw_time()
	rect(1190,22,154,56,28,FACE,GOLD,2,6)
	icon("coin",1222,50)
	word(1240,49,93,str(g.coins),24)
	button("help",1360,23,54,50,"?",FACE,INK,26)
	for i in 4:
		var s=["招租","扩建","装修","租客"][i]
		var x=501+i*112
		var y=704 if target(s,x,701,103,102) else 710
		rect(x,y+4,103,81,22,BROWN)
		rect(x,y,103,81,22,FACE,GOLD,3,5)
		icon(s,x+51,y+28)
		word(x,y+61,103,s,20)
		if (i==0 and (g.guest or g.board.notices.any(func(a):return not a.ids.is_empty()))) or (i==3 and g.leases.pending(g.tenants)):
			dot(x+92,y+8,10,WHITE)
			dot(x+92,y+8,8,CORAL)
	button("view",25,742,126,43,"全景" if g.zoom>1.01 else "近看",FACE,INK,18)
	button("hide",1313,742,102,43,"沉浸",FACE,INK,18)

const PORTRAITS=[
	preload("res://assets/portraits/bunny.png"),
	preload("res://assets/portraits/fox.png"),
	preload("res://assets/portraits/kitten.png")
]

func has_portrait():
	return (panel=="招租" and g.tenants<3) or panel in g.Spirit.NAMES

func panel_bounds():
	return Rect2(324,171,792,474) if has_portrait() else Rect2(468,171,504,474)

func character_card():
	var visitor=panel=="招租"
	var i=g.tenants if visitor else selected
	var shade=[Color("f5b098"),Color("f2bb7a"),Color("b9b4dc")][i]
	rect(324,171,792,474,32,FACE,GOLD,3,14)
	rect(341,188,306,440,24,shade.lightened(.27))
	dot(494,382,137,shade.lightened(.47))
	for j in 6:
		word([383,574,375,552,605,393][j],[271,532,478,243,316,529][j],24,"✦",16+j*2,WHITE)
	rect(401,514,188,12,6,shade)
	draw_texture_rect(PORTRAITS[i],Rect2(340,223 if i==0 else 237,310,310),false)
	if visitor:
		rect(401,554,188,41,20,FACE)
		word(401,574,188,g.Spirit.KINDS[i],21,INK)
	else:
		var friend=g.ties.closest(i+g.friends.COUNT)
		var caption=g.Spirit.KINDS[i]
		if friend>=0:
			caption+="  ·  好友 "+g.friends.name_of(friend)+"  ♥ "+str(g.ties.level(i+g.friends.COUNT,friend))
		word(340,603,308,caption,17,INK)
	button("close",1049,196,45,40,"×",Color("f4daba"),INK,25)
	word(691,230,290,g.Spirit.NAMES[i],37,INK,HORIZONTAL_ALIGNMENT_LEFT)
	if not visitor: word(862,230,171,"亲密度  %d"%g.town.bond[i],18,CORAL)
	var info=("入住申请" if g.board.story==i else "主楼招租") if visitor else "%d 楼    ·    %s"%[i+1,g.pets[i].activity_label()]
	word(692,278,370,info+("    ·    期望日租 %d"%g.Leases.BASE[i] if visitor else ("    ·    待续约" if g.leases.remaining[i]==0 else "    ·    日租 %d 金币"%g.leases.rate[i])),20,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	line(692,310,1073,310,GOLD,1.5)
	if visitor:
		word(681,373,391,["","“ 房东，我想住在有花的房间里。”","“ 房东，我想每天都能看见星星。”"][i],20)
		var avail=g.floors>i
		word(683,462,391,"还有 %d 间空房"%(g.floors-i) if avail else "房间住满了，扩建后可以入住。",20,BROWN)
		if avail and g.board.story!=i:
			button("publishMain",686,529,390,63,"发布主楼招租公告",TEAL,WHITE)
		else:
			button("invite" if avail else "build",686,529,390,63,"已收到申请  ·  商量租约" if avail else "去加盖一层",TEAL,WHITE)
	else:
		button("contract"+str(i),383,538,224,42,"查看租约" if g.leases.remaining[i]>0 else ("商量续租" if g.leases.remaining[i]==0 else "商量租约"),TEAL,WHITE,19)
		for k in 3:
			var value=g.pets[i].needs[k]
			var y=353+k*46
			word(681,y,72,["饱腹","精力","心情"][k],19)
			rect(764,y-8,238,16,8,Color("efdec5"))
			rect(764,y-8,maxf(3.,value*2.38),16,8,[CORAL,TEAL,Color("e6a23e")][k])
			word(1010,y,62,str(roundi(value)),18)
			button("do"+str(k),686+k*133,496,123,48,["摸摸头","喂草莓","休息"][k],Color("f6d7b4"),INK,19)
		button("follow",686,561,188 if g.tenants>=2 else 390,48,"近距离观察",TEAL,WHITE)
		if g.tenants>=2:
			button("visitHome",886,561,190,48,"请"+g.Spirit.NAMES[(i+1)%g.tenants]+"串门",Color("ffce89"),INK,18)

func dialog():
	if has_portrait():
		character_card()
		return
	rect(468,171,504,474,28,FACE,GOLD,3,12)
	word(500,221,440,panel,31)
	line(505,262,935,262,GOLD,1.5)
	button("close",899,196,45,39,"×",Color("f4daba"),INK,25)
	var idx=g.tenants
	match panel:
		"招租":
			word(476,352,488,"三位精灵都已入住",26)
			word(476,418,488,"每天清晨 06:00 自动收租",21,BROWN)
			button("renters",515,535,410,58,"看看租客",TEAL,WHITE)
		"扩建":
			var grade=g.layout.home_level
			var rooms_now=g.floors+grade*3
			var text="侧翼 +3 间   ·   %d 金币"%g.layout.INVEST[grade+1] if grade<2 else "已升满级  ·  共 %d 间房"%rooms_now
			button("upgradeMain",515,279,410,58,text+"   ›",Color("ffcf83"),INK,21)
			if g.floors==3:
				word(480,385,480,"已建 %d 间   ·   整栋最高 9 间"%rooms_now,22,BROWN)
				if grade: button("annex",515,450,410,60,"进入侧翼招租",TEAL,WHITE)
				else: word(480,465,480,"升级后开放东翼和西翼",19,TEAL)
			else:
				word(477,376,486,"新增 1 间套房   ·   %s"%STYLES[g.floors],21)
				word(480,419,480,"加盖 %d 金币   ·   "%g.cost()+("还剩 %d"%(g.coins-g.cost()) if g.coins>=g.cost() else "还差 %d"%(g.cost()-g.coins)),20,BROWN)
				button("raise",515,465,410,60,"确认加盖第 %d 层"%(g.floors+1),TEAL,WHITE)
			button("addApartment",515,539,410,58,"＋  在地图新建一栋公寓",Color("f4d59c"),INK,21)
		"装修":
			for i in g.floors:
				button("floor"+str(i),515+i*140,288,130,44,"%d 楼"%(i+1),TEAL if selected==i else Color("f4daba"),WHITE if selected==i else INK)
			for i in 3:
				var fill=[Color("f7b9b1"),Color("a8d9c4"),Color("c5c5f4")][i]
				button("style"+str(i),515,349+i*53,410,44,STYLES[i]+("   ✓" if g.themes[selected]==i else ""),fill)
			button("lamp",515,567,158,46,"关灯" if g.rooms[selected].lit else "开灯",Color("f7cc86"),INK,18)
			var auto=g.rooms[selected].automatic
			button("autoLight",683,567,242,46,"夜间自动熄灯  ✓" if auto else "夜间自动熄灯  关",TEAL if auto else Color("f4daba"),WHITE if auto else INK,18)
		"租客":
			for i in g.floors:
				var pet=g.pets[i] if i<idx else null
				var txt="%d 楼     "%(i+1)
				if pet: txt+=pet.NAMES[i]+"    "+pet.activity_label()+"    "+("待续约" if g.leases.remaining[i]==0 else str(g.leases.rate[i])+" / 日")
				else: txt+="空房   ·   邀请精灵入住"
				button("pet"+str(i),510,294+i*76,329 if pet else 420,58,txt,Color("f8dfbc"),INK,17)
				if pet: button("diary"+str(i),847,294+i*76,84,58,"手帐",TEAL,WHITE,18)
			word(480,533,480,"每天清晨 06:00 收租   ·   合计 %d 金币"%g.income(),19,BROWN)
			if g.layout.home_level:
				button("annex",514,567,199,47,"侧翼租客",TEAL,WHITE,19)
				button("contracts",725,567,201,47,"租约与续租",TEAL,WHITE,19)
			else: button("contracts",514,567,412,47,"租约与续租",TEAL,WHITE,19)
		"房东手册":
			for i in 6:
				word(493,291+i*38,454,["信箱里有心愿，完成后记得领谢礼","在租客档案里请邻居来串门","吃草莓、浇花和看雪能为店铺备货","开店后招店员，账本里看经营报表","滚轮缩放，拖动平移，空格暂停","H 隐藏界面，Esc 返回，F11 全屏"][i],19)
			button("quality",515,514,194,44,"画质 · 流畅" if g.economy else "画质 · 高清",Color("f4daba"),INK,19)
			var full=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
			button("fullscreen",724,514,201,44,"退出全屏" if full else "全屏显示",Color("f4daba"),INK,19)
			button("sound",515,567,194,46,"音效关" if g.chimes.muted else "音效开",Color("f4daba"))
			button("close2",724,567,201,46,"知道了",TEAL,WHITE)

func act(id):
	if g.building: return
	match id:
		"close","close2": panel=""
		"help": panel="房东手册"
		"fullscreen": g.toggle_fullscreen()
		"quality":
			g.apply_quality(not g.economy)
			g.save()
		"sound":
			g.chimes.muted=not g.chimes.muted
			g.chimes.ding([784])
			g.save()
		"view":
			if g.zoom>1.01: g.reset_camera()
			else: g.watch(0)
		"hide": immersive=true
		"speed": g.speed=(g.speed+1)%4
		"招租","招租申请": panel="招租"
		"扩建","build": panel="扩建"
		"装修": panel="装修"
		"租客","renters": panel="租客"
		"raise":
			if g.floors>=3: return
			if g.coins<g.cost():
				notify("还差 %d 金币，可以先完成心愿或经营店铺"%(g.cost()-g.coins))
				return
			panel=""
			g.expand()
		"lamp": g.switch_lamp(selected)
		"autoLight":
			g.rooms[selected].automatic=not g.rooms[selected].automatic
			g.sync_light(selected)
			g.save()
		"visitHome":
			panel=""
			g.invite_neighbor(selected)
		"follow":
			panel=""
			g.watch(selected)
		_:
			var i=int(id.right(1))
			if id.begins_with("pet"):
				selected=i
				panel=g.Spirit.NAMES[i] if i<g.tenants else "招租"
			if id.begins_with("floor"): selected=i
			if id.begins_with("style"):
				g.rooms[selected].change(i)
				g.themes[selected]=i
				panel=""
				g.save()
				notify("%d 楼换上了「%s」"%[selected+1,STYLES[i]])
			if id.begins_with("do"):
				panel=""
				g.interact(selected,i)
