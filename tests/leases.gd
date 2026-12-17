extends SceneTree
const Leases=preload("res://game/leases.gd")
var errors=0
func check(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func _init():
	var a=Leases.new()
	a.restore(ConfigFile.new(),3,7,13.)
	check(a.income(3)==340 and a.collect(7,3)==0,"existing residents after dawn")
	check(not a.sign(1,130,7,0,7,13.),"over budget")
	check(not a.sign(0,80,9,0,7,13.),"invalid term")
	check(a.sign(1,125,7,0,7,13.) and a.first_day[1]==8,"preferred length")
	check(not a.sign(1,110,3,0,7,13.),"no overwrite")
	check(a.sign(2,170,3,0,7,13.),"short stay")
	for d in range(8,11):
		check(a.collect(d,3)==375 and a.collect(d,3)==0,"one receipt per dawn")
	check(a.income(3)==205 and a.pending(3),"expired")
	var cfg=ConfigFile.new()
	a.write(cfg)
	var b=Leases.new()
	b.restore(cfg,3,10,6.)
	check(b.remaining==[-1,4,0] and b.rate==a.rate and b.collect(10,3)==0,"reload")
	check(b.collect(11,3)==205,"expired room paused")
	check(b.sign(2,175,3,1,12,5.99) and b.first_day[2]==12,"renew before dawn")
	check(b.collect(12,3)==380,"renewal payment")
	check(b.sign(0,95,14,0,12,6.) and b.first_day[0]==13,"renew from next dawn")
	check(b.collect(12,3)==0,"no duplicate on renewal")
	for d in range(13,27): b.collect(d,3)
	check(b.income(3)==0 and b.remaining==[0,0,0],"all terms end")
	cfg.set_value("leases","1",[900,7,8,7])
	var c=Leases.new()
	c.restore(cfg,3,10,6.)
	check(c.rate[1]==110 and c.remaining[1]==-1,"malformed row")
	print("LEASE TEST failures=",errors)
	quit(errors)
