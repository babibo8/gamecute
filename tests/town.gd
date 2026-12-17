extends SceneTree

const Town=preload("res://game/town.gd")
var failures=0

func check(value,what):
	if not value:
		printerr("FAIL ",what)
		failures+=1

func _init():
	var t=Town.new()
	t.restore(ConfigFile.new())
	check(t.upgrade(1,500,1)==0 and t.upgrade(0,159,1)==0,"locks")
	for i in 3:
		var a=t.wish(i)
		t.order(i,a)
		t.observe(i,0,.1,1)
		t.observe(i,a,.04,1)
		check(t.claim(i,1)==0,"no early reward")
		t.observe(i,a,.04,1)
		t.observe(i,a,.1,1)
		check(t.stock[i]==1 and t.ready[i],"one product")
		check(t.claim(i,1)==90 and t.claim(i,1)==0 and t.decor[i]==i,"daily gift")
		check(t.upgrade(i,1000,3)==t.COSTS[i],"open")
		check(not t.start(i) and t.hire(i,i,4,1000,1,false)>0,"staff required")
		check(t.start(i) and not t.start(i) and t.stock[i]==0,"batch")
		check(t.upgrade(i,1000,3)==0 and t.collect(i,1)==0,"in progress")
	check(not t.has_mail(1,3) and t.has_mail(2,3),"new day")
	var cfg=ConfigFile.new()
	t.write(cfg)
	t=Town.new()
	t.restore(cfg)
	t.advance(1.2)
	for i in 3:
		check(t.collect(i,2)==t.PRICES[i]+3-t.Payroll.MATERIAL[i] and t.collect(i,2)==0,"settle once")
		check(t.upgrade(i,2000,3)>0 and t.upgrade(i,2000,3)>0 and t.upgrade(i,2000,3)==0,"max level")
		t.order(i,t.wish(i))
		t.observe(i,t.wish(i),.12,2)
		check(t.claim(i,2)==100,"second wish")
		t.stock[i]=4
		t.start(i)
		var expected=t.sales(i,4)+3*24-4*t.Payroll.MATERIAL[i]
		check(t.serve(i,(t.preference(i)+1)%3)==0,"no tip")
		for j in 3: check(t.serve(i,t.preference(i))==24,"tip")
		check(t.serve(i,1)==-1 and t.collect(i,2)==expected,"manual settlement")
	print("TOWN TEST failures=",failures)
	quit(failures)
