extends "res://tests/world.gd"

const Rail=preload("res://game/railway.gd")
const Save=preload("res://game/cloud_save.gd")

func button(id):
	# Advance past the page guard for deliberate taps. Use tap() for accidental repeats.
	ui.tick=maxf(ui.tick,ui.rail_guard+.01)
	await super.button(id)

func back(right=false):
	var e
	if right:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT
	else:
		e=InputEventKey.new()
		e.keycode=KEY_ESCAPE
	e.pressed=true
	g._input(e)
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw

func check_boards():
	var legacy=Rail.new()
	var cfg=ConfigFile.new()
	legacy.write(cfg)
	cfg.erase_section_key("railway","pearl")
	cfg.erase_section_key("railway","pattern")
	cfg.set_value("railway","folded",true)
	legacy.restore(g,cfg)
	check(legacy.folded and not legacy.pearl and legacy.pattern==0,"v0.30 save")
	for shape in 2:
		for help in [1,2]:
			var board=Rail.new()
			board.pattern=shape
			board.turns=[1,2,3,1,3,1,3,2,1]
			board.stage=Rail.STORM
			board.answer(g,help)
			for i in 28:
				if board.solved(): break
				board.rotate(g,board.hint())
			check(board.solved() and board.connected()==Rail.PATHS[shape],"solvable track")

func round_trip():
	g.save()
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK,"read planet")
	var copy=Rail.new()
	copy.restore(g,Save.decode(JSON.parse_string(JSON.stringify(Save.encode(cfg)))))
	for k in Rail.KEYS: check(copy.get(k)==g.railway.get(k),"save "+k)
	return copy

func run(home):
	g=home
	ui=g.ui
	g.set_process(false)
	g.set_process_input(false)
	g.chimes.muted=true
	g.save_path=g.galaxy.root+"_railway.cfg"
	var r=g.railway
	await RenderingServer.frame_post_draw
	check(not ui.buttons.has("railEnter"),"first volume gate")
	for i in [1,2]:
		g.floors+=1
		g.add_floor(i)
		g.invite()
	g.roof.position.y=g.H*3
	g.frame(1.)
	g.beacon.shared=true
	g.beacon.shade=1
	g.beacon.stars=5
	g.beacon.welcome(1)
	g.beacon.lit_day=1
	check_boards()
	r.restore(g,ConfigFile.new())
	await g.capture("rail_home")
	await button("railEnter")
	await g.capture("rail_start")
	check(not g.get_tree().auto_accept_quit,"mixer can drain on close")
	check(not ui.scenery.tide.playing and not ui.scenery.whoosh.playing,"rail scene respects muted sound")
	await button("railBegin")
	await g.capture("rail_station")
	await button("inspectRail2")
	await button("railFold")
	check(round_trip().folded and r.incidents[0]!=r.incidents[1],"draw persists")
	await button("railEnter")
	await button("inspectRail0")
	await button("inspectRail1")
	await button("railNext")
	await g.capture("rail_whale")
	await button("railHeart")
	for n in 90:
		if ui.playback<0.: break
		ui._process(.05)
	check(ui.played==4 and ui.playback<0.,"played all notes before input")
	await RenderingServer.frame_post_draw
	await button("railHelp")
	await button("piano"+str((r.melody[0]+1)%3))
	check(not r.echo,"wrong key")
	await g.capture("rail_song")
	for i in 4:
		await button("piano"+str(r.melody[i]))
		if i==1: round_trip()
	await button("railNext")
	var draw=r.incidents.duplicate()
	for i in 6:
		r.incidents=[i,(i+1)%6]
		await g.capture("rail_event"+str(i))
	r.incidents=draw
	await button("railAid")
	await g.capture("rail_reef")
	await tap(Vector2(621,282))
	check(ui.dive_goal==Vector2(621,282),"tap uses event coordinates")
	for j in [1,0,2]:
		await button("diveTo"+str(j))
		if j==0:
			for n in 16: ui._process(.05)
			check(ui.west and ui.drift.x<0,"turn and swim left")
			await g.capture("rail_swim")
		for n in 75: ui._process(.05)
		await RenderingServer.frame_post_draw
		check(r.cargo&(1<<j),"found "+str(j))
	await g.capture("rail_treasure")
	await button("railChest")
	for n in 70: ui._process(.05)
	check(r.pearl and round_trip().pearl and r.warmth()==2,"optional pearl survives reload")
	await RenderingServer.frame_post_draw
	await button("railNext")
	await g.capture("rail_seal")
	await button("railHeart")
	await tap(Vector2(1140,657))
	check(r.stage==Rail.STORM and r.answers[3]==0,"same-position double tap cannot decide event")
	await button("railAid")
	await button("railHelp")
	await g.capture("rail_track")
	for n in 24:
		if r.solved(): break
		await button("trackPiece"+str(r.hint()))
	check(r.solved(),"connected")
	await button("railNext")
	await g.capture("rail_narwhal")
	await button("railHeart")
	await tap(Vector2(1140,657))
	check(r.stage==Rail.ROUTE and not ui.pending_route,"no accidental route selection")
	await g.capture("rail_choice")
	await button("railRoute3")
	check(r.ending==0 and ui.pending_route==3,"route requires confirmation")
	await g.capture("rail_confirm")
	await back(true)
	check(ui.panel==ui.RAIL_VIEW and not ui.pending_route,"right click cancels route selection")
	await button("railRoute3")
	await button("railConfirm")
	ui.story_begin=ui.tick-3.9
	await g.capture("rail_final")
	var balance=g.coins
	await button("railPay")
	check(not r.dispatch(g) and g.coins==balance+45,"daily payout")
	round_trip()
	for route in [1,2]:
		await button("railReplay")
		await button("railYes")
		round_trip()
		r.begin(g)
		for i in 3: r.find_item(g,i)
		r.proceed(g)
		r.answer(g,2)
		for key in r.melody: r.sing(g,key)
		r.proceed(g)
		r.answer(g,1)
		for i in 3: r.find_item(g,i)
		r.proceed(g)
		r.answer(g,2)
		r.answer(g,1)
		for n in 24:
			if r.solved(): break
			r.rotate(g,r.hint())
		r.proceed(g)
		r.answer(g,2)
		r.finish(g,3)
		check(r.stage==Rail.ROUTE,"secret route gated")
		await RenderingServer.frame_post_draw
		await button("railRoute"+str(route))
		await button("railConfirm")
		check(r.ending==route and not r.dispatch(g),"no duplicate reward on replay")
		g.day+=1
		g.pets[0].needs.z=80.
		check(r.dispatch(g) and g.pets[0].needs.z==(92. if route==2 else 80.),"tomorrow's train")
		round_trip()
	check(r.album==7 and g.coins==balance+135,"all three endings")
	check(g.ties.level(4,5)==2 and g.ties.level(5,12)==2,"companions remember helping, once per day")
	for j in 3:
		await button("railLetter"+str(j))
		check(ui.rail_letter==j and ui.buttons.size()==1,"read collected letter")
		await g.capture("rail_letter"+str(j))
		if j==0: await back()
		elif j==1: await back(true)
		else: await button("railPutAway")
		check(ui.panel==ui.RAIL_VIEW and ui.rail_letter==-1,"return to platform")
	await button("railReplay")
	await back()
	check(not ui.confirm_trip and ui.panel==ui.RAIL_VIEW,"cancel replay")
	await back()
	check(ui.panel=="" and not ui.scenery.visible,"leave rail scene")
	check(g.get_tree().auto_accept_quit,"normal quit behavior restored at home")
	check(r.ending==2 and not r.dispatch(g),"memories do not change route or payout")
	g.visiting=true
	g.day+=1
	check(not r.dispatch(g),"visit read only")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("RAILWAY TEST failures=",issues)
	g.get_tree().quit(issues)
