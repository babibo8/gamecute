extends RefCounted

const Layout=preload("res://game/layout.gd")
const BAYS=preload("res://assets/loft/bays.png")
const TRIM=[Rect2(31,9,1191,300),Rect2(31,322,1191,297),Rect2(31,636,1191,295),Rect2(31,946,1191,296)]
# -1 means the entrance. Original residents use -2, -3 and -4.
# Other windows index the real apartment unit, including main-house wings.
static func house(g,j,box):
	var plot=g.layout.plots[j]
	var units=plot[3] if Layout.Flats.residential(plot) else []
	var cols=[]
	if j==0:
		var central=[]
		for i in g.floors:
			central.append([-2-i,g.rooms[i].style,g.rooms[i].lit,i<g.tenants])
		cols.append(central)
	for start in range(0,units.size(),3):
		var wing=[]
		for i in range(start,mini(start+3,units.size())):
			var who=units[i][1]
			var tenant=g.household.tenants.get(who)
			var dark=tenant and (tenant.away or (tenant.bed and tenant.seat>.92))
			wing.append([i,units[i][0],who>=0 and not dark,who>=0])
		if j==0 and start==3: cols.push_front(wing)
		else: cols.append(wing)
	var width=box.size.x*.91
	var base=box.end.y-2.
	var lobby_h=width*.246
	var center=box.get_center().x
	var lobby=Rect2(center-width*.5,base-lobby_h,width,lobby_h)
	var bays=[]
	var roofs=[]
	var span=width/cols.size()
	var h=min(span*.41,(box.size.y-lobby_h-width*.279)/3.,width*.266)
	for k in cols.size():
		var x=lobby.position.x+k*span
		var bottom=lobby.position.y+1.
		for room in cols[k]:
			bottom-=h
			bays.append({"area":Rect2(x,bottom,span+.55,h+1.2),"unit":room[0],"style":room[1],"lit":room[2],"occupied":room[3]})
		var roof=Vector2(span*1.17,span*.324)
		roofs.append(Rect2(Vector2(x+span*.5,bottom+h*.08)-roof*Vector2(.5,1.),roof))
	return {"lobby":lobby,"windows":bays,"roofs":roofs}

static func window_at(g,j,at):
	if j<0 or (j!=0 and g.layout.plots[j][0]!=Layout.APARTMENT): return -1
	var box=g.layout.footprint(j,g.layout.plots[j][2])
	if g.layout.zone!=0: box.position.y-=box.size.x*.055
	for bay in house(g,j,box).windows:
		if bay.area.grow_individual(-bay.area.size.x*.18,-1.,-bay.area.size.x*.18,-1.).has_point(at): return bay.unit
	return -1

static func store_state(g,plot):
	var t=g.town.outlet(plot)
	var slot=Layout.STORES.find(plot[0])%3
	if not t or not t.level[slot]: return {"open":false,"worker":-1,"items":[],"craft":false,"level":0}
	var village=g.town.money.village
	var items=village.sites.get(village.key(t,slot),{}).get("decor",[])
	var who=t.team.worker[slot]
	var serving=t.batch[slot]>0 and t.remaining[slot]>0.
	var craft=preparing(t,slot,serving)
	return {"open":true,"worker":who,"items":items,"craft":craft,"level":t.level[slot]}

static func preparing(t,i,serving):
	if t.team.worker[i]<0 or t.stock[i]>=t.CAP: return false
	if t.team.prep[i]<=0. or t.team.prep[i]>t.team.hours[i]+.000001: return false
	return not serving or t.team.prep[i]<=.25
