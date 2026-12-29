extends Node3D
const Park=preload("res://src/park.gd")
const Runner=preload("res://src/runner.gd")
const Lake=preload("res://src/lakeside.gd")
var lakeside=true
var NAMES=Lake.TITLES
var SITES=Lake.ZONES
const TEAM=Park.TEAM
const ROLES=["机动员","支援员","指挥员"]
const SKILLS=["疾行","同步","集结"]
const INFO=["短时加速，迅速穿过开阔地带","强化所在区域的占领进度","强化集结，让更多队员响应目标"]
const DURATION=210.0
const STRENGTH=260.
var camera=Camera3D.new()
var terrain
var lighting
var ambience
var hud
var audio
var link
var state="menu"
var tour=false
const Bike=preload("res://src/bike.gd")
const Athlete=preload("res://src/athlete.gd")
var relay=preload("res://src/relay.gd").new()
var profile=preload("res://src/profile.gd").new()
var weather
var race=preload("res://src/race.gd").new()
var riding=false
var bike
var cockpit
var bike_speed=0.
var steering=0.
var lean=0.
var travelled=0.
var last_heading=0.
var photo=preload("res://src/photo.gd").new()
var role=0
var selected=0
var express=false
var side=0
var current_round=1
var table_at_finish=[]
var participated=false
var team_objectives=[2,2]
var team_clocks=[0.,0.]
var team_rallies=[0.,0.]
var squad=2
var squad_spawn=-1
var drop_partner=""
var shoulder_room=1.
var _entry_path:Curve3D
var _entry_rotation=Quaternion.IDENTITY
var issued_target=-1
var order_id=0
var awaiting_order=0.
var roster=preload("res://src/squad.gd").new()
func squad_members():
	return roster.members(self)
func allow_squad_spawn():
	return not tour and (running or (link.mode==2 and link.snapshot.get("started",false)))
func select_member(index):
	if not allow_squad_spawn():return
	var list=squad_members()
	if index<0 or index>=list.size():return
	var person=list[index]
	if roster.landing(self,person)==null:
		notice("队员暂时无法接应，请选择其他出发点")
		return
	selected=0
	relay.next_spawn=0
	squad_spawn=person.id
	audio.cue("click")
var paused=false
var muted=false
var sunlight:DirectionalLight3D
var daylight:Environment
var third_person=false
var elapsed=0.
var dive=0.
var pos=Vector2.ZERO
var yaw=0.
var pitch=0.
var lift=0.
var vy=0.
var walking=0.
var stride=0.
var swim=false
var water_depth=0.
var swim_velocity=Vector2.ZERO
var swimming_fx
var swim_camera_y=0.
var water_line=-1.05
var crouch=0.
var human
var hands
var overview=Vector3.ZERO
var look=Vector3.ZERO
var units=[]
var visitors={}
var claims=[]
var control_side=[]
var points=[]
var timer=DURATION
var running=false
var bonus_site=-1
var bonus_cycle=-1
var bonus_seconds=0.
var held=0.
var is_closing=false
var noise=RandomNumberGenerator.new()
var score=0
var caps=0
var pulse_id=0
var active=0.
var cooldown=0.
var alert=""
var alert_time=0.
var wave
var beam
var wave_time=0.
var last_foot=0.
var underwater
var current_site=-1
var order_time=0.
var match_id=0
var network_timer=0.
var last_mode=0
var drag_sensitivity=.0022
var skip_ui=false
var world_root
var online=false
func _ready():
	get_tree().auto_accept_quit=false
	photo.game=self
	race.game=self
	noise.seed=928
	camera.near=.035
	camera.far=2600.
	camera.current=true
	add_child(camera)
	audio=preload("res://src/sound.gd").new()
	add_child(audio)
	profile.setup(self)
	link=preload("res://src/link.gd").new()
	link.name="Link"
	add_child(link)
	hud=preload("res://src/hud.gd").new()
	hud.g=self
	add_child(hud)
	open_map(false)
	var args=OS.get_cmdline_user_args()
	if args.has("--verify-release") or args.has("--showcase"):
		var demo=preload("res://src/showcase.gd").new()
		add_child(demo)
		demo.start.call_deferred(self,args.has("--verify-release"))
	elif args.has("--quick-play"):
		quick_play.call_deferred()
func _set_side(team):
	if side==team:return
	side=team
	selected=0
	_avatar()
	if is_instance_valid(beam):beam.light_color=TEAM[side]
	if is_instance_valid(wave):wave.material_override=terrain.simple("33e3ff" if side==0 else "ff723e",.2,.28,1.8)
func open_map(is_tour, lake_map=true):
	swimming_fx=null
	water_line=-.32 if is_tour else -1.05
	water_depth=0.
	swim=false
	swim_velocity=Vector2.ZERO
	side=0
	last_mode=0
	current_round=1
	race.reset()
	weather=null
	if is_instance_valid(cockpit):cockpit.free()
	cockpit=null
	bike=null
	riding=false
	if world_root:
		world_root.free()
		if hands:hands.free()
		hands=null
		units.clear()
		visitors.clear()
		link.stop()
	online=false
	camera.environment=null
	tour=is_tour
	lakeside=lake_map and not tour
	NAMES=Lake.TITLES if lakeside else Park.NAMES
	SITES=Lake.ZONES if lakeside else Park.SITES
	photo.enabled=false
	race.enabled=false
	selected=2 if tour else 0
	world_root=Node3D.new()
	add_child(world_root)
	if tour:
		lighting=Node3D.new()
		lighting.name="TourSun"
		world_root.add_child(lighting)
		terrain=preload("res://src/campus.gd").new()
		world_root.add_child(terrain)
		var source=Park.new()
		source._lighting()
		for child in source.get_children():
			source.remove_child(child)
			lighting.add_child(child)
		daylight=source.env
		underwater=daylight.duplicate()
		source.free()
	else:
		terrain=Lake.new() if lakeside else Park.new()
		world_root.add_child(terrain)
		daylight=terrain.env
		underwater=daylight.duplicate()
		ambience=preload("res://src/atmosphere.gd").new()
		world_root.add_child(ambience)
	sunlight=world_root.find_children("*","DirectionalLight3D",true,false)[0]
	daylight.tonemap_exposure=.89
	daylight.fog_sun_scatter=.12
	daylight.glow_intensity=.31
	underwater.fog_density=.118
	underwater.fog_light_color=Color("387676")
	underwater.fog_light_energy=1.05
	underwater.fog_sun_scatter=.015
	underwater.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	underwater.ambient_light_color=Color("93c2bf")
	underwater.ambient_light_energy=1.04
	underwater.ssr_enabled=false
	underwater.fog_sky_affect=1.
	underwater.background_mode=Environment.BG_COLOR
	underwater.background_color=Color("274343")
	if not tour:
		weather=preload("res://src/weather.gd").new()
		world_root.add_child(weather)
		weather.setup(self)
	swimming_fx=preload("res://src/swim_fx.gd").new()
	world_root.add_child(swimming_fx)
	swimming_fx.setup(self)
	_reset()
	_avatar()
	_menu()
func _avatar():
	if is_instance_valid(human):human.free()
	if is_instance_valid(hands):hands.free()
	if is_instance_valid(cockpit):cockpit.free()
	cockpit=null
	bike=null
	human=Athlete.new() if tour else Runner.new()
	world_root.add_child(human)
	human.setup(side,0 if tour else role)
	hands=null
	if not tour:
		hands=human.make_view(camera,role)
		hands.hide()
	human.hide()
func choose_tour(mode):
	if not tour or state!="menu":return
	photo.enabled=mode=="photo"
	race.enabled=mode=="race"
func _reset():
	table_at_finish.clear()
	squad_spawn=-1
	drop_partner=""
	participated=false
	race.reset()
	travelled=0.
	match_id+=1
	photo.reset()
	for unit in units:unit.body.free()
	units.clear()
	for peer in visitors:visitors[peer].body.free()
	visitors.clear()
	control_side=[0,1,2,1,0]
	claims=[1.,-1.,0.,-1.,1.]
	points=[STRENGTH,STRENGTH]
	timer=DURATION
	current_site=-1
	running=false
	caps=0
	score=0
	active=0.
	cooldown=0.
	order_time=0.
	bonus_cycle=-1
	bonus_site=-1
	bonus_seconds=0.
	held=0.
	squad=2
	issued_target=-1
	order_id=0
	awaiting_order=0.
	roster.reset()
	team_objectives=[2,2]
	team_clocks=[0.,0.]
	team_rallies=[0.,0.]
	pulse_id=0
	network_timer=0.
	alert_time=0.
	wave_time=0.
	if is_instance_valid(wave):wave.hide();beam.hide()
	if tour:
		relay.reset(self)
		return
	for i in 5:flag_color(i)
	for i in 23:
		var squad_side=0 if i<11 else 1
		var j=i if squad_side==0 else i-11
		var loc=Vector2((8. if lakeside else 0.)+(j%4-1.5)*1.75,(62.+floor(j/4.)*2.8)*(1 if squad_side==0 else -1))
		if j in [3,4,5]:
			loc=SITES[2]+Vector2((j-4)*4.5,(9.+(j%2)*2.)*(1 if squad_side==0 else -1))
		elif j>=6:
			var zone=(0 if j%2 else 4) if squad_side==0 else (1 if j%2 else 3)
			loc=SITES[zone]+Vector2(noise.randf_range(-4,4),noise.randf_range(-4,4))
		var body=Runner.new()
		world_root.add_child(body)
		body.setup(squad_side,j%3)
		body.position=terrain.at(loc)
		body.rotation.y=0. if squad_side==0 else PI
		var u={"body":body,"p":loc,"team":squad_side,"target":-1,"path":PackedVector2Array(),"index":0,"speed":0.,"phase":noise.randf()*TAU,"delay":noise.randf_range(.1,2.6),"rate":noise.randf_range(4.3,6.1),"post":j,"wait":0.}
		units.append(u)
	relay.reset(self)
	if not is_instance_valid(wave):
		wave=MeshInstance3D.new()
		wave.mesh=TorusMesh.new()
		wave.mesh.inner_radius=.946
		wave.mesh.outer_radius=1.
		wave.mesh.rings=56
		wave.material_override=terrain.simple("33e3ff",.2,.28,1.8)
		wave.cast_shadow=0
		world_root.add_child(wave)
		wave.hide()
		beam=OmniLight3D.new()
		beam.light_color=TEAM[0]
		beam.omni_range=3.8
		world_root.add_child(beam)
		beam.hide()
func flag_color(i):
	terrain.flags[i].set_shader_parameter("color",TEAM[control_side[i]])
func _menu():
	alert_time=0.
	hud.options=false
	_dismount()
	online=false
	skip_ui=false
	state="menu"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	camera.environment=null
	camera.fov=55.
	human.hide()
	if hands:hands.hide()
	if tour:
		overview=Vector3(65,940,685)
		look=Vector3(-6,0,0)
	else:
		overview=Vector3(15,165,129)
		look=Vector3(0,0,-4)
	camera.position=overview
	camera.look_at(look)
	audio.music(false)
	paused=false
	hud.close_field()
func quick_play():
	if state!="menu":return
	if tour:open_map(false,true)
	squad_spawn=-1
	selected=0
	express=true
	deploy()
	express=false
func base_point(team):
	return Vector2(8.48 if lakeside else .48,64. if team==0 else -64.)
func spawn_point():
	if tour:return terrain.spots[selected].pos
	var direction=1. if side==0 else -1.
	var spawn=base_point(side)
	if express:spawn=SITES[2]+Vector2(1.85,17.)*direction
	elif selected>0:spawn=SITES[selected-1]+Vector2(2.5,4.7)*direction
	if terrain.blocked(spawn) or terrain.height(spawn)<-.85:
		var hub=SITES[selected-1] if selected>0 else base_point(side)
		for j in 12:
			var alt=hub+Vector2.UP.rotated(j*PI/6.)*4.
			if not terrain.blocked(alt) and terrain.height(alt)>-.7:return alt
		return hub
	return spawn
func deploy():
	if state!="menu":return
	if not tour and link.mode==2 and (not link.ready_to_play or link.snapshot.is_empty()):
		notice("正在等待房主，连接后再部署")
		return
	if link.mode==2:_set_side(link.my_team())
	if link.mode==2 and link.snapshot.get("lake",true)!=lakeside:
		notice("请选择与房主相同的地图后再加入")
		return
	if link.mode==2 and not link.snapshot.get("started",false):
		notice("等待房主完成部署")
		return
	if not tour and selected>0 and control_side[selected-1]!=side:selected=0
	if not tour:
		relay.charge=1.
		relay.warmup=0.
		relay.aiming=0.
	if tour and photo.enabled:photo.start()
	pos=spawn_point()
	drop_partner=""
	if squad_spawn>=0 and allow_squad_spawn():
		for member in squad_members():
			if member.id!=squad_spawn:continue
			var location=roster.landing(self,member)
			if location!=null:
				pos=location
				drop_partner=member.name
			break
		if drop_partner.is_empty():drop_partner="基地"
	squad_spawn=-1
	yaw=terrain.spots[selected].yaw if tour else (.067 if express else -.035)+side*PI
	pitch=-.024
	if tour:
		var aim=terrain.spots[selected].target-(terrain.at(pos)+Vector3.UP*1.6)
		pitch=clamp(atan2(aim.y,Vector2(aim.x,aim.z).length()),-.16,.33)
	if tour and race.enabled:race.start()
	human.position=terrain.at(pos)
	human.rotation.y=yaw
	human.show()
	human.pose(0.,0.,false)
	_entry_path=null
	if not tour:
		var hall=terrain.inside(pos)
		if hall:_prepare_hall_approach(hall)
	# Ease down along a clear line over the shoulder when a building is behind the avatar.
	shoulder_room=1.
	if not tour:
		var offset=Vector2(.82,4.25).rotated(-yaw)
		for step in range(1,21):
			if terrain.blocked(pos+offset*step/20.,.22):
				shoulder_room=(step-1)/20.
				break
	hud.close_field()
	dive=0.
	lift=0.
	vy=0.
	crouch=0.
	stride=0.
	walking=0.
	swim=false
	water_depth=0.
	swim_velocity=Vector2.ZERO
	state="drop"
	overview=camera.position
	look=overview-camera.global_basis.z*overview.distance_to(look)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	audio.cue("deploy")
	alert_time=0.
func _drop(dt):
	dive=minf(1.,dive+dt/3.68)
	var f=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var r=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var anchor=terrain.at(pos)
	var eye=anchor+Vector3.UP*1.59
	var ease=smoothstep(0.,.80,dive)
	var tail=smoothstep(.73,1.,dive)
	var behind=eye+(-f*4.25+r*.82)*shoulder_room+Vector3.UP*lerpf(2.7,1.66,shoulder_room)
	if shoulder_room<.05:behind-=f*.035
	var s=1.-pow(1.-ease,1.38)
	camera.position=overview.lerp(behind,s).lerp(eye,tail)
	camera.position+=Vector3.UP*sin(PI*ease)*minf(overview.y*.21,50.)+r*6.*sin(PI*ease)
	if not tour:
		var clearance=smoothstep(.28,.70,dive)
		# Preserve the high arc, then stay on the checked line through the final descent.
		var shoulder=behind.lerp(eye,tail)
		camera.position.x=lerpf(camera.position.x,shoulder.x,clearance)
		camera.position.z=lerpf(camera.position.z,shoulder.z,clearance)
	var aim=look.lerp(eye-Vector3.UP*.48,smoothstep(0.,.62,dive))
	aim=aim.lerp(eye+f*5.+Vector3.UP*tan(pitch)*5.,smoothstep(.77,1.,dive))
	camera.look_at(aim)
	camera.rotate_object_local(Vector3.BACK,sin(dive*TAU)*.044*(1.-tail))
	if _entry_path:_hall_approach(eye)
	camera.fov=55.+19.*smoothstep(.02,.8,dive)+sin(PI*dive)*16.
	human.visible=camera.position.distance_to(eye)>.87
	if dive>=1.:
		state="play"
		participated=true
		human.hide()
		if hands:hands.show()
		audio.music(not tour or photo.enabled or race.enabled)
		if not tour:
			running=true
			relay.local.protect=maxf(relay.local.protect,1.35)
			human.rotation.y=yaw
		if photo.enabled or race.enabled:return
		notice("已抵达  ·  "+terrain.spots[selected].name if tour else "按住左键连续射击   ·   右键聚焦   ·   R 充能",3.)
func notice(msg,dur:=2.4):
	alert=msg
	alert_time=dur
func action():
	if state!="play" or paused:return
	if tour and photo.enabled:photo.snap();return
	if tour or cooldown>0 or relay.down():return
	if role==1 and current_site<0:
		notice("进入旗帜周围的金色圆圈后同步")
		return
	pulse_id+=1
	cooldown=[10.,13.,17.][role]
	active=[3.4,4.2,7.][role]
	if role==2:command(squad,true)
	if role==1:
		relay._release(relay.local)
		if link.mode!=2:_boost_site(current_site,side)
	wave_time=.68
	wave.position=terrain.at(pos,.24)
	beam.position=camera.position+Vector3(0,-.3,0)
	wave.show()
	beam.show()
	audio.cue("pulse")
	notice(SKILLS[role]+"已启动")
func _boost_site(id,team):
	claims[id]=clampf(claims[id]+(.48 if team==0 else -.48),-1.,1.)
func _issue(team,id,rally):
	team_objectives[team]=id
	team_clocks[team]=15.
	if rally:team_rallies[team]=7.
	if team==side:
		squad=id
		order_time=15.
	for u in units:
		if u.team==team and u.post<(6 if rally else 3):plan(u,id)
func command(id,rally=false):
	if id<0 or id>=SITES.size() or tour:return
	order_id+=1
	if link.mode==2:awaiting_order=1.5
	issued_target=id
	squad=id
	order_time=15.
	if link.mode!=2:_issue(side,id,rally)
func _input(event):
	if not hud:return
	if event is InputEventMouseMotion and state=="play" and not paused and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*drag_sensitivity
		pitch=clamp(pitch-event.relative.y*drag_sensitivity,-1.43,1.43)
	if event is InputEventMouseButton and event.pressed and photo.underway and not paused:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:photo.lens=max(28.,photo.lens-3.)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:photo.lens=min(86.,photo.lens+3.)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if state=="play" and not paused:
			if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			elif tour:action()
			else:relay.press()
		elif state!="drop":hud.click(hud.get_local_mouse_position())
	if not event is InputEventKey or not event.pressed or event.echo:return
	if hud.editing():
		if event.keycode==KEY_ESCAPE:hud.close_field()
		elif event.keycode==KEY_ENTER:hud.connect_client()
		return
	var k=event.keycode
	if k==KEY_F11:
		var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if k==KEY_M:
		muted=not muted
		profile.save(self)
		notice("静音" if muted else "声音已开启")
	if k==KEY_ESCAPE:
		if hud.options:hud.options=false;return
		if state=="drop":dive=1.;return
		if state=="play":pause_game(not paused)
		elif state=="end":leave_room()
		elif state=="menu" and online:hud.close_field();online=false
		return
	if hud.options:return
	if state=="end" and k==KEY_ENTER:
		if link.mode!=2:restart()
		return
	if state=="menu":
		if k==KEY_SPACE and not tour:quick_play()
		elif k==KEY_ENTER or k==KEY_SPACE:deploy()
		if k>=KEY_7 and k<=KEY_9 and not tour:select_member(k-KEY_7)
		if k==KEY_TAB:
			if tour:open_map(false,true)
			elif lakeside:open_map(false,false)
			else:open_map(true)
		if k==KEY_P and tour:choose_tour("walk" if photo.enabled else "photo")
		if k==KEY_G and tour:choose_tour("walk" if race.enabled else "race")
		if k>=KEY_1 and k<=KEY_6:
			if tour:selected=mini(k-KEY_1,terrain.spots.size()-1)
			elif k<=KEY_3:role=k-KEY_1;_avatar()
		return
	if state!="play" or paused:return
	if not tour and relay.down():
		if k>=KEY_1 and k<=KEY_6:
			var destination=k-KEY_1
			if destination==0 or control_side[destination-1]==side:
				relay.next_spawn=destination
				squad_spawn=-1
		elif k>=KEY_7 and k<=KEY_9:select_member(k-KEY_7)
		return
	if k==KEY_B and not tour:_toggle_bike()
	if k==KEY_SPACE and lift<=.001 and not swim and not riding:vy=5.3
	if k==KEY_E:action()
	if k==KEY_R and not photo.underway and not race.underway:
		if tour:redeploy()
		else:relay.recharge()
	if k==KEY_F and not tour:redeploy()
	if k==KEY_H and not photo.underway and not race.underway:skip_ui=not skip_ui
	if k==KEY_V and not photo.underway:third_person=not third_person
	if k==KEY_Q and not tour:
		var best=-2.
		var target=0
		for i in 5:
			var distance=(SITES[i]-pos).normalized().dot(Vector2(-sin(yaw),-cos(yaw)))
			if distance>best:best=distance;target=i
		command(target)
		notice("小队目标  /  "+NAMES[target])
		audio.cue("click")
func pause_game(v):
	paused=v
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if v else Input.MOUSE_MODE_CAPTURED
func _prepare_round():
	current_round=link.round_id
	_reset()
	selected=2 if tour else 0
	_menu()
func leave_room():
	link.stop()
	last_mode=0
	_set_side(0)
	_prepare_round()
func restart():
	if state=="end" and link.mode==1:
		link.next_round()
		_prepare_round()
		notice("房间已保留，可直接部署下一局",3.)
	else:leave_room()
func redeploy():
	if not tour and relay.down():
		pause_game(false)
		return
	if race.underway:race.reset()
	if photo.underway:photo.reset()
	selected=selected if tour else 0
	_menu()
func _dismount():
	riding=false
	bike_speed=0.
	steering=0.
	lean=0.
	if is_instance_valid(bike):bike.hide()
	if is_instance_valid(cockpit):cockpit.hide()
func _toggle_bike():
	if riding:
		_dismount()
		audio.cue("click")
		return
	if swim or lift>.04 or terrain.height(pos)<-1.05 or terrain.blocked(pos,.76):
		notice("请在开阔的干地上骑行")
		return
	if not bike:
		bike=Bike.new()
		human.add_child(bike)
		bike.setup(TEAM[side])
		cockpit=bike.make_view(camera)
	riding=true
	bike.show()
	last_heading=yaw
	bike_speed=minf(5.,walking)
	crouch=0.
	vy=0.
	audio.cue("click")
func _cycle(dt,axis,sprint):
	var brake=Input.is_key_pressed(KEY_SPACE) or axis.y>0.
	var target=0. if brake or axis.y>=0. else (16.8 if sprint else 11.5)
	bike_speed=move_toward(bike_speed,target,dt*(22. if brake else (7.2 if target>0. else 3.8)))
	yaw-=axis.x*dt*lerpf(1.9,1.36,bike_speed/17.)
	var turn=wrapf(yaw-last_heading,-PI,PI)/maxf(dt,.001)
	last_heading=yaw
	steering=lerpf(steering,clampf(turn*.28,-.58,.58),1.-exp(-dt*9.))
	lean=lerpf(lean,clampf(turn*bike_speed*.019,-.42,.42),1.-exp(-dt*6.))
	var forward=Vector2.UP.rotated(-yaw)
	var start=pos
	var n=maxi(1,ceili(bike_speed*dt/.28))
	for step in n:
		var next=pos+forward*bike_speed*dt/n
		if terrain.blocked(next,.72):
			bike_speed=0.
			break
		pos=next
		if terrain.height(pos)<-1.05:
			_dismount()
			notice("已下车")
			break
	travelled+=start.distance_to(pos)
	if riding:
		cockpit.visible=not third_person
		bike.ride(travelled,steering,lean)
func _offline_view(dt):
	relay.local_pose=move_toward(relay.local_pose,1.,dt*2.35)
	var foot=terrain.at(pos)
	if relay.local_pose<.2:human.rotation.y=yaw
	human.position=foot
	human.lost_pose(relay.local_pose)
	if hands:hands.hide()
	camera.environment=null
	var focus_point=foot+Vector3.UP*1.02
	var delta=Vector3(sin(yaw),0.,cos(yaw))*3.5+Vector3.UP*1.16
	var endpoint=focus_point
	for j in range(1,15):
		var v=focus_point+delta*(j/14.)
		if terrain.blocked(Vector2(v.x,v.z)):break
		endpoint=v
	camera.position=camera.position.lerp(endpoint,1.-exp(-dt*6.5))
	human.visible=camera.position.distance_to(focus_point)>.68
	if camera.position.distance_to(focus_point)>.12:
		var target=Transform3D(Basis.IDENTITY,camera.position).looking_at(focus_point+Vector3.UP*.12,Vector3.UP if Vector2(camera.position.x-pos.x,camera.position.z-pos.y).length()>.01 else Vector3.FORWARD)
		camera.quaternion=camera.quaternion.slerp(target.basis.get_rotation_quaternion(),minf(1.,dt*7.))
	camera.fov=lerpf(camera.fov,62.,dt*4.)
func _walk(dt):
	if not tour and relay.down():
		_offline_view(dt)
		return
	var zoom=not tour and not riding and not swim and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	relay.aiming=move_toward(relay.aiming,1. if zoom else 0.,dt*6.)
	relay.local_pose=move_toward(relay.local_pose,0.,dt*2.85)
	var axis=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	var sprint=Input.is_key_pressed(KEY_SHIFT)
	var speed=(10.8 if tour else 8.3) if sprint else 5.1
	if active>0 and role==0:speed*=1.85
	var low=not riding and (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C))
	crouch=move_toward(crouch,1. if low else 0.,dt*5.)
	if low:speed*=.54
	if swim:speed=3.7 if sprint else 2.7
	var was_swimming=swim
	if riding:
		_cycle(dt,axis,sprint)
	else:
		var direction=axis.rotated(-yaw)*speed*(1.-relay.aiming*.33)
		if swim:
			swim_velocity=swim_velocity.lerp(direction,1.-exp(-dt*(4.2 if axis.length_squared()>.01 else 5.4)))
			direction=swim_velocity
		else:swim_velocity=direction.limit_length(3.7)
		var move=direction*dt
		var next=pos+Vector2(move.x,0)
		if not terrain.blocked(next):pos=next
		next=pos+Vector2(0,move.y)
		if not terrain.blocked(next):pos=next
	var y=terrain.height(pos)
	var water=water_line
	swim=y<water-(.64 if was_swimming else .74)
	if swim:
		var max_depth=clampf(water-y-.82,0.,1.80)
		var sink=low and not Input.is_key_pressed(KEY_SPACE)
		water_depth=minf(max_depth,move_toward(water_depth,max_depth if sink else 0.,dt*(1.82 if sink else 2.35)))
		if not was_swimming:swim_camera_y=water+.32
	else:water_depth=0.
	vy-=dt*15.
	lift+=vy*dt
	if lift<=0. or swim:lift=0.;vy=0.
	walking=bike_speed if riding else lerpf(walking,axis.length()*speed,1.-exp(-dt*10.))
	if swim:walking=swim_velocity.length()
	stride+=dt*((2.6+minf(walking,3.7)*.85) if swim else walking*1.63)
	var bob=.004*sin(travelled*5.) if riding else sin(stride*2.)*.032*min(1.,walking/5.)
	var eye=y+1.59+lift+bob-crouch*.59
	if swim:
		var floating=.026*sin(stride)+.021*sin(elapsed*2.32)
		eye=maxf(y+.40,water+.255-water_depth+floating)
		swim_camera_y=lerpf(swim_camera_y,eye,1.-exp(-dt*22.))
		eye=maxf(y+.36,swim_camera_y)
	camera.position=Vector3(pos.x,eye,pos.y)
	camera.rotation=Vector3(pitch,yaw,lean*.31 if riding else -axis.x*.012)
	camera.fov=lerpf(camera.fov,photo.lens if photo.underway else lerpf(74.+minf(10.,maxf(walking-5.,0.)*1.6),51.,relay.aiming),minf(1.,dt*11.))
	human.visible=third_person
	if third_person:
		human.position=Vector3(pos.x,water-water_depth if swim else y+lift-crouch*.18,pos.y)
		human.rotation.y=yaw
		if relay.local_pose>0.:human.restore_pose(1.-relay.local_pose)
		elif riding:human.cycle_pose(travelled,steering,lean)
		else:
			human.pose(stride,walking,swim)
			if swim and water_depth>.04:Athlete.water_pose(human,stride,walking,smoothstep(.04,.68,water_depth))
		var start=camera.position
		var follow=camera.global_basis.z*4.0+camera.global_basis.x*.64+Vector3.UP*.8
		if swim:
			var submerged=smoothstep(.14,.87,water_depth)
			follow=camera.global_basis.z*3.3+camera.global_basis.x*.35
			follow.y=lerpf(maxf(.77,follow.y+.6),clampf(follow.y*.44,-.16,.21),submerged)
		for i in range(1,13):
			var test=start+follow*i/12.
			var q=Vector2(test.x,test.z)
			if terrain.blocked(q) or terrain.height(q)+.25>test.y:break
			if not tour and not _hall_camera_clear(q,test.y):break
			camera.position=test
		if camera.position.distance_to(start)<.72:human.hide()
	camera.environment=underwater if swim and camera.position.y<water else null
	if hands:
		hands.visible=not swim and not third_person and not riding
		hands.position=Vector3(.008*sin(stride),bob*.46-.018*max(0.,walking-5.)/4.,0)
		hands.rotation=Vector3(.015*sin(stride),.012*sin(stride*.5),-.035*axis.x)
		hands.position+=Vector3(-.055,-.014,-.08)*relay.aiming+Vector3(0,.017,.037)*relay.kick
		hands.rotation.z+=.048*relay.kick
		human.prism_pose(relay.aiming,relay.kick,relay.charge,relay.warmup/1.48)
	if riding or swim:last_foot=stride
	elif stride-last_foot>PI and lift<.05:
		audio.cue("step")
		last_foot=stride
	if stride<last_foot:last_foot=0.

func plan(u,id):
	var offset=Vector2.RIGHT.rotated(noise.randf()*TAU)*noise.randf_range(1.8,6.8)
	u.target=id
	u.path=terrain.route(u.p,SITES[id]+offset)
	u.index=1
	u.delay=noise.randf_range(4.,11.)
func _choose(u):
	if u.post<(6 if team_rallies[u.team]>0. else 3) and team_clocks[u.team]>0.:return team_objectives[u.team]
	var winner=0
	var merit=-INF
	for i in 5:
		var interest=noise.randf_range(.0,1.35)
		if control_side[i]!=u.team:interest+=1.55
		if control_side[i]==2:interest+=.42
		if bonus_site==i:interest+=.8
		if control_side[i]==u.team and abs(claims[i])<.98:interest+=1.65
		interest-=u.p.distance_to(SITES[i])*.0125
		for other in units:
			if other.target==i and other.team==u.team:interest-=.38
		if interest>merit:merit=interest;winner=i
	return winner
func _animate(u,dt,swimming=false):
	u.pose_blend=move_toward(u.pose_blend,1. if u.status.energy==0 else 0.,dt*2.55)
	if u.status.energy==0:u.body.lost_pose(u.pose_blend)
	elif u.pose_blend>0.:u.body.restore_pose(1.-u.pose_blend)
	else:u.body.pose(u.phase,u.speed,swimming)
func _bot_step(u,dt):
	if u.status.energy==0:
		u.speed=0.
		_animate(u,dt)
		return
	if u.face_time>0.:
		u.face_time=maxf(0.,u.face_time-dt)
		u.body.rotation.y=lerp_angle(u.body.rotation.y,u.face,minf(1.,dt*16.))
		u.speed=0.
		_animate(u,dt)
		return
	u.delay-=dt
	if u.target<0 and u.delay<=0:plan(u,2 if u.post in [3,4,5] and timer>DURATION-5. else _choose(u))
	if u.index>=u.path.size():
		u.speed=0.
		if u.target>=0 and u.delay<=0:plan(u,_choose(u))
	else:
		var d=u.path[u.index]-u.p
		var v=u.rate*dt*(.52 if u.status.lock>0. else 1.)
		if d.length()<=v:
			u.p=u.path[u.index]
			u.index+=1
			if u.index==u.path.size():u.delay=noise.randf_range(4.,10.)
		else:
			u.p+=d.normalized()*v
		u.speed=u.rate*(.52 if u.status.lock>0. else 1.)
		u.body.rotation.y=lerp_angle(u.body.rotation.y,atan2(-d.x,-d.y),min(1.,dt*9.))
	u.phase+=dt*u.speed*1.67
	u.body.position=terrain.at(u.p)
	if u.body.position.distance_squared_to(camera.position)<15500.:
		_animate(u,dt)
func player_rows():
	if not table_at_finish.is_empty():return table_at_finish
	var mine=multiplayer.get_unique_id()
	var rows=[{"id":mine,"team":side,"role":role,"score":int(score),"caps":caps,"outs":relay.local.get("outs",0),"saves":relay.local.get("saves",0),"self":true}]
	for id in visitors:
		var v=visitors[id]
		var s=v.status
		rows.append({"id":id,"team":v.team,"role":v.role,"score":int(s.get("score",0.)),"caps":s.get("caps",0),"outs":s.outs,"saves":s.saves,"self":false})
	rows.sort_custom(func(a,b):return a.score>b.score if a.score!=b.score else a.id<b.id)
	return rows
func _finish():
	if state=="end":return
	if not tour:table_at_finish=player_rows()
	if state=="play" or (not tour and participated):profile.record(self)
	hud.options=false
	_dismount()
	human.hide()
	state="end"
	paused=false
	running=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	audio.cue("win" if points[side]>points[1-side] else "lose")
	if hands:hands.hide()
	if link.mode==1:_send_frame(true)
func _bonus():
	var clock=DURATION-timer
	var cycle=floori(clock/35.)
	bonus_seconds=maxf(0.,35.-fmod(clock,35.))
	bonus_site=-1 if fmod(clock,35.)<14. else [2,4,1,3,0,2][mini(cycle,5)]
	if bonus_site>=0 and bonus_cycle!=cycle:
		bonus_cycle=cycle
		notice("限时双倍区  /  "+NAMES[bonus_site],3.1)
		audio.cue("pulse")
func _match(dt):
	timer=max(0.,timer-dt)
	_bonus()
	order_time=maxf(0.,order_time-dt)
	for t in 2:
		team_clocks[t]=maxf(0.,team_clocks[t]-dt)
		team_rallies[t]=maxf(0.,team_rallies[t]-dt)
	var occupied=[1,0]
	for member in visitors.values():
		if member.body.visible:occupied[member.team]+=1
	for u in units:
		if u.post>=12-occupied[u.team]:
			u.body.hide()
			continue
		u.body.show()
		if not roster.advance(self,u,dt):_bot_step(u,dt)
	var count=[0,0]
	for i in 5:
		var net=0.
		var numbers=[0,0]
		var participants=[]
		for u in units:
			if u.body.visible and u.status.lock<=0. and u.p.distance_squared_to(SITES[i])<100.:
				net+=(1. if u.team==0 else -1.)
				numbers[u.team]+=1
		if state=="play" and current_site==i and relay.local.lock<=0.:
			numbers[side]+=1
			net+=(1. if side==0 else -1.)*(4. if role==1 and active>0 else 2.5)
			score+=dt*(4. if control_side[i]!=side else 1.)*(2. if i==bonus_site else 1.)
			held+=dt
		for peer in link.inputs:
			var v=link.inputs[peer]
			if v.active and visitors.has(peer) and visitors[peer].status.lock<=0. and v.p.distance_squared_to(SITES[i])<100.:
				var member=visitors[peer]
				numbers[member.team]+=1
				net+=(1. if member.team==0 else -1.)*(4. if member.boost>0. else 2.5)
				member.status.held+=dt
				member.status.score+=dt*(4. if control_side[i]!=member.team else 1.)*(2. if i==bonus_site else 1.)
				participants.append(member)
		var last=control_side[i]
		if abs(net)>.01:
			claims[i]=clampf(claims[i]+dt*.113*clamp(net,-3.,3.),-1.,1.)
		if claims[i]>=.999:control_side[i]=0
		elif claims[i]<=-.999:control_side[i]=1
		elif (claims[i]<=0 and control_side[i]==0) or (claims[i]>=0 and control_side[i]==1):control_side[i]=2
		if last!=control_side[i]:
			flag_color(i)
			if control_side[i]!=2:
				var team=control_side[i]
				var together=team_objectives[team]==i and team_clocks[team]>0. and numbers[team]>=2
				for member in participants:
					if member.team==team:
						member.status.caps+=1
						member.status.score+=210 if together else 150
						if together:member.status.missions+=1
				var earned=team==side and current_site==i and relay.local.lock<=0. and state=="play"
				if earned:
					caps+=1
					score+=210 if together else 150
					if together:relay.local.missions+=1
				_claim_notice(i,earned and together)
		if control_side[i]!=2:count[control_side[i]]+=(2 if i==bonus_site else 1)
	if count[0]!=count[1]:
		var losing=0 if count[0]<count[1] else 1
		points[losing]=maxf(0.,points[losing]-dt*(.96+.44*abs(count[0]-count[1])))
	if timer<=0 or points.min()<=0:_finish()
func _claim_notice(i,mission):
	if state!="play":return
	audio.cue("claim")
	notice(("我方占领  " if control_side[i]==side else "对方占领  ")+NAMES[i])
	if mission:relay._log("协同占领    +60",1)
func _local_info():
	var info={"team":side,"p":pos,"yaw":yaw,"speed":walking,"role":role,"pulse":pulse_id,"order":issued_target,"order_id":order_id,"active":state=="play","bike":riding,"depth":water_depth,"seq":relay.sequence,"target":relay.request,"lock":relay.local.lock,"accepted":relay.local.accepted,"saves":relay.local.saves}
	info.merge(relay.local,true)
	info.score=score
	info.caps=caps
	info.held=held
	return info
func _guests(info,dt):
	for id in visitors.keys():
		if not info.has(id):
			visitors[id].body.free()
			relay.targets.erase(id+relay.PERSON)
			relay.net_events.erase(id+relay.PERSON)
			visitors.erase(id)
	for id in info:
		if id==multiplayer.get_unique_id():continue
		var v=info[id]
		var old_status=visitors[id].status if visitors.has(id) else null
		if visitors.has(id) and (visitors[id].role!=v.role or visitors[id].team!=v.team):
			visitors[id].body.free()
			visitors.erase(id)
		if not visitors.has(id):
			var body=Runner.new()
			world_root.add_child(body)
			body.setup(v.team,v.role)
			body.position=terrain.at(v.p)
			visitors[id]={"body":body,"phase":0.,"pulse":v.pulse,"order_id":0,"boost":0.,"role":v.role,"bike":null,"distance":0.,"status":old_status if old_status!=null else relay.entry(),"pose_blend":0.,"p":v.p,"speed":v.speed,"team":v.team,"id":id+relay.PERSON}
		var unit=visitors[id]
		unit.p=v.p
		unit.speed=v.speed
		relay.targets[unit.id]=unit
		if link.mode==2:
			for field in ["energy","lock","protect","cast_id","cast_target","kind","returns","score","caps","held","saves","outs","accepted"]:unit.status[field]=v[field]
			relay.replay(unit.id,unit.status,unit.body,unit.team)
		if link.mode==1 and v.active and not unit.body.visible:
			unit.status.protect=maxf(unit.status.protect,1.35)
		unit.body.visible=v.active
		if link.mode==1 and (not running or not v.active or unit.status.energy<=0):
			unit.status.seen=v.seq
			unit.pulse=v.pulse
			unit.order_id=v.order_id
		if not v.active:continue
		var remote_swim=terrain.height(v.p)<-1.79
		unit.swimming=remote_swim
		var immersion=minf(v.get("depth",0.),maxf(0.,water_line-terrain.height(v.p)-.54))
		var remote_pos=Vector3(v.p.x,water_line-immersion,v.p.y) if remote_swim else terrain.at(v.p)
		unit.body.position=remote_pos if unit.body.position.distance_to(remote_pos)>5. else unit.body.position.lerp(remote_pos,1.-exp(-dt*18.))
		unit.boost=maxf(0.,unit.boost-dt)
		unit.body.rotation.y=v.yaw
		unit.phase+=dt*(2.6+minf(v.speed,3.7)*.85 if remote_swim else v.speed*1.67)
		var cycling=v.get("bike",false) and not remote_swim and unit.status.energy>0
		if cycling and not unit.bike:
			unit.bike=Bike.new()
			unit.body.add_child(unit.bike)
			unit.bike.setup(TEAM[unit.team])
		if unit.bike:unit.bike.visible=cycling
		if cycling:
			unit.distance+=v.speed*dt
			unit.bike.ride(unit.distance,0.,0.)
			unit.body.cycle_pose(unit.distance,0.,0.)
		else:
			_animate(unit,dt,remote_swim)
			if remote_swim and immersion>.04:Athlete.water_pose(unit.body,unit.phase,unit.speed,smoothstep(.04,.68,immersion))
		if link.mode==1 and running and unit.status.energy>0:
			relay.remote(unit,v)
			var rally=unit.pulse!=v.pulse and v.role==2
			if v.order>=0 and unit.order_id!=v.order_id:_issue(unit.team,v.order,rally)
			unit.order_id=v.order_id
			if unit.pulse!=v.pulse and v.role==1 and unit.status.energy>0:
				relay._release(unit.status)
				unit.boost=4.2
				for i in 5:
					if v.p.distance_to(SITES[i])<=10.:_boost_site(i,unit.team)
			unit.pulse=v.pulse
func _send_frame(final=false):
	if link.peers.is_empty():return
	var bots=[]
	for u in units:bots.append([u.p,u.body.rotation.y,u.speed,u.body.visible,u.status])
	var guests=link.inputs.duplicate(true)
	for id in guests.keys():
		if not visitors.has(id):
			guests.erase(id)
			continue
		guests[id].merge(visitors[id].status,true)
	guests[1]=_local_info()
	link.push_state({"orders":team_objectives,"clocks":team_clocks,"rallies":team_rallies,"control_side":control_side,"claims":claims,"points":points,"timer":timer,"over":state=="end","started":running,"lake":lakeside,"bots":bots,"guests":guests},final)
func _network(dt):
	network_timer-=dt
	if link.mode==1:
		if side!=0:_set_side(0)
		_guests(link.inputs,dt)
		if network_timer<=0.:
			_send_frame()
			network_timer=1./15.
	elif link.mode==2:
		var s=link.snapshot
		if s.is_empty():return
		if s.lake!=lakeside:
			var target="湖畔争夺" if s.lake else "暮澜争夺"
			last_mode=0
			link.stop()
			notice("房主地图为"+target+"，请切换后再加入",5.)
			return
		_set_side(link.my_team())
		if s.round_id!=current_round:
			if link.finished.has(current_round) and state!="end":
				var final=link.finished[current_round]
				points=final.points
				if final.guests.has(multiplayer.get_unique_id()):
					var me=final.guests[multiplayer.get_unique_id()]
					score=me.score
					caps=me.caps
				_finish()
			_prepare_round()
			notice("新一局已准备好，等待房主部署",2.4)
		if network_timer<=0.:
			link.push_input(_local_info())
			network_timer=.05
		var my_id=multiplayer.get_unique_id()
		var mission=false
		awaiting_order=maxf(0.,awaiting_order-dt)
		if s.guests.has(my_id):
			var player=s.guests[my_id]
			if player.order_id==(order_id&65535):awaiting_order=0.
			mission=player.missions>relay.local.missions
			relay.local.missions=player.missions
			relay.receive(player)
			score=player.score
			caps=player.caps
			held=player.held
		var changed=s.clocks[side]>0. and (s.orders[side]!=squad or order_time<=0.)
		team_objectives=s.orders
		team_clocks=s.clocks
		team_rallies=s.rallies
		if awaiting_order<=0.:
			squad=s.orders[side]
			order_time=s.clocks[side]
		else:order_time=maxf(0.,order_time-dt)
		if changed and state=="play" and awaiting_order<=0.:
			notice("小队集结  /  "+NAMES[squad],2.)
			audio.cue("click")
		timer=s.timer
		_bonus()
		points=s.points
		claims=s.claims
		for i in 5:
			if control_side[i]!=s.control_side[i]:
				control_side[i]=s.control_side[i]
				flag_color(i)
				if control_side[i]!=2:
					_claim_notice(i,mission and control_side[i]==side and s.orders[side]==i)
		for i in units.size():
			var u=units[i]
			var b=s.bots[i]
			u.p=b[0] if u.p.distance_squared_to(b[0])>100. else u.p.lerp(b[0],1.-exp(-dt*18.))
			u.body.position=terrain.at(u.p)
			u.body.visible=b[3]
			u.status.merge(b[4],true)
			relay.replay(i,u.status,u.body,u.team)
			u.body.rotation.y=b[1]
			u.speed=b[2]
			u.phase+=b[2]*dt*1.67
			_animate(u,dt)
		_guests(s.guests,dt)
		if s.over and state!="end":_finish()
	elif last_mode==2:
		if state!="end":leave_room();notice("联机已断开，已返回部署")
	elif last_mode==1:
		leave_room()
	last_mode=link.mode
func _process(delta):
	var dt=minf(delta,.075)
	elapsed+=dt
	alert_time=maxf(0.,alert_time-dt)
	if not tour:_network(dt)
	if squad_spawn>=0 and (state=="menu" or relay.down()):
		var available=false
		for member in squad_members():
			if member.id==squad_spawn and roster.landing(self,member)!=null:
				available=true
				break
		if not available:
			squad_spawn=-1
			selected=0
			relay.next_spawn=0
			notice("接应点已失效，已改为基地")
	var altitude=max(0.,camera.position.y)
	if tour:sunlight.directional_shadow_max_distance=lerpf(230.,1650.,smoothstep(25.,650.,altitude))
	daylight.fog_density=lerpf(.0015,.00010 if tour else .00064,smoothstep(15.,125.,altitude))
	if weather:weather.update_weather(DURATION-timer,dt)
	if paused and link.mode==0:
		audio.water_state(false,false,0.,dt)
		return
	if state=="menu":
		if not tour and selected>0 and control_side[selected-1]!=side:selected=0
		camera.position=overview+Vector3(sin(elapsed*.12)*2.3,cos(elapsed*.19)*1.5,0)
		camera.look_at(look)
	if state=="drop":_drop(dt)
	if state=="play" and not paused:
		_walk(dt)
		if photo.underway:photo.tick(dt)
		elif race.underway:race.tick(dt)
	var in_water=state=="play" and swim and not paused
	if swimming_fx:swimming_fx.update_water(self,in_water,dt)
	audio.water_state(in_water,in_water and camera.environment==underwater,walking if in_water else 0.,dt)
	if not tour:
		current_site=-1
		if state=="play":
			for i in 5:
				if pos.distance_to(SITES[i])<=10.:current_site=i
		if running or state=="play":relay.tick(dt)
		if running and link.mode!=2:_match(dt)
		active=maxf(0.,active-dt)
		cooldown=maxf(0.,cooldown-dt)
		if wave_time>0.:
			wave_time=maxf(0.,wave_time-dt)
			var sz=.08+(.68-wave_time)*12.
			wave.scale=Vector3(sz,.32,sz)
			beam.light_energy=wave_time*3.2
			wave.visible=wave_time>0.
			beam.visible=wave_time>0.


func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():shutdown()

func shutdown():
	if is_closing:return
	is_closing=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if link:link.stop()
	var tree=get_tree()
	var closing=Timer.new()
	closing.wait_time=.14
	closing.one_shot=true
	tree.root.add_child(closing)
	closing.timeout.connect(tree.quit)
	closing.start()
	queue_free()

# The first floors have solid roofs. Use a street-level approach to indoor
# squad landings, and keep the orbit camera below ceilings and doorway trim.
func _hall_camera_clear(q:Vector2,altitude:float)->bool:
	for hall in terrain.halls:
		var y=altitude-hall.level
		if y<2.91:continue
		var offset=(q-hall.center).abs()
		if (offset.x<3.84 and absf(offset.y-hall.half.y-0.82)<1.34) or (offset.y<3.84 and absf(offset.x-hall.half.x-0.82)<1.34):return false
		if y>3.77 and hall.bounds.grow(.36).has_point(q):return false
	return true

func _hall_sight(a:Vector2,b:Vector2)->bool:
	var n=maxi(1,ceili(a.distance_to(b)/.19))
	for i in range(1,n+1):
		if terrain.blocked(a.lerp(b,float(i)/n),.21):return false
	return true

func _prepare_hall_approach(hall):
	_entry_rotation=camera.quaternion
	var points=PackedVector2Array()
	var best=INF
	var rear=Vector2(sin(yaw),cos(yaw))
	# Try open sightlines first, favouring the side behind the avatar.
	for portal in hall.portals:
		var outward=(portal-hall.center).normalized()
		var street=portal+outward*3.66
		if terrain.blocked(street,.36) or not _hall_sight(street,pos):continue
		var cost=street.distance_to(pos)-3.8*outward.dot(rear)
		if cost<best:
			best=cost
			points=PackedVector2Array([street,pos])
	# An alcove between bookshelves can have no direct view of a door.
	# Find a fine path only at deployment time and simplify the visible spans.
	if points.is_empty():
		var nav=AStarGrid2D.new()
		var extent=Vector2i((hall.half*2.).ceil())
		nav.region=Rect2i(-extent,extent*2+Vector2i.ONE)
		nav.cell_size=Vector2.ONE*.5
		nav.offset=hall.center
		nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
		for x in range(-extent.x,extent.x+1):
			for z in range(-extent.y,extent.y+1):
				var v=Vector2i(x,z)
				if terrain.blocked(nav.get_point_position(v),.29):nav.set_point_solid(v)
		var dest=Vector2i(((pos-hall.center)*2.).round())
		for portal in hall.portals:
			var outward=(portal-hall.center).normalized()
			var street=portal+outward*3.66
			if terrain.blocked(street,.36) or not _hall_sight(street,portal):continue
			var src=Vector2i(((portal-hall.center)*2.).round())
			var route=nav.get_point_path(src,dest)
			if route.is_empty():continue
			route.append(pos)
			var bend=PackedVector2Array([street])
			var from=street
			var cost=-3.8*outward.dot(rear)
			for j in range(1,route.size()):
				if _hall_sight(from,route[j]):continue
				var turn=route[j-1]
				cost+=from.distance_to(turn)
				bend.append(turn)
				from=turn
			cost+=from.distance_to(pos)
			if cost<best:
				bend.append(pos)
				best=cost
				points=bend
	_entry_path=Curve3D.new()
	# If a future map contains a sealed room, stay at eye level rather than
	# cutting through the roof. A normal landing has at least two path points.
	if points.is_empty():points.append(pos)
	for p in points:_entry_path.add_point(Vector3(p.x,hall.level+2.21,p.y))

func _hall_approach(eye:Vector3):
	var length=_entry_path.get_baked_length()
	if length<.01:
		camera.position=eye
		camera.rotation=Vector3(pitch,yaw,0.)
		return
	var entry=_entry_path.get_point_position(0)
	var vertical=smoothstep(0.,.60,dive)
	var dist=length*smoothstep(.60,1.,dive)
	var p=_entry_path.sample_baked(dist)
	if dive<.60:
		p=overview.lerp(entry,smoothstep(.0,.45,dive))
		p.y=lerpf(overview.y,entry.y,vertical)+15.*sin(PI*vertical)
	else:
		p.y=lerpf(entry.y,eye.y,smoothstep(.68,1.,dive))
	camera.position=p
	# A fixed entrance bearing avoids a 360-degree wrap when the final
	# aisle bends across the direction opposite the avatar's gaze.
	var heading_vector=eye-entry
	var entry_heading=atan2(-heading_vector.x,-heading_vector.z)
	var heading=lerp_angle(entry_heading,yaw,smoothstep(.69,1.,dive))
	var tilt=lerpf(-.96,pitch,smoothstep(.27,.66,dive))
	var target=Basis.from_euler(Vector3(tilt,heading,0.)).get_rotation_quaternion()
	camera.quaternion=_entry_rotation.slerp(target,smoothstep(0.,.48,dive))
