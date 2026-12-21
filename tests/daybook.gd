extends "res://tests/community.gd"

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_daybook.cfg"
	g.hour=9.
	await snap("start")
	check(ui.compact and ui.buttons.has("dayGo") and ui.buttons.size()<=9,"quiet first morning")
	await press("desk")
	await snap("desk")
	await press("shelf34")
	check(ui.panel=="房东手册" and ui.buttons.has("quality"),"original options")
	await press("close")
	await press("desk")
	await press("shelf11")
	check(ui.panel=="经营报表" and not ui.local_book,"all shops")
	ui.panel=""
	await press("dayGo")
	check(ui.panel==ui.PLAN,"visitor leads to rental plan")
	await press("close")
	await press("dayNext")
	await press("dayGo")
	ui.visit_start-=2.
	await snap("visit")
	var d=g.daybook
	g.daily.company[15]=40
	var cash=g.coins
	await press("dayRead" if ui.buttons.has("dayRead") else "dayAccept")
	check(d.memory==d.READ and g.daily.company[15]==65 and g.coins==cash,"read together")
	check(not d.respond(g,ui.visit_offer,d.TEA) and d.invite(g).is_empty(),"one visit per day")
	await press("deskClose")
	await check_saved()
	await check_evening()
	await check_shop()
	await check_wishes()
	await check_story()
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("DAYBOOK TEST failures=",issues)
	g.get_tree().quit(issues)

func check_saved():
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"saved visit")
	var decoded=Save.decode(JSON.parse_string(JSON.stringify(Save.encode(cfg))))
	var copy=ui.Moments.new()
	copy.restore(g,decoded)
	check(copy.date==g.day and copy.memory==g.daybook.memory and copy.friend==g.daybook.friend,"cloud round trip")
	check(not copy.respond(g,ui.visit_offer,copy.READ),"no replay on reload")
	g.daybook=copy
	decoded.erase_section("daybook")
	var legacy=ui.Moments.new()
	legacy.restore(g,decoded)
	check(not legacy.date and not legacy.has_letter(g),"legacy defaults")
	decoded.set_value("daybook","moment",[g.day,99,100])
	legacy.restore(g,decoded)
	check(not legacy.date,"invalid memory ignored")
	await g.get_tree().process_frame

func check_evening():
	g.hour=19.
	g.community.hourly(g)
	await snap("market")
	check(ui.day_cards[0][4]=="joinFair","real evening invitation")
	await press("dayGo")
	check(ui.panel==ui.STREET and ui.street_tab==4,"join neighbors in market")
	await press("streetBack")
	g.hour=23.1
	g.community.settle(g)
	await snap("night")
	check(ui.day_cards[0][4]=="evening","night first")
	await press("dayGo")
	await snap("books")
	await press("deskClose")
	check(not g.skipping(),"cancel sleep")
	await press("evening")
	await press("nightSkip")
	for n in 600:
		if not g.skipping(): break
		g.advance_to_rent()
	await snap("waking")
	check(g.day==2 and is_equal_approx(g.hour,6.) and ui.receipt.size()==2,"normal dawn")
	var balance=g.coins
	await press("dayGo")
	await snap("letter")
	check(ui.day_cards[0][4]=="keepNote","personal note after dawn")
	await press("dayGo")
	check(not g.daybook.has_letter(g) and g.coins==balance,"read once without extra rent")

func check_shop():
	g.hour=11.
	var m=g.layout
	var bank=g.town.money
	var d=g.daybook
	m.expand()
	check(m.put(27,Vector2(1810,600)),"place branch")
	var branch=g.town.prepare_branch(m.plots.back())
	g.town.register(branch)
	g.coins-=branch.upgrade(0,g.coins,g.tenants,g.day)
	var who=0
	bank.earned[who]=500
	# A local tired customer wants coffee, while away, broke or off duty
	# customers must never be moved or billed.
	g.household.state(who).energy=28
	var order=d.invite(g)
	if not order.has("shop"):
		check(false,"no local coffee order "+str(order))
		return
	check(order.who==who and order.shop==branch.branch_id and order.item==3,"coffee from the right branch")
	g.visiting=true
	check(not d.respond(g,order,3),"visit is read only")
	g.visiting=false
	var funds=bank.earned[who]
	bank.earned[who]=order.price
	check(not d.respond(g,order,3) and not branch.stock[0],"protect rent reserve")
	bank.earned[who]=funds
	g.commute.trips[who]=[]
	check(not d.respond(g,order,3),"in transit")
	g.commute.trips.erase(who)
	var before=g.coins
	var wallet=bank.balance(who)
	var unpaid=order.duplicate()
	unpaid.price+=1
	check(not d.respond(g,unpaid,3),"reject changed quote")
	ui.day_refresh=0.
	await snap("request")
	check(ui.day_cards[0][4]=="visitCard","lead with morning request")
	await press("dayGo")
	ui.visit_start-=2.
	await snap("coffee")
	await press("dayAccept")
	ui.visit_start-=1.
	await snap("sold")
	check(g.coins==before+order.price-order.cost and wallet-bank.balance(who)==order.price,"reconcile wallet")
	check(branch.stock[0]==0 and not branch.prepaid[0] and branch.local_units[0]==1 and not g.town.local_units[0],"only that branch")
	var row=branch.team.report(0,g.day)
	check(row[0]==order.price and row[2]==order.cost and row[5]==1,"supply and sale once")
	check(not d.respond(g,order,3) and bank.last_day[who]==g.day,"replay blocked")
	await check_saved()
	await press("deskClose")
	await press("evening")
	await snap("net")

func find_card(command):
	ui.day_refresh=0.
	await snap("find_"+command)
	for j in ui.day_cards.size():
		if ui.day_cards[ui.day_index][4]==command:
			await press("dayGo")
			return true
		await press("dayNext")
	check(false,"missing agenda step "+command+" in "+str(ui.day_cards))
	return false

func check_wishes():
	await press("deskClose")
	g.daily.tasks[15]=[]
	g.pets[0].rest=0.
	g.pets[0].direct(0,1.)
	if not await find_card("wishPlay0"): return
	check(g.town.requested[0]==1 and not g.town.ready[0],"no advance credit")
	for j in 160:
		g.advance(.01)
		if g.town.ready[0]: break
	check(g.town.stock[0]>0 and g.town.ready[0],"activity produces stock and thanks")
	if not await find_card("wishGift0"): return
	var before=g.coins
	await press("letterAction")
	check(g.coins==before+90 and g.town.bond[0]==1,"claim gift")
	await press("close")
	if not await find_card("wishShop0"): return
	check(ui.panel=="街区" and g.coins==before+90,"no surprise construction charge")
	await press("upgrade")
	await press("close")
	if not await find_card("wishHire0"): return
	check(ui.panel=="店员" and g.town.team.worker[0]==-1,"recruitment requires consent")
	ui.panel=""

func check_story():
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		check(g.invite(),"lease "+str(i))
		ui.awaiting_rent=false
	g.beacon.meet(g)
	g.hour=23.1
	await snap("late")
	check(ui.day_cards[0][4]=="evening","late three-floor save")
	g.hour=12.
	await snap("story")
	check(ui.day_cards[0][4]=="story","active lamp choice")
	await press("dayGo")
	await press("chooseAmber")
	check(g.beacon.shade==1 and ui.story_card()[4]=="storyScope","lead directly to chart")
	if await find_card("storyScope"):
		check(ui.panel==ui.MAP_ROOM,"chart opened")
	ui.panel=""
	await press("desk")
	await press("deskFull")
	check(not ui.compact,"full layout")
	await press("toggleHome")
	check(ui.compact,"return to day layout")
