extends "res://game/town_ui.gd"
const PlushActor=preload("res://game/plush.gd")

const FRIENDS=preload("res://game/travellers.gd")
const SHEETS=[preload("res://assets/travel/wood.png"),preload("res://assets/travel/wave.png"),preload("res://assets/travel/wind.png")]

func friend_sprite(i,pose,center,size,flip=false):
	var rect_pos=center-Vector2.ONE*size*.5
	var dest=Rect2(rect_pos,Vector2(-size if flip else size,size))
	draw_texture_rect_region(SHEETS[floori(i/3.)],dest,Rect2(418*pose+2,418*(i%3)+2,414,414))

func shopper(i):
	var pool=g.friends.locals(g.layout.plots[i+1][1])
	var n=g.town.sold[i]+g.town.served[i]
	if pool.is_empty() or n%3==2: return g.town.customer(i)
	return 3+pool[(n-floori(n/3.))%pool.size()]

const OPTIONS=[["杏仁薄片","薄荷叶","奶油花"],["天空蓝","草莓红","蜂蜜金"],["月亮","北斗七星","星云"]]
const REQUEST=[
	["想加点脆脆的坚果。","放一片清凉的绿叶吧。","想要白云一样的奶香。"],
	["丝带用晴天的颜色吧。","请系一条像红莓的丝带。","想要阳光色的丝带。"],
	["想要一枚弯弯的月牙书签。","书签上想要勺子形的七颗星。","喜欢像云雾一样的星团。"]]
const TOPICS=["选择塔上的装饰","选择花束丝带","选择随书附赠的书签"]
var cheer_until=0.
var customer_id=0
var order_item=0

func panel_bounds():
	if panel=="店内": return Rect2(0,0,1440,810)
	return super.panel_bounds()

func act(id):
	var t=g.town
	var i=district
	if id=="visit":
		if t.level[i]:
			panel="店内"
			cheer_until=0.
		return
	if id.begins_with("serve"):
		if tick<cheer_until: return
		customer_id=shopper(i)
		order_item=int(id.right(1))
		var bonus=t.serve(i,order_item)
		if bonus<0: return
		if bonus:
			cheer_until=tick+1.05
			g.chimes.ding([784,988,1175])
			notify("正是我想要的！   小费 +%d"%bonus)
		else:
			notify("收到啦，这次按原价结算")
		g.save()
		return
	super.act(id)

const INTERIOR=[
	preload("res://assets/world/counter0.png"),
	preload("res://assets/world/counter1.png"),
	preload("res://assets/world/counter2.png")
]
const GOODS_ATLAS=preload("res://assets/world/goods.png")
const COUNTER_Y=[370.,420.,414.]

func shadow_at(foot,r):
	draw_set_transform(foot,0.,Vector2(1.,.18))
	for k in 10: dot(0.,0.,r*(1.-k*.062),Color(.18,.047,.043,.078))
	draw_set_transform(Vector2.ZERO)

func merchant(idx,foot,h,happy,host=false):
	var time=tick+(.95 if host else 0.)
	var cycle=fmod(time/2.28,1.)
	var blink=cycle>.63 and cycle<.695
	var clip="blink" if blink else "idle"
	var phase=cycle
	if host and fmod(time,5.)<1.85:
		clip="tilt"
		phase=fmod(time,5.)/1.85
	if happy:
		clip="pet"
		phase=clampf(1.-(cheer_until-tick)/1.05,0.,1.)
	var seq=PlushActor.sequence(idx,clip)
	var frame=int((cycle-.63)*45.) if clip=="blink" else roundi((seq.size()-1)*(1.-absf(phase*2.-1.)))
	var tex=seq[frame]
	var w=h*float(tex.get_width())/tex.get_height()
	draw_texture_rect(tex,Rect2(foot.x-w/2,foot.y-h*.938,w,h),false,Color("fff5e8"))

func product(i,j,center,diameter):
	var side=Vector2.ONE*diameter
	var uv=Rect2(418*j+4,418*i+3,410,410)
	draw_texture_rect_region(GOODS_ATLAS,Rect2(center-side*.5,side),uv)

func scene(i,who,happy,serving):
	var top=COUNTER_Y[i]
	var photo=INTERIOR[i]
	draw_texture_rect(photo,Rect2(0,0,1440,810),false)
	for j in 48:
		var x=fposmod(79.87*j+12*sin(tick+j),1440.)
		var y=500.-fposmod(tick*(7+j%14)+j*81.51,500.)
		dot(x,y,1.+sin(j+tick),Color(1.,.86,.49,.4))
	# Keep the merchant behind the counter by drawing its front edge again.
	merchant(i,Vector2(716,top+58),449.,happy,true)
	var v=top/810.
	draw_texture_rect_region(photo,Rect2(0,top,1440,810-top),
			Rect2(0,v*photo.get_height(),photo.get_width(),(1.-v)*photo.get_height()))
	var on_display=clampi(g.town.level[i],1,3)
	for j in on_display:
		var loc=Vector2(886-j*68.,top+21)
		shadow_at(loc,49.)
		product(i,(j+1)%3,loc-Vector2(0,35),86.)
	if serving or happy:
		var foot=Vector2(449,738)
		shadow_at(foot,137.)
		if who>=3:
			var y=548.+4.*sin(tick*3.)
			friend_sprite(who-3,1 if happy else 0,Vector2(449,y),361.)
		else: merchant(who,foot,438.,happy)
		if happy:
			var f=1.-(cheer_until-tick)/1.05
			var delivery=Vector2(770,top+4).lerp(foot-Vector2(0,113),smoothstep(0.,.75,f))
			delivery.y-=84.*sin(PI*minf(1.,f/.75))
			product(i,order_item,delivery,92.)
			for j in 5:
				var dx=cos(j*2.1)*145.
				word(422+dx,454-f*107-absf(dx)*.3,54,"♥" if j%2 else "✦",22,Color(1.,.87,.54,1.-f))
		else:
			var pos=Vector2(326,288 if who>=3 else (316 if who==0 else 343))
			rect(pos.x-193,pos.y,386,64,28,FACE,GOLD,2,8)
			draw_colored_polygon(PackedVector2Array([pos+Vector2(55,62),pos+Vector2(79,83),pos+Vector2(83,62)]),FACE)
			word(pos.x-190,pos.y+32,380,REQUEST[i][g.town.preference(i)],21)
	else:
		for j in 3:
			var loc=Vector2(532+j*67,top+22)
			shadow_at(loc,44.)
			product(i,j,loc-Vector2(0,34),83.)

func dialog():
	if panel!="店内":
		super.dialog()
		return
	var i=district
	var t=g.town
	var n=t.batch[i]
	var serving=n>0 and t.remaining[i]>0.
	var happy=cheer_until>tick
	var who=customer_id if happy else shopper(i)
	scene(i,who,happy,serving)
	button("街区",26,24,129,47,"店铺经营",FACE,INK,18)
	button("mapBack",166,24,127,47,"世界地图",FACE,INK,18)
	rect(1001,25,410,717,29,Color("713d29"),Color("522b20"),2,13)
	rect(1009,32,394,700,24,FACE,GOLD,3)
	var x=1026
	var width=360
	button("speed",x,49,62,39,["暂停","1×","3×","8×"][g.speed],TEAL,WHITE,17)
	word(1088,68,88,"%02d:%02d"%[int(g.hour),int(g.hour*60)%60],18)
	icon("coin",1207,68)
	word(1226,68,83,str(g.coins),19)
	button("close",1336,47,43,40,"×",Color("f4daba"),INK,24)
	line(x+6,107,x+width-6,107,GOLD,1.4)
	var location=g.layout.REGIONS[g.layout.plots[i+1][1]]
	word(x,142,width,location+"   ·   "+str(t.level[i])+" 级",18,TINT[i])
	word(x,185,width,Town.SHOPS[i],32)
	word(x,232,width,"%s库存 %d   ·   已售 %d 份"%[Town.GOODS[i],t.stock[i],t.sold[i]],18,BROWN)
	if serving:
		var remain=ceili(t.remaining[i]*60)
		rect(x+14,261,332,9,5,Color("eed9b6"))
		rect(x+14,261,maxf(6.,332*t.remaining[i]/(.75+.25*n)),9,5,TINT[i])
		word(x,295,width,"第 %d / %d 单   ·   还剩 %d 分钟"%[t.served[i]+1,n,remain],17,TINT[i])
		word(x,343,width,TOPICS[i],22)
		if happy: word(x,495,width,"下一位客人马上就到",20,TEAL)
		else:
			for j in 3:
				var id="serve"+str(j)
				var y=377+87*j
				var active=target(id,x+12,y,336,76)
				rect(x+12,y+3,336,76,18,TINT[i])
				rect(x+12,y,336,76,18,PALE[i] if active else Color("fffdfa"),TINT[i] if active else GOLD,1.5)
				product(i,j,Vector2(x+68,y+37),72 if active else 66)
				word(x+106,y+37,172,OPTIONS[i][j],21)
				word(x+280,y+34,45,"›",28,TINT[i])
		word(x,663,width,"选对搭配，额外获得 %d 金币"%(12+t.level[i]*4),17,TINT[i])
		word(x,693,width,"来不及接单也会自动售出",16,BROWN)
	else:
		product(i,1,Vector2(1205,341),151)
		if n>0:
			word(x,454,width,"这一批卖完啦",26)
			word(x,507,width,"货款 %d    ·    小费 %d"%[t.sales(i,n),t.tips[i]],20,BROWN)
			button("take",x+12,548,336,62,"收款   +%d 金币"%t.proceeds(i),TINT[i],WHITE,22)
		else:
			var q=t.quantity(i)
			word(x,454,width,"准备下一批吧" if q else "柜台空啦",25)
			var label=task_text(i,Town.JOBS[i])
			if q: label="上架 %d 份   ·   预计 %d 金币"%[q,t.sales(i,q)]
			elif t.cooldown[i]>0.: label="备货还需 %d 分钟"%ceili(60*t.cooldown[i])
			word(x,507,width,"每批最多 %d 份，亲密度会提高售价"%(t.level[i]+1),17,BROWN)
			button("sell",x+12,548,336,62,label,TINT[i],WHITE,20)
		button("close2",x+30,638,300,49,"回雪松公寓",Color("f2dab4"),INK,19)
