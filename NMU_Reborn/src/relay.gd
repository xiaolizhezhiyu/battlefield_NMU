extends RefCounted
## Prism team game. All changes to energy and team tickets are decided by the host.
const REACH=36.
const INTERVAL=.185
const WAIT=7.
const LOCK=.55
const FULL=3
const GRACE=2.6
const PERSON=23
var g
var local={}
var focus=-1
var blink=0.
var last_award=0
var last_text=""
var sequence=0
var request=-1
var fx
var ai_clock=0.
var rng=RandomNumberGenerator.new()
var damage=0.
var charge=1.
var warmup=0.
var next_spawn=0
var need_drop=false
var aiming=0.
var kick=0.
var action_log=[]
var old_energy=FULL
var old_returns=0
var local_pose=0.
var targets={}
var net_events={}

func entry():
	return {"help_slot":0,"missions":0,"score":0.,"held":0.,"caps":0,"lock":0.,"protect":0.,"recover":0.,"accepted":0,"saves":0,"seen":-1,"energy":FULL,"regen":0.,"outs":0,"returns":0,"cast_id":0,"cast_target":-1,"kind":0,"arrival":0.,"rescue_cd":0.}
func reset(game):
	g=game
	local=entry()
	focus=-1
	blink=0.
	damage=0.
	charge=1.
	warmup=0.
	aiming=0.
	kick=0.
	next_spawn=0
	need_drop=false
	old_energy=FULL
	old_returns=0
	local_pose=0.
	request=-1
	sequence=0
	ai_clock=0.
	rng.seed=5281
	action_log.clear()
	targets.clear()
	net_events.clear()
	if is_instance_valid(fx):fx.free()
	fx=null
	if g.tour:return
	fx=preload("res://src/prism_fx.gd").new()
	g.world_root.add_child(fx)
	fx.setup(g)
	for i in g.units.size():
		var u=g.units[i]
		u.status=entry()
		u.status.recover=rng.randf_range(2.,7.)
		u.pose_blend=0.
		u.face=0.
		u.face_time=0.
		u.id=i
		targets[i]=u
func down():
	return local.energy<=0
func _visible(a:Vector2,b:Vector2):
	var normal=(b-a).orthogonal()
	for wall:Rect2 in g.terrain.solid:
		if maxf(a.x,b.x)<wall.position.x or minf(a.x,b.x)>wall.end.x or maxf(a.y,b.y)<wall.position.y or minf(a.y,b.y)>wall.end.y:continue
		if absf(normal.dot(wall.get_center()-a))<=normal.abs().dot(wall.size)*.5:return false
	return true
func _can(u,team=-1):
	if not u.body.visible or u.get("swimming",false):return false
	if team<0:team=g.side
	if u.team==team:return u.status.energy<FULL or u.status.lock>0.
	return u.status.energy>0 and u.status.protect<=0.
func _select():
	var cost=INF
	var best=-1
	var eye=g.camera.position
	var dir=-g.camera.global_basis.z
	for i in targets:
		var u=targets[i]
		if not _can(u) or g.pos.distance_squared_to(u.p)>REACH*REACH:continue
		var delta=u.body.position+Vector3.UP*(.76 if u.status.energy==0 else 1.12)-eye
		var depth=delta.dot(dir)
		if depth<=0.:continue
		var off=(delta-dir*depth).length()/(.69+depth*.035)
		var value=off+.003*depth
		if off<1. and value<cost and _visible(g.pos,u.p):
			cost=value
			best=i
	return best
func _tag(s):
	if s.energy==0:return
	s.energy-=1
	s.lock=WAIT if s.energy==0 else LOCK
	s.protect=.12
	s.regen=6.
func _release(s):
	s.energy=FULL
	s.lock=0.
	s.protect=GRACE
	s.regen=0.
func _event(s,target,kind):
	s.cast_id=(s.cast_id+1)&65535
	s.cast_target=target
	s.kind=kind
func _apply(sender,p,idx,team=0):
	if sender.recover>.034 or sender.energy==0:return false
	var u
	if idx==PERSON+g.multiplayer.get_unique_id():
		if g.state!="play" or g.swim:return false
		if team==g.side:
			if local.energy==FULL:return false
		elif local.energy==0 or local.protect>0.:return false
		u={"p":g.pos,"team":g.side,"status":local}
	else:
		if not targets.has(idx):return false
		u=targets[idx]
		if not _can(u,team):return false
	if p.distance_to(u.p)>REACH+1. or not _visible(p,u.p):return false
	if u.team==team:
		_release(u.status)
		sender.saves+=1
		_event(sender,idx,1)
	else:
		_tag(u.status)
		if u.status.energy==0:sender.outs+=1
		_event(sender,idx,2 if u.status.energy==0 else 0)
	sender.accepted+=1
	sender.score+=[35,50,75][sender.kind]
	sender.recover=INTERVAL
	return true
func _feedback(kind,award):
	last_award=award
	last_text=["命中","救援","击破护盾"][kind]
	g.score+=award
	blink=.57
	g.audio.cue("rescue" if kind==1 else ("claim" if kind==2 else "prism"))
	if kind!=0:_log(last_text+"    +"+str(award),kind)
func _log(msg,kind):
	action_log.push_front([msg,kind,3.2])
	if action_log.size()>3:action_log.pop_back()
func _origin():
	return g.human.prism_origin()
func _miss():
	var a=_origin()
	var dir=-g.camera.global_basis.z
	var b=g.camera.position+dir*REACH
	for j in range(1,49):
		var point=g.camera.position+dir*(REACH*j/48.)
		var p=Vector2(point.x,point.z)
		if g.terrain.blocked(p,.0) or point.y<g.terrain.height(p)+.08:
			b=point
			break
	fx.cast(a,b,g.side,3)
	g.audio.cue("prism")
func recharge():
	if not down() and not g.riding and not g.swim and charge<.999 and warmup<=0.:
		warmup=1.48
		g.audio.cue("empty")
func press():
	if g.tour or g.paused or g.state!="play" or local.recover>.001 or down():return
	if g.swim or g.riding:return
	if warmup>0.:return
	charge=maxf(0.,charge-1./12.)
	if charge<.01:warmup=1.48
	kick=1.
	focus=_select()
	if focus<0:
		_miss()
		local.recover=INTERVAL
		return
	sequence+=1
	request=focus
	if g.link.mode==2:
		local.recover=INTERVAL
		var u=targets[focus]
		fx.cast(_origin(),u.body.position+Vector3.UP*.98,g.side,1 if u.team==g.side else 0)
	elif _apply(local,g.pos,focus,g.side):
		_feedback(local.kind,[35,50,75][local.kind])
		_show_cast(local,_origin(),g.side)
func _show_cast(s,a,team):
	var id=s.cast_target
	var b
	if id==PERSON+g.multiplayer.get_unique_id():
		b=g.terrain.at(g.pos,1.04)
	elif targets.has(id):
		b=targets[id].body.position+Vector3.UP*.98
	else:return
	if g.camera.position.distance_squared_to(b)<85.*85. or g.camera.position.distance_squared_to(a)<85.*85.:
		fx.cast(a,b,team,s.kind)
		if g.state=="play" and g.camera.position.distance_squared_to(a)>2. and g.camera.position.distance_squared_to(a)<54.*54.:
			g.audio.nearby(a,team,s.kind)
func remote(unit,v):
	var status=unit.status
	if status.seen==v.seq:return
	status.seen=v.seq
	if v.active and not v.bike and not unit.get("swimming",false) and v.seq>0 and v.target!=unit.id and _apply(status,v.p,v.target,unit.team):
		_show_cast(status,unit.body.position+Vector3.UP*1.27,unit.team)
func receive(data):
	var count=data.accepted-local.accepted
	if count>0:
		var saves=data.saves-local.saves
		var outs=data.outs-local.outs
		_feedback(data.kind,count*35+saves*15+outs*40)
	for field in ["energy","accepted","saves","outs","returns","lock","protect","regen"]:local[field]=data[field]
func replay(id,s,body,team):
	var old=net_events.get(id,0)
	if old!=s.cast_id and s.cast_id!=0 and net_events.has(id):
		_show_cast(s,body.position+Vector3.UP*1.25,team)
	net_events[id]=s.cast_id
func _cool(s,dt):
	s.recover=maxf(0.,s.recover-dt)
	s.protect=maxf(0.,s.protect-dt)
	s.rescue_cd=maxf(0.,s.rescue_cd-dt)
	s.lock=maxf(0.,s.lock-dt)
	s.regen=maxf(0.,s.regen-dt)
	if s.energy==0:
		if s.lock>0.:return false
		s.returns+=1
		_release(s)
		return true
	if s.energy<FULL and s.regen<=0.:
		s.energy+=1
		s.regen=1.25 if s.energy<FULL else 0.
	return false
func _restore_bot(u):
	var base=Vector2(8. if g.lakeside else 0.,64. if u.team==0 else -64.)
	u.p=base+Vector2((u.post%4-1.5)*1.6,(u.post/4)*1.7)
	if g.terrain.blocked(u.p):u.p=base
	u.target=-1
	u.path=PackedVector2Array()
	u.index=0
	u.delay=.3
	u.pose_blend=0.
	u.body.position=g.terrain.at(u.p)
	u.body.pose(0.,0.,false)
	u.body.rotation.y=0. if u.team==0 else PI
	g.points[u.team]=maxf(0.,g.points[u.team]-2.)
func _ai():
	g.roster.dispatch(g)
	var first=rng.randi_range(0,g.units.size()-1)
	var me=PERSON+g.multiplayer.get_unique_id()
	for n in g.units.size():
		var u=g.units[(first+n)%g.units.size()]
		if not u.body.visible or u.status.energy==0 or u.status.recover>0. or u.status.help_slot>0:continue
		var best=21.
		var hit=null
		var dst=-1
		var save=false
		for id in targets:
			var other=targets[id]
			if id>=PERSON and g.terrain.height(other.p)<-1.79:continue
			if id==u.id or not other.body.visible:continue
			var friendly=other.team==u.team
			if friendly:
				if id>=PERSON or other.status.energy!=0 or other.status.lock>WAIT-1.65 or u.status.rescue_cd>0.:continue
			elif other.status.protect>0. or other.status.energy==0:continue
			var d=u.p.distance_to(other.p)
			if friendly:
				if d>12.:continue
				d-=28.
			if d<best and _visible(u.p,other.p):
				hit=other.status
				best=d
				dst=id
				save=friendly
		if g.state=="play" and not g.swim:
			var d=u.p.distance_to(g.pos)
			if u.team!=g.side and not down() and local.protect<=0. and d<best and _visible(u.p,g.pos):
				hit=local
				dst=me
				save=false
		if hit==null:continue
		if save:
			_release(hit)
			u.status.rescue_cd=11.
		else:_tag(hit)
		_event(u.status,dst,1 if save else (2 if hit.energy==0 else 0))
		u.status.recover=rng.randf_range(1.8,3.15)
		var toward=(g.pos if dst==me else targets[dst].p)-u.p
		u.face=atan2(-toward.x,-toward.y)
		u.face_time=.67
		_show_cast(u.status,u.body.position+Vector3.UP*1.28,u.team)
func _local_changes():
	if local.returns!=old_returns:
		old_returns=local.returns
		need_drop=true
		local_pose=0.
		g.active=0.
	elif local.energy<old_energy:
		damage=.58
		g.audio.cue("offline" if down() else "shield")
		if down():
			g._dismount()
			g.skip_ui=false
			g.active=0.
			g.lift=0.
			g.vy=0.
			g.walking=0.
			g.alert_time=0.
			next_spawn=0
			g.squad_spawn=-1
	elif local.energy>old_energy:
		if old_energy==0:
			g.squad_spawn=-1
			g.audio.cue("rescue")
			g.notice("队友已恢复你的信号",2.)
		elif local.energy==FULL:g.audio.cue("return")
	old_energy=local.energy
	if need_drop and not g.paused and g.state=="play":
		need_drop=false
		g.redeploy()
		g.selected=next_spawn
		g.deploy()
func tick(dt):
	fx.tick(dt)
	blink=maxf(0.,blink-dt)
	damage=maxf(0.,damage-dt)
	kick=maxf(0.,kick-dt*5.)
	for e in action_log:e[2]-=dt
	while not action_log.is_empty() and action_log.back()[2]<=0.:action_log.pop_back()
	if warmup>0.:
		warmup=maxf(0.,warmup-dt)
		if warmup<=0.:charge=1.;g.audio.cue("return")

	if g.link.mode!=2:
		if _cool(local,dt):g.points[g.side]=maxf(0.,g.points[g.side]-2.)
		for u in g.units:
			if _cool(u.status,dt):_restore_bot(u)
		for v in g.visitors.values():
			if _cool(v.status,dt):g.points[v.team]=maxf(0.,g.points[v.team]-2.)
		ai_clock-=dt
		if ai_clock<=0. and g.running:
			ai_clock=.18
			_ai()
	else:local.recover=maxf(0.,local.recover-dt)
	_local_changes()
	focus=_select() if g.state=="play" and not g.swim and not g.riding and not down() else -1
	if not g.paused and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):press()
func draw(ui):
	preload("res://src/relay_ui.gd").draw(ui,self)
