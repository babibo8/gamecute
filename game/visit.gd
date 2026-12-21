extends RefCounted

# A visit is a temporary override. Closing the game returns both residents to
# their own floor, so a save never needs to reconstruct half a doorway change.
enum Stage { TO_DOOR, ARRIVING, TOGETHER, LEAVING }
var stage=Stage.TO_DOOR
var host
var friend
var elapsed=0.

func _init(a,b):
	host=a
	friend=b
	for actor in [a,b]:
		actor.direct(0)
		actor.social_clip="idle"
	a.social_x=a.get_parent().rooms[a.idx].plan.together()-1.43
	b.social_x=5.34

func includes(i):
	return host.idx==i or friend.idx==i

func change_floor(actor,i):
	actor.floor_index=i
	actor.position.y=i*preload("res://game/room.gd").HEIGHT+.062
	actor.image.modulate.a=0.
	actor.appear=0.

func finish():
	if friend.floor_index!=friend.idx: change_floor(friend,friend.idx)
	for actor in [host,friend]:
		actor.social_clip=""
		actor.direct(0,1.8)

func advance(g,dt):
	match stage:
		Stage.TO_DOOR:
			if friend.at_seat() and host.at_seat():
				change_floor(friend,host.idx)
				friend.social_x=host.social_x+3.01
				stage=Stage.ARRIVING
		Stage.ARRIVING:
			if friend.at_seat():
				stage=Stage.TOGETHER
				if includes(0) and includes(1): g.beacon.meet(g)
				g.chimes.ding([784,880,1047])
				g.ui.notify(host.NAMES[host.idx]+"和"+host.NAMES[friend.idx]+"一起吃点心啦")
		Stage.TOGETHER:
			elapsed+=dt
			# The host offers a bite, then reads. The visitor replies a beat later.
			for actor in [host,friend]:
				var local=elapsed-(.68 if actor==friend else 0.)
				var clip="idle" if local<0. else ("pet" if local<1.2 else ("eat" if local<5.55 else "read"))
				if actor==friend and local>7.55: clip="pet"
				if actor.social_clip!=clip:
					actor.phase=0.
					actor.social_clip=clip
			if elapsed>=9.71:
				stage=Stage.LEAVING
				host.social_clip="idle"
				friend.social_clip="idle"
				friend.social_x=5.34
				for actor in [host,friend]:
					actor.needs.z=minf(actor.needs.z+12.,100.)
					actor.needs.x=minf(actor.needs.x+6.,100.)
				host.journal.log_event(g.day,g.hour,"请"+host.NAMES[friend.idx]+"来家里吃点心、读故事")
				friend.journal.log_event(g.day,g.hour,"去"+host.NAMES[host.idx]+"家做客，分享故事")
				g.daily.socialized(host.idx+g.daily.BASE,friend.idx+g.daily.BASE)
				var closer=g.ties.remember(host.idx+g.friends.COUNT,friend.idx+g.friends.COUNT,g.day,3)
				g.ui.notify("分享了一个故事   ·   心情 +12"+("   ·   友情 +1" if closer else ""))
				g.save()
		Stage.LEAVING:
			if friend.at_seat():
				finish()
				return true
	return false
