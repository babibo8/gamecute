extends "res://tests/land.gd"

const Save=preload("res://game/cloud_save.gd")
const Story=preload("res://game/beacon.gd")

func shot29(name):
	await g.capture("beacon_"+name)

func sign_story():
	await button("storyGo")
	await button("addStory")
	await g.get_tree().create_timer(1.85).timeout
	g.frame(2.)
	await RenderingServer.frame_post_draw
	await button("signLease")

func morning():
	await button("skipRent")
	for n in 300:
		if not g.skipping(): break
		g.advance_to_rent()
	await RenderingServer.frame_post_draw
	await button("finishMorning")

func round_trip():
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read save")
	var copy=Story.new()
	var decoded=Save.decode(JSON.parse_string(JSON.stringify(Save.encode(cfg))))
	copy.restore(g,decoded)
	return copy

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_beacon.cfg"
	var b=g.beacon
	await shot29("start")
	await button("story")
	await shot29("opening")
	await button("foldStory")
	check(round_trip().folded,"folded story saved")
	await button("story")
	await sign_story()
	await shot29("table")
	await button("storyTable")
	check(g.visit and not b.shared,"invitation is not a completed visit")
	for n in 220:
		g.advance(.003)
		if b.shared: break
	check(b.shared,"both friends reached table")
	await shot29("visit")
	await button("storyTable")
	await shot29("choice")
	await button("chooseBlue")
	check(b.shade==2,"picked moonlight")
	await morning()
	await button("story")
	await sign_story()
	await morning()
	check(g.coins==980,"gap before constellation")
	await button("storyScope")
	await button("drawStar7")
	check(not b.stars,"wrong star")
	await button("hintStar")
	for i in 3: await button("drawStar"+str(i))
	await shot29("path")
	await button("storyClose")
	check(round_trip().stars==3,"constellation survives reload")
	await button("storyScope")
	for i in [3,4]: await button("drawStar"+str(i))
	await shot29("chart")
	check(g.coins==1200 and not b.connect_star(g,4) and g.coins==1200,"one grant")
	await button("followMail")
	await button("storyGo")
	await button("renovate")
	await g.get_tree().create_timer(.85).timeout
	await button("story")
	await button("storyGo")
	await button("listing_0_0")
	await request_visit()
	await button("flatSign")
	var who=g.layout.plots[0][3][0][1]
	check(who>=0 and b.traveler==who and b.chapter(g)==Story.LIGHT,"signed neighbor")
	await button("mainHouse")
	g.frame(1.)
	await shot29("ready")
	await button("storyRoof")
	await shot29("neighbor")
	await button("storyGo")
	await shot29("night")
	await button("storyClose")
	await g.get_tree().create_timer(1.).timeout
	await shot29("home")
	check(b.lit_day==g.day and round_trip().chapter(g)==Story.HOME,"permanent light")
	await button("story")
	check(ui.panel==ui.POST and b.replies[g.friends.HOME[who]]==who,"letter from resident")
	await shot29("letter")
	await button("replyZone"+str((g.friends.HOME[who]+1)%3))
	await shot29("missing")
	await button("replayLight")
	check(ui.panel==ui.CELEBRATION and g.coins==0,"replay without payout")
	await button("storyClose")
	var old=Story.new()
	old.restore(g,ConfigFile.new())
	check(old.traveler==who and old.chapter(g)==Story.TEA,"old save credits existing renter")
	old.meet(g)
	old.choose(g,1)
	check(old.shade==1 and old.chapter(g)==Story.CHART,"other shade")
	g.visiting=true
	check(not old.connect_star(g,0),"visit read only")
	g.visiting=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("BEACON TEST failures=",issues)
	g.get_tree().quit(issues)
