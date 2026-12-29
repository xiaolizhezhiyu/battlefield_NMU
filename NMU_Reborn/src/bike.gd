extends Node3D
## Original commuter e-MTB. All geometry is in metres, +Y up, -Z forward.
## Each rigid assembly is baked to one indexed mesh, shared across all instances.
const SEAT = Vector3(0,.945,.215)
const CRANK = Vector3(0,.325,.095)
const GRIP = Vector3(.30,1.08,-.405)
const AXLE = Vector3(0,.366,-.586)
const REAR = Vector3(0,.366,.586)
const STEM = Vector3(0,.948,-.382)
const BAR = Vector3(0,1.026,-.48)
const RADIUS = .366
const TIRE = "272929"
const RUBBER = "161b20"
const TRIM = "40494c"
const CARBON = "29323a"
const ALLOY = "9ca5a7"
const CHROME = "e2e5db"
const LEATHER = "42332c"
const BRASS = "d69b50"
const STITCH = "d3d3c4"
const SHINE = "c1fbff"
const RED = "ff3926"
const AMBER = "ff9f27"
const PAINT = "@"
const GAUGE = Vector3(0,.051,.026)
const FACE_ANGLE = -.59
const VIEW_PIVOT = Vector3(0,-.299,-.568)
static var _assembly={}
static var _primitive={}
static var _shader:Shader
var _paint:ShaderMaterial
var _frame:MeshInstance3D
var _fork:MeshInstance3D
var _back:MeshInstance3D
var _front:MeshInstance3D
var _drive:MeshInstance3D
var _platforms=[]
var _cockpit:MeshInstance3D
var _view:Node3D
var _gauge:Label3D
var _odometer:Label3D
var _prior_distance=0.
var _speed=0.
var _readout_time=0.
var _vertices=PackedVector3Array()
var _normals=PackedVector3Array()
var _colors=PackedColorArray()
var _uvs=PackedVector2Array()
var _indices=PackedInt32Array()
var _offset=Vector3.ZERO
var _camera_pass=false

func setup(color:Color):
	if not _shader:
		_shader=Shader.new()
		_shader.code="""shader_type spatial;
uniform vec3 paint:source_color;
void fragment(){
	vec3 c=mix(COLOR.rgb,paint,step(.5,UV.y)*step(UV.y,1.5));
	ALBEDO=c;
	METALLIC=clamp(UV.x,0.,1.);
	ROUGHNESS=.79-METALLIC*.55;
	if(UV.y>1.5){
		EMISSION=c*UV.y;
		ROUGHNESS=.23;
	}
}"""
	if _paint:
		_paint.set_shader_parameter("paint",color)
		return
	_paint=ShaderMaterial.new()
	_paint.shader=_shader
	_paint.set_shader_parameter("paint",color)
	_frame=_piece(self,"Frame",Vector3.ZERO)
	_fork=_piece(_frame,"Fork",STEM)
	_back=_piece(_frame,"Wheel",REAR)
	_front=_piece(_fork,"Wheel",AXLE-STEM)
	_drive=_piece(_frame,"Drive",CRANK)
	for side in [-1,1]:
		_platforms.append(_piece(_drive,"Pedal",Vector3(.141*side,.167*side,0)))
	_piece(_fork,"Controls",BAR-STEM)
	var light=SpotLight3D.new()
	light.name="DaytimeLight"
	_fork.add_child(light)
	light.position=Vector3(0,.895,-.53)-STEM
	light.rotation.x=-.31
	light.spot_range=6.5
	light.spot_angle=32.
	light.light_color=Color("d6f2ff")
	light.light_energy=.63
	light.distance_fade_enabled=true
	light.distance_fade_begin=15.
	light.distance_fade_length=14.
	ride(0.,0.,0.)

func ride(distance:float,steering:float,lean:float):
	if not _frame:return
	var turning=clampf(steering,-.62,.62)
	var banking=clampf(lean,-.52,.52)
	_frame.rotation.z=banking
	_fork.basis=Basis(Vector3(0,.956,.294).normalized(),turning)
	_back.rotation.x=-distance/RADIUS
	_front.rotation.x=-distance/RADIUS
	_drive.rotation.x=-distance*1.51
	for i in 2:
		_platforms[i].rotation.x=distance*1.51-.075-.119*(2*i-1)*sin(distance*1.51)
	var dt=maxf(.001,get_process_delta_time())
	var sample=absf(distance-_prior_distance)/dt
	_prior_distance=distance
	if not is_instance_valid(_view) or not _view.visible:return
	_speed=lerpf(_speed,minf(sample,32.),1.-exp(-dt*7.))
	_cockpit.rotation=Vector3(.0035*sin(distance*5.),turning*.34,banking*.26)
	_readout_time-=dt
	if _readout_time<=0.:
		_readout_time=.11
		_gauge.text="%02d"%clampi(roundi(_speed*3.6),0,99)
		_odometer.text="%04d m"%int(fposmod(distance,10000.))

func make_view(camera:Camera3D)->Node3D:
	if not _paint:setup(Color("12a99c"))
	if is_instance_valid(_view):_view.free()
	_view=Node3D.new()
	_view.name="CyclingView"
	camera.add_child(_view)
	_camera_pass=true
	_cockpit=_piece(_view,"Cockpit",VIEW_PIVOT)
	_gauge=_type("00",Vector3(-.008,.009,.014),.026,Color("ecfffa"))
	_type("KM/H",Vector3(.021,.005,.014),.008,Color("7ef6dd"))
	_odometer=_type("0000 m",Vector3(0,-.013,.014),.010,Color("79f8d2"))
	_camera_pass=false
	_readout_time=0.
	_speed=0.
	return _view

func _type(value:String,p:Vector3,letter:float,tone:Color)->Label3D:
	var text=Label3D.new()
	text.text=value
	text.font_size=64
	text.outline_size=0
	text.pixel_size=letter/64.
	text.modulate=tone
	text.rotation.x=FACE_ANGLE
	text.position=GAUGE+Basis(Vector3.RIGHT,FACE_ANGLE)*p
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cockpit.add_child(text)
	return text

func _piece(parent:Node3D,key:String,p:Vector3)->MeshInstance3D:
	var node=MeshInstance3D.new()
	parent.add_child(node)
	node.name=key
	node.position=p
	if _camera_pass:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _assembly.has(key):
		_offset=Vector3.ZERO
		match key:
			"Frame":_chassis()
			"Wheel":_wheel()
			"Drive":_pedals()
			"Pedal":_platform()
			"Fork":
				_offset=-STEM
				_fork_parts()
			"Controls":_controls(false)
			"Cockpit":_controls(true)
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=_vertices
		arrays[Mesh.ARRAY_NORMAL]=_normals
		arrays[Mesh.ARRAY_COLOR]=_colors
		arrays[Mesh.ARRAY_TEX_UV]=_uvs
		arrays[Mesh.ARRAY_INDEX]=_indices
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		_assembly[key]=mesh
		_vertices=PackedVector3Array()
		_normals=PackedVector3Array()
		_colors=PackedColorArray()
		_uvs=PackedVector2Array()
		_indices=PackedInt32Array()
	node.mesh=_assembly[key]
	node.material_override=_paint
	return node

func _stamp(shape:String,tone:String,p:Vector3,size:Vector3,b:Basis,metal:float):
	if not _primitive.has(shape):
		var m:PrimitiveMesh
		match shape:
			"cube":
				m=BoxMesh.new()
			"sphere":
				m=SphereMesh.new()
				m.radial_segments=16
				m.radius=.5
				m.height=1.
				m.rings=8
			"cylinder","spoke":
				m=CylinderMesh.new()
				m.height=1.
				m.top_radius=.5
				m.bottom_radius=.5
				m.radial_segments=6 if shape=="spoke" else 16
				m.rings=0
			_:
				m=TorusMesh.new()
				m.rings=56 if shape=="tire" or shape=="rim" else 36
				m.ring_segments=12 if shape=="tire" else 6
				m.inner_radius=.414 if shape=="tire" else .48 if shape=="rim" else .448
				m.outer_radius=.5
		_primitive[shape]=m.surface_get_arrays(0)
	var a=_primitive[shape]
	var mat=b.scaled_local(size)
	var norm=mat.inverse().transposed()
	var base=_vertices.size()
	var c=Color.WHITE if tone==PAINT else Color(tone).srgb_to_linear()
	var tag=1. if tone==PAINT else (2.35 if tone in [SHINE,RED] else 0.)
	var uv=Vector2(metal,tag)
	for v in a[Mesh.ARRAY_VERTEX]:
		_vertices.append(p+_offset+mat*v)
		_colors.append(c)
		_uvs.append(uv)
	for n in a[Mesh.ARRAY_NORMAL]:_normals.append((norm*n).normalized())
	for index in a[Mesh.ARRAY_INDEX]:_indices.append(base+index)

func _box(c,p,s,rot:=Vector3.ZERO,metal:=.43):
	_stamp("cube",c,p,s,Basis.from_euler(rot),metal)
func _ball(c,p,s,rot:=Vector3.ZERO,metal:=.08):
	_stamp("sphere",c,p,s,Basis.from_euler(rot),metal)
func _tube(c,a:Vector3,b:Vector3,r:float,metal:=.63):
	var d=b-a
	if d.length_squared()<.0000001:return
	var basis=Basis(Quaternion(Vector3.UP,d.normalized()))
	_stamp("spoke" if r<.0035 else "cylinder",c,(a+b)*.5,Vector3(r*2.,d.length(),r*2.),basis,metal)
func _ring(c,p,r,thick:float,shape:="rim",metal:=.6):
	_stamp(shape,c,p,Vector3(r*2.,thick,r*2.),Basis(Vector3.BACK,PI/2),metal)
func _curve(c,p0,p1,p2,p3,r):
	var a=p0
	for j in range(1,13):
		var b=p0.bezier_interpolate(p1,p2,p3,j/12.)
		_tube(c,a,b,r,.23)
		a=b

func _wheel():
	_ring(TIRE,Vector3.ZERO,.36,.83,"tire",.058)
	_ring(TRIM,Vector3.ZERO,.305,.62,"band",.57)
	for side in [-1,1]:
		_ring(LEATHER,Vector3(side*.022,0,0),.32,.189,"band",.12)
		_ring(ALLOY,Vector3(side*.014,0,0),.294,.10)
		_ring(RUBBER,Vector3(side*.012,0,0),.284,.22)
		_ring(ALLOY,Vector3(side*.041,0,0),.037,.14,"band")
		for i in 14:
			var a=TAU*(i*2+(1 if side==1 else 0))/28.
			var h=a+(.34 if i%2==0 else -.34)
			var rim=Vector3(side*.004,.28*cos(a),.28*sin(a))
			_tube(ALLOY,Vector3(.041*side,.034*cos(h),.034*sin(h)),rim,.0013,.74)
			_tube(TRIM,rim*.947,rim,.003,.75)
	_tube(RUBBER,Vector3(-.036,0,0),Vector3(.036,0,0),.046,.57)
	_tube(ALLOY,Vector3(-.067,0,0),Vector3(.067,0,0),.017,.8)
	_ring(CHROME,Vector3(-.045,0,0),.093,.055,"band",.75)
	_ring(TRIM,Vector3(-.044,0,0),.085,.066,"band")
	for j in 6:
		var a=TAU*j/6.
		_tube(ALLOY,Vector3(-.045,0,0),Vector3(-.045,.085*cos(a),.085*sin(a)),.0057,.8)
	for i in 56:
		var a=TAU*i/56.
		var tilt=.23 if i%2 else -.23
		_box(TIRE,Vector3(0,.361*cos(a),.361*sin(a)),Vector3(.04,.009,.024),Vector3(a,0,0),.04)
		for s in [-1,1]:
			_box(TIRE,Vector3(.025*s,.351*cos(a),.351*sin(a)),Vector3(.011,.012,.018),Vector3(a,tilt,.4*s),.04)
	for j in [1,3]:
		var a=TAU*j/4.
		_box(AMBER,Vector3(0,.229*cos(a),.229*sin(a)),Vector3(.009,.06,.018),Vector3(a,0,0))


func _chassis():
	var head=Vector3(0,.791,-.431)
	var joint=Vector3(0,.787,.183)
	_tube(PAINT,head,STEM,.041)
	_tube(PAINT,CRANK,joint,.032)
	_tube(PAINT,joint,STEM-Vector3(0,.052,.016),.029)
	_tube(PAINT,CRANK,head,.049)
	var v=head-CRANK
	var lower=CRANK+v*.09
	var upper=CRANK+v*.82
	var alignment=Basis(Quaternion(Vector3.UP,v.normalized()))
	_stamp("cube",CARBON,(lower+upper)*.5,Vector3(.093,lower.distance_to(upper),.105),alignment,.39)
	_stamp("cube",PAINT,(lower+upper)*.5+alignment.z*.032,Vector3(.095,lower.distance_to(upper)*.96,.059),alignment,.46)
	for i in 5:
		_stamp("cube",CHROME,lower.lerp(upper,.55+i*.045),Vector3(.096,.009,.061),alignment,.53)
	_tube(TRIM,CRANK+v*.8,CRANK+v*.835,.056)
	_tube(ALLOY,CRANK+v*.835,CRANK+v*.847,.056)
	_tube(CARBON,joint,SEAT-Vector3(0,.021,0),.019)
	_tube(RUBBER,joint-Vector3(0,.014,.003),joint+Vector3(0,.013,.003),.037)
	_tube(ALLOY,joint+Vector3(.022,.003,0),joint+Vector3(.045,.003,0),.009)
	_ball(RUBBER,SEAT+Vector3(0,-.021,.026),Vector3(.167,.074,.195))
	_ball(RUBBER,SEAT+Vector3(0,-.018,-.065),Vector3(.086,.052,.194))
	_ball(LEATHER,SEAT+Vector3(0,-.009,.027),Vector3(.169,.052,.198))
	_ball(LEATHER,SEAT+Vector3(0,-.008,-.065),Vector3(.087,.041,.199))
	for s in [-1,1]:
		var axle=REAR+Vector3(s*.064,0,0)
		_tube(PAINT,CRANK+Vector3(s*.045,0,0),axle,.019)
		_tube(PAINT,axle,Vector3(s*.05,.68,.279),.014)
		_tube(PAINT,Vector3(s*.05,.68,.279),joint,.014)
		_tube(TRIM,axle,axle+Vector3(.011*s,0,0),.027)
		_tube(ALLOY,SEAT+Vector3(.019*s,-.066,-.015),SEAT+Vector3(.037*s,-.04,.067),.004)
	_box(CARBON,Vector3(0,.87,.249),Vector3(.056,.039,.068))
	_box(RED,Vector3(0,.871,.284),Vector3(.047,.024,.006))
	_tube(TRIM,CRANK-Vector3(.057,0,0),CRANK+Vector3(.057,0,0),.081)
	_tube(RUBBER,CRANK-Vector3(.061,0,0),CRANK+Vector3(.061,0,0),.062)
	_tube(ALLOY,CRANK-Vector3(.08,0,0),CRANK+Vector3(.08,0,0),.018)
	_ring(TRIM,CRANK+Vector3(.068,0,0),.103,.21,"band")
	for s in [-1,1]:
		_tube(ALLOY,CRANK+Vector3(.068,s*.097,0),REAR+Vector3(.068,s*.063,0),.005)
	for i in 4:
		_ring(ALLOY,REAR+Vector3(.048+i*.005,0,0),.091-i*.009,.10,"band")
	_tube(CARBON,REAR+Vector3(.061,-.01,0),REAR+Vector3(.066,-.102,.026),.015)
	_ring(TRIM,REAR+Vector3(.068,-.103,.026),.026,.21,"band")
	_curve(RUBBER,Vector3(.018,.83,-.40),Vector3(.079,.44,-.05),Vector3(.054,.30,.24),REAR+Vector3(.067,.003,0),.004)

func _fork_parts():
	_tube(TRIM,STEM,Vector3(0,1.016,-.361),.023)
	_tube(CARBON,Vector3(0,1.016,-.361),BAR,.025)
	_tube(TRIM,Vector3(-.083,.778,-.435),Vector3(.083,.778,-.435),.024)
	_tube(ALLOY,Vector3(0,.777,-.436),Vector3(0,.797,-.43),.032)
	for s in [-1,1]:
		var top=Vector3(.072*s,.781,-.435)
		var axle=AXLE+Vector3(.072*s,0,0)
		_tube(BRASS,top,axle,.018,.77)
		_tube(CARBON,axle,axle.lerp(top,.659),.026)
		_tube(TRIM,axle.lerp(top,.634),axle.lerp(top,.683),.029)
		_tube(PAINT,axle.lerp(top,.261),axle.lerp(top,.413),.027)
		_tube(ALLOY,axle.lerp(top,.284),axle.lerp(top,.31),.0275)
		_ball(CARBON,axle,Vector3(.052,.063,.062))
		_tube(ALLOY,axle,axle+Vector3(s*.032,0,0),.014)
		_tube(TRIM,top,top+Vector3(0,.018,.005),.017)
	_curve(TRIM,Vector3(-.073,.662,-.508),Vector3(-.069,.812,-.514),Vector3(.069,.812,-.514),Vector3(.073,.662,-.508),.012)
	_curve(RUBBER,BAR+Vector3(-.172,0,0),Vector3(-.095,.83,-.676),Vector3(-.092,.55,-.405),AXLE+Vector3(-.064,.046,.041),.004)
	_box(TRIM,Vector3(0,.9,-.459),Vector3(.04,.025,.103))
	_tube(CARBON,Vector3(0,.9,-.481),Vector3(0,.9,-.521),.032)
	_tube(ALLOY,Vector3(0,.9,-.519),Vector3(0,.9,-.526),.03)
	_tube(SHINE,Vector3(0,.9,-.524),Vector3(0,.9,-.529),.024)

func _pedals():
	for i in 5:
		var a=TAU*i/5.
		_tube(TRIM,Vector3(.068,0,0),Vector3(.068,.097*cos(a),.097*sin(a)),.009)
	for side in [-1,1]:
		var p=Vector3(.084*side,.167*side,0)
		_tube(CARBON,Vector3(.084*side,0,0),p,.018)
		_tube(ALLOY,p,p+Vector3(.099*side,0,0),.009)
		_tube(TRIM,p,p+Vector3(.099*side,0,0),.016)

func _platform():
	for k in [-1,1]:
		_box(CARBON,Vector3(0,0,.037*k),Vector3(.094,.019,.014))
		_box(AMBER,Vector3(0,0,.045*k),Vector3(.059,.011,.002))
		_box(TRIM,Vector3(.042*k,0,0),Vector3(.011,.016,.072))

func _controls(first_person:bool):
	_tube(TRIM,Vector3(-.104,0,0),Vector3(.104,0,0),.017)
	_tube(CARBON,Vector3(-.046,0,0),Vector3(.046,0,0),.024)
	if first_person:
		_tube(CARBON,Vector3(0,-.012,.004),Vector3(0,-.17,.139),.026)
		_tube(PAINT,Vector3(0,-.108,.097),Vector3(0,-.136,.118),.027)
	var display=Basis(Vector3.RIGHT,FACE_ANGLE)
	_stamp("cube",CARBON,GAUGE,Vector3(.093,.069,.022),display,.39)
	_stamp("cube","0a2023",GAUGE+display.z*.0117,Vector3(.081,.058,.002),display,.12)
	_stamp("cube",SHINE,GAUGE+display*Vector3(-.033,.022,.013),Vector3(.003,.003,.001),display,.12)
	for s in [-1,1]:
		var bend=Vector3(s*.159,.034,.027)
		var elbow=Vector3(s*.219,.054,.061)
		var grip=GRIP-BAR
		grip.x*=s
		var dir=(grip-elbow).normalized()
		var p=Vector3(s*.102,0,0)
		_tube(TRIM,p,bend,.016)
		_ball(TRIM,bend,Vector3.ONE*.032)
		_tube(TRIM,bend,elbow,.016)
		_tube(CARBON,elbow-dir*.007,grip+dir*.062,.015)
		_tube(RUBBER,grip-dir*.058,grip+dir*.058,.019,.1)
		for i in 14:
			var a=grip+dir*(-.055+i*.0082)
			_tube(TRIM,a,a+dir*.0017,.0195,.15)
		for k in [-1,1]:
			var a=grip+dir*.058*k
			_tube(PAINT,a,a+dir*.007*k,.0205)
		_tube(CARBON,elbow-dir*.018,elbow+dir*.012,.023)
		_box(TRIM,elbow+Vector3(0,-.006,-.023),Vector3(.029,.033,.047))
		_tube(ALLOY,elbow+Vector3(0,0,-.026),grip+Vector3(.028*s,-.016,-.06),.006)
		_ball(ALLOY,grip+Vector3(.028*s,-.016,-.06),Vector3.ONE*.016)
		_tube(ALLOY,elbow+Vector3(0,.009,-.03),elbow+Vector3(0,.015,-.03),.007)
		_curve(RUBBER,elbow+Vector3(0,-.01,-.03),Vector3(s*.134,-.015,-.107),Vector3(-s*.052,-.057,-.19),Vector3(-s*.026,-.18,.032),.0037)
		_tube(TRIM,Vector3(s*.027,0,0),GAUGE+Vector3(s*.027,0,0),.006)
		_tube(ALLOY,Vector3(s*.032,0,.018),Vector3(s*.032,0,.026),.005)
		if first_person:
			var wrist=grip+Vector3(s*.018,.005,.064)
			var forearm=grip+Vector3(s*.083,-.106,.233)
			_tube("334a48",wrist,forearm,.047,.02)
			for k in 5:
				_tube("425651",wrist.lerp(forearm,.36+k*.096),wrist.lerp(forearm,.379+k*.096),.048,.03)
			_tube("203332",wrist.lerp(forearm,.05),wrist.lerp(forearm,.22),.048,.05)
			_tube(PAINT,wrist.lerp(forearm,.21),wrist.lerp(forearm,.24),.0485,.11)
			_ball(RUBBER,grip+Vector3(0,.012,.023),Vector3(.107,.074,.105),Vector3(-.26,s*.14,0))
			_ball(TRIM,grip+Vector3(0,.037,.02),Vector3(.088,.035,.075),Vector3(.16,-s*.12,0))
			for k in 4:
				var q=grip+dir*(.021*k-.0315)+Vector3(0,.028,.025)
				_ball("354243",q,Vector3(.021,.043,.062),Vector3(.18,-s*.12,.14*s))
			_ball(RUBBER,grip+Vector3(-s*.043,-.009,.02),Vector3(.033,.04,.071),Vector3(.52,-s*.55,0))
			for i in 4:
				var knuckle=grip+dir*(i*.021-.032)+Vector3(0,.022,-.007)
				_ball(RUBBER,knuckle,Vector3(.024,.039,.053),Vector3(-.66,0,0))
				_ball("374242",knuckle+Vector3(0,.015,-.004),Vector3(.017,.013,.026),Vector3(-.54,0,0))
				_ball(RUBBER,knuckle+Vector3(0,-.027,-.018),Vector3(.021,.048,.026),Vector3(-.23,0,0))
			_box(PAINT,grip+Vector3(0,.051,.031),Vector3(.036,.005,.008),Vector3(.25,-.11*s,0))
