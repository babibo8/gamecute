extends Node2D
# Background, schooling fish and foreground kelp travel at separate depths.
const Rail=preload("res://game/railway.gd")
const PLATFORM=preload("res://assets/rail/station.png")
const TUNNEL=preload("res://assets/rail/reef.png")
var backdrop=Sprite2D.new()
var clock=0.
var deep=false
var look=0.
var camera=0.
var closing=false
var accept_quit=true
var whoosh=AudioStreamPlayer.new()
var tide=AudioStreamPlayer.new()

func _ready():
	show_behind_parent=true
	backdrop.centered=false
	backdrop.show_behind_parent=true
	backdrop.material=ShaderMaterial.new()
	if DisplayServer.get_name()!="headless": backdrop.material.shader=preload("res://game/rail_sea.gdshader")
	backdrop.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(backdrop)
	add_child(whoosh)
	add_child(tide)
	tide.stream=preload("res://assets/rail/lagoon.wav")
	tide.volume_db=-13.
	hide()

func cue(train):
	whoosh.stop()
	whoosh.stream=preload("res://assets/rail/steam.wav") if train else preload("res://assets/rail/call.wav")
	whoosh.volume_db=-9.
	whoosh.play()

func leave():
	if visible:
		if not closing: get_tree().auto_accept_quit=accept_quit
		hide()
		whoosh.stop()
		tide.stop()

func frame(stage,time,elapsed,diver,leaving,muted):
	if closing: return
	if not visible:
		accept_quit=get_tree().auto_accept_quit
		get_tree().auto_accept_quit=false
		show()
	if muted:
		tide.stop()
		whoosh.stop()
	elif not tide.playing: tide.play()
	tide.volume_db=-24. if stage==Rail.ECHO else -13.
	clock=time
	deep=stage>=Rail.CURRENT and stage<=Rail.NARWHAL
	var talk=stage in [Rail.WHALE,Rail.SEAL,Rail.NARWHAL]
	var push=smoothstep(0.,2.4,elapsed)
	var zoom=1.065+.093*push if talk else 1.04
	look=sin(clock*.38)*.15
	camera=0.
	if stage==Rail.DIVE:
		look=(diver.x-720.)/720.
		zoom=1.12
	elif stage==Rail.SEARCH:
		look=0.
		zoom=1.
	elif stage==Rail.RETURNED:
		# Pan with the arriving cab, ease to rest and follow it out.
		camera=-56.*pow(1.-clampf(elapsed/3.4,0.,1.),2.)+62.*smoothstep(0.,3.,leaving)
		look=camera/64.
		zoom=1.04+.08*absf(look)
	backdrop.texture=TUNNEL if deep else PLATFORM
	backdrop.scale=Vector2(1440,810)/backdrop.texture.get_size()
	backdrop.material.set_shader_parameter("seconds",clock)
	backdrop.material.set_shader_parameter("reef",deep)
	backdrop.material.set_shader_parameter("zoom",zoom)
	backdrop.material.set_shader_parameter("focus",Vector2(.035*look,0.))
	queue_redraw()

func _draw():
	for j in 2:
		var side=1.-2.*j
		var cx=720.+side*(fposmod(clock*(34.+j*12.)+263.+j*795.,1940.)-970.)
		for i in 12:
			var phase=i*2.4+clock*2.8
			var pos=Vector2(cx-side*i*23.-look*78.,173.+j*64.+30.*sin(2.3*i)+16.*sin(phase*.48))
			var opacity=.47 if deep else .31*smoothstep(278.,432.,pos.x)*smoothstep(260.,445.,1440.-pos.x)
			if opacity<.015: continue
			var scale_px=.5+.28*absf(sin(i*7.))
			draw_set_transform(pos,.11*sin(phase),Vector2(side,1.)*scale_px)
			var tail=9.+4.*cos(phase*2.)
			var shade=Color("93e8ea") if j==0 else Color("67c6ed")
			draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-26,-tail),Vector2(-26,tail)]),Color(shade,opacity))
			draw_colored_polygon(PackedVector2Array([Vector2(-16,0),Vector2(-4,-6),Vector2(8,-6),Vector2(17,0),Vector2(7,5),Vector2(-3,6)]),Color(shade,opacity))
			draw_line(Vector2(-9,0),Vector2(10,-2),Color(1.,1.,.85,opacity),2.,true)
	draw_set_transform(Vector2.ZERO)
	if not deep: return
	for side in [-1.,1.]:
		for i in 7:
			var root=Vector2(720.+side*(735.-i*11.)-look*42.,811.)
			var height=462.-i*47.+46.*sin(i*4.)
			var prev=root
			for k in 17:
				var u=(k+1.)/17.
				var p=root+Vector2(u*(31.*sin(5.*u+clock*.88+i*.71)-side*39.),-u*height)
				var width=2.+(23.-i)*sin(PI*u)
				draw_line(prev,p,Color("08455fd9") if i%2==0 else Color("08626bd2"),width,true)
				draw_line(prev,p,Color("63dbba66"),2.,true)
				prev=p

func _notification(what):
	if what!=NOTIFICATION_WM_CLOSE_REQUEST or not visible or closing: return
	# Let the audio mixer release its playback references before the tree exits.
	closing=true
	var home=get_parent().g
	home.set_process_input(false)
	home.chimes.stop_for_exit()
	leave()
	if accept_quit:
		var tree=get_tree()
		tree.create_timer(.30,true,false,true).timeout.connect(tree.quit)

func _exit_tree():
	leave()
