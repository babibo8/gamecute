extends RefCounted

const People=preload("res://game/travellers.gd")

# Pre-rendered Cycles poses. Use distance to drive planted feet, and elapsed
# time for strokes, ear movements and the anticipation of a jump.
const COUNTS={"lantern":20,"soak":18,"roll":16,"checkin":12,"tuck":12,"sit":12,"taste":16,"link":10,"cuddle":12,"sip":18,"book":18,"nap":14,"idle":10,"blink":3,"cheer":17,"work":21,"turn":5,"move":12,"knead":16,"arrange":18,"shelve":18,"brew":16,"stir":16,"polish":16}
const TEMPO=[.92,1.02,1.19,1.05,.79,.97,1.29,.94,1.12,.845,1.13,1.16,.755,1.31,1.01]
const FEET=[.908,.886,.852,.733,.728,.74,.87,.87,.867,.908,.886,.733,.728,.87,.867]
# Compensate the camera framing used for wide tails, keeping the root on
# the path while the animal turns. Mirrors reverse the offset as well.
const PIVOT_X=[0.,0.,.54/3.66,.314/3.81,.314/4.08,.314/3.95,0.,0.,.20/3.52,0.,0.,.314/3.81,.314/4.08,0.,0.]
const STRIDE=[.983/3.19,.983/3.59,.983/3.66,0.,0.,0.,0.,0.,0.,.983/3.19,.983/3.59,0.,0.,0.,0.]
const CRAFTS=["knead","arrange","shelve","brew","stir","polish"]
const TASKS=["揉面团","插花","整理书架","搅拌奶咖","拌面","给木凳上蜡"]
static var cache={}
static var loaded_crafts=[]

static func craft(i,job,remaining):
	# Sample the actual preparation timer. Knead twice per 15 game minutes;
	# finish the arrangement or book and pause to admire the result.
	var u=1.-fposmod(remaining,.25)*4.
	if is_zero_approx(fposmod(remaining,.25)): u=0.
	var clip=CRAFTS[job]
	var frame_number=roundi((COUNTS[clip]-1)*clampf((u-.04)/.79,0.,1.))
	if job==0 or job>=3: frame_number=roundi(u*COUNTS[clip]*2.)%COUNTS[clip]
	return frame(i,clip,frame_number)


static func frame(i,clip,index):
	var key="%d/%s"%[i,clip]
	if not cache.has(key):
		if clip in CRAFTS or clip in ["lantern","soak","roll","checkin","tuck","book","nap","sip","sit","taste","link","cuddle"]:
			if loaded_crafts.size()>=People.COUNT+3: cache.erase(loaded_crafts.pop_front())
			loaded_crafts.append(key)
		var sequence=[]
		for k in COUNTS[clip]: sequence.append(load("res://assets/crew/%s/%02d.png"%[key,k]))
		cache[key]=sequence
	return cache[key][clampi(index,0,COUNTS[clip]-1)]

# Idle and turn already have eased poses baked by Cycles. Work and cheer
# include their own recovery, so never reverse the action halfway through.
static func cycle(i,clip,phase):
	# The walking rig samples j/n, with no duplicate pose at the loop seam.
	if clip=="move": return frame(i,clip,posmod(roundi(phase*COUNTS.move),COUNTS.move))
	var progress=1.-absf(fposmod(phase,1.)*2.-1.) if clip=="idle" else fposmod(phase,1.)
	return frame(i,clip,roundi((COUNTS[clip]-1)*progress))

static func resting(i,time):
	return breathe(i,time*TEMPO[i]+i*.713)

static func breathe(i,t):
	var blink=fposmod(t,4.32)
	# A second short blink occasionally follows the first, near neutral poses.
	if int(floor(t/4.32)+i)%5==2 and blink>=.21 and blink<.36:
		return frame(i,"blink",int((blink-.21)*20.))
	if blink<.15: return frame(i,"blink",int(blink*20.))
	return cycle(i,"idle",t/2.16)

static func perform(i,time,happy=false):
	if happy: return cycle(i,"cheer",time)
	return resting(i,time)

# Use the same sampled lift as the pair of grips in travelling_cast.pose.
# The dish remains on the counter through approach and release.
static func tray_lift(index):
	var u=float(index)/(COUNTS.work-1)
	return smoothstep(.25,.52,u)*(1.-smoothstep(.60,.79,u))

static func counter_pose(i,time):
	var t=fposmod(time*TEMPO[i],3.25)
	if t<1.68:
		var index=roundi((COUNTS.work-1)*t/1.68)
		return [frame(i,"work",index),tray_lift(index)]
	return [breathe(i,(t-1.68)*2.16/1.57),0.]

static func turn_shift(i,index):
	return PIVOT_X[i]*(.5-.5*cos(PI*index/(COUNTS.turn-1.)))

# The first and last portions are for the five authored turn frames.
# Between them the feet accelerate and brake, with a constant middle pace.
static func stride_sample(u,turn=.1):
	var f=clampf(u,0.,1.)
	var t=clampf((f-turn)/(1.-2.*turn),0.,1.)
	var edge=minf(t,1.-t)
	var dist=(edge*edge/.32 if edge<.16 else edge-.08)/.84
	var angle=clampf(minf(f,1.-f)/turn,0.,1.)
	return Vector2(dist if t<.5 else 1.-dist,angle)

static func step_index(i,progress,length_px,size,duration):
	# Complete an integer number of strokes, meeting the same turning pose.
	var cycles=roundi(length_px/(size*STRIDE[i])) if People.HOME[i]==0 else roundi(duration*TEMPO[i]*1.19)
	return posmod(roundi(progress*maxi(1,cycles)*COUNTS.move),COUNTS.move)

static func patrol(i,time,unit_size):
	var period=[11.7,9.8,8.9][People.HOME[i]]/TEMPO[i]
	var phase=fposmod(time/period,1.)
	var left=phase>=.5
	var t=fposmod(phase,.5)*2.
	var range_px=39. if People.HOME[i]==0 else 63.
	var u=clampf((t-.12)/.52,0.,1.)
	# Ease only the edges. Grounded animals keep a constant planted stride in
	# the middle and use the same distance to choose their animation frame.
	var rise=.11 if People.HOME[i]==0 else .24
	var edge=minf(u,1.-u)
	var distance=(edge*edge/(2.*rise) if edge<rise else edge-.5*rise)/(1.-rise)
	u=distance if u<.5 else 1.-distance
	var offset=(1.-2.*u if left else 2.*u-1.)*range_px
	var tex
	var shift=0.
	if t<.12 or (t>=.64 and t<.76):
		var turn=t/.12 if t<.12 else (.76-t)/.12
		var index=roundi((COUNTS.turn-1)*turn)
		tex=frame(i,"turn",index)
		shift=turn_shift(i,index)
	elif t<.64:
		tex=frame(i,"move",step_index(i,u,2.*range_px,unit_size,period*.26))
		shift=PIVOT_X[i]
	else:
		tex=breathe(i,(t-.76)*2.16/.24)
		left=false
	return [tex,offset,left,shift if left else -shift]

# Pick the facing from the route, independent of render rate and zoom.
# At a hairpin use the authored front-facing pose instead of mirroring
# a side-on animal (and its tail) in a single frame.
static func heading(path,d,reverse=false):
	var length=path.get_baked_length()
	var p=path.sample_baked(d)
	var ahead=path.sample_baked(minf(length,d+24.)).x-p.x
	var behind=p.x-path.sample_baked(maxf(0.,d-24.)).x
	var span=absf(ahead)+absf(behind)
	var x=ahead+behind
	if span<.1:
		x=path.sample_baked(length).x-path.sample_baked(0.).x
		if absf(x)<.1: x=1.
	var turn=smoothstep(0.,.69,absf(x)/span) if span>.1 else 1.
	return (-1. if reverse else 1.)*signf(x)*turn

static func travel_pose(who,bearing,index):
	var angle=roundi(4.*absf(bearing))
	var left=bearing<0. and angle>0
	var texture=frame(who,"move",index) if angle==4 else frame(who,"turn",angle)
	var shift=turn_shift(who,angle)
	return [texture,left,shift if left else -shift]

static func hand(bearing,step):
	# Tray, purchases and parcels settle against the chest when stopping.
	return Vector2(.217*bearing,.141+.016*absf(bearing)*cos(TAU*step/6.))
