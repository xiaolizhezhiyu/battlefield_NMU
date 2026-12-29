extends SceneTree
var g
var n=0
var failed=0
func _initialize():call_deferred("test")
func check(ok,title):
	n+=1
	if not ok:
		failed+=1
		print("FAIL ",title)
func frames(count):
	for i in count:g._process(1./60.)
func key(k):
	for down in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		ev.pressed=down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
func mouse(button,down):
	var ev=InputEventMouseButton.new()
	ev.button_index=button
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func shot(id):
	if DisplayServer.get_name()=="headless":return
	for j in 5:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/"+id+".png")
func test():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.audio.set_muted(true)
	await process_frame
	for lake in [true,false]:
		if not lake:g.open_map(false,false)
		var tag="lake" if lake else "park"
		var r=g.relay
		key(KEY_SPACE)
		check(g.state=="drop" and g.pos.distance_to(g.SITES[2])<18. and not g.terrain.blocked(g.pos),"quick deploy")
		g.dive=1.
		frames(3)
		check(g.state=="play" and not g.swim,"quick land")
		var stable=g.pos
		for u in g.units:
			u.status.recover=300.
			u.delay=300.
			u.target=1
			u.path=PackedVector2Array()
		var enemy=g.units[16]
		enemy.p=g.pos+Vector2.UP*8.
		enemy.body.position=g.terrain.at(enemy.p)
		g.yaw=0.
		g.pitch=-.058
		frames(3)
		check(r.focus==16,"focus")
		mouse(MOUSE_BUTTON_RIGHT,true)
		frames(17)
		check(g.camera.fov<56. and r.aiming>.9,"zoom")
		mouse(MOUSE_BUTTON_LEFT,true)
		frames(4)
		check(enemy.status.energy==2 and r.local.accepted==1,"first shot")
		await shot("prism_"+tag+"_shot")
		frames(23)
		mouse(MOUSE_BUTTON_LEFT,false)
		mouse(MOUSE_BUTTON_RIGHT,false)
		check(enemy.status.energy==0 and r.local.outs==1 and r.local.accepted==3,"hold to break")
		check(r.charge>.72 and r.charge<.8 and r.fx._events.size()>0,"charge feedback")
		frames(28)
		check(enemy.pose_blend>.96 and enemy.speed==0.,"offline pose")
		await shot("prism_"+tag+"_break")
		key(KEY_R)
		check(r.warmup>1.4 and g.state=="play","recharge")
		frames(92)
		check(r.warmup==0. and is_equal_approx(r.charge,1.),"full")
		var friend=g.units[2]
		friend.p=g.pos+Vector2.UP*5.
		friend.body.position=g.terrain.at(friend.p)
		for i in 3:r._tag(friend.status)
		frames(36)
		g.pitch=-.135
		frames(1)
		check(r.focus==2,"friendly focus")
		await shot("prism_"+tag+"_revive")
		mouse(MOUSE_BUTTON_LEFT,true)
		mouse(MOUSE_BUTTON_LEFT,false)
		check(friend.status.energy==3 and r.local.saves==1,"player rescue")
		frames(32)
		check(friend.pose_blend==0.,"restored pose")
		for i in 3:r._tag(r.local)
		frames(50)
		check(r.down() and g.human.visible and not g.hands.visible and g.pos==stable,"lost local")
		key(KEY_B)
		key(KEY_F)
		check(not g.riding and g.state=="play","offline actions")
		await shot("prism_"+tag+"_offline")
		key(KEY_ESCAPE)
		var before=r.local.lock
		frames(15)
		check(g.paused and r.local.lock==before,"pause")
		key(KEY_ESCAPE)
		friend.status.recover=0.
		frames(70)
		check(r.local.energy==3 and not r.down() and g.state=="play","AI rescue")
		friend.status.recover=300.
		for i in 3:r._tag(r.local)
		frames(4)
		key(KEY_2)
		check(r.next_spawn==1,"choose respawn")
		frames(420)
		check(g.state=="drop" and r.local.returns==1 and g.selected==1,"return descent")
		check(enemy.status.returns==1 and enemy.status.energy==3,"bot returns")
		frames(230)
		check(g.state=="play" and not r.down() and g.pos.distance_to(g.SITES[0])<8.,"redeployed")
		g.pitch=1.
		frames(2)
		mouse(MOUSE_BUTTON_LEFT,true)
		frames(145)
		mouse(MOUSE_BUTTON_LEFT,false)
		check(r.warmup>0. and r.charge<.01,"empty and auto recharge")
		frames(93)
		check(r.charge==1.,"auto recharge complete")
		g.restart()
		check(g.relay.local.outs==0 and g.relay.targets.size()==23 and g.state=="menu","restart clears")
		print("PRISM ",tag," done ",n," failures=",failed)
	g.open_map(true)
	check(g.relay.fx==null and g.relay.targets.is_empty() and g.hands==null,"tour isolation")
	g.queue_free()
	await create_timer(.3).timeout
	print("PRISM_CHECKS ",n," FAILED ",failed)
	quit(1 if failed else 0)
