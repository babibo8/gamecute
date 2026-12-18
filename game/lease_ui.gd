extends "res://game/hud.gd"

const Lease=preload("res://game/leases.gd")
const PAPER=Color("fffaf0")
const HONEY=Color("f4d59c")
const ACCENT=[Color("b54944"),Color("27796f"),Color("645394")]
const WASH=[Color("f8d4c6"),Color("cbe8d7"),Color("e1daf5")]
const WISH=["草莓还没熟，我想多住些日子。","我的花一周就会开，想住七天。","想先住三晚，看看这里的星星。"]
enum Phase { OPENING, DRAFT, COUNTER, ACCEPTED }
var negotiating=0
var asking=0
var length_days=0
var phase=Phase.OPENING
var suggested=0
var alternate=0
var reaction_start=0.

func begin_terms(i):
	if i<0 or i>g.tenants or i>=g.floors: return
	if i<g.tenants and g.leases.remaining[i]>0:
		panel="租约"
		return
	negotiating=i
	asking=Lease.BASE[i]
	length_days=Lease.PREFERRED[i]
	phase=Phase.OPENING
	reaction_start=tick
	panel="商量租约"
	toast_time=0.

func panel_bounds():
	if panel=="租约": return Rect2(288,114,864,582)
	if panel=="商量租约": return Rect2(185,90,1070,630)
	return super.panel_bounds()

func act(id):
	if g.building: return
	if id=="contracts" or (id=="招租" and g.tenants==3):
		panel="租约"
		toast_time=0.
		return
	if id=="publishMain" and panel=="招租" and g.tenants<g.floors:
		g.board.story=g.tenants
		g.chimes.ding([659,988])
		g.save()
		return
	if id=="invite":
		if panel=="招租" and g.board.story==g.tenants: begin_terms(g.tenants)
		return
	if id.begins_with("contract"):
		if int(id.right(1))<g.tenants: begin_terms(int(id.right(1)))
		return
	if panel!="商量租约":
		super.act(id)
		return
	var i=negotiating
	match id:
		"close": panel=""
		"backLease": panel="租约" if i<g.tenants else "招租"
		"lower","higher":
			asking=clampi(asking+(Lease.STEP if id=="higher" else -Lease.STEP),Lease.BASE[i]-30,Lease.BASE[i]+60)
			phase=Phase.DRAFT
		"offer":
			reaction_start=tick
			suggested=g.leases.limit(i,length_days,g.town.bond[i])
			alternate=Lease.PREFERRED[i] if asking>suggested and g.leases.acceptable(i,asking,Lease.PREFERRED[i],g.town.bond[i]) else 0
			phase=Phase.ACCEPTED if asking<=suggested else Phase.COUNTER
			g.chimes.ding([784,988] if phase==Phase.ACCEPTED else [523,440])
		"acceptCounter","acceptTerm":
			if phase!=Phase.COUNTER: return
			if id=="acceptTerm":
				if not alternate: return
				length_days=alternate
			else: asking=suggested
			phase=Phase.ACCEPTED
			reaction_start=tick
			g.chimes.ding([784,988])
		"signLease":
			if phase!=Phase.ACCEPTED: return
			if g.agree(i,asking,length_days):
				panel=""
				phase=Phase.OPENING
		_:
			if id.begins_with("term"):
				length_days=Lease.TERMS[int(id.right(1))]
				phase=Phase.DRAFT

func dialog():
	match panel:
		"租约": book()
		"商量租约": terms()
		_: super.dialog()

func book():
	var l=g.leases
	rect(288,114,864,582,32,FACE,GOLD,3,14)
	word(334,166,350,"雪松公寓   ·   租约",29,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("close",1076,140,45,41,"×",Color("f4daba"),INK,25)
	word(647,168,406,"全星球每天 06:00 收租   ·   %d 金币"%g.income(),18,TEAL)
	for i in 3:
		var y=217+i*126
		rect(318,y,804,114,20,PAPER,Color("efd6ae"),2)
		var name=g.Spirit.NAMES[i]
		if i>=g.tenants:
			word(359,y+57,202,"%d 楼    ·    %s"%[i+1,"空房" if i<g.floors else "待扩建"],21,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
			if i==g.tenants:
				word(593,y+57,297,name+"在门口等你",20)
				button("招租",934,y+32,157,51,"查看申请",TEAL,WHITE,19)
			continue
		dot(387,y+56,45,WASH[i])
		draw_texture_rect(PORTRAITS[i],Rect2(340,y+8,95,95),false)
		word(447,y+37,172,"%d 楼   %s"%[i+1,name],22,INK,HORIZONTAL_ALIGNMENT_LEFT)
		word(447,y+78,175,"%d 金币 / 天"%l.rate[i],18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		var left=l.remaining[i]
		if left<0:
			word(606,y+37,287,"原约   ·   不定期",21,TEAL)
			word(606,y+78,287,"签新约前照常收租",17,BROWN)
			button("contract"+str(i),934,y+32,157,51,"谈租约",ACCENT[i],WHITE,19)
		else:
			var last=l.first_day[i]+l.term[i]-1
			word(603,y+37,294,"租期 %d 天   ·   剩 %d 次收租"%[l.term[i],left] if left else "已到期   ·   暂停收租",20,TEAL if left else CORAL)
			word(600,y+78,300,"第 %d 日至 %d 日   ·   共 %d 金币"%[l.first_day[i],last,l.rate[i]*l.term[i]],16,BROWN)
			if left==0: button("contract"+str(i),934,y+32,157,51,"商量续租",ACCENT[i],WHITE,19)
			else:
				rect(934,y+32,157,51,17,WASH[i])
				word(934,y+58,157,"履约中",19,ACCENT[i])
	if not g.layout.has_apartments(): word(318,638,584,"最后一次收租后可续签。到期的精灵会等你回来商量。",18,BROWN)

func speaker(i):
	var elapsed=tick-reaction_start
	var clip="idle"
	var span=2.28
	if phase==Phase.ACCEPTED and elapsed<1.21:
		clip="pet"
		span=1.21
	elif phase==Phase.COUNTER:
		clip="tilt"
		span=1.8
	elif fposmod(elapsed,3.2)>3.05:
		clip="blink"
		span=.15
	var frames=g.Plush.sequence(i,clip)
	var f=roundi((frames.size()-1)*(1.-absf(fposmod(elapsed,span)*2./span-1.)))
	var tex=frames[f]
	var h=[308.,349.,374.][i]
	var w=h*tex.get_width()/tex.get_height()
	draw_set_transform(Vector2(402,490),0.,Vector2(1.,.15))
	for j in 7: dot(0,0,93.-j*8.,Color(.31,.16,.08,.04))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(tex,Rect2(402-w*.5,492-h*.938,w,h),false)

func terms():
	var i=negotiating
	var accent=ACCENT[i]
	var first=g.leases.next_day(g.day,g.hour)
	var end_day=first+length_days-1
	var renewal=i<g.tenants
	var approved=phase==Phase.ACCEPTED
	rect(185,90,1070,630,34,FACE,GOLD,3,15)
	rect(203,108,398,594,26,WASH[i])
	word(226,162,352,g.Spirit.NAMES[i],34,INK)
	word(226,205,352,g.Spirit.KINDS[i]+"    ·    亲密度 "+str(g.town.bond[i]),18,accent)
	dot(402,367,139,Color(1.,1.,1.,.39))
	for j in 4: word([248,524,249,517][j],[310,457,466,255][j],34,"✦",20+j*3,WHITE)
	speaker(i)
	draw_colored_polygon(PackedVector2Array([Vector2(389,530),Vector2(413,530),Vector2(401,512)]),PAPER)
	rect(221,527,362,148,22,PAPER)
	var line1="房东，"+WISH[i]
	var line2="每天 %d 金币，可以吗？"%Lease.BASE[i]
	if phase==Phase.DRAFT:
		line1="房东，你想好新条件了吗？"
		line2="我最想住 %d 天。"%Lease.PREFERRED[i]
	elif phase==Phase.COUNTER:
		line1=["还要留点钱买草莓呢。","得给花种留些钱呢。","我还想攒钱买望远镜。"][i]
		line2="住 %d 天，每天 %d 金币呢？"%[length_days,suggested]
		if alternate:
			line1="住 %d 天，每天能付 %d 金币。"%[length_days,suggested]
			line2="能住 %d 天，我就按原价付！"%alternate
	elif approved:
		line1=["这样我还能买些草莓！","花开了，第一束送给房东！","这下能安心看星星了。"][i]
		line2="成交，我们签约吧！"
	word(230,576,344,line1,18)
	word(230,627,344,line2,20,accent)
	word(643,155,428,("商量续租" if renewal else "入住申请")+"    ·    %d 楼"%(i+1),30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("close",1179,122,45,42,"×",Color("f3dbb6"),INK,25)
	var detail="原日租 %d 金币"%g.leases.rate[i] if renewal else "新房间"
	word(644,203,539,detail+"    ·    "+STYLES[g.themes[i]],18,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	line(643,236,1209,236,GOLD,1.5)
	word(645,294,133,"每日租金",21,INK,HORIZONTAL_ALIGNMENT_LEFT)
	button("lower",820,265,65,54,"−",HONEY,INK,28)
	word(887,294,252,"%d 金币"%asking,29,accent)
	button("higher",1140,265,65,54,"+",HONEY,INK,27)
	word(645,385,133,"租期",21,INK,HORIZONTAL_ALIGNMENT_LEFT)
	for j in 3:
		var n=Lease.TERMS[j]
		var on=length_days==n
		button("term"+str(j),819+133*j,358,121,52,"%d 天"%n,accent if on else Color("f3dfbd"),WHITE if on else INK,20)
	rect(642,449,564,109,18,PAPER,Color("eed6b1"),2)
	word(665,481,520,"第 %d 日至 %d 日    ·    每天 06:00 收租"%[first,end_day],19,BROWN)
	var label="你的报价" if phase==Phase.COUNTER else "租金合计"
	word(666,526,518,label+"    %d 金币"%(asking*length_days),24,accent)
	var hint="选好条件后先商量，双方同意后再签约"
	if phase==Phase.COUNTER:
		hint="接受哪一份提议？选好后还可以再改。" if alternate else "还价合计 %d 金币，也可以调整条件后再谈"%(suggested*length_days)
	elif approved: hint="双方已同意，签约后按上面的日期和金额收租"
	word(639,594,574,hint,17,BROWN)
	button("backLease",643,626,156,55,"再想想",Color("f3daba"),INK,19)
	if approved:
		button("signLease",816,626,389,55,"确认续签" if renewal else "签约入住",accent,WHITE,21)
	elif phase==Phase.COUNTER:
		if alternate:
			button("acceptCounter",816,626,187,55,"%d 天 · 每天 %d"%[length_days,suggested],HONEY,INK,18)
			button("acceptTerm",1016,626,189,55,"%d 天 · 每天 %d"%[alternate,asking],accent,WHITE,18)
		else: button("acceptCounter",816,626,389,55,"接受还价   ·   %d 金币 / 天"%suggested,accent,WHITE,21)
	else: button("offer",816,626,389,55,"和"+g.Spirit.NAMES[i]+"商量",accent,WHITE,21)
