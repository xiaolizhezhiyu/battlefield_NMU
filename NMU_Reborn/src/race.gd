extends RefCounted
## A local 3v3 road race. All coordinates and route widths are in world metres.
const Athlete=preload("res://src/athlete.gd")
const LIMIT=60.
const LEGS=10
const PATHS=[
	[19,-46.02,44.73,-46.02,68.88,-36.01,68.88,-10.42,44.52,-.33,22.14,8.94,22.14,35.30,22.14,66.97,22.14,89.18,.21,111.11],
	[-185.65,67.50,-211.01,77.54,-199.23,107.29,-199.72,138.73,-216.26,154.76,-207.87,175.93,-208.32,204.67,-233.71,214.72,-255.06,235.41,-279.29,245.01],
	[92.99,47.08,119.59,31.63,143.56,28.41,169.75,35.36,200.43,31.24,229.06,27.40,242.40,9.93,256.83,-8.97,275.05,-19.55,301.20,-23.06],
	[40.42,318.14,35.52,347.04,23.01,366.97,35.48,384.51,57.52,379.47,62.68,348.98,66.49,326.50,85.35,313.10,90.25,284.18,94.75,257.57],
	[15.41,180.91,26.45,152.61,17.66,132.56,-1.57,114.13,19.38,92.29,39.70,83.37,49.94,106.71,76.54,117.09,102.19,127.09,102.76,154.33],
	[17.45,114.86,40.25,114.74,66.43,114.61,90.80,104.36,100.65,127.82,91.92,149.22,103.86,177.62,128.39,177.49,158.95,177.33,182.83,177.21]
]
const LANES=[0.,-1.65,1.65,-.85,.85,2.45]
const PACE=[0.,8.75,7.65,9.20,8.40,7.48]
const TAGS=["你","蓝队 11","蓝队 12","橙队 51","橙队 52","橙队 53"]
var game
var enabled=false
var underway=false
var track
var path=[]
var gates=[]
var racers=[]
var scores=[0,0]
var order=[]
var clock=0.
var pulse=0.
var gained=0
var length=0.
var paints=[]
var previous=Vector2.ZERO

func reset():
	underway=false
	if is_instance_valid(track):track.free()
	track=null
	gates.clear()
	racers.clear()
	path.clear()
	paints.clear()
	order.clear()
	clock=0.
	pulse=0.
	length=0.
	scores=[0,0]

func _color(hex:String,shine:=.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=.58
	if shine>0.:
		m.emission_enabled=true
		m.emission=Color(hex)
		m.emission_energy_multiplier=shine
	paints.append(m)

func _bar(parent,p,size,idx,angle:=0.):
	var piece=MeshInstance3D.new()
	piece.mesh=BoxMesh.new()
	piece.mesh.size=size
	piece.material_override=paints[idx]
	piece.position=p
	piece.rotation.z=angle
	parent.add_child(piece)
	return piece

func _heading(n):
	return path[n-1].direction_to(path[n])

func _gate(n):
	var node=Node3D.new()
	track.add_child(node)
	node.position=game.terrain.at(path[n])
	var d=_heading(n)
	node.rotation.y=atan2(-d.x,-d.y)
	var band=Node3D.new()
	node.add_child(band)
	for s in [-1.,1.]:
		_bar(node,Vector3(3.22*s,.16,0),Vector3(.67,.32,.75),0)
		_bar(node,Vector3(3.22*s,1.92,0),Vector3(.285,3.64,.32),0)
		_bar(band,Vector3(3.22*s,1.96,.004),Vector3(.33,3.03,.34),1)
		for j in 3:
			_bar(node,Vector3(3.22*s,.95+j*.35,.19),Vector3(.29,.135,.031),2,-s*.37)
	_bar(node,Vector3(0,3.69,0),Vector3(6.74,.59,.33),0)
	_bar(band,Vector3(0,3.35,0),Vector3(6.71,.092,.32),1)
	for s in [-1,1]:
		for k in 3:
			_bar(node,Vector3((2.86-.31*k)*s,3.69,.173),Vector3(.19,.38,.045),2,s*.36)
	_bar(band,Vector3(0,.047,0),Vector3(6.2,.039,.25),1)
	var bib=Label3D.new()
	bib.position=Vector3(0,3.69,.185)
	bib.text="FINISH   /   10" if n==LEGS else "GATE   /   %02d"%n
	bib.font_size=78
	bib.outline_size=0
	bib.pixel_size=.0059
	node.add_child(bib)
	gates.append([node,band])
	var leg=path[n].distance_to(path[n-1])
	for j in range(1,floori(leg/5.)):
		var p=path[n-1]+d*j*5.
		var arrow=Node3D.new()
		node.add_child(arrow)
		arrow.global_position=game.terrain.at(p,.073)
		for s in [-1,1]:
			var line=_bar(arrow,Vector3(.235*s,0,0),Vector3(.62,.025,.135),1)
			line.rotation.y=-s*.6

func _tint():
	var n=racers[0].stage
	for i in LEGS:
		var current=i==n
		gates[i][0].visible=i>=n and i<=n+1
		for b in gates[i][1].get_children():
			b.material_override=paints[1 if current else 3]
		for child in gates[i][0].get_children():
			if child.get_class()=="Node3D" and child!=gates[i][1]:child.visible=current

func _lane(i,n):
	return path[n]-_heading(maxi(1,n)).orthogonal()*LANES[i]

func start():
	reset()
	underway=true
	track=Node3D.new()
	track.name="RoadRace"
	game.world_root.add_child(track)
	path.append(game.pos)
	previous=game.pos
	var data=PATHS[game.selected]
	_color("152d40")
	_color("ffb642",.75)
	_color("eefbfa",.31)
	_color("4cbfc9",.23)
	for n in LEGS:
		path.append(Vector2(data[2*n],data[2*n+1]))
		length+=path[n].distance_to(path[n+1])
		_gate(n+1)
		order.append(0)
	var dir=_heading(1)
	game.yaw=atan2(-dir.x,-dir.y)
	game.pitch=-.055
	for i in 6:
		var p=_lane(i,0)
		var body=null
		if i>0:
			body=Athlete.new()
			track.add_child(body)
			body.setup(0 if i<3 else 1,i if i<3 else i-2)
			body.position=game.terrain.at(p)
			body.rotation.y=game.yaw
		racers.append({"id":i,"p":p,"body":body,"phase":i*1.31,"stage":0,"total":0,"time":0.,"team":int(i>=3)})
	_tint()

func _pass(r):
	var n=r.stage
	var reward=6-order[n]
	order[n]+=1
	r.total+=reward
	scores[r.team]+=reward
	r.stage+=1
	if r.stage==LEGS:r.time=clock
	if r.id==0:
		game.audio.cue("claim")
		pulse=1.35
		gained=reward
		_tint()

func _ai(r,dt):
	var n=r.stage+1
	if n>LEGS:
		var t=clock-r.time
		if t>.89:return
		var d=_heading(LEGS)
		var finish=_lane(r.id,LEGS)
		var out=finish+d*(2.32+.42*r.id)
		var p=finish.lerp(out,1.-pow(1.-minf(t/.85,1.),2.))
		if not game.terrain.blocked(p) and game.terrain.height(p)>-.05:
			r.p=p
			r.body.position=game.terrain.at(p)
		var speed=PACE[r.id]*maxf(0.,1.-t/.75)
		r.phase+=dt*speed*1.63
		r.body.pose(r.phase,speed,false)
		return
	var dst=_lane(r.id,n)
	var direction=r.p.direction_to(dst)
	var speed=PACE[r.id]*(1.+.065*sin(clock*1.8+r.id))
	var next=r.p.move_toward(dst,dt*speed)
	r.p=next
	r.body.position=game.terrain.at(next)
	r.body.rotation.y=lerp_angle(r.body.rotation.y,atan2(-direction.x,-direction.y),1.-exp(-dt*12.))
	r.phase+=speed*dt*1.63
	r.body.pose(r.phase,speed,false)
	if next.distance_to(dst)<.01:
		_pass(r)
		if n==LEGS:r.body.rotation.y=atan2(-_heading(n).x,-_heading(n).y)

func tick(dt):
	if not underway:return
	clock=minf(LIMIT,clock+dt)
	pulse=maxf(0.,pulse-dt)
	var me=racers[0]
	me.p=game.pos
	if me.stage<LEGS:
		var n=me.stage+1
		var goal=path[n]
		var d=_heading(n)
		var delta=game.pos-goal
		var nearest=Geometry2D.get_closest_point_to_segment(goal,previous,game.pos)
		if (absf(delta.dot(d))<.46 and absf(delta.cross(d))<=3.15) or nearest.distance_to(goal)<.46:
			_pass(me)
	previous=game.pos
	for i in range(1,6):_ai(racers[i],dt)
	if clock>=LIMIT or order.back()>=6:
		underway=false
		game.points=scores.duplicate()
		game._finish()

func _marker(ui,goal,n):
	var world=game.terrain.at(goal,4.72)
	var v=ui.project(world)
	var w=ui.W
	var h=ui.H
	if game.camera.is_position_behind(world) or v.x<52 or v.x>w-52 or v.y<111 or v.y>h-112:
		var delta=(goal-game.pos).normalized().rotated(game.yaw)
		if delta.length_squared()<.01:delta=Vector2.UP
		var p=Vector2(w*.5,h*.48)+delta*Vector2(w*.414,h*.295)
		ui.draw_colored_polygon(PackedVector2Array([p+delta*19.,p+delta.rotated(2.51)*14.,p+delta.rotated(-2.51)*14.]),ui.GOLD)
		v=p+Vector2.DOWN*65.
	else:ui.mark(v,str(n),ui.GOLD,true,true)
	ui.label("%d m"%ceili(goal.distance_to(game.pos)),v.x,v.y-25,19,ui.WHITE,ui.num,true,true)

func _mini(ui,me):
	var c=Vector2(ui.W-131,ui.H-147)
	ui.draw_circle(c,94,Color(.01,.03,.046,.72))
	ui.draw_arc(c,94,0,TAU,64,Color(ui.WHITE,.45),1.5,true)
	var radius=2.2
	var prev=Vector2.ZERO
	for i in path.size():
		var v=(path[i]-game.pos).rotated(game.yaw)*radius
		if i>0:
			var points=Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([prev,v]),_disc)
			for line in points:
				ui.draw_line(c+line[0],c+line[-1],ui.GOLD if i==me.stage+1 else ui.DULL,2.,true)
		if v.length()<90.:ui.draw_circle(c+v,5. if i==me.stage+1 else 3.,ui.GOLD if i==me.stage+1 else ui.DULL)
		prev=v
	for r in racers:
		var v=(r.p-game.pos).rotated(game.yaw)*radius
		if r.id>0 and v.length()<90.:ui.draw_circle(c+v,3.4,ui.C if r.team==0 else ui.ORANGE)
	ui.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-9),c+Vector2(-6,6),c+Vector2(6,6)]),ui.WHITE)

var _disc=PackedVector2Array()
func _init():
	for i in 48:_disc.append(Vector2.RIGHT.rotated(i*TAU/48.)*92.)

func draw(ui):
	var w=ui.W
	var h=ui.H
	var c=w*.5
	var me=racers[0]
	ui.gradient(0,0,w,165,Color(.013,.02,.031,.82),Color(0,0,0,0))
	ui.gradient(0,h-128,w,128,Color(0,0,0,0),Color(.012,.02,.03,.77))
	ui.label("江宁  /  团队竞速",45,58,24,ui.WHITE,ui.bold)
	ui.label("%s     ·     %d m"%[game.terrain.spots[game.selected].name,roundi(length)],46,91,17,ui.GOLD,ui.bold)
	ui.label("蓝队    %03d"%scores[0],c-156,58,23,ui.C,ui.bold,true,true)
	ui.label("%02d s"%ceili(LIMIT-clock),c,60,33,ui.WHITE if clock<50 else ui.ORANGE,ui.num,true,true)
	ui.label("%03d    橙队"%scores[1],c+156,58,23,ui.ORANGE,ui.bold,true,true)
	for i in LEGS:ui.rect(c-199+40*i,81,36,4,ui.C if i<me.stage else (ui.GOLD if i==me.stage else Color(1,1,1,.32)))
	ui.label("已穿过   %02d  /  10"%me.stage,w-151,55,21,ui.WHITE,ui.bold,true,true)
	ui.label("个人得分    %d"%me.total,w-151,87,17,ui.C,ui.bold,true,true)
	if me.stage<LEGS:_marker(ui,path[me.stage+1],me.stage+1)
	else:ui.label("你已完赛     /     %.2f 秒     ·     等待其他选手"%me.time,c,h*.32,24,ui.WHITE,ui.bold,true,true)
	if pulse>0.:
		var age=1.35-pulse
		var fade=clampf(pulse*3.,0.,1.)
		ui.label("本门第 %d 名     +%d 分"%[7-gained,gained],c,h*.59-9.*age,26,Color(ui.GOLD,fade),ui.bold,true,true)
		for i in 38:
			var s=1. if i%2 else -1.
			var a=i*9.21
			var color=[ui.C,ui.GOLD,ui.WHITE,ui.ORANGE][i%4]
			var x=c+s*w*(.43-age*(.23+.13*cos(a)))
			var y=h*(.62+.21*sin(a*2.)-age*(.94+.19*cos(a*1.4))+.87*age*age)
			var streak=Vector2.RIGHT.rotated(a+age*6.)*(5.+3.*sin(a))
			ui.draw_line(Vector2(x,y)-streak,Vector2(x,y)+streak,Color(color,fade*.82),3.4,true)
	_mini(ui,me)
	ui.label("WASD  移动      Shift  奔跑      V  视角      Esc  暂停",44,h-43,17,ui.WHITE,ui.font,false,true)
	if clock<6.:ui.label("依次穿过金色门，每门按到达顺序得 6 至 1 分",c,h-105,20,ui.WHITE,ui.bold,true,true)

func results(ui):
	var c=ui.W*.5
	var y=ui.H*.5
	ui.rect(0,0,ui.W,ui.H,Color(.009,.023,.038,.84))
	ui.label("江 宁   /   团 队 竞 速     ·     "+game.terrain.spots[game.selected].name,c,y-286,21,ui.GOLD,ui.bold,true)
	var outcome="平局" if scores[0]==scores[1] else ("蓝队胜利" if scores[0]>scores[1] else "橙队胜利")
	ui.label("%s     %d  :  %d"%[outcome,scores[0],scores[1]],c,y-213,46,ui.WHITE,ui.bold,true)
	for j in 4:
		ui.label(["选手","通过","完赛用时","积分"][j],c+[-235,-53,92,235][j],y-149,17,ui.DULL,ui.bold,true)
	var ranked=racers.duplicate()
	ranked.sort_custom(func(a,b):return a.total>b.total)
	for j in ranked.size():
		var r=ranked[j]
		var top=y-112+j*49
		if r.id==0:ui.rect(c-310,top-25,620,38,Color(ui.C,.14))
		ui.label(TAGS[r.id],c-235,top,19,ui.C if r.team==0 else ui.ORANGE,ui.bold,true)
		ui.label("%d / 10"%r.stage,c-53,top,19,ui.WHITE,ui.num,true)
		ui.label("%.2f s"%r.time if r.time>0. else "未完赛",c+92,top,18,ui.WHITE,ui.bold,true)
		ui.label(str(r.total),c+235,top,22,ui.GOLD,ui.num,true)
	ui.button("reset","返回部署   ↵",c-145,y+207,290,58,false,true)
