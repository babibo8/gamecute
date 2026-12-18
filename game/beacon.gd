extends RefCounted

# A house already built in a sandbox save counts. The two player choices
# (lantern and constellation) still belong to this planet's landlord.
enum { DOOR, TEA, CHART, MAIL, LIGHT, HOME }
const GRANT=220
const STARS=5
const Flats=preload("res://game/apartments.gd")
var shared=false
var shade=0
var stars=0
var traveler=-1
var replies=[-1,-1,-1]
var lit_day=0
var folded=false

func chapter(g):
	if g.tenants<2: return DOOR
	if not shade: return TEA
	if stars<STARS: return CHART
	if traveler<0: return MAIL
	return HOME if lit_day else LIGHT

func welcome(who):
	if who not in range(Flats.People.COUNT): return
	if traveler<0: traveler=who
	var region=Flats.People.HOME[who]
	if replies[region]<0: replies[region]=who

func meet(g):
	if shared or g.visiting: return
	shared=true
	g.pets[0].journal.log_event(g.day,g.hour,"和栗栗商量在屋顶挂一盏指路灯")
	g.pets[1].journal.log_event(g.day,g.hour,"告诉奶芙，我在雾里绕了三圈才找到家")
	g.save()

func choose(g,style):
	if g.visiting or chapter(g)!=TEA or not shared or style not in [1,2]: return
	shade=style
	g.pets[1].journal.log_event(g.day,g.hour,"和房东选好了灯罩，想请星眠帮忙找方向")
	g.save()

func connect_star(g,index):
	if g.visiting or g.tenants!=3 or chapter(g)!=CHART or index!=stars: return false
	stars+=1
	if stars==STARS:
		g.coins+=GRANT
		g.town.log_entry(g.day,"星灯建造补助   +%d"%GRANT)
		g.pets[2].journal.log_event(g.day,g.hour,"和房东连起了五颗星，刚好是家的轮廓")
	g.save()
	return true

func light(g):
	if g.visiting or chapter(g)!=LIGHT: return
	lit_day=g.day
	g.rooms[0].hang_beacon(g.roof,shade,true)
	for pet in g.pets:
		pet.journal.log_event(g.day,g.hour,"和"+Flats.People.NAMES[traveler]+"在湖边看见了家里的星灯")
	g.save()

func write(cfg):
	cfg.set_value("beacon","replies",replies.duplicate())
	for key in ["shared","shade","stars","traveler","lit_day","folded"]:
		cfg.set_value("beacon",key,get(key))

func restore(g,cfg):
	shared=cfg.get_value("beacon","shared",false)==true and g.tenants>=2
	folded=cfg.get_value("beacon","folded",false)==true
	var style=cfg.get_value("beacon","shade",0)
	if shared and style is int and style in [1,2]: shade=style
	var n=cfg.get_value("beacon","stars",0)
	if shade and g.tenants==3 and n is int and n>=0 and n<=STARS: stars=n
	var who=cfg.get_value("beacon","traveler",-1)
	if who is int: welcome(who)
	var cards=cfg.get_value("beacon","replies",[])
	if cards is Array and cards.size()==3:
		for id in cards:
			if id is int: welcome(id)
	for plot in g.layout.plots:
		if Flats.residential(plot):
			for row in plot[3]: welcome(row[Flats.TENANT])
	var date=cfg.get_value("beacon","lit_day",0)
	if stars==STARS and traveler>=0 and date is int and date>0 and date<=g.day: lit_day=date
