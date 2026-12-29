extends SceneTree
## Regression for both public interiors on both fictional competition maps.
## Run: godot --headless --path . --script res://previews/hall_check.gd
## Real walking input and camera code are exercised at fixed 60 Hz.
const DT=1./60.
const DIRS=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const SIDES=["north","east","south","west"]
var g
var terrain
var checked=0
var errors=[]
var context=""

func _initialize():call_deferred("run")

func check(ok,label:String):
	checked+=1
	if not ok:
		errors.append(context+" "+label)
		print("FAIL ",context," ",label)
	return ok

func key(code,down):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func frame(n:int=1):
	for i in n:g._process(DT)

func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)

func prepare():
	g._reset()
	g._menu()
	g.selected=0
	g.deploy()
	g.dive=1.
	frame()
	for u in g.units:
		u.p=Vector2(g.SITES[2].x,(75.+u.post*.57)*(1 if u.team==0 else -1))
		u.body.position=terrain.at(u.p)
		u.path=PackedVector2Array()
		u.target=-1
		u.index=0
		u.delay=150.
		u.status.recover=150.
		u.status.rescue_cd=0.
		u.speed=0.
	g.third_person=false
	g.pitch=0.
	g.relay.ai_clock=0.

func line_open(a:Vector2,b:Vector2,margin=.38)->bool:
	var samples=maxi(1,ceili(a.distance_to(b)/.14))
	for i in range(samples+1):
		var q=a.lerp(b,float(i)/samples)
		if terrain.blocked(q,margin) or terrain.height(q)<-.90:return false
	return true

func route_ok(a:Vector2,b:Vector2)->bool:
	var route=terrain.route(a,b)
	if route.is_empty() or route[0].distance_to(a)>1.5 or route[-1].distance_to(b)>1.5:return false
	var prev=a
	for q in route:
		if not line_open(prev,q):return false
		prev=q
	return line_open(prev,b)

func move(start:Vector2,direction:Vector2,meters:float)->Dictionary:
	g.pos=start
	g.yaw=atan2(-direction.x,-direction.y)
	g.walking=0.
	g._walk(DT)
	var stats={"stalls":0,"step":0.,"wet":false,"blocked":false,"error":0.}
	var steps=roundi(meters/(5.1*DT))
	key(KEY_W,true)
	for i in steps:
		var before=g.pos
		var last_height=terrain.height(before)
		g._walk(DT)
		if (g.pos-before).dot(direction)<.079:stats.stalls+=1
		stats.step=maxf(stats.step,absf(last_height-terrain.height(g.pos)))
		stats.wet=stats.wet or g.swim
		stats.blocked=stats.blocked or terrain.blocked(g.pos,.001)
		stats.error=maxf(stats.error,absf(g.camera.position.y-terrain.height(g.pos)-1.59))
	key(KEY_W,false)
	return stats

func door(h,i:int):
	var v:Vector2=DIRS[i]
	var side=SIDES[i]
	var edge=h.center+h.half*v
	var approach=edge+v*3.6
	var inside=edge-v*3.6
	check(terrain.inside(approach)==null,side+" starts outside")
	check(terrain.inside(inside)==h,side+" entrance leads into this hall")
	var free=true
	for lane in [-2.61,0.,2.61]:
		var offset=v.orthogonal()*lane
		if not line_open(edge+offset+v*.6,edge+offset-v*.6,.02):free=false
	check(free,side+" clear central opening")
	var a=move(approach,-v,7.2)
	check(a.stalls==0 and not a.blocked and not a.wet and g.pos.distance_to(inside)<.06 and terrain.inside(g.pos)==h,side+" walk in via W "+str(a))
	check(a.step<.22 and a.error<.058,side+" no height or eye discontinuity "+str(a))
	var b=move(g.pos,v,7.2)
	check(b.stalls==0 and not b.blocked and not b.wet and g.pos.distance_to(approach)<.06 and terrain.inside(g.pos)==null,side+" walk out via W "+str(b))
	check(b.step<.22 and b.error<.058,side+" exit height "+str(b))
	check(route_ok(approach,h.center) and route_ok(h.center,approach),side+" bidirectional navigation to centre")
	for sign_x in [-1,1]:
		var flank=edge+v.orthogonal()*4.3*sign_x
		check(terrain.blocked(flank,.09),side+" solid wall flank "+str(sign_x))
		var start=flank+v*1.9
		if terrain.blocked(start):start=flank+v*1.2
		check(not terrain.blocked(start),"valid side-wall approach "+side+str(sign_x))
		var sidewalk=move(start,-v,3.8)
		check(sidewalk.stalls>0 and (g.pos-edge).dot(v)>0. and not terrain.blocked(g.pos,.0),side+" cannot cross side wall "+str(sign_x))

func inside_walk(h):
	check(terrain.inside(h.center)==h and not terrain.blocked(h.center),"centre walkable")
	var count=0
	var classified=true
	var max_error=0.
	var size:Vector2=h.half
	for i in range(1,12):
		for j in range(1,12):
			var q=h.center+(size-Vector2.ONE*1.1)*Vector2((i-6)/5.,(j-6)/5.)
			if terrain.blocked(q):continue
			count+=1
			if terrain.inside(q)!=h:classified=false
			max_error=maxf(max_error,absf(h.level-terrain.height(q)))
	check(classified,"interior samples consistently assigned to this hall")
	check(count>=30 and max_error<.06,"interior deck samples="+str(count)+" max_error="+str(max_error))
	for d in [Vector2.RIGHT,Vector2.DOWN]:
		var span=h.half.dot(d)-2.1
		var start=h.center-d*span
		var stats=move(start,d,2.*span)
		check(stats.stalls==0 and not stats.wet and not stats.blocked and stats.step<.08 and g.pos.distance_to(h.center+d*span)<.06,"open central aisle "+str(d)+" "+str(stats))
	print("HALL_WALK ",context," doors=4 deck_samples=",count," maximum_difference=",max_error)

func rescue(h):
	prepare()
	var helper=g.units[0]
	var start
	var target
	for d in DIRS:
		var edge=h.center+h.half*d
		var a=edge+d*4.
		var b=edge-d*minf(6.5,h.half.dot(d.abs())-.8)
		if terrain.inside(b)==h and terrain.inside(a)==null and line_open(a,b,.44):
			start=a
			target=b
			break
	if not check(start!=null,"known clear rescue doorway"):return
	g.pos=target
	helper.p=start
	helper.body.position=terrain.at(start)
	helper.status.recover=0.
	g._walk(DT)
	for i in g.relay.FULL:g.relay._tag(g.relay.local)
	var previous=helper.p
	var assigned=false
	var entered=false
	var clear=true
	var time=0.
	var distance=0.
	for i in 454:
		frame()
		time+=DT
		if helper.status.help_slot==1:assigned=true
		if terrain.inside(helper.p)==h:entered=true
		var segment=previous.distance_to(helper.p)
		if segment>.23 or not line_open(previous,helper.p,.08):clear=false
		distance+=segment
		previous=helper.p
		if not g.relay.down():break
	check(assigned and entered and clear and distance>4.,"helper passed through doorway without crossing a wall")
	check(g.relay.local.returns==0 and g.relay.local.energy==g.relay.FULL and g.state=="play" and g.pos.distance_to(target)<.1,"revived indoors without redeployment")
	check(helper.p.distance_to(target)<=2.5 and g.relay._visible(helper.p,target),"reachable rescue contact")
	frame(25)
	check(terrain.inside(xz(g.camera.position))==h and absf(g.camera.position.y-h.level-1.59)<.06,"view recovered inside hall")
	print("HALL_RESCUE ",context," distance=%.2f seconds=%.2f"%[distance,time])

func deploy_inside(h):
	prepare()
	var member=g.units[0]
	member.p=h.center
	member.body.position=terrain.at(member.p)
	g.redeploy()
	g.select_member(0)
	if not check(g.squad_spawn==member.id,"indoor squad member available"):return
	g.deploy()
	check(g.state=="drop" and terrain.inside(g.pos)==h and not terrain.blocked(g.pos,.7),"squad deployment selected an open indoor landing")
	var entry_frame=-1
	var bad_frames=0
	var shell_frames=0
	var shell_first=-1
	var shell_last=-1
	var wall_frames=0
	var lowest_eye=INF
	var previous=g.camera.position
	var max_final_shift=0.
	for i in 265:
		frame()
		var cam=g.camera.position
		var delta=cam.y-h.level
		if terrain.inside(xz(cam))==h and delta>4.08 and delta<4.36+h.floors*3.75:
			shell_frames+=1
			if shell_first<0:shell_first=i
			shell_last=i
		if delta>0. and delta<=3.96 and h.bounds.grow(.4).has_point(xz(cam)) and terrain.blocked(xz(cam),.025):
			wall_frames+=1
		if terrain.inside(xz(cam))==h and delta<3.65:
			if entry_frame<0:entry_frame=i
		if g.dive>.91 and g.state=="drop":
			if terrain.inside(xz(cam))!=h or terrain.blocked(xz(cam),.04):bad_frames+=1
			lowest_eye=minf(lowest_eye,delta)
			max_final_shift=maxf(max_final_shift,cam.distance_to(previous))
		previous=cam
		if g.state=="play":break
	frame(5)
	var eye=g.camera.position
	check(g.state=="play" and terrain.inside(xz(eye))==h and xz(eye).distance_to(g.pos)<.03,"first-person view landed in the hall")
	check(absf(eye.y-h.level-1.59)<.07 and g.hands.visible and not g.human.visible,"correct eye and avatar at landing")
	check(entry_frame>=0 and bad_frames==0 and lowest_eye>1.35 and max_final_shift<.38,"final approach inside, unobstructed and smooth")
	check(shell_frames==0 and wall_frames==0,"descent through occupied volume: upper_shell_frames="+str(shell_frames)+" span="+str([shell_first,shell_last])+" walls="+str(wall_frames))
	print("HALL_DEPLOY ",context," entry_frame=",entry_frame," invalid_tail_frames=",bad_frames," last_step_max=",max_final_shift," eye=",eye.y-h.level)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.audio.set_muted(true)
	g.set_process(false)
	for lake in [true,false]:
		if not lake:g.open_map(false,false)
		terrain=g.terrain
		context="lake" if lake else "park"
		var map_name=context
		if not terrain.has_method("inside"):
			check(false,"missing terrain.inside")
			continue
		check(terrain.halls.size()==2,"exactly two interiors")
		var kinds=[]
		for hall in terrain.halls:
			context=map_name+"/"+hall.kind
			kinds.append(hall.kind)
			prepare()
			inside_walk(hall)
			chase_camera(hall)
			for i in 4:door(hall,i)
			rescue(hall)
			deploy_inside(hall)
			variant_landings(hall)
		context=map_name
		check(kinds.has("library") and kinds.has("cafe"),"both expected interiors")
	print("HALL_CHECK ",checked-errors.size(),"/",checked," failures=",errors.size())
	key(KEY_W,false)
	g.queue_free()
	for j in 4:await process_frame
	quit(0 if errors.is_empty() else 1)


func chase_camera(h):
	g.pos=h.center
	g.third_person=true
	var max_above=0.
	var collision=false
	for angle in [-1.25,-.85,-.32,0.,.42,1.2]:
		for j in 8:
			g.pitch=angle
			g.yaw=TAU*j/8.
			g._walk(DT)
			var q=xz(g.camera.position)
			max_above=maxf(max_above,g.camera.position.y-h.level)
			if terrain.blocked(q,.01) or g.camera.position.y<h.level+.15:collision=true
	check(not collision,"third-person camera avoids sides and floor")
	check(max_above<4.08,"third-person camera remains below ceiling, max y="+str(max_above))
	g.pitch=0.
	g.yaw=0.
	g.third_person=false


# Include off-centre landings, side aisles and furniture beyond the main paths.
func variant_landings(h):
	var samples=0
	var routed=0
	var stopped=0
	var max_jump=0.
	var blocked=0
	var worst_yaw=0.
	var worst_at=Vector2.ZERO
	for i in range(-4,5):
		for j in range(-3,4):
			var target=h.center+(h.half-Vector2(1.11,1.11))*Vector2(i/4.,j/3.)
			if terrain.blocked(target,.78):continue
			g.pos=target
			g.yaw=PI-.035 if samples%2 else -.035
			g.pitch=-.024
			g.overview=Vector3(15,165,129)
			g.camera.position=g.overview
			g.camera.look_at(Vector3(0,0,-4))
			g._prepare_hall_approach(h)
			if g._entry_path.get_point_count()>2:routed+=1
			if g._entry_path.get_point_count()<2:stopped+=1
			var eye=terrain.at(target,1.59)
			var prev=g.camera.position
			var last_rot=g.camera.quaternion
			for k in 221:
				g.dive=(k+1)/221.
				g._hall_approach(eye)
				var p=g.camera.position
				var above=p.y-h.level
				if terrain.inside(xz(p))==h and above>4.08 and above<4.36+h.floors*3.75:blocked+=1
				if h.bounds.grow(.4).has_point(xz(p)) and above<3.96 and terrain.blocked(xz(p),.1):blocked+=1
				if g.dive>.605:max_jump=maxf(max_jump,prev.distance_to(p))
				var angle=last_rot.angle_to(g.camera.quaternion)
				if angle>worst_yaw:
					worst_yaw=angle
					worst_at=target
				prev=p
				last_rot=g.camera.quaternion
			samples+=1
	check(samples>=10,"multiple interior deployment samples")
	check(blocked==0,"alternate deployment path collisions "+str(blocked))
	check(stopped==0,"reachable deployment paths to all sampled open points "+str(stopped))
	check(max_jump<.87,"maximum indoor camera movement per frame "+str(max_jump))
	check(rad_to_deg(worst_yaw)<8.,"indoor camera angular continuity "+str(rad_to_deg(worst_yaw)))
	print("HALL_VARIANTS ",context," samples=",samples," nonstraight=",routed," fallback=",stopped," blocked_frames=",blocked," peak_step=",max_jump," peak_angle_deg=",rad_to_deg(worst_yaw)," at=",worst_at)
