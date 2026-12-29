extends RefCounted
## Decorative street furniture only. World solids, navigation, team colours
## and the objective radius stay independent from all of these instances.
var w
var lake := false
var rng := RandomNumberGenerator.new()
var bloom := []
var textile := []
var foliage := []
var axis_x := 0.

func build(park, is_lake: bool) -> void:
	w = park
	lake = is_lake
	axis_x = 8. if lake else 0.
	rng.seed = 851013
	for s in [-1.,1.]:
		for z in [-1.,1.]:
			# The inside edge of these beds never reaches the cycle lane.
			if lake:
				for y in [24.1,33.6,54.9,63.5]:
					_bed(Vector2(axis_x+s*6.55,z*y),3.88,PI*.5)
				_rest(Vector2(axis_x+s*6.58,z*59.54), -s*PI*.5)
			# Fixed plates face the two starting approaches.
			if s==z:
				var name_a="环形广场" if lake else "天元桥"
				var name_b="北苑" if lake and z>0. else ("南书院" if lake else ("博学馆" if z>0. else "东岸书院"))
				_wayfinding(Vector2(axis_x+s*(6.71 if lake else 7.4),z*51.65),z,s,name_a,name_b)
			else:
				_sorting(Vector2(axis_x+s*(6.49 if lake else 7.16),z*51.6),-s*PI*.5)
			var edge=5.16 if lake else 5.6
			for station in ([20.,60.,80.] if lake else [19.5,58.5,78.]):
				_pennant(Vector2(axis_x+s*edge,z*station),s,0.)
			_crossing(Vector2(axis_x+s*(4.58 if lake else 5.12),z*50.15),z)
			# Along the secondary boulevard, leave gaps at every junction.
			for i in [23.,51.,67.,99.]:
				var p=Vector2(s*i,z*(48.64 if lake else 49.52))
				if w.height(p)<-.2 or w.blocked(p,3.0): continue
				if lake and p.x<0. and p.x>-43.: continue
				_bed(p,4.65,0.)
				if i==51.: _sorting(p+Vector2(s*3.11,0.),0. if z<0. else PI)
	if lake:
		_plaza()
		_canal_walk()
	else:
		_bridge()
	_finish()

func _box_at(p: Vector3,angle: float,key: String,offset: Vector3,span: Vector3) -> void:
	w.box(key,p+Basis(Vector3.UP,angle)*offset,span,angle)

func _pennant(p: Vector2,side: float,angle: float) -> void:
	var o: Vector3 = w.at(p)
	var d = Vector3(-side*.489,0,0).rotated(Vector3.UP,angle)
	w.box("edge",o+Vector3.UP*4.57+d,Vector3(1.08,.039,.055),angle)
	w.box("edge",o+Vector3.UP*4.56+d*2.025,Vector3(.073,.068,.073),angle)
	w.box("edge",o+Vector3.UP*.787,Vector3(.274,.065,.274))
	w.box("ochre",o+Vector3.UP*.626,Vector3(.251,.102,.251))
	textile.append(Transform3D(Basis(Vector3.UP,angle),o+Vector3.UP*3.703+d*1.135))

func _crossing(p: Vector2,side: float) -> void:
	var o: Vector3 = w.at(p)
	w.box("frame",o+Vector3.UP*1.48,Vector3(.066,3.06,.066))
	w.box("sill",o+Vector3.UP*.16,Vector3(.2,.39,.2))
	w.box("porcelain",o+Vector3.UP*2.715,Vector3(.819,.763,.082))
	w.box("blue",o+Vector3.UP*2.715,Vector3(.764,.71,.095))
	# Slender walking figure and crossing bars cut into both faces.
	var b=o+Vector3(0,2.715,side*.055)
	for k in range(-2,3):
		w.box("porcelain",b+Vector3(k*.114,-.238,0),Vector3(.075,.035,.018))
	w.box("porcelain",b+Vector3(-.05,.22,0),Vector3(.077,.082,.016))
	for data in [[.0,.071,.215,-.31],[.083,.074,.187,.96],[-.102,.039,.18,.81],[.075,-.09,.228,.72],[-.085,-.101,.211,-.89]]:
		var pose=Basis(Vector3.BACK,data[3]).scaled_local(Vector3(.041,data[2],.016))
		w.bins["porcelain"].append(Transform3D(pose,b+Vector3(data[0],data[1],.0)))
	w.box("frame",o+Vector3(0,3.124,0),Vector3(.922,.053,.216))
	w.box("ochre",o+Vector3.UP*1.07,Vector3(.072,.335,.072))

func _wayfinding(p: Vector2,front: float,side: float,title: String,sub: String) -> void:
	var o: Vector3 = w.at(p)
	var angle=(0. if front>0. else PI)-front*side*.224
	var frame=Basis(Vector3.UP,angle)
	for i in [-1.,1.]:
		_box_at(o,angle,"frame",Vector3(i*.776,1.23,0),Vector3(.113,2.72,.128))
		_box_at(o,angle,"sill",Vector3(i*.776,.168,0),Vector3(.241,.48,.269))
	_box_at(o,angle,"blue",Vector3(0,1.67,0),Vector3(1.63,1.57,.107))
	_box_at(o,angle,"ochre",Vector3(0,1.016,0),Vector3(1.63,.244,.124))
	_box_at(o,angle,"porcelain",Vector3(0,1.711,.061),Vector3(1.435,.019,.027))
	_box_at(o,angle,"edge",Vector3(0,2.492,0),Vector3(1.87,.088,.411))
	_box_at(o,angle,"lit",Vector3(0,2.426,.152),Vector3(1.59,.032,.035))
	w.label3("↑   "+title,o+frame*Vector3(0,2.039,.074),.239,angle,"f5f0dc")
	w.label3(("→   " if lake and front>0. else "←   ")+sub,o+frame*Vector3(0,1.432,.074),.202,angle,"f5f0dc")
	w.label3("MU LAN   /   03",o+frame*Vector3(0,1.016,.074),.104,angle,"f5f0dc")

func _sorting(p: Vector2,angle: float) -> void:
	var o: Vector3 = w.at(p)
	_box_at(o,angle,"frame",Vector3(0,.057,0),Vector3(1.22,.191,.522))
	for side in [-1.,1.]:
		var key="blue" if side<0. else "ochre"
		var x=side*.293
		_box_at(o,angle,key,Vector3(x,.51,0),Vector3(.552,.844,.482))
		_box_at(o,angle,"frame",Vector3(x,.774,.242),Vector3(.431,.167,.021))
		_box_at(o,angle,"porcelain",Vector3(x,.56,.245),Vector3(.273,.04,.021))
		for i in range(-2,3):
			_box_at(o,angle,"wood",Vector3(x+i*.091,.329,.25),Vector3(.069,.322,.024))
		_box_at(o,angle,"frame",Vector3(side*.536,.975,-.094),Vector3(.058,.204,.056))
	_box_at(o,angle,"frame",Vector3(0,1.078,0),Vector3(1.29,.065,.603))
	_box_at(o,angle,"edge",Vector3(0,1.119,0),Vector3(1.304,.036,.619))

func _rest(p: Vector2,angle: float) -> void:
	var o: Vector3 = w.at(p)
	for i in [-1.,1.]:
		_box_at(o,angle,"frame",Vector3(i*.879,.171,0),Vector3(.114,.58,.489))
		_box_at(o,angle,"frame",Vector3(i*.879,.702,-.237),Vector3(.072,.56,.074))
		_box_at(o,angle,"frame",Vector3(i*.879,.676,.012),Vector3(.054,.047,.51))
		_box_at(o,angle,"frame",Vector3(i*.879,.584,.212),Vector3(.054,.19,.063))
	for j in 4:
		_box_at(o,angle,"wood",Vector3(0,.49,j*.137-.199),Vector3(2.17,.079,.12))
	for j in 3:
		_box_at(o,angle,"wood",Vector3(0,.67+j*.146,-.2),Vector3(2.17,.118,.054))

func _bed(p: Vector2,length: float,angle: float) -> void:
	var o: Vector3 = w.at(p)
	var basis=Basis(Vector3.UP,angle)
	for x in [-.5,.5]:
		for z in [-.5,.5]:
			var corner=o+basis*Vector3(length*x,0,z*1.18)
			if absf(corner.y-w.height(Vector2(corner.x,corner.z)))>.274:return
	_box_at(o,angle,"sill",Vector3(0,.025,0),Vector3(length-.065,.622,1.11))
	_box_at(o,angle,"stone",Vector3(0,.343,0),Vector3(length,.109,1.18))
	_box_at(o,angle,"dark",Vector3(0,.403,0),Vector3(length-.186,.02,.968))
	var n=ceili(length/.63)
	for i in n:
		var offset=(i+.5)/n*length-length*.5
		var pos=o+basis*Vector3(offset,.359,rng.randf_range(-.1,.1))
		var stretch=rng.randf_range(.92,1.21)
		foliage.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.097,stretch*.621,1.097)),pos))
		for d in [-1.,1.]:
			var pt=pos+basis*Vector3(rng.randf_range(-.193,.193),.033,d*.36)
			bloom.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.64,1.29)),pt))

func _plaza() -> void:
	# The four entrances stay clear. Seat backs follow the existing perimeter wall.
	for quadrant in 4:
		for segment in [-2,-1,0,1,2]:
			var a=quadrant*PI*.5+PI*.25+segment*TAU/64.
			var dir=Vector2(cos(a),sin(a))
			var p=Vector2(8.,0.)+dir*16.55
			var angle=-a+PI*.5
			if w.height(p)<-.24:continue
			var o: Vector3 = w.at(p)
			if segment!=0:
				for k in [-1.,0.,1.]:
					_box_at(o,angle,"wood",Vector3(0,.407,.148*k),Vector3(1.589,.063,.126))
				_box_at(o,angle,"frame",Vector3(0,.177,-.281),Vector3(1.46,.268,.032))
			if segment%2==0:
				_bed(Vector2(8.,0.)+dir*17.628,2.95,angle)
		var heading=PI*.25+quadrant*PI*.5
		var v=Vector2(cos(heading),sin(heading))
		var anchor=Vector2(8.,0.)+v*16.55
		if w.height(anchor)>-.24:_pennant(anchor,1.,-heading+PI*.5)

func _canal_walk() -> void:
	for z in [0.,-42.,42.]:
		var x: float = w.axis(z)
		for s in [-1.,1.]:
			for j in range(-6,6):
				var p=Vector2(x+j*2.+1.,z+s*4.9)
				w.box("wood",w.at(p,.932),Vector3(1.62,.104,.17))
				for k in [-1.,1.]:
					w.box("edge",w.at(p,.562)+Vector3(k*.287,0,0),Vector3(.048,.413,.043))
				if j%3==0:
					w.box("lit",w.at(p,.866)+Vector3(0,0,-s*.066),Vector3(1.56,.027,.032))
			for e in [-1.,1.]:
				var p=Vector2(x+e*12.,z+s*4.9)
				_pennant(p,s,-PI*.5)
				w.box("edge",w.at(p,.412),Vector3(.486,.831,.485))
				w.box("frame",w.at(p,.948),Vector3(.52,.074,.519))

func _bridge() -> void:
	for x in [-82.,0.,82.]:
		for s in [-1.,1.]:
			for i in range(-9,9):
				var q=Vector2(x+s*6.34,i*2.+1.)
				w.box("wood",w.at(q,.887),Vector3(.144,.118,1.69))
				if x==0.:
					for k in [-1.,0.,1.]:
						w.box("edge",w.at(q,.525)+Vector3(0,0,k*.416),Vector3(.041,.415,.046))
					if i%3==0:
						w.box("lit",w.at(q,.81)+Vector3(-s*.073,0,0),Vector3(.023,.026,1.42))
			for f in [-1.,1.]:
				var p=Vector2(x+s*6.34,f*18.)
				var o: Vector3 = w.at(p)
				w.box("stone",o+Vector3.UP*.51,Vector3(.591,1.253,.563))
				w.box("frame",o+Vector3.UP*1.132,Vector3(.61,.072,.601))
				w.box("lit",o+Vector3.UP*1.215,Vector3(.428,.108,.428))
				w.box("edge",o+Vector3.UP*1.31,Vector3(.588,.094,.54))
				if x==0.:
					w.box("blue",o+Vector3(0,.687,f*.288),Vector3(.48,.619,.034))
					w.label3("天\n元\n桥",o+Vector3(0,.699,f*.311),.139,0. if f>0. else PI,"ead8a3")
					_sorting(Vector2(x+s*6.95,f*22.3),-s*PI*.5)

func _finish() -> void:
	var banner=PlaneMesh.new()
	banner.orientation=PlaneMesh.FACE_Z
	banner.size=Vector2(.729,1.677)
	banner.subdivide_width=4
	banner.subdivide_depth=9
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://art/street_pennant.gdshader")
	var group=w.batch(banner,mat,textile)
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Add shrub instances to the existing foliage cells, never a new tree pass.
	w._hedge_poses.append_array(foliage)
	if bloom.is_empty(): return
	var flowers=SurfaceTool.new()
	flowers.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var stem=Vector3(rng.randf_range(-.229,.229),0,rng.randf_range(-.108,.108))
		var top=stem+Vector3(rng.randf_range(-.055,.055),rng.randf_range(.212,.45),rng.randf_range(-.091,.091))
		var side=Vector3(.012,0,.008)
		flowers.set_normal(Vector3.UP)
		flowers.set_color(Color("386033"))
		for pt in [stem-side,stem+side,top]:flowers.add_vertex(pt)
		flowers.set_color(Color("f1a428") if i%3!=0 else Color("ffebba"))
		for j in 5:
			var dir=Vector3(cos(j*TAU/5.),.41,sin(j*TAU/5.))*.048
			var cross=dir.cross(Vector3.UP)*.651
			for pt in [top,top+dir-cross,top+dir+cross]:flowers.add_vertex(pt)
	var petal=w.simple("e8dac1",.0,.81)
	petal.vertex_color_use_as_albedo=true
	petal.cull_mode=BaseMaterial3D.CULL_DISABLED
	var bed=w.batch(flowers.commit(),petal,bloom)
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
