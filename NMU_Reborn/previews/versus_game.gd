extends SceneTree
## Real client and host scenes. Files synchronize assertions only. All game
## state, deployment decisions, team membership and awards flow through ENet.
var g
var slot: int
var count: int
var folder: String
var stage := "boot"
var current_peer: int
var net
var port: int
var prev_round: int
var peers: Array[int]=[]
var team_totals=[0,0]

func _initialize():
	call_deferred("begin")

func marker(label:String,id:int)->String:
	return folder.path_join(label+"_"+str(id))

func mark(label:String):
	var f=FileAccess.open(marker(label,slot),FileAccess.WRITE)
	f.store_line(str(current_peer))
	f.close()

func marked(label:String,id:int)->bool:
	return FileAccess.file_exists(marker(label,id))

func shared(label:String,n:int)->bool:
	for i in n:
		if not marked(label,i):return false
	return true

func fail(reason:String):
	print("FAIL slot=",slot," stage=",stage," ",reason)
	if g:
		print("state=",g.state," side=",g.get("side")," pos=",g.pos," visitors=",g.visitors.keys()," score=",g.score," points=",g.points," status=",g.relay.local," bots=",bots())
		for id in g.visitors:
			var v=g.visitors[id]
			print(" visitor=",id," team=",v.team," active=",v.body.visible," pos=",v.p," status=",v.status)
	quit(1)
	return false

func until(predicate:Callable,label:String,max_sec:float=12.):
	stage=label
	var deadline=Time.get_ticks_msec()+roundi(max_sec*1000.)
	while not predicate.call():
		if Time.get_ticks_msec()>deadline:return fail("timeout")
		await process_frame
	return true

func barrier(label:String,limit:int=0):
	mark(label)
	if limit==0:limit=count
	return await until(func():return shared(label,limit),label,30.)

func bots():
	var b=[0,0]
	for u in g.units:
		if u.body.visible:b[u.team]+=1
	return b

func expected_bots():
	return [12-team_totals[0],12-team_totals[1]]

func roster():
	if g.visitors.size()!=count-1 or bots()!=expected_bots():return false
	for i in count:
		if i==slot:continue
		if not g.visitors.has(peers[i]):return false
		var member=g.visitors[peers[i]]
		if not member.body.visible or member.team!=i%2:return false
	return true

func launch():
	g.selected=0
	g.deploy()
	if g.state!="drop":return fail("expected a deployment drop")
	if (g.side==0 and g.pos.y<0.) or (g.side==1 and g.pos.y>0.):return fail("wrong team's starting area")
	g.dive=1.
	return await until(func():return g.state=="play","land")

func fixture():
	# Keep the other players at their respective bases. Park AI away from the
	# neutral test area, but leave replacement logic, timers and scoring active.
	if slot!=0:return
	for u in g.units:
		u.p=Vector2(g.SITES[2].x+(u.post%4)*.6, (68.+u.post*.5)*(1. if u.team==0 else -1.))
		u.body.position=g.terrain.at(u.p)
		u.delay=90.
		u.path=PackedVector2Array()
		u.target=-1
		u.status.recover=90.
		u.speed=0.
	g.relay.ai_clock=90.

func duel_position():
	if slot<2:
		g.pos=Vector2(g.SITES[2].x,30.-slot*7.)
		g.yaw=0. if slot==0 else PI
		g.pitch=-.065
		g.third_person=false
	await create_timer(.42).timeout
	if slot<2:
		var partner=peers[1-slot]
		var found=await until(func():return g.visitors.has(partner) and g.visitors[partner].p.distance_to(g.pos)<7.1 and g.relay._select()==g.relay.PERSON+partner,"focus opposing human",8.)
		if not found:return false
	return await barrier("positioned")

func tag(id:int,accepted:int):
	var key=peers[id]
	var target=key+g.relay.PERSON
	if not await until(func():return g.relay.local.recover<=0. and g.relay._select()==target,"ready for interaction"):return false
	g.relay.press()
	if g.relay.request!=target:return fail("wrong participant")
	return await until(func():return g.relay.local.accepted==accepted,"host acknowledgement")

func capture_view(label):
	if DisplayServer.get_name()=="headless" or slot>1:return
	await RenderingServer.frame_post_draw
	var file="res://previews/versus_%s_%d.png"%[label,slot]
	var result=root.get_texture().get_image().save_png(file)
	if result!=OK:fail("cannot save "+file)

func begin():
	var args=OS.get_cmdline_user_args()
	port=int(args[0])
	count=int(args[1])
	folder=args[2]
	slot=int(args[3])
	for i in count:team_totals[i%2]+=1
	if port==26991 or port<1024 or port>65535:
		fail("cannot isolate test transport")
		return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.audio.set_muted(true)
	if args[4]=="park":g.open_map(false,false)
	if g.lakeside!=(args[4]=="lake"):
		fail("requested map not active")
		return
	print("MAP_OK ",args[4])
	net=g.link
	net.port=port
	if net.port!=port:
		fail("game did not load isolated test port")
		return
	net.bind_address="127.0.0.1"
	g.online=true
	if slot==0:
		if not net.host(true):
			fail(net.status)
			return
	else:
		if not net.join("127.0.0.1"):
			fail(net.status)
			return
		if not await until(func():return net.ready_to_play and not net.snapshot.is_empty() and g.side==slot%2,"assigned team"):return
		g.deploy()
		if g.state!="menu":
			fail("premature deployment")
			return
	current_peer=g.multiplayer.get_unique_id()
	print("JOINED ",slot," side=",g.side," id=",current_peer," port=",port)
	if not await barrier("joined"):return
	for i in count:
		peers.append(int(FileAccess.get_file_as_string(marker("joined",i)).strip_edges()))
	if slot==0:
		if not await until(func():return net.inputs.size()==count-1 and net.team_counts()==team_totals,"human counts"):return
		fixture()
	else:
		if not await until(func():return net.snapshot.get("started",false),"room started"):return
	if not await launch():return
	if not await until(roster,"all humans assigned and bots balanced"):return
	if not verify_squad():return
	print("DEPLOY_OK team=",g.side," humans=",team_totals," bots=",bots()," spawn=",g.pos)
	prev_round=net.round_id
	if not await barrier("deployed"):return
	if not await duel_position():return
	# Orange tags the host, then blue responds. Read both authoritative
	# per-player scores and replicated opponent energy before proceeding.
	if slot==1:
		if not await tag(0,1):return
		if not await until(func():return g.score>=35 and g.visitors[1].status.energy==2,"orange award"):return
	elif slot==0:
		if not await until(func():return g.relay.local.energy==2 and g.visitors[peers[1]].status.accepted==1,"host receives orange tag"):return
	await capture_view("contact")
	if not await barrier("orange_tag"):return
	if slot==0:
		for hit in 3:
			if not await tag(1,hit+1):return
		if g.score<145 or g.relay.local.outs!=1:
			fail("blue score mismatch")
			return
		print("AWARDS_OK accepted=",g.relay.local.accepted," outs=",g.relay.local.outs," score=",g.score)
	elif slot==1:
		if not await until(func():return g.relay.down() and g.relay.local.lock>0.,"orange temporarily offline"):return
		print("OFFLINE_OK ",g.relay.local.lock," score=",g.score)
	else:
		if not await until(func():return g.visitors[peers[1]].status.energy==0,"observer sees offline player"):return
	if not await barrier("orange_down"):return
	var starting_points=g.points.duplicate()
	if slot==1:
		if not await until(func():return g.relay.local.returns==1 and g.relay.local.energy==3 and g.state=="drop","timed return",14.):return
		if g.pos.y>=0.:
			fail("redeployed to wrong team")
			return
		g.dive=1.
	elif slot==0:
		if not await until(func():return g.visitors[peers[1]].status.returns==1,"host timer",14.):return
	if not await until(func():return g.points[1]<starting_points[1]-1.85 and absf(g.points[0]-starting_points[0])<.2 and g.state=="play" and roster(),"orange ticket deduction and return",15.):return
	print("RETURN_OK points=",g.points)
	if not await barrier("returned"):return
	if slot==0:g.timer=.12
	if not await until(func():return g.state=="end","round results"):return
	if g.points[0]<=g.points[1]:
		fail("inconsistent scoreboard order")
		return
	var board=g.player_rows()
	if board.size()!=count or board[0].id!=1 or board[0].score!=145 or board[0].outs!=1 or board[1].id!=peers[1] or board[1].score!=35:
		fail("round one player ranking "+str(board))
		return
	print("RANK_OK ",board)
	await capture_view("results")
	if not await barrier("finished"):return
	if slot==0:g.restart()
	if not await until(func():return g.state=="menu" and net.round_id>prev_round and net.ready_to_play,"rematch menu"):return
	if g.multiplayer.get_unique_id()!=current_peer or g.side!=slot%2 or g.score!=0 or g.relay.local.accepted!=0 or g.points[0]!=g.points[1]:
		fail("rematch carried stale state or reconnected")
		return
	print("REMATCH_MENU_OK round=",net.round_id," team=",g.side," id=",current_peer)
	if not await barrier("rematch"):return
	if slot==0:fixture()
	elif not await until(func():return net.snapshot.get("started",false),"second round started"):return
	if not await launch():return
	if not await until(roster,"second round all deployed"):return
	if not await barrier("second"):return
	if not await capture_and_commands():return
	if not await guest_assistance():return
	if not await shared_capture():return
	if not await swim_sync():return
	# The final guest leaves first. Verify replacement on the same team.
	if slot==count-1:
		net.stop()
	else:
		team_totals[(count-1)%2]-=1
		if not await until(func():return not g.visitors.has(peers[count-1]) and g.visitors.size()==count-2 and bots()==expected_bots(),"same-team bot replacement"):return
		if slot==0 and net.team_counts()!=team_totals:
			fail("roster did not update")
			return
		if not verify_squad(count-1):return
		print("REPLACEMENT_OK humans=",team_totals," bots=",bots())
		if not await barrier("replaced",count-1):return
		if slot==0:
			if not await until(func():return net.peers.is_empty() and g.visitors.is_empty() and bots()==[11,12],"all guests gone"):return
		net.stop()
	print("VERSUS_PASS ",slot)
	g.queue_free()
	for i in 4:await process_frame
	quit()


func capture_and_commands():
	stage="round two neutral objective"
	if g.control_side[2]!=2 or g.caps!=0:return fail("neutral objective not reset")
	var base=g.points.duplicate()
	var score_before=g.score
	if slot==1:g.pos=g.SITES[2]+Vector2(1.7,1.9)
	if not await until(func():return g.control_side[2]==1 and g.claims[2]<-.985,"orange neutral capture"):return false
	if not await until(func():return g.points[0]<base[0]-.3 and absf(g.points[1]-base[1])<.02,"blue loses tickets after orange capture"):return false
	if slot==1:
		if g.caps!=1 or g.score<score_before+150 or g.current_site!=2:
			return fail("orange capture not rewarded")
	elif g.caps!=0 or g.score!=score_before:
		return fail("capture credit leaked to nonparticipants")
	var leader=g.player_rows()[0]
	if leader.id!=peers[1] or leader.caps!=1 or leader.score<150:return fail("capture leaderboard mismatch")
	print("CAPTURE_OK side=",g.side," slot=",slot," score=",g.score," caps=",g.caps," tickets=",g.points)
	if not await barrier("capture"):return false
	if slot==0:
		issue_key(0)
		for u in g.units:
			var expected=0 if u.team==0 and u.post<3 else -1
			if u.target!=expected:return fail("blue order crossed teams or affected a non-squad bot")
		mark("blue_order")
	elif slot==1:
		if not await until(func():return marked("blue_order",0),"blue command complete"):return false
		issue_key(4)
	if slot==0:
		if not await until(func():return g.team_objectives==[0,4] and g.team_clocks.min()>0.,"orange order replicated"):return false
		var assigned=[0,0]
		for u in g.units:
			if u.post>=3:
				if u.target!=-1:return fail("squad order affected an unassigned bot")
				continue
			var expected=0 if u.team==0 else 4
			if u.target!=expected or g._choose(u)!=expected:return fail("team order isolation failed")
			assigned[u.team]+=1
		if assigned!=[3,3]:return fail("squad size mismatch")
		print("COMMANDS_OK objectives=",g.team_objectives," responding=",assigned)
	if not await until(func():return g.squad==[0,4][g.side] and g.order_time>10.,"local Q objective on both teams"):return false
	if not await barrier("orders"):return false
	# Clients in seats 3 and 4 now override the earlier targets. A repeated
	# snapshot from the previous sender must not revive an obsolete order.
	if count>=3:
		if slot==2:issue_key(3)
		if not await until(func():return g.squad==[3,4][g.side] and g.order_time>9.,"blue client order replicated"):return false
		if not await barrier("blue_peer"):return false
	if count==4:
		if slot==3:issue_key(1)
		if not await until(func():return g.squad==[3,1][g.side] and g.order_time>9.,"orange client order replicated"):return false
		if not await barrier("orange_peer"):return false
	var expected=[3 if count>=3 else 0,1 if count==4 else 4][g.side]
	# The issuing client applies Q optimistically. First wait for a host
	# acknowledgement, because an older snapshot may still be in flight.
	if not await until(func():return g.squad==expected and g.team_objectives[g.side]==expected and g.order_time>8. and g.order_time<14.88,"Q acknowledged by host"):return false
	var initial_time=g.order_time
	await create_timer(.64).timeout
	if g.squad!=expected or g.order_time<7. or g.order_time>=initial_time-.15:
		return fail("Q target or clock overwritten with stale input: actual="+str([g.squad,g.order_time])+" expected="+str(expected)+" initial_time="+str(initial_time))
	print("SQUAD_ORDER_OK slot=",slot," team=",g.side," target=",g.squad," remaining=",g.order_time)
	return await barrier("order_stable")


func issue_key(target:int):
	var delta=g.SITES[target]-g.pos
	g.yaw=atan2(-delta.x,-delta.y)
	for pressed in [true,false]:
		var event=InputEventKey.new()
		event.keycode=KEY_Q
		event.physical_keycode=KEY_Q
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func verify_squad(departed:int=-1):
	var members=g.squad_members()
	if members.size()!=3:return fail("expected exactly three squadmates")
	var player_ids=[]
	for j in count:
		if j!=slot and j!=departed and j%2==g.side:player_ids.append(peers[j]+g.relay.PERSON)
	var found=[]
	for j in 3:
		var m=members[j]
		if not m.has_all(["id","name","role","p","status","helping"]):return fail("missing squad fields")
		if found.has(m.id) or m.id==current_peer+g.relay.PERSON:return fail("duplicate or local player in squad")
		found.append(m.id)
		if j<player_ids.size():
			if not player_ids.has(m.id):return fail("missing same-side human or wrong sort order")
			var v=g.visitors[m.id-g.relay.PERSON]
			if v.team!=g.side or v.role!=m.role or v.p.distance_to(m.p)>.02 or not v.body.visible:return fail("wrong human data")
		else:
			if m.id<0 or m.id>=g.units.size():return fail("invalid AI in squad")
			var u=g.units[m.id]
			if u.team!=g.side or not u.body.visible or u.p.distance_to(m.p)>.02:return fail("wrong AI data")
	print("SQUAD_MEMBERS_OK slot=",slot," teammate_ids=",found)
	return true


func guest_assistance():
	# An orange AI outside the default trio should appear as the assigned
	# helper for the correct seat only, after a real network state update.
	const BOT=17
	if slot==0:
		var remote=g.visitors[peers[1]]
		var u=g.units[BOT]
		u.p=g.SITES[2]+Vector2(0.,17.)
		u.body.position=g.terrain.at(u.p)
		u.path=PackedVector2Array()
		u.target=-1
		u.delay=60.
		u.status.recover=0.
		u.status.rescue_cd=0.
		g.relay.ai_clock=0.
		for i in g.relay.FULL:g.relay._tag(remote.status)
	if not await until(func():return g.units[BOT].status.help_slot==net.seats.get(peers[1],-10)+1,"remote squad rescue seat"):return false
	var reported=[]
	for m in g.squad_members():
		if m.helping:reported.append(m.id)
	if reported!=([BOT] if slot==1 else []):
		return fail("wrong local helping marker "+str(reported))
	if slot==1 and not g.relay.down():return fail("remote rescue target still active")
	if not await barrier("help_assigned"):return false
	if not await until(func():return g.units[BOT].status.help_slot==0,"clear remote rescue marker"):return false
	if slot==1:
		if not await until(func():return g.relay.local.energy==3 and g.relay.local.returns==0 and g.state=="play","remote rescue restored"):return false
	else:
		if not await until(func():return g.visitors[peers[1]].status.energy==3 and g.visitors[peers[1]].status.returns==0,"observer sees guest restored"):return false
	print("SQUAD_RESCUE_SYNC_OK slot=",slot," markers=",reported)
	return await barrier("help_resolved")


func shared_capture():
	# Move an orange teammate and the orange visitor into a freshly reset zone.
	# The server owns the bonus and each player must receive it exactly once.
	if slot==0:
		fixture()
		g.team_clocks=[0.,0.]
		g.claims[2]=0.
		g.control_side[2]=2
		g.flag_color(2)
		var partner=g.units[18]
		partner.p=g.SITES[2]+Vector2(-1.,2.)
		partner.body.position=g.terrain.at(partner.p)
	if not await until(func():return g.control_side[2]==2,"reset neutral for shared score"):return false
	if not await barrier("new_zone"):return false
	var before=g.score
	if slot==1:g.command(2)
	if not await until(func():return g.control_side[2]==1,"team captures assigned zone"):return false
	if slot==1:
		if g.relay.local.missions!=1 or g.caps!=2 or g.score-before<210.:return fail("no joint capture bonus")
		if g.awaiting_order>0.:return fail("team order never acknowledged")
	elif g.relay.local.missions!=0 or g.score!=before:return fail("awarded a bystander")
	if not await until(func():return g.player_rows()[0].score>=360 and g.player_rows()[0].caps==2,"shared capture ranking"):return false
	print("JOINT_CAPTURE_OK slot=",slot," missions=",g.relay.local.missions," score=",g.score)
	return await barrier("joint_capture")

func swim_sync():
	var x=g.terrain.axis(23.) if g.lakeside else 42.
	var spot=Vector2(x,23. if g.lakeside else 0.)
	var home=g.pos
	var id=peers[1]
	if slot==1:
		g.pos=spot
		if not await until(func():return g.swim,"enter river"):return false
		set_key(KEY_CTRL,true)
		if not await until(func():return g.water_depth>1.2 and g.camera.environment==g.underwater,"client dives"):return false
	else:
		var visitor=g.visitors[id]
		if not await until(func():return visitor.get("swimming",false) and visitor.body.position.y<g.water_line-1.0,"other station sees depth"):return false
		if g.relay._can(visitor) or (visitor.bike and visitor.bike.visible):return fail("wrong immersed state")
	if not await barrier("below_surface"):return false
	if slot==1:
		set_key(KEY_CTRL,false)
		if not await until(func():return g.water_depth==0. and g.camera.environment==null,"client resurfaces"):return false
	else:
		if not await until(func():return absf(g.visitors[id].body.position.y-g.water_line)<.065,"surface height replicated"):return false
	if not await barrier("resurfaced"):return false
	if slot==1:
		g.pos=home
		if not await until(func():return not g.swim and g.hands.visible,"swimmer reaches shore"):return false
	else:
		if not await until(func():return not g.visitors[id].swimming,"others see shore"):return false
	print("SWIM_SYNC_OK slot=",slot)
	return await barrier("shore")

func set_key(code,pressed):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
