extends Node3D

const Plush=preload("res://game/plush.gd")
const Room=preload("res://game/room.gd")
const Spirit=preload("res://game/spirit.gd")
const H=Room.HEIGHT
const Town=preload("res://game/town.gd")
var town=Town.new()
var daybook=preload("res://game/daybook.gd").new()
var galaxy=preload("res://game/galaxy.gd").new()
var planet=preload("res://game/planet.gd").new()
@onready var net=get_node("/root/StarNet")
var online=false
var visiting=false
var postcard_rank=0
var visiting_friend=false
var last_xp=0
var last_rank=1
const Leases=preload("res://game/leases.gd")
var leases=Leases.new()
var nature=preload("res://game/ecology.gd").new()
var community=preload("res://game/community.gd").new()
var daily=preload("res://game/daily.gd").new()
var social=preload("res://game/circle.gd").new()
var journey=preload("res://game/journey.gd").new()
var city=preload("res://game/city.gd").new()
var trains=preload("res://game/rail_service.gd").new()
var railway=preload("res://game/railway.gd").new()
var beacon=preload("res://game/beacon.gd").new()
var board=preload("res://game/lettings.gd").new()
var estate=preload("res://game/estate.gd").new()
var layout=preload("res://game/layout.gd").new()
var commute=preload("res://game/commute.gd").new()
var household=preload("res://game/household.gd").new()
var ties=preload("res://game/friendship.gd").new()
var friends=preload("res://game/travellers.gd").new()
var visit
const Outing=preload("res://game/outing.gd")
var outing
var rooms=[]
var pets=[]
var roof
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var bg=Sprite3D.new()
var hour=18.5
var day=1
var coins=1250
var floors=1
var tenants=1
var themes=[0,1,2]
var guest
var bag

var zoom=1.
var pan=Vector2.ZERO
var speed=1
var ui
var building=false
var save_clock=0.
var demo=false
var economy=false
var viewport_size=Vector2(1440,810)
var chimes=preload("res://game/chimes.gd").new()
var run_args=OS.get_cmdline_user_args()

func world():
	bg.texture=preload("res://game/seasons.gd").picture(day,false,preload("res://assets/dusk.png"))
	bg.shaded=false
	bg.position.z=-44
	camera.add_child(bg)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe6f2")
	env.ambient_light_energy=.49
	env.ssao_radius=1.02
	env.ssao_intensity=3.6
	env.ssao_detail=1.3
	env.glow_intensity=.44
	env.glow_hdr_threshold=1.2
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.725
	camera.environment=env
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation.x=-.168
	add_child(camera)
	sun.rotation_degrees=Vector3(-41,-29,0)
	sun.light_color=Color("fff3df")
	sun.light_energy=1.01
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=58.
	sun.shadow_opacity=.57
	add_child(sun)

func add_floor(i):
	var room=Room.new()
	add_child(room)
	room.position.y=i*H
	room.build(i,themes[i])
	rooms.append(room)
	room.decorate(town.decor[i],town.position[i])

func add_pet(i):
	var pet=Plush.new() if not run_args.has("--portraits") else Spirit.new()
	add_child(pet)
	pet.position=Vector3(-1.56+i*.51,H*i+.062,2.03)
	pet.build(i)
	pet.goal=0 if pet is Plush else 3
	pet.timer=5.8
	pet.position.x=2.1
	pets.append(pet)
	return pet

func arrive():
	if tenants>=3 or guest or ui.awaiting_rent: return
	guest=Plush.new() if not run_args.has("--portraits") else Spirit.new()
	add_child(guest)
	guest.position=Vector3(5.64,.026,2.81)
	guest.visitor=true
	guest.build(tenants)
	bag=guest.group(guest,-.75,0,.269)
	bag.scale=Vector3.ONE*.76
	guest.box(bag,0,.44,0,1.017,.802,.587,"wbb693e",.112)
	for s in [-1,1]:
		guest.box(bag,s*.283,.445,0,.109,.841,.609,Room.DARK)
		guest.ball(bag,s*.283,.586,.322,.099,.14,.043,Room.GOLD)
		guest.box(bag,s*.18,.906,0,.068,.204,.096,Room.DARK)
	guest.box(bag,0,1.02,0,.437,.09,.098,Room.DARK)

const TESTS={
	"--daybook-test":"daybook",
	"--welcome-test":"welcome","--beacon-test":"beacon","--railway-test":"railway","--trains-test":"trains","--city-test":"city","--journey-test":"journey","--circle-test":"circle","--living-test":"living","--community-test":"community","--chapters-test":"chapters","--cedar-test":"cedar", "--loft-test":"loft","--valley-test":"valley","--hearth-test":"hearth",
	"--park-test":"park",
	"--wings-test":"wings",
	"--newcomers-test":"newcomers","--ecology-test":"ecology",
	"--district-test":"district",
	"--hotel-test":"hotel",
	"--getaway-test":"getaway",
	"--resort-life-test":"resort_life",
	"--resort-test":"resort",
	"--estate-test":"estate",
	"--careers-test":"careers",
	"--village-life-test":"village_life",
	"--markets-test":"markets",
	"--land-test":"land","--apartments-test":"apartments","--cutaway-test":"cutaway","--household-test":"household","--household-tour":"household_tour",
	"--planet-test":"stars","--cloud-test":"cloud",
	"--routine-test":"routine_test",
	"--room-test":"room_test","--catalogue":"catalogue",
	"--quality-test":"quality",
	"--life-test":"life_test","--life-tour":"life_tour",
	"--staff-test":"staff","--staff-tour":"staff_tour",
	"--lease-test":"lease_flow","--lease-tour":"lease_tour",
	"--lift-test":"lift","--lift-tour":"lift_tour",
	"--world-tour":"world_tour",
	"--world-test":"world",
	"--tour":"tour", "--fox-test":"residents", "--residents":"residents",
	"--village":"village", "--bunny-test":"bunny", "--portraits":"portraits", "--test-play":"play"
}

# Keep the layout, picking and gesture coordinates in the same logical space.
# Only the backing buffer follows the window. Tours use a fixed capture size.
func fit_window():
	var w=get_window()
	if w.mode!=Window.MODE_WINDOWED or w.size!=Vector2i(viewport_size): return
	var screen=w.current_screen
	var area=DisplayServer.screen_get_usable_rect(screen)
	var unit=mini(floori(area.size.x*.95/16.),floori(area.size.y*.925/9.))
	if unit<=0: return
	var target=Vector2i(16,9)*mini(unit,roundi(100*DisplayServer.screen_get_scale(screen)))
	if target!=w.size:
		w.size=target
		w.position=area.get_center()-target/2

func apply_quality(reduced):
	economy=reduced
	var view=get_viewport()
	camera.environment.ssao_enabled=not economy
	camera.environment.glow_enabled=not economy
	view.msaa_3d=Viewport.MSAA_2X if economy else Viewport.MSAA_4X

func toggle_fullscreen():
	var w=get_window()
	w.mode=Window.MODE_WINDOWED if w.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN

func _ready():
	var test=""
	if OS.has_feature("editor"):
		for arg in run_args:
			if arg in TESTS: test=TESTS[arg]
	# A misspelt QA flag must never fall through to a player's auto-save.
	var isolated=DisplayServer.get_name()=="headless" and galaxy.root=="user://"
	var invalid=false
	if isolated and test.is_empty() and not run_args.has("--preview"):
		for arg in run_args:
			if arg.begins_with("--") and arg.contains("test"):
				printerr("Unknown test option ",arg)
				invalid=true
	demo=isolated or not test.is_empty() or run_args.has("--preview")
	if demo:
		if not get_tree().has_meta("test_planets"):
			var base="res://.tools/" if OS.has_feature("editor") else "user://"
			get_tree().set_meta("test_planets",base+"stars_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()])
		galaxy.root=get_tree().get_meta("test_planets")
	if demo:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(galaxy.root))
	online=net.token!=""
	if not online and (not demo or test in ["stars","cloud"]): save_path=galaxy.load_active()
	var tour=get_tree().get_meta("tour_slot",-1)
	if tour>=0 and tour<galaxy.COUNT:
		visiting=true
		save_path=galaxy.path(tour)
	if test.is_empty() and not get_tree().has_meta("window_fitted"):
		fit_window()
		get_tree().set_meta("window_fitted",true)
	add_child(chimes)
	var cfg=ConfigFile.new()
	if get_tree().has_meta("postcard"):
		cfg=get_tree().get_meta("postcard")
		get_tree().remove_meta("postcard")
		visiting=true
		postcard_rank=cfg.get_value("postcard","rank")
		visiting_friend=cfg.get_value("postcard","friend",false)
	elif online:
		if net.state!=null: cfg=net.State.decode(net.state)
		else: planet.name=net.username.left(8)+"星"
	elif not demo or test in ["stars","cloud"]:
		cfg.load(save_path)
	if cfg.has_section("home"):
		for key in ["day","hour","coins","floors","tenants","themes"]:
			set(key,cfg.get_value("home",key,get(key)))
	town.restore(cfg)
	leases.restore(cfg,tenants,day,hour)
	layout.restore(cfg)
	estate.restore(cfg)
	town.bind_layout(layout,cfg)
	town.money.village.bind_hotels(self)
	friends.restore(cfg)
	ties.restore(cfg)
	social.restore(self,cfg)
	household.restore(cfg)
	household.sync(self)
	commute.restore(self,cfg)
	board.restore(self,cfg)
	beacon.restore(self,cfg)
	railway.restore(self,cfg)
	trains.restore(self,cfg)
	city.restore(self,cfg)
	journey.restore(self,cfg)
	if not cfg.has_section("circle"): social.import_album(self)
	nature.restore(self,cfg)
	daily.restore(self,cfg)
	community.restore(self,cfg)
	town.money.chapters.restore(self,cfg)
	daybook.restore(self,cfg)
	planet.restore(cfg)
	planet.sync(self,true)
	last_xp=planet.xp()
	last_rank=planet.level()
	for i in 3: themes[i]=clampi(themes[i],0,2)
	chimes.muted=cfg.get_value("home","muted",false)
	world()
	apply_quality(cfg.get_value("home","economy",false)==true)
	for i in floors:
		add_floor(i)
		rooms[i].plan.restore(cfg,i)
		rooms[i].arrange(rooms[i].plan.spots)
		rooms[i].lights(cfg.get_value("lights",str(i),true))
		rooms[i].automatic=cfg.get_value("automatic",str(i),rooms[i].lit)
	rooms[0].garden()
	roof=rooms[0].roof()
	if beacon.lit_day: rooms[0].hang_beacon(roof,beacon.shade)
	roof.position.y=H*floors
	update_home()
	for i in tenants:
		var pet=add_pet(i)
		rooms[i].dress_door()
		pet.needs=cfg.get_value("needs",str(i),pet.needs)
		if pet is Plush: pet.journal.restore(cfg,i)
		if cfg.has_section_key("routine",str(i)):
			var routine=cfg.get_value("routine",str(i))
			pet.position.x=routine.x
			if pet is Plush:
				var task=clampi(int(routine.y),0,6)
				var item=cfg.get_value("using",str(i),-1)
				if task==6 and rooms[i].plan.spots[Room.Plan.FIRE]==null: task=0
				pet.direct(task,routine.z)
				pet.furniture=item if item in [-1,Room.Plan.TABLE,Room.Plan.BLOOM] else -1
			else: pet.direct(int(routine.y),routine.z)
	setup()
	# Keep the classic layout for recorded tours. Migrate the old layout
	# preference only once so opting back into the full toolbar sticks.
	ui.day_home=not visiting and (test.is_empty() or test=="daybook")
	var first_run=not cfg.has_section("home") and (test.is_empty() or test in ["welcome","beacon"])
	var simple=cfg.get_value("home","compact",first_run)==true
	if ui.day_home and not cfg.has_section("daybook"): simple=true
	ui.configure_home(simple and not visiting)
	arrive()
	frame(1.)
	set_light()
	if online and not visiting:
		if net.state==null: save()
		if net.note!="":
			ui.notify(net.note)
			net.note=""
	if invalid:
		get_tree().quit(2)
		return
	if run_args.has("--preview"):
		await capture("first")
		get_tree().quit()

	if not test.is_empty():
		await load("res://tests/%s.gd"%test).new().run(self)

func capture(tag):
	if DisplayServer.get_name()=="headless":
		await get_tree().process_frame
		return
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var path="res://.tools/" if OS.has_feature("editor") else "user://"
	img.save_png(path+tag+".png")

func update_home():
	for i in rooms.size(): rooms[i].grow_home(layout.home_level,roof if i==0 else null,0,self)

func framing():
	return maxf([11.98,13.85,16.7][layout.home_level],7.04*floors+3.29+4.46*int(layout.home_level==2))

func frame(dt):
	var h=framing()
	if follow>=0:
		var pet=pets[follow]
		var focus_x=pet.position.x-pet.rest*.59
		if visit and visit.includes(follow): focus_x=rooms[visit.host.idx].plan.together()
		pan=Vector2(focus_x,pet.position.y+1.07-H*floors*.5+.72*pet.rest-1.82*int(layout.home_level==2))
		confine()
	var target=Vector3(0,H*floors*.5+.74+1.82*int(layout.home_level==2),0)+Vector3(pan.x,pan.y,0)
	var blend=1.-exp(-dt*9.)
	camera.size=lerpf(camera.size,h/zoom,blend)
	camera.position=camera.position.lerp(target+camera.basis.z*29.,blend)
	bg.texture=preload("res://game/seasons.gd").picture(day,false,preload("res://assets/dusk.png"))
	for room in rooms: room.climate(day)
	bg.pixel_size=camera.size*1.15/bg.texture.get_height()
	bg.offset=Vector2(-camera.position.x*9,-camera.position.y*2.)

func _process(dt):
	frame(dt)
	if visiting:
		for pet in pets: pet.step(dt,hour,0.)
		if guest: guest.animate(dt)
	elif skipping():
		advance_to_rent()
	elif (ui.panel in ["",ui.RESIDENCE,ui.STREET,ui.LISTINGS,"旅行手帐","旅游城","铁路局","街区","店内","世界地图","同桌","农庄","郊游","漫步"] or ui.in_apartment() or ui.at_resort()) and speed>0: advance(dt*[0.,1.,3.,8.][speed]/22.)
	set_light()
	save_clock+=dt
	if save_clock>=10.:
		save_clock=0.
		save()
const SkyLight=preload("res://game/seasons.gd")
func set_light():
	var light=SkyLight.light(day,hour,ui.tick)
	for room in rooms: room.illuminate(light,economy)
	bg.modulate=light.sky
	sun.rotation_degrees=Vector3(-29.-light.sun*24.,light.angle*47.,0.)
	sun.light_color=light.key
	sun.light_energy=.41+light.beam*.75+light.gold*.18
	sun.shadow_opacity=.34+.24*light.beam
	var env=camera.environment
	env.ambient_light_color=Color("c2ceff").lerp(Color("ffebd5"),light.sun)
	env.ambient_light_energy=.39+light.sun*.17
	env.glow_hdr_threshold=1.22-.28*light.night
	env.glow_intensity=.36+.16*light.night
	env.tonemap_exposure=.75+.045*light.night

const HUD=preload("res://game/daybook_ui.gd")
const SAVE_PATH="user://snowhouse.cfg"
var dragging=false
var pressed=false
var origin=Vector2.ZERO
var follow=-1
var last_speed=1
var save_path=SAVE_PATH

func setup():
	ui=HUD.new()
	ui.g=self
	var layer=CanvasLayer.new()
	layer.layer=1
	add_child(layer)
	layer.add_child(ui)
	ui.size=viewport_size

func screen(pet,y):
	return camera.unproject_position(pet.global_position+Vector3.UP*y)

func space(p):
	var origin3=camera.project_ray_origin(p)
	var ray=camera.project_ray_normal(p)
	return origin3+ray*((.9-origin3.z)/ray.z)

func outside(p):
	var point=space(p)
	return absf(point.x)>7.32 or point.y>floors*H+1.5-absf(point.x)*.163 or point.y<-.84

func resident_at(v):
	for pet in pets:
		if not pet.visible or (pet is Plush and pet.across_door>.5): continue
		var y=v.y-(pet.position.y-.062)
		if y<0. or y>=3.52*Plush.ROOM_SCALE+.44*pet.rest: continue
		var center=pet.position.x-.59*pet.rest
		var radius=1.2 if pet.rest>=.45 else (.53 if y<.84 else .82)
		if absf(center-v.x)<radius and (pet.rest<.45 or y>1.25): return pet.idx
	return -1

func hit(p):
	if building: return ""
	var v=space(p)
	if guest and absf(v.x-guest.position.x)<1.23 and v.y>-.38 and v.y<2.04: return "guest"
	var i=floori(v.y/H)
	if i<0 or i>=floors or absf(v.x)>7.05: return ""
	var x=v.x
	var y=v.y-i*H
	if resident_at(v)>=0: return "pet"
	if y>3.51 and (absf(absf(x)-6.12)<.67 or absf(x+5.12)<.84 or absf(x-4.33)<.84): return "light"
	return rooms[i].activity_at(x,y)

func furnishing_changed(i):
	if visit and visit.host.idx==i:
		visit.finish()
		visit=null
	if i<tenants:
		var actor=pets[i]
		if actor.rest>0.: actor.position.x=rooms[i].plan.target(2)
		if actor.goal==6 and rooms[i].plan.spots[Room.Plan.FIRE]==null:
			actor.direct(0)
			town.order(i,-1)
		actor.seated=0.
		actor.furniture=-1
		actor.action=0
		actor.place(0.)

func hint(p):
	var id=hit(p)
	if id=="pet":
		var pet=pets[resident_at(space(p))]
		return "%s · %s  ♡"%[Spirit.NAMES[pet.idx],pet.activity_label()]
	return {"warm":"烤烤火","flowers":"给花篮浇水","table_flowers":"照顾桌花","stars":"看星星","bed":"去休息","snow":"看雪","food":"吃点心","read":"读故事","plant":"照顾花草","guest":"查看入住申请","door":"查看房间","light":"开关灯"}.get(id,"")

func reset_camera():
	follow=-1
	pan=Vector2.ZERO
	zoom=1.

func watch(i):
	if i<0 or i>=pets.size(): return
	follow=i
	zoom=framing()/4.65

func scale_at(p,k):
	follow=-1
	var old=zoom
	zoom=clampf(zoom*k,1.,framing()/4.5)
	pan+=(p-viewport_size*.5)*Vector2(1,-1)*camera.size/810.*(1.-old/zoom)
	confine()

func confine():
	var width=framing()/zoom
	var side=maxf(0,8.+[0.,2.27,3.92][layout.home_level]-width*.7)
	var vertical=maxf(0,H*floors*.5+1.65+1.82*int(layout.home_level==2)-width*.42)
	pan.x=clampf(pan.x,-side,side)
	pan.y=clampf(pan.y,-vertical,vertical)

func _input(e):
	if not ui or building or skipping(): return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
		toggle_fullscreen()
		return
	if visiting:
		ui.tour_input(e)
		return
	if ui.watch_id>=0:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			ui.end_watch()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT: ui.end_watch()
			elif e.button_index==MOUSE_BUTTON_LEFT:
				var control=ui.at(e.position)
				if control in ["changeWatch","watchSpeed","stopWatch"]: ui.act(control)
		return
	if ui.framing and ui.panel=="世界地图":
		ui.frame_input(e)
		return
	if ui.panel==ui.STREET:
		ui.street_input(e)
		return
	if ui.panel==ui.RESIDENCE:
		ui.living_input(e)
		return
	if ui.panel=="朋友圈":
		ui.circle_input(e)
		return
	if ui.panel=="旅行手帐":
		ui.journey_input(e)
		return
	if ui.panel=="旅游城":
		ui.city_input(e)
		return
	if ui.panel=="铁路局":
		ui.line_input(e)
		return
	if ui.panel==ui.RAIL_VIEW:
		ui.rail_input(e)
		return
	if ui.panel==ui.ROUTE_VIEW:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE: ui.act("leaveRoute")
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT or ui.at(e.position)=="leaveRoute": ui.act("leaveRoute")
			elif e.button_index==MOUSE_BUTTON_LEFT: ui.aim_route(e.position)
		return
	if ui.panel==ui.PROMENADE:
		ui.promenade_input(e)
		return
	if ui.panel==ui.STUDIO:
		ui.studio_input(e)
		return
	if ui.panel==ui.STAR:
		ui.star_input(e)
		return
	if ui.panel in ["屋内","店内"] and ((e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT)):
		ui.act("mapBack" if ui.panel=="屋内" or ui.map_shop else "close")
		return
	if ui.panel=="店铺布置":
		ui.decor_input(e)
		return
	if ui.panel==ui.EDIT:
		ui.design_input(e)
		return
	if ui.panel=="世界地图":
		ui.world_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				ui.panel=""
				ui.immersive=false
				reset_camera()
			KEY_H:
				ui.immersive=not ui.immersive
				ui.panel=""
			KEY_SPACE:
				if speed: last_speed=speed; speed=0
				else: speed=last_speed
			KEY_F: reset_camera()
	if e is InputEventMagnifyGesture:
		scale_at(e.position,e.factor)
	if e is InputEventMouseMotion and pressed:
		if e.position.distance_to(origin)>5: dragging=true
		if dragging:
			follow=-1
			pan+=e.relative*Vector2(-1,1)*camera.size/810.
			confine()
	if not e is InputEventMouseButton: return
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		ui.panel=""
		ui.immersive=false
		reset_camera()
		return
	if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		if pressed and not dragging and not ui.immersive: click_world(e.position)
		pressed=false
		dragging=false
		return
	if not e.pressed: return
	if e.button_index==MOUSE_BUTTON_LEFT:
		if ui.immersive:
			ui.immersive=false
			return
		var id=ui.at(e.position)
		if id!="":
			ui.act(id)
			return
		if ui.panel!="":
			if not ui.panel_bounds().has_point(e.position): ui.panel=""
			return
		if e.double_click and hit(e.position)=="":
			reset_camera()
			return
		pressed=true
		origin=e.position
	elif ui.panel=="":
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: scale_at(e.position,1.15)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: scale_at(e.position,1./1.15)

func click_world(p):
	var id=hit(p)
	var i=floori(space(p).y/H)
	if id=="": return
	if id=="guest" or (i>=tenants and id!="light"):
		ui.act("招租申请")
	elif id=="pet": interact(resident_at(space(p)),0)
	elif id=="door":
		if pets[i] is Plush and pets[i].social_clip=="house":
			ui.home_open(i+daily.BASE)
			return
		ui.selected=i
		ui.panel=Spirit.NAMES[i]
	elif id=="light": switch_lamp(i)
	elif id=="flowers": interact(i,4,Room.Plan.BLOOM)
	elif id=="table_flowers": interact(i,4,Room.Plan.TABLE)
	elif id=="stars": interact(i,5,Room.Plan.TABLE)
	else: interact(i,["pet","food","bed","read","plant","snow","warm"].find(id))

# Guests choose a free neighbour during an afternoon or evening break.
# A landlord's explicit interaction, sleep or pending wish takes priority.
func social_break():
	if visit or outing or tenants<2 or building or ui.panel!="" or follow>=0 or ties.last_visit>=day: return
	if not ((hour>=14. and hour<16.) or (hour>=19.5 and hour<21.)): return
	for k in tenants:
		var i=(day+k)%tenants
		var j=(i+1)%tenants
		if not available(i) or not available(j): continue
		ties.last_visit=day
		invite_neighbor(i,false)
		return

func available(i):
	if daily.action(daily.BASE+i): return false
	var pet=pets[i]
	return pet.needs.x>28. and pet.clock>12. and pet.affection<=0. and pet.goal!=2 and pet.rest<=0. and pet.needs.y>27. and town.requested[i]<0

func errands(hours):
	if outing:
		if outing.step(self,hours):
			outing=null
			save()
		return
	if visit or building or follow>=0 or hour<9. or hour>=18.: return
	for k in tenants:
		var i=(k+day)%tenants
		var actor=pets[i]
		if not actor is Plush or not available(i) or actor.goal!=0 or actor.journal.done.get("逛店")==day: continue
		for j in 3:
			var shop=(j+i)%3
			if Outing.open(self,shop):
				outing=Outing.new(self,actor,shop)
				return

func call_home():
	if outing:
		outing.finish()
		outing=null

func invite_neighbor(i,manual=true):
	if tenants<2 or i>=tenants: return
	call_home()
	if visit:
		visit.finish()
		visit=null
	var neighbor=(i+1)%tenants
	for k in [i,neighbor]: daily.tasks[daily.BASE+k]=[]
	visit=preload("res://game/visit.gd").new(pets[i],pets[neighbor])
	for k in [i,neighbor]: town.order(k,-1)
	if manual: watch(i)
	ties.last_visit=day
	if not speed: speed=1
	ui.notify(Spirit.NAMES[neighbor]+"要来"+str(i+1)+"楼串门啦")

func interact(i,a,furniture=-1):
	if i<0 or i>=tenants or a<0: return
	if outing and outing.actor.idx==i: call_home()
	var pet=pets[i]
	if a>0:
		if visit and visit.includes(i):
			visit.finish()
			visit=null
		daily.tasks[daily.BASE+i]=[]
		town.order(i,a)
	if a==0 and pet.rest>.8:
		ui.notify(Spirit.NAMES[i]+"睡得正香，轻轻替它掖好被角。")
		ui.feedback.append([pet,1.15])
		return
	if a==0:
		daily.company[daily.BASE+i]=mini(100,daily.company[daily.BASE+i]+8)
		pet.needs.z=minf(100,pet.needs.z+6)
		pet.affection=1.21
		chimes.ding([784,988])
		ui.feedback.append([pet,1.15])
		if "care" not in planet.totals or ("care" in planet.daily and "care" not in planet.finished):
			planet.event("care")
			save()
		ui.notify(["房东，耳朵也想被摸摸。","尾巴今天很蓬松呢，房东！","呼噜呼噜……"][i])
	else:
		pet.direct(a,9. if a==2 else 5.,furniture)
		ui.notify(Spirit.NAMES[i]+"去"+Spirit.ACTIVITIES[a]+"啦")
	if speed==0: speed=1

func switch_lamp(i):
	rooms[i].automatic=false
	rooms[i].lights(not rooms[i].lit)
	chimes.ding([659] if rooms[i].lit else [392])
	save()

func sync_light(i):
	var room=rooms[i]
	if not room.automatic: return
	var awake=i>=tenants or pets[i].rest<.83 or not pets[i].journal.night(i,hour)
	if awake!=room.lit: room.lights(awake)

func cost():
	return layout.Flats.COST[floors] if floors<3 else 0

func income():
	return leases.income(tenants)+layout.Flats.rent(layout.plots,-1,town.money)

func expand():
	if building or floors>=3 or coins<cost(): return
	building=true
	reset_camera()
	town.log_entry(day,"加盖第 %d 层    −%d"%[floors+1,cost()])
	coins-=cost()
	floors+=1
	add_floor(floors-1)
	rooms.back().grow_home(layout.home_level,null,0,self)
	var room=rooms.back()
	room.scale.y=.001
	save()
	var tween=create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(roof,"position:y",floors*H+.8,.95)
	tween.parallel().tween_property(room,"scale:y",1.,.95).set_delay(.33)
	tween.tween_property(roof,"position:y",floors*H,.39)
	await tween.finished
	building=false
	chimes.ding([392,523,659,784])
	ui.floor_ready()

func invite():
	if tenants>=floors: return false
	return agree(tenants,Leases.BASE[tenants],Leases.PREFERRED[tenants])

func agree(i,price,length):
	if building or i<0 or i>tenants or i>=floors: return false
	if not leases.sign(i,price,length,town.bond[i],day,hour): return false
	if i<tenants:
		chimes.ding([659,784,1047])
		ui.notify(Spirit.NAMES[i]+"签好租约啦，每天 %d 金币，共 %d 天"%[price,length])
		save()
		return true
	if guest: guest.queue_free()
	guest=null
	rooms[i].dress_door(true)
	ui.construction_start=ui.tick
	var pet=add_pet(tenants)
	pet.position.x=5.19
	if pet is Plush:
		pet.journal.done["乔迁"]=leases.first_day[i]
		pet.journal.log_event(day,hour,"把行李搬进了新家")
		# Walk from the door to the flowers or telescope.
		(pet as Plush).direct(4 if i==1 else 5,5.8,Room.Plan.TABLE)
	else: pet.goal=4
	pet.affection=1.
	tenants+=1
	board.story=-1
	ui.awaiting_rent=ui.compact
	chimes.ding([659,784,1047])
	arrive()
	ui.notify("欢迎"+Spirit.NAMES[tenants-1]+"住进 "+str(tenants)+" 楼！")
	save()
	return true

func dawn():
	var today=estate.forecast(self,true)
	var prior_relief=town.money.relief.reduce(func(a,b):return a+b,0)
	var paid=leases.collect(day,tenants)+layout.Flats.rent(layout.plots,day,town.money)
	if paid>0:
		town.log_entry(day,"公寓租金    +%d"%paid)
		coins+=paid
	var waived=town.money.relief.reduce(func(a,b):return a+b,0)-prior_relief
	if waived: town.log_entry(day,"住房困难减免 %d · 已从应收中扣除"%waived)
	var net_services=estate.settle(self,paid,today)
	var note="清晨收租   +%d 金币"%paid
	if net_services: note+="   设施净收 %+d"%net_services
	if leases.pending(tenants) or layout.pending_rent(): note+="    ·    有租约到期，等你续谈"
	if ui.awaiting_rent or ui.receipt or skipping():
		ui.show_receipt(paid,net_services)
	else: ui.notify(note)

# Run the same simulation as normal play, including midnight, leases and work.
# Bound each frame so the window stays responsive on a large planet.
var rent_day=0
func skipping():
	return rent_day>0

func skip_to_rent():
	if visiting or building or skipping(): return
	rent_day=leases.next_day(day,hour)
	for pet in pets:
		if pet is Plush: pet.defer_texture=true
	pressed=false
	dragging=false

func advance_to_rent():
	var started=Time.get_ticks_usec()
	while skipping():
		# Land on midnight and 06:00 exactly, even from a fractional minute.
		var target=24. if day<rent_day else 6.
		advance(minf(.05,target-hour))
		if day==rent_day and hour>=6.:
			rent_day=0
			for pet in pets:
				if pet is Plush:
					pet.defer_texture=false
					pet.update_texture()
			save()
			return
		if Time.get_ticks_usec()-started>=12000: break

func advance_clock(hours):
	var settled=false
	var left=hours
	while left>0.:
		var before=hour
		var elapsed=minf(left,floor(before)+1.-before)
		commute.advance(self,elapsed)
		coins+=town.advance(elapsed,day)
		hour+=elapsed
		left-=elapsed
		var village=town.money.village
		village.reunion(self)
		if floori(before*60.)!=floori(hour*60.):
			layout.Hotel.services(self,before)
			if trains.step(self,before): settled=true
			community.settle(self)
			if daily.settle(self): settled=true
		if floor(hour)>floor(before):
			if hour in [8.,14.] and town.money.morning(self,false,true,int(hour==14.)): settled=true
			if city.hourly(self): settled=true
			if social.hourly(self): settled=true
			village.hourly(self,int(hour))
			var paid=town.money.shop(self,int(hour),commute.trips)
			if paid>0:
				coins+=paid
				settled=true
		commute.dispatch(self,int(hour) if floor(hour)>floor(before) else -1)
		if floor(hour)>floor(before):
			town.money.chapters.hourly(self)
			community.hourly(self)
			daily.hourly(self)
			settled=true
		if before<6. and hour>=6.:
			dawn()
			settled=true
		if hour>=24.:
			planet.sync(self)
			day+=1
			village.new_day(self)
			planet.next_day(day,town.has_store())
			settled=true
			hour=0.
			ui.notify("新的一天，信箱里有精灵的来信")
	var social_news=nature.step(self)
	if social_news!="":
		if not ui.quiet_visit(): ui.notify(social_news)
		settled=true
	if board.step(self)>0:
		if ui.panel==ui.LISTINGS: chimes.ding([659,988])
		else: ui.notify("收到新的看房申请，点招租查看")
		settled=true
	if settled or town.receipts_changed:
		town.receipts_changed=false
		save()

func advance(hours):
	advance_clock(hours)
	household.advance(self,hours)
	for pet in pets:
		var p=screen(pet,1.67)
		pet.look=(ui.pointer-p)*Vector2(1,-1)/310.
		pet.look=pet.look.limit_length(1.)
		var id=daily.BASE+pet.idx
		if pet is Plush:
			var task=daily.action(id)
			pet.home_duty(task!=0 and not daily.in_bed(id) and task!=daily.READ and not daily.occupied(self,id))
		if pet is Plush and daily.action(id) and not daily.occupied(self,id):
			var aim=2 if daily.in_bed(id) else 3 if daily.action(id)==daily.READ else -1
			if aim>=0:
				if pet.goal!=aim: pet.direct(aim,2.)
				else: pet.timer=maxf(pet.timer,1.)
		pet.step(hours*22.,hour,hours)
		if pet is Plush: sync_light(pet.idx)
		var event=town.observe(pet.idx,pet.action if pet.affection<=0. else 0,hours,day)
		if event!="":
			ui.notify(Spirit.NAMES[pet.idx]+"  ·  "+event)
			save()
	social_break()
	errands(hours)
	if visit and visit.advance(self,hours*22.): visit=null
	if guest: guest.animate(hours*22.)

func save():
	if visiting or (online and net.token==""): return OK
	planet.sync(self)
	var current=planet.xp()
	if current>last_xp and ui:
		ui.reward(current-last_xp,planet.level()>last_rank)
		last_xp=current
		last_rank=planet.level()
	if skipping() or (not online and (demo or DisplayServer.get_name()=="headless") and save_path==SAVE_PATH): return OK
	var cfg=ConfigFile.new()
	for key in ["day","hour","coins","floors","tenants","themes"]:
		cfg.set_value("home",key,get(key))
	for pet in pets:
		if pet is Plush:
			pet.journal.write(cfg,pet.idx)
			cfg.set_value("using",str(pet.idx),pet.furniture)
		cfg.set_value("needs",str(pet.idx),pet.needs)
		cfg.set_value("routine",str(pet.idx),Vector3(pet.position.x,pet.goal,pet.timer))
	town.write(cfg)
	leases.write(cfg)
	board.write(self,cfg)
	beacon.write(cfg)
	if railway.ready(self): railway.write(cfg)
	if trains.unlocked(self): trains.write(cfg)
	city.write(cfg)
	journey.write(self,cfg)
	social.write(self,cfg)
	daily.write(self,cfg)
	community.write(self,cfg)
	town.money.chapters.write(self,cfg)
	daybook.write(cfg)
	nature.write(cfg)
	layout.write(cfg)
	estate.write(cfg)
	friends.write(cfg)
	ties.write(cfg)
	household.write(cfg)
	commute.refresh(self)
	commute.write(cfg)
	planet.write(cfg)
	cfg.set_value("home","compact",ui.compact)
	cfg.set_value("home","muted",chimes.muted)
	cfg.set_value("home","economy",economy)
	for i in floors:
		rooms[i].plan.write(cfg,i)
		cfg.set_value("automatic",str(i),rooms[i].automatic)
		cfg.set_value("lights",str(i),ui.old_light if ui and ui.panel==ui.EDIT and not ui.suite_edit and ui.selected==i else rooms[i].lit)
	var err=net.store_game(cfg) if online else cfg.save(save_path)
	if err!=OK and ui: ui.notify("保存失败，请检查磁盘空间")
	return err

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and ui:
		rent_day=0
		save()
