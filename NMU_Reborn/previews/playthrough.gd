extends SceneTree
var game
var checks=0
var failures=0
func _initialize():call_deferred("go")
func expect(ok,n):
	checks+=1
	if not ok:
		failures+=1
		print("FAILED ",n)
func key(k,on=true):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=on
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func tap(k):
	key(k)
	key(k,false)
func go():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.audio.set_muted(true)
	await process_frame
	for lake in [true,false]:
		if not lake:game.open_map(false,false)
		expect(game.units.size()==23,"24 participants")
		expect(game.lakeside==lake,"selected map")
		for a in game.SITES:
			expect(not game.terrain.blocked(a),"clear site")
			for b in game.SITES:
				if a!=b:expect(game.terrain.route(a,b).size()>1,"connected sites %s to %s"%[a,b])
		for k in [KEY_1,KEY_2,KEY_3]:
			tap(k)
			expect(game.role==k-KEY_1,"role select")
		tap(KEY_ENTER)
		expect(game.state=="drop","begin continuous descent")
		var old_height=game.camera.position.y
		for i in 223:
			game._process(1./60.)
			if i==110:expect(game.camera.position.y<old_height*.85 and game.camera.position.y>5.,"midair")
			if i==172:expect(game.human.visible,"third person passing")
		expect(game.state=="play" and game.hands.visible and not game.human.visible,"first person")
		var start=game.pos
		key(KEY_W)
		for i in 60:game._process(1./60.)
		key(KEY_W,false)
		expect(game.pos.distance_to(start)>4.7,"move")
		tap(KEY_SPACE)
		game._process(.05)
		expect(game.lift>.12,"jump")
		tap(KEY_ESCAPE)
		var before=game.timer
		game._process(.05)
		expect(game.timer==before and game.paused,"pause")
		tap(KEY_ESCAPE)
		tap(KEY_V)
		game._process(.05)
		expect(game.human.visible and not game.hands.visible,"third person")
		tap(KEY_V)
		tap(KEY_Q)
		tap(KEY_E)
		expect(game.order_time>0 and game.active>0,"rally")
		game.pos=Vector2(game.terrain.axis(23),23) if lake else Vector2(42,0)
		game._process(.05)
		expect(game.swim,"swimming")
		key(KEY_CTRL)
		for i in 8:game._process(.05)
		expect(game.camera.environment==game.underwater,"dive")
		key(KEY_CTRL,false)
		game.pos=game.SITES[2]+Vector2(2,0)
		for i in 10:game._process(.05)
		expect(not game.swim and game.camera.environment==null,"land")
		tap(KEY_F)
		expect(game.state=="menu","redeploy")
		tap(KEY_2)
		tap(KEY_ENTER)
		tap(KEY_ESCAPE)
		game._process(.05)
		game.pos=game.SITES[2]+Vector2(2,0)
		for i in 360:game._process(.05)
		tap(KEY_E)
		expect(game.active>0 and game.role==1,"support active")
		var zones={}
		var changes=0
		var last=game.control_side.duplicate()
		for n in 4500:
			if game.state=="end":break
			game._process(.05)
			if game.bonus_site>=0:zones[game.bonus_site]=true
			if game.control_side!=last:changes+=1;last=game.control_side.duplicate()
		print("MATCH lake=",lake," remaining=",game.timer," points=",game.points," score=",game.score," changes=",changes," bonus=",zones)
		expect(game.state=="end" and not game.running,"match end")
		expect(changes>=2 and zones.size()>=2 and game.score>0,"live round")
		tap(KEY_ENTER)
		expect(game.state=="menu" and game.timer==game.DURATION and game.score==0,"reset")
	game.open_map(true)
	expect(game.terrain.spots.size()==6,"six landmarks")
	for i in 6:
		tap(KEY_1+i)
		tap(KEY_ENTER)
		tap(KEY_ESCAPE)
		game._process(.05)
		expect(game.state=="play" and game.selected==i and not game.terrain.blocked(game.pos),"visit "+str(i))
		tap(KEY_R)
	game.queue_free()
	await create_timer(.3).timeout
	print("CHECKS ",checks," FAILED ",failures)
	quit(1 if failures>0 else 0)
