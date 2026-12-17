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
	a.social_x=-1.77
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
				friend.social_x=1.24
				stage=Stage.ARRIVING
		Stage.ARRIVING:
			if friend.at_seat():
				stage=Stage.TOGETHER
				g.chimes.ding([784,880,1047])
				g.ui.notify(host.NAMES[host.idx]+"和"+host.NAMES[friend.idx]+"一起吃点心啦")
		Stage.TOGETHER:
			elapsed+=dt
			var clip="pet" if elapsed<1.2 else ("eat" if elapsed<5.55 else "read")
			for actor in [host,friend]:
				if actor.social_clip!=clip:
					actor.phase=.19 if actor==friend and clip!="pet" else 0.
					actor.social_clip=clip
			if elapsed>=9.71:
				stage=Stage.LEAVING
				host.social_clip="idle"
				friend.social_clip="idle"
				friend.social_x=5.34
				for actor in [host,friend]:
					actor.needs.z=minf(actor.needs.z+12.,100.)
					actor.needs.x=minf(actor.needs.x+6.,100.)
				g.ui.notify("分享了一个故事   ·   两位精灵心情 +12")
		Stage.LEAVING:
			if friend.at_seat():
				finish()
				return true
	return false
