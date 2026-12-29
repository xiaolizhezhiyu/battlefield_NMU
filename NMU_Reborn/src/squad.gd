extends RefCounted
## A room seat identifies each human across map frames. Only the host chooses
## responders and advances their routes. Clients draw the slot from the snapshot.
const NAMES=["松林","溪流","云雀","石桥","远山","青松","星河","杉木","北辰","飞云","晨光","白鹭"]
const CONTACT=2.4
const SEARCH=27.
var tasks={}

func reset():
	tasks.clear()

func seat(g,id):
	return 1 if id==1 else g.link.seats.get(id,0)+1

func members(g):
	if g.tour:return []
	var list=[]
	var local_seat=seat(g,g.multiplayer.get_unique_id())
	var ids=g.visitors.keys()
	ids.sort_custom(func(a,b):return seat(g,a)<seat(g,b))
	for id in ids:
		var v=g.visitors[id]
		if v.team!=g.side or not v.body.visible:continue
		list.append({"id":v.id,"name":g.hud.callsign(id),"role":v.role,"p":v.p,"status":v.status,"helping":false})
	# Keep the responding teammate visible even when an AI outside the usual trio came to help.
	for responding in [true,false]:
		for u in g.units:
			if list.size()>=3:return list
			if u.team!=g.side or not u.body.visible:continue
			var helping=u.status.help_slot==local_seat and g.relay.down()
			if responding!=helping:continue
			list.append({"id":u.id,"name":NAMES[u.post],"role":u.post%3,"p":u.p,"status":u.status,"helping":helping})
	return list

func landing(g,member):
	if member.status.energy<=0 or g.terrain.blocked(member.p) or g.terrain.height(member.p)<-.85:return null
	for j in 8:
		var point=member.p+Vector2.DOWN.rotated(PI*(j*.25+g.side))*2.35
		if g.terrain.height(point)<-.72 or g.terrain.blocked(point,.78):continue
		if not _open(g,member.p,point):continue
		var clear=true
		for u in g.relay.targets.values():
			if u.body.visible and u.p.distance_squared_to(point)<1.44:
				clear=false
				break
		if clear:return point
	return null

func _clear(u):
	if not tasks.has(u.id):return
	tasks.erase(u.id)
	u.status.help_slot=0
	# The old objective path no longer starts at this position.
	u.path=PackedVector2Array()
	u.index=0
	u.target=-1
	u.delay=.15
	u.speed=0.

func _open(g,start,finish):
	var steps=maxi(1,ceili(start.distance_to(finish)/.33))
	for j in range(1,steps+1):
		var p=start.lerp(finish,float(j)/steps)
		if g.terrain.blocked(p,.43) or g.terrain.height(p)<-.92:return false
	return true

func _path(g,start,finish):
	if _open(g,start,finish):return PackedVector2Array([start,finish])
	var a=Vector2i((start/2.).round())
	var b=Vector2i((finish/2.).round())
	var grid=g.terrain.navigation
	if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):return PackedVector2Array()
	var route=g.terrain.route(start,finish)
	if route.is_empty() or route[-1].distance_to(finish)>CONTACT:return PackedVector2Array()
	route.insert(0,start)
	route.append(finish)
	for j in range(1,route.size()):
		if not _open(g,route[j-1],route[j]):return PackedVector2Array()
	return route

func dispatch(g):
	var waiting={}
	if g.state=="play" and g.relay.down() and not g.swim:
		waiting[1]={"p":g.pos,"status":g.relay.local,"team":g.side,"peer":1}
	for id in g.visitors:
		var v=g.visitors[id]
		if v.body.visible and v.status.energy==0 and g.terrain.height(v.p)>-1.79:
			waiting[seat(g,id)]={"p":v.p,"status":v.status,"team":v.team,"peer":id}
	var busy={}
	for idx in tasks.keys():
		var u=g.units[idx]
		var task=tasks[idx]
		var person=waiting.get(u.status.help_slot)
		if person==null or person.peer!=task.peer or not u.body.visible or u.status.energy<=0 or person.p.distance_to(task.p)>.9:
			_clear(u)
		else:busy[u.status.help_slot]=true
	for slot in waiting:
		if busy.has(slot):continue
		var person=waiting[slot]
		if person.status.lock>g.relay.WAIT-.32 or person.status.lock<.12:continue
		var best=INF
		var chosen=null
		var path=PackedVector2Array()
		for u in g.units:
			if u.team!=person.team or not u.body.visible or u.status.energy<=0 or tasks.has(u.id):continue
			if maxf(u.status.recover,u.status.rescue_cd)>=person.status.lock-.08:continue
			var dist=u.p.distance_to(person.p)
			if dist>SEARCH or dist>u.rate*person.status.lock+CONTACT:continue
			var route=_path(g,u.p,person.p)
			if route.is_empty():continue
			var length=0.
			for i in range(1,route.size()):length+=route[i].distance_to(route[i-1])
			var eta=maxf(maxf(0.,length-CONTACT)/u.rate,maxf(u.status.recover,u.status.rescue_cd))
			if eta>person.status.lock-.08:continue
			var cost=eta+.035*length-(.38 if u.post%3==1 else 0.)
			if cost>=best:continue
			chosen=u
			path=route
			best=cost
		if chosen:
			chosen.status.help_slot=slot
			chosen.face_time=0.
			tasks[chosen.id]={"path":path,"cursor":1,"p":person.p,"status":person.status,"peer":person.peer}

func advance(g,u,dt):
	if not tasks.has(u.id):return false
	var task=tasks[u.id]
	if u.status.energy==0 or task.status.energy>0 or (task.peer!=1 and not g.visitors.has(task.peer)):
		_clear(u)
		return false
	var delta=task.p-u.p
	var can_help=delta.length()<=CONTACT and g.relay._visible(u.p,task.p)
	u.speed=0.
	if not can_help and task.cursor<task.path.size():
		var dest=task.path[task.cursor]
		delta=dest-u.p
		u.speed=u.rate*(.52 if u.status.lock>0. else 1.)
		u.p=u.p.move_toward(dest,u.speed*dt)
		if u.p.is_equal_approx(dest):task.cursor+=1
		u.phase+=dt*u.speed*1.67
		u.body.position=g.terrain.at(u.p)
	if delta.length_squared()>.0001:
		u.body.rotation.y=lerp_angle(u.body.rotation.y,atan2(-delta.x,-delta.y),minf(1.,dt*12.))
	g._animate(u,dt)
	if can_help and task.status.lock<=g.relay.WAIT-1.65 and maxf(u.status.recover,u.status.rescue_cd)<=0.:
		g.relay._release(task.status)
		g.relay._event(u.status,g.relay.PERSON+task.peer,1)
		g.relay._show_cast(u.status,u.body.position+Vector3.UP*1.28,u.team)
		u.status.rescue_cd=11.
		u.status.recover=1.8
		u.face=u.body.rotation.y
		u.face_time=.62
		_clear(u)
	return true
