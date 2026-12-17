extends RefCounted

# Pre-rendered Cycles poses. Use distance to drive planted feet, and elapsed
# time for strokes, ear movements and the anticipation of a jump.
const COUNTS={"idle":10,"blink":3,"cheer":9,"work":9,"turn":5,"move":12}
const TEMPO=[.92,1.02,1.19,1.05,.79,.97,1.29,.94,1.12]
const FEET=[.908,.886,.852,.733,.728,.74,.87,.87,.867]
static var cache={}

static func frame(i,clip,index):
	var key="%d/%s"%[i,clip]
	if not cache.has(key):
		var sequence=[]
		for k in COUNTS[clip]: sequence.append(load("res://assets/crew/%s/%02d.png"%[key,k]))
		cache[key]=sequence
	return cache[key][clampi(index,0,COUNTS[clip]-1)]

static func cycle(i,clip,phase):
	var blend=.5-.5*cos(TAU*fposmod(phase,1.))
	return frame(i,clip,roundi((COUNTS[clip]-1)*blend))

static func resting(i,time):
	return breathe(i,time*TEMPO[i]+i*.713)

static func breathe(i,t):
	var blink=fposmod(t,4.32)
	if blink<.15: return frame(i,"blink",int(blink*20.))
	return cycle(i,"idle",t/2.16)

static func perform(i,time,happy=false,working=false):
	if happy: return cycle(i,"cheer",time)
	if working: return cycle(i,"work",time)
	return resting(i,time)

static func patrol(i,time,unit_size):
	var period=[11.7,9.8,8.9][floori(i/3.)]/TEMPO[i]
	var phase=fposmod(time/period,1.)
	var left=phase>=.5
	var t=fposmod(phase,.5)*2.
	var range_px=39. if i<3 else 63.
	var u=clampf((t-.12)/.52,0.,1.)
	var offset=(1.-2.*u if left else 2.*u-1.)*range_px
	var tex
	var flip=left
	if t<.12:
		tex=frame(i,"turn",roundi(4.*t/.12))
	elif t<.64:
		var step=2.*range_px*u/(unit_size*.318) if i<3 else (time*TEMPO[i]*1.19)
		tex=frame(i,"move",floori(step*12.)%12)
	elif t<.76:
		tex=frame(i,"turn",roundi(4.*(.76-t)/.12))
	else:
		tex=resting(i,time)
		flip=false
	return [tex,offset,flip]
