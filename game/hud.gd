extends Control

const FACE=Color("fff4dc")
const WHITE=Color("fffdf5")
const GOLD=Color("e5b377")
const INK=Color("5b3328")
const BROWN=Color("9c6850")
const CORAL=Color("d4544e")
const TEAL=Color("387975")
const RENTS=[80,110,150]
const STYLES=["莓果奶油","薄荷森林","星空蓝莓"]
var font=SystemFont.new()
var g
var buttons={}
var panel=""
var toast=""
var toast_time=0.
var tick=0.
var hover=""
var snow=true
var immersive=false
var selected=0
var feedback=[]
var pointer=Vector2.ZERO

func _ready():
	font.font_names=PackedStringArray(["PingFang SC","Hiragino Sans GB","Microsoft YaHei","Noto Sans CJK SC"])
	font.font_weight=650
	mouse_filter=MOUSE_FILTER_IGNORE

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

func _draw():
	buttons.clear()
	if snow:
		for i in 118:
			var p=Vector2(fposmod(sin(i*31.309)*13609.54+30*sin(tick*.63+i),1440),fposmod(cos(i*56.34)*8034.8+tick*(24+i%43),810))
			if g.outside(p) or i%9==0: dot(p.x,p.y,1.25+(i%4)*.57,Color(1,1,1,.68))
	if immersive: return
	if panel=="":
		bar()
		if g.guest:
			var p=g.screen(g.guest,2.85)
			if p.y>134 and p.y<720 and p.x>0 and p.x<1440:
				var x=clampf(p.x-111,16,1200)
				rect(x,p.y-53,222,49,22,FACE,GOLD,2,5)
				word(x,p.y-29,222,"房东，还有空房吗？" if g.tenants==g.floors else "房东，我能入住吗？",20)
				draw_colored_polygon(PackedVector2Array([Vector2(x+100,p.y-8),Vector2(x+118,p.y-8),Vector2(x+108,p.y+5)]),FACE)
				target("招租申请",x,p.y-54,222,60)
		for pet in g.pets:
			if pet.action==2:
				var p=g.screen(pet,2.6)
				word(p.x,p.y-12*sin(tick*1.9),78,"Z z z",22,WHITE)
		for fx in feedback:
			var p=g.screen(fx[0],2.5)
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
		rect(720-w/2,94,w,48,23,Color("58352bf2"))
		word(720-w/2,118,w,toast,21,FACE)

func bar():
	rect(23,22,301,58,29,FACE,GOLD,2,6)
	icon("snow",55,51)
	word(76,50,91,"冬  %d 日"%g.day,21)
	line(172,38,172,64,GOLD,2)
	word(181,49,82,"%02d:%02d"%[floori(g.hour),floori(g.hour*60)%60],22)
	button("speed",266,31,47,37,["Ⅱ","1×","3×","8×"][g.speed],TEAL,WHITE,17)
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
		if i==0 and g.guest:
			dot(x+92,y+8,10,WHITE)
			dot(x+92,y+8,8,CORAL)
	button("view",25,742,126,43,"全景" if g.zoom>1.01 else "近看",FACE,INK,18)
	button("hide",1313,742,102,43,"沉浸",FACE,INK,18)

func dialog():
	rect(468,171,504,474,28,FACE,GOLD,3,12)
	word(500,221,440,panel,31)
	line(505,262,935,262,GOLD,1.5)
	button("close",899,196,45,39,"×",Color("f4daba"),INK,25)
	var idx=g.tenants
	match panel:
		"招租":
			if idx==3:
				word(476,352,488,"三位精灵都已入住",26)
				word(476,418,488,"每天清晨 06:00 自动收租",21,BROWN)
				button("renters",515,535,410,58,"看看租客",TEAL,WHITE)
				return
			word(480,314,480,"%s  ·  %s"%[g.Spirit.KINDS[idx],g.Spirit.NAMES[idx]],27,TEAL)
			word(480,375,480,["","“ 房东，我想住在有花的房间里。”","“ 房东，我想每天都能看见星星。”"][idx],21)
			word(480,442,480,"日租 %d 金币   /   %d 间空房"%[RENTS[idx],g.floors-idx],22,BROWN)
			var avail=g.floors>idx
			button("invite" if avail else "build",515,532,410,60,"邀请入住" if avail else "去加盖一层",TEAL,WHITE)
		"扩建":
			word(480,314,480,"雪松公寓   ·   %d 层"%g.floors,26,TEAL)
			if g.floors==3:
				word(480,405,480,"已经盖到顶层啦。",22,BROWN)
				button("close2",515,530,410,60,"回到公寓",TEAL,WHITE)
			else:
				word(477,376,486,"新增 1 间套房   ·   %s"%STYLES[g.floors],21)
				word(480,437,480,"建造费用   %d 金币"%g.cost(),22,BROWN)
				button("raise",515,530,410,60,"确认加盖第 %d 层"%(g.floors+1),TEAL,WHITE)
		"装修":
			for i in g.floors:
				button("floor"+str(i),515+i*140,288,130,44,"%d 楼"%(i+1),TEAL if selected==i else Color("f4daba"),WHITE if selected==i else INK)
			for i in 3:
				var fill=[Color("f7b9b1"),Color("a8d9c4"),Color("c5c5f4")][i]
				button("style"+str(i),515,362+i*66,410,51,STYLES[i]+("   ✓" if g.themes[selected]==i else ""),fill)
			button("lamp",515,567,410,46,"关灯" if g.rooms[selected].lit else "开灯",TEAL,WHITE)
		"租客":
			for i in g.floors:
				var pet=g.pets[i] if i<idx else null
				var txt="%d 楼     "%(i+1)
				if pet: txt+=pet.NAMES[i]+"     "+pet.ACTIVITIES[pet.action]+"     "+str(RENTS[i])+" / 日"
				else: txt+="空房   ·   邀请精灵入住"
				button("pet"+str(i),510,294+i*76,420,58,txt,Color("f8dfbc"))
			word(480,564,480,"每天清晨 06:00 收租   ·   合计 %d 金币"%g.income(),19,BROWN)
		"房东手册":
			for i in 6:
				word(493,302+i*46,454,["点击精灵摸摸头，点床或点心桌互动","点击书架、盆栽、窗户或吊灯试试","滚轮缩放，拖动平移，双击空白复位","空格暂停，左上角调整时间速度","H 键切换沉浸模式，Esc 返回","自动存档   ·   每天 06:00 收租"][i],19)
			button("sound",515,567,194,46,"音效关" if g.chimes.muted else "音效开",Color("f4daba"))
			button("close2",724,567,201,46,"知道了",TEAL,WHITE)
		_:
			var pet=g.pets[selected]
			word(480,295,480,"%s   ·   %s   ·   %s"%[pet.KINDS[selected],pet.ACTIVITIES[pet.action],str(RENTS[selected])+" / 日"],20,TEAL)
			for i in 3:
				var value=pet.needs[i]
				word(515,351+i*47,82,["饱腹","精力","心情"][i],19)
				rect(613,343+i*47,222,17,8,Color("efdec5"))
				rect(613,343+i*47,maxf(3.,value*2.22),17,8,[CORAL,TEAL,Color("e6a23e")][i])
				word(842,351+i*47,66,str(roundi(value)),18)
			for i in 3:
				button("do"+str(i),512+i*142,504,130,49,["摸摸头","喂草莓","休息"][i],Color("f6d7b4"),INK,19)
			button("follow",512,570,414,44,"近距离观察",TEAL,WHITE)

func act(id):
	if g.building: return
	match id:
		"close","close2": panel=""
		"help": panel="房东手册"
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
				notify("还差 %d 金币，清晨六点会收到租金"%(g.cost()-g.coins))
				return
			panel=""
			g.expand()
		"invite":
			panel=""
			g.invite()
		"lamp": g.switch_lamp(selected)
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
