extends "res://game/welcome_ui.gd"

const Story=preload("res://game/beacon.gd")
const TALE="归家的星灯"
const MAP_ROOM="星眠的夜空"
const POST="灯下回信"
var card_region=0
const CELEBRATION="湖畔点灯夜"
const PAGE_TITLES=["雾中的敲门声","两个人的茶桌","屋顶的形状","远方的回信","点灯之夜","湖畔的合影"]
const PAPER_GOLD=Color("ffcf76")
const NIGHT=Color("30294c")
const STARRY=preload("res://assets/dusk.png")
const PATH=[Vector2(448,537),Vector2(448,350),Vector2(720,173),Vector2(992,350),Vector2(992,537)]
const DECOYS=[Vector2(282,248),Vector2(708,411),Vector2(1157,237),Vector2(1225,514),Vector2(220,473)]
var story_begin=0.
var wrong_until=-1.
var pointing=false

func bar():
	super.bar()
	if g.building or watch_id>=0: return
	var b=g.beacon
	var k=b.chapter(g)
	var small=b.folded or (k==Story.HOME and -1 not in b.replies)
	var width=61 if small else 301
	var highlight=target("story",26,97,width,58)
	rect(26,97,width,58,24,NIGHT.lightened(.15) if highlight else NIGHT,PAPER_GOLD,2,4)
	sparkle(57,126,14.+1.6*sin(tick*2.),PAPER_GOLD)
	if small: return
	if k==Story.HOME:
		word(84,126,221,"灯下回信      %d / 3   ›"%(3-b.replies.count(-1)),20,FACE,HORIZONTAL_ALIGNMENT_LEFT)
		return
	var heading=PAGE_TITLES[k]
	if k==Story.TEA: heading="选一盏灯" if b.shared else "去一楼喝茶"
	if k==Story.CHART and g.tenants<3: heading="请星眠搬来"
	word(84,124,236,"主线  %d/5   %s"%[k+1,heading],18,FACE,HORIZONTAL_ALIGNMENT_LEFT)
	for j in 5: rect(84+43*j,141,38,3,1,PAPER_GOLD if j<=k else Color("736381"))
	if k==Story.TEA: prompt_at(g.screen(g.rooms[0].pieces[g.Room.Plan.TABLE],2.75),"storyTable")
	if k==Story.CHART and g.tenants==3:
		var lamp=g.screen(g.rooms[2].pieces[g.Room.Plan.TABLE],3.)
		prompt_at(lamp+Vector2(-94,0) if g.pets[2].journal.has_gift() else lamp,"storyScope")
	if k==Story.LIGHT:
		prompt_at(g.camera.unproject_position(g.roof.to_global(Vector3(0,.51,3.7))),"storyRoof")

func prompt_at(pos,id):
	if pos.y<88 or pos.y>660 or pos.x<35 or pos.x>1405: return
	var p=pos+Vector2(0,sin(2.7*tick)*3.)
	var hot=target(id,p.x-24,p.y-24,48,48)
	dot(p.x,p.y,23 if hot else 20,NIGHT)
	draw_arc(p,20,0,TAU,48,PAPER_GOLD,2.,true)
	sparkle(p.x,p.y,14.,PAPER_GOLD)

func panel_bounds():
	if panel in [TALE,MAP_ROOM,CELEBRATION,POST]: return Rect2(0,0,1440,810)
	return super.panel_bounds()

func dialog():
	match panel:
		TALE: draw_story()
		MAP_ROOM: draw_chart()
		CELEBRATION: draw_beacon_night()
		POST: draw_replies()
		_: super.dialog()

func open_story(page):
	panel=page
	story_begin=tick
	toast_time=0.
	wrong_until=-1.
	pointing=false

func tea_busy():
	return g.visit and g.visit.includes(0) and g.visit.includes(1)

func need_note():
	for i in 2:
		var pet=g.pets[i]
		if pet.rest>.1 or pet.goal==2 or not pet.visible or pet.journal.night(i,g.hour): return true
	return g.outing or (g.visit and not tea_busy())

func visit_table():
	if g.beacon.shared or need_note():
		open_story(TALE)
		return
	panel=""
	g.reset_camera()
	if not tea_busy(): g.invite_neighbor(0,false)
	elif not g.speed: g.speed=1
	notify("等大家在一楼坐好，点桌上的星星选灯罩。")

func act(id):
	if g.visiting or g.building or g.skipping():
		super.act(id)
		return
	var b=g.beacon
	var k=b.chapter(g)
	if panel=="":
		match id:
			"story":
				if b.folded:
					b.folded=false
					g.save()
				card_region=FRIENDS.HOME[b.traveler] if k==Story.HOME else 0
				open_story(POST if k==Story.HOME else TALE)
				return
			"storyTable":
				if k==Story.TEA: visit_table()
				return
			"storyScope":
				if k==Story.CHART and g.tenants==3: open_story(MAP_ROOM)
				return
			"storyRoof":
				if k==Story.LIGHT: open_story(TALE)
				return
	if panel not in [TALE,MAP_ROOM,CELEBRATION,POST]:
		super.act(id)
		return
	if id=="storyClose":
		panel=""
		return
	if panel==POST:
		if id.begins_with("replyZone"):
			card_region=int(id.right(1))
		elif id=="replayLight": open_story(CELEBRATION)
		elif id=="replyRecruit":
			panel=""
			if buildings().size()>1 and g.layout.plots.any(func(p):return Flats.residential(p) and p[3].any(func(r):return r[1]<0)):
				super.act("招租")
			else: super.act("addApartment")
		elif id=="foldStory":
			b.folded=true
			g.save()
			panel=""
		return
	if panel==MAP_ROOM:
		if id=="hintStar": pointing=true
		elif id.begins_with("drawStar"):
			var n=int(id.right(1))
			if b.connect_star(g,n):
				pointing=false
				wrong_until=-1.
				g.chimes.ding([[523],[659],[784],[988],[1047,1319,1568]][n])
			else: wrong_until=tick+1.7
		elif id=="followMail" and b.stars==Story.STARS: open_story(TALE)
		return
	if panel==CELEBRATION: return
	match id:
		"foldStory":
			b.folded=true
			panel=""
			g.save()
		"chooseAmber","chooseBlue":
			if k!=Story.TEA or not (b.shared or need_note()): return
			if not b.shared: b.meet(g)
			b.choose(g,1 if id=="chooseAmber" else 2)
			g.chimes.ding([659,784,988])
			panel=""
			notify("灯罩做好啦！点「主线」请星眠找找方向。")
		"storyGo":
			match k:
				Story.DOOR,Story.CHART:
					if g.tenants==3:
						open_story(MAP_ROOM)
						return
					receipt.clear()
					awaiting_rent=false
					g.arrive()
					if compact: super.act("nextGuest")
					else: super.act("招租申请")
				Story.TEA: visit_table()
				Story.MAIL:
					panel=""
					receipt.clear()
					awaiting_rent=false
					if buildings().size()>1: super.act("招租")
					elif g.coins>=Layout.INVEST[1]: super.act("upgradeMain")
					else: super.act("addApartment")
				Story.LIGHT:
					g.reset_camera()
					b.light(g)
					g.chimes.ding([523,659,784,1047])
					open_story(CELEBRATION)

func story_cast(i,x,y,h,t):
	shadow_at(Vector2(x,y),h*.24)
	var phase=fposmod(t+1.17*i,5.2)
	var key="idle"
	var u=fposmod(phase,2.3)/2.3
	if phase<1.21:
		key="pet"
		u=phase/1.21
	elif phase>2.96 and phase<3.11:
		key="blink"
		u=(phase-2.96)/.15
	var seq=PlushActor.sequence(i,key)
	var tex=seq[roundi((seq.size()-1)*(1.-absf(2.*u-1.)))]
	var w=h*float(tex.get_width())/tex.get_height()
	draw_texture_rect(tex,Rect2(x-w*.5,y-h*.938,w,h),false)

func draw_story():
	var b=g.beacon
	var k=b.chapter(g)
	var choosing=k==Story.TEA and (b.shared or need_note())
	var names=["栗栗","奶芙","星眠","栗栗","星眠"]
	var words=[
		["房东，我在雾里绕了三圈。","后来闻到草莓蛋糕的香味，","才知道这里还有一户人家。","今晚能让我住下吗？"],
		["栗栗说，雾会把小路藏起来。","我想在屋顶挂一盏大灯，","这样谁都能找到回家的路。","房东，来一楼一起想想吧。"],
		["你们的灯，山脚也能看见吗？","我想搬到最高的房间。","把望远镜架好，就能找出","和屋顶一样的五颗星！"],
		["灯有了，还差一个人。","谁能从远处看看灯够不够亮？","给空房贴张公告，邀请一位","从森林、海里或云上来的邻居吧。"],
		["","","",""]][k]
	var action=["给栗栗看房","请栗栗来一楼","给星眠看房","发布招租公告","点亮屋顶的灯"][k]
	if k==Story.TEA and choosing:
		words=["栗栗说，雾里得有盏指路灯。" if b.shared else "便条上画着两盏雾里的灯。","一盏像刚出炉的莓果派，","另一盏像落在雪上的月光。","房东，哪种颜色更像家？"]
	elif k==Story.TEA and tea_busy(): action="回去看看它们"
	if k==Story.CHART and g.tenants==3:
		words=["从左边的墙脚起笔，往上，","再翻过屋脊，走到右边墙脚。","房东，和我一起把星星连起来吧。","镇上会给我们 220 金币修灯。"]
		action="一起看星星"
	if k==Story.MAIL and buildings().size()==1:
		if g.coins>=Layout.INVEST[1]: action="看看东翼的三间房"
		else: action="去地图建免费分楼"
	if k==Story.LIGHT:
		names[k]=FRIENDS.NAMES[b.traveler]
		words=["房东，我到湖边了！","这儿的雾好厚。要是看见灯光，","我就摇一摇手里的小灯。","你们在屋顶上看得见吗？"]
	var t=tick-story_begin
	rect(192,97,1056,616,34,FACE,GOLD,3,15)
	rect(213,118,1014,77,21,NIGHT)
	sparkle(257,157,15,PAPER_GOLD)
	word(291,156,430,"为晚归的人留一盏灯",27,FACE,HORIZONTAL_ALIGNMENT_LEFT)
	for j in 5:
		var x=856+54*j
		if j: line(x-54,156,x,156,Color("746289"),3)
	for j in 5:
		var x=856+54*j
		dot(x,156,10 if j==k else 7,PAPER_GOLD if j<=k else Color("726e93"))
	button("storyClose",1153,132,52,44,"×",FACE,INK,25)
	rect(224,219,395,390,27,WASH[[1,0,2,1,2][k]])
	if k==Story.TEA:
		story_cast(0,333,532,245.,t)
		story_cast(1,514,535,238.,t)
		special(0,Vector2(413,523),98.)
	elif k==Story.LIGHT:
		shadow_at(Vector2(425,538),88.)
		paint_actor(Crew.cycle(b.traveler,"lantern",t*.45),Vector2(420,392),334)
	else: story_cast([1,0,2,1,2][k],422,546,329.,t)
	word(235,572,371,names[k]+"  ·  "+PAGE_TITLES[k],22)
	word(663,261,490,"第 %d 章     %s"%[k+1,PAGE_TITLES[k]],27,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	for j in words.size(): word(665,331+j*43,534,words[j],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	if choosing:
		button("chooseAmber",661,523,246,68,"莓果暖灯",Color("a84a38"),WHITE,23)
		button("chooseBlue",923,523,247,68,"月光蓝灯",Color("515594"),WHITE,23)
	else: button("storyGo",661,523,508,68,action,TEAL,WHITE,23)
	button("foldStory",231,633,201,49,"收起主线",HONEY,INK,18)
	word(473,658,694,"随时点左上角的星星继续。已完成的故事会自动保存。",18,BROWN)

func draw_chart():
	var b=g.beacon
	var finished=b.stars==Story.STARS
	var color=PAPER_GOLD if b.shade==1 else Color("90ecff")
	draw_texture_rect(STARRY,Rect2(0,0,1440,810),false,Color("8d85b9"))
	draw_rect(Rect2(0,0,1440,810),Color("16153691"))
	for i in 83:
		var x=posmod(i*1231+18,1439)
		var y=posmod(i*113+44,646)
		dot(x,y,1.65+.81*sin(tick*1.7+i),Color("fff3d4bd"))
	rect(415,30,610,77,35,NIGHT,color,2,6)
	word(430,68,580,"星眠的夜空    ·    %d / 5"%b.stars,27,FACE)
	button("storyClose",1324,34,70,54,"×",FACE,INK,27)
	if not finished:
		button("hintStar",37,34,170,54,"找下一颗",FACE,INK,20)
		for j in DECOYS.size():
			var p=DECOYS[j]
			target("drawStar"+str(5+j),p.x-34,p.y-34,68,68)
			sparkle(p.x,p.y,14.+2.*sin(j+tick*1.5),Color("f7e6dd"))
	for j in range(1,b.stars):
		for w in [14,7,3]: line(PATH[j-1].x,PATH[j-1].y,PATH[j].x,PATH[j].y,Color(color,.16 if w>3 else 1.),w)
	for j in PATH.size():
		var p=PATH[j]
		var hot=false
		if j>=b.stars: hot=target("drawStar"+str(j),p.x-39,p.y-39,78,78)
		var next=j==b.stars and (pointing or not b.stars)
		if next or hot: draw_arc(p,34.+3.*sin(tick*4.),0,TAU,52,color,2.5,true)
		for n in 4: dot(p.x,p.y,33.-5.*n,Color(color,.08))
		sparkle(p.x,p.y,20.+2.*sin(tick*2.+j),color if j<b.stars else FACE)
		dot(p.x,p.y,5,WHITE)
	if finished:
		var glow=.7+.2*sin(2.*tick)
		rect(664,368,112,110,14,Color(color,glow),FACE,3,13)
		line(720,370,720,476,NIGHT,7)
		line(667,423,773,423,NIGHT,7)
	rect(131,636,1178,134,30,FACE,GOLD,3,9)
	draw_texture_rect(PORTRAITS[2],Rect2(158,640,123,123),false)
	var lines=["从左下角那颗亮星起笔。","沿左边的墙直直向上。","哪颗星最高？那是我们的屋脊。","往右下走，找到和左边一样高的屋檐。","再往下走，和起点站在一条线上。","你看，是咱们家的窗户！"]
	word(309,680,915,lines[b.stars],25,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var hint="镇上送来了 220 金币建灯补助，已经记入账本。" if finished else "点选星星，画出公寓的轮廓。可以中途离开。"
	if tick<wrong_until: hint="这颗离家有点远。再试一次，连好的星星会留下。"
	word(309,729,912,hint,19,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	if finished: button("followMail",1014,672,252,64,"去找帮手",TEAL,WHITE,22)

func draw_beacon_night():
	var b=g.beacon
	var t=tick-story_begin
	var color=PAPER_GOLD if b.shade==1 else Color("a0eaff")
	draw_texture_rect(BOARDWALK,Rect2(0,0,1440,810),false)
	for j in 26:
		var x=36.+fposmod(j*373.+sin(tick+j)*14.,1360.)
		var y=427.-fposmod(t*(14.+j%4*4.)+j*97.,410.)
		sparkle(x,y,4.+2.3*sin(j+tick*2.),color)
	for side in [-1,1]:
		for j in 11:
			var x=720.+side*(50.+j*49.)
			var y=151.+101.*sin(.29*j)
			if j: line(x-side*49,y-(sin(.29*j)-sin(.29*(j-1)))*101.,x,y,NIGHT,2.)
			dot(x,y+10,16,Color(color,.26))
			dot(x,y+10,8,color)
			dot(x,y+8,4,WHITE)
	for j in 3:
		story_cast(j,[357,602,1082][j],604.,306.,t)
	var who=b.traveler
	var size=282.
	var pos=Vector2(839,603)
	shadow_at(pos,82.)
	var tex=Crew.cycle(who,"lantern",t*.39)
	paint_actor(tex,pos+Vector2(0,(.5-Crew.FEET[who])*size),size)
	rect(404,47,632,95,38,NIGHT,color,3,10)
	word(417,93,606,"为晚归的人留一盏灯",34,FACE)
	rect(152,639,1136,130,30,FACE,GOLD,3,12)
	word(191,678,834,"第 %d 天   ·   %s从湖边寄来的合影"%[b.lit_day,FRIENDS.NAMES[who]],20,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
	var message="我看见了！那盏灯像一块刚烤好的莓果派。" if b.shade==1 else "我看见了！像把一小片月光挂在了屋顶。"
	word(191,725,855,message+"  我们回家吧。",22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("storyClose",1053,673,197,62,"回家看灯",TEAL,WHITE,22)

# Each habitat keeps its first correspondent even after a lease ends.
func draw_replies():
	var cards=g.beacon.replies
	var names=["雪松森林","珊瑚海","云上花园"]
	var who=cards[card_region]
	rect(155,82,1130,646,32,FACE,GOLD,3,12)
	word(199,143,400,"灯下回信    %d / 3"%(3-cards.count(-1)),28,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("storyClose",1191,112,53,52,"×",HONEY,INK,25)
	for j in 3:
		var label=names[j]+("  ✓" if cards[j]>=0 else "")
		button("replyZone"+str(j),547+j*204,115,187,49,label,TEAL if card_region==j else HONEY,WHITE if card_region==j else INK,19)
	draw_texture_rect_region(LAND[card_region],Rect2(205,207,442,378),Rect2(395,0,1028,880))
	if who>=0:
		var size=300.
		shadow_at(Vector2(426,533),94.)
		paint_actor(Crew.resting(who,tick),Vector2(426,533+(.5-Crew.FEET[who])*size),size)
		var lines=[
			["林子起雾的那天，我数着松果走，","数到第七颗，忽然看见了屋顶的灯。","剩下的松果，我给你带来了。"],
			["海浪把灯光揉成了一串珍珠。","我跟着最亮的那颗，一直游到岸边。","原来，陆地上也有星星。"],
			["风把云吹散的时候，我往下看，","小屋的两盏灯，像一对笑眯眯的眼睛。","今晚降落，就不用害怕啦。"]][card_region]
		word(700,262,510,"房东，见字如面。",25,TEAL,HORIZONTAL_ALIGNMENT_LEFT)
		for j in 3: word(700,345+52*j,538,lines[j],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(688,542,510,names[card_region]+"的"+FRIENDS.NAMES[who],22,BROWN,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		word(700,269,500,"等一封来自"+names[card_region]+"的信",25,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(700,353,500,"在侧翼或分楼发布招租公告，",21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		word(700,399,500,"范围选「"+["森林精灵","海洋精灵","云端精灵"][card_region]+"」，签约后再来看看。",21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		button("replyRecruit",695,478,486,66,"去招租或新建分楼",TEAL,WHITE,20)
	line(205,612,1230,612,GOLD,1.5)
	button("foldStory",204,637,180,50,"收起回信",HONEY,INK,19)
	word(415,662,530,"三地的信都到齐了，灯光传得真远。" if -1 not in cards else "每个领地的第一位住户都会写一封信。",18,BROWN)
	button("replayLight",990,637,241,50,"重温点灯夜",NIGHT,FACE,20)
