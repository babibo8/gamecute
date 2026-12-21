extends RefCounted

# The first four slots stay stable for resident routes and flagship stores.
# Copies have their own footprint. Optional fourth field stores a guest, branch ID or apartment units.
const Flats=preload("res://game/apartments.gd")
const APARTMENT=Flats.KIND
const Hotel=preload("res://game/resort.gd")
const FARM=30
const PARK=31
const SIGHT=37
const GROUND=40
const STREAM=43
const HILL=44
const BRIDGE=45
const STEP=20.
const ESTATE_NAMES=["雪松小筑","玫瑰花廊","星钟暖房"]
const INVEST=[0,1200,1560]
const SERVICES=[0,26,62]
const UPKEEP=[0,6,16]
const STORES=[1,2,3,27,28,29]
const REGIONS=["雪松森林","珊瑚海","云上花园"]
const LABELS=["精灵公寓","草莓烘焙屋","山谷花铺","星光书屋",
	"雪松","冬青","路灯","长椅","许愿井","信箱","花簇","木桥","冰池",
	"珊瑚","珍珠贝","海藻","海螺屋","沙洲","灯塔","热气球","浮岛","风车屋",
	"暖石路","木栈道","星砂路","星铃电梯","精灵公寓","松果咖啡馆","暖暖面馆","橡木家具店","莓果农场","湖畔花亭","蔷薇栅栏","牡丹花坛","爱心长椅","花篮灯","四季树","森林草莓节","海底水族馆","云端游乐园","苔草坡","浅沙滩","云绒地","山溪","花草丘","木拱桥"]
# Width and height of the painted silhouette, in map coordinates.
const SIZE=[Vector2(222,284),Vector2(210,218),Vector2(209,211),Vector2(202,219),
	Vector2(122,171),Vector2(85,65),Vector2(50,101),Vector2(106,89),Vector2(112,134),
	Vector2(43,81),Vector2(81,62),Vector2(164,123),Vector2(182,138),
	Vector2(103,106),Vector2(96,88),Vector2(85,92),Vector2(191,192),Vector2(150,91),
	Vector2(164,214),Vector2(120,170),Vector2(173,114),Vector2(192,228),
	Vector2(47,30),Vector2(47,30),Vector2(47,30),Vector2(139,194),Vector2(222,284),Vector2(218,225),Vector2(222,230),Vector2(222,216),Vector2(214,204),Vector2(198,196),
	Vector2(104,72),Vector2(81,79),Vector2(115,90),Vector2(82,107),Vector2(155,166),
	Vector2(213,216),Vector2(232,228),Vector2(194,233),Vector2(150,80),Vector2(150,80),Vector2(150,80),Vector2(100,80),Vector2(150,80),Vector2(134,80)]
const ROAD=22
const LIFT=25
const LIMIT=1260
const BASE=Vector2(1440,810)
const MAX_SIDE=4
const FREE_SIDE=3
var sides=[1,1,1]
var milled_day=0
const HISTORY=40
var plots=[]
var next_branch=1
var home_level=0
# A moved block keeps its room array. Map history uses the same identity.
var additions=[]
var branches={}
var zone=0
var undo_stack=[]
var redo_stack=[]

func _init():
	plots=[
		[0,0,Vector2(672,398)],[1,0,Vector2(344,449)],
		[2,0,Vector2(1016,380)],[3,0,Vector2(942,655)],
		[4,0,Vector2(218,349)],[4,0,Vector2(485,308)],[4,0,Vector2(823,305)],
		[4,0,Vector2(1177,389)],[4,0,Vector2(1106,613)],[4,0,Vector2(245,662)],
		[5,0,Vector2(486,448)],[5,0,Vector2(1179,642)],[5,0,Vector2(525,338)],
		[6,0,Vector2(556,426)],[6,0,Vector2(780,421)],[6,0,Vector2(801,654)],
		[7,0,Vector2(510,565)],[8,0,Vector2(1193,568)],[9,0,Vector2(594,430)],
		[10,0,Vector2(1100,423)],[10,0,Vector2(242,484)],[10,0,Vector2(1220,602)],
		[12,0,Vector2(378,660)],[10,0,Vector2(482,664)],
		[16,1,Vector2(509,428)],[18,1,Vector2(950,409)],[14,1,Vector2(696,552)],
		[15,1,Vector2(335,474)],[13,1,Vector2(405,540)],[13,1,Vector2(1072,438)],
		[15,1,Vector2(835,412)],[17,1,Vector2(1038,591)],[14,1,Vector2(385,326)],
		[21,2,Vector2(727,476)],[19,2,Vector2(405,350)],[19,2,Vector2(1231,595)],
		[20,2,Vector2(416,588)],[20,2,Vector2(921,344)],[10,2,Vector2(584,537)],
		[6,2,Vector2(869,501)]]
	for k in 10: plots.append([22,0,Vector2(661+sin(k*.58)*23,427+25*k)])
	for k in 7: plots.append([22,0,Vector2(374+43*k,475+sin(k*.54)*18)])
	for k in 7: plots.append([22,0,Vector2(719+42*k,487-12*k)])
	for k in 5: plots.append([22,0,Vector2(676+42*k,622+12*k)])

func has_apartments():
	return plots.any(func(p): return Flats.residential(p))

func pending_rent():
	return plots.any(func(p): return Flats.residential(p) and Flats.due(p[3]))

func extent(z=zone):
	return BASE*sides[z]

func expand():
	if sides[zone]>=FREE_SIDE: return false
	sides[zone]+=1
	return true

func write(cfg):
	cfg.set_value("world","sides",sides.duplicate())
	cfg.set_value("world","milled_day",milled_day)
	cfg.set_value("world","plots",plots.duplicate(true))
	cfg.set_value("world","grades",grades())
	cfg.set_value("world","zone",zone)

func restore(cfg):
	var loaded=cfg.get_value("world","plots",[])
	if not loaded is Array or loaded.size()<4 or loaded.size()>LIMIT: return
	var sizes=cfg.get_value("world","sides",[1,1,1])
	if not sizes is Array or sizes.size()!=3: return
	for n in sizes:
		if not n is int or n<1 or n>MAX_SIDE: return
	var tiers={}
	var records=cfg.get_value("world","grades",[])
	if records is Array:
		for a in records:
			if a is Array and a.size()==2 and a[0] is int and a[1] is int and a[1] in [1,2]:
				tiers[a[0]]=a[1]
	var hotel_workers={}
	var residents={}
	var ids={}
	var stops=[0,0,0]
	for i in loaded.size():
		var item=loaded[i]
		if not item is Array or item.size() not in [3,4]: return
		if not item[0] is int or item[0]<0 or item[0]>=LABELS.size(): return
		if not item[1] is int or item[1]<0 or item[1]>2: return
		if SIGHT<=item[0] and item[0]<GROUND and item[1]!=item[0]-SIGHT: return
		if i<4 and item[0]!=i: return
		if item[0]==APARTMENT or i==0:
			var minimum=tiers.get(i,0)*Flats.PAGE
			var count=item[3].size() if item.size()==4 and item[3] is Array else 0
			if i==0:
				if item.size()==4 and (count==0 or count!=minimum): return
			elif count<1 or (count>3 and (count<=minimum or count>minimum+3)): return
			if count and not Flats.valid(item[3],residents,cfg.has_section("postcard")): return
		elif i>=4 and Hotel.built(item):
			if not Hotel.valid(item[3],hotel_workers): return
		elif item[0]==FARM:
			if item.size()==3: item.append(new_beds())
			if not item[3] is Array or item[3].size()!=3: return
			for bed in item[3]:
				if not bed is Array or bed.size()!=2 or not bed[0] is int or bed[0] not in [-1,0,1,2]: return
				if typeof(bed[1]) not in [TYPE_INT,TYPE_FLOAT] or not (bed[1]>=0 and bed[1]<=24000010): return
		elif i>=4 and item[0] in STORES and item.size()==4:
			if not item[3] is int or item[3]<1 or item[3]>100000000 or ids.has(item[3]): return
			ids[item[3]]=true
		elif item.size()==4 and (i<4 or item[0]!=0 or not item[3] is int or item[3]<0 or item[3]>=Flats.People.COUNT): return
		if not item[2] is Vector2 or not item[2].is_finite(): return
		var edge=BASE*sizes[item[1]]
		if item[2].x<0 or item[2].y<0 or item[2].x>edge.x or item[2].y>edge.y: return
		if item[0]==LIFT: stops[item[1]]+=1
	if stops.min()!=stops.max(): return
	sides=sizes.duplicate()
	var when=cfg.get_value("world","milled_day",0)
	if when is int: milled_day=maxi(0,when)
	plots=loaded.duplicate(true)
	home_level=0
	additions.clear()
	for j in tiers:
		if j==0: home_level=tiers[j]
		elif j>=4 and j<plots.size() and plots[j][0]==APARTMENT:
			additions.append([plots[j][3],tiers[j]])
		else: continue
		# v0.25 kept only the visual grade. Supply its missing rooms once.
		if plots[j].size()==3 or (j!=0 and plots[j][3].size()<=3):
			for n in tiers[j]: Flats.add_wing(plots[j],cfg.has_section("postcard"))
	next_branch=1
	for id in ids: next_branch=maxi(next_branch,id+1)
	for j in range(4,plots.size()):
		if plots[j][0] in STORES and plots[j].size()==3:
			plots[j].append(next_branch)
			next_branch+=1
	zone=clampi(int(cfg.get_value("world","zone",0)),0,2)
	undo_stack.clear()
	redo_stack.clear()

static func building(kind):
	return (kind>=SIGHT and kind<GROUND) or kind in STORES or kind==0 or kind in [16,18,21,LIFT,APARTMENT,FARM,PARK]

static func bounds(kind,p):
	var size=SIZE[kind]
	return Rect2(p-Vector2(size.x*.5,size.y),size)

static func road(k):
	return k>=ROAD and k<LIFT

# Resolve the entire brush stroke in layers. A later stream tile should
# never plug a bridge. Road links and pathfinding share these same cells.
static func cell(p):
	return Vector2i((p/STEP).round())

func relief(z):
	var cells={}
	for terrain in [HILL,STREAM,BRIDGE]:
		for item in plots:
			if item[1]!=z or item[0]!=terrain: continue
			var center=item[2]-Vector2(0,40)
			var origin=cell(center)
			for x in range(-3,4):
				for y in range(-2,3):
					var id=origin+Vector2i(x,y)
					var d=(Vector2(id)*STEP-center).abs()
					if terrain==BRIDGE:
						if d.x<=63. and d.y<=18.: cells[id]=BRIDGE
					elif (d/Vector2(66,36) if terrain==HILL else d/Vector2(41,38)).length_squared()<=1.:
						cells[id]=terrain
	return cells

static func dry(cells,a,b):
	if cells.is_empty(): return true
	var n=maxi(1,ceili(a.distance_to(b)/10.))
	for k in n+1:
		if cells.get(cell(a.lerp(b,float(k)/n)))==STREAM: return false
	return true

func station_number(index):
	var n=0
	for j in range(4,index):
		if plots[j][0]==LIFT and plots[j][1]==plots[index][1]: n+=1
	return n

func station(z,number=0):
	for j in range(4,plots.size()):
		if plots[j][0]==LIFT and plots[j][1]==z:
			if number==0: return j
			number-=1
	return -1

func blocked(kind,p,skip=-1,area=zone):
	if kind>=SIGHT and kind<GROUND and area!=kind-SIGHT: return "请放在"+REGIONS[kind-SIGHT]
	if skip>=4 and Hotel.built(plots[skip]) and plots[skip][1]!=area:
		var hotel=plots[skip][3]
		if hotel.guests or hotel.pals or hotel.staff.max()>=0: return "旅客退房、伙伴离开且员工下班后可跨区搬迁"
	if kind==LIFT:
		if skip<0 and plots.size()+3>LIMIT: return "需要为三座车站留出空间"
		if skip>=0 and plots[skip][1]!=area: return "每条线路在各领地都有一站，请在当地移动"
	if skip<0 and plots.size()>=LIMIT: return "地图已满，先收起一些摆件吧"
	var box=footprint(skip,p) if skip>=0 else bounds(kind,p)
	if not Rect2(Vector2(22,26),extent(area)-Vector2(44,46)).encloses(box): return "请往地图里面挪一点"
	for j in plots.size():
		var other=plots[j]
		if j==skip or other[1]!=area: continue
		var k=other[0]
		if kind>=GROUND or k>=GROUND:
			if STREAM in [kind,k] and (building(kind) or building(k)):
				var foundation=box if k==STREAM else footprint(j,other[2])
				var water=(other[2] if k==STREAM else p)-Vector2(0,40)
				if foundation.grow_individual(42,42,42,78).has_point(water): return "溪流要避开房屋和门前的路"
			if kind==k and p.distance_to(other[2])<38.: return "这片地面已覆盖"
			continue
		if road(kind) or road(k):
			if road(k) and road(kind) and p.distance_to(other[2])<18.: return "这里已经铺过路了"
			continue
		var a=box
		var b=footprint(j,other[2])
		if LIFT in [kind,k]:
			if a.grow(2.).intersects(b.grow(2.)): return "给电梯留一点空间吧"
		elif building(kind) and building(k):
			if a.grow(-10.).intersects(b.grow(-10.)): return "这里放不下两栋房子"
		else:
			# Tall foliage may overlap at the crown. Reserve its base and
			# protect building entrances from being covered by scenery.
			var dx=absf(p.x-other[2].x)
			var dy=absf(p.y-other[2].y)
			if dx<(a.size.x+b.size.x)*.33 and dy<minf(a.size.y,b.size.y)*.38: return "这里已经有东西了"
			if building(k) and b.grow(-21.).has_point(a.get_center()): return "别挡住屋子啦"
			if building(kind) and a.grow(-21.).has_point(b.get_center()): return "先挪开这里的摆件吧"
	return ""

func history(before):
	if before==plots: return
	undo_stack.append(before)
	if undo_stack.size()>HISTORY: undo_stack.pop_front()
	redo_stack.clear()

func rewind(redo=false):
	var source=redo_stack if redo else undo_stack
	var dest=undo_stack if redo else redo_stack
	if not source: return false
	dest.append(plots)
	plots=source.pop_back()
	return true

# Use the same collision checks for the two automatic stops as for the
# hand-placed one. Nothing is committed until all three sites are valid.
func free_site(area,preferred,kind=LIFT):
	if blocked(kind,preferred,-1,area)=="": return preferred
	for y in range(320,int(extent(area).y)-48,38):
		for x in range(100,int(extent(area).x)-98,44):
			var candidate=Vector2(x,y)
			if blocked(kind,candidate,-1,area)=="": return candidate
	return null

func put(kind,p,index=-1,remember=true):
	if kind<0 or kind>=LABELS.size(): return false
	if index< -1: return false
	if index>=plots.size() or (index>=0 and plots[index][0]!=kind): return false
	if blocked(kind,p,index)!="": return false
	var before=plots.duplicate() if remember else []
	var item=[kind,zone,p]
	if index>=0 and plots[index].size()==4: item.append(plots[index][3])
	if kind in STORES and index<0:
		item.append(next_branch)
		next_branch+=1
	if kind==FARM and index<0: item.append(new_beds())
	if kind==APARTMENT and index<0: item.append([Flats.empty(zone)])
	if kind==LIFT and index<0:
		var stops=[item]
		for z in 3:
			if z==zone: continue
			var site=free_site(z,p)
			if site==null: return false
			stops.append([LIFT,z,site])
		plots.append_array(stops)
	elif index>=0: plots[index]=item
	else: plots.append(item)
	if remember: history(before)
	return true

func remove(index,remember=true):
	if index<4 or index>=plots.size(): return false
	if plots[index][0] in STORES and branches.has(plots[index][3]): return false
	if grade(index)>0: return false
	if Hotel.built(plots[index]):
		var hotel=plots[index][3]
		if hotel.level or hotel.get("rides",[]) or hotel.get("events",[]) or hotel.get("styles",[]) or hotel.guests or hotel.pals or hotel.staff.max()>=0: return false
	if plots[index][0]==FARM and plots[index][3].any(func(b):return b[0]>=0): return false
	if plots[index][0]==APARTMENT and Flats.occupied(plots[index][3]): return false
	var before=plots.duplicate()
	if plots[index][0]==LIFT:
		var number=station_number(index)
		var ids=[station(0,number),station(1,number),station(2,number)]
		ids.sort()
		ids.reverse()
		for j in ids: plots.remove_at(j)
	else: plots.remove_at(index)
	if remember: history(before)
	return true

static func new_beds():
	return [[-1,0],[-1,0],[-1,0]]

func grade(index):
	if index==0: return home_level
	if index<4 or index>=plots.size() or plots[index][0]!=APARTMENT: return 0
	for link in additions:
		if is_same(link[0],plots[index][3]): return link[1]
	return 0

func grades():
	var result=[]
	for j in plots.size():
		var level=grade(j)
		if level: result.append([j,level])
	return result

func footprint(index,p,requested=-1):
	if index>=4 and plots[index][0]==0:
		var tier=Hotel.level(plots[index]) if requested<0 else requested
		if tier:
			var w=[0,250,282,318][tier]
			return Rect2(p-Vector2(w*.5,w),Vector2(w,w))
	var stage=grade(index) if requested<0 else requested
	if stage==0: return bounds(plots[index][0],p)
	var size=Vector2(282,286) if stage==1 else Vector2(334,333)
	return Rect2(p-Vector2(size.x*.5,size.y),size)

func permit(index):
	if index<0 or index>=plots.size() or (index!=0 and plots[index][0]!=APARTMENT): return "只能升级公寓"
	var stage=grade(index)
	if stage==2: return "已经是最高等级"
	return expansion_space(index,footprint(index,plots[index][2],stage+1))

func expansion_space(index,box):
	var building_plot=plots[index]
	if not Rect2(Vector2(22,26),extent(building_plot[1])-Vector2(44,46)).encloses(box): return "靠近边界，请先向地图内搬迁"
	for j in plots.size():
		var other=plots[j]
		if other[1]==building_plot[1] and other[0]==STREAM and box.grow_individual(42,42,42,78).has_point(other[2]-Vector2(0,40)):
			return "请先平整新房间旁的溪流"
		if j!=index and other[1]==building_plot[1] and building(other[0]):
			var gap=2 if other[0]==LIFT else -10
			if box.grow(gap).intersects(footprint(j,other[2]).grow(gap)):
				return "请先挪开附近的"+LABELS[other[0]]
	return ""

func improve(index):
	if permit(index)!="": return false
	Flats.add_wing(plots[index])
	if index==0: home_level+=1
	else:
		var units=plots[index][3]
		var link=[units,grade(index)+1]
		additions=additions.filter(func(a): return not is_same(a[0],units))
		additions.append(link)
	# Older placements might intersect the new wings or erase the purchase.
	undo_stack.clear()
	redo_stack.clear()
	return true
