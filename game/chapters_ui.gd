extends "res://game/community_ui.gd"

const Book=preload("res://game/chapters.gd")
const VOW_GARDEN=preload("res://assets/chapters/garden.png")
const SOUVENIRS=preload("res://assets/chapters/keepsakes.png")
var chapter=0
var hero_id=0
var companion=1
var vocation=0
var address_page=0
var home_offer=[]
var milestone_start=0.
var confirming=""
var memory_playing=false

func street_open(tab):
	super.street_open(tab)
	if tab==5:
		if selected_chat: hero_id=selected_chat[2]
		choose_hero(hero_id)

func choose_hero(i):
	hero_id=posmod(i,Book.N)
	var bank=g.town.money
	companion=bank.chapters.other(g,hero_id)
	if companion<0:
		var best=-1
		for n in Book.N:
			if n==hero_id or g.ties.circle(n): continue
			var score=g.ties.level(hero_id,n)*2+int(bank.home_region(g,hero_id)==bank.home_region(g,n))
			if score>best:
				best=score
				companion=n
	if companion<0: companion=(hero_id+1)%Book.N
	var hours=bank.training[hero_id]
	vocation=hours.find(hours.max()) if hours.max()>0 else bank.LIKES[hero_id]
	open_chapter(chapter)

func open_chapter(n):
	chapter=posmod(n,6)
	confirming=""
	address_page=0
	home_offer=[]
	milestone_start=house_time
	memory_playing=false
	street_reply=""

func act(id):
	if not g.visiting and id=="lifeFromMap":
		overlay=""
		street_open(5)
		choose_hero(passenger)
		open_chapter(1 if g.ties.circle(passenger) else 0)
		return
	if not g.visiting and watch_id<0 and panel==STREET:
		if id=="chatFind" and selected_chat and selected_chat[3] in [Community.CHAPTER,Community.REVIEW]:
			street_open(5)
			if selected_chat[3]==Community.REVIEW:
				open_chapter(0)
				vocation=selected_chat[4]
			else: open_chapter(selected_chat[4])
			return
		if street_tab==5 and (id.begins_with("book") or id in ["streetNext","streetPrev"]):
			chapter_action(id)
			buttons.clear()
			queue_redraw()
			return
	super.act(id)

func chapter_action(id):
	var book=g.town.money.chapters
	var a=hero_id
	var b=companion
	var delta=-1 if id.ends_with("Prev") else 1
	var answer=confirming
	confirming=""
	street_reply=""
	if id.begins_with("bookTab"):
		open_chapter(int(id.right(1)))
		return
	match id:
		"bookHeroNext","bookHeroPrev","streetNext","streetPrev": choose_hero(a+delta)
		"bookPairNext","bookPairPrev":
			if book.other(g,a)>=0: return
			companion=posmod(b+delta,Book.N)
			if companion==a: companion=posmod(a+delta,Book.N)
			open_chapter(chapter)
		"bookJobNext","bookJobPrev":
			vocation=posmod(vocation+delta,6)
			open_chapter(0)
		"bookUnitNext","bookUnitPrev": address_page+=delta
		"bookCancel": return
		"bookHome":
			if g.daily.tier(g,a)<0: return
			home_open(a)
			if chapter==3 and g.daily.tier(g,a)>=3: home_switch(4)
		_:
			if id in ["bookWedding","bookMove","bookAdopt","bookRetire","bookStop"] and answer!=id:
				confirming=id
				return
			match id:
				"bookPromote": street_reply=book.promote(g,a,vocation)
				"bookDate": street_reply=book.meet(g,a,b)
				"bookWedding": street_reply=book.wedding(g,a,b)
				"bookJoin": street_reply=g.social.move_in(g,a,b)
				"bookAdopt": street_reply=book.welcome(g,a,b)
				"bookCare":
					if not book.play(g,a): street_reply="需要同住、儿童房和空闲的家长，每天陪伴一次"
				"bookMove": street_reply=book.relocate(g,a,b,home_offer)
				"bookRetire": street_reply=book.pension(g,a)
				"bookStop": street_reply=book.cancel_saving(g,a)
				"bookReplay": pass
				_: return
			if not street_reply:
				milestone_start=house_time
				memory_playing=true
				g.chimes.ding([523,659,784,1047] if chapter!=2 else [523,659,784,1047,1319])
				if id!="bookReplay": g.save()

func souvenir(k,pos,height,angle=0.):
	var size=Vector2.ONE*height
	draw_set_transform(pos,angle)
	draw_texture_rect_region(SOUVENIRS,Rect2(-size*.5,size),Rect2(k%3*512,floori(k/3.)*512,512,512))
	draw_set_transform(Vector2.ZERO)

func little_one(r,pos,size,t):
	var stage=g.town.money.chapters.stage(g,r)
	if stage<0: return
	var phase=t*1.75+r[0]*.67
	var lift=0.
	if stage==2:
		var bounce=fposmod(phase,8.)
		if bounce<1.: lift=sin(PI*bounce)*size*.095
	shadow_at(pos,size*.32)
	souvenir(stage,pos-Vector2(0,size*.434+lift),size,.032*sin(phase)*(.35 if stage==0 else 1.))

func room_lights(night):
	super.room_lights(night)
	if home_area==4 and home_id<Book.N:
		var r=g.town.money.chapters.family(home_id)
		if r and r[Book.BORN] and g.daily.partner(g,home_id)>=0:
			# Keep the approach lane clear while a parent walks in from the left.
			var x=1230. if home_id in g.nature.guardian else 1106.
			little_one(r,Vector2(x,548),188.,house_time)

func chapter_picker(key,x,y,w,label):
	button(key+"Prev",x,y,46,43,"‹",HONEY,INK,27)
	word(x+48,y+22,w-96,label,20,MOSS)
	button(key+"Next",x+w-46,y,46,43,"›",HONEY,INK,27)

func draw_street_page():
	if street_tab!=5:
		super.draw_street_page()
		return
	var bank=g.town.money
	var book=bank.chapters
	var a=hero_id
	var b=companion
	var pair=g.ties.couple(a,b)
	var wed=g.ties.wed_day(a,b)
	var joined=g.daily.partner(g,a)==b
	var family=book.family(a)
	var stage=book.stage(g,family)
	var t=house_time-milestone_start
	chapter_scene(a,b,family,t)
	if chapter in [3,4,5] and g.daily.tier(g,a)>=0 and not confirming:
		var nursery=chapter==3 and g.daily.tier(g,a)>=3
		button("bookHome",1215,107,193,46,"去儿童房  ›" if nursery else "去家里看看  ›",FACE,INK,18)
	rect(0,539,1440,271,0,PAPER)
	line(0,539,1440,539,GOLD,5.)
	for k in 6:
		button("bookTab"+str(k),38+k*229,559,215,46,Book.TOPICS[k],MOSS if chapter==k else Color("f3dfc2"),WHITE if chapter==k else INK,20)
	chapter_picker("bookHero",47,638,270,FRIENDS.NAMES[a])
	var label=FRIENDS.SPECIES[a]
	var eligible=[]
	var status=""
	var hint=""
	var action=""
	var call_id=""
	var confirm_text=""
	var replay=false
	var can_stop=false
	match chapter:
		0:
			var rank=book.titles[a][vocation]
			var grade=bank.grade(a,vocation)
			label=Book.TITLES[rank]+bank.VOCATIONS[vocation]
			status="工时 %.1f 小时    ·    时薪 %d 金币"%[bank.training[a][vocation],Payroll.WAGE[a]+grade+rank]
			hint="首席已满级，换一门手艺试试吧" if rank==3 else "下一职称 · %s    需要 %d 小时    晋升后时薪再加 1"%[Book.TITLES[rank+1],bank.HOURS[rank+1]]
			if book.retired[a]: hint="退休中，复工后可以参加晋升评审"
			elif grade>rank:
				action="晋升为"+Book.TITLES[grade]+bank.VOCATIONS[vocation]
				call_id="bookPromote"
			else: action="在对应商店上班积累工时"
		1:
			var phase=g.daily.phase(g,a,b)
			status=FRIENDS.NAMES[a]+"  与  "+FRIENDS.NAMES[b]+"    ·    "+phase
			var need=g.daily.required(a,b)
			var shared=g.ties.level(a,b)
			hint="共同回忆 %d / %d 天    ·    每天可在同一领地相聚一次"%[shared,need]
			action="鼓起勇气表白" if shared>=need else "一起去湖边散步"
			call_id="bookDate"
			if pair:
				var story=g.social.story(g,a,b)
				hint="约会 %d / %d 天    ·    感情升温后会主动求婚"%[story[3],need]
				action="聊聊心事" if phase=="闹别扭" else "相约湖边"
				if story[5] or wed:
					hint="已相伴 %d 天    ·    今天也想牵着你的手"%(g.day-story[2]+1)
					replay=story[5]>0
		2:
			status=FRIENDS.NAMES[a]+"  ♥  "+FRIENDS.NAMES[b]
			hint="请先在「恋爱求婚」走到订婚这一步"
			if wed:
				status+="    ·    第 %d 天结婚"%wed
				hint="誓言已经收进纪念册，重温不再收费"
				call_id="bookReplay"
				action="重温婚礼"
			elif pair and g.social.story(g,a,b)[5]:
				hint="两人需在同一领地空闲    ·    房东余额 %d"%g.coins
				call_id="bookWedding"
				action="筹办婚礼  ·  120 金币"
				confirm_text="确认支付 120 金币"
		3:
			status="接小兔回家"
			hint="结婚、同住，住宅升至家庭住宅后解锁儿童房"
			if stage>=0:
				status=Book.KIDS[family[0]]+"    ·    "+Book.STAGES[stage]+"    ·    到家 %d 天"%(g.day-family[Book.BORN])
				hint="陪伴 %d 天    ·    "%family[Book.CARE]+["满 3 天且陪伴 2 天后学步","满 8 天且陪伴 6 天后上学","放学后最喜欢听家长讲故事"][stage]
				if not joined or g.daily.tier(g,a)<3: hint="请回到家庭搬迁安排同住，并准备好儿童房"
				elif family[Book.TENDED]==g.day: action="今天已陪伴"
				elif g.daily.action(a)==Day.PLAY or g.daily.action(b)==Day.PLAY: action="正在讲故事"
				else:
					call_id="bookCare"
					action=["哄宝宝入睡","一起读绘本","讲放学的故事"][stage]
			elif wed and joined and g.daily.tier(g,a)>=3:
				call_id="bookAdopt"
				action="迎接家庭新成员"
				confirm_text="确认接小兔回家"
		4:
			status="一起住进新家"
			hint="订婚后，先让一位伙伴签约独立客房"
			if pair and not joined and (wed or g.social.story(g,a,b)[5]):
				hint="请保留一份有效租约，另一位伙伴需无独立租约"
				call_id="bookJoin"
				action="邀请伴侣同住"
			elif joined and not wed: hint="已同住，婚后可使用家庭共同账户搬家"
			elif joined:
				var heart=g.daily.profile(g,a,b)
				status="共同存款 %d    ·    每人每天最多存 5 金币"%heart[5]
				hint="需要同领地、租约相符且未挂牌的空房"
				if family and family[Book.MOVED]:
					hint="第 %d 天全家搬迁完成    ·    租约、家具和宝宝随行"%family[Book.MOVED]
					call_id="bookReplay"
					action="重温搬家日"
				else:
					var options=book.options(g,a,b)
					eligible=options
					if options:
						address_page=posmod(address_page,options.size())
						if not confirming: home_offer=options[address_page]
						var unit=home_offer
						hint="共同账户付 40    ·    房东改建付 %d    ·    租期不变"%unit[3]
						call_id="bookMove"
						action="全家搬入"+Day.PLANS[unit[2]]
						confirm_text="确认搬迁  ·  房东付 %d"%unit[3]
			if not confirming and home_offer and home_offer in eligible:
				chapter_picker("bookUnit",46,714,273,("主楼" if not home_offer[0] else "%d 号楼"%(home_offer[0]+1))+" · %d 层"%(home_offer[1]+1))
				label=""
		5:
			var hours=bank.training[a].reduce(func(x,y):return x+y,0.)
			status="累计 %.1f 小时    ·    退休储蓄 %d / 120"%[hours,book.reserve[a]]
			hint="预存 10 金币，此后每天早上存至多 10，保留房租和生活费"
			call_id="bookRetire"
			action="开启退休储蓄"
			confirm_text="确认开启储蓄"
			if book.retired[a]:
				status="第 %d 天退休    ·    余款 %d    ·    钱包 %d"%[book.retired[a],book.reserve[a],bank.balance(a)]
				hint="早上 7 点最多领回 6 金币，领完为止。复工可取回余款"
				action="申请复工"
				confirm_text="确认复工并取回余款"
			elif book.saving[a]:
				hint="工时满 48 且储蓄达到 30 可退休    ·    自动结束长期合约"
				can_stop=true
				action="办理退休"
				confirm_text="确认退休并解除合约"
	if chapter==0: chapter_picker("bookJob",47,714,270,label)
	elif chapter==1 and not pair: chapter_picker("bookPair",47,714,270,FRIENDS.NAMES[b])
	elif label: word(42,734,280,label,20,BROWN)
	line(356,637,356,766,Color("ddc7a3"),2.)
	word(374,666,664,status,25,MOSS)
	word(366,731,680,hint,18,BROWN)
	if confirming=="bookStop": confirm_text="确认取回全部储蓄"
	if confirming:
		button(confirming,1064,632,335,59,confirm_text,BERRY,WHITE,20)
		button("bookCancel",1064,706,335,51,"再想想",HONEY,INK,19)
	elif call_id:
		button(call_id,1064,642 if replay or can_stop else 667,335,59,action,BERRY,WHITE,20)
		if can_stop: button("bookStop",1064,713,335,45,"取消计划并取回储蓄",HONEY,INK,18)
		if replay: button("bookReplay",1064,713,335,45,"回看求婚",HONEY,INK,18)
	else:
		word(1050,700,363,action if action else "等待条件达成",19,BROWN)

func chapter_scene(a,b,r,t):
	var bank=g.town.money
	var book=bank.chapters
	var pair=g.ties.couple(a,b)
	var wed=g.ties.wed_day(a,b)
	var engaged=pair and g.social.story(g,a,b)[5]>0
	var clock=house_time
	var where=[INTERIOR[vocation],VOW_GARDEN,VOW_GARDEN,ROOM_VIEWS[4],ROOM_VIEWS[0],ROOM_VIEWS[3]][chapter]
	draw_texture_rect(where,Rect2(0,-31,1440,612),false)
	var caption=""
	match chapter:
		0:
			var k=bank.chapters.titles[a][vocation]
			var clip=Crew.CRAFTS[vocation]
			var phase=fposmod(t,7.8)
			var celebrating=memory_playing and t<1.5
			var pose="cheer" if celebrating else clip if phase<5.2 and not book.retired[a] else "idle"
			room_sprite(a,Vector2(720,493),379.,pose,t/(1.5 if celebrating else 2.6))
			caption=Book.TITLES[k]+bank.VOCATIONS[vocation]+"  ·  "+["揉进清晨的麦香","给花束系上丝带","把故事摆回原位","打出一朵奶泡云","把面团搓得圆圆的","把椅面打磨光滑"][vocation]
			if book.retired[a]: caption=Book.TITLES[k]+bank.VOCATIONS[vocation]+"  ·  退休后的悠闲时光"
			if k:
				shadow_at(Vector2(930,491),55.)
				souvenir(5,Vector2(930,433),137.,.23)
				if celebrating: caption="努力终于有了回报，下一班按新的时薪结算！"
		1,2,4:
			var vows=chapter==2 and wed>0
			var ring=chapter==1 and engaged
			var packing=chapter==4
			var together=not packing or pair
			var walk=smoothstep(.24,2.65,t)
			for j in (2 if together else 1):
				var i=a if not j else b
				var side=-1 if not j else 1
				var x=720.+side*lerpf(331.,135.,walk)
				var feet=Vector2(x,470.+j*6.)
				var phase=walk*roundi(196./(maxf(Crew.STRIDE[i],.28)*305.))
				var pose="move"
				if t<.24: pose="idle"
				if t>=2.65:
					phase=maxf(0.,t-2.65-j*.26)
					pose="idle"
					if packing and t<5.4: pose="link"
					elif (ring or vows) and phase<2.3: pose="link"
					elif (ring or vows) and phase<3.95:
						pose="cheer"
						phase=(phase-2.3)/1.65
					elif pair and phase>4.: pose="cuddle"
					if pose in ["link","checkin","cuddle"]: phase/=2.3
				room_sprite(i,feet,305.,pose,phase,j==1)
			if packing:
				caption="把最喜欢的那盆绿植也带上吧。"
				shadow_at(Vector2(719,509),72.)
				souvenir(4,Vector2(718,432),168.)
				if r and r[Book.BORN]: little_one(r,Vector2(1031,500),171.,clock)
			elif ring or vows:
				var progress=smoothstep(2.8,4.,t)
				if progress>0.:
					var pos=Vector2(720.,422.-progress*39.+sin(clock*1.5)*2.)
					souvenir(5 if vows else 3,pos,123.*progress,-.18 if vows else 0.)
				caption="我想和你一起，把每一天都过成纪念日。" if vows else "以后每一个傍晚，都一起散步好吗？"
				if t>=5.2: caption="好呀，明天也一起回家！" if ring else "第 %d 天  ·  %s与%s的湖畔婚礼"%[wed,FRIENDS.NAMES[a],FRIENDS.NAMES[b]]
			else:
				caption="湖畔花园  ·  等一对许下婚约的恋人" if chapter==2 else "傍晚的湖面，像撒了一把星星。"
			if not packing:
				for j in 32:
					var f=fposmod(clock*(.09+.014*(j%4))+.318*j,1.)
					var pt=Vector2(fposmod(j*197.+sin(f*5.+j)*53.,1440.),f*560.)
					var shade=Color("ffcfcc") if j%2 else Color("fff0c4")
					shade.a=.81*sin(f*PI)
					line(pt.x,pt.y,pt.x+7.*cos(j+f*6.),pt.y+3.,shade,4.)
		3:
			var age=book.stage(g,r)
			var reading=age>=0 and (g.daily.action(a)==Day.PLAY or g.daily.action(b)==Day.PLAY)
			room_sprite(a,Vector2(520,493),326.,"book" if reading else "idle",clock*.39)
			if pair: room_sprite(b,Vector2(926,488),303.,"idle" if reading else "book",clock*.34,true)
			if age<0: caption="儿童房  ·  为新成员留一盏小夜灯"
			else:
				little_one(r,Vector2(720,510),[185.,190.,215.][age],clock)
				caption=Book.KIDS[r[0]]+"  ·  "+["在摇篮里做了一个甜甜的梦","把小星星抱得紧紧的","背起书包，去认识新朋友"][age]
				if reading: caption="轻轻翻过一页，小兔听得入了迷。"
		5:
			room_sprite(a,Vector2(718,484),368.,"sip" if fposmod(t,9.)<3. else "book",clock*.33)
			caption="阳台上，慢慢看完一本喜欢的书。" if book.retired[a] else "以后想有一座小花园，每天都能看见日出。"
	if not street_reply or tick>=notice_until:
		moment_text(caption,579.)

# The live street camera arrives first. Briefly close the aperture while
# the actual interior takes over. No framebuffer copies or loading dialog.
func _draw():
	super._draw()
	if stroll.iris>0.:
		var radius=860.*(1.-stroll.iris)
		var shade=Color("392126")
		draw_arc(CENTER,radius+450.,0.,TAU,100,shade,900.,true)
		draw_arc(CENTER,radius+1.,0.,TAU,100,Color("eab577"),3.,true)
