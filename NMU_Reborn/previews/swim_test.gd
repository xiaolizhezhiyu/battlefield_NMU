extends SceneTree
var g
var checks=0
var failures=[]
func _initialize():call_deferred("run")
func test(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures.append(label)
func key(code,on):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=on
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func tick(n):
	for i in n:g._process(1./60.)
func shot(label):
	if DisplayServer.get_name()=="headless":return
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	test(root.get_texture().get_image().save_png("res://previews/dive_"+label+".png")==OK,"shot "+label)
func pool():
	for j in range(2,140,2):
		for i in range(-30,110,2):
			var p=Vector2(i,j)
			if g.terrain.height(p)>-2.21:continue
			var clear=true
			for k in range(-7,8):
				if g.terrain.height(p+Vector2(k,0))>-2.1:clear=false
			if clear:return p
	return Vector2.ZERO
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio.set_muted(true)
	g.set_process(false)
	for name in ["lake","valley","tour"]:
		if name!="lake":g.open_map(name=="tour",false)
		g.deploy()
		g.dive=1.
		tick(2)
		var dry=g.pos
		var spot=pool() if g.tour else (Vector2(g.terrain.axis(24),24.) if g.lakeside else Vector2(42,0))
		g.pos=spot
		g.yaw=0. if g.lakeside else -PI*.5
		g.third_person=true
		g.pitch=-.13
		g.alert_time=0.
		tick(20)
		print("POOL ",name," height=",g.terrain.height(spot)," level=",g.water_line)
		test(g.swim and g.human.visible and g.camera.environment==null,"surface "+name)
		test(absf(g.human.position.y-g.water_line)<.03,"body on water "+name)
		var old=g.stride
		tick(30)
		test(g.stride-old>1.2 and g.walking<.05,"treading "+name)
		key(KEY_W,true)
		tick(42)
		test(g.walking>2. and g.pos.distance_to(spot)>1.1,"forward "+name)
		await shot(name+"_swim")
		var v=g.walking
		key(KEY_SHIFT,true)
		tick(24)
		print("SPEED ",name," before=",v," now=",g.walking," pos=",g.pos," swim=",g.swim," shift=",Input.is_key_pressed(KEY_SHIFT)," forward=",Input.is_key_pressed(KEY_W))
		test(g.walking>v+.45,"sprint "+name)
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		tick(17)
		test(g.walking>0. and g.walking<v,"drift "+name)
		key(KEY_CTRL,true)
		tick(76)
		test(g.water_depth>1. and g.camera.environment==g.underwater,"dive "+name)
		test(absf(g.water_line-g.water_depth-g.human.position.y)<.02 and g.human.position.y>g.terrain.height(g.pos)+.4,"body follows dive "+name)
		if DisplayServer.get_name()!="headless":
			test(g.swimming_fx.motes.visible and not g.swimming_fx.foam.visible,"particle state "+name)
		g.pitch=.09
		tick(2)
		await shot(name+"_deep")
		g.third_person=false
		g.pitch=.53
		tick(3)
		await shot(name+"_up")
		test(g.camera.position.y>g.terrain.height(g.pos)+.3 and g.camera.environment==g.underwater,"bed clearance "+name)
		key(KEY_SPACE,true)
		tick(63)
		test(g.camera.environment==null and g.water_depth<.01,"surface using space "+name)
		key(KEY_SPACE,false)
		key(KEY_CTRL,false)
		g.pitch=.04
		g.skip_ui=true
		tick(6)
		await shot(name+"_eye")
		g.skip_ui=false
		g.pos=dry
		tick(12)
		test(not g.swim and g.water_depth==0. and g.camera.environment==null,"shore "+name)
		if not g.tour:test(g.hands.visible,"restore hands "+name)
		g.redeploy()
	print("DIVE_CHECKS ",checks," FAILED ",failures)
	g.queue_free()
	for i in 5:await process_frame
	quit(1 if failures.size() else 0)
