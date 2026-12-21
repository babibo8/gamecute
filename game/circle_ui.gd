extends "res://game/journey_ui.gd"

const Social=preload("res://game/circle.gd")
const HEARTH=preload("res://assets/circle/kitchen.png")
const TERRACE=preload("res://assets/circle/lake.png")
const TREATS=preload("res://assets/circle/props.png")
const MOMENTS="朋友圈"
const BERRY=Color("a43d4d")
const PINE=Color("184641")
const TABS_SOCIAL=["好友动态","串门与约会","生日请柬","心愿簿","给房东的信"]
const POST_TOPICS=["旅行合影","来我家吃饭","生日派对","湖畔约会","星空下的求婚","搬家日"]
const POST_REPLIES=["下次带上我！","替你们开心","记得常回家"]
const CHEERS=[
	["好想知道，你们把相机架在哪儿了？","下趟车给我留个位子呀！"],
	["隔着窗户都闻到香味啦。","明天我带餐盒来，还来得及吗？"],
	["许愿的时候，我偷偷帮你数了三秒。","生日快乐！愿你天天有甜点。"],
	["原来月亮也会跟着你们散步。","你们有没有看见湖边的萤火虫？"],
	["以后每一年，都回这里看星星吧！","我可以来撒花瓣吗？"],
	["门口那双新拖鞋是我挑的！","给你们留了一盆小薄荷。"]]
var moment_from=""
var moment_tab=0
var moment_page=0
var moment_a=0
var moment_b=1
var moment_started=0.
var moment_hint=""
var moment_reply=false
var gift_index=0

func bar():
	super.bar()
	if g.visiting or g.building or watch_id>=0: return
	if compact and not shortcuts: return
	var n=g.social.unseen+g.social.pending(g.day)
	button("moments",26,(474 if g.trains.unlocked(g) else 354) if compact else (414 if g.trains.unlocked(g) else 354),174,49,"朋友圈"+("   %d"%n if n else "   ›"),BERRY,WHITE,19)

func letter():
	super.letter()
	var n=g.social.pending(g.day)
	button("friendMail",307,523,222,43,"好友来信"+("   %d"%n if n else "   ›"),BERRY,WHITE,18)

func circle_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: act("momentBack")
			KEY_LEFT: act("momentPrev")
			KEY_RIGHT: act("momentNext")
	elif e is InputEventMouseButton and e.pressed and not e.double_click:
		match e.button_index:
			MOUSE_BUTTON_RIGHT: act("momentBack")
			MOUSE_BUTTON_LEFT:
				var id=at(e.position)
				if id: act(id)
			MOUSE_BUTTON_WHEEL_UP: act("momentPrev")
			MOUSE_BUTTON_WHEEL_DOWN: act("momentNext")

func invitations():
	var days=[]
	for day in range(g.day,g.day+8):
		if day==g.day and g.hour>=19.: continue
		if g.social.birthday(g,day)>=0: days.append(day)
	return days

func moment_count():
	match moment_tab:
		0: return g.social.posts.size()
		2: return invitations().size()
		4: return g.social.letters.size()
	return FRIENDS.COUNT

func moment_switch(tab):
	moment_tab=tab
	moment_started=tick
	moment_page=0
	moment_reply=false
	if tab==0: g.social.unseen=0
	if tab==3: moment_page=moment_a
	if tab==4:
		moment_page=maxi(0,g.social.letters.find_custom(func(r):return not r[4] and (r[2]==3 or r[3]!=g.day)))

func moment_pick(slot,index):
	if slot==0:
		if moment_b==index: moment_b=moment_a
		moment_a=index
	else:
		if moment_a==index: moment_a=moment_b
		moment_b=index

func act(id):
	if g.visiting or watch_id>=0:
		super.act(id)
		return
	var s=g.social
	if id in ["moments","friendMail"]:
		moment_from=panel
		panel=MOMENTS
		moment_hint=""
		moment_switch(4 if id=="friendMail" else 0)
		buttons.clear()
		return
	if panel!=MOMENTS:
		super.act(id)
		return
	moment_hint=""
	var a=moment_a
	var b=moment_b
	var count=moment_count()
	var changed=false
	match id:
		"firstSupper": moment_switch(1)
		"momentBack":
			if moment_reply: moment_reply=false
			else:
				panel=moment_from
				g.save()
		"momentTab0","momentTab1","momentTab2","momentTab3","momentTab4":
			moment_switch(int(id.right(1)))
		"momentPrev","momentNext":
			var d=1 if id=="momentNext" else -1
			if moment_tab==1: moment_pick(0,posmod(a+d,FRIENDS.COUNT))
			elif count: moment_page=posmod(moment_page+d,count)
			moment_started=tick
			moment_reply=false
		"momentHeart":
			if moment_tab!=0 or not count: return
			s.posts[moment_page][9]=1-s.posts[moment_page][9]
			changed=true
		"momentSay": moment_reply=not moment_reply
		"comment1","comment2","comment3":
			if moment_tab!=0 or not count: return
			s.posts[moment_page][10]=int(id.right(1))
			moment_reply=false
			changed=true
		"momentAgain": moment_started=tick
		"momentMeet":
			if not s.supper(g,a,b): moment_hint="请选同一地区的空闲伙伴，每位每天可聚餐一次"
			else: changed=true
		"makeUp":
			changed=g.daily.apologize(g,a,b)
			moment_hint="误会解开了，下次一起去湖边吧"
		"sharedDecor":
			changed=g.daily.decorate(g,a,b)
			moment_hint="新家换了装饰！" if changed else "共同账户还差一些金币"
		"momentLove":
			moment_hint=g.daily.confess(g,a,b)
			if not moment_hint:
				g.estate.record_memory(g,a,b,"在湖畔成为恋人")
				moment_hint="两位伙伴成为恋人啦！可以约会了"
				changed=true
		"momentDate":
			if not s.date(g,a,b): moment_hint="请在两人都有空时相约，每天一次"
			else: changed=true
		"momentMove":
			moment_hint=s.move_in(g,a,b)
			changed=not moment_hint
		"confetti","serenade":
			var day=invitations()[moment_page]
			changed=s.prepare(g,day,1 if id=="confetti" else 2)
			moment_hint="已经悄悄安排好啦，派对后会收到回信"
			moment_started=tick
		"momentHelp":
			changed=s.help(g,s.letters[moment_page])
			if not changed: moment_hint="需要 12 金币才能寄出包裹"
		"momentRead":
			s.letters[moment_page][4]=1
			changed=true
		"momentPair":
			var p=s.posts[moment_page]
			moment_a=p[3]
			moment_b=p[4]
			moment_switch(1)
		"nextPresent": gift_index+=1
		"momentVisit":
			moment_pick(0,moment_page)
			var other=s.guest(g,moment_a,true)
			if other>=0: moment_pick(1,other)
			moment_switch(1)
		_:
			if id.begins_with("socialPick"):
				var parts=id.split("_")
				moment_pick(int(parts[1]),int(parts[2]))
			elif id.begins_with("wishPick"):
				moment_page=int(id.trim_prefix("wishPick"))
	if changed:
		if id in ["momentMeet","momentMove","momentDate"]: moment_switch(0)
		s.wishes(g)
		g.chimes.ding([659,831,988])
		g.save()
	buttons.clear()
	queue_redraw()

func _draw():
	if panel!=MOMENTS:
		super._draw()
		return
	buttons.clear()
	var t=tick-moment_started
	draw_rect(Rect2(0,0,1440,810),PINE)
	match moment_tab:
		0: draw_feed(t)
		1: draw_invitations(t)
		2: draw_party(t)
		3: draw_dream(t)
		4: draw_postbox(t)
	rect(235,17,970,64,24,Color("392623f5"),GOLD,2,5)
	for i in 5:
		var label=TABS_SOCIAL[i]
		if i==4 and g.social.pending(g.day): label+=" "+str(g.social.pending(g.day))
		button("momentTab"+str(i),246+i*191,25,183,45,label,FACE if moment_tab==i else PINE,INK if moment_tab==i else WHITE,19)
	button("momentBack",27,23,144,48,"‹   返回",FACE,INK,20)
	var m=int(g.hour*60.)
	rect(1243,23,171,49,21,Color("352123e8"),GOLD,1)
	word(1245,47,167,"%d日   %02d:%02d"%[g.day,m/60,m%60],18,FACE)
	if moment_count()>1 and moment_tab!=1:
		button("momentPrev",30,302,58,76,"‹",FACE,INK,34)
		button("momentNext",1352,302,58,76,"›",FACE,INK,34)
		rect(1232,493,155,48,19,Color("332136db"),GOLD,1)
		word(1232,516,155,"%d   /   %d"%[moment_page+1,moment_count()],19,WHITE)
	if moment_hint:
		rect(387,493,666,58,25,PINE,GOLD,2,4)
		word(397,521,646,moment_hint,20,FACE)

func moment_floor():
	rect(0,567,1440,243,0,Color("fff1d6"))
	line(0,566,1440,566,GOLD,5.)
	line(0,573,1440,573,Color("e3ac65"),1.)

func moment_scene(tex):
	draw_texture_rect(tex,Rect2(0,-17,1440,613),false)
	moment_floor()

func moment_text(label,width=612.):
	var x=720.-width*.5
	rect(x,110,width,55,23,FACE,GOLD,2,5)
	word(x,136,width,label,22,INK)

func treat(i,pos,size):
	shadow_at(pos,size*.43)
	draw_texture_rect_region(TREATS,Rect2(pos-Vector2(size*.5,size),Vector2.ONE*size),Rect2(i*724,0,724,724))

func sparkle_party(t,mode):
	for i in 78:
		var f=fposmod(t*.21+i*.413,1.)
		var x=100+posmod(i*313,1240)+sin(i+t*2.)*23.
		var y=f*545.
		var color=[GOLD,Color("ffaa9d"),Color("94e5cb"),FACE][i%4]
		if mode==1:
			var d=Vector2.from_angle(i+t*4.)*4.
			draw_line(Vector2(x,y)-d,Vector2(x,y)+d,color,4.,true)
		else:
			var r=1.5+1.3*sin(i+3.*t)
			dot(x,520.-y,r*3.,Color(GOLD,.16))
			dot(x,520.-y,r,FACE)

func moment_actor(a,foot,size,t,clip="",phase=0.,flip=false):
	var tex=Crew.resting(a,t) if clip=="" else Crew.cycle(a,clip,phase)
	var lift=0. if FRIENDS.HOME[a]==0 else 10.+5.*sin(t*2.+a)
	shadow_at(foot,size*.24)
	paint_actor(tex,foot+Vector2(0,(.5-Crew.FEET[a])*size-lift),size,flip)

# The visitor walks in from the right, slows to a stop, then turns to the host.
func arrival(a,dest,size,t):
	var f=clampf(t/2.55,0.,1.)
	var edge=minf(f,1.-f)
	var ramp=.17
	var d=(edge*edge/(2.*ramp) if edge<ramp else edge-ramp*.5)/(1.-ramp)
	var u=d if f<.5 else 1.-d
	var foot=dest+Vector2((1.-u)*446.,0.)
	var frame=roundi((1.-smoothstep(2.55,2.93,t))*4.)
	var tex=Crew.frame(a,"move",Crew.step_index(a,u,446.,size,2.55)) if t<2.55 else Crew.frame(a,"turn",frame)
	shadow_at(foot,size*.24)
	var lift=0. if FRIENDS.HOME[a]==0 else 10.+5.*sin(t*2.+a)
	paint_actor(tex,foot+Vector2(Crew.turn_shift(a,frame)*size,(.5-Crew.FEET[a])*size-lift),size,true)

func play_moment(p,t):
	var kind=p[2]
	var a=p[3]
	var b=p[4]
	var lake=kind in [Social.DATE,Social.PROPOSAL]
	if kind==Social.TRIP:
		moment_scene(VIEWS[p[5]])
		draw_photo_pair(a,b,p[6],Vector2(710,527),357.,0.)
		moment_text(City.TITLE[p[5]]+"    ·    "+VOICES[p[5]][1])
		return
	moment_scene(TERRACE if lake else HEARTH)
	var x=590. if lake else 523.
	var y=520.
	var size=341.
	if lake:
		sparkle_party(t,2)
	if kind==Social.PARTY and t>=3.: sparkle_party(t-3.,p[5])
	for i in 2:
		var who=b if i else a
		var foot=Vector2(1440.-x if i else x,y+i*8.)
		if i and t<2.93:
			arrival(who,foot,size,t)
			continue
		var clip=""
		var phase=0.
		var age=t-3.-i*.29
		if age>0.:
			match kind:
				Social.SUPPER:
					if age<3.8:
						clip="stir" if i else "knead"
						phase=age/1.9
					elif age<9.4:
						clip="taste"
						phase=(age-3.8)/2.8
				Social.PARTY:
					if p[5]==2 and i and age<3.5:
						clip="lantern"
						phase=age/3.5
					elif age<3.5:
						clip="cheer"
						phase=age/1.75
					elif age<9.5:
						clip="taste"
						phase=(age-3.5)/3.
				Social.DATE,Social.PROPOSAL:
					if age<2.8:
						clip="link"
						phase=age/2.8
					elif age<6.8:
						clip="cheer" if i else "cuddle"
						phase=(age-2.8)/2.
				Social.HOME:
					if age<6.:
						clip="book" if i else "sip"
						phase=age/3.
		moment_actor(who,foot,size,t,clip,phase,i==1)
		if clip=="knead" and FRIENDS.HOME[who]==0:
			# Short feet under the board already rendered with the paws.
			var base=foot.y-35.
			for side in [-1.,1.]:
				var leg=foot.x+side*68.
				line(leg,base,leg+side*5.,foot.y+5.,Color("724028"),16.)
				line(leg-2.,base,leg+side*5.-2.,foot.y+2.,Color("cb8650"),9.)
	if kind==Social.PARTY:
		treat(0,Vector2(720,541),176.)
		if t>3.: treat(1,Vector2(1110,537),108.*smoothstep(3.,3.42,t))
	elif kind==Social.PROPOSAL and t>4.:
		treat(2,Vector2(720,547),143.*smoothstep(4.,4.52,t))
	elif kind in [Social.SUPPER,Social.HOME] and t>2.8:
		treat(1,Vector2(720,538),110.*smoothstep(2.8,3.28,t))
	var chat=[
		[],["快进来，一起做"+Social.DISH[a]+"吧！","带了一份"+Social.GIFT[b]+"，送给你。"],
		["是谁在门口悄悄唱歌？",["生日快乐！快许个愿吧。","房东准备的彩带雨，好漂亮！","房东托我带来一盏许愿灯。"][p[5]]],
		["你看，月亮也来赴约了。","明年还在这里看星星，好不好？"],
		["有句话，我在来时的路上练习了好久。","你愿意和我一起变老吗？","我愿意！"],
		["从今天起，这里就是我们的家。","给你留了靠窗的那一边。"]][kind]
	moment_text(chat[2 if t>=6.2 and chat.size()==3 else int(t>=3.)])

func draw_feed(t):
	var s=g.social
	if not s.posts:
		moment_scene(HEARTH)
		moment_actor(0,Vector2(553,517),356.,t,"knead",t/2.)
		moment_actor(1,Vector2(899,527),356.,t,"stir",t/2.6,true)
		moment_text("今天，想请谁来家里吃饭？")
		word(160,633,1120,"第一条好友动态",30,BERRY)
		word(140,686,1160,"每天傍晚，精灵会自己相约。你也可以替两位伙伴牵线。",22)
		button("firstSupper",561,722,318,55,"邀请朋友来做饭   ›",PINE,WHITE)
		return
	var p=s.posts[moment_page]
	play_moment(p,t)
	var a=p[3]
	var b=p[4]
	var name_a=FRIENDS.NAMES[a]
	var name_b=FRIENDS.NAMES[b]
	var title=name_a+"  &  "+name_b
	word(52,620,480,title,30,BERRY,HORIZONTAL_ALIGNMENT_LEFT)
	word(52,674,523,"第 %d 天  %02d:%02d    ·    "%[p[0],p[1]/60,p[1]%60]+POST_TOPICS[p[2]],21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	button("momentPair",51,718,182,53,"看看他们  ›",PINE,WHITE,19)
	if p[2]!=Social.TRIP: button("momentAgain",253,718,154,53,"重播",HONEY,INK,19)
	line(477,606,477,779,GOLD,1.5)
	var hearts=[]
	if p[7]>=0: hearts.append(FRIENDS.NAMES[p[7]])
	if p[9]: hearts.append("房东")
	word(516,616,539,"、".join(hearts)+" 赞了这条动态" if hearts else "刚刚发布",20,BERRY,HORIZONTAL_ALIGNMENT_LEFT)
	var msg="等朋友们来留言吧"
	if p[8]>=0: msg=FRIENDS.NAMES[p[8]]+"    "+CHEERS[p[2]][(a+p[0])%2]
	word(516,665,798,msg,22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	if moment_reply:
		for i in 3: button("comment"+str(i+1),515+i*275,718,258,52,POST_REPLIES[i],TEAL,WHITE,19)
	else:
		word(516,735,450,"房东    "+POST_REPLIES[p[10]-1] if p[10] else "留一句话给他们吧",20,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		button("momentHeart",974,717,168,53,"已赞" if p[9] else "点赞",BERRY if p[9] else HONEY,WHITE if p[9] else INK)
		button("momentSay",1160,717,212,53,"改留言" if p[10] else "写留言",TEAL,WHITE)

func portrait_row(slot,y,chosen):
	for who in FRIENDS.COUNT:
		var x=52+who*89
		var id="wishPick"+str(who) if slot<0 else "socialPick_%d_%d"%[slot,who]
		var lit=target(id,x,y,79,83) or chosen==who
		rect(x,y,79,83,17,BERRY if lit else Color("f3d9b4"))
		paint_actor(Crew.frame(who,"idle",4),Vector2(x+39,y+29),55.)
		word(x,y+67,79,FRIENDS.NAMES[who],15,WHITE if lit else INK)

func draw_invitations(t):
	var a=moment_a
	var b=moment_b
	var couple=g.ties.couple(a,b)
	moment_scene(TERRACE if couple else HEARTH)
	var r=[]
	for row in g.social.stories:
		if a in row.slice(0,2) and b in row.slice(0,2): r=row
	var title=g.daily.phase(g,a,b)
	var joined=r and r[6]>=0
	if joined: title+=" · 同住中"

	moment_text(title+"    ·    共同回忆 %d 天"%g.ties.level(a,b))
	for i in 2:
		var who=a if i==0 else b
		var x=408+i*624
		moment_actor(who,Vector2(x,478),354.,t,"",0.,i==1)
		var msg=FRIENDS.NAMES[who]+"    ·    "+Layout.REGIONS[g.town.money.home_region(g,who)]
		if not g.social.can_meet(g,who): msg+="  忙碌"
		rect(x-152,490,304,47,20,PINE,GOLD,2)
		word(x-152,513,304,msg,19,WHITE)
	button("momentMeet",584,246,272,58,"一起做饭",PINE,WHITE)
	if couple:
		var heart=g.daily.profile(g,a,b)
		if heart[3]>heart[4]: button("makeUp",584,324,272,58,"道歉和好",BERRY,WHITE)
		else: button("momentDate",584,324,272,58,"湖畔约会",BERRY,WHITE)
		if not joined and (g.ties.wed_day(a,b) or (r and r[5])):
			button("momentMove",584,402,272,58,"搬到一起住",FACE,INK)
		elif joined and g.ties.wed_day(a,b):
			button("sharedDecor",554,402,332,54,"一起布置   −10  ·  存款 %d"%heart[5],FACE,INK,18)
		elif not joined:
			rect(553,406,334,47,19,FACE)
			word(553,429,334,"约会后求婚    %d / %d"%[r[3] if r else 0,g.daily.required(a,b)],19)
	elif not g.ties.circle(a) and not g.ties.circle(b):
		button("momentLove",584,324,272,58,"说出心意" if g.ties.level(a,b)>=g.daily.required(a,b) else "再相处 %d 天可表白"%(g.daily.required(a,b)-g.ties.level(a,b)),BERRY,WHITE,19)
	portrait_row(0,592,a)
	portrait_row(1,694,b)

func draw_party(t):
	var day=invitations()[moment_page]
	var a=g.social.birthday(g,day)
	var surprise=g.social.rsvp(day)
	moment_scene(HEARTH)
	moment_actor(a,Vector2(720,499),343.,t)
	treat(0,Vector2(542,532),174.)
	treat(1,Vector2(915,536),124.)
	if surprise: sparkle_party(t,surprise)
	moment_text(FRIENDS.NAMES[a]+"的生日邀请   ·   "+("今天" if day==g.day else "第 %d 天"%day)+"  19:00")
	word(61,628,777,"房东，来和我一起吹蜡烛吧！",27,BERRY,HORIZONTAL_ALIGNMENT_LEFT)
	word(61,687,810,"派对会在寿星和伙伴都有空时开始，最晚等到 21:00。",20,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(61,744,810,"回到公寓让时间流动，派对结束后可在好友动态里重温。",19,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	word(864,639,502,["悄悄准备一份惊喜","已答应参加  ·  彩带雨","已答应参加  ·  许愿灯"][surprise],23,PINE)
	button("confetti",868,685,238,62,"准备彩带雨",BERRY if surprise==1 else HONEY,WHITE if surprise==1 else INK)
	button("serenade",1128,685,238,62,"点亮许愿灯",BERRY if surprise==2 else HONEY,WHITE if surprise==2 else INK)

func draw_dream(t):
	var s=g.social
	var a=moment_page
	moment_scene(TERRACE)
	sparkle_party(t,2)
	moment_actor(a,Vector2(400,469),365.,t,"lantern",t/4.)
	var senders=range(FRIENDS.COUNT).filter(func(who):return s.keeps[a]&(1<<who))
	if senders:
		var sender=senders[gift_index%senders.size()]
		var title=FRIENDS.NAMES[sender]+"送的"+Social.GIFT[sender]
		button("nextPresent",192,482,412,50,title+"   ·   %d / %d  ›"%[1+gift_index%senders.size(),senders.size()],PINE,WHITE,19)
	rect(633,135,639,374,27,FACE,GOLD,3,10)
	word(681,194,541,FRIENDS.NAMES[a]+"   ·   "+Social.TITLES[a],29,BERRY)
	word(681,245,541,FRIENDS.GREET[a],20,INK)
	for i in 2:
		var y=313+86*i
		var k=Social.GOALS[a][i]
		var total=Social.TARGETS[k]
		var done=s.milestones[a]>i
		var val=total if done else mini(total,s.progress(g,a,k))
		word(699,y,386,["心愿    ","理想    "][i]+Social.OBJECTIVES[k],20,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(1076,y,123,"已实现" if done else "%d / %d"%[val,total],18,TEAL)
		rect(699,y+24,505,12,6,Color("edd7b6"))
		if val: rect(699,y+24,505.*val/total,12,6,TEAL)
	word(60,629,959,"已获得称号「"+Social.TITLES[a]+"」" if s.milestones[a]==2 else "完成两项心愿，获得专属称号「"+Social.TITLES[a]+"」",23,BERRY,HORIZONTAL_ALIGNMENT_LEFT)
	button("momentVisit",1036,598,332,55,"陪"+FRIENDS.NAMES[a]+"约朋友  ›",PINE,WHITE)
	portrait_row(-1,691,a)

func draw_postbox(t):
	var s=g.social
	moment_scene(HEARTH)
	if not s.letters:
		moment_text("还没有收到来信")
		treat(1,Vector2(720,514),209.)
		word(183,655,1074,"偶数日早上 9 点，精灵有需要时会寄来求助信。",24)
		word(183,717,1074,"回应生日请柬，也会收到寿星的感谢信。",21,BROWN)
		return
	var r=s.letters[moment_page]
	var a=r[1]
	var k=r[2]
	var thanks=k==3 or (r[3] and g.day>r[3])
	moment_actor(a,Vector2(400,517),365.,t,"cheer" if thanks else "book",t/3.)
	rect(625,136,645,371,25,FACE,GOLD,3,8)
	var title="谢谢房东！" if thanks else "房东，可以帮我一个忙吗？"
	word(676,198,554,title,27,BERRY,HORIZONTAL_ALIGNMENT_LEFT)
	var text=["想给朋友做顿饭，厨房却空空的。","我在做贺卡，只差一些彩纸了。","昨晚没睡好，想喝一杯热牛奶。","生日的惊喜，我会一直记得。"][k]
	if thanks: text=["用你寄的食材，做出了满满一桌菜。","贺卡做好了，第一张就送给你。","喝完牛奶一觉睡到天亮，精神好多了！","生日的惊喜，我会一直记得。"][k]
	for j in 2:
		line(676,291+j*63,1213,291+j*63,GOLD,1.)
		word(676,263+j*63,537,text if not j else FRIENDS.THANKS[a] if thanks else FRIENDS.GREET[a],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	word(670,437,540,FRIENDS.NAMES[a]+"    第 %d 天"%r[0],21,BERRY,HORIZONTAL_ALIGNMENT_RIGHT)
	word(82,642,710,FRIENDS.NAMES[a]+"   ·   "+("感谢信" if thanks else "求助信"),29,BERRY,HORIZONTAL_ALIGNMENT_LEFT)
	word(82,713,841,"剩余 %d 金币"%g.coins if not r[3] else "信件已收好" if r[4] else "谢谢你读完我的信" if thanks else "包裹已送到，明天记得查收回信",21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	if not r[3]: button("momentHelp",917,650,406,65,"寄出"+["食材","彩纸","热牛奶"][k]+"    −12 金币",BERRY,WHITE)
	elif thanks and not r[4]: button("momentRead",917,650,406,65,"收好感谢信",PINE,WHITE)
