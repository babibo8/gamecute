extends RefCounted

const FRAMES={"idle":10,"blink":3,"move":12,"cheer":17,"turn":5,"sit":12,"nap":14,"taste":16}
static var cache={}

static func frame(k,age,clip,j):
	var path="res://assets/wild/%d/%s/%02d.png"%[15+3*k+age,clip,j]
	if not cache.has(path):
		if cache.size()>=160: cache.erase(cache.keys()[0])
		cache[path]=load(path)
	return cache[path]

static func sample(k,age,t,action="idle"):
	var u=fposmod(t,1.)
	if action=="nap":
		return frame(k,age,"nap",roundi(10.-3.*cos(PI*t*.68)))
	if action=="idle":
		var blink=fposmod(t,4.4)
		if blink<.15: return frame(k,age,"blink",int(blink*20))
		u=1.-absf(fposmod(t,2.2)/1.1-1.)
	elif action=="sit": u=1.-absf(fposmod(t,3.)/1.5-1.)
	if action=="move": return frame(k,age,action,int(u*FRAMES.move))
	return frame(k,age,action,roundi((FRAMES[action]-1)*u))

# Smooth acceleration into a dive, a sustained glide and a gentle return.
# Depth drives foreshortening, water tint and the trailing stream of bubbles.
static func arc(z,t,size,y):
	var sea=z==1
	var phase=TAU*t/(8.4 if sea else 6.9)
	var wave=.5-.5*cos(phase)
	var depth=smoothstep(.14,.97,wave)
	var span=minf(size*.92,maxf(0.,705.-y) if sea else maxf(0.,y-164.))
	var drift=depth*span*(1. if sea else -1.)
	var slope=.24*sin(phase)*(1. if sea else -1.)
	return Vector3(drift+sin(phase*4.)*size*.048,depth,slope)

static func traces(ui,center,s,t,z,d,left):
	for j in 4:
		var u=fposmod(t*.84+.25*j,1.)
		var pos=center+Vector2((1. if left else -1.)*(.25+.35*u),(-.67 if z==1 else .21)*u+.086*sin(t+j))*s
		var color=Color(.9,.995,1.,d*sin(u*PI)*.83)
		if z==1:
			ui.draw_arc(pos,s*(.017+.03*u),0,TAU,18,color,1.5,true)
		else:
			ui.draw_line(pos,pos+Vector2(s*.11,2.),color,1.6,true)
