extends "res://game/promenade_ui.gd"

const TOWN_HALL="领地发展"
var estate_cursor=0
var area_data={}
var town_message=""
var purchase_confirm=false

func panel_bounds():
	if panel==TOWN_HALL: return Rect2(Vector2.ZERO,Layout.BASE)
	return super.panel_bounds()

func dialog():
	if panel==TOWN_HALL:
		hall()
		return
	super.dialog()
	if panel=="世界地图" and not editing and overlay=="" and watch_id<0 and not g.visiting and tool<0:
		button("district27",336,23,144,47,TOWN_HALL,TEAL,WHITE,18)

func act(id):
	if id=="district27" and not g.visiting:
		panel=TOWN_HALL
		estate_cursor=0
		area_data=g.estate.district(g,g.layout.zone)
		town_message=""
		purchase_confirm=false
		return
	if panel!=TOWN_HALL:
		super.act(id)
		return
	var area=g.layout.zone
	var homes=area_data.homes
	if id!="buyPlot": purchase_confirm=false
	town_message=""
	match id:
		"exitPlan": panel="世界地图"
		"newWing":
			panel="世界地图"
			editing=true
			folded=false
			shelf=0
			tool=Layout.APARTMENT
			relocate=false
		"nextWing","prevWing": estate_cursor=posmod(estate_cursor+(1 if id=="nextWing" else -1),homes.size())
		"viewWing":
			panel="世界地图"
			center_plot(homes[estate_cursor])
		"upgradeWing":
			town_message=g.estate.upgrade(g,homes[estate_cursor])
			if not town_message:
				if homes[estate_cursor]==0: g.update_home()
				town_message="已新增 3 间房，原租客和租约保留"
				g.chimes.ding([523,659,784])
				g.save()
		"buyPlot":
			if g.layout.sides[area]<Layout.FREE_SIDE:
				expand_land()
			elif not purchase_confirm:
				purchase_confirm=true
				town_message="本区永久扩至 16 倍，次日清晨开始按繁荣度发放补助"
			else:
				purchase_confirm=false
				town_message=g.estate.purchase(g,area)
				if not town_message:
					reset_map()
					town_message="地契已生效，可在右下角小地图选择新区"
					g.chimes.ding([523,659,784,1047])
					g.save()
		_:
			if id.begins_with("followPath"):
				tracker=int(id.trim_prefix("followPath"))
				panel="世界地图"
	area_data=g.estate.district(g,area)

func hall():
	var m=g.layout
	var z=m.zone
	var n=m.sides[z]
	var data=area_data
	draw_texture_rect(PLAZAS[z],Rect2(0,0,1440,810),false,Color("b4a7c9"))
	rect(85,46,1270,724,35,FACE,GOLD,3,14)
	word(125,111,768,Layout.REGIONS[z]+"   ·   领地发展     繁荣度  %d / 100"%data.score,27,WINE,HORIZONTAL_ALIGNMENT_LEFT)
	word(973,111,213,"%d 金币"%g.coins,21,TEAL)
	button("exitPlan",1195,84,118,49,"返回",TEAL,WHITE,18)
	for i in 4:
		var x=132+i*297
		var maxval=[35,25,25,15][i]
		word(x,184,270,["道路连通","庭院种类","房屋等级","建筑数量"][i]+"  %d / %d"%[data.points[i],maxval],19)
		rect(x,208,270,12,6,Color("eed5af"))
		if data.points[i]: rect(x,208,270.*data.points[i]/maxval,12,6,TEAL)
	rect(119,254,558,330,24,Color("fae6c8"))
	word(123,297,550,"土地面积 ×%d    ·    %d / %d 栋通路"%[n*n,data.connected,data.doors],23,WINE)
	word(120,358,554,"将道路铺到两栋建筑门前，连接后增加繁荣度",18)
	word(120,408,554,"购地后每 5 点繁荣度每天补助 3 金币",18)
	if n<Layout.MAX_SIDE:
		var s="免费扩至 %d 倍"%((n+1)*(n+1))
		if n==Layout.FREE_SIDE: s=("确认购买" if purchase_confirm else "购地至 16 倍")+"    ·    900 金币"
		button("buyPlot",167,465,466,64,s,TEAL,WHITE,22)
	else: word(123,491,550,"清晨补助   +%d 金币 / 天"%data.bonus,23,TEAL)
	rect(704,254,612,330,24,Color("fae6c8"))
	var homes=data.homes
	if homes:
		var j=homes[estate_cursor]
		var tier=m.grade(j)
		if tier: draw_texture_rect_region(MANORS,Rect2(885,268,206,189),Rect2((tier-1)*627+2,0,623,599))
		else: draw_icon(0,Rect2(885,268,206,189))
		button("prevWing",739,336,61,51,"‹")
		button("nextWing",1219,336,61,51,"›")
		word(744,477,533,Layout.ESTATE_NAMES[tier]+"    ·    %d / %d"%( [estate_cursor+1,homes.size()]),21)
		button("viewWing",725,509,124,51,"定位",FACE,INK,18)
		if tier<2: button("upgradeWing",858,509,252,51,"升级加 3 间 · %d 金币"%Layout.INVEST[tier+1],WINE,WHITE,18)
		else: word(858,534,252,"最高等级",20,TEAL)
	else: word(728,387,563,"这里还没有公寓，先选一块空地吧",22)
	button("newWing",1119,509,176,51,"新建公寓",TEAL,WHITE,18)
	var i=0
	for w in g.commute.trips:
		var f=g.commute.sample(w)
		if f.zone!=z or i>=4: continue
		button("followPath"+str(w),133+296*i,606,277,49,"跟随"+FRIENDS.NAMES[w]+" · "+f.action,TEAL,WHITE,17)
		i+=1
	if i==0: word(124,632,1190,"空闲精灵 11 点散步，16 点拜访或送礼，19 点恋人约会",19,BROWN)
	word(120,710,1200,town_message if town_message else "每片领地独立经营，收入和投资记入经营周报",19,TEAL)
