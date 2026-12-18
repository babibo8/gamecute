extends SceneTree

const Town=preload("res://game/town.gd")
const Book=Town.Payroll
var issues=0

func check(value,label):
	if not value:
		issues+=1
		printerr("FAIL ",label)

func open_all():
	var t=Town.new()
	check(t.hire(0,0,4,100,1)==0,"closed")
	for i in 3: t.upgrade(i,1000,3,1)
	check(t.hire(0,0,4,31,1)==0 and t.hire(0,0,6,100,1)==0,"balance and duration")
	for i in 3:
		var actor=[0,3,7][i]
		check(t.hire(i,actor,4,100,1)==Book.WAGE[actor]*4,"wage")
		check(t.hire(i,8,8,100,1)==0,"occupied")
		if i==0: check(t.hire(1,actor,4,100,1)==0,"no double booking")
	return t

func _init():
	var t=open_all()
	var copy=open_all()
	var revenue=t.advance(4.)
	var slow=0
	for i in 240: slow+=copy.advance(1./60.)
	check(slow==revenue and t.team.totals==copy.team.totals and t.stock==copy.stock,"speed invariance")
	check(t.team.worker==[-1,-1,-1] and t.batch==[0,0,0],"end all shifts")
	check(t.sold==[3,3,3] and t.stock==[3,3,3],"specialist output")
	var row=t.team.report(-1)
	check(row[Book.BUILD]==710 and row[Book.PAY]==96,"opening and wages")
	check(row[Book.UNITS]==9 and Book.profit(row)==revenue-96,"consolidation")
	check(t.advance(20.)==0 and not t.start(0) and t.stock==[3,3,3],"no overtime")
	check(t.hire(1,0,8,64,2,false)==64,"new workplace")
	check(t.start(1),"manual")
	t.bond[1]=4
	check(t.advance(8.,2)==0 and t.team.worker[1]==-1,"manual collection")
	check(t.collect(1,2)==90 and t.collect(1,2)==0,"quote held and settled once")
	for d in range(3,11):
		t.hire(1,0,4,90,d,false)
		t.advance(4.,d)
	check(t.team.days.size()==7 and t.team.report(-1,3)==Book.EMPTY and t.team.report(-1)[Book.PAY]==464 and t.money.grade(0,1)==2,"rolling week and lifetime")
	var old=ConfigFile.new()
	old.set_value("town","level",[1,0,0])
	old.set_value("town","batch",[1,0,0])
	old.set_value("town","remaining",[.1,0.,0.])
	old.set_value("town","stock",[2,0,0])
	t=Town.new()
	t.restore(old)
	t.advance(.2)
	check(t.collect(0,9)==48 and t.team.report(0)==[48,0,0,0,0,1],"legacy batch")
	check(not t.start(0) and t.stock[0]==2,"legacy stock")
	check(month(1,false)==month(4,true),"30-day speed and save invariance")
	print("PAYROLL TEST failures=",issues)
	quit(issues)

func notify(_message):
	pass

# Six outlets run for a month, with no rent or other external cash flow.
func month(steps,reload_midday):
	var model=preload("res://game/layout.gd")
	var g={"town":Town.new(),"layout":model.new(),"day":1,"coins":3000,
		"ui":self,"friends":Book.PEOPLE.new(),"household":{"tenants":{},"progress":{}}}
	g.town.bind_layout(g.layout,ConfigFile.new())
	for i in 3:
		g.layout.zone=i
		g.layout.expand()
		check(g.layout.put(i+1,Vector2(2040,1310)),"new branch")
		var branch=g.town.prepare_branch(g.layout.plots[-1])
		g.town.register(branch)
		for outlet in [branch,g.town]:
			g.coins-=outlet.upgrade(i,g.coins,3)
			g.coins-=outlet.restock(i,4,g.coins,1)
			outlet.daily[i]=true
	check(g.layout.put(model.LIFT,Vector2(2330,1350)),"connected labour market")
	for day in range(1,31):
		g.day=day
		check(g.town.money.morning(g),"daily hiring")
		for hour in range(8,22):
			g.coins+=g.town.money.shop(g,hour)
			for step in steps: g.coins+=g.town.advance(1./steps,day)
			if reload_midday and hour==11:
				var cfg=ConfigFile.new()
				g.town.write(cfg)
				g.layout.write(cfg)
				g.town=Town.new()
				g.layout=model.new()
				g.layout.restore(cfg)
				g.town.restore(cfg)
				g.town.bind_layout(g.layout,cfg)
		var row=g.town.report_all(-1)
		var wages=0
		var spent=0
		var retail=0
		for i in g.town.money.earned.size():
			check(g.town.money.balance(i)>=0,"wallet solvent")
			wages+=g.town.money.earned[i]
			spent+=g.town.money.spent[i]
		for i in 3: retail+=g.town.local_sales[i]
		for outlet in g.town.branches.values(): retail+=outlet.local_sales[outlet.trade]
		check(wages==row[Book.PAY] and spent==retail,"all wallet transfers reconcile")
		check(g.coins==3000+Book.profit(row)-row[Book.BUILD],"daily cash reconciliation")
	check(g.town.money.earned.min()>0 and g.town.money.spent.min()>0,"all travellers earn and spend")
	return [g.coins,g.town.report_all(-1),g.town.money.earned,g.town.money.spent]
