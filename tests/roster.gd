extends SceneTree

const People=preload("res://game/travellers.gd")
const Ties=preload("res://game/friendship.gd")
const Life=preload("res://game/household.gd")
const Town=preload("res://game/town.gd")
const Estate=preload("res://game/estate.gd")
const Map=Town.Map
const Flats=Map.Flats
var failures=0

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func legacy():
	var cfg=ConfigFile.new()
	cfg.set_value("friendship","pairs",{1:[3,3,1],12*2+9:[2,3,1],12*9+11:[1,2,3]})
	cfg.set_value("friendship","bonds",[[0,1,-1,3]])
	cfg.set_value("friendship","weddings",[[0,1,4]])
	cfg.set_value("travellers","location",[0,0,0,1,1,1,2,2,1])
	cfg.set_value("travellers","affection",[0,0,0,0,0,0,0,0,4])
	cfg.set_value("estate","celebrated",[0,0,0,0,0,0,0,0,25])
	var t=Town.new()
	t.money.village.write(cfg)
	cfg.set_value("village","morale",[81,85,85,85,85,85,85,85,73])
	cfg.set_value("commerce","earned",[0,0,0,0,0,0,0,0,96])
	cfg.set_value("commerce","spent",[0,0,0,0,0,0,0,0,13])
	cfg.set_value("careers","rent_paid",[0,0,0,0,0,0,0,0,21])
	var hours=t.money.training.slice(0,9,1,true)
	hours[8][1]=24.
	cfg.set_value("careers","training",hours)
	var f=People.new()
	var ties=Ties.new()
	var land=Estate.new()
	f.restore(cfg)
	ties.restore(cfg)
	land.restore(cfg)
	t.money.restore(cfg)
	t.money.village.restore(cfg)
	check(f.location[8]==1 and f.affection[8]==4 and f.location.slice(9)==[0,0,1,1,2,2],"extend passports")
	check(f.visited[8]==6 and f.visited[14]==4,"stamps")
	check(land.celebrated[8]==25 and land.celebrated[14]==0,"birthday")
	check(t.money.balance(8)==62 and t.money.grade(8,1)==2 and t.money.grade(14,1)==0,"old balances and skills")
	check(t.money.village.morale[8]==73 and t.money.village.morale[14]==85,"morale")
	check(ties.level(2,15)==2 and ties.level(2,9)==0 and ties.level(15,17)==1,"apartment pair migration")
	check(ties.wed_day(0,1)==4 and ties.couple(0,1),"preserve marriage")
	for day in [1,2,3]: ties.remember(13,14,day,3)
	check(ties.promise(13,14,4)=="","new pair")
	ties.write(cfg)
	var next=Ties.new()
	next.restore(cfg)
	check(next.pairs==ties.pairs and next.couple(13,14),"migrate exactly once")

func tenants():
	var g={"town":Town.new(),"layout":Map.new(),"friends":People.new(),"commute":{"trips":{}},
		"community":preload("res://game/community.gd").new(),"daily":preload("res://game/daily.gd").new(),"social":preload("res://game/circle.gd").new(),"ties":Ties.new(),"household":Life.new(),"day":2,"hour":10.,"visiting":false}
	var m=g.layout
	m.expand()
	check(m.improve(0) and m.improve(0),"two wings")
	var j=m.plots.size()
	check(m.put(Map.APARTMENT,Vector2(2110,1220)),"branch")
	for i in [1,2]: m.plots[j][3].append(Flats.empty(i))
	check(m.improve(j) and m.improve(j),"extend branch")
	for i in People.COUNT:
		var unit=i if i<6 else i-6
		var row=m.plots[0 if i<6 else j][3][unit]
		check(Flats.sign(m.plots,row,unit,i,Flats.Lease.BASE[unit%3],7,0,2,10.),"lease "+str(i))
	check(Flats.available(m.plots).is_empty() and not Flats.sign(m.plots,Flats.empty(0),0,14,80,7,0,2,10.),"no duplicate leases")
	var h=g.household
	h.sync(g)
	check(h.tenants.size()==15 and Flats.rent(m.plots)==1700,"all rent")
	var calendar=[]
	for i in People.COUNT:
		var date=Estate.new().birthday(i)
		check(date>=1 and date<=28 and date not in calendar,"unique birthday")
		calendar.append(date)
	for i in Life.HOBBIES.size():
		var p=h.tenants[i]
		var hobby=Life.HOBBIES[i]
		g.hour=hobby.start+.15
		p.data.full=100.
		h.direct(p,Life.IDLE,0.)
		h.choose(p,g)
		check(p.goal==Life.HOBBY and not h.settled(p),"choose "+str(i))
		var before=p.data.mood
		for n in 540: h.motion(p,1./30.,g)
		check(p.data.hobby==g.day and p.data.mood>before and p.data.log.any(func(s):return s.ends_with(hobby.log)),"record "+str(i))
		h.direct(p,Life.IDLE,0.)
		h.choose(p,g)
		check(p.goal!=Life.HOBBY,"no daily repeat")
	var file=ConfigFile.new()
	m.write(file)
	h.write(file)
	var copy=Map.new()
	copy.restore(file)
	var life=Life.new()
	life.restore(file)
	check(copy.plots==m.plots and life.state(14).hobby==2,"save activities and high passport IDs")

	# Leave the building running off camera for a full day. Suppress visits
	# so every resident is actually home during their free time.
	g.day+=1
	g.household=life
	g.layout=copy
	for i in People.COUNT: life.state(i).visited=g.day
	for minute in range(0,1440,3):
		g.hour=minute/60.
		life.advance(g,.05)
	for i in People.COUNT:
		check(life.state(i).hobby==g.day,"autonomous routine "+str(i))

func _init():
	var seen=[]
	for z in People.GROUPS.size():
		for i in People.GROUPS[z]:
			check(People.HOME[i]==z and i not in seen,"species habitat")
			seen.append(i)
	check(seen.size()==People.COUNT and People.NAMES.size()==People.COUNT,"all passports")
	legacy()
	tenants()
	print("ROSTER TEST failures=",failures)
	quit(int(failures>0))
