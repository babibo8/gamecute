extends "res://game/staff_ui.gd"
const PlushActor=preload("res://game/plush.gd")

func shopper(i):
	if g.outing and g.outing.inside and g.outing.store==i and g.outing.place==store(): return g.outing.actor.idx
	var pool=off_duty(g.layout.plots[active_shop(i)][1])
	var t=store()
	var n=t.counter_units(i)+t.served[i]
	if pool.is_empty() or (n%3==2 and t.customer(i)>=g.tenants): return t.customer(i)
	return 3+pool[(n-floori(n/3.))%pool.size()]

const OPTIONS=[["杏仁薄片","薄荷叶","奶油花"],["天空蓝","草莓红","蜂蜜金"],["月亮","北斗七星","星云"],["爱心奶泡","肉桂棒","棉花糖"],["煎蛋","香菇","鲜虾"],["草莓红","鼠尾草绿","薰衣草紫"]]
const REQUEST=[
	["想加点脆脆的坚果。","放一片清凉的绿叶吧。","想要白云一样的奶香。"],
	["丝带用晴天的颜色吧。","请系一条像红莓的丝带。","想要阳光色的丝带。"],
	["想要一枚弯弯的月牙书签。","书签上想要勺子形的七颗星。","喜欢像云雾一样的星团。"],
	["想在奶泡上画颗心。","要一根香香的肉桂棒。","放几颗软绵绵的糖吧。"],
	["来个金黄的煎蛋吧。","我喜欢森林里的蘑菇。","想尝尝海里的鲜虾。"],
	["像草莓一样的红色。","想要一抹叶子的绿。","想坐在薰衣草花田里。"]]
const TOPICS=["选择塔上的装饰","选择花束丝带","选择随书附赠的书签","选择拿铁配料","给汤面加一份浇头","选择扶手椅的布料"]
var customer_id=0
var order_item=0
var last_shopper=-1
var last_store=-1
var last_counter_frame=-1.
var arrival_time=-5.
var crafting=false
const WELCOME=["刚出炉，小心烫爪！","花苞明早就会开。","新到了一本星图册！","奶泡打好啦！","刚煮好，小心烫！","试试这把小椅子？"]
const REGULAR=["给你留了最甜的一块。","还喜欢上次那种花吗？","上回的故事读完了吗？","今天也加奶泡吗？","还是那碗热汤面吗？","我留了你喜欢的面料。"]
const REPLIES=["这次想尝尝别的口味。","我想送给一位朋友。","今晚我们一起读吧！","香气飘到街角了。","闻起来真香呀！","想放在窗边看书。"]

func guest_key(who):
	return who-3 if who>=3 else who+FRIENDS.COUNT

func preparing(i,serving):
	return Front.preparing(store(),i,serving)

func counter_talk(i,staff,who,elapsed):
	var timed=fposmod(elapsed-WALK_IN-FACE_FRONT,13.)
	if elapsed<WALK_IN+FACE_FRONT or timed>4.85: return
	var familiar=g.ties.level(staff,guest_key(who))>0
	var speaking=timed<2.45
	var text=REGULAR[store().menu(i)] if familiar else WELCOME[store().menu(i)]
	if not speaking: text=REPLIES[store().menu(i)]
	var x=379 if speaking else 120
	var y=132 if speaking else 296
	rect(x,y,214,47,20,FACE,GOLD,1.6,5)
	word(x+4,y+23,206,text,17)
	var corner=Vector2(x+198,y+33)
	draw_colored_polygon(PackedVector2Array([corner+Vector2(-12,11),corner+Vector2(27,26),corner+Vector2(7,-5)]),FACE)

const WALK_IN=1.60
const FACE_FRONT=.23
const TRAVEL=583.
const COUNTER_X=449.
const THANKS_TIME=1.05

func panel_bounds():
	if panel=="店内": return Rect2(0,0,1440,810)
	return super.panel_bounds()

func act(id):
	var t=store()
	var i=district
	if id in ["buyOne","buyFour"] and panel=="店内":
		var count=1 if id=="buyOne" else mini(4,Town.CAP-t.stock[i])
		var cost=t.restock(i,count,g.coins,g.day)
		if cost:
			g.coins-=cost
			g.save()
			g.chimes.ding([698,880])
			notify("%s +%d    ·    进货 −%d 金币"%[Town.GOODS[t.menu(i)],count,cost])
		else: notify("货架已经满啦" if t.stock[i]>=Town.CAP else "还差 %d 金币"%(count*t.material(i)-g.coins))
		return
	if id=="visit":
		if t.level[i]:
			panel="店内"
			cheer_until=0.
		return
	if id.begins_with("serve"):
		if tick<cheer_until: return
		customer_id=shopper(i)
		order_item=int(id.right(1))
		pickup=on_tray if t.team.worker[i]>=0 else Vector2(794,COUNTER_Y[store().menu(i)]+4)
		var bonus=t.serve(i,order_item)
		if bonus<0: return
		if bonus:
			cheer_until=maxf(tick,arrival_time+WALK_IN+FACE_FRONT)+THANKS_TIME
			g.chimes.ding([784,988,1175])
			var worker=t.team.worker[i]
			var closer=worker>=0 and g.ties.remember(worker,guest_key(customer_id),g.day,i)
			notify("正是我想要的！   小费 +%d"%bonus+("   ·   友情 +1" if closer else ""))
		else:
			notify("收到啦，这次按原价结算")
		g.save()
		return
	super.act(id)

const INTERIOR=[
	preload("res://assets/world/counter0.png"),
	preload("res://assets/world/counter1.png"),
	preload("res://assets/world/counter2.png"),
	preload("res://assets/world/counter3.png"),
	preload("res://assets/world/counter4.png"),
	preload("res://assets/world/counter5.png")
]
const GOODS_ATLAS=preload("res://assets/world/goods.png")
const WARES=preload("res://assets/world/wares.png")
const COUNTER_Y=[370.,420.,414.,394.,386.,371.]

func shadow_at(foot,r):
	draw_set_transform(foot,0.,Vector2(1.,.18))
	for k in 10: dot(0.,0.,r*(1.-k*.062),Color(.18,.047,.043,.078))
	draw_set_transform(Vector2.ZERO)

func merchant(idx,foot,h,happy,host=false,elapsed=10.):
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
		phase=clampf(1.-(cheer_until-tick)/THANKS_TIME,0.,1.)
	if elapsed<WALK_IN:
		clip="right"
		phase=elapsed/WALK_IN
	elif elapsed<WALK_IN+FACE_FRONT:
		clip="face_r"
		phase=1.-(elapsed-WALK_IN)/FACE_FRONT
	var seq=PlushActor.sequence(idx,clip)
	var frame=int((cycle-.63)*45.) if clip=="blink" else roundi((seq.size()-1)*(1.-absf(phase*2.-1.)))
	if clip=="right":
		var steps=roundi(TRAVEL*PlushActor.HEIGHT/(h*PlushActor.STRIDE))
		frame=roundi(phase*steps*seq.size())%seq.size()
	elif clip=="face_r": frame=roundi(phase*(seq.size()-1))
	var tex=seq[frame]
	var w=h*float(tex.get_width())/tex.get_height()
	draw_texture_rect(tex,Rect2(foot.x-w/2,foot.y-h*.938,w,h),false,Color("fff5e8"))

func product(i,j,center,diameter):
	var side=Vector2.ONE*diameter
	var uv=Rect2(418*j+4,418*i+3,410,410)
	draw_texture_rect_region(WARES if store().menu(i)>=3 else GOODS_ATLAS,Rect2(center-side*.5,side),uv)

# Use the opaque bottom of each item, not the transparent sprite bounds,
# to seat it on the porcelain. Top of the shop counter is our height datum.
const BASELINE=[[.376,.376,.410],[.454,.463,.461],[.402,.405,.402]]
# Keep the taller bouquet and atlas below the shorter swimmers’ mouths.
var tray_diameter=63.
var pickup=Vector2.ZERO
var on_tray=Vector2.ZERO

func plate(center,lift):
	var ground=Vector2(center.x,center.y+8.+lift*32.)
	draw_set_transform(ground,0.,Vector2(1.,.19))
	for j in 9:
		dot(0,0,52.+lift*7.-j*3.,Color(.20,.075,.014,.085-.047*lift))
	draw_set_transform(Vector2.ZERO)
	for k in [-1,1]:
		var inner=center+Vector2(k*37.,1.)
		var outer=center+Vector2(k*49.,-5.)
		draw_line(inner,outer,Color("9b542e"),6.,true)
		draw_line(inner-Vector2(0,1),outer-Vector2(0,1),GOLD,4.,true)
		draw_line(inner-Vector2(0,2),outer-Vector2(0,2),FACE,1.4,true)
	draw_set_transform(center,0.,Vector2(1.,.225))
	dot(0,18,38,Color("8e4427"))
	dot(0,11,42,Color("c78045"))
	dot(0,6,44,Color("ffe6ac"))
	dot(0,0,45,Color("dd923e"))
	dot(0,0,42,Color("ffefc5"))
	dot(0,0,36,Color("eabba0"))
	dot(0,1,34,Color("fff0cf"))
	draw_set_transform(Vector2.ZERO)
	shadow_at(center+Vector2(0,1),32.)

# Window bounds on each illustrated counter. Preserve the curtains,
# mullions and warm reflections. Use the actual branch's landscape.
const PANES=[
	[Vector4(.087,.035,.203,.347),Vector4(.80,.035,.918,.284)],
	[Vector4(.001,.005,.133,.43),Vector4(.876,.005,.999,.43)],
	[Vector4(.028,.052,.147,.368),Vector4(.855,.052,.973,.368)],
	[Vector4(.092,.04,.204,.305),Vector4(.805,.04,.909,.24)],
	[Vector4(.051,.116,.191,.391),Vector4(.834,.116,.937,.391)],
	[Vector4(.085,.055,.185,.35),Vector4.ZERO]]

func behind_counter(photo,menu,z):
	var light=Climate.light(g.day,g.hour,tick,z)
	var tone=Color.WHITE.lerp(Color("e8dcf3"),light.night*.62)
	if not material or g.economy:
		draw_texture_rect(photo,Rect2(0,0,1440,810),false,tone)
		return
	material.set_shader_parameter("panorama",g.ui.terrain_for(z))
	material.set_shader_parameter("left_pane",PANES[menu][0])
	material.set_shader_parameter("right_pane",PANES[menu][1])
	material.set_shader_parameter("outdoors",Vector4(light.sun,light.gold,light.rain,light.wind))
	var corners=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var points=PackedVector2Array()
	var coords=PackedVector2Array()
	for corner in corners:
		points.append(corner*Vector2(1440,810))
		coords.append(corner-Vector2(4,0))
	draw_colored_polygon(points,tone,coords,photo)

func scene(i,who,happy,serving):
	var top=COUNTER_Y[store().menu(i)]
	var photo=INTERIOR[store().menu(i)]
	var z=g.layout.plots[active_shop(i)][1]
	behind_counter(photo,store().menu(i),z)
	for j in 48:
		var x=fposmod(79.87*j+12*sin(tick+j),1440.)
		var y=500.-fposmod(tick*(7+j%14)+j*81.51,500.)
		dot(x,y,1.+sin(j+tick),Color(1.,.86,.49,.4))
	# Keep the merchant behind the counter by drawing its front edge again.
	var t=store()
	var waiting=happy and cheer_until-tick>THANKS_TIME
	var staff=t.team.worker[i]
	var lift=0.
	crafting=preparing(i,serving)
	if staff>=0:
		var tex
		if crafting:
			tex=Crew.craft(staff,t.menu(i),t.team.prep[i])
		elif serving or happy:
			var pose=Crew.counter_pose(staff,tick)
			tex=pose[0]
			lift=pose[1]
		else: tex=Crew.resting(staff,tick)
		var size=316. if FRIENDS.HOME[staff]==0 else 356.
		var y=top-(97. if FRIENDS.HOME[staff]==0 else (92. if FRIENDS.HOME[staff]==1 else 81.))
		paint_actor(tex,Vector2(716,y),size)
	elif serving or happy:
		merchant(i,Vector2(716,top+42),351.,happy,true)
	var v=top/810.
	draw_texture_rect_region(photo,Rect2(0,top,1440,810-top),
			Rect2(0,v*photo.get_height(),photo.get_width(),(1.-v)*photo.get_height()),Color.WHITE.lerp(Color("e8dcf3"),Climate.light(g.day,g.hour,tick,z).night*.62))
	tray_diameter=[60.,48.,51.][i] if staff>=0 and FRIENDS.HOME[staff]==1 else 63.
	if crafting:
		# A rounded lip masks the counter cut. The three prop sets already
		# cast their own shadows on the clerk in the Cycles render.
		var x=716+[0,-42,-35,-10,-10,0][t.menu(i)]
		var w=[192,96,139,86,100,105][t.menu(i)]
		rect(x-w*.5,top-2,w,7,3,Color("874228"),Color("edb570"),1.,3)
		if t.menu(i) in [3,4]:
			for j in 3:
				var u=fposmod(tick*.74+j*.333,1.)
				for k in 8:
					var mist=u+.014*k
					dot(x+sin(mist*8.+j)*5.+j*9-10,top-34.-mist*52.,1.6+mist,Color(1.,.95,.81,.22*sin(PI*u)))
		if t.menu(i)==0:
			for j in 16:
				var dust=fposmod(t.team.prep[i]*8.+j*.173,1.)
				var side=1. if j%2 else -1.
				dot(716+side*(28+(1.-dust)*52),top-49.*sin(PI*dust),1.+j%2,Color(1.,.9,.68,.57*sin(PI*dust)))
	var tray=Vector2(716,top+8.)+Vector2(-11,-32)*lift
	if crafting: tray=Vector2(531,top+10.)

	var item=t.preference(i)
	on_tray=tray-Vector2(0,BASELINE[i][item]*tray_diameter)
	if staff>=0 and (serving or happy):
		plate(tray,lift)
		if waiting: pickup=tray-Vector2(0,BASELINE[i][order_item]*tray_diameter)
		if not happy: product(i,item,on_tray,tray_diameter)
	var on_display=clampi(store().level[i],1,3)
	for j in on_display:
		var loc=Vector2(([893,820,437] if crafting else [886,803,574])[j],top+21)
		shadow_at(loc,49.)
		product(i,(j+1)%3,loc-Vector2(0,35),86.)
	shop_extras(t,i)
	# Customers already waiting when entering a shop stay at the counter.
	# A new local customer approaches on foot, by flight or by swimming.
	var guest=who if serving or happy else -1
	walk_in(t,i,guest)
	if last_store!=active_shop(i) or tick-last_counter_frame>.2: arrival_time=-5.
	elif guest!=last_shopper: arrival_time=tick
	last_store=active_shop(i)
	last_shopper=guest
	last_counter_frame=tick
	if serving or happy:
		var elapsed=tick-arrival_time
		var approach=clampf(elapsed/WALK_IN,0.,1.)
		var foot=Vector2(COUNTER_X-TRAVEL*(1.-approach),738)
		shadow_at(foot,98.)
		if who>=3:
			var actor=who-3
			var size=306. if FRIENDS.HOME[actor]==0 else 339.
			var y=foot.y-size*(Crew.FEET[actor]-.5)
			if FRIENDS.HOME[actor]!=0: y+=sin(tick*3.)*5.-46.
			var tex
			if happy and not waiting:
				tex=Crew.perform(actor,1.-(cheer_until-tick)/THANKS_TIME,true)
			else:
				var rest=maxf(0.,elapsed-WALK_IN-FACE_FRONT)
				tex=Crew.breathe(actor,rest*Crew.TEMPO[actor])
			var shift=0.
			if approach<1.:
				tex=Crew.frame(actor,"move",Crew.step_index(actor,approach,TRAVEL,size,WALK_IN))
				shift=Crew.PIVOT_X[actor]
			elif elapsed<WALK_IN+FACE_FRONT:
				var index=roundi(4.*(WALK_IN+FACE_FRONT-elapsed)/FACE_FRONT)
				tex=Crew.frame(actor,"turn",index)
				shift=Crew.turn_shift(actor,index)
			paint_actor(tex,Vector2(foot.x-shift*size,y),size)
		else: merchant(who,foot,346.,happy and not waiting,false,elapsed)
		if happy:
			var f=maxf(0.,1.-(cheer_until-tick)/THANKS_TIME)
			var progress=smoothstep(0.,.68,f)
			var receive=Vector2(55,-91)
			if who>=3 and FRIENDS.HOME[who-3]==1: receive=Vector2(49,-115)
			elif who>=3 and FRIENDS.HOME[who-3]==2: receive=Vector2(48,-137)
			var delivery=pickup.lerp(foot+receive,progress)
			delivery.y-=32.*sin(PI*progress)
			product(i,order_item,delivery,lerpf(tray_diameter,88.,progress))
			for j in (0 if waiting else 5):
				var dx=cos(j*2.1)*145.
				word(422+dx,454-f*107-absf(dx)*.3,54,"♥" if j%2 else "✦",22,Color(1.,.87,.54,1.-f))
		elif approach>.72:
			if staff>=0: counter_talk(i,staff,who,elapsed)
			var pos=Vector2(326,376 if who>=3 else (365 if who==0 else 398))
			rect(pos.x-193,pos.y,386,64,28,FACE,GOLD,2,8)
			draw_colored_polygon(PackedVector2Array([pos+Vector2(55,62),pos+Vector2(79,83),pos+Vector2(83,62)]),FACE)
			word(pos.x-190,pos.y+32,380,REQUEST[t.menu(i)][store().preference(i)],21)
	elif staff<0:
		for j in 3:
			var loc=Vector2(532+j*67,top+22)
			shadow_at(loc,44.)
			product(i,j,loc-Vector2(0,34),83.)

func dialog():
	if panel!="店内":
		super.dialog()
		return
	var i=district
	var t=store()
	var n=t.batch[i]
	var serving=n>0 and t.remaining[i]>0.
	var happy=cheer_until>tick
	var who=customer_id if happy else shopper(i)
	scene(i,who,happy,serving)
	if watch_id>=0: return
	button("街区",26,24,129,47,"总店经营",FACE,INK,18)
	button("mapBack",166,24,127,47,"世界地图",FACE,INK,18)
	var who_works=t.team.worker[i]
	var title="招聘店员" if who_works<0 else FRIENDS.NAMES[who_works]+"  ·  "+shift_clock(i)
	if t.level[i]: button("staff",306,24,206,47,title,TEAL,WHITE,18)
	button("books",525,24,127,47,"本店报表",FACE,INK,18)
	button("outlets",665,24,127,47,"全部门店",FACE,INK,18)
	button("wallets",805,24,140,47,"精灵钱包",FACE,INK,18)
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
	var shop_index=active_shop(i)
	var location=g.layout.REGIONS[g.layout.plots[shop_index][1]]
	location+=("  ·  %d号店"%t.branch_id if t.branch_id else "  ·  总店")
	word(x,142,width,location+"   ·   "+str(t.level[i])+" 级",18,TINT[i])
	word(x,185,width,Town.SHOPS[t.menu(i)],32)
	var summary="%s库存 %d   ·   已售 %d 份"%[Town.GOODS[t.menu(i)],t.stock[i],t.sold[i]]
	if crafting: summary=FRIENDS.NAMES[who_works]+"在"+Crew.TASKS[t.menu(i)]+"   ·   库存 %d 份"%t.stock[i]
	if not t.level[i]:
		word(x,232,width,"店面筹备中",19,BROWN)
		product(i,1,Vector2(1205,350),164)
		if t.menu(i)>=3 or i<g.tenants:
			word(x,481,width,"开店后可独立招聘、进货和收款",18,BROWN)
			button("upgrade",x+12,548,336,62,"开店    %d 金币"%t.price(i),TINT[i],WHITE,22)
		else:
			word(x,481,width,"邀请"+g.Spirit.NAMES[i]+"入住后可以开店",19,BROWN)
			button("招租",x+12,548,336,62,"查看入住申请",TEAL,WHITE,20)
		button("close2",x+30,638,300,49,"回雪松公寓",Color("f2dab4"),INK,19)
		return
	word(x,232,width,summary,18,BROWN)
	var space=Town.CAP-t.stock[i]
	var price=t.material(i)
	if space:
		button("buyOne",x+12,631,160,44,"进货 1 份  −%d"%price,PALE[i],INK,17)
		var count=mini(4,space)
		if count>1: button("buyFour",x+184,631,164,44,"进货 %d 份  −%d"%[count,price*count],TINT[i],WHITE,17)
		else: word(x+181,654,168,"仅剩 1 个空位",16,BROWN)
	else: word(x,654,width,"货架已满   ·   12 / 12",18,TEAL)
	if not n and t.level[i]<Town.MAX_LEVEL:
		button("upgrade",x+12,684,336,36,"扩至 %d 级   ·   %d 金币"%[t.level[i]+1,t.price(i)],Color("f2dab4"),INK,17)
	elif not n: word(x,702,width,"店铺已满级   ·   每批最多 4 份",16,BROWN)
	if serving:
		var remain=ceili(t.remaining[i]*60)
		rect(x+14,261,332,9,5,Color("eed9b6"))
		rect(x+14,261,maxf(6.,332*t.remaining[i]/(.75+.25*n)),9,5,TINT[i])
		word(x,295,width,"第 %d / %d 单   ·   还剩 %d 分钟"%[t.served[i]+1,n,remain],17,TINT[i])
		word(x,343,width,TOPICS[t.menu(i)],22)
		if happy: word(x,495,width,"下一位客人马上就到",20,TEAL)
		else:
			for j in 3:
				var id="serve"+str(j)
				var y=377+87*j
				var active=target(id,x+12,y,336,76)
				rect(x+12,y+3,336,76,18,TINT[i])
				rect(x+12,y,336,76,18,PALE[i] if active else Color("fffdfa"),TINT[i] if active else GOLD,1.5)
				product(i,j,Vector2(x+68,y+37),72 if active else 66)
				word(x+106,y+37,172,OPTIONS[t.menu(i)][j],21)
				word(x+280,y+34,45,"›",28,TINT[i])
		word(x,702,width,"搭配小费 +%d   ·   本批待扣材料费 %d"%[12+t.level[i]*4,t.supplies[i]],16,BROWN)
	else:
		product(i,1,Vector2(1205,341),151)
		if n>0:
			word(x,454,width,"这一批卖完啦",26)
			word(x,507,width,"货款 %d   小费 %d   材料 −%d"%[t.goods_value(i),t.tips[i],t.supplies[i]],18,BROWN)
			button("take",x+12,548,336,62,"收款   +%d 金币"%t.proceeds(i),TINT[i],WHITE,22)
		elif who_works<0:
			word(x,454,width,"等待店员上班",24)
			word(x,506,width,"雇一位精灵来备货和招待客人",18,BROWN)
			button("staffNow",x+12,548,336,62,"招聘店员",TEAL,WHITE,21)
		else:
			var q=t.quantity(i)
			var status="准备下一批吧" if q else "本班即将结束"
			if crafting: status="下一份%s   ·   还需 %d 分钟"%[Town.GOODS[t.menu(i)],ceili(60*t.team.prep[i])]
			if q and t.team.auto_sell[i]: status="即将下班，余货留给下一班"
			word(x,454,width,status,23)
			var label="等待备货" if t.branch_id else task_text(i,Town.JOBS[i])
			if q: label="上架 %d 份   ·   净收 %d 金币"%[q,t.sales(i,q)-t.materials(i,q)]
			elif t.cooldown[i]>0.: label="备货还需 %d 分钟"%ceili(60*t.cooldown[i])
			word(x,507,width,"库存 %d / 12   ·   已付材料费 %d 份"%[t.stock[i],t.prepaid[i]],18,BROWN)
			button("sell",x+12,548,336,62,label,TINT[i],WHITE,20)

func walk_in(_store,_slot,_front):
	pass

func shop_extras(_store,_slot):
	pass
