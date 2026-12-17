extends SceneTree

const Planet=preload("res://game/planet.gd")
const Card=preload("res://game/postcard.gd")
var issues=0

func check(ok,what):
	if not ok:
		issues+=1
		printerr("FAIL ",what)

func _init():
	var g={"day":7,"floors":3,"tenants":3,"town":Card.Town.new(),"layout":Card.Map.new(),
		"friends":preload("res://game/travellers.gd").new(),"ties":preload("res://game/friendship.gd").new()}
	var p=Planet.new()
	g.town.level=[1,2,1]
	g.town.sold=[2,9,0]
	g.town.bond=[3,1,2]
	g.friends.pet(0,2)
	g.ties.remember(0,1,3,1)
	p.restore(ConfigFile.new())
	p.sync(g,true)
	var legacy=100+90+160+44+150+8+12
	check(p.xp()==legacy and p.finished.is_empty(),"backfill")
	p.sync(g)
	check(p.xp()==legacy and p.finished.is_empty(),"no replay")
	check(not p.equip(7) and p.equip(0),"titles")
	g.town.bond[0]+=1
	p.sync(g)
	check(p.xp()==legacy+50 and p.collect(1)==20 and p.collect(1)==0,"pay once")
	p.event("care")
	p.event("care")
	check(p.xp()==legacy+75,"pat cap")
	var cfg=ConfigFile.new()
	p.write(cfg)
	p=Planet.new()
	p.restore(cfg)
	p.sync(g,true)
	check(p.xp()==legacy+75 and p.title()=="心愿邮差" and p.collect(1)==0,"reload")
	for day in range(8,38):
		p.next_day(day,day>24)
		var seen={}
		for key in p.daily: seen[key]=true
		check(seen.size()==3 and p.finished.is_empty() and p.claimed.is_empty(),"refresh")
		check(("sold" in seen)==(day>24 and day%3==0),"open shop")
	var levels=Planet.new()
	for i in range(1,101):
		levels.bonus=Planet.threshold(i)
		check(levels.level()==i,"level %d"%i)
		if i>1:
			levels.bonus-=1
			check(levels.level()==i-1,"boundary %d"%i)
	levels.bonus=100000
	check(levels.level()==100,"level cap")
	cfg.set_value("planet","skin",500)
	cfg.set_value("planet","daily",[5,"wish","wrong","wish"])
	cfg.set_value("planet","medals",[999,null])
	p=Planet.new()
	p.restore(cfg)
	p.sync(g,true)
	check(p.daily.size()==3 and p.skin==0 and p.title_id==-1,"repair")
	g.planet=p
	g.themes=[2,0,1]
	g.hour=18.25
	g.rooms=[]
	for preset in Card.Plan.DEFAULTS: g.rooms.append({"lit":true,"plan":{"spots":preset}})
	while g.layout.plots.size()<Card.Map.LIMIT:
		var i=g.layout.plots.size()
		g.layout.plots.append([22,i%3,Vector2(fmod(i*127.3181,1420.),fmod(i*13.9339,790.))])
	var code=Card.encode(g)
	var view=Card.decode(code)
	check(view!=null,"max plots")
	if view:
		check(view.get_value("world","plots")==g.layout.plots,"map precision")
		for i in 3: check(view.get_value("rooms",str(i))==g.rooms[i].plan.spots,"layout")
		check(not view.has_section_key("home","coins") and not view.has_section("leases"),"minimal data")
	check(Card.decode(code.left(-3))==null and Card.decode(Card.pack({"name":"broken"}))==null,"bad invite")
	g.layout.plots[0][0]=25
	check(Card.decode(Card.encode(g))==null,"invalid plot")
	print("GROWTH TEST failures=",issues," max-map code chars=",code.length())
	quit(int(issues>0))
