extends RefCounted

# Slots share a device but never a save file. The legacy save stays at slot 0.
const Planet=preload("res://game/planet.gd")
const COUNT=6
var root="user://"
var active=0
var rows=[]

func path(slot):
	return root.path_join("snowhouse.cfg" if slot==0 else "planet_%d.cfg"%slot)

func load_active():
	var cfg=ConfigFile.new()
	if cfg.load(root.path_join("galaxy.cfg"))==OK:
		var slot=cfg.get_value("local","active",0)
		if slot is int and slot>=0 and slot<COUNT and FileAccess.file_exists(path(slot)): active=slot
	return path(active)

func refresh(current):
	rows=[]
	for slot in COUNT:
		var profile=current
		if slot!=active:
			var cfg=ConfigFile.new()
			if cfg.load(path(slot))!=OK: continue
			profile=Planet.new()
			profile.restore(cfg)
		rows.append([slot,profile])
	rows.sort_custom(func(a,b):
		var diff=a[1].xp()-b[1].xp()
		return a[0]<b[0] if diff==0 else diff>0)

func free_slot():
	for slot in range(1,COUNT):
		if slot!=active and not FileAccess.file_exists(path(slot)): return slot
	return -1

func name_error(label,except_slot):
	if label.length()<1 or label.length()>10: return "请输入 1 到 10 个字"
	for row in rows:
		if row[0]!=except_slot and row[1].name.nocasecmp_to(label)==0: return "已经有同名星球了"
	return ""

func create(label):
	var slot=free_slot()
	if slot<0 or name_error(label,-1)!="": return -1
	var profile=Planet.new()
	profile.name=label
	var cfg=ConfigFile.new()
	profile.write(cfg)
	if cfg.save(path(slot))!=OK: return -1
	return slot

func choose(slot):
	if slot<0 or slot>=COUNT or slot==active: return false
	var cfg=ConfigFile.new()
	if cfg.load(path(slot))!=OK or not (cfg.has_section("home") or cfg.has_section("planet")): return false
	var settings=ConfigFile.new()
	settings.set_value("local","active",slot)
	return settings.save(root.path_join("galaxy.cfg"))==OK
