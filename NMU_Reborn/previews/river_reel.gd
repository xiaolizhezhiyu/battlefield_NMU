extends SceneTree
## Directed in-engine demo. The route begins on the bank in the fictional valley.
func _initialize():call_deferred("run")
func key(k,held):
	var event=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.pressed=held
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.open_map(false,false)
	g.deploy()
	g.dive=1.
	g._process(.04)
	g.pos=Vector2(48,21.)
	g.third_person=true
	g.skip_ui=true
	g.alert_time=0.
	g.pitch=-.18
	g.yaw=.23
	var wet=0
	var deep=0
	for u in g.units:u.status.recover=90.
	for f in 493:
		if f>=6 and f<450 and not Input.is_key_pressed(KEY_W):key(KEY_W,true)
		if f<83:g.yaw=.23+.08*smoothstep(20.,83.,f)
		elif f<146:g.yaw=lerpf(.31,PI*.5,smoothstep(83.,146.,f))
		if f>=145 and f<414 and not Input.is_key_pressed(KEY_SHIFT):key(KEY_SHIFT,true)
		if f>=185 and f<376 and not Input.is_key_pressed(KEY_CTRL):key(KEY_CTRL,true)
		if f>183 and f<254:g.pitch=lerpf(-.18,.065,smoothstep(183.,254.,f))
		if f==279:g.third_person=false
		if f>282 and f<343:g.pitch=lerpf(.065,.89,smoothstep(282.,343.,f))
		if f>=343 and f<403:g.pitch=lerpf(.89,.028,smoothstep(343.,403.,f))
		if f==376:key(KEY_CTRL,false)
		if f==414:key(KEY_SHIFT,false)
		if f==450:key(KEY_W,false)
		if g.swim:wet+=1
		if g.camera.environment==g.underwater:deep+=1
		if f in [105,145,217,258,321,430,475]:
			print("RIVER_FRAME ",f," ",g.pos," swim=",g.swim," depth=",g.water_depth)
		await process_frame
	print("RIVER_REEL wet=",wet," deep=",deep)
	g.shutdown()
