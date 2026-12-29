extends "res://src/park.gd"
# Original competition landscape. The course follows a curving river through two districts.
const ZONES=[Vector2(-82,42),Vector2(-86,-66),Vector2(8,0),Vector2(74,-39),Vector2(84,44)]
const TITLES=["西岸花园","田径场","环形广场","北苑","南书院"]
func _land_material():return preload("res://art/lakeside.gdshader")
func _water_material():return preload("res://art/canal.gdshader")
func axis(z:float)->float:return -19.+6.5*sin(z*.059)+3.5*sin(z*.122)
func _build_halls():
	var Hall=preload("res://src/hall.gd")
	halls=[Hall.new(self,Vector2(66,-5),Vector2(21,10),"library",5),Hall.new(self,Vector2(72,83),Vector2(18,7),"cafe",3)]
func natural_height(p:Vector2)->float:
	var x=p.x
	var z=p.y
	var half_width=7.+3.*smoothstep(37.,85.,abs(z))+1.35*sin(.148*z)
	var river=smoothstep(half_width-3.,half_width+3.8,abs(x-axis(z)))
	var bridge=minf(abs(z),abs(abs(z)-42.))
	var land=maxf(river,1.-smoothstep(5.6,9.2,bridge))
	var terrain=(.35*sin(.118*x)*cos(.075*z)+.18*sin(.117*z+.06*x))*smoothstep(15.,35.,p.length())
	if x< -47. and z< -33. and x> -126. and z> -103.:terrain=0.
	var rise=smoothstep(161.,258.,p.length())
	terrain+=rise*(13.+7.*cos(.036*x+.06*z)+4.*sin(.09*x))
	return lerpf(-3.35,terrain,land)
func _architecture():
	preload("res://src/lakeside_blocks.gd").build(self)
	var sculpture=preload("res://art/ribbon.glb")
	for i in 3:
		var n=sculpture.instantiate()
		add_child(n)
		n.position=at(Vector2(23,-18),.42)
		n.rotation.y=PI*i/3.
	box("stone",at(Vector2(23,-18)),Vector3(7.8,1.46,6.))
	solid.append(Rect2(19,-21,8,6))
func _avenues():
	for z in [0.,-42.,42.]:
		var x=axis(z)
		for side in [-1,1]:
			for j in range(-6,7):
				var p=Vector2(x+j*2.,z+side*4.9)
				box("stone",at(p,.39),Vector3(.36,.96,.38))
				box("edge",at(p,.91),Vector3(.48,.17,.49))
				if j<6:
					box("frame",at(p+Vector2(1,0),.73),Vector3(2.,.098,.11))
					box("frame",at(p+Vector2(1,0),.39),Vector3(2.,.065,.085))
				if j==-6 or j==6:lamp(p)
	for side in [-1,1]:
		for j in range(-10,11):
			var p=Vector2(side*5.16+8.,j*10.)
			if abs(p.y)<18 or abs(abs(p.y)-42.)<9:continue
			if j%2==0:lamp(p)
		for col in [-42.,8.,33.]:
			for j in range(-99,99):
				var crossing=abs(abs(j+.5)-42.)
				if crossing<3.77 or (col==8. and abs(j+.5)<17.7):continue
				var x=col+side*3.61
				if height(Vector2(x,j))<-.54 or blocked(Vector2(x,j),.2):continue
				_kerb(Vector2(x,j),Vector2(x,j+1),crossing)
		for z in [-42.,42.]:
			for j in range(-130,130):
				var crossing=min(abs(j+.5-8.),abs(j+.5-33.),abs(j+.5+42.),abs(abs(j+.5)-132.))
				var y=z+side*3.61
				if crossing<3.77 or height(Vector2(j,y))<-.54: continue
				_kerb(Vector2(j,y),Vector2(j+1,y),crossing)
		for j in range(-8,9):
			var p=Vector2(j*15.,side*47.)
			if p.x< -4 and p.x> -45:continue
			if abs(p.x-8.)<6 or abs(p.x-33.)<6:continue
			lamp(p)
			var b=p+Vector2(3.3,side*1.04)
			if min(abs(b.x-8.),abs(b.x-33.),abs(b.x+42.))<6. or blocked(b,1.5):continue
			for k in 4:
				box("wood",at(b,.47)+Vector3(0,0,k*.137-.2),Vector3(2.15,.09,.117))
			for k in 2:
				box("wood",at(b,.72+k*.158)+Vector3(0,0,side*.214),Vector3(2.15,.135,.068))
			for s in [-1.,1.]:
				box("frame",at(b,.17)+Vector3(s*.85,0,0),Vector3(.122,.64,.41))
				box("frame",at(b,.702)+Vector3(s*.85,0,side*.23),Vector3(.066,.491,.088))
	for i in 64:
		var a=i*TAU/64.
		var v=Vector2(cos(a),sin(a))
		if min(abs(v.x),abs(v.y))<.34:continue
		var p=Vector2(8.,0)+v*16.55
		if height(p)<-.24:continue
		box("edge",at(p,.16),Vector3(1.69,.44,.55),-a+PI*.5)
		if i%4==0:lamp(p)
func _streetscape():
	preload("res://src/streetscape.gd").new().build(self,true)
func _furniture():
	_place_flags(ZONES)
func _vegetation():
	var bark=simple("99877a")
	bark.albedo_texture=preload("res://assets/bark_Color.jpg")
	bark.normal_enabled=true
	bark.normal_texture=preload("res://assets/bark_NormalGL.jpg")
	var sets=[[],[],[],_hedge_poses.duplicate(),[]]
	for i in 2950:
		var p=Vector2(rng.randf_range(-252,252),rng.randf_range(-192,192))
		var x=p.x
		var z=p.y
		if minf(abs(abs(z)-42.),abs(abs(z)-102.))<6.6:continue
		if abs(x-8)<6.55 or abs(abs(x)-132.)<6.5 or abs(x+42)<6. or abs(x-33)<6.:continue
		if p.distance_to(Vector2(8,0))<20. or abs(abs(z)-28.)<2.4:continue
		if x< -50 and x> -123 and z< -34 and z> -98:continue
		if height(p)<-.41 or (abs(z)<4. and x>-46. and x<43.) or near_hall(p):continue
		var ok=true
		for site in ZONES:
			if p.distance_to(site)<11.:ok=false
		for b in solid:
			if b.grow(2.25).has_point(p):ok=false;break
		if not ok:continue
		var kind=rng.randi_range(0,4)
		var h=rng.randf_range(.9,1.9) if kind==3 else rng.randf_range(5.7,12.4)
		sets[kind].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*h),at(p,-.11)))
	for s in [-1,1]:
		for j in range(-10,11):
			var p=Vector2(8.+s*7.85,j*9.6)
			if abs(p.y)<19. or abs(abs(p.y)-42.)<7.:continue
			sets[1 if s<0 else 0].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(7.5,10.2)),at(p,-.1)))
		for j in range(-102,103,2):
			var p=Vector2(axis(j)+s*(10.2+sin(j*.15)),j)
			if height(p)<-.55 or abs(j)<9 or abs(abs(j)-42.)<7:continue
			sets[3].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.,2.25)),at(p,-.1)))
	_tree_batches(sets,bark)
