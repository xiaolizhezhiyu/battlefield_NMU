extends Node3D
## A civilian track athlete. Part-local geometry stays shared across repeated runners.
const INK="142838"
const TEAM="$team"
const ROLE="$role"
const LIGHT="$light"
const PALE="e7eeeb"
const SKIN="cc8968"
const SHADE="975642"
const HAIR="251e22"
const NAVY="1c2b3c"
const EDGE="36465a"
const SOLE="304056"
const MINT="b5e8d7"
const METAL="617687"
static var _cache = {}
static var _shader: Shader
static var _materials = {}
static var _ball: SphereMesh
static var _block: BoxMesh
static var _ring: TorusMesh
var _verts = PackedVector3Array()
var _norms = PackedVector3Array()
var _index = PackedInt32Array()
var _pigment = PackedColorArray()
var _finish = PackedVector2Array()
var _key = ""
var _mat: ShaderMaterial
var _root: Node3D
var _head: Node3D
var _chest: Node3D
var _thigh = []
var _shin = []
var _arm = []
var _elbow = []
var _feet = []
var _team := 0

func _material(team:int, role:int) -> ShaderMaterial:
	var id = team*3+posmod(role,3)
	if _materials.has(id):return _materials[id]
	if not _shader:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
uniform vec3 team_dye:source_color;

uniform vec3 role_dye:source_color;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec3 base=COLOR.rgb;
	if (UV.y>.5) base=team_dye;
	if (UV.y>1.5) base=role_dye;
	if (UV.y>2.5) base=mix(vec3(1.),team_dye,.32);
	float hi=1.-smoothstep(.001,.004,length(fwidth(local)));
	float weave=sin(1471.*local.x+local.z*1213.)*cos(local.y*1460.+local.z*421.);
	float fold=sin(43.*local.y+sin(11.*local.x)+local.z*16.)*cos(local.z*26.-local.x*16.);
	ALBEDO=base*(1.+(.047*fold+.067*hi*weave)*(1.-UV.x));
	ROUGHNESS=clamp(.91-UV.x*.8,.2,.92);
	METALLIC=smoothstep(.48,.93,UV.x)*.63;
}
"""
		_ball = SphereMesh.new()
		_ball.radial_segments=12
		_ball.rings=6
		_ball.radius=.5
		_ball.height=1.
		_block=BoxMesh.new()
		_ring=TorusMesh.new()
		_ring.inner_radius=.44
		_ring.outer_radius=.5
		_ring.rings=18
		_ring.ring_segments=6
	var m = ShaderMaterial.new()
	m.shader=_shader

	m.set_shader_parameter("team_dye",Color("0799ae") if team==0 else Color("ed563e"))
	m.set_shader_parameter("role_dye",Color(["ffc851","a7e5ec","efdc6b"][posmod(role,3)]))
	_materials[id]=m
	return m

func _part(parent:Node3D, key:String, p:=Vector3.ZERO) -> MeshInstance3D:
	var part=MeshInstance3D.new()
	part.name=key
	parent.add_child(part)
	part.position=p
	part.material_override=_mat
	if not _cache.has(key):
		_key=key
		_build(key)
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=_verts
		data[Mesh.ARRAY_NORMAL]=_norms
		data[Mesh.ARRAY_COLOR]=_pigment
		data[Mesh.ARRAY_TEX_UV]=_finish
		data[Mesh.ARRAY_INDEX]=_index
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		_cache[key]=mesh
		_verts=PackedVector3Array()
		_norms=PackedVector3Array()
		_pigment=PackedColorArray()
		_finish=PackedVector2Array()
		_index=PackedInt32Array()
	part.mesh=_cache[key]
	return part

func _stamp(mesh:Mesh,col:String,p:Vector3,size:Vector3,rot:Vector3,finish:float):
	var basis=Basis.from_euler(rot).scaled_local(size)
	var normal_basis=basis.inverse().transposed()
	var data=mesh.surface_get_arrays(0)
	var start=_verts.size()
	var color=Color.WHITE if col.begins_with("$") else Color(col).srgb_to_linear()
	var uv=Vector2(finish,[INK,TEAM,ROLE,LIGHT].find(col))

	for v in data[Mesh.ARRAY_VERTEX]:
		_verts.append(p+basis*v)
		_pigment.append(color)
		_finish.append(uv)
	for n in data[Mesh.ARRAY_NORMAL]:_norms.append((normal_basis*n).normalized())
	for i in data[Mesh.ARRAY_INDEX]:_index.append(start+i)
func _box(col,p,size,rot:=Vector3.ZERO,finish:=.22):
	_stamp(_block,col,p,size,rot,finish)
func _oval(col,p,size,rot:=Vector3.ZERO,finish:=.14):
	_stamp(_ball,col,p,size,rot,finish)
func _band(col,p,size,rot:=Vector3.ZERO,finish:=.62):
	_stamp(_ring,col,p,size,rot,finish)

# Elliptical cross sections, bottom up. The last two numbers shift the centre in X/Z.
func _form(col,rows,finish:=.15,rot:=Vector3.ZERO,origin:=Vector3.ZERO,power:=.78,sides:=14):
	var b=Basis.from_euler(rot)
	var start=_verts.size()
	var color=Color.WHITE if col.begins_with("$") else Color(col).srgb_to_linear()
	var uv=Vector2(finish,[INK,TEAM,ROLE,LIGHT].find(col))

	for i in rows.size():
		var q=rows[i]
		var a=rows[maxi(0,i-1)]
		var d=rows[mini(rows.size()-1,i+1)]
		for j in sides:
			var u=TAU*j/sides
			var x=sign(cos(u))*pow(abs(cos(u)),power)
			var z=sign(sin(u))*pow(abs(sin(u)),power)
			var pt=Vector3(x*q[1]+q[3],q[0],z*q[2]+q[4])
			var along=Vector3(x*(d[1]-a[1])+d[3]-a[3],d[0]-a[0],z*(d[2]-a[2])+d[4]-a[4])
			var tangent=Vector3(-sign(z)*pow(abs(z),2./power-1.)*q[1],0,sign(x)*pow(abs(x),2./power-1.)*q[2])
			_verts.append(origin+b*pt)
			_norms.append((b*along.cross(tangent)).normalized())
			_pigment.append(color)
			_finish.append(uv)
			if i==0:continue
			var k=start+(i-1)*sides+j
			var l=start+(i-1)*sides+(j+1)%sides
			_index.append_array(PackedInt32Array([k,l,k+sides,k+sides,l,l+sides]))
	for n in range(1,sides-1):
		var top=start+(rows.size()-1)*sides
		_index.append_array(PackedInt32Array([start,start+n+1,start+n,top,top+n,top+n+1]))

# Seven strokes make bib numbers readable without fonts, textures or extra draws.
func _number(digit:int,x:float,y:float,z:float,side:int):
	var mask=[63,6,91,79,102,109,125,7,127,111][digit]
	for i in 7:
		if (mask&(1<<i))==0:continue
		var off=Vector2(0.,0.)
		match i:
			0:off.y=.044
			1:off=Vector2(.024,.022)
			2:off=Vector2(.024,-.022)
			3:off.y=-.044
			4:off=Vector2(-.024,-.022)
			5:off=Vector2(-.024,.022)
		var width=Vector3(.047,.010,.002) if i in [0,3,6] else Vector3(.010,.043,.002)
		_box(INK,Vector3(x+off.x*side,y+off.y,z+.002*side),width)

func _build(key:String):
	var side=1. if key.ends_with("R") else -1.
	if key=="Pelvis":
		_form(NAVY,[[-.107,.133,.08,0,.008],[-.076,.171,.099,0,.018],[-.026,.175,.108,0,.018],[.025,.151,.095,0,.008],[.055,.132,.078,0,.003]],.1)
	elif key=="Jersey":
		_form(TEAM,[[.019,.163,.106,0,.01],[.048,.173,.108,0,.01],[.081,.16,.101,-.002,.008],[.12,.167,.093,0,.01],[.143,.158,.093,.002,.009],[.218,.165,.102,0,.007],[.298,.187,.114,0,.002],[.351,.198,.117,0,-.005],[.413,.194,.101,0,.006],[.445,.185,.093,0,.01],[.474,.121,.078,0,.009],[.485,.084,.074,0,.005]],.095,Vector3.ZERO,Vector3.ZERO,.81,20)
		_form(INK,[[.011,.179,.118,0,.01],[.043,.178,.115,0,.01]])
		_form(LIGHT,[[.043,.178,.115,0,.01],[.051,.177,.114,0,.01]])
		_form(NAVY,[[.46,.103,.081,0,.005],[.484,.087,.075,0,.004],[.494,.083,.074,0,.003]])
		_form(SKIN,[[.485,.066,.062,0,.002],[.531,.061,.055,0,0],[.591,.06,.067,0,0]],.19)
		for s in [-1,1]:
			_oval(INK,Vector3(s*.17,.34,.015),Vector3(.057,.183,.088),Vector3(-.09,0,s*-.18))
			for j in 2:
				_oval(PALE,Vector3(s*.141,.45,.023-j*.036),Vector3(.158,.026,.019),Vector3.ZERO+Vector3(0,0,-s*.23))
			_oval(LIGHT,Vector3(s*.134,.151,-.065),Vector3(.021,.183,.017),Vector3(.12,-.009,s*-.13))
			_oval(INK,Vector3(s*.138,.147,.076),Vector3(.024,.198,.018),Vector3(.037,.012,s*-.19))
		_box(PALE,Vector3(.09,.391,-.105),Vector3(.041,.013,.006),Vector3(0.,-.22,.0))
		_box(PALE,Vector3(.099,.381,-.103),Vector3(.027,.008,.004),Vector3(0.,-.22,.0))
		_band(ROLE,Vector3(-.092,.39,-.101),Vector3(.046,.06,.046),Vector3(PI/2.,.28,0),.31)
	elif key.begins_with("Bib"):
		var id=int(key.trim_prefix("Bib"))
		for s in [-1,1]:
			var z=.117 if s==1 else -.126
			var y=.311 if s==1 else .287
			_box(PALE,Vector3(0,y,z),Vector3(.178,.15,.005))
			_box(INK,Vector3(0,y+.061,z+.003*s),Vector3(.177,.024,.002))
			_box(ROLE,Vector3(0,y-.065,z+.003*s),Vector3(.177,.014,.002))
			for j in 3:
				_box(PALE,Vector3((j-1)*.017,y+.061,z+.004*s),Vector3(.009,.011,.002),Vector3(0,0,-.28*s))
			for j in [-1,1]:
				_box(METAL,Vector3(j*.077,y+.059,z+.004*s),Vector3(.007,.007,.003),Vector3.ZERO,.72)
			_number(id/10,-.037*s,y-.004,z+.002*s,s)
			_number(id%10,.037*s,y-.004,z+.002*s,s)
	elif key=="Head":
		_form(SKIN,[[-.026,.036,.044,0,-.047],[-.013,.054,.066,0,-.037],[.026,.071,.082,0,-.019],[.068,.079,.092,0,-.008],[.11,.08,.093,0,-.002],[.147,.075,.084,0,.004],[.182,.055,.066,0,.008],[.196,.03,.041,0,.008]],.21,Vector3.ZERO,Vector3.ZERO,.81,22)
		_oval(SKIN,Vector3(0,.053,-.102),Vector3(.029,.043,.032),Vector3(-.19,0,0))
		_oval("8b4639",Vector3(0,.019,-.102),Vector3(.042,.006,.007))
		_oval("bd7259",Vector3(0,.014,-.101),Vector3(.032,.006,.007))
		for s in [-1,1]:
			_oval(SKIN,Vector3(.079*s,.063,.004),Vector3(.03,.056,.034))
			_oval(SHADE,Vector3(.084*s,.067,-.009),Vector3(.015,.035,.016))
			_oval(HAIR,Vector3(s*.032,.092,-.092),Vector3(.047,.009,.012),Vector3(0,-s*.25,s*.08))
			_oval("ead9bc",Vector3(s*.033,.078,-.093),Vector3(.032,.012,.009),Vector3(0,-s*.25,0))
			_oval("2d201f",Vector3(s*.032,.078,-.098),Vector3(.014,.012,.007),Vector3(0,-s*.25,0))
			_oval(HAIR,Vector3(.073*s,.11,.019),Vector3(.026,.081,.116),Vector3(-.35,0,0))
		_form(HAIR,[[.035,.057,.038,0,.062],[.062,.078,.047,0,.05],[.11,.084,.068,0,.036],[.137,.09,.099,0,.004],[.17,.084,.1,0,-.002],[.202,.064,.082,-.007,-.013],[.215,.035,.048,-.01,-.015]],.12,Vector3.ZERO,Vector3.ZERO,.92,22)
		for i in 8:
			_oval("31272a" if i%3==0 else HAIR,Vector3(-.058+i*.016,.17+.009*sin(i),-.072),Vector3(.033,.071,.066),Vector3(-.55,-.49,-.59))
		_form(TEAM,[[.115,.089,.108,0,.002],[.139,.094,.108,0,.002]],.065,Vector3.ZERO,Vector3.ZERO,.87,20)
		_box(PALE,Vector3(0,.126,-.107),Vector3(.026,.005,.005))
	elif key.begins_with("Thigh"):
		_form(NAVY,[[-.429,.052,.052,0,-.002],[-.396,.057,.056,0,-.006],[-.327,.064,.068,0,-.002],[-.224,.074,.078,0,.003],[-.123,.086,.087,0,.013],[-.038,.087,.089,0,.019],[.029,.065,.068,0,.015]],.07)
		_form(EDGE,[[-.238,.081,.09,0,.009],[-.176,.083,.09,0,.014],[-.079,.094,.098,0,.017],[.004,.082,.086,0,.012]],.08)
		_form(TEAM,[[-.239,.083,.091,0,.009],[-.216,.084,.093,0,.01]])
		_oval(PALE,Vector3(side*.085,-.129,.006),Vector3(.012,.183,.015),Vector3(0,0,-side*.023))
		_oval(NAVY,Vector3(0,-.411,-.002),Vector3(.103,.113,.117))
	elif key.begins_with("Calf"):
		_form(NAVY,[[-.371,.033,.041,0,.004],[-.316,.036,.042,0,.006],[-.253,.044,.052,0,.018],[-.162,.056,.068,0,.021],[-.112,.059,.069,0,.023],[-.067,.055,.06,0,.011],[.01,.048,.049,0,-.005]],.095)
		_form(PALE,[[-.427,.039,.043,0,0],[-.362,.04,.043,0,.006],[-.284,.046,.054,0,.013]])
		_form(TEAM,[[-.315,.045,.052,0,.01],[-.301,.046,.054,0,.012]])
		_form(INK,[[-.297,.047,.055,0,.013],[-.29,.047,.056,0,.013]])
	elif key.begins_with("Shoe"):
		_form(SOLE,[[-.094,.049,.12,0,-.063],[-.083,.057,.138,0,-.063],[-.076,.058,.139,0,-.063]],.15)
		_form(PALE,[[-.082,.057,.14,0,-.063],[-.056,.059,.141,0,-.061],[-.045,.053,.132,0,-.059]],.23)
		_form(TEAM,[[-.056,.056,.137,0,-.064],[-.033,.054,.137,0,-.067],[-.013,.05,.101,0,-.034],[.016,.047,.078,0,-.004],[.029,.041,.051,0,.004]],.16)
		_oval(INK,Vector3(0,-.003,.053),Vector3(.092,.079,.035))
		for i in 4:
			_oval(PALE,Vector3(0,-.012+i*.008,-.124+i*.016),Vector3(.079,.007,.01),Vector3(.12,0,i%2*.134))
		_oval(PALE,Vector3(side*.052,-.033,-.054),Vector3(.014,.018,.114),Vector3(-.33,0,0))
	elif key.begins_with("Sleeve"):
		_form(TEAM,[[-.305,.047,.047,0,.006],[-.278,.051,.05,0,.003],[-.258,.047,.049,0,0],[-.215,.055,.059,0,0],[-.137,.064,.061,0,0],[-.076,.066,.069,0,.003],[.003,.07,.073,0,.007],[.043,.055,.056,0,.008],[.056,.034,.042,-.009*side,.006]],.086)
		_form(INK,[[-.173,.063,.064,0,.001],[-.142,.066,.067,0,.003]])
		_form(PALE,[[-.15,.067,.068,0,.003],[-.142,.067,.068,0,.003]])
		_oval(ROLE,Vector3(side*.064,-.089,.003),Vector3(.008,.065,.05))
	elif key.begins_with("Forearm"):
		_form(TEAM,[[-.235,.032,.036,0,.001],[-.198,.037,.04,0,.001],[-.16,.041,.041,0,.003],[-.111,.051,.054,0,.006],[-.057,.056,.056,0,.011],[-.003,.051,.055,0,.009],[.024,.044,.04,0,0]],.11)
		_form(INK,[[-.246,.038,.039,0,.001],[-.206,.039,.043,0,.001]])
		_form(PALE,[[-.218,.04,.044,0,.001],[-.211,.04,.044,0,.001]])
		if side<0:
			_oval(METAL,Vector3(-.038,-.229,0),Vector3(.015,.049,.049),Vector3.ZERO,.74)
			_oval("0f2232",Vector3(-.046,-.229,0),Vector3(.006,.041,.041),Vector3.ZERO,.51)
		_oval(SKIN,Vector3(0,-.286,0),Vector3(.069,.113,.086),Vector3(-.09,0,-.03*side))
		for i in 4:
			_oval(SKIN,Vector3(-.009*side,-.33+.006*abs(i-1),-.031+.02*i),Vector3(.057,.062,.028),Vector3(0,0,-side*.26))
		_oval(SKIN,Vector3(-.024*side,-.298,-.033),Vector3(.029,.078,.039),Vector3(.25,0,-.24*side))

func setup(team:int,role:int):
	_team=team
	_mat=_material(team,role)
	_root=_part(self,"Pelvis",Vector3(0,.94,0))
	_chest=_part(_root,"Jersey")
	_part(_chest,"Bib"+str(10+team*40+posmod(role,20)))
	_head=_part(_chest,"Head",Vector3(0,.538,-.008))
	for i in 2:
		var side="L" if i==0 else "R"
		var s=2*i-1
		_thigh.append(_part(_root,"Thigh"+side,Vector3(.09*s,-.008,0)))
		_shin.append(_part(_thigh[i],"Calf"+side,Vector3(0,-.42,0)))
		_feet.append(_part(_shin[i],"Shoe"+side,Vector3(0,-.418,0)))
		_arm.append(_part(_chest,"Sleeve"+side,Vector3(s*.207,.412,0)))
		_elbow.append(_part(_arm[i],"Forearm"+side,Vector3(0,-.283,0)))
	pose(0.,0.,false)

func pose(phase:float,speed:float,swimming:bool):
	if not _root:return
	if swimming:
		water_pose(self,phase,speed)
		return
	var run=clampf(speed/5.5,0.,1.)
	var wave=sin(phase)
	var bounce=cos(phase*2.)
	_root.position.y=.94-run*(.025+.02*bounce)
	_root.rotation=Vector3(0,.108*wave*run,0)
	_chest.rotation=Vector3(-.045-.175*run,-.26*wave*run,.038*wave*run)
	_head.rotation=Vector3(.035+.158*run,.154*wave*run,0)
	for i in 2:
		var side=i*2-1
		var t=phase+PI*i
		var step=sin(t)
		var swing=cos(t)
		var knee=clampf(-swing,0,1)
		_thigh[i].rotation=Vector3(.06+run*(.703*step+.23+.24*knee),0,.035*side)
		_shin[i].rotation.x=-.12-run*(.195+knee*1.04+.083*step)
		_feet[i].rotation.x=.06+run*(-.45*step+.27*knee+.136)
		_arm[i].rotation=Vector3(-.09+run*(-.56*step-.25),-.08*side,.15*side)
		_elbow[i].rotation=Vector3(.31+run*(.99-.135*step),side*.22,0)


# The body node is on the water plane. The swimmer sculls in place, blending
# into a head-up breaststroke. Both rigs have the same joints but different
# shoulder widths and neck heights, so anchor the stroke at the actual joints.
static func water_pose(body,phase:float,speed:float,submerged:=0.):
	var pace=lerpf(smoothstep(.12,3.48,speed),1.,submerged)
	var cycle=fposmod(phase,TAU)
	var lift=.5-.5*cos(cycle)
	var pull=lift*lift
	var bob=lerpf(.017*sin(phase*2.-.3),.076*pull,pace)
	var pitch=lerpf(-.17+.028*cos(phase*2.),-1.18+.205*pull,pace)
	pitch=lerpf(pitch,-1.45+.092*pull,submerged)
	var hip_pitch=lerpf(-.11,-1.34+.115*pull,pace)
	hip_pitch=lerpf(hip_pitch,-1.51+.06*pull,submerged)
	var roll=sin(phase)*lerpf(.046,.027,pace)
	var trunk=Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	body._root.rotation=Vector3(hip_pitch,0,0)
	body._chest.basis=body._root.basis.transposed()*trunk
	var neck:Vector3=trunk*body._head.position
	# A chin just above the surface keeps the mouth clear during the glide.
	body._root.position.y=.063+bob-neck.y
	var gaze=Basis.from_euler(Vector3(lerpf(lerpf(-.042,-.22+.115*pull,pace),-.66+.12*pull,submerged),.055*sin(phase),roll*.31))
	body._head.basis=trunk.transposed()*gaze
	# Glide, outsweep, insweep, recovery. Ease the wrists through the turn.
	var spread=.5-.5*cos(minf(cycle,4.25)*TAU/4.25)
	var recover=smoothstep(3.1,5.42,cycle)
	var reach=1.-smoothstep(1.23,3.55,cycle)+recover
	var cup=smoothstep(2.02,3.62,cycle)*(1.-smoothstep(3.62,5.46,cycle))
	var fold=smoothstep(2.45,4.17,cycle)*(1.-smoothstep(4.17,5.83,cycle))
	var kick=smoothstep(3.72,4.68,cycle)*(1.-smoothstep(4.68,5.99,cycle))
	for i in 2:
		var side=2*i-1
		var t=phase+PI*i
		var upper:Node3D=body._arm[i]
		var lower:Node3D=body._elbow[i]
		var shoulder:Vector3=trunk*upper.position+body._root.position
		var tread=Vector3(side*(.435+.146*sin(phase)), -.118+.038*sin(2.*phase+.4),shoulder.z-.291+.112*cos(phase))
		var stroke=Vector3(side*(.095+.51*spread),-.105-.114*cup,shoulder.z-.126-.434*reach)
		var target=tread.lerp(stroke,pace)
		var elbow_hint=Vector3(side*.87,-.38,.76)
		_water_arm(upper,lower,trunk,target-shoulder,elbow_hint)
		# Alternating circles while treading, then a delayed symmetric whip kick.
		var knee=lerpf(.54+.31*sin(t),.14+.47*fold,pace)
		var open=lerpf(.27+.145*cos(t),.045+.315*fold,pace)
		var bend=lerpf(-.83-.29*sin(t-.9),-.105-1.52*fold,pace)
		body._thigh[i].rotation=Vector3(knee,side*lerpf(.25*cos(t),.29*kick,pace),side*open)
		body._shin[i].rotation.x=bend
		body._feet[i].rotation.x=lerpf(-.35-.19*cos(t),-.94+.77*kick,pace)

static func _water_arm(upper:Node3D,lower:Node3D,trunk:Basis,offset:Vector3,hint:Vector3):
	var a=lower.position.length()
	var b=.302
	var d=clampf(offset.length(),.08,a+b-.0015)
	var axis=offset.normalized()
	var along=(a*a-b*b+d*d)/(2.*d)
	var joint=axis*along+hint.slide(axis).normalized()*sqrt(maxf(0.,a*a-along*along))
	var arm=Basis(Quaternion(Vector3.DOWN,joint.normalized()))
	var forearm=Basis(Quaternion(Vector3.DOWN,(axis*d-joint).normalized()))
	upper.basis=trunk.transposed()*arm
	lower.basis=arm.transposed()*forearm
