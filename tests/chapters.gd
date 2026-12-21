extends "res://tests/community.gd"
const Chapters=preload("res://game/chapters.gd")

func verify_book(tag):
	snapshot(tag)
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read chapters")
	var copy=Chapters.new()
	copy.restore(g,Save.decode(JSON.parse_string(JSON.stringify(Save.encode(cfg)))))
	for key in Chapters.KEYS: check(copy.get(key)==g.town.money.chapters.get(key),"chapter restore "+key)

func page(tag):
	ui.milestone_start=ui.house_time-4.6
	await snap("book_"+tag)

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_chapters.cfg"
	g.hour=9.
	g.day=1
	g.coins=12000
	ui.compact=false
	var bank=g.town.money
	var book=bank.chapters
	var m=g.layout
	g.town.upgrade(0,g.coins,1,g.day)
	var wage=g.town.hire(0,0,8,g.coins,g.day)
	check(wage>0,"paid shift")
	g.coins-=wage
	g.coins+=g.town.advance(8.,g.day)
	bank.returns.clear()
	check(bank.grade(0,0)==1 and not bank.busy(0),"worked eight real hours")
	book.hourly(g)
	check(g.community.messages[0][3]==Community.REVIEW,"invited to apply")
	await press("streetPhone")
	await press("chatFind")
	check(ui.hero_id==0 and ui.vocation==0,"working professional selected")
	await press("bookPromote")
	check(g.town.rate(0,0)*8==wage+16 and book.promote(g,0,0)!="","certified raise once")
	await page("career")
	await press("bookTab1")
	check(ui.companion==1,"local pair")
	var need=g.daily.required(0,1)
	for d in need:
		g.day=d+1
		await press("bookDate")
		check(g.ties.level(0,1)==g.day,"one memory per day")
	await press("bookDate")
	check(g.ties.couple(0,1),"confession")
	check(book.wedding(g,0,1)!="","garden requires engagement")
	for d in need:
		g.day=need+d+1
		await press("bookDate")
		check(book.meet(g,0,1)!="","one date per day")
	check(g.social.story(g,0,1)[5]==g.day,"proposal")
	await page("ring")
	await press("bookTab2")
	var cash=g.coins
	await press("bookWedding")
	check(g.coins==cash,"confirm first")
	await press("bookWedding")
	await press("bookReplay")
	check(g.ties.wed_day(0,1)==g.day and book.wedding(g,1,0)!="" and g.coins==cash-120,"one wedding")
	await page("vows")
	m.expand()
	check(m.put(m.APARTMENT,Vector2(1810,600)),"family apartment")
	var old=m.plots.back()[3][0]
	check(m.put(m.APARTMENT,Vector2(2210,600)),"new house")
	check(m.Flats.sign(m.plots,old,0,0,80,14,0,g.day,g.hour),"lease")
	g.household.sync(g)
	await press("bookTab4")
	await press("bookJoin")
	check(g.daily.partner(g,1)==0,"move in")
	check(book.welcome(g,0,1)!="","nursery required")
	bank.earned.fill(650)
	var first=g.day
	for d in 4:
		g.day=first+d
		g.daily.domestic(g)
	var lease=old.slice(1,6)
	var offer=book.options(g,0,1)[0]
	cash=g.coins
	await page("offer")
	await press("bookMove")
	await press("bookMove")
	check(old[1]<0 and g.coins==cash-offer[3] and g.daily.profile(g,0,1)[5]==0,"shared move with upgrade")
	check(book.relocate(g,0,1,offer)!="" and m.plots[offer[0]][3][offer[1]].slice(1,6)==lease,"lease and one move")
	check(g.daily.tier(g,0)==3 and g.daily.tier(g,1)==3,"nursery in shared home")
	await page("move")
	await press("bookTab3")
	await press("bookAdopt")
	await press("bookAdopt")
	var r=book.family(0)
	check(book.stage(g,r)==0 and book.welcome(g,0,1)!="","one child")
	await press("bookCare")
	check(not book.play(g,1),"one story at a time")
	await page("cradle")
	await press("bookHome")
	check(ui.panel==ui.RESIDENCE and ui.home_area==4,"visit nursery")
	ui.home_transition=-10.
	await snap("book_nursery")
	await press("homeExit")
	verify_book("cradle")
	for n in 9:
		g.hour=10.
		book.hourly(g)
		g.hour=10.6
		g.daily.settle(g)
		check(r[3]==n+1 and not book.play(g,0),"one completed story per day")
		if n==3:
			check(book.stage(g,r)==1,"toddler")
			await page("toddler")
		if n<8: g.day+=1
	check(book.stage(g,r)==2,"school age")
	await page("school")
	verify_book("school")
	await press("bookTab5")
	var wallet=bank.balance(0)
	await press("bookRetire")
	await press("bookRetire")
	await press("bookStop")
	await press("bookStop")
	check(not book.saving[0] and bank.balance(0)==wallet,"cancel plan with full refund")
	await press("bookRetire")
	await press("bookRetire")
	check(book.reserve[0]==10 and book.pension(g,0)!="","savings and work thresholds")
	for n in 2:
		g.day+=1
		g.hour=7.
		book.hourly(g)
		book.hourly(g)
	check(book.reserve[0]==30 and bank.balance(0)==wallet-30,"no double contribution")
	bank.learn(0,0,40.)
	check(bank.village.sign(g.town,0,0),"long contract")
	await press("bookRetire")
	await press("bookRetire")
	check(book.retired[0]==g.day and bank.village.contract_for(0)=="","retire ends contract")
	check(not g.town.hire(0,0,8,g.coins,g.day) and not bank.village.sign(g.town,0,0),"cannot work")
	check(0 not in m.Hotel.candidates(g,0) and bank.application(g,0)==-1,"no retired candidates")
	g.day+=1
	book.hourly(g)
	book.hourly(g)
	check(bank.balance(0)==wallet-24,"daily draw")
	await page("pension")
	verify_book("pension")
	check(book.pension(g,0)=="" and bank.balance(0)==wallet and not book.retired[0],"resume releases remainder")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("CHAPTERS TEST failures=",issues)
	g.get_tree().quit(issues)
