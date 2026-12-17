extends SceneTree
const Layout=preload("res://game/layout.gd")
var errors=0

func verify(ok,label):
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func _init():
	var map=Layout.new()
	var original=map.plots.duplicate(true)
	for i in map.plots.size():
		var plot=map.plots[i]
		map.zone=plot[1]
		verify(map.blocked(plot[0],plot[2],i)=="","default plot "+str(i))
	map.zone=0
	verify(not map.remove(0) and not map.remove(3),"unique")
	verify(not map.put(4,Vector2(-4,190)),"out of bounds")
	verify(not map.put(0,map.plots[1][2]),"overlap")
	map.zone=2
	verify(map.put(1,Vector2(287,635),1),"relocate")
	verify(map.plots.size()==original.size() and map.plots[1][1]==2,"unique shop")
	verify(map.rewind() and map.plots==original,"undo across regions")
	verify(map.rewind(true) and map.plots[1][1]==2,"redo")
	verify(map.put(13,Vector2(1167,311)),"new")
	verify(map.remove(map.plots.size()-1),"delete")
	var cfg=ConfigFile.new()
	map.write(cfg)
	var b=Layout.new()
	b.restore(cfg)
	verify(b.plots==map.plots and b.zone==2,"save")
	cfg.set_value("world","plots",[[0],[],[],[]])
	b.restore(cfg)
	verify(b.plots==map.plots,"bad save")
	print("LAYOUT TEST failures=",errors)
	quit(errors)
