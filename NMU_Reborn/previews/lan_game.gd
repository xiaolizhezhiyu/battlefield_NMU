extends SceneTree
## Two real main scenes, launched by lan_test.py, using ENet on loopback.
var g
var server := false
var deadline := 0
var stage := "init"
var guest_id := 0

func _initialize():
	call_deferred("begin")

func fail(msg):
	print("FAIL ", stage, " ", msg, " state=", g.state, " net=",g.link.status," visitors=",g.visitors.keys())
	quit(1)

func key(down):
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.physical_keycode = KEY_W
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func wait_until(predicate: Callable, label:String):
	stage = label
	while not predicate.call():
		if Time.get_ticks_msec() > deadline:
			fail("timeout")
			return false
		await process_frame
	return true

func counts():
	var n := [0,0]
	for u in g.units:
		if u.body.visible:
			n[u.team] += 1
	return n

func both_present():
	return g.visitors.size() == 1 and g.visitors.values()[0].body.visible and counts() == [10,12]

func begin():
	server = OS.get_cmdline_user_args().has("host")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio.set_muted(true)
	deadline = Time.get_ticks_msec() + 35500
	var net = g.link
	net.bind_address = "127.0.0.1"
	g.online = true
	if server:
		if not net.host():
			fail(net.status)
			return
		print("HOST_READY")
		if not await wait_until(func():return net.peers.size()==1 and net.inputs.size()==1, "await guest"):return
		guest_id = net.peers[0]
	else:
		if not net.join("127.0.0.1"):
			fail(net.status)
			return
		if not await wait_until(func():return net.ready_to_play and not net.snapshot.is_empty(), "receive initial state"):return
		guest_id = g.multiplayer.get_unique_id()
		if net.snapshot.bots.size()!=23 or net.snapshot.control_side!=g.control_side:
			fail("initial world mismatch")
			return
	if not server:
		if not net.snapshot.get("started",false):
			g.deploy()
			if g.state!="menu":
				fail("early client deployment")
				return
			print("WAIT_FOR_HOST_OK")
		if not await wait_until(func():return net.snapshot.get("started",false), "host completes descent"):return
	print("JOIN_OK id=",guest_id)
	g.selected = 0 if server else 1
	var start: Vector2 = g.spawn_point()
	g.deploy()
	if g.state!="drop":
		fail("no deployment animation")
		return
	if not await wait_until(func():return g.state=="play" and both_present(), "both deployed with 24 participants"):return
	print("DEPLOY_OK human=2 bots=",counts()," position=",g.pos)
	var other = g.visitors.values()[0].body
	var remote_start:Vector2 = Vector2(8.48 if g.lakeside else .48,64.) if not server else g.SITES[0]+Vector2(2.5,4.7)
	var timer_before:float = g.timer
	key(true)
	if not await wait_until(func():return g.pos.distance_to(start)>6., "local movement"):return
	key(false)
	if not await wait_until(func():return Vector2(other.position.x,other.position.z).distance_to(remote_start)>5. and other.position.x*signf(remote_start.x)>0 and g.timer<timer_before-1.2, "remote movement and clock"):return
	if not both_present():
		fail("team counts changed unexpectedly")
		return
	if not server:
		var s = net.snapshot
		if absf(g.timer-s.timer)>.3 or s.control_side!=g.control_side or s.points!=g.points or s.guests.size()!=2 or not s.guests.has(guest_id):
			fail("replicated state mismatch")
			return
		if not s.guests[guest_id].active or not s.guests[1].active or s.guests[guest_id].p.distance_to(g.pos)>1.5:
			fail("host did not echo new guest position")
			return
		print("SYNC_OK timer=",g.timer," flags=",g.control_side, " participants=",s.guests.size())
	print("WALK_OK local=",g.pos," remote=",other.position)
	g._toggle_bike()
	if not g.riding:
		fail("mount")
		return
	if not await wait_until(func():return is_instance_valid(g.visitors.values()[0].bike) and g.visitors.values()[0].bike.visible,"remote cyclist"):return
	print("BIKE_SYNC_OK")
	await create_timer(.32).timeout
	g._toggle_bike()
	if not await wait_until(func():return not g.visitors.values()[0].bike.visible,"remote dismount"):return
	if server:
		for bot in g.units:bot.status.recover=15.
		var u=g.units[16]
		u.p=net.inputs[guest_id].p+Vector2(0,-4.)
		u.body.position=g.terrain.at(u.p)
		print("GUEST_VISIBLE ",g.relay._visible(net.inputs[guest_id].p,u.p))
		u.target=2
		u.delay=8.
		u.path=PackedVector2Array()
		u.status.recover=30.
		u.status.energy=3
		u.status.protect=0.
		u.status.lock=0.
		if not await wait_until(func():return g.visitors.values()[0].status.accepted>0 and u.status.lock>0,"guest relay"):return
	else:
		if not await wait_until(func():return g.units[16].p.distance_to(g.pos)<6.,"receive relay participant"):return
		g.pitch=-.09
		g.yaw=0.
		await create_timer(.3).timeout
		print("CLIENT_FOCUS ",g.relay._select()," pos=",g.units[16].p," status=",g.units[16].status)
		g.relay.press()
		print("REQUEST ",g.relay.sequence," target=",g.relay.request)
		if not await wait_until(func():return g.relay.local.accepted==1 and g.units[16].status.lock>0,"host confirmed colour change"):return
	print("RELAY_SYNC_OK")
	if server:
		var guest=g.visitors[guest_id]
		var stand=net.inputs[guest_id].p
		g.pos=stand+Vector2(0.,4.5)
		g.pitch=-.18
		g.yaw=0.
		for i in 3:g.relay._tag(guest.status)
		await create_timer(.70).timeout
		if g.relay._select()!=guest_id+23:
			fail("host fails to focus offline client")
			return
		g.relay.press()
		if guest.status.energy!=3 or g.relay.local.saves!=1:
			fail("host cannot restore client")
			return
		await create_timer(.68).timeout
		for i in 3:g.relay._tag(g.relay.local)
		if not await wait_until(func():return g.relay.local.energy==3 and guest.status.saves==1,"client restores host"):return
	else:
		if not await wait_until(func():return g.relay.down(),"local client offline"):return
		if not await wait_until(func():return g.relay.local.energy==3,"host rescue received"):return
		if not await wait_until(func():return g.visitors[1].status.energy==0,"host is offline"):return
		g.yaw=PI
		g.pitch=-.18
		await create_timer(.22).timeout
		if g.relay._select()!=24:
			fail("client cannot focus host")
			return
		g.relay.press()
		if not await wait_until(func():return g.relay.local.saves==1 and g.visitors[1].status.energy==3,"host recovery confirmation"):return
	print("BIDIRECTIONAL_RESCUE_OK")
	if not server:
		await create_timer(.85).timeout
		g.restart()
		if not net.snapshot.is_empty() or net.mode!=0 or not g.visitors.is_empty() or g.state!="menu":
			fail("client cleanup failed")
			return
		print("CLIENT_PASS")
	else:
		if not await wait_until(func():return net.peers.is_empty() and net.inputs.is_empty() and g.visitors.is_empty() and counts()==[11,12], "guest disconnect and bot replacement"):return
		print("CLEANUP_OK human=1 bots=",counts())
		g.restart()
		if net.mode!=0 or g.state!="menu" or not net.host():
			fail("unable to reopen after restart")
			return
		net.stop()
		print("HOST_PASS")
	g.queue_free()
	for i in 6:await process_frame
	quit()