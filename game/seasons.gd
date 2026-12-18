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

static func particles(ui,x,y,w,h,count,exterior=false):
	var kind=Village.weather(ui.g.day)
	if kind in [1,3,5]: return
	var rain=kind in [4,7]
	var time=ui.tick
	for j in count:
		var speed=(337+j%82) if rain else (21+j%43)
		var dx=cos(j*31.309)*13609.54+(time*-62. if rain else 33.*sin(time*.63+j))
		var p=Vector2(x+6.+fposmod(dx,w-12),y+6.+fposmod(j*71.74+time*speed,h-12))
		if exterior and not ui.g.outside(p) and j%12!=0: continue
		if rain: ui.draw_line(p,p+Vector2(-2,11),Color(.81,.9,1.,.48),1.5,true)
		elif kind==0: ui.dot(p.x,p.y,1.25+j%4*.56,Color(1,1,1,.69))
		else:
			var c=Color("ffc2d7") if kind==2 else Color("e38732")
			var angle=time*1.4+j
			var d=Vector2.from_angle(angle)*(2.7+sin(j+time))
			ui.draw_line(p-d,p+d,c,3.7,true)
			ui.dot(p.x,p.y,1.8,c.lightened(.25))
