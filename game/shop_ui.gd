extends "res://game/town_ui.gd"
const PlushActor=preload("res://game/bunny.gd")

const OPTIONS=[["杏仁薄片","薄荷叶","奶油花"],["天空蓝","草莓红","蜂蜜金"],["月亮","北斗七星","星云"]]
const REQUEST=[
	["想加点脆脆的坚果。","放一片清凉的绿叶吧。","想要白云一样的奶香。"],
	["丝带用晴天的颜色吧。","请系一条像红莓的丝带。","想要阳光色的丝带。"],
	["想要一枚弯弯的月牙书签。","书签上想要勺子形的七颗星。","喜欢像云雾一样的星团。"]]
const TOPICS=["选择塔上的装饰","选择花束丝带","选择随书附赠的书签"]
var cheer_until=0.
var customer_id=0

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
		customer_id=t.customer(i)
		var bonus=t.serve(i,int(id.right(1)))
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

func draw_customer(idx,happy):
	var h=398.
	var foot=Vector2(485,727)
	draw_set_transform(foot,0.,Vector2(1.,.18))
	for k in 9: dot(0.,0.,128.-k*8,Color(.22,.073,.117,.062))
	draw_set_transform(Vector2.ZERO)
	var who=g.pets[idx] if idx<g.tenants else g.guest
	if who and who.idx==idx and who is PlushActor:
		var seq=who.frames["pet" if happy else "idle"]
		var phase=1.-(cheer_until-tick)/1.05 if happy else fmod(tick/2.28,1.)
		var tex=seq[roundi((seq.size()-1)*(1.-absf(phase*2.-1.)))]
		var w=h*float(tex.get_width())/tex.get_height()
		draw_texture_rect(tex,Rect2(foot.x-w/2,foot.y-h*.938,w,h),false)
	else:
		draw_texture_rect(PORTRAITS[idx],Rect2(foot.x-176,foot.y-314,352,352),false)

func dialog():
	if panel!="店内":
		super.dialog()
		return
	var i=district
	var t=g.town
	var n=t.batch[i]
	var serving=n>0 and t.remaining[i]>0.
	var happy=cheer_until>tick
	var who=customer_id if happy else (t.customer(i) if serving else i)
	draw_texture_rect(SCENES[i],Rect2(0,0,972,810),false)
	snowfall(0,0,972,810,132)
	draw_customer(who,happy)
	button("街区",28,27,146,49,"返回街区",FACE,INK,19)
	rect(972,0,468,810,0,FACE)
	rect(972,0,7,810,0,GOLD)
	button("speed",1006,31,71,42,["暂停","1×","3×","8×"][g.speed],TEAL,WHITE,17)
	word(1083,52,93,"%02d:%02d"%[int(g.hour),int(g.hour*60)%60],19)
	icon("coin",1221,51)
	word(1242,51,89,str(g.coins),21)
	button("close",1359,30,49,43,"×",Color("f4daba"),INK,24)
	var x=1010
	word(x,127,395,Town.PLACES[i]+"    ·    "+str(t.level[i])+" 级",19,TINT[i])
	word(x,179,395,Town.SHOPS[i],35)
	word(x,234,395,"%s库存  %d    ·    已售 %d 份"%[Town.GOODS[i],t.stock[i],t.sold[i]],19,BROWN)
	line(x,271,1405,271,GOLD,2)
	if serving:
		var remain=ceili(t.remaining[i]*60)
		word(x,311,395,"第 %d / %d 单   ·   还剩 %d 分钟"%[t.served[i]+1,n,remain],19,TINT[i])
		var pos=Vector2(485,296 if who==0 else 332)
		if not happy:
			rect(pos.x-205,pos.y,410,71,29,FACE,GOLD,3,7)
			draw_colored_polygon(PackedVector2Array([pos+Vector2(-12,66),pos+Vector2(1,86),pos+Vector2(16,66)]),FACE)
			word(pos.x-201,pos.y+35,402,REQUEST[i][t.preference(i)],22)
		word(x,380,395,TOPICS[i],24)
		for j in 3:
			if happy:
				if j==1: word(x,525,395,"正在迎接下一位客人…",21,TEAL)
			else:
				button("serve"+str(j),x+19,428+78*j,357,59,OPTIONS[i][j],PALE[i],INK,21)
		word(x,701,395,"按客人的心意搭配，多得 %d 金币"%(12+t.level[i]*4),18,TINT[i])
		word(x,743,395,"没来得及接单也会自动卖出",18,BROWN)
	elif n>0:
		word(x,354,395,"今天这一批卖完啦",26)
		word(x,430,395,"货款 %d    ·    小费 %d"%[t.sales(i,n),t.tips[i]],21,BROWN)
		button("take",x+21,507,353,67,"收款   +%d 金币"%t.proceeds(i),TINT[i],WHITE,23)
	else:
		word(x,361,395,"准备下一批吧" if t.stock[i] else "柜台空啦",26)
		var q=t.quantity(i)
		var label=task_text(i,Town.JOBS[i])
		if q: label="上架 %d 份    ·    预计 %d 金币"%[q,t.sales(i,q)]
		elif t.cooldown[i]>0.: label="备货还需 %d 分钟"%ceili(60*t.cooldown[i])
		word(x,426,395,"每批最多 %d 份，亲密度会提高售价"%(t.level[i]+1),18,BROWN)
		button("sell",x+15,497,365,66,label,TINT[i],WHITE)
	if not serving: button("close2",x+40,612,315,53,"回雪松公寓",Color("f2dab4"))
