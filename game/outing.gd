extends RefCounted

# Join an existing, staffed automatic sale. The shop retains ownership of
# inventory, wages, tips and settlement. A visit never invents a second sale.
var actor
var store
var place
var sold
var slot
var elapsed=0.
var inside=false

static func destination(g,i):
	var plots=g.layout.plots
	if g.outing and g.outing.store==i:
		for j in plots.size():
			if plots[j][0] in [i+1,i+27] and g.town.outlet(plots[j])==g.outing.place: return j
	var home=plots[0][1]
	var best=-1
	for j in plots.size():
		var plot=plots[j]
		if plot[0] not in [i+1,i+27]: continue
		var t=g.town.outlet(plot)
		if not t or t.team.worker[i]<0 or not t.team.auto_sell[i]: continue
		if t.batch[i]<=t.served[i] or t.remaining[i]<=.61 or t.team.hours[i]<=.61: continue
		if plot[1]==home: return j
		if best<0 and g.layout.station(plot[1])>=0: best=j
	return best

static func open(g,i):
	return destination(g,i)>=0

func _init(g,pet,i):
	actor=pet
	store=i
	place=g.town.outlet(g.layout.plots[destination(g,i)])
	sold=place.counter_units(i)
	slot=place.served[i]
	actor.direct(0)
	actor.social_clip="outing"
	actor.social_x=5.36

func finish():
	actor.social_clip=""
	if inside:
		actor.appear=0.
		actor.image.modulate.a=0.
		actor.show()
	actor.direct(0,1.6)

func purchase(g):
	var i=actor.idx
	actor.journal.done["逛店"]=g.day
	actor.journal.log_event(g.day,g.hour,"去"+place.title(store)+"买了"+g.town.GOODS[place.menu(store)])
	actor.needs.z=minf(100.,actor.needs.z+9.)
	if place.menu(store) in [0,4]: actor.needs.x=minf(100.,actor.needs.x+14.)
	g.ui.notify(actor.NAMES[i]+"带着"+g.town.GOODS[place.menu(store)]+"回家了")
	finish()

func step(g,hours):
	var t=place
	var zone=g.layout.plots[destination(g,store)][1]
	if t.counter_units(store)!=sold or t.served[store]!=slot or t.remaining[store]<=0.:
		if inside: purchase(g)
		else: finish()
		return true
	if not t.team.auto_sell[store] or t.team.worker[store]<0 or (zone!=g.layout.plots[0][1] and g.layout.station(zone)<0):
		finish()
		return true
	if not inside:
		if actor.at_seat():
			inside=true
			actor.hide()
			g.ui.notify(actor.NAMES[actor.idx]+"去"+t.title(store)+"了")
		return false
	elapsed+=hours
	if elapsed>=.34:
		if t.serve(store,-1)>=0: purchase(g)
		else: finish()
		return true
	return false
