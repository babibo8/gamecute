extends RefCounted

# Hotel time is measured in game minutes. Sample from the saved registration
# time so an unseen hotel progresses at exactly the same rate as a watched one.
const LOBBY=0
const DINING=1
const SPRING=2
const ROOM=3
const TRAIL=4
const FAIRGROUND=5
const STOPS=["酒店大堂","花园餐厅","温泉庭院","独立客房","旅伴小径","节日广场"]
const PARTY=[1,2,3,2]

static func rooms(h):
	var result=[]
	for a in h.guests:
		if a.room not in result: result.append(a.room)
	return result

static func number(order):
	return (2+floori(order/3.))*100+1+order%3

static func migrate(h,day):
	# Original receipts were appended as complete parties, without room keys.
	var j=0
	var order=0
	while j<h.guests.size():
		var a=h.guests[j]
		var count=PARTY[a.kind]
		for k in range(j,mini(j+count,h.guests.size())):
			var member=h.guests[k]
			if not member.has("room"):
				member.merge({"room":number(order),"day":day,"arrival":0,"span":1})
		order+=1
		j+=count

static func valid_parties(guests):
	if not guests: return true
	var numbered=guests[0].has("room")
	var j=0
	var order=0
	while j<guests.size():
		var lead=guests[j]
		var count=PARTY[lead.kind]
		if j+count>guests.size(): return false
		for k in range(j,j+count):
			var member=guests[k]
			if member.kind!=lead.kind or member.has("room")!=numbered: return false
			if numbered and (member.room!=number(order) or member.day!=guests[0].day or member.arrival!=lead.arrival or member.span!=lead.span): return false
		j+=count
		order+=1
	return true

static func stamp(h,g):
	var start=floori(g.hour*60.)
	if h.guests:
		var last=h.guests.back()
		start=maxi(start,last.arrival+last.span)
	# Leave a key collection slot even for the last party booked just before 22:00.
	# Keep the lift available for guests returning from the baths. A party
	# already waiting to go upstairs has a reservation for its whole ride.
	for room in rooms(h):
		var back=bedtime_for(room)*60.
		if start+42>back and start<back+11: start=ceili(back+11)
	var span=clampi(floori((1404-start)/(12.-h.guests.size())),1,42)
	return {"room":number(rooms(h).size()),"day":g.day,"arrival":start,"span":span}

static func progress(a,day,hour):
	return ((day-a.day)*1440.+hour*60.-a.arrival)/a.span

static func bedtime_for(room):
	var order=3*(floori(room/100.)-2)+room%100-1
	return 20.65+order*.19

static func sample(a,day,hour,level):
	var t=progress(a,day,hour)
	if t<0.: return [LOBBY,"等候登记",t]
	if t<.31: return [LOBBY,"拖行李",t]
	if t<.48: return [LOBBY,"办理入住",t]
	if t<.68: return [LOBBY,"走向电梯",t]
	if t<1.: return [LOBBY,"乘电梯",t]
	if t<1.22: return [ROOM,"放行李",t]
	var offset=(a.room%100-1)*.12+floori(a.room/100.)*.04
	if day>a.day:
		if hour<6.6+offset: return [ROOM,"熟睡",t]
		if hour<7.+offset: return [ROOM,"起床",t]
		if hour<8.6: return [DINING,"吃早餐",t]
		return [LOBBY,"准备退房",t]
	# One lift per lodge. Leave a short gap between consecutive return trips.
	var bedtime=bedtime_for(a.room)
	if hour>=bedtime:
		var back=minf(1.,(hour-bedtime)/.18)
		if progress(a,day,bedtime)>1.4 and back<1.: return [LOBBY,"乘梯回房",back]
		if hour<bedtime+.76: return [ROOM,"准备睡觉",t]
		return [ROOM,"熟睡",t]
	if a.kind!=0 and hour>=10.5 and hour<11.5: return [TRAIL,"结伴漫游",hour-10.5]
	if a.kind!=0 and hour>=17. and hour<18.: return [TRAIL,"傍晚散步",hour-17.]
	if hour<10.5: return [DINING,"吃早餐",t]
	if hour>=12. and hour<14.: return [DINING,"吃午餐",t]
	if hour>=18. and hour<19.5: return [DINING,"吃晚餐",t]
	if level>=2 and hour>=14.5: return [SPRING,"泡温泉",t]
	return [ROOM,"读绘本",t]
