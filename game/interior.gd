extends RefCounted

# Floor objects use (x,z). Hangings use (x,y) on the back wall.
enum { BED, TABLE, BOOKS, PLANT, RUG, CHAIR, FIRE, LAMP, CLOCK, ART, BLOOM }
const NAMES=["软绵床","点心桌","书柜","小花盆","圆地毯","阅读椅","壁炉","蘑菇灯","摆钟","月夜画","花篮"]
const HOME=[Vector2(-5.13,-.917),Vector2(-.34,-.88),Vector2(2.47,-2.03),Vector2(2.784,.72),Vector2(0,1.09),null,null,Vector2(-3.0,-1.52),null,null,Vector2(-6.24,1.09)]
# Footprints relative to each model origin. The aisle at the front stays clear.
const WIDTH=[3.21,2.48,3.04,.73,8.64,1.81,2.14,1.03,1.44,1.49,1.13]
const BACK=[1.43,1.24,.43,.35,1.54,.82,.52,.51,1.07,.56,.55]
const FRONT=[1.41,1.24,1.05,.35,1.54,.71,.52,.51,.83,.56,.55]
const HEIGHT=[2.5,2.51,4.43,1.29,.04,1.77,2.31,1.56,1.9,1.12,2.08]
const NOOK=[Vector2(2.57,-.91),Vector2(-1.45,-.66),Vector2(-5.26,-2.03),Vector2(.41,1.05),Vector2(-1.02,.98),Vector2(-3.62,.09),Vector2(-5.77,-.26),Vector2(.44,-1.12),Vector2(1.27,3.74),Vector2(3.24,3.24),null]
const GARDEN=[Vector2(-5.13,-.917),Vector2(-.34,-.88),Vector2(2.47,-2.03),Vector2(.73,1.04),Vector2(-.29,.95),Vector2(-2.56,-.66),null,Vector2(3.74,-.27),Vector2(-4.03,3.76),null,Vector2(-6.24,1.09)]
const DEFAULTS=[HOME,GARDEN,NOOK]
var spots=HOME.duplicate()

static func wall(k):
	return k==CLOCK or k==ART

static func footprint(k,p):
	return Rect2(p.x-WIDTH[k]*.5,p.y-BACK[k],WIDTH[k],BACK[k]+FRONT[k])

static func problem(plan,k,p):
	if not p is Vector2 or not p.is_finite(): return "无效位置"
	var area=footprint(k,p)
	if absf(p.x)+WIDTH[k]*.5>6.94: return "超出房间"
	if wall(k):
		if area.position.y<1.45 or area.end.y>4.99 or area.end.x>4.41: return "挂在墙面内"
		if area.intersects(Rect2(-3.09,1.18,3.5,3.67)): return "留出窗户"
	elif k==RUG:
		return "" if area.position.y>=-2.46 and area.end.y<=2.74 else "地毯超出地板"
	else:
		if area.position.y< -2.475 or area.end.y>1.66: return "请留出前排走道"
		if area.end.x>4.44: return "请留出门口"
		if k in [PLANT,BLOOM] and p.x>3.24: return "右侧要留出浇水位置"
		if k==BOOKS and absf(p.y+2.03)>.02: return "书柜需要靠墙"
		if k==BOOKS and area.intersects(Rect2(-3.02,-2.5,3.29,2.)): return "不要挡住窗户"
	for j in plan.size():
		if j==k or plan[j]==null or j==RUG: continue
		var other=footprint(j,plan[j])
		if wall(k)!=wall(j):
			var floor_id=j if wall(k) else k
			var hanging=area if wall(k) else other
			var floor_area=other if wall(k) else area
			if hanging.position.y>HEIGHT[floor_id]+.06 or floor_area.position.y> -1.25: continue
			if absf(p.x-plan[j].x)>=(WIDTH[k]+WIDTH[j])*.5: continue
		elif not area.intersects(other): continue
		return "与"+NAMES[j]+"重叠"
	return ""

static func valid(plan):
	if not plan is Array or plan.size()!=HOME.size(): return false
	for k in plan.size():
		if plan[k]==null:
			if k<RUG: return false
		elif not plan[k] is Vector2 or not plan[k].is_finite(): return false
	for k in plan.size():
		if plan[k]!=null and problem(plan,k,plan[k])!="": return false
	return true

func restore(cfg,i):
	var saved=cfg.get_value("rooms",str(i),[])
	if valid(saved): spots=saved.duplicate()

func write(cfg,i):
	cfg.set_value("rooms",str(i),spots.duplicate())

func target(action,furniture=-1):
	if action==4 and furniture in [BLOOM,TABLE] and spots[furniture]!=null:
		return spots[furniture].x+.756
	if action==5 and furniture==TABLE: return spots[TABLE].x-.64

	match action:
		1: return spots[TABLE].x+.24
		2: return spots[BED].x+.68
		3: return spots[CHAIR if spots[CHAIR]!=null else BOOKS].x
		4: return spots[PLANT].x+.756
		5: return -2.25
		6:
			if spots[FIRE]!=null:
				var x=spots[FIRE].x
				return x+(1.23 if x<0 else -1.23)
	return 0.

func together():
	return clampf(spots[TABLE].x,-4.56,4.56)
