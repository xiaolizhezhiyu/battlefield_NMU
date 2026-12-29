extends SceneTree
# Smoke test of the actual input, gameplay and camera paths on both competition maps.
var g
var passed=0
var fails=[]
func _initialize():
	call_deferred("run")
func check(ok,title):
	if ok:passed+=1
	else:fails.append(title)
	print("PASS " if ok else "FAIL ",title)
func key(k,down):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func tap(k):
	key(k,true)
	key(k,false)
func tick(n):
	for i in n:g._process(1./60.)
func shot(id):
	for i in 7:await RenderingServer.frame_post_draw
	var error=root.get_texture().get_image().save_png("res://previews/bike_"+id+".png")
	check(error==OK,"screenshot "+id)
func shore():
	# Locate a clear approach from dry land onto the simulated riverbed.
	var step=Vector2.LEFT if g.lakeside else Vector2.UP
	for cross_pos in range(12,36):
		var end=Vector2(g.terrain.axis(cross_pos),cross_pos) if g.lakeside else Vector2(cross_pos,0)
		for k in range(2,112):
			var start=end-step*k*.25
			if g.terrain.height(start)<-.85:continue
			var free=true
			for i in range(k+1):
				if g.terrain.blocked(start+step*.25*i,.8):free=false;break
			if free:return [start,step]
	return []
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.audio.set_muted(true)
	g.set_process(false)
	for j in 4:await process_frame
	for is_lake in [true,false]:
		var tag="lake" if is_lake else "park"
		if not is_lake:tap(KEY_TAB)
		check(g.state=="menu" and not g.tour and g.lakeside==is_lake,tag+" menu")
		tap(KEY_ENTER)
		check(g.state=="drop" and g.camera.position.y>85.,tag+" deploy")
		tick(165)
		check(g.state=="drop" and g.human.visible and g.camera.position.y>2.,tag+" airborne")
		tick(58)
		check(g.state=="play" and g.hands.visible and not g.human.visible,tag+" first-person landing")
		tap(KEY_B)
		tick(1)
		check(g.riding and g.cockpit.visible and not g.hands.visible,tag+" B mount")
		if not g.riding:quit(2);return
		var start=g.pos
		key(KEY_W,true)
		tick(105)
		check(g.bike_speed>10. and g.pos.distance_to(start)>8.,tag+" W accelerate")
		var old_yaw=g.yaw
		key(KEY_A,true)
		tick(6)
		check(g.yaw>old_yaw and g.steering>.08 and g.lean>.04,tag+" A turn and lean")
		key(KEY_A,false)
		key(KEY_D,true)
		tick(6)
		key(KEY_D,false)
		check(abs(g.yaw-old_yaw)<.02,tag+" D correct")
		tick(32)
		g.alert_time=0.
		await shot(tag+"_ride")
		tap(KEY_V)
		g.pitch=-.164
		tick(20)
		check(g.human.visible and g.bike.is_visible_in_tree() and not g.cockpit.visible,tag+" V chase camera")
		await shot(tag+"_chase")
		g.timer=155.
		tick(57)
		check(g.weather._drops.visible and g.riding,tag+" shower")
		g.alert_time=0.
		await shot(tag+"_rain")
		tap(KEY_V)
		g.pitch=-.046
		tick(11)
		await shot(tag+"_rain_ride")
		key(KEY_W,false)
		key(KEY_SPACE,true)
		tick(40)
		key(KEY_SPACE,false)
		check(g.riding and g.bike_speed<.01 and g.lift==0.,tag+" Space brake")
		tap(KEY_B)
		tick(1)
		check(not g.riding and g.hands.visible and not g.cockpit.visible,tag+" B dismount")
		var approach=shore()
		check(not approach.is_empty(),tag+" open shoreline")
		if not approach.is_empty():
			g.pos=approach[0]
			g.yaw=atan2(-approach[1].x,-approach[1].y)
			tick(1)
			tap(KEY_B)
			check(g.riding,tag+" mount on bank")
			key(KEY_W,true)
			tick(60)
			check(not g.riding and not g.cockpit.visible,tag+" automatic dismount entering water")
			for i in 100:
				if g.swim:break
				tick(1)
			key(KEY_W,false)
			check(g.swim and not g.riding,tag+" swim")
			tap(KEY_B)
			check(not g.riding,tag+" prevent submerged mounting")
		tap(KEY_F)
		tick(1)
		check(g.state=="menu" and not g.riding and not g.cockpit.visible,tag+" redeploy menu")
		tap(KEY_ENTER)
		tap(KEY_ESCAPE)
		tick(3)
		check(g.state=="play" and not g.swim and not g.riding and g.hands.visible,tag+" redeploy and skip")
		tap(KEY_B)
		tick(1)
		tap(KEY_F)
		check(not g.riding and g.state=="menu" and not g.cockpit.visible,tag+" redeploy while riding")
	print("RIDE CHECK: ",passed," passed, ",fails.size()," failed ",fails)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	quit(0 if fails.is_empty() else 1)
