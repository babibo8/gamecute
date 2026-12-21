extends RefCounted

const People=preload("res://game/travellers.gd")
const Flats=preload("res://game/apartments.gd")
const N=People.COUNT
enum { TRIP, SUPPER, PARTY, DATE, PROPOSAL, HOME }
const KEYS=["posts","unseen","plans","letters","stories","visits","keeps","given","parties","photos","milestones"]
# A post is a snapshot, independent of the rolling postcard inbox.
# day, minute, kind, author, companion, subject, pose, liker, commenter, heart, reply
var posts=[]
var unseen=0
# Birthday RSVPs [day, birthday spirit, surprise]. Letters [day, author, request, response day, read].
var plans=[]
var letters=[]
# [partners, bond start, dates, last date, engagement day, primary tenant]
var stories=[]
var visits=People.filled(0)
var keeps=People.filled(0)
var given=People.filled(0)
var parties=People.filled(0)
var photos=People.filled(0)
var milestones=People.filled(0)
const DISH=["蜂蜜小面包","蘑菇浓汤","榛果饼干","桃子奶冻","海盐奶汤","雪绒团子","云朵松饼","月牙酥","薄荷蛋糕","竹筒饭","花瓣曲奇","桂花年糕","星星糖","晨露茶","灯笼果派"]
const GIFT=["蜂蜜罐","干花书签","松果挂饰","泡泡棒","海螺","白贝壳","羽毛笔","星图","薄荷苗","竹哨","雏菊","莲花灯","星砂瓶","手写乐谱","小夜灯"]
const TITLES=["小小面包师","林间花友","松果宴会家","海湾摄影师","鲸歌信使","雪团的饭桌","云游飞行家","星空知己","薄荷茶会","竹林大厨","花环设计师","锦鲤旅行家","星海收藏家","晨曲领唱","夜灯守护者"]
# Two personal milestones per passport. Progress comes from actual events.
enum { MEALS, PRESENTS, FEASTS, DESTINATIONS, FRIENDS, SOUVENIRS }
const GOALS=[[MEALS,FRIENDS],[PRESENTS,MEALS],[FEASTS,PRESENTS],[DESTINATIONS,FRIENDS],[PRESENTS,DESTINATIONS],[MEALS,FEASTS],[DESTINATIONS,SOUVENIRS],[FRIENDS,FEASTS],[MEALS,PRESENTS],[MEALS,DESTINATIONS],[PRESENTS,FRIENDS],[DESTINATIONS,MEALS],[SOUVENIRS,DESTINATIONS],[FEASTS,FRIENDS],[FRIENDS,PRESENTS]]
const TARGETS=[2,2,1,2,2,2]
const OBJECTIVES=["和朋友一起做饭","亲手送出礼物","参加生日派对","在不同景点合影","结识两位朋友","收藏不同纪念品"]

func progress(g,a,objective):
	match objective:
		MEALS: return visits[a]
		PRESENTS: return given[a]
		FEASTS: return parties[a]
		FRIENDS: return range(N).filter(func(b):return g.ties.level(a,b)>=2).size()
		_:
			var mask=photos[a] if objective==DESTINATIONS else g.journey.shelves[a]
			return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

func wishes(g):
	var changed=false
	for a in N:
		while milestones[a]<2:
			var k=GOALS[a][milestones[a]]
			if progress(g,a,k)<TARGETS[k]: break
			milestones[a]+=1
			var msg="实现心愿："+OBJECTIVES[k] if milestones[a]==1 else "获得称号「"+TITLES[a]+"」"
			g.household.note({"data":g.household.state(a)},g,msg)
			g.town.log_entry(g.day,People.NAMES[a]+msg)
			changed=true
	return changed

func post(g,kind,a,b,detail=0,pose=0):
	posts.push_front([g.day,int(g.hour*60.),kind,a,b,detail,pose,-1,-1,0,0])
	if posts.size()>48: posts.pop_back()
	unseen=mini(posts.size(),unseen+1)
	if kind==TRIP:
		for who in [a,b]: photos[who]|=1<<detail

func respond(g):
	var changed=false
	for p in posts:
		var age=(g.day-p[0])*1440+int(g.hour*60)-p[1]
		if p[8]>=0 or age<15: continue
		if p[7]<0:
			p[7]=p[4]
			changed=true
		if age<60: continue
		var best=-1
		for i in N:
			var who=(i+p[0]+p[3])%N
			if who in [p[3],p[4]]: continue
			var score=g.ties.level(who,p[3])+g.ties.level(who,p[4])+int(People.HOME[who]==People.HOME[p[3]])
			if score>best:
				best=score
				p[8]=who
		changed=true
	return changed

func birthday(g,day):
	for i in N:
		if g.estate.birthday(i)==(day-1)%28+1: return i
	return -1

func rsvp(day):
	for r in plans:
		if r[0]==day: return r[2]
	return 0

func prepare(g,day,choice):
	var a=birthday(g,day)
	if day<g.day or day>g.day+7 or a<0 or choice not in [1,2] or (day==g.day and g.hour>=19.): return false
	plans=plans.filter(func(r):return r[0]!=day)
	plans.append([day,a,choice])
	return true

func can_meet(g,a):
	var p=g.household.tenants.get(a)
	var bank=g.town.money
	if g.community.attending(g,a) or g.daily.action(a) or g.daily.resting(a) or g.hour<6. or g.hour>=22. or bank.busy(a) or bank.village.trip_member(a): return false
	if g.commute.trips.has(a) or bank.departures.has(a) or bank.returns.has(a) or g.layout.Hotel.invited(g,a): return false
	return not p or (not p.away and not p.busy and p.goal!=g.household.NAP)

func guest(g,a,local):
	var best=-1
	var friend=-1
	for i in N:
		var b=(i+g.day+a)%N
		if b==a or not can_meet(g,b): continue
		var same=g.town.money.home_region(g,a)==g.town.money.home_region(g,b)
		if local and not same: continue
		var score=mini(5,g.ties.level(a,b))*2+int(same)
		if score>best:
			best=score
			friend=b
	return friend

func food(g,a,b):
	for who in [a,b]:
		var d=g.household.state(who)
		d.full=minf(100.,d.full+24.)
		d.meal=g.day*3+2

func give(g,a,b):
	given[b]+=1
	keeps[a]|=1<<b
	g.household.note({"data":g.household.state(a)},g,"收到"+People.NAMES[b]+"带来的"+GIFT[b])

func supper(g,a,b):
	if a==b or not can_meet(g,a) or not can_meet(g,b): return false
	if g.town.money.home_region(g,a)!=g.town.money.home_region(g,b): return false
	if posts.any(func(p):return p[0]==g.day and p[2]==SUPPER and (a in p.slice(3,5) or b in p.slice(3,5))): return false
	food(g,a,b)
	visits[a]+=1
	visits[b]+=1
	give(g,a,b)
	g.estate.remember(g,a,b,"一起做了"+DISH[a])
	post(g,SUPPER,a,b)
	if int(g.hour)==17: g.community.dinner(g,a,b)
	wishes(g)
	return true

func party(g):
	var a=birthday(g,g.day)
	if a<0 or not can_meet(g,a) or posts.any(func(p):return p[0]==g.day and p[2]==PARTY): return false
	var b=guest(g,a,false)
	if b<0: return false
	var surprise=rsvp(g.day)
	food(g,a,b)
	for who in [a,b]:
		parties[who]+=1
		if surprise: g.household.state(who).mood=100.
	give(g,a,b)
	g.estate.remember(g,a,b,"一起吹蜡烛，许了生日愿望")
	post(g,PARTY,a,b,surprise)
	if surprise:
		letter(g,a,3)
		g.chimes.ding([523,659,784,1047])
	if g.ui: g.ui.notify(People.NAMES[a]+"的生日派对开始啦，去朋友圈看看吧")
	return true

func story(g,a,b):
	if not g.ties.couple(a,b): return []
	var bond=g.ties.circle(a)
	for r in stories:
		if r.slice(0,2)==bond.slice(0,2) and r[2]==bond[3]: return r
	var fresh=[bond[0],bond[1],bond[3],0,0,0,-1]
	stories.append(fresh)
	return fresh

func date(g,a,b):
	var r=story(g,a,b)
	if not r or r[4]>=g.day or not can_meet(g,a) or not can_meet(g,b): return false
	var heart=g.daily.profile(g,a,b)
	if heart[3]>heart[4]: return false
	r[3]+=1
	r[4]=g.day
	var ask=r[3]>=g.daily.required(a,b) and not r[5] and not g.ties.wed_day(a,b)
	if ask: r[5]=g.day
	g.estate.remember(g,a,b,"在湖畔许下婚约" if ask else "一起在湖畔看星星")
	post(g,PROPOSAL if ask else DATE,a,b)
	if ask: g.community.mail(g,a,g.community.CHAPTER,1)
	if ask and g.ui: g.ui.notify(People.NAMES[a]+"和"+People.NAMES[b]+"订婚啦！")
	return true

func mate(host):
	for r in stories:
		if host>=0 and r[6]==host: return r[1] if host==r[0] else r[0]
	return -1

func reconcile(g):
	stories=stories.filter(func(r):return g.ties.couple(r[0],r[1]) and g.ties.circle(r[0])[3]==r[2])
	if not stories: return
	var pool=Flats.available(g.layout.plots)
	for r in stories:
		if r[6]<0: continue
		if r[6] in pool or mate(r[6]) not in pool: r[6]=-1

func move_in(g,a,b):
	var r=story(g,a,b)
	if not r or not (r[5] or g.ties.wed_day(a,b)): return "订婚或结婚后可以同住"
	if r[6]>=0: return "已经住在一起啦"
	var pool=Flats.available(g.layout.plots)
	if a in pool and b in pool: return "先在公寓独立客房签下一位伙伴"
	if a not in pool and b not in pool: return "请等一方租约到期退房，保留另一间"
	if a in pool:
		var tmp=a
		a=b
		b=tmp
	if not can_meet(g,a) or not can_meet(g,b): return "等两位伙伴都空闲时再搬家吧"
	var p=g.household.tenants.get(a)
	if not p or p.block[p.level][Flats.LEFT]<=0: return "请先为主租客续租"
	r[6]=a
	for ad in g.board.notices: ad.ids.erase(b)
	g.household.sync(g)
	g.estate.remember(g,a,b,"一起搬进了新家")
	post(g,HOME,a,b)
	return ""

func letter(g,a,kind):
	if letters.size()>=24:
		var i=letters.size()-1
		while i>=0 and not letters[i][4]: i-=1
		letters.remove_at(i if i>=0 else letters.size()-1)
	letters.push_front([g.day,a,kind,g.day if kind==3 else 0,0])

func help(g,r):
	if not r in letters or r[3] or g.coins<12: return false
	g.coins-=12
	g.town.log_entry(g.day,"给"+People.NAMES[r[1]]+"送去"+["食材","彩纸","热牛奶"][r[2]]+"  −12")
	var data=g.household.state(r[1])
	match r[2]:
		0: data.full=100.
		1: data.mood=100.
		2: data.energy=100.
	r[3]=g.day
	return true

func pending(day):
	return letters.filter(func(r):return not r[4] and (r[2]==3 or r[3]!=day)).size()

func hourly(g):
	var h=int(g.hour)
	var changed=respond(g)
	if h==24:
		plans=plans.filter(func(r):return r[0]>g.day)
		return true
	if h==9 and g.day%2==0 and not letters.any(func(r):return not r[3] or r[0]==g.day):
		letter(g,(g.day/2-1)%N,(g.day/2)%3)
		changed=true
	if h==17:
		for i in N:
			var a=(g.day-1+i)%N
			if not can_meet(g,a): continue
			var b=guest(g,a,true)
			if b>=0 and supper(g,a,b):
				changed=true
				break
	if h in [19,20,21] and party(g): changed=true
	if h==20:
		for pair in g.ties.bonds:
			if date(g,pair[0],pair[1]): changed=true
	return wishes(g) or changed

func import_album(g):
	for card in g.journey.cards:
		var a=card[3]
		var b=card[4]
		for who in [a,b]: photos[who]|=1<<card[2]
		posts.append([card[0],card[1]+180,TRIP,a,b,card[2],card[5],b,-1,0,0])
	respond(g)

func write(g,cfg):
	reconcile(g)
	for k in KEYS: cfg.set_value("circle",k,get(k).duplicate(true) if get(k) is Array else get(k))

func rows(data,limit,width):
	return data is Array and data.size()<=limit and data.all(func(r):return r is Array and r.size()==width and r.all(func(n):return n is int))

func valid(g):
	if not rows(posts,48,11) or not rows(plans,8,3) or not rows(letters,24,5) or not rows(stories,7,7): return false
	if not unseen is int or unseen<0 or unseen>posts.size(): return false
	if not rows([visits,given,parties,photos,milestones,keeps],6,N) or keeps.min()<0 or keeps.max()>=(1<<N): return false
	for arr in [visits,given,parties,photos,milestones]:
		if arr.min()<0 or arr.max()>g.day*2+7: return false
	if milestones.max()>2 or photos.max()>7: return false
	for p in posts:
		if p[0]<1 or p[0]>g.day or p[1] not in range(1440) or p[2] not in range(6): return false
		if p[3] not in range(N) or p[4] not in range(N) or p[3]==p[4]: return false
		if p[5] not in range(3) or p[6] not in range(3) or p[7] not in [-1,p[4]] or p[8] not in range(-1,N): return false
		if p[8] in p.slice(3,5): return false
		if p[2]==TRIP and p.slice(3,5).any(func(w):return not photos[w]&(1<<p[5])): return false
		if p[9] not in [0,1] or p[10] not in range(4): return false
	for r in plans:
		if r[0]<g.day or r[0]>g.day+7 or r[1]<0 or birthday(g,r[0])!=r[1] or r[2] not in [1,2]: return false
	for r in letters:
		if r[0]<1 or r[0]>g.day or r[1] not in range(N) or r[2] not in range(4) or r[3]<0 or r[3]>g.day or r[4] not in [0,1]: return false
		if (r[2]==3 and r[3]!=r[0]) or (r[3] and r[3]<r[0]) or (r[2]!=3 and r[4] and (not r[3] or r[3]==g.day)): return false
	var used=[]
	for r in stories:
		if not g.ties.couple(r[0],r[1]) or r[0] in used or g.ties.circle(r[0]).slice(0,2)!=r.slice(0,2): return false
		if r[2]!=g.ties.circle(r[0])[3] or r[3]<0 or r[3]>g.day or r[4]<0 or r[4]>g.day or r[5]<0 or r[5]>r[4]: return false
		if (r[3]==0 and r[4]!=0) or (r[3]>0 and r[4]-r[2]+1<r[3]): return false
		if r[5] and (r[3]<2 or r[5]<=r[2]): return false
		if r[6]!=-1 and (r[6] not in r.slice(0,2) or not (r[5] or g.ties.wed_day(r[0],r[1]))): return false
		used.append(r[0])
	return true

func restore(g,cfg):
	if not cfg.has_section("circle"): return
	var copy=get_script().new()
	for k in KEYS: copy.set(k,cfg.get_value("circle",k,null))
	if not copy.valid(g): return
	for k in KEYS: set(k,copy.get(k))
	reconcile(g)
