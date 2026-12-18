extends "res://tests/land.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_village_life.cfg"
	g.hour=9.
	g.coins=5100
	var m=g.layout
	var t=g.town
	var v=t.money.village
	var bank=t.money
	m.expand()
	check(m.put(27,Vector2(1810,1200)),"new cafe")
	var cafe=t.prepare_branch(m.plots[-1])
	check(cafe.counter_units(0)==0 and cafe.sales(0,1)>=0 and v.sites.is_empty(),"preview never creates phantom outlet")
	t.register(cafe)
	g.coins-=cafe.upgrade(0,g.coins,1)
	var s=v.site(cafe,0)
	check(m.put(0,Vector2(2210,1200)),"new lodge")
	g.coins-=cafe.restock(0,8,g.coins,1)
	g.coins-=cafe.hire(0,2,8,g.coins,1,false)
	await RenderingServer.frame_post_draw
	await button("village")
	check(ui.panel==ui.VILLAGE and ui.store()==cafe,"home entry")
	var initial=v.traffic(g,cafe,0,m.plots[-2])[0]
	await button("price2")
	check(cafe.sales(0,1)==31 and v.traffic(g,cafe,0,m.plots[-2])[0]<initial,"elastic demand")
	await capture("management")
	await button("toDecor")
	await button("prop1")
	await tap(Vector2(136,620))
	await button("prop3")
	await tap(Vector2(830,618))
	await button("prop5")
	await tap(Vector2(326,215))
	check(ui.decor_draft.size()==3 and not s.decor,"uncommitted design")
	await drag(Vector2(136,620),Vector2(171,644))
	check(ui.decor_draft[0][1]==171,"drag")
	await button("undoObject")
	check(ui.decor_draft[0][1]==136,"undo")
	await capture("studio")
	await button("applyDecor")
	check(s.decor.size()==3 and ui.panel=="店内","private shop design")
	await capture("placed")
	await button("village")
	await button("vt1")
	await button("signJob")
	await button("changeShift")
	check(s.shift==1 and s.contract==2 and not v.sign(cafe,0,2),"one contract")
	await capture("contract")
	await button("vt2")
	await button("field0")
	await button("seed1")
	await button("field1")
	await button("seed2")
	await button("field2")
	check(not v.harvest(g,0),"no early harvest")
	await capture("farm")
	await button("vt3")
	var coins=g.coins
	await button("invitePair")
	check(v.meet and cafe.stock[0]==6 and cafe.prepaid[0]==6 and coins==g.coins,"hosted meal")
	if not v.meet:
		g.get_tree().quit(1)
		return
	var a=v.meet.ids[0]
	var b=v.meet.ids[1]
	check(g.commute.trips.has(a) and g.commute.trips.has(b),"both travel")
	await button("seeTea")
	check(ui.tracker==a,"follow invitation")
	g.advance_clock(1.01)
	ui.social_step(.1)
	check(ui.panel=="同桌","follow enters lounge")
	check(v.meet.sat and g.ties.level(a,b)==1 and not cafe.hire(0,b,4,500,1),"one friendship")
	await capture("follow_tea")
	await button("returnTea")
	await capture("invite")
	await button("seeTea")
	ui.lounge_start=ui.tick-4.9
	await capture("window")
	await button("returnTea")
	g.advance_clock(1.)
	check(not v.meet and g.commute.trips.has(a),"walk home")
	await button("vt4")
	await button("arriveStar")
	check(v.guest and not v.guest.paid and v.lodge(g,"other")!="","single tourist")
	cafe.team.auto_sell[0]=true
	g.advance_clock(1.)
	check(v.guest.paid and v.guest.fare==31 and s.tourist==1,"traveller pays")
	await capture("visitor")
	await button("toStore")
	g.advance_clock(.24)
	check(ui.pickup_x(cafe,0)<710.,"guest avoids floor lamp")
	await capture("passer")
	await button("village")
	await button("vt4")
	await button("visitGuest")
	check(ui.panel=="屋内" and ui.tourist_origin==v.guest.origin and ui.room_guest==v.guest.who,"visit a guest in the lodge")
	await capture("lodge21")
	await button("mapBack")
	await button("home")
	await capture("back21")
	await button("village")
	g.advance_clock(6.76)
	await button("vt2")
	for j in 3: await button("field"+str(j))
	check(v.pantry==[4,6,5],"harvest all")
	var before=cafe.prepaid[0]
	var amount=mini(5,12-cafe.stock[0])
	await button("supply")
	check(cafe.prepaid[0]==before+amount and v.pantry[2]==5-amount,"no doubled delivery")
	check(g.save()==OK,"save")
	var file=ConfigFile.new()
	check(file.load(g.save_path)==OK,"reload")
	var loaded=t.get_script().new()
	loaded.restore(file)
	var saved=loaded.money.village
	check(saved.sites==v.sites and saved.pantry==v.pantry and saved.guest==v.guest,"preserve private records")
	g.advance_clock(18.1)
	check(g.day==2 and g.commute.trips.has(2) and not v.guest,"evening departure")
	g.advance_clock(1.)
	check(cafe.team.worker[0]==2,"contracted evening shift")
	await button("vt1")
	await button("restDay")
	g.advance_clock(24.)
	check(s.rest==3 and cafe.team.worker[0]==-1,"day off")
	var mood=v.morale[2]
	g.advance_clock(10.)
	check(v.morale[2]>mood,"rest restores morale")
	v.morale[2]=26
	g.advance_clock(22.)
	check(s.contract==-1 and not cafe.daily[0],"resignation")
	g.day=8
	g.hour=11.
	g.frame(.1)
	await button("leaveVillage")
	ui.panel=""
	await capture("blossom")
	await button("world")
	await capture("park")
	g.day=15
	await capture("green")
	g.day=22
	await capture("maple")
	ui.panel=""
	g.day=23
	g.hour=10.
	for j in [0,1]: bank.earned[j]=100
	g.coins-=cafe.hire(0,2,4,g.coins,g.day)
	if cafe.stock[0]<5: g.coins-=cafe.restock(0,5,g.coins,g.day)
	var spent=bank.spent.duplicate()
	g.advance_clock(1.)
	check(v.meet and bank.spent[0]==spent[0]+31 and bank.spent[1]==spent[1]+31,"automatic split bill")
	g.advance_clock(1.)
	check(v.gift(g) and not v.gift(g) and v.pantry[0]==3,"one gift")
	g.advance_clock(1.)
	g.commute.advance(g,1.)
	g.day+=1
	bank.earned[0]=bank.spent[0]+bank.rent_paid[0]+100
	bank.earned[1]=bank.spent[1]+bank.rent_paid[1]
	g.ties.remember(0,1,g.day,3)
	if cafe.stock[0]<2: cafe.restock(0,2,5000,g.day)
	var original=bank.balance(0)
	check(v.invite(g,cafe,0,0,true)=="" and v.meet.treat and bank.balance(0)==original-62 and bank.balance(1)==0,"a friend can treat without overdraft")
	print("VILLAGE LIFE TEST failures=",issues)
	g.get_tree().quit(int(issues>0))
