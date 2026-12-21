extends RefCounted
const Village=preload("res://game/neighborhood.gd")
const ART=[null,preload("res://assets/world/spring.png"),preload("res://assets/world/summer.png"),preload("res://assets/world/autumn.png")]
static var sheets={}

# Cache just the requested half. This lets expanded terrain use the same
# repeat shader and avoids sampling the neighbouring panorama at a seam.
static func picture(day,ground,winter):
	var season=Village.season(day)
	if season==0: return winter
	var key=season*2+int(ground)
	if not sheets.has(key):
		var img=ART[season].get_image()
		var half=floori(img.get_height()*.5)
		if img.is_compressed(): img.decompress()
		var tile=img.get_region(Rect2i(0,(half if ground else 0)+3,img.get_width(),half-6))
		tile.generate_mipmaps()
		sheets[key]=ImageTexture.create_from_image(tile)
	return sheets[key]

# One clock drives the sun, rim, smoke and weather in all camera views.
# Weather IDs remain the same as the ones used by the economy and daily life.
static func light(day,hour,time,z=0):
	var kind=Village.weather(day) if z==0 else -z
	var wet=kind in [4,7]
	var sun=smoothstep(5.,8.,hour)*(1.-smoothstep(16.,20.,hour))
	var dusk=1.-smoothstep(.1,2.05,minf(absf(hour-6.42),absf(hour-18.12)))
	var cloud=.52+.28*sin(time*.117+day)+.2*cos(time*.24+day*.7)
	var rain=.65+.35*cloud if wet else 0.
	var gold=dusk*(1.-rain)*(.42 if z==1 else 1.)
	var sky=Color("8e96d3").lerp(Color("fff9f0"),sun).lerp(Color("ffb375"),gold*.47)
	sky=sky.lerp(Color("a4b3ce"),rain*.52)
	var wind=(.64+.22*sin(time*.68+day)+.12*cos(time*.39))*(-1. if day%3 else 1.)
	var angle=clampf((hour-12.)/6.,-1.,1.)
	var key=Color("9ebaff").lerp(Color("fff8db"),sun).lerp(Color("ffac6b"),gold*.73)
	return {"sun":sun,"gold":gold,"rain":rain,"kind":kind,"sky":sky,"wind":wind,"angle":angle,
		"key":key,"beam":sun*(1.-.81*rain)*(1.-.13*cloud),"night":1.-sun}

static func particles(ui,x,y,w,h,count,exterior=false):
	var time=ui.tick
	var scene=light(ui.g.day,ui.g.hour,time)
	var kind=scene.kind
	if kind in [1,3,5] or w<=18 or h<=18: return
	var rain=scene.rain>0.
	var budget=roundi(count*(.58 if ui.g.economy else 1.)*(scene.rain*1.48 if rain else 1.))
	var wind=-1. if ui.g.day%3 else 1.
	# Accumulated drift keeps the cloud continuous when the gust changes.
	var drift=wind*.64*time+wind*.32*(1.-cos(time*.68+ui.g.day))+wind*.31*sin(time*.39)
	for j in budget:
		var depth=[.53,.83,1.36][j%3]
		var speed=((328+j%82) if rain else (21+j%43))*depth
		var dx=cos(j*31.309)*13609.54+depth*(drift*(92. if rain else 18.)+(0. if rain else 24.*sin(time*.63+j)))
		var p=Vector2(x+8.+fposmod(dx,w-16),y+8.+fposmod(j*71.74+time*speed,h-16))
		var alpha=.32+.32*depth
		if exterior and not ui.g.outside(p): continue
		if rain:
			var tip=p+Vector2(3.1*scene.wind,11.)*depth
			if tip.y>y+h or (exterior and not ui.g.outside(tip)): continue
			ui.draw_line(p,tip,Color(.84,.93,1.,alpha*.79),.8+depth*.64,true)
		elif kind==0:
			var radius=(1.18+j%4*.55)*depth
			if depth>1. and not ui.g.economy:
				ui.dot(p.x,p.y,radius*1.56,Color(.84,.89,1.,.16))
			ui.dot(p.x,p.y,radius,Color(1.,.98,.94,alpha))
		else:
			var angle=time*(1.36+depth*.43)+j
			var c=(Color("ffc2d7") if kind==2 else Color("db702a")).lerp(Color("ffeec5"),.35+.29*sin(angle))
			var d=Vector2.from_angle(angle)*(2.8+sin(j+time))*depth
			ui.draw_line(p-d,p+d,Color(c,alpha+.16),depth*(2.7+1.47*cos(angle)),true)
			ui.dot(p.x,p.y,depth*1.24,c.lightened(.24))
