extends RefCounted

# Join an existing, staffed automatic sale. The shop retains ownership of
# inventory, wages, tips and settlement. A visit never invents a second sale.
var actor
var store
var sold
var slot
var elapsed=0.
var inside=false

static func destination(g,i):
	var plots=g.layout.plots
	var home=plots[0][1]
	if plots[i+1][1]!=home:
		for j in range(4,plots.size()):
			if plots[j][0]==i+1 and plots[j][1]==home: return j
	return i+1

static func open(g,i):
	var t=g.town
	var zone=g.layout.plots[destination(g,i)][1]
	return (zone==g.layout.plots[0][1] or g.layout.station(zone)>=0) and t.team.worker[i]>=0 and t.team.auto_sell[i] and t.batch[i]>t.served[i] and t.remaining[i]>.61 and t.team.hours[i]>.61

func _init(g,pet,i):
	actor=pet
	store=i
	sold=g.town.sold[i]
	slot=g.town.served[i]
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
	actor.journal.log_event(g.day,g.hour,"去"+g.town.SHOPS[store]+"买了"+g.town.GOODS[store])
	actor.needs.z=minf(100.,actor.needs.z+9.)
	if store==0: actor.needs.x=minf(100.,actor.needs.x+14.)
	g.ui.notify(actor.NAMES[i]+"带着"+g.town.GOODS[store]+"回家了")
	finish()

func step(g,hours):
	var t=g.town
	var zone=g.layout.plots[destination(g,store)][1]
	if t.sold[store]!=sold or t.served[store]!=slot or t.remaining[store]<=0.:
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
			g.ui.notify(actor.NAMES[actor.idx]+"去"+t.SHOPS[store]+"了")
		return false
	elapsed+=hours
	if elapsed>=.34:
		if t.serve(store,-1)>=0: purchase(g)
		else: finish()
		return true
	return false
