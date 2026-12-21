extends "res://game/lease_ui.gd"

const Town=preload("res://game/town.gd")
const TINT=[Color("cc514f"),Color("408676"),Color("635796")]
const PALE=[Color("fbd4bd"),Color("c3e1cc"),Color("dcd5f4")]
var district=0
var mail=0
var shop_plot=-1
var new_outlet

func active_shop(i):
	if shop_plot>=4 and shop_plot<g.layout.plots.size() and g.layout.plots[shop_plot][0] in [i+1,i+27]:
		return shop_plot
	return i+1

func store():
	var plot=g.layout.plots[active_shop(district)]
	var t=g.town.outlet(plot)
	if t: return t
	if not new_outlet or new_outlet.branch_id!=plot[3]: new_outlet=g.town.prepare_branch(plot)
	return new_outlet

func bar():
	super.bar()
	for j in 2:
		var id=["信箱","街区"][j]
		var x=389 if j==0 else 949
		var y=704 if target(id,x,701,103,102) else 710
		rect(x,y+4,103,81,22,BROWN)
		rect(x,y,103,81,22,FACE,GOLD,3,5)
		word(x,y+61,103,id,20)
		if j==0:
			rect(x+31,y+15,41,28,6,Color("ffd490"),INK,2)
			for side in [-1,1]: line(x+51+side*18,y+17,x+51,y+31,INK,2)
			dot(x+51,y+30,6,CORAL)
		else:
			rect(x+34,y+22,35,22,3,Color("f5c98c"),INK,2)
			rect(x+46,y+30,11,14,2,TEAL,INK,2)
			for i in 5: rect(x+29+i*9,y+13,10,13,4,CORAL if i%2==0 else WHITE,INK,1)
		var pending=(g.town.has_mail(g.day,g.tenants) or g.journey.unread()>0 or g.social.pending(g.day)>0) if j==0 else false
		if j==1:
			for local in g.town.branches.values():
				if local.batch[local.trade]>0 and local.remaining[local.trade]<=0.: pending=true
			for i in 3:
				if g.town.batch[i]>0 and g.town.remaining[i]<=0.: pending=true
		if pending:
			dot(x+92,y+8,10,WHITE)
			dot(x+92,y+8,8,CORAL)

func panel_bounds():
	if panel in ["信箱","街区","账本","摆件"]: return Rect2(275,139,890,538)
	return super.panel_bounds()

func dialog():
	if panel not in ["信箱","街区","账本","摆件"]:
		super.dialog()
		if panel=="装修":
			button("摆件",515,508,158,44,"布置谢礼",Color("f7cc86"),INK,18)
			button("furnish",683,508,242,44,"自由布置家具",TEAL,WHITE,19)
		return
	rect(275,139,890,538,30,FACE,GOLD,3,16)
	for i in 3:
		var id=["信箱","街区","账本"][i]
		button(id,303+i*116,163,104,43,id,TEAL if panel==id else Color("f3debe"),WHITE if panel==id else INK,19)
	if panel=="街区":
		button("outlets",646,164,96,40,"门店",HONEY,INK,18)
		button("speed",750,164,60,40,["暂停","1×","3×","8×"][g.speed],TEAL,WHITE,17)
		word(809,184,96,"%02d:%02d"%[int(g.hour),int(g.hour*60)%60],18)
	icon("coin",943,185)
	word(959,184,108,str(g.coins),22)
	button("close",1097,162,44,41,"×",Color("f4daba"),INK,25)
	line(306,228,1132,228,GOLD,1.5)
	match panel:
		"信箱": letter()
		"街区": market()
		"账本": accounts()
		"摆件": furnishings()

func letter():
	var t=g.town
	var i=mail
	for j in g.tenants:
		var name=g.Spirit.NAMES[j]
		var flag="已收下" if t.claimed_day[j]==g.day else ("有谢礼" if t.ready[j] else "新心愿")
		button("letter"+str(j),307,255+j*84,222,67,name+"    "+flag,PALE[j] if i!=j else TINT[j],INK if i!=j else WHITE,19)
	word(301,580,237,"每天零点收到新信",17,BROWN)
	word(301,610,237,"未领的谢礼会保留",17,BROWN)
	rect(551,251,582,392,21,Color("fffaf0"),Color("efd6b2"),2)
	draw_texture_rect(PORTRAITS[i],Rect2(955,264,154,154),false)
	word(585,300,330,"来自"+g.Spirit.NAMES[i]+"的信",27,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(585,345,336,Climate.Village.date(g.day)+"    ·    亲密度 %d"%t.bond[i],19,TINT[i],HORIZONTAL_ALIGNMENT_LEFT)
	var claimed=t.claimed_day[i]==g.day
	var msg="房东，"+Town.LETTERS[t.wish(i)]
	if claimed: msg=Town.NOTES[i] if t.bond[i]==1 else "今天也好开心呀，房东。明天见！"
	elif t.ready[i]: msg="谢谢房东！快拆开我的小礼物吧。"
	word(585,428,525,msg,22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var detail="谢礼  %d 金币    ·    亲密度 +1"%t.reward(i)
	if t.bond[i]==0: detail+="    ·    "+Town.GIFTS[i]
	if claimed: detail="已收到谢礼，可在「装修」里布置摆件"
	word(585,489,520,detail,18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	var label=task_text(i,t.wish(i))
	button("letterAction",584,552,514,57,"布置谢礼" if claimed else ("收下谢礼" if t.ready[i] else label),TINT[i],WHITE)

func task_text(i,action):
	var name=g.Spirit.NAMES[i]
	return ["","喂"+name+"吃草莓","哄"+name+"睡觉","陪"+name+"读故事","陪"+name+"浇花","陪"+name+"看雪"][action]

func accounts():
	var t=g.town
	word(310,277,390,"雪松公寓   ·   每日 06:00 收租",23,TEAL)
	word(320,341,365,"日租金    %d 金币"%g.income(),28)
	for i in 3:
		var y=407+i*52
		word(326,y,150,Town.SHOPS[i],19,BROWN)
		var units=t.sold[i]
		var shops=int(t.level[i]>0)
		for local in t.branches.values():
			if local.category==i:
				units+=local.sold[i]
				shops+=1
		word(486,y,184,"%d 店 · 售出 %d 份"%[shops,units] if shops else "未开店",18)
	button("contracts",312,571,174,51,"查看租约",Color("f1d8b3"),INK,18)
	button("books",499,571,188,51,"经营报表",TEAL,WHITE,18)
	rect(714,257,410,378,22,Color("fae7c9"))
	word(714,295,410,"最近的收支",23)
	for i in t.ledger.size(): word(719,348+i*47,400,t.ledger[i],16)
	if t.ledger.is_empty(): word(720,433,398,"收到第一笔租金后再来看看吧",18,BROWN)

func furnishings():
	var t=g.town
	var i=selected
	word(307,274,824,"布置 %d 楼    ·    每位精灵的第一封回信会送来一件摆件"%(i+1),22)
	for k in 3:
		var x=313+k*277
		rect(x,312,258,178,19,PALE[k])
		draw_texture_rect(PORTRAITS[k],Rect2(x+79,315,99,99),false)
		var label=Town.GIFTS[k] if t.bond[k]>0 else "未解锁"
		button("gift"+str(k),x+23,418,212,48,label+("  ✓" if t.decor[i]==k else ""),TINT[k],WHITE,19)
	for j in 3:
		var active=t.position[i]==j
		button("slot"+str(j),314+j*154,536,142,54,["床边","书架旁","门边"][j],TEAL if active else Color("f2d7b8"),WHITE if active else INK,19)
	button("putAway",790,536,142,54,"收起",Color("f2d7b8"))
	button("close2",947,536,172,54,"完成",TEAL,WHITE)
	word(310,622,820,"选中摆件后可换位置，放到新房间会自动从原房间取下。",17,BROWN)

const Front=preload("res://game/frontage.gd")

func snowfall(x,y,w,h,count):
	Climate.particles(self,x,y,w,h,count)

func shop_art(i,x,y):
	rect(x-4,y-4,390,327,7,Color("b6794c"),GOLD,2,4)
	var plot=g.layout.plots[i+1]
	var backdrop=g.ui.terrain_for(plot[1])
	var area=Rect2(x,y,382,319)
	var src=Rect2(backdrop.get_size()*.27,backdrop.get_size()*Vector2(.44,.65))
	draw_texture_rect_region(backdrop,area,src)
	var box=Rect2(x+65,y+2,252,266)
	g.ui.draw_icon(plot[0],box)
	g.ui.storefront(box,plot)
	if plot[1]==0: snowfall(x,y,382,319,37)
	button("locate",x+12,y+12,184,39,g.layout.REGIONS[g.layout.plots[i+1][1]]+" · 搬迁",FACE,INK,17)
	if g.town.level[i]:
		button("visit",x+13,y+256,164,46,"进店接单",FACE,INK,18)
		button("staff",x+188,y+256,181,46,"招聘店员" if g.town.team.worker[i]<0 else "店员与排班",TEAL,WHITE,18)

func market():
	var t=g.town
	var i=district
	for j in 3:
		var on=j==i
		button("area"+str(j),309+277*j,249,264,49,Town.SHOPS[j],TINT[j] if on else PALE[j],WHITE if on else INK)
	shop_art(i,310,321)
	var level=t.level[i]
	var name=g.Spirit.NAMES[i]
	word(711,345,412,t.title(i)+("    "+str(level)+" 级" if level else ""),24)
	word(710,397,416,name+" · "+["吃草莓","浇花","看雪"][i]+"可获得"+Town.GOODS[i],19,BROWN)
	if i>=g.tenants:
		word(710,473,416,"邀请"+name+"入住，解锁这家店",20)
		button("招租",730,552,382,57,"查看入住申请",TEAL,WHITE)
		return
	word(710,443,416,"库存   %d / %d    ·    累计售出 %d 份"%[t.stock[i],Town.CAP,t.sold[i]],19)
	if not level:
		word(712,491,412,"每批最多 2 份    ·    售价 %d 起"%Town.PRICES[i],18,BROWN)
		button("upgrade",731,552,383,57,"开店   %d 金币"%t.price(i),TINT[i],WHITE)
		return
	var n=t.batch[i]
	if t.team.worker[i]<0 and not n:
		word(712,493,412,"店面已就绪，先请一位精灵值班吧",19)
		button("staffNow",730,543,385,56,"招聘店员",TEAL,WHITE,20)
		button("books",731,612,182,40,"经营报表",Color("f3debe"),INK,17)
		if level<Town.MAX_LEVEL: button("upgrade",924,612,190,40,"扩店   %d 金币"%t.price(i),PALE[i],INK,17)
		return
	if n>0:
		if t.remaining[i]>0.:
			word(712,499,412,"售卖中   ·   还需 %d 分钟（游戏内）"%ceili(t.remaining[i]*60.),19)
			rect(743,542,356,14,7,Color("eed9b6"))
			rect(743,542,maxf(5.,356*(1.-t.remaining[i]/(.75+.25*n))),14,7,TINT[i])
			word(712,595,412,"店员会自动上架和收款" if t.team.auto_sell[i] else "售完请回来收款",17,BROWN)
		else:
			word(712,495,412,"已售出 %d 份%s"%[n,Town.GOODS[i]],20)
			button("take",731,553,383,56,"收款   +%d 金币"%t.proceeds(i),TINT[i],WHITE)
		return
	var count=t.quantity(i)
	var wait=t.cooldown[i]
	var text="上架 %d 份    ·    净收 %d 金币"%[count,t.sales(i,count)-t.materials(i,count)]
	if count==0: text=task_text(i,Town.JOBS[i]) if wait<=0 else "备货冷却   ·   %d 分钟"%ceili(wait*60)
	button("sell",730,480,384,54,text,TINT[i],WHITE,19)
	if level<Town.MAX_LEVEL:
		button("upgrade",730,552,384,50,"扩店    %d 金币"%t.price(i),PALE[i],INK,19)
		word(710,625,416,"升级后每批多 1 份，每份多赚 18 金币",16,BROWN)
	else: word(710,580,416,"店铺已满级   ·   每批最多 4 份",19,TEAL)

func send_to(i,a):
	panel=""
	g.watch(i)
	g.interact(i,a)

func update_room(i):
	g.rooms[i].decorate(g.town.decor[i],g.town.position[i])

func act(id):
	if g.building: return
	var t=store() if id in ["upgrade","sell","take"] else g.town
	var i=district
	match id:
		"街区","账本","摆件":
			panel=id
			return
		"信箱":
			mail=0
			for k in g.tenants:
				if t.claimed_day[k]!=g.day: mail=k
				if t.ready[k]: break
			panel=id
			return
		"letterAction":
			if t.claimed_day[mail]==g.day:
				selected=mail
				panel="摆件"
				return
			if not t.ready[mail]:
				send_to(mail,t.wish(mail))
				return
			var pay=t.claim(mail,g.day)
			g.coins+=pay
			update_room(mail)
			notify("谢礼 +%d 金币   ·   亲密度 +1"%pay)
		"upgrade":
			var cost=t.upgrade(i,g.coins,g.tenants,g.day)
			if not cost:
				if g.coins<t.price(i): notify("还差 %d 金币，可以先完成精灵心愿"%(t.price(i)-g.coins))
				return
			g.coins-=cost
			if t.branch_id and t.level[i]==1:
				g.town.register(t)
				g.layout.undo_stack.clear()
				g.layout.redo_stack.clear()
			t.log_entry(g.day,t.title(i)+"    −%d"%cost)
			notify("店面准备好了，招一位精灵来值班吧" if t.level[i]==1 else "扩店完成，售价和容量都提高啦")
		"sell":
			if (t.menu(i)<3 and i>=g.tenants) or not t.level[i] or t.batch[i]: return
			if t.stock[i]==0:
				if t.branch_id: notify("可以立即进货，也可以等待店员备货")
				elif t.cooldown[i]<=0: send_to(i,Town.JOBS[i])
				else: notify("等精灵稍微休息一会儿吧")
				return
			if not t.start(i): return
			if not g.speed: g.speed=1
			notify(Town.GOODS[t.menu(i)]+"已经摆上柜台")
		"take":
			var pay=t.collect(i,g.day)
			if not pay: return
			g.coins+=pay
			notify("收到街区营业款 +%d 金币"%pay)
		"putAway":
			t.decor[selected]=-1
			update_room(selected)
		_:
			var k=int(id.right(1))
			if id.begins_with("letter"):
				mail=k
				return
			if id.begins_with("area"):
				district=k
				return
			if id.begins_with("slot"):
				t.position[selected]=k
				update_room(selected)
			elif id.begins_with("gift"):
				if not t.bond[k]:
					notify("完成"+g.Spirit.NAMES[k]+"的第一封心愿信后解锁")
					return
				var old=t.decor.find(k)
				if old>=0 and old!=selected:
					t.decor[old]=-1
					update_room(old)
				t.decor[selected]=k
				update_room(selected)
			else:
				super.act(id)
				return
	g.chimes.ding([659,880])
	g.save()
