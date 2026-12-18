extends SceneTree
const Map=preload("res://game/layout.gd")
const Friends=preload("res://game/travellers.gd")
var failures=0
func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _init():
	var m=Map.new()
	var old=m.plots.duplicate(true)
	check(not m.put(Map.LIFT,m.plots[0][2]),"blocked first stop")
	check(m.put(Map.LIFT,Vector2(1324,418)),"install")
	check(m.plots.size()==old.size()+3,"3 stops")
	for z in 3:
		var j=m.station(z)
		check(j>=0 and m.blocked(Map.LIFT,m.plots[j][2],j,z)=="","legal stop")
	check(m.rewind() and m.plots==old and m.rewind(true),"undo redo link")
	m.zone=2
	check(not m.put(Map.LIFT,Vector2(236,400),m.station(1)),"no two stops in one area")
	check(m.put(Map.LIFT,Vector2(236,400),m.station(2)) and m.plots.size()==old.size()+3,"move stop")
	var single=m.plots.duplicate(true)
	m.expand()
	check(m.put(Map.LIFT,Vector2(1970,1000)) and m.station(2,1)>=0,"second line")
	var second=m.station(2,1)
	check(m.station_number(second)==1 and m.remove(second) and m.plots==single,"remove line independently")
	var f=Friends.new()
	for i in Friends.COUNT:
		var z=Friends.HOME[i]
		check(f.pet(i,1) and not f.pet(i,1) and f.pet(i,2),"daily attention")
		check(f.arrive(i,z,(z+1)%3)==20,"first trip")
		check(f.arrive(i,z,(z+2)%3)==0,"wrong origin")
		check(f.arrive(i,(z+1)%3,(z+2)%3)==40,"all stops")
		check(f.arrive(i,(z+2)%3,z)==0 and f.visited[i]==7,"no repeat pay")
	var cfg=ConfigFile.new()
	m.write(cfg)
	f.write(cfg)
	var m2=Map.new()
	m2.restore(cfg)
	var f2=Friends.new()
	f2.restore(cfg)
	check(f2.affection==f.affection and f2.visited==f.visited and f2.last_pet==f.last_pet and m2.plots==m.plots,"save")
	check(m.remove(m.station(2)) and m.plots==old and m.rewind(),"pack and undo")
	cfg.get_value("world","plots").pop_back()
	m2=Map.new()
	m2.restore(cfg)
	check(m2.plots==old,"reject partial lift")
	m.plots=old.duplicate()
	m.zone=0
	while m.plots.size()<Map.LIMIT-2: m.plots.append([22,2,Vector2(450,350)])
	check(not m.put(Map.LIFT,Vector2(1324,418)) and m.station(0)==-1,"capacity")
	print("TRANSIT TEST failures=",failures)
	quit(failures)
