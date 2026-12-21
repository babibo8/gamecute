extends "res://game/beacon_ui.gd"

const Rail=preload("res://game/railway.gd")
const Sea=preload("res://game/rail_sea.gd")
const CHEST=Vector2(1240,438)
const ITEMS=["邮袋","钥匙","值班簿"]
var scenery
var caught=-1
var caught_at=-1.
var caught_from=Vector2.ZERO
var cheer_start=-10.
var rail_sounded=false
const ENGINE=preload("res://assets/rail/train.png")
const RAIL_VIEW="消失的海底列车"
const SEA=Color("103950")
const FOAM=Color("a1f4dc")
const STOPS=[Vector2(166,382),Vector2(1322,166),Vector2(1307,381)]
const TREASURE=[Vector2(403,243),Vector2(764,479),Vector2(1127,259)]
const TONES=[392,494,587]
const NOTES=["低音","中音","高音"]
const DISCOVERY=["票根上写着「鲸歌号」，背面还有四个音符。","钟停在了末班车离站的那一刻。","珍珠里传出一阵断断续续的鲸歌。"]
var rail_note=""
var playback=-1.
var played=0
var note_lit=-1
var lit_until=0.
var pending_route=0
var rail_guard=-1.
var last_press=Vector2.ZERO
var confirm_trip=false
var rail_letter=-1
var train_left=-10.
var diver=Vector2.ZERO
var dive_goal=Vector2.ZERO
var drift=Vector2.ZERO
var turning=0.
var west=false
var strokes=0.
var wake=[]

func bar():
	super.bar()
	var r=g.railway
	if not r.ready(g) or g.building or watch_id>=0: return
	var title="第二卷 · 消失的海底列车"
	if r.stage==Rail.RETURNED and g.trains.built:
		title="鲸歌号 · 通车来信"
	elif r.stage==Rail.RETURNED:
		title=Rail.ROUTES[r.ending-1]+(" · 今日可发车" if r.paid<g.day else " · 已发车")
	var w=61 if r.folded else 301
	var hot=target("railEnter",26,166,w,54)
	rect(26,166,w,54,24,TEAL if hot else SEA,FOAM,2,4)
	for j in 3:
		var p=Vector2(43+j*10,195-4*sin(tick*2+j))
		draw_arc(p,4.+j,0,TAU,24,FOAM,2.,true)
	if not r.folded: word(83,193,235,title,18,FACE,HORIZONTAL_ALIGNMENT_LEFT)

func panel_bounds():
	if panel==RAIL_VIEW: return Rect2(0,0,1440,810)
	return super.panel_bounds()

func rail_input(e):
	var keyboard=e is InputEventKey and e.pressed and not e.echo
	var mouse=e is InputEventMouseButton and e.pressed
	if (keyboard and e.keycode==KEY_ESCAPE) or (mouse and e.button_index==MOUSE_BUTTON_RIGHT):
		if rail_letter>=0: act("railPutAway")
		elif confirm_trip or pending_route: act("railCancel")
		else: act("railHome")
		buttons.clear()
		return
	if not mouse or e.button_index!=MOUSE_BUTTON_LEFT: return
	var id=at(e.position)
	if not id: return
	# Only guard presses across a page change. Fast puzzle taps remain usable.
	if tick<rail_guard and (e.double_click or last_press.distance_to(e.position)<82.): return
	if id=="diveFree":
		aim_dive(e.position)
		return
	var before=[g.railway.stage,rail_letter,confirm_trip,pending_route]
	act(id)
	if before!=[g.railway.stage,rail_letter,confirm_trip,pending_route] or panel!=RAIL_VIEW:
		buttons.clear()
		rail_guard=tick+.42
		last_press=e.position

func rail_open():
	if not scenery:
		scenery=Sea.new()
		add_child(scenery)
	pending_route=0
	caught=-1
	cheer_start=-10.
	rail_sounded=false
	open_story(RAIL_VIEW)
	rail_note=""
	playback=-1.
	played=0
	note_lit=-1
	confirm_trip=false
	rail_letter=-1
	train_left=-10.
	var r=g.railway
	scenery.whoosh.stop()
	if not g.chimes.muted:
		if r.stage in [Rail.WHALE,Rail.CURRENT,Rail.NARWHAL]: scenery.cue(false)
		if r.stage==Rail.RETURNED: scenery.cue(true)
	if r.stage==Rail.ECHO and r.echo<4: playback=tick+.6
	if r.stage==Rail.TRACK: pointing=r.answers[2]==2
	if r.stage in [Rail.DIVE,Rail.TRACK]:
		var slot=0 if r.stage==Rail.DIVE else 1
		var incident=r.incidents[slot]
		var result=Rail.AFTERMATH[incident][r.answers[1+slot*2]-1]
		if r.stage==Rail.DIVE and not r.cargo: rail_note=result+"  点发光的物品打捞。"
		if r.stage==Rail.TRACK and not r.solved(): rail_note=result
	if r.stage==Rail.DIVE:
		diver=Vector2(172,394)
		dive_goal=diver
		drift=Vector2.ZERO
		west=false
		turning=0.
		strokes=0.
		wake.clear()

func act(id):
	if id=="railEnter" and panel=="" and g.railway.ready(g):
		rail_open()
		buttons.clear()
		return
	if panel!=RAIL_VIEW:
		super.act(id)
		return
	var r=g.railway
	var before=r.stage
	match id:
		"railHome": panel=""
		"railChest": dive_goal=CHEST
		"railPutAway": rail_letter=-1
		"railFold":
			r.folded=not r.folded
			g.save()
			panel=""
		"railBegin": r.begin(g)
		"railNext": r.proceed(g)
		"railHeart","railAid": r.answer(g,1 if id=="railHeart" else 2)
		"railHelp": pointing=not pointing
		"listen":
			played=0
			playback=tick+.25
			rail_note=""
		"railPay":
			if r.dispatch(g):
				train_left=tick
				g.chimes.ding([392,494,587,784])
		"railReplay": confirm_trip=true
		"railCancel":
			confirm_trip=false
			pending_route=0
		"railConfirm":
			if pending_route: r.finish(g,pending_route)
		"railYes":
			if confirm_trip: r.replay(g)
		_:
			var i=int(id.right(1))
			if id.begins_with("railLetter") and r.album&(1<<i):
				rail_letter=i
				g.chimes.ding([494,659])
			elif id.begins_with("inspectRail"):
				r.find_item(g,i)
				rail_note=DISCOVERY[i]
				cheer_start=tick
				g.chimes.ding([TONES[i],784])
			elif id.begins_with("piano") and playback<0.:
				rail_tone(i)
				rail_note="" if r.sing(g,i) else "再试一下，已经唱过的音会保留。"
			elif id.begins_with("diveTo"): dive_goal=TREASURE[i]
			elif id=="diveFree": aim_dive(pointer)
			elif id.begins_with("trackPiece"):
				r.rotate(g,i)
				rail_note=""
				g.chimes.ding([784,988] if r.solved() else [330])
			elif id.begins_with("railRoute"): pending_route=i
	if panel!=RAIL_VIEW: scenery.leave()
	if before!=r.stage:
		rail_open()
		g.chimes.ding([494,587,784] if r.stage==Rail.RETURNED else [392,494])

func aim_dive(pos):
	dive_goal=Vector2(clampf(pos.x,105.,1335.),clampf(pos.y,165.,493.))

func rail_tone(i):
	note_lit=i
	lit_until=tick+.36
	g.chimes.ding([TONES[i]])

func _process(dt):
	super._process(dt)
	if panel!=RAIL_VIEW:
		if scenery: scenery.leave()
		return
	var r=g.railway
	var departure=tick-maxf(story_begin+3.75,train_left) if train_left>=0. else -1.
	if departure>=0. and not rail_sounded:
		rail_sounded=true
		if not g.chimes.muted: scenery.cue(true)
	scenery.frame(r.stage,tick,tick-story_begin,diver,departure,g.chimes.muted)
	if playback>=0. and tick>=playback:
		if played==4: playback=-1.
		else:
			rail_tone(r.melody[played])
			played+=1
			playback=tick+.64
	if r.stage!=Rail.DIVE: return
	var steps=maxi(1,ceili(dt*90.))
	for i in steps: swim(dt/steps)
	wake.push_front(diver)
	if wake.size()>28: wake.pop_back()

func swim(dt):
	var r=g.railway
	var delta=dive_goal-diver
	var reverse=absf(delta.x)>16. and west!=(delta.x<0.)
	var aim=Vector2.ZERO if reverse else delta.limit_length(110.)*3.8
	# The cross-current recedes as the seal brakes and reaches for an object.
	if not reverse:
		aim.y+=sin(diver.x*.008+tick*1.7)*65.*smoothstep(85.,280.,delta.length())
	drift=drift.move_toward(aim,dt*1060.)
	diver=(diver+dt*drift).clamp(Vector2(95,150),Vector2(1345,504))
	if reverse and drift.length()<12.:
		turning=move_toward(turning,0.,dt*4.8)
		if turning==0.: west=not west
	else:
		turning=move_toward(turning,1. if delta.length()>12. or drift.length()>32. else 0.,dt*4.8)
	strokes+=dt*(.6+drift.length()*.0015)
	if tick-caught_at<.62 or drift.length()>270.: return
	if r.cargo and not r.pearl and diver.distance_to(CHEST)<60.:
		r.salvage(g)
		catch_item(3,CHEST)
		rail_note="蓝鲸糖帮忙打开了宝箱！找到回声珍珠，共鸣 +1。"
		g.chimes.ding([494,587,784,988])
		return
	for j in 3:
		if r.cargo&(1<<j) or diver.distance_to(TREASURE[j])>(95. if r.answers[1]==2 else 52.): continue
		r.find_item(g,j)
		catch_item(j,TREASURE[j])
		rail_note=["找到了邮袋，里面有一封写给雪团的信。","找到了旧站的道岔钥匙。","找到了星汐的值班簿。"][j]
		g.chimes.ding([TONES[j],784])

func catch_item(j,pos):
	caught=j
	caught_from=pos
	caught_at=tick

func _draw():
	if panel!=RAIL_VIEW:
		super._draw()
		return
	buttons.clear()
	var r=g.railway
	var t=tick-story_begin
	var deep=r.stage in [Rail.CURRENT,Rail.DIVE,Rail.SEAL,Rail.STORM,Rail.TRACK,Rail.NARWHAL]
	if not scenery.visible: scenery.frame(r.stage,tick,t,diver,-1.,g.chimes.muted)
	if r.stage==Rail.RETURNED:
		draw_rect(Rect2(0,0,1440,810),[Color("ffad5714"),Color("fd837622"),Color("20154d68")][r.ending-1])
		draw_express(t)
	for i in 43:
		var y=625.-fposmod(73.*i+tick*(12.+i%7*5.),650.)
		var p=Vector2(36.+(i*211)%1370+11.*sin(.018*y+i),y)
		if not deep and (p.x<274 or p.x>1180 or y>446): continue
		draw_arc(p,2.+i%6,0,TAU,20,Color(FOAM,.36),1.4,true)
		dot(p.x-1,p.y-1-i%3,1.2,Color(WHITE,.7))
	button("railHome",30,25,143,49,"‹  回公寓",FACE,INK,19)
	button("railFold",185,25,130,49,"展开入口" if r.folded else "收起入口",SEA,FACE,17)
	rect(492,22,456,58,28,SEA,PAPER_GOLD,2,7)
	word(498,51,444,"第 二 卷    ·    "+RAIL_VIEW,25,FACE)
	rect(1120,25,290,49,24,SEA,FOAM,2,5)
	word(1122,49,286,"共鸣  %d     ·     结局  %d / 3"%[r.warmth(),bit_count3(r.album)],19,FACE)
	rect(74,606,1292,178,32,FACE,GOLD,3,9)
	match r.stage:
		Rail.ARRIVAL:
			rail_actor(4,695,523,462,"lantern")
			rail_text("来自珊瑚海的求助","房东，你点亮的星灯照到了海底。可鲸歌号的站台还是空的。","那晚发生了什么？旅途里攒下 3 点共鸣，还能开启夜航。")
			button("railBegin",992,665,320,64,"和蓝鲸糖一起找线索",TEAL,WHITE)
		Rail.SEARCH:
			var walk=Crew.patrol(4,t,342.)
			if tick-cheer_start<1.35:
				var u=(tick-cheer_start)/1.35
				var anchor=Crew.patrol(4,cheer_start-story_begin,342.)[1]
				walk=[Crew.cycle(4,"cheer",u),lerpf(anchor,walk[1],smoothstep(.5,1.,u)),false,0.]
			shadow_at(Vector2(695+walk[1],564),104.)
			paint_actor(walk[0],Vector2(695+walk[1]+walk[3]*342.,480+5*sin(t*1.8)),342.,walk[2])
			for i in 3:
				if not r.clues&(1<<i): beacon_ring("inspectRail"+str(i),STOPS[i],i)
			rail_text("空站台     %d / 3"%bit_count3(r.clues),rail_note if rail_note else "站台上还有一些微弱的光。","把三条线索放在一起，就能试着唤醒旧车站。" if r.clues==7 else "点一点发光的地方，看看留下了什么。")
			if r.clues==7: rail_next("听蓝鲸糖说")
		Rail.WHALE,Rail.SEAL,Rail.NARWHAL:
			var k=[Rail.WHALE,Rail.SEAL,Rail.NARWHAL].find(r.stage)
			var tale=Rail.TALES[k]
			rail_actor(Rail.CAST[k],712,518 if k==0 else 550,494,["lantern","book","checkin"][k])
			rail_text(tale[0],tale[1],tale[2])
			rail_choices(tale[3],tale[4])
		Rail.CURRENT,Rail.STORM:
			var first=r.stage==Rail.CURRENT
			var incident=r.incidents[0 if first else 1]
			var event=Rail.INCIDENTS[incident]
			rail_actor(5 if first else 12,510,512,424,"lantern")
			draw_encounter(incident,t)
			var tip="陪伴能增进蓝鲸糖和雪团的友谊，借力能扩大打捞范围。" if first else "陪伴能增进雪团和星汐的友谊，借力能校正三块轨道。"
			rail_text("旅途偶遇    ·    "+event[0],event[1],tip)
			rail_choices(event[2],event[3]+"   ·   借力")
		Rail.ECHO: draw_melody(r)
		Rail.DIVE: draw_dive(r)
		Rail.TRACK: draw_track(r)
		Rail.ROUTE:
			draw_friends()
			if pending_route:
				var names=["送邻居们去赶集，每次收入 55 金币。","给主楼住户送信，每次收入 35 金币，心情 +12。","陪鲸群穿越夜海，每次收入 45 金币。"]
				if g.trains.built: names=Rail.RESULT
				rail_text("开通"+Rail.ROUTES[pending_route-1]+"？",names[pending_route-1],"确认后会记录本次结局。重玩第二卷可以选择其他航线。")
				button("railCancel",958,668,158,56,"再想想",HONEY,INK)
				button("railConfirm",1134,668,183,56,"确认通车",TEAL,WHITE)
				return
			rail_text("最后一页值班簿","广播传遍了每一座小站。雪团听见了姐姐的回音。" if r.answers[4]==2 else "星汐在海图上，给睡着的小鲸鱼画了一条回家的路。","通车后恢复铁路局的自动班次，按实际客流结算。" if g.trains.built else "选一条航线。每个游戏日可以手动发车一次，重玩保留已收集的结局。")
			for j in 3:
				var label=["珍珠快线   +55 金币","潮汐邮局   +35 金币，心情 +12","鲸歌夜航   +45 金币"][j]
				if g.trains.built: label=Rail.ROUTES[j]
				if j==2 and r.warmth()<3: word(942,746,384,"鲸歌夜航  ·  需要 3 点共鸣",19,BROWN)
				else: button("railRoute"+str(j+1),942,621+51*j,384,43,label,SEA if j==2 else TEAL,WHITE,18)
		Rail.RETURNED: draw_ending(r)
	if rail_letter>=0: read_rail_letter(rail_letter)
	if r.stage==Rail.DIVE and (r.cargo!=7 or not r.pearl): target("diveFree",0,92,1440,507)

func bit_count3(bits):
	return (bits&1)+((bits>>1)&1)+((bits>>2)&1)

func rail_actor(i,x,y,size,clip):
	var elapsed=tick-story_begin
	var foot=Vector2(x,y+5.*sin(tick*1.7+i))
	var talk=g.railway.stage in [Rail.WHALE,Rail.SEAL,Rail.NARWHAL]
	if talk:
		var push=smoothstep(0.,2.4,elapsed)
		size*=.96+.15*push
		foot.y+=10.*sin(PI*push)
		# A hesitant dip, then lift the keepsake and wait for the landlord.
		foot.x+=8.*sin(PI*push)
		foot.y-=6.*smoothstep(.1,.65,elapsed)*smoothstep(.1,.55,1.-push)
	if g.railway.stage==Rail.RETURNED and train_left>=0. and tick>maxf(story_begin+3.75,train_left):
		clip="cheer"
		elapsed=tick-maxf(story_begin+3.75,train_left)+.16*(i%3)
	shadow_at(Vector2(x,y+4.),size*.28)
	var phase=elapsed*Crew.TEMPO[i]*.37
	var tex
	if talk:
		var beat=fposmod(elapsed,7.6)
		# The baked lids close near phase .5. Hold before and after that beat,
		# then pass through it at normal speed while keeping the prop in hand.
		var pause=[1.4,2.1,1.7][Rail.CAST.find(i)]
		var pose=.31*smoothstep(0.,pause,beat)
		pose+=.38*smoothstep(pause+.6,pause+1.19,beat)
		pose+=.31*smoothstep(pause+1.9,6.9,beat)
		tex=Crew.frame(i,clip,roundi(pose*(Crew.COUNTS[clip]-1)))
	elif clip=="cheer":
		var beat=fposmod(phase,2.8)
		tex=Crew.cycle(i,clip,beat) if beat<1. else Crew.resting(i,elapsed)
	else: tex=Crew.cycle(i,clip,phase)
	paint_actor(tex,foot+Vector2(0.,(.5-Crew.FEET[i])*size),size)

func draw_friends():
	for j in 3: rail_actor(Rail.CAST[j],438+j*288-scenery.camera*1.45,536 if not j else 565,345.,["lantern","book","cheer"][j])

func rail_text(title,a,b):
	word(119,645,795,title,26,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	word(119,698,799,a,22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(119,742,799,b,21,INK,HORIZONTAL_ALIGNMENT_LEFT)

func rail_next(label):
	button("railNext",1008,665,289,62,label+"   ›",TEAL,WHITE)

func rail_choices(heart,aid):
	button("railHeart",959,630,363,54,heart+"   ·   共鸣 +1",TEAL,WHITE,19)
	button("railAid",959,700,363,54,aid,HONEY,INK,19)

func beacon_ring(id,p,i):
	var hot=target(id,p.x-52,p.y-52,104,104)
	var rad=36.+5.*sin(tick*2.6+i)
	draw_arc(p,rad+7.,0,TAU,64,Color(PAPER_GOLD,.55),2.,true)
	draw_arc(p,rad,0,TAU,64,WHITE if hot else PAPER_GOLD,3.,true)
	sparkle(p.x,p.y,23 if hot else 16,PAPER_GOLD)

func draw_melody(r):
	rail_actor(4,720,346,331.,"cheer" if r.echo==4 else "lantern")
	for j in 4:
		var done=j<r.echo
		var hint=j==r.echo and (pointing or r.answers[0]==2)
		var text=NOTES[r.melody[j]] if hint or done else "·"
		rect(551+j*88,408,74,46,20,TEAL if done else SEA,PAPER_GOLD if hint else FOAM,2)
		word(551+j*88,431,74,text,19,FACE)
	if r.echo<4:
		for i in 3:
			var lit=note_lit==i and tick<lit_until
			var x=414+i*210
			if playback<0.: button("piano"+str(i),x,491,192,67,NOTES[i],PAPER_GOLD if lit else FACE)
			else:
				rect(x,491,192,67,24,PAPER_GOLD if lit else SEA,FOAM,2)
				word(x,524,192,NOTES[i],21,INK if lit else WHITE)
		rail_text("鲸歌回声    %d / 4"%r.echo,"先听四声汽笛，看亮起的琴键，再按顺序唱回来。" if not rail_note else rail_note,"正在演奏…" if playback>=0. else "不方便听声音时，打开提示就能看见下一个音。")
		if playback<0.:
			button("listen",944,666,174,59,"再听一次",TEAL,WHITE)
			if r.answers[0]!=2: button("railHelp",1134,666,177,59,"收起提示" if pointing else "音阶提示",HONEY,INK)
	else:
		rail_text("鲸歌回声    4 / 4","最后一声汽笛刚落，远处就有鲸群把那四个音唱了回来。","旧隧道开了。雪团正提着邮袋，等我们一起下潜。")
		rail_next("游进珊瑚海")

func draw_dive(r):
	for j in 3:
		if r.cargo&(1<<j): continue
		var p=TREASURE[j]
		var hot=target("diveTo"+str(j),p.x-55,p.y-48,110,132)
		var center=p+Vector2(0,4.*sin(2.*tick+j))
		var rad=43.+3.*sin(tick*2.6+j)
		dot(p.x,p.y,rad,Color("083451cf"))
		draw_arc(p,rad,0,TAU,48,WHITE if hot else PAPER_GOLD,3.,true)
		draw_salvage(j,center,1.)
		sparkle(p.x+32,p.y-28,7.+3.*sin(tick*3.+j),FACE)
		rect(p.x-47,p.y+47,94,33,15,SEA)
		word(p.x-47,p.y+63,94,ITEMS[j],17,FACE)
	if r.cargo and not r.pearl:
		var over=target("railChest",CHEST.x-54,CHEST.y-57,108,110)
		draw_salvage(3,CHEST,1.15 if over else 1.)
		sparkle(CHEST.x+17,CHEST.y-34,10.+3.*sin(tick*3.),PAPER_GOLD)
	# Blue Whale leads the way to the chest once the first item is found.
	if r.cargo:
		var elapsed=tick-story_begin
		var pos=Vector2(1310.+sin(elapsed*1.6)*13.,325.+cos(elapsed*2.)*10.)
		paint_actor(Crew.resting(4,tick),pos,174.)
	for j in range(3,wake.size(),4):
		var pos=wake[j]+Vector2(0.,-j*1.5+5.*sin(j+tick))
		draw_arc(pos,2.+j*.26,0.,TAU,20,Color(FOAM,.65-j*.02),1.9,true)
	var side=-1. if west else 1.
	var idx=roundi(turning*4.)
	var tex=Crew.frame(5,"turn",idx)
	var pivot=Crew.turn_shift(5,idx)
	if turning>=1.: tex=Crew.cycle(5,"move",strokes)
	elif turning<=0.: tex=Crew.resting(5,tick)
	var size=217.+diver.y*.12
	var age=tick-caught_at
	var touch=caught>=0 and age<1.15
	var lift=sin(PI*age/1.15) if touch else 0.
	var body=diver+Vector2(0,5.*sin(2.*tick)-13.*lift)
	if touch and turning<=0.: tex=Crew.cycle(5,"cheer",age/1.15)
	draw_set_transform(body,drift.y*.0011*side*turning)
	draw_texture_rect(tex,Rect2((-.5-side*pivot)*size,-.5*size,side*size,size),false)
	draw_set_transform(Vector2.ZERO)
	if touch:
		var hand=body+Vector2(0,36.-18.*lift)
		var src=caught_from.lerp(hand,smoothstep(0.,.39,age))
		var shrink=smoothstep(.76,1.15,age)
		if caught==3:
			dot(src.x,src.y,20.*(1.-shrink),FOAM)
			sparkle(src.x,src.y,14.*(1.-shrink)+1.,WHITE)
		else: draw_salvage(caught,src,1.-shrink*.99)
		for j in 7:
			var p=src+Vector2.from_angle(j*TAU/7.)*(26.+age*45.)
			sparkle(p.x,p.y,1.+5.*lift,PAPER_GOLD)
	var tip="借来的工具能捞到更远的物品。" if r.answers[1]==2 else "点击海水自由游动，途中也能随时转向。"
	if r.cargo and not r.pearl: tip="蓝鲸糖在隧道旁发现了宝箱。一起去看看？"
	if r.pearl: tip="回声珍珠已收好，夜航所需的共鸣多了 1 点。"
	rail_text("隧道寻物    %d / 3"%bit_count3(r.cargo),rail_note if rail_note else "点击海水让雪团游过去，靠近发光的物品就能打捞。",tip)
	if r.cargo==7: rail_next("拆开雪团的信")

func draw_salvage(j,p,s):
	draw_set_transform(p,.09*sin(tick*1.6+j),Vector2.ONE*s)
	match j:
		0:
			draw_arc(Vector2(0,-9),14,PI,TAU,26,GOLD,5.,true)
			rect(-25,-13,50,36,9,Color("ae5038"),PAPER_GOLD,2)
			rect(-18,-7,36,23,3,FACE)
			for side in [-1,1]: line(17*side,-6,0,8,GOLD,2.)
			dot(0,6,5,CORAL)
		1:
			line(-10,10,20,-20,INK,11.)
			line(-10,10,20,-20,PAPER_GOLD,7.)
			for d in [13,20]: line(d,-d,d+7,-d+7,PAPER_GOLD,5.)
			draw_arc(Vector2(-13,13),11,0,TAU,32,PAPER_GOLD,6.,true)
			draw_arc(Vector2(-13,13),11,PI,1.7*PI,18,WHITE,2.,true)
		2:
			rect(-20,-24,40,50,5,FACE,GOLD,2)
			rect(-20,-27,40,48,5,TEAL,PAPER_GOLD,2)
			line(-12,-25,-12,18,GOLD,3.)
			sparkle(4,-4,12,PAPER_GOLD)
		3:
			rect(-36,-23,72,51,10,INK,GOLD,3,6)
			rect(-33,-21,66,19,7,Color("b45e36"),PAPER_GOLD,2)
			for x in [-23,23]: line(x,-18,x,25,GOLD,5.)
			rect(-9,-8,18,19,4,PAPER_GOLD)
			dot(0,0,4,INK)
	draw_set_transform(Vector2.ZERO)

func draw_track(r):
	var path=r.connected()
	var help=r.hint() if pointing else -1
	rail_actor(12,292,530,364.,"cheer" if r.solved() else "lantern")
	rect(485,104,470,471,34,SEA,PAPER_GOLD,3,9)
	for j in 9:
		var x=506+144*(j%3)
		var y=125+144*floori(j/3.)
		var hot=not r.solved() and target("trackPiece"+str(j),x,y,140,140)
		var c=Color("276a74") if j in path else Color("22485e")
		rect(x,y,140,140,19,c.lightened(.15) if hot else c,PAPER_GOLD if j==help else Color("538798"),5 if j==help else 1)
		var center=Vector2(x+70,y+70)
		for k in 4:
			if not r.mask(j)&(1<<k): continue
			var end=center+[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][k]*72.
			draw_line(center,end,SEA,26.,true)
		var light=PAPER_GOLD if j in path else FOAM
		for k in 4:
			if r.mask(j)&(1<<k):
				var end=center+[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][k]*72.
				draw_line(center,end,light,12.,true)
		dot(center.x,center.y,11,light)
		dot(center.x,center.y,5,WHITE)
	for j in 2:
		var x=375+595*j
		rect(x,169+j*288,96,50,20,SEA,PAPER_GOLD,2)
		word(x,194+j*288,96,["入口 ›","› 出口"][j],19,FACE)
	rail_text("复原道岔    %d / 9"%path.size(),"金色光一路延伸，旧隧道亮了起来！" if r.solved() else "点方块旋转轨道，让金线从左上穿过九块轨道，通向右下。","道岔的另一边，星汐举起了一本厚厚的值班簿。" if r.solved() else rail_note if rail_note else "带金框的方块需要转动。" if pointing else "从入口出发，留意弯道的朝向。")
	if r.solved(): rail_next("走近星汐")
	else: button("railHelp",1008,665,289,62,"隐藏提示" if pointing else "下一块转哪里？",TEAL,WHITE)

func draw_express(t):
	var r=g.railway
	var u=clampf(t/3.4,0.,1.)
	var out=clampf((tick-maxf(story_begin+3.75,train_left))/3.5,0.,1.) if train_left>=0 else 0.
	var x=313.-1280.*pow(1.-u,2.)+1250.*out*out-scenery.camera
	var y=113.+1.5*sin(t*12.)*(1.-u+out)
	var tint=[Color.WHITE,Color("ffe9df"),Color("c0ddff")][r.ending-1]
	if r.ending==3:
		for i in 40: sparkle(301+(193*i)%868,105+(103*i)%303,4.+2.*sin(t*2+i),FOAM)
	rect(x+40,468,798,21,10,Color("301c2774"))
	draw_texture_rect(ENGINE,Rect2(x,y,872,872.*819./1920.),false,tint)
	for i in 13:
		var age=fposmod(t*.55+i/13.,1.)
		var p=Vector2(x+730.-age*(34.+134.*(1.-u+out))+sin(i)*11.,y+84.-age*155.)
		draw_arc(p,4.+age*11.,0,TAU,22,Color(FOAM,.7*(1.-age)),2.,true)
	for i in 7: dot(x+831,y+191,9+i*6,Color(PAPER_GOLD,.09))
	draw_friends()

func draw_ending(r):
	if confirm_trip:
		rail_text("重新调查失踪案？","将重新抽取旅途偶遇和歌声，保留结局收藏和今天的发车记录。","重新通车前，当前航线会暂停营业。")
		button("railCancel",943,663,174,60,"留下",TEAL,WHITE)
		button("railYes",1131,663,177,60,"重玩第二卷",HONEY,INK,19)
		return
	var fare=Rail.FARES[r.ending-1]
	var extra="，住户心情 +12" if r.ending==2 else ""
	rail_text("终章    ·    "+Rail.ROUTES[r.ending-1],Rail.RESULT[r.ending-1],"")
	word(119,745,128,"通车来信",19,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	for j in 3:
		var x=242+j*216
		if r.album&(1<<j): button("railLetter"+str(j),x,724,197,40,Rail.ROUTES[j]+"   ›",SEA,FACE,18)
		else:
			rect(x,724,197,40,16,HONEY)
			word(x,744,197,"未收集",18,BROWN)
	if g.trains.built:
		button("lineOpen",944,629,380,54,"铁路局  ·  班次与货运",TEAL,WHITE,19)
	elif r.paid<g.day:
		button("railPay",944,629,380,54,"发车   +%d 金币"%fare+extra,TEAL,WHITE,19)
	else: word(944,656,380,"今日已发车，明天再来",20,TEAL)
	button("railReplay",944,701,380,50,"重玩第二卷",HONEY,INK,19)

func read_rail_letter(i):
	buttons.clear()
	draw_rect(Rect2(0,0,1440,810),Color("0b2336b0"))
	rect(163,136,1114,538,32,FACE,GOLD,4,12)
	rect(189,162,345,485,22,SEA,PAPER_GOLD,2)
	for j in 21: sparkle(212+(j*83)%289,191+(j*109)%385,3.+sin(tick*1.7+j)*2.,PAPER_GOLD)
	var actor=Rail.CAST[i]
	rail_actor(actor,349,454,381.,["cheer","book","lantern"][i])
	word(200,571,323,FRIENDS.NAMES[actor]+"   ·   "+Rail.ROUTES[i],22,FACE)
	var letter=Rail.LETTERS[i]
	word(581,229,583,letter[0],30,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	line(580,272,1210,272,GOLD,1.5)
	for j in 3:
		word(580,336+74*j,663,letter[j+1],21,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("railPutAway",992,555,212,62,"收好这封信",TEAL,WHITE)

# Small moving silhouettes behind the cast, in the same water as the tunnel.
func draw_encounter(kind,t):
	var pos=Vector2(893+sin(t*1.1)*26.,351.+sin(t*1.6)*13.)
	draw_set_transform(pos,sin(t*1.7)*.07)
	var rose=Color("ffada0")
	var gold=Color("ffe19a")
	match kind:
		0:
			for i in 3:
				var x=(i-1)*106
				var y=sin(t*1.7+i*3.)*29.
				for j in 5:
					var p=Vector2(x-25+j*12,y)
					for k in 9:
						var d=Vector2(sin(t*3.+k*.66+j)*4.,7.)
						draw_line(p,p+d,Color("ffc5ecb8"),3.,true)
						p+=d
				for j in 6: dot(x,y-8,47+j*6,Color("f2bbf81a"))
				draw_arc(Vector2(x,y),28.+3.*sin(t*2.+i),PI,TAU,42,Color("ffc9e9dc"),33.,true)
				for j in 5: dot(x-35+j*17,y,9,gold)
		1:
			for i in 15:
				var x=sin(t*.93+i*5.)*132.
				var y=cos(t*1.4+i*6.)*64.+i*6.-47.
				var s=1. if cos(t*.93+i*5.)>0 else -1.
				draw_colored_polygon(PackedVector2Array([Vector2(x+19*s,y),Vector2(x,y-8),Vector2(x-12*s,y-2),Vector2(x-23*s,y-9),Vector2(x-23*s,y+9),Vector2(x-12*s,y+2),Vector2(x,y+8)]),FOAM)
				dot(x+9*s,y-1,2,SEA)
		2:
			for i in 3:
				var x=109*i-110
				var y=54+sin(i*2.+t*5.)*7.
				for j in [-1,1]:
					for k in 3: line(x+j*k*9,y,x+j*(k*10+12),y+21+6*sin(t*6+k),rose,5.)
					dot(x+j*32,y-10,11,rose)
				dot(x,y-16,32,gold)
				dot(x,y-16,24,Color("d77c56"))
				draw_arc(Vector2(x,y-16),13.,0.,5.,28,gold,4.,true)
				rect(x-23,y-7,46,23,11,rose)
				for j in [-1,1]: dot(x+j*12,y,4,SEA)
		3:
			rect(-30,-63,60,40,10,SEA,gold,6)
			rect(-79,-43,158,105,17,Color("275f90"),gold,4,7)
			for x in [-44,44]:
				rect(x-6,-41,12,99,4,GOLD)
				rect(x-11,-5,22,18,4,INK,gold,3)
			sparkle(0,7,17,gold)
		4:
			for j in 7:
				var p=Vector2(0,91)
				for i in 11:
					var next=p+Vector2((j-3)*4.+sin(i+t+j)*4.,-10.-j%3*2.)
					draw_line(p,next,rose,15.-i,true)
					if i in [4,7]: line(p.x,p.y,p.x+17,p.y-21,rose,7.)
					p=next
				dot(p.x,p.y,7,gold)
		5:
			for i in 4: draw_arc(Vector2.ZERO,60.+fposmod(t*38.+30.*i,120.),0.,TAU,80,Color(FOAM,.65-i*.1),2.,true)
			dot(0,0,62,SEA)
			draw_arc(Vector2.ZERO,62.,0.,TAU,80,gold,6.,true)
			for i in 12: dot(50*cos(i*PI/6),50*sin(i*PI/6),3,gold)
			line(0,0,27,-11,WHITE,6.)
			line(0,0,39*sin(t),-39*cos(t),gold,4.)
			dot(0,0,7,gold)
	draw_set_transform(Vector2.ZERO)
