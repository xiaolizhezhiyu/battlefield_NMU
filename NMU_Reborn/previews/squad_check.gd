extends SceneTree
## Offline regression on the two actual competition terrains. Every frame in
## each scenario goes through the game's regular clock and scene update.
var g
var failures=[]
var checks=0
var map_name=""
const STEP=1./60.
const FIELDS=["id","name","role","p","status","helping"]

func _initialize():call_deferred("run")

func expect(ok,label):
	checks+=1
	if not ok:
		failures.append(map_name+" "+label)
		print("FAIL ",map_name," ",label)
	return ok

func tick(n:int):
	for j in n:g._process(STEP)

func place(u,p:Vector2):
	u.p=p
	u.body.position=g.terrain.at(p)
	u.path=PackedVector2Array()
	u.index=0
	u.target=-1
	u.delay=90.
	u.speed=0.
	u.status.recover=0.
	u.status.rescue_cd=0.

func fresh():
	g._reset()
	g._menu()
	g.selected=0
	g.deploy()
	g.dive=1.
	tick(1)
	for u in g.units:
		place(u,Vector2(g.SITES[2].x,79.+u.post*.38)*(1. if u.team==0 else -1.))
		u.status.recover=90.
	g.pos=g.SITES[2]+Vector2(0.,20.)
	tick(1)

func check_members():
	var people=g.squad_members()
	if not expect(people.size()==3,"roster contains exactly three teammates"):return
	var ids=[]
	for m in people:
		if not expect(m.has_all(FIELDS),"complete teammate fields"):continue
		if not expect(m.id>=0 and m.id<g.units.size(),"AI identity"):continue
		var u=g.units[m.id]
		expect(not ids.has(m.id) and u.team==g.side and u.body.visible,"unique active teammate")
		expect(not str(m.name).is_empty() and m.role in [0,1,2] and m.p.distance_to(u.p)<.01,"metadata and position")
		expect(m.status.energy==u.status.energy and not m.helping,"initial energy and helping flag")
		ids.append(m.id)
	print("SQUAD_ROSTER ",map_name," ",ids)

func down():
	for i in g.relay.FULL:g.relay._tag(g.relay.local)
	expect(g.relay.down(),"signal lost")

func any_en_route():
	for u in g.units:
		if u.status.get("help_slot",0)!=0:return true
	return false

func monitor(rescuer,around_wall:bool):
	var initial=g.pos.distance_to(rescuer.p)
	var previous=rescuer.p
	var length=0.
	var did_appear=false
	var had_help=false
	var wall_collision=false
	var wrongly_dispatched=false
	var duration=0.
	var max_speed=0.
	var last_dist=initial
	var credited_through_wall=false
	down()
	for j in 460:
		tick(1)
		duration+=STEP
		var distance=rescuer.p.distance_to(g.pos)
		var segment=previous.distance_to(rescuer.p)
		max_speed=maxf(max_speed,segment/STEP)
		length+=segment
		if segment>.00001:
			for k in 4:
				if g.terrain.blocked(previous.lerp(rescuer.p,(k+1)/4.),.0):wall_collision=true
		previous=rescuer.p
		for u in g.units:
			if u.status.get("help_slot",0)!=0:
				if u.id!=rescuer.id or u.status.help_slot!=1:wrongly_dispatched=true
				else:had_help=true
		for m in g.squad_members():
			if m.get("helping",false):
				if m.id==rescuer.id:did_appear=true
				else:wrongly_dispatched=true
		last_dist=distance
		if not g.relay.down():
			credited_through_wall=not g.relay._visible(rescuer.p,g.pos)
			break
	var context="corner" if around_wall else "clear"
	expect(had_help and did_appear,context+" active helper listed")
	expect(not wrongly_dispatched,context+" ineligible AI excluded")
	expect(length>initial-3. and max_speed<12.,context+" actual travel without teleport")
	expect(not wall_collision and not credited_through_wall,context+" no wall crossing or obstructed rescue")
	expect(last_dist<=2.7 and duration>=1.63 and duration<g.relay.WAIT-.01,context+" rescue timing and distance")
	expect(g.relay.local.energy==g.relay.FULL and g.relay.local.returns==0 and g.state=="play",context+" recovered without redeployment")
	if around_wall:expect(length>initial-last_dist+.4,context+" took a detour")
	tick(20)
	expect(not any_en_route(),context+" cleared rescue assignment")
	expect(g.relay.local_pose<.13,context+" restored standing pose")
	print("SQUAD_RESCUE ",map_name," ",context," AI=",rescuer.id," start=%.2f route=%.2f end=%.2f seconds=%.2f max_speed=%.2f"%[initial,length,last_dist,duration,max_speed])

func clear_path():
	fresh()
	check_members()
	var x=g.SITES[2].x
	var helper=g.units[0]
	place(helper,Vector2(x,36.))
	# Two closer but unavailable teammates must not steal the assignment.
	place(g.units[1],Vector2(x,24.))
	g.units[1].status.recover=30.
	place(g.units[2],Vector2(x,25.))
	g.units[2].status.rescue_cd=30.
	monitor(helper,false)

func find_corner():
	# Use an actual building corner with two walkable nav cells on opposite
	# sides. Their chord crosses the structure while an open route goes around.
	for wall in g.terrain.solid:
		if minf(wall.size.x,wall.size.y)<10.:continue
		for dx in [-1,1]:
			for dy in [-1,1]:
				var c=Vector2(wall.position.x if dx==1 else wall.end.x,wall.position.y if dy==1 else wall.end.y)
				var p=((c+Vector2(7.*dx,-3.*dy))*.5).round()*2.
				var q=((c+Vector2(-3.*dx,7.*dy))*.5).round()*2.
				if g.terrain.blocked(p,1.) or g.terrain.blocked(q,1.):continue
				if g.terrain.height(p)<-.7 or g.terrain.height(q)<-.7 or g.relay._visible(p,q):continue
				if not wall.has_point((p+q)*.5):continue
				if g.terrain.route(p,q).size() not in range(5,13):continue
				var far=true
				for site in g.SITES:
					if minf(p.distance_to(site),q.distance_to(site))<12.:far=false
				if far:return [p,q]
	return []

func corner_path():
	fresh()
	var pair=find_corner()
	if not expect(pair.size()==2,"valid actual building corner"):return
	g.pos=pair[0]
	var helper=g.units[0]
	place(helper,pair[1])
	print("SQUAD_CORNER ",map_name," player=",g.pos," helper=",helper.p)
	monitor(helper,true)

func timeout():
	fresh()
	var base_points=g.points.duplicate()
	# One nearby AI is itself unavailable, another is still on cooldown.
	place(g.units[0],g.pos+Vector2(0,4))
	g.units[0].status.energy=0
	g.units[0].status.lock=24.
	place(g.units[1],g.pos+Vector2(0,7))
	g.units[1].status.rescue_cd=19.
	place(g.units[2],g.pos+Vector2(0,9))
	g.units[2].status.recover=18.
	down()
	var duration=0.
	var invalid=false
	for j in 460:
		tick(1)
		duration+=STEP
		if any_en_route():invalid=true
		if not g.relay.down():break
	expect(not invalid,"no unavailable helper dispatched")
	expect(absf(duration-g.relay.WAIT)<.06 and g.relay.local.returns==1 and g.state=="drop","normal timed return")
	expect(absf(g.points[0]-(base_points[0]-2.))<.1 and g.points[1]==base_points[1],"one ticket penalty only")
	g.dive=1.
	tick(2)
	expect(g.state=="play" and g.relay.local.energy==g.relay.FULL and g.pos.distance_to(g.spawn_point())<.1,"redeployed at home")
	print("SQUAD_TIMEOUT ",map_name," seconds=",duration," tickets=",g.points," returns=",g.relay.local.returns)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.audio.set_muted(true)
	if not g.has_method("squad_members"):
		print("WAITING FOR squad_members()")
		quit(2)
		return
	for lake in [true,false]:
		if not lake:g.open_map(false,false)
		map_name="lake" if lake else "park"
		clear_path()
		corner_path()
		reassign()
		timeout()
		member_spawn()
	print("SQUAD_CHECK ",checks-failures.size(),"/",checks," failures=",failures)
	g.queue_free()
	for j in 3:await process_frame
	quit(0 if failures.is_empty() else 1)


func reassign():
	fresh()
	var first=g.units[0]
	var other=g.units[7]
	place(first,g.pos+Vector2(0,12))
	place(other,g.pos+Vector2(0,20))
	down()
	tick(39)
	expect(first.status.help_slot==1 and other.status.help_slot==0,"single initial responder")
	first.status.energy=0
	first.status.lock=24.
	first.status.rescue_cd=24.
	tick(21)
	expect(first.status.help_slot==0 and other.status.help_slot==1,"rescue reassigned once original helper is lost")
	var identified=false
	for m in g.squad_members():
		if m.id==other.id and m.helping:identified=true
	expect(identified,"replacement outside default trio promoted to squad")
	for i in 370:
		tick(1)
		if not g.relay.down():break
	expect(g.relay.local.energy==3 and g.relay.local.returns==0 and not any_en_route(),"substitute completed rescue")
	print("SQUAD_REASSIGNED ",map_name," helper=",other.id," remaining=",g.relay.local.lock)


func press(k:int):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=true
	g._input(ev)

func member_spawn():
	fresh()
	var squad=g.squad_members()
	var ai=g.units[squad[0].id]
	var ally=g.SITES[2]+Vector2(0,36.)
	place(ai,ally)
	ai.status.recover=90.
	g.redeploy()
	press(KEY_7)
	expect(g.squad_spawn==ai.id,"select active squadmate using key 7")
	g.deploy()
	expect(g.state=="drop" and absf(g.pos.distance_to(ally)-2.35)<.03 and not g.terrain.blocked(g.pos,.78),"deploy beside teammate")
	g.dive=1.
	tick(2)
	g.redeploy()
	press(KEY_7)
	ai.status.energy=0
	ai.status.lock=20.
	tick(2)
	expect(g.squad_spawn==-1 and g.selected==0,"cancel stale deployment target")
	press(KEY_7)
	expect(g.squad_spawn==-1,"reject offline teammate")
	g.deploy()
	expect(g.state=="drop" and g.pos.distance_to(g.base_point(g.side))<.1,"fallback to home base")
	g.dive=1.
	tick(2)
	g.redeploy()
	ai.status.energy=3
	ai.status.lock=0.
	place(ai,g.terrain.solid[0].get_center())
	press(KEY_7)
	expect(g.squad_spawn==-1,"reject obstructed landing zone")
	var river=Vector2(g.terrain.axis(25.),25.) if g.lakeside else Vector2(34.,0.)
	place(ai,river)
	expect(g.terrain.height(river)<-.85,"river landing fixture underwater")
	press(KEY_7)
	expect(g.squad_spawn==-1,"reject submerged teammate")
	print("SQUAD_SPAWN ",map_name," checked adjacent, lost, blocked, submerged")
