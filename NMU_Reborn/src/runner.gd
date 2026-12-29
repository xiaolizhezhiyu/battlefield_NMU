extends Node3D

# Each rigid part is a single indexed surface shared by all the runners.
# UV.x controls the finish. UV.y marks team and role pigment.
const INK = "172128"
const RUBBER = "24292a"
const LINER = "353d3e"
const TEXTILE = "696c4c"
const FOLD = "57583f"
const SHELL = "777459"
const CERAMIC = "ded9c6"
const TRIM = "c78c4f"
const STEEL = "738187"
const TEAM = "$team"
const ROLE = "$role"
const LIGHT = "$light"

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
	var id = team*10+role
	if _materials.has(id):return _materials[id]
	if not _shader:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
uniform vec3 team_dye:source_color;
uniform vec3 fabric_dye:source_color;
float hash_cell(vec3 c){
 c=fract(c*vec3(.1451,.1067,.0957));
 c+=dot(c,c.zxy+19.76);
 return fract((c.y+c.z)*c.x);
}
float mottling(vec3 c){
 vec3 p=floor(c),f=smoothstep(vec3(0.),vec3(1.),fract(c));
 vec3 d=vec3(1.,0.,0.);
 return mix(mix(mix(hash_cell(p),hash_cell(p+d),f.x),mix(hash_cell(p+d.yxz),hash_cell(p+d+d.yxz),f.x),f.y),
 mix(mix(hash_cell(p+d.yzx),hash_cell(p+d.yzx+d),f.x),mix(hash_cell(p+d.yzx+d.yxz),hash_cell(p+1.),f.x),f.y),f.z);
}
uniform vec3 role_dye:source_color;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec3 base=COLOR.rgb;
	if(UV.y < -1.5){
		vec3 q=floor(local*230.)/230.;
		float f=mottling(q*vec3(12.,21.,12.))*.72+mottling(q*48.)*.28;
		vec3 tint=mix(fabric_dye*.36,fabric_dye,smoothstep(.383,.402,f));
		tint=mix(tint,vec3(.116,.087,.047),smoothstep(.55,.569,f));
		tint=mix(tint,vec3(.305,.268,.169),smoothstep(.641,.652,f));
		base=mix(base,tint,.87);
		if(UV.y < -2.5) base*=.66;
	}
	if(UV.y>0.5) base=team_dye;
	if(UV.y>1.5) base=role_dye;
	if(UV.y>2.5) base=mix(team_dye,vec3(1.),.48);
	float patch=sin(dot(local,vec3(47.,31.,18.))+sin(local.y*38.))*cos(dot(local,vec3(7.,58.,62.)));
	float eddy=sin(dot(local,vec3(-22.,18.,39.))+patch*1.7);
	float weave=sin(local.y*1080.+local.x*459.)*sin(local.z*750.+local.x*970.);
	float limit=1.-smoothstep(.001,.005,length(fwidth(local)));
	float weather=(1.-smoothstep(.35,.8,UV.x))*(.073*patch+.09*eddy);
	float cloth=1.-step(-1.5,UV.y);
	float fold=sin(local.y*118.+local.x*19.+local.z*35.+eddy*2.3);
	float crease=smoothstep(.51,.91,fold)*smoothstep(-.59,.7,patch);
	float ripstop=max(pow(abs(sin(local.y*218.+local.z*22.)),16.),pow(abs(sin((local.x+local.z)*223.)),16.));
	float cotton=cloth*(.13*crease+.067*ripstop*limit+.038*weave*limit);
	ALBEDO=base*(1.+weather+weave*limit*.2*(1.-UV.x)-cotton);
	ROUGHNESS=clamp(.9-UV.x*.8+weave*.047*limit,.11,.97);
	METALLIC=smoothstep(.35,.91,UV.x)*.86;
	if(UV.y>2.5) EMISSION=base*(1.47+.36*sin(TIME*3.2+local.z*45.));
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
		_ring.rings=40
		_ring.ring_segments=8
	var m = ShaderMaterial.new()
	m.shader=_shader
	m.set_shader_parameter("fabric_dye",Color("6c7756") if team==0 else Color("998460"))
	m.set_shader_parameter("team_dye",Color("18b6c7") if team==0 else Color("ee5b2e"))
	m.set_shader_parameter("role_dye",Color(["efb247","edf0df","748caa"][role%3]))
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
		_tailoring(key)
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
	if _key!="Prism" and (col==TEXTILE or col==FOLD):
		uv.y=-2. if col==TEXTILE else -3.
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
	if _key!="Prism" and (col==TEXTILE or col==FOLD):
		uv.y=-2. if col==TEXTILE else -3.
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

func _build(key:String):
	var s=1 if key.ends_with("R") else -1
	if key=="Torso":
		_form(TEXTILE,[[.0,.151,.09,0,0],[.046,.189,.127,0,.01],[.13,.17,.11,0,0],[.30,.208,.13,0,-.012],[.405,.237,.135,0,0],[.49,.215,.111,0,.01],[.535,.112,.09,0,0]])
		_form(INK,[[.482,.099,.096,0,0],[.525,.114,.103,0,0],[.57,.09,.083,0,.012]])
		_form(FOLD,[[.457,.122,.116,0,0],[.51,.143,.12,0,-.005],[.536,.13,.122,0,-.009]])
		_form(LINER,[[.145,.171,.12,0,0],[.175,.192,.139,0,0],[.338,.211,.148,0,-.004],[.43,.187,.145,0,.002],[.469,.128,.131,0,0]],.23)
		_form(FOLD,[[.296,.203,.151,0,0],[.337,.209,.153,0,0],[.356,.204,.15,0,0]],.29)
		_box(INK,Vector3(0,.344,-.155),Vector3(.123,.067,.011))
		for j in 3:_box(ROLE,Vector3((j-1)*.028,.343,-.163),Vector3(.014,.037,.004),Vector3(0,0,-.28))
		_form(TEXTILE,[[.068,.077,.064,0,.176],[.084,.143,.108,0,.17],[.128,.171,.119,0,.176],[.325,.176,.123,0,.163],[.406,.157,.113,0,.151],[.446,.119,.077,0,.151]],.14,Vector3.ZERO,Vector3.ZERO,.52,16)
		_form(FOLD,[[.322,.18,.116,0,.175],[.35,.183,.125,0,.172],[.41,.16,.119,0,.158],[.437,.141,.108,0,.148]],.11,Vector3.ZERO,Vector3.ZERO,.52,16)
		_box(FOLD,Vector3(0,.188,.278),Vector3(.251,.15,.061))
		_box(LINER,Vector3(0,.235,.309),Vector3(.254,.052,.019))
		for j in 5:
			_box(FOLD,Vector3(0,.25+j*.022,-.153),Vector3(.26,.012,.013))
		for side in [-1,1]:
			_box(SHELL,Vector3(side*.055,.173,.316),Vector3(.024,.121,.009))
			_box(LINER,Vector3(side*.055,.218,.324),Vector3(.034,.037,.013))
			_box(FOLD,Vector3(side*.182,.24,.171),Vector3(.054,.211,.14))
			_box(SHELL,Vector3(side*.186,.317,.171),Vector3(.057,.072,.143))
			_box(RUBBER,Vector3(side*.155,.243,.259),Vector3(.033,.269,.046),Vector3(-.09,0,0))
		_form(FOLD,[[.09,.112,.059,0,.192],[.115,.159,.085,0,.182],[.33,.168,.095,0,.179],[.445,.145,.085,0,.17],[.465,.108,.063,0,.159]],.14)
		_box(TEAM,Vector3(0,.301,.297),Vector3(.181,.059,.013))
		_box(INK,Vector3(0,.301,.303),Vector3(.117,.043,.012))
		for j in 3:_box(TEAM,Vector3((j-1)*.031,.301,.311),Vector3(.017,.013,.006))
		for j in 3:_box(RUBBER,Vector3(0,.14+j*.035,.271),Vector3(.224,.013,.012))
		for side in [-1,1]:
			_box(RUBBER,Vector3(side*.138,.326,.254),Vector3(.029,.24,.043))
			_box(SHELL,Vector3(side*.138,.366,.276),Vector3(.038,.042,.015),Vector3.ZERO,.6)
			_box(INK,Vector3(side*.146,.401,-.108),Vector3(.057,.18,.062),Vector3(-.25,0,side*-.16))
			_box(SHELL,Vector3(side*.146,.411,-.14),Vector3(.064,.036,.016),Vector3.ZERO,.65)
			_box(TEXTILE,Vector3(side*.105,.199,-.143),Vector3(.132,.12,.062))
			_box(FOLD,Vector3(side*.105,.238,-.179),Vector3(.139,.049,.023))
			_box(SHELL,Vector3(side*.105,.225,-.192),Vector3(.025,.033,.009))
	elif key.begins_with("Insignia"):
		match key:
			"Insignia0":
				for side in [-1,1]:
					for j in 2:
						_box(ROLE,Vector3(side*.038,.339-j*.035,.293),Vector3(.085,.016,.012),Vector3(0,0,side*-.34))
					_box(INK,Vector3(side*.174,.259,.188),Vector3(.047,.208,.102),Vector3(-.1,0,0))
					_box(ROLE,Vector3(side*.199,.309,.18),Vector3(.008,.065,.067),Vector3(-.1,0,0))
			"Insignia1":
				_box(FOLD,Vector3(0,.344,.28),Vector3(.237,.191,.075))
				_box(FOLD,Vector3(0,.344,.322),Vector3(.199,.155,.014))
				_box(ROLE,Vector3(0,.344,.333),Vector3(.121,.041,.012))
				_box(ROLE,Vector3(0,.344,.333),Vector3(.041,.121,.012))
				for side in [-1,1]:
					_oval(TEXTILE,Vector3(.175*side,.293,.181),Vector3(.109,.31,.123))
					_band(INK,Vector3(.175*side,.339,.181),Vector3(.125,.17,.134))
					_band(INK,Vector3(.175*side,.235,.181),Vector3(.125,.17,.134))
			"Insignia2":
				for side in [-1,1]:
					_box(INK,Vector3(.127*side,.427,.215),Vector3(.062,.14,.077))
					_box(STEEL,Vector3(.127*side,.547,.213),Vector3(.014,.164,.014),Vector3(0,0,side*-.095),.66)
					_box(INK,Vector3(.135*side,.629,.213),Vector3(.018,.022,.018))
				for j in 3:
					_box(ROLE,Vector3(0,.232-j*.031,.283),Vector3(.121-.021*j,.015,.009))
	elif key=="Pelvis":
		_oval(FOLD,Vector3(0,-.024,0),Vector3(.383,.266,.262))
		_form(INK,[[-.004,.193,.136,0,0],[.072,.185,.127,0,0]],.3)
		_box(STEEL,Vector3(0,.034,-.136),Vector3(.093,.049,.012),Vector3.ZERO,.75)
		for side in [-1,1]:
			_box(RUBBER,Vector3(side*.181,-.003,.046),Vector3(.078,.14,.105))
			_box(TEXTILE,Vector3(side*.182,.037,.046),Vector3(.083,.053,.115))
	elif key=="Helmet":
		# Soft field cap liner, fabric-covered shell, split lenses and chin straps.
		_form("ab7452",[[-.025,.045,.049,0,-.057],[.002,.068,.084,0,-.029],[.05,.082,.096,0,-.018],[.095,.095,.105,0,-.009],[.146,.094,.104,0,-.002],[.213,.08,.081,0,.008]],.12,Vector3.ZERO,Vector3.ZERO,.79,18)
		_form("b3805a",[[.048,.015,.013,0,-.111],[.057,.02,.023,0,-.112],[.066,.015,.018,0,-.112],[.118,.009,.009,0,-.104]],.17)
		_oval("764535",Vector3(0,.027,-.115),Vector3(.059,.0045,.003))
		_oval("98654a",Vector3(0,.023,-.114),Vector3(.044,.008,.005))
		_form(FOLD,[[-.053,.093,.097,0,-.016],[-.027,.113,.117,0,-.012],[-.008,.102,.105,0,-.016],[.006,.086,.098,0,-.01]])
		_form(TEXTILE,[[.118,.125,.147,0,.01],[.158,.132,.149,0,.008],[.191,.13,.145,0,.008],[.242,.109,.125,0,.006],[.265,.073,.091,0,.006],[.276,.039,.044,0,.005]],.13,Vector3.ZERO,Vector3.ZERO,.91,24)
		_form(LINER,[[.117,.127,.149,0,.01],[.123,.131,.15,0,.009],[.136,.13,.151,0,.008]],.2)
		_form(SHELL,[[.155,.134,.151,0,.009],[.17,.134,.151,0,.008]],.22)
		_oval(FOLD,Vector3(0,.138,-.073),Vector3(.229,.025,.183),Vector3(.06,0,0),.19)
		_box(TEAM,Vector3(0,.153,.159),Vector3(.086,.026,.007))
		_box(INK,Vector3(0,.098,-.119),Vector3(.049,.016,.021))
		for side in [-1,1]:
			_oval("aa7251",Vector3(side*.095,.066,.001),Vector3(.036,.066,.038))
			_box(FOLD,Vector3(side*.101,.105,-.027),Vector3(.012,.03,.148),Vector3(.08,0,0))
			_box(LINER,Vector3(side*.092,.042,-.042),Vector3(.014,.15,.022),Vector3(.59,0,-side*.19))
			_box(SHELL,Vector3(side*.084,.007,-.066),Vector3(.015,.028,.028),Vector3(.58,0,-side*.19),.42)
			_box(INK,Vector3(side*.127,.168,.005),Vector3(.016,.04,.093),Vector3.ZERO,.3)
			for j in 3:
				_box(SHELL,Vector3(side*.136,.167,-.024+j*.03),Vector3(.006,.018,.013),Vector3.ZERO,.4)
			var plate=Vector3(side*.049,.096,-.101)
			var angle=Vector3(-.04,-side*.31,-side*.06)
			_form(INK,[[-.034,.031,.013,0,0],[-.028,.044,.018,0,0],[.018,.051,.021,0,0],[.031,.044,.015,0,0]],.41,angle,plate,.55)
			_form("39433f",[[-.027,.029,.01,0,0],[-.021,.038,.016,0,0],[.014,.044,.017,0,0],[.024,.04,.013,0,0]],.91,angle,plate+Vector3(0,0,-.01),.63)
	elif key.begins_with("Thigh"):
		_form(TEXTILE,[[-.455,.069,.075,0,-.018],[-.38,.083,.091,0,-.007],[-.347,.088,.084,0,0],[-.31,.084,.089,0,0],[-.175,.098,.112,0,0],[-.135,.105,.123,0,0],[-.044,.106,.126,0,.005],[.03,.084,.086,0,0]])
		_box(FOLD,Vector3(s*.085,-.205,.004),Vector3(.059,.17,.144),Vector3(-.08,0,0))
		_box(LINER,Vector3(s*.088,-.157,.002),Vector3(.064,.068,.15))
		_box(ROLE,Vector3(s*.122,-.15,.004),Vector3(.005,.026,.06))
		_oval(RUBBER,Vector3(0,-.41,-.056),Vector3(.159,.176,.103))
		_oval(FOLD,Vector3(0,-.406,-.081),Vector3(.132,.144,.071),Vector3.ZERO,.39)
	elif key.begins_with("Calf"):
		_form(FOLD,[[-.376,.058,.056,0,.01],[-.288,.068,.078,0,0],[-.236,.076,.082,0,.006],[-.211,.069,.082,0,.013],[-.154,.082,.096,0,.019],[-.047,.071,.079,0,.005],[.027,.061,.066,0,0]])
		_form(INK,[[-.409,.066,.078,0,0],[-.245,.074,.087,0,0],[-.216,.077,.084,0,0]],.26)
		_band(LINER,Vector3(0,-.251,0),Vector3(.169,.29,.185))
		_band(LINER,Vector3(0,-.273,0),Vector3(.154,.095,.185))
	elif key.begins_with("Boot"):
		_form(RUBBER,[[-.087,.073,.138,0,-.044],[-.057,.077,.151,0,-.054],[-.023,.074,.15,0,-.057],[.018,.068,.105,0,-.016],[.079,.064,.066,0,.001]],.3)
		_form(INK,[[-.098,.072,.146,0,-.056],[-.073,.078,.155,0,-.055]],.16)
		for i in 3:_box(LINER,Vector3(0,.021-i*.012,-.076-i*.023),Vector3(.109,.015,.019))
	elif key.begins_with("Sleeve"):
		_oval(TEXTILE,Vector3(s*.011,-.117,.0),Vector3(.188,.399,.205))
		_form(FOLD,[[-.325,.065,.064,0,-.013],[-.244,.078,.082,0,-.005],[-.211,.079,.083,0,0],[-.163,.082,.088,0,0]])
		_oval(TEXTILE,Vector3(s*.007,-.046,.001),Vector3(.187,.21,.217),Vector3.ZERO,.14)
		_form(TEAM,[[-.176,.098,.106,s*.011,0],[-.147,.101,.109,s*.011,0],[-.126,.101,.108,s*.011,0]],.09)
		_box(FOLD,Vector3(s*.097,-.067,.002),Vector3(.027,.098,.105),Vector3(0,0,-s*.14))
		_box(LINER,Vector3(s*.111,-.061,.001),Vector3(.006,.075,.081),Vector3(0,0,-s*.14))
		_box(ROLE,Vector3(s*.115,-.059,.001),Vector3(.004,.041,.016),Vector3(0,0,-s*.14))
		_box(ROLE,Vector3(s*.115,-.059,.001),Vector3(.004,.016,.041),Vector3(0,0,-s*.14))
		_band(FOLD,Vector3(0,-.187,0),Vector3(.187,.19,.208))
	elif key.begins_with("Forearm"):
		_oval(TEXTILE,Vector3(0,-.102,0),Vector3(.141,.339,.16))
		_form(FOLD,[[-.26,.052,.052,0,0],[-.204,.055,.062,0,0],[-.136,.074,.078,0,0],[-.064,.077,.076,0,0]],.34)
		_box(TEXTILE,Vector3(s*.069,-.127,.002),Vector3(.02,.096,.084),Vector3(0,0,-s*.117))
		_oval(RUBBER,Vector3(0,-.287,-.008),Vector3(.112,.164,.133))
		_band(RUBBER,Vector3(0,-.219,0),Vector3(.127,.22,.145))
		for j in 4:
			_oval(RUBBER,Vector3(s*.017,-.334,-.044+.025*j),Vector3(.063,.083,.031))
		_oval(LINER,Vector3(-s*.039,-.267,-.05),Vector3(.053,.099,.062))
	else:
		_build_view(key)

func setup(team:int,role:int):
	_team=team
	_mat=_material(team,role)
	_root=_part(self,"Pelvis",Vector3(0,.94,0))
	_chest=_part(_root,"Torso")
	_part(_chest,"Insignia"+str(role%3))
	_head=_part(_chest,"Helmet",Vector3(0,.551,-.008))
	for i in 2:
		var side="L" if i==0 else "R"
		var s=2*i-1
		_thigh.append(_part(_root,"Thigh"+side,Vector3(.104*s,-.008,0)))
		_shin.append(_part(_thigh[i],"Calf"+side,Vector3(0,-.42,0)))
		_feet.append(_part(_shin[i],"Boot"+side,Vector3(0,-.413,0)))
		_arm.append(_part(_chest,"Sleeve"+side,Vector3(s*.235,.423,0)))
		_elbow.append(_part(_arm[i],"Forearm"+side,Vector3(0,-.282,0)))
	_held=_part(_chest,"AuroraWorld")
	pose(0,0,false)

func pose(phase:float,speed:float,swimming:bool):
	if not _root:return
	if swimming:
		_held.hide()
		preload("res://src/athlete.gd").water_pose(self,phase,speed)
		return
	var run=clampf(speed/5.6,0.,1.)
	var wave=sin(phase)
	var bounce=cos(phase*2.)
	_root.position=Vector3(0,.94-run*(.036+.011*bounce),0)
	_root.rotation=Vector3(0,.111*wave*run,0)
	_chest.rotation=Vector3(-.046-.18*run,-.29*wave*run,.045*wave*run)
	_head.rotation=Vector3(.038+.159*run,.155*wave*run,0)
	for i in 2:
		var side=i*2-1
		var t=phase+PI*i
		var step=sin(t)
		var swing=cos(t)
		var knee=clampf(-swing,0,1)
		_thigh[i].rotation=Vector3(.054+run*(.69*step+.22+.24*knee),0,.035*side)
		_shin[i].rotation=Vector3(-.113-run*(.25+knee*.96+.085*step),0,0)
		_feet[i].rotation=Vector3(.058+run*(-.48*step+.31*knee+.08),0,0)
		_arm[i].rotation=Vector3(-.077+run*(-.57*step-.21),-.08*side,.125*side)
		_elbow[i].rotation=Vector3(.32+run*(.88-.13*step),side*.22,0)
	_carry_prism(run,phase)


# Aurora is an original light-tag prop. The central crystal is suspended
# between two ceramic fins, while its rear readout reports normalized energy.
const _TIP=Vector3(0,.012,-.521)
const _STONE=Vector3(0,.082,-.239)
const _DISPLAY=Vector3(-.005,.051,.076)
const _PANEL_TILT=Vector3(-.34,-.19,0.)
const _REAR_HAND=Vector3(.007,-.092,.005)
const _FORE_HAND=Vector3(-.048,-.069,-.256)
const _VIEW_AT=Vector3(.207,-.184,-.453)
const _BLUE_BLACK="152532"
const _CASING="b7c5bf"
const _EDGE="64737c"
const _ORANGE="fb9f42"
var _held:MeshInstance3D
var _display_model:Node3D
var _crystal:MeshInstance3D
var _aura:MeshInstance3D
var _status:MeshInstance3D
var _digit:Label3D
var _seen_charge=-1
var _lit:OmniLight3D

func _build_view(key):
	match key:
		"Aurora","AuroraWorld":_prism_body(key=="AuroraWorld")
		"Gloves":_prism_hands()
		"Crystal":_prism_stone(Vector3.ZERO)
		"Orbit":
			_band(LIGHT,Vector3.ZERO,Vector3(.121,.03,.124),Vector3(.19,0,.13))
			_band(TEAM,Vector3.ZERO,Vector3(.158,.035,.152),Vector3(-.29,0,-.47))
			for i in 3:
				var a=TAU*i/3.
				_oval(LIGHT,Vector3(.066*cos(a),0,.067*sin(a)),Vector3.ONE*.009)
		"EnergyStrip":
			_box(LIGHT,Vector3(.026,0,0),Vector3(.052,.004,.0015),Vector3.ZERO,.13)

func _prism_stone(p):
	_form(LIGHT,[[-.047,.002,.002,0,0],[-.011,.031,.031,0,0],[.01,.029,.029,0,0],[.051,.002,.002,0,0]],.52,Vector3.ZERO,p,1.,6)
	_form(TEAM,[[-.037,.005,.005,0,0],[-.009,.034,.034,0,0],[.005,.032,.032,0,0],[.043,.003,.003,0,0]],.79,Vector3(0,PI/6,0),p,1.,6)
	_band(LIGHT,p,Vector3(.074,.038,.074),Vector3.ZERO,.33)

func _prism_body(far:bool):
	var forward=Vector3(-PI*.5,0,0)
	# Chamfered silhouette, contrasting top and underside, segmented ceramic skin.
	_form(_BLUE_BLACK,[[-.061,.061,.036,0,0],[-.035,.077,.053,0,.005],[.093,.076,.059,0,.008],[.167,.062,.042,0,.003],[.296,.055,.041,0,-.012],[.381,.048,.035,0,.002],[.488,.034,.021,0,.012]],.51,forward,Vector3.ZERO,.42,12)
	_form("354756",[[-.036,.059,.041,0,-.006],[.003,.066,.048,0,-.006],[.139,.071,.057,0,-.009],[.159,.072,.049,0,-.013],[.343,.043,.048,0,-.019],[.391,.036,.031,0,-.012]],.62,forward,Vector3.ZERO,.51,12)
	_form(_CASING,[[.313,.047,.027,0,.003],[.341,.063,.046,0,.008],[.421,.051,.041,0,.012],[.483,.034,.022,0,.014]],.31,forward,Vector3.ZERO,.46,12)
	_form(_BLUE_BLACK,[[.374,.044,.023,0,.018],[.425,.046,.039,0,.012],[.489,.036,.027,0,.012],[.516,.028,.022,0,.012]],.63,forward,Vector3.ZERO,.46,12)
	_form(LIGHT,[[.508,.029,.022,0,.012],[.522,.023,.018,0,.012]],.27,forward,Vector3.ZERO,.45,10)
	for side in [-1,1]:
		var x=float(side)
		_form(_CASING,[[-.044,.008,.032,.058*x,.006],[-.018,.016,.054,.069*x,.008],[.038,.015,.063,.072*x,.005],[.135,.017,.056,.069*x,.008],[.166,.012,.045,.062*x,.006],[.205,.007,.022,.059*x,.001]],.32,forward,Vector3.ZERO,.51,10)
		_form(_CASING,[[.178,.005,.012,.056*x,-.012],[.229,.013,.024,.059*x,-.008],[.34,.014,.029,.054*x,.01],[.397,.009,.029,.051*x,.023],[.488,.006,.01,.037*x,.015]],.34,forward,Vector3.ZERO,.48,10)
		_form(TEAM,[[.03,.006,.008,.078*x,.043],[.051,.009,.009,.077*x,.052],[.132,.01,.009,.071*x,.052],[.161,.007,.009,.066*x,.046]],.29,forward,Vector3.ZERO,.55,10)
		_box(_BLUE_BLACK,Vector3(.055*x,.038,-.29),Vector3(.018,.028,.154),Vector3(.19,.043*x,0),.52)
		_box(LIGHT,Vector3(.055*x,.052,-.284),Vector3(.006,.004,.132),Vector3(.19,.043*x,0),.27)
		_box(_ORANGE,Vector3(.069*x,.019,-.355),Vector3(.008,.076,.018),Vector3(.29,.10*x,0),.38)
		_box(TEAM,Vector3(.047*x,.028,-.438),Vector3(.009,.034,.064),Vector3(-.14,.15*x,0),.51)
		_box(_EDGE,Vector3(.057*x,.051,-.133),Vector3(.018,.041,.025),Vector3(.35,0,0),.65)
		for j in 3:
			_box(_BLUE_BLACK,Vector3(.086*x,-.009,-.034-j*.026),Vector3(.008,.048,.013),Vector3(-.31,0,0),.36)
			_box(LIGHT,Vector3(.09*x,.000,-.031-j*.026),Vector3(.002,.018,.006),Vector3(-.31,0,0),.21)
		# Individual ceramic sideplates carry the Aurora series number, 07.
		for digit in 2:
			var mask=63 if digit==0 else 7
			for j in 7:
				if not (mask & (1<<j)):continue
				var offsets=[Vector2(0,1),Vector2(1,.5),Vector2(1,-.5),Vector2(0,-1),Vector2(-1,-.5),Vector2(-1,.5),Vector2.ZERO]
				var p=offsets[j]
				var vertical=abs(p.x)>.2
				_box(_BLUE_BLACK,Vector3(.088*x,.012+p.y*.012,-.108+x*((digit-.5)*.017+p.x*.006)),Vector3(.004,.012 if vertical else .003,.003 if vertical else .012),Vector3.ZERO,.13)
		if not far:
			for j in 5:
				_box(_EDGE,Vector3(.056*x,.051,-.043-j*.015),Vector3(.012,.013,.007),Vector3(-.34,0,0),.65)
			for z in [.011,-.126,-.323]:
				_oval(STEEL,Vector3(.086*x if z>-.21 else .068*x,.02,z),Vector3(.007,.014,.014),Vector3.ZERO,.82)
	# Floating light prism and its scalloped cradle.
	_form(_EDGE,[[.014,.061,.070,0,0],[.023,.062,.077,0,0],[.036,.054,.067,0,0]],.63,Vector3.ZERO,Vector3(0,0,-.239),.75,14)
	_band(LIGHT,Vector3(0,.038,-.239),Vector3(.092,.038,.107),Vector3.ZERO,.33)
	for side in [-1,1]:
		_form(_BLUE_BLACK,[[0,.022,.033,0,0],[.016,.023,.036,0,0],[.043,.017,.027,0,.005],[.048,.014,.021,0,.003]],.4,Vector3(0,0,-.33*side),Vector3(.033*side,.034,-.063),.48,10)
		_box(LIGHT,Vector3(.046*side,.079,-.049),Vector3(.017,.004,.017),Vector3(.12,0,-.25*side),.28)
		_box(_ORANGE,Vector3(.046*side,.068,-.032),Vector3(.019,.006,.013),Vector3(.12,0,-.25*side),.42)
	# Two neutral contact pads where the character's palms support the prop.
	_form(RUBBER,[[-.158,.022,.029,0,.025],[-.138,.025,.033,0,.017],[-.045,.027,.037,0,-.002],[-.02,.032,.049,0,-.015]],.18,Vector3.ZERO,Vector3(.006,0,0),.6,10)
	_form(RUBBER,[[-.091,.045,.068,0,0],[-.074,.054,.084,0,0],[-.039,.054,.094,0,0]],.21,Vector3.ZERO,Vector3(0,0,-.258),.68,12)
	if far:
		_prism_stone(_STONE)
		_band(TEAM,_STONE,Vector3(.127,.038,.126),Vector3(-.23,0,-.33))
		return
	var panel=Basis.from_euler(_PANEL_TILT)
	_box(_BLUE_BLACK,Vector3(.001,.031,.059),Vector3(.082,.062,.044),Vector3(-.15,0,0),.49)
	_box(_EDGE,_DISPLAY-panel.z*.015,Vector3(.099,.072,.042),_PANEL_TILT,.66)
	_box(INK,_DISPLAY+panel.z*.006,Vector3(.094,.067,.014),_PANEL_TILT,.44)
	_box("0b2029",_DISPLAY+panel.z*.0135,Vector3(.085,.058,.003),_PANEL_TILT,.26)
	_box("436064",_DISPLAY+panel*Vector3(-.002,-.017,.0155),Vector3(.052,.004,.001),_PANEL_TILT,.44)
	for i in 4:
		_box(TEAM if i<3 else _ORANGE,_DISPLAY+panel*Vector3(.032,.014-i*.008,.016),Vector3(.005,.005,.001),_PANEL_TILT,.19)
	for side in [-1,1]:
		_box(_ORANGE,_DISPLAY+panel*Vector3(.045*side,0,.012),Vector3(.005,.021,.004),_PANEL_TILT,.44)

func _prism_hands():
	for side in [-1,1]:
		var left=side<0
		var hand=_FORE_HAND if left else _REAR_HAND
		var wrist=hand+(Vector3(-.058,-.035,.043) if left else Vector3(.05,-.013,.046))
		var arm_end=Vector3(-.427,-.291,.236) if left else Vector3(.164,-.217,.265)
		var length=wrist.distance_to(arm_end)
		var rot=Basis(Quaternion(Vector3.UP,(wrist-arm_end).normalized())).get_euler()
		_form(TEXTILE,[[0,.083,.081,0,0],[.18*length,.087,.082,0,0],[.47*length,.079,.078,0,.002],[.53*length,.087,.077,0,0],[.61*length,.077,.072,0,.001],[.81*length,.071,.066,0,0],[.91*length,.062,.06,0,0]],.12,rot,arm_end,.78,16)
		_form(INK,[[-.129,.075,.076,0,0],[-.11,.07,.073,0,0],[-.062,.065,.062,0,0],[-.026,.057,.057,0,0],[.015,.052,.052,0,0]],.24,rot,wrist,.8,16)
		for i in 4:
			_band([LINER,TEAM,RUBBER,LINER][i],wrist-(wrist-arm_end).normalized()*(.11-.02*i),Vector3(.158-i*.011,.11,.158-i*.012),rot,.4)
		_oval(RUBBER,wrist.lerp(hand,.62),Vector3(.122,.107,.143),Vector3(.28,-side*.41,.12*side))
		for i in 4:
			var finger=hand+Vector3(.012+.008*sin(i),-.021,.049-i*.029) if left else hand+Vector3(-.022,.028-i*.022,-.022)
			if left:
				_oval(LINER,finger,Vector3(.113,.028,.032),Vector3(0,.075,-.19),.12)
				_oval(RUBBER,finger+Vector3(.049,.009,0),Vector3(.037,.046,.032))
				_oval("414f4e",finger+Vector3(-.049,.008,0),Vector3(.043,.03,.025))
			else:
				_oval(LINER,finger,Vector3(.065,.026,.054),Vector3(.09,.37,.03),.16)
				_oval(RUBBER,finger+Vector3(-.012,0,.022),Vector3(.035,.025,.051))
		var thumb=hand+(Vector3(-.031,.046,-.01) if left else Vector3(-.015,.029,.044))
		_oval(RUBBER,thumb,Vector3(.052,.058,.119),Vector3(.19,-.13 if left else -.87,-.22),.12)
		_oval("404b48",thumb+Vector3(-.015,.012,-.017),Vector3(.031,.036,.054),Vector3(.13,.23,-.22),.21)
		if left:
			var t=Vector3(-.148,-.109,-.15)
			_oval(INK,t,Vector3(.092,.039,.103),Vector3(.13,-.42,.14),.22)
			_band(_ORANGE,t+Vector3(0,.017,0),Vector3(.076,.084,.076),Vector3(.18,0,.11),.62)
			_band(LIGHT,t+Vector3(0,.019,0),Vector3(.054,.061,.054),Vector3(.18,0,.11),.18)

func make_view(camera:Camera3D,role:int)->Node3D:
	_mat=_material(_team,role)
	var view=Node3D.new()
	view.name="AuroraView"
	camera.add_child(view)
	_display_model=Node3D.new()
	view.add_child(_display_model)
	_display_model.name="Aurora"
	_part(_display_model,"Aurora")
	_part(_display_model,"Gloves")
	_crystal=_part(_display_model,"Crystal",_STONE)
	_aura=_part(_display_model,"Orbit",_STONE)
	var panel=Basis.from_euler(_PANEL_TILT)
	_status=_part(_display_model,"EnergyStrip",_DISPLAY+panel*Vector3(-.028,-.017,.017))
	_status.basis=panel
	_digit=Label3D.new()
	_display_model.add_child(_digit)
	_digit.font_size=80
	_digit.pixel_size=.036/80.
	_digit.outline_size=0
	_digit.modulate=Color("c3fbff")
	_digit.position=_DISPLAY+panel*Vector3(-.004,.005,.017)
	_digit.basis=panel
	_digit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lit=OmniLight3D.new()
	_display_model.add_child(_lit)
	_lit.position=_STONE+Vector3(0,.025,0)
	_lit.omni_range=.32
	_lit.light_color=Color("61edff") if _team==0 else Color("ff976a")
	_lit.light_energy=.38
	_lit.light_specular=.24
	for child in _display_model.get_children():
		if child is GeometryInstance3D:child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seen_charge=-1
	prism_pose(0.,0.,1.,0.)
	return view

func prism_pose(aim:float,kick:float,charge:float,reload_fraction:float):
	if not is_instance_valid(_display_model):return
	var a=clampf(aim,0.,1.)
	var k=clampf(kick,0.,1.)
	var recharge=clampf(reload_fraction,0.,1.)
	var sweep=sin(PI*recharge)
	var power=clampf(charge if recharge==0. else 1.-recharge,0.,1.)
	var clock=Time.get_ticks_msec()*.001
	_display_model.position=_VIEW_AT+Vector3(-.152,-.061,-.119)*a+Vector3(-.043,.009,.016)*sweep
	_display_model.rotation=Vector3(.052+.029*k-.075*sweep,.143*(1.-a)+.14*sweep,-.027-.315*sweep+.012*k)
	_crystal.position=_STONE+Vector3(0,.006*sin(clock*2.62)+.012*k+.021*sweep,0)
	_crystal.rotation=Vector3(.11*sin(clock*1.28),clock*1.73,.084*cos(clock))
	_crystal.scale=Vector3.ONE*(.77+.21*power+.16*k)
	_aura.position=_crystal.position
	_aura.rotation=Vector3(.144*cos(clock),clock*1.11+TAU*recharge,.216*sin(clock))
	_aura.scale=Vector3.ONE*(.88+.13*power+k*.25+sweep*.16)
	_lit.light_energy=.08+power*.16+k*.86+sweep*.47
	_status.scale.x=maxf(.008,power)
	var value=roundi(12.*power) if recharge<=0. else int(12.*power)
	if value!=_seen_charge:
		_digit.text="%02d"%value
		_digit.modulate=Color("ffa057") if value<3 else Color("cbfffa")
		_seen_charge=value

func prism_origin()->Vector3:
	if is_instance_valid(_display_model) and _display_model.is_visible_in_tree():
		return _display_model.to_global(_TIP)
	if is_instance_valid(_held) and _held.is_visible_in_tree():return _held.to_global(_TIP)
	return to_global(Vector3(0,1.3,-.3))

func _carry_prism(running:float,phase:float):
	_held.show()
	_held.position=Vector3(.079,.334-.055*running,-.231)
	_held.rotation=Vector3(-.071-.24*running+.026*sin(phase)*running,.16+.44*running,.064+.047*cos(phase)*running)
	for i in 2:
		var grip=_held.transform*(_FORE_HAND if i==0 else _REAR_HAND)
		var hint=Vector3(-.64,-.6,.36) if i==0 else Vector3(.66,-.44,1.)
		_cycle_limb(_arm[i],_elbow[i],grip,hint,.282,.299)

# Bicycle poses use the frame's local coordinates. Solve the two joints of
# each limb independently to keep the boots on the pedals as they turn.
const _Cycle = preload("res://src/bike.gd")
func _cycle_limb(upper:Node3D,lower:Node3D,target:Vector3,hint:Vector3,length_a:float,length_b:float):
	var vec=target-upper.position
	var axis=vec.normalized()
	var d=clampf(vec.length(),absf(length_a-length_b)+.001,length_a+length_b-.001)
	var along=(length_a*length_a-length_b*length_b+d*d)/(2.*d)
	var reach=sqrt(maxf(0.,length_a*length_a-along*along))
	var joint=axis*along+hint.slide(axis).normalized()*reach
	upper.basis=Basis(Quaternion(Vector3.DOWN,joint.normalized()))
	var absolute_lower=Basis(Quaternion(Vector3.DOWN,(axis*d-joint).normalized()))
	lower.basis=upper.basis.transposed()*absolute_lower

func cycle_pose(distance:float,steering:float,lean:float):
	if not _root:return
	_held.hide()
	var bank=Basis(Vector3.BACK,clampf(lean,-.52,.52))
	var fork=Basis(Vector3(0,.956,.294).normalized(),clampf(steering,-.62,.62))
	var drive=Basis(Vector3.RIGHT,-distance*1.51)
	var hip=_Cycle.SEAT+Vector3(0,.127,-.021)
	_root.basis=bank
	_root.position=bank*hip
	_chest.rotation=Vector3(-.61+.014*cos(distance*3.02),.27*steering,.021*sin(distance*1.51))
	_head.rotation=Vector3(.48,steering*.28,-lean*.31)
	for i in 2:
		var s=i*2-1
		var pedal=_Cycle.CRANK+drive*Vector3(.141*s,.167*s,0)
		var foot=Basis(Vector3.RIGHT,-.075-.119*s*sin(distance*1.51))
		var ankle=pedal+foot*Vector3(0,.11,.068)
		_cycle_limb(_thigh[i],_shin[i],ankle-hip,Vector3(.12*s,0,-1),.42,.413)
		_feet[i].basis=(_thigh[i].basis*_shin[i].basis).transposed()*foot
		var grip=_Cycle.GRIP
		grip.x*=s
		var hand=_Cycle.STEM+fork*(grip-_Cycle.STEM)
		_cycle_limb(_arm[i],_elbow[i],_chest.basis.transposed()*(hand-hip),Vector3(.71*s,-.2,1),.282,.301)


# Signal loss is a reversible animation. Its only input is normalized time,
# so a late network update or a replay can sample any pose directly.
func lost_pose(progress:float):
	if not _root:return
	pose(0.,0.,false)
	var u=clampf(progress,0.,1.)
	if u<=0.:return
	_held.hide()
	var settle=smoothstep(.035,.92,u)
	var shift=smoothstep(.31,.89,u)
	var focus=smoothstep(.22,.96,u)
	var hip=Vector3(.019*settle,.94-.442*settle,.011*settle)
	_root.position=hip
	_chest.rotation=Vector3(-.046-.314*settle-.065*sin(PI*settle),.12*focus,-.067*focus)
	_head.rotation=Vector3(.038-.495*focus,.205*focus,-.069*focus)
	for i in 2:
		var s=i*2-1
		var swing=smoothstep(0.,.58,u) if i==0 else shift
		var boot_angle=0. if i==0 else -.96*smoothstep(.32,.9,u)
		var ankle_h=.1005*cos(boot_angle)-.204*sin(boot_angle)
		var lift=.025*sin(PI*smoothstep(0.,.52,u)) if i==0 else .016*sin(PI*smoothstep(.52,.89,u))
		var foot=Vector3(s*lerpf(.133,.159,settle),ankle_h+lift,(-.408 if i==0 else .396)*swing)
		var prior_a=_thigh[i].basis
		var prior_b=_shin[i].basis
		var prior_f=_feet[i].basis
		_cycle_limb(_thigh[i],_shin[i],foot-hip,Vector3(.043*s,0,-1),.42,.413)
		var leg_blend=smoothstep(0.,.14,u)
		var sole=(_thigh[i].basis*_shin[i].basis).transposed()*Basis(Vector3.RIGHT,boot_angle)
		_thigh[i].basis=prior_a.slerp(_thigh[i].basis,leg_blend)
		_shin[i].basis=prior_b.slerp(_shin[i].basis,leg_blend)
		_feet[i].basis=prior_f.slerp(sole,leg_blend)
	# Left glove braces on the raised knee. Right fingertips settle on the
	# wrist display, following its solved position throughout the movement.
	var knee=_thigh[0].transform*_shin[0].position
	var wrist=Vector3.ZERO
	for i in 2:
		var start=_arm[i].basis
		var lower=_elbow[i].basis
		var amount=smoothstep(.04,.76,u) if i==0 else smoothstep(.18,.97,u)
		var touch=knee+Vector3(.029,.112,.008) if i==0 else wrist+Vector3(-.006,.046,-.068)
		var target=_chest.basis.transposed()*touch
		var pole=Vector3(-.86,-.23,.8) if i==0 else Vector3(.95,-.20,.63)
		_cycle_limb(_arm[i],_elbow[i],target,pole,.282,.305)
		_arm[i].basis=start.slerp(_arm[i].basis,amount)
		_elbow[i].basis=lower.slerp(_elbow[i].basis,amount)
		if i==0:wrist=_chest.transform*_arm[0].transform*_elbow[0].transform*Vector3(0,-.208,0)

func restore_pose(progress:float):
	lost_pose(1.-clampf(progress,0.,1.))


# Sewn panels, folds, hardware and articulated padding are baked once into
# the same cached surfaces as the body. No extra draw calls for clothing.
func _tailoring(key:String):
	var s=1 if key.ends_with("R") else -1
	if key=="Torso":
		for side in [-1,1]:
			# Stitched webbing, raised side gussets and pack adjustment buckles.
			var x=side*.131
			_box(LINER,Vector3(x,.224,.284),Vector3(.032,.270,.019),Vector3(-.07,0,.05*side))
			_box(SHELL,Vector3(x,.225,.296),Vector3(.021,.265,.008),Vector3(-.07,0,.05*side))
			for j in 8:
				_box("9a926d",Vector3(x+side*.006,.115+j*.029,.307-j*.0019),Vector3(.003,.012,.002))
			for y in [.141,.322]:
				_box(INK,Vector3(x,y,.310),Vector3(.042,.043,.015))
				_box("707053",Vector3(x,y,.319),Vector3(.026,.027,.005))
				_box(STEEL,Vector3(x,y,.322),Vector3(.032,.006,.004),Vector3.ZERO,.55)
			_form(FOLD,[[.148,.017,.021,0,0],[.161,.032,.046,0,0],[.279,.031,.051,0,0],[.312,.024,.041,0,0],[.323,.018,.032,0,0]],.14,Vector3.ZERO,Vector3(.192*side,0,.159),.57,12)
			_box(LINER,Vector3(.217*side,.291,.159),Vector3(.015,.025,.084))
			_box(INK,Vector3(.224*side,.25,.159),Vector3(.012,.011,.085))
			_box(SHELL,Vector3(.17*side,.416,-.137),Vector3(.028,.034,.021),Vector3(.12,0,side*.2))
			for j in 4:
				_box("8b876c",Vector3(.126*side,.26+j*.021,-.159),Vector3(.022,.004,.003))
		_form(FOLD,[[.366,.105,.035,0,.233],[.376,.148,.053,0,.231],[.405,.147,.055,0,.225],[.438,.118,.04,0,.205]],.12,Vector3.ZERO,Vector3.ZERO,.49,18)
		_box(RUBBER,Vector3(0,.379,.283),Vector3(.202,.013,.009))
		_box(STEEL,Vector3(-.055,.372,.291),Vector3(.012,.025,.006),Vector3(0,0,.34),.64)
		for j in 3:
			_box("515447",Vector3(0,.138+j*.022,.314),Vector3(.102,.012,.005))
		for j in 8:
			_box("8a8865",Vector3(-.09+j*.025,.255,.321),Vector3(.012,.0025,.002))
	elif key=="Helmet":
		# Raised crown seams and edge binding follow the shell cross-section.
		_form(SHELL,[[.134,.132,.151,0,.009],[.139,.133,.152,0,.009],[.142,.131,.15,0,.009]],.25,Vector3.ZERO,Vector3.ZERO,.89,24)
		_form(FOLD,[[.237,.115,.13,0,.006],[.242,.113,.128,0,.006],[.246,.106,.12,0,.006]],.19,Vector3.ZERO,Vector3.ZERO,.9,24)
		for side in [-1,1]:
			_oval(LINER,Vector3(.117*side,.097,.027),Vector3(.042,.093,.079),Vector3(.24,0,0),.23)
			_oval("575b49",Vector3(.133*side,.098,.026),Vector3(.021,.074,.061),Vector3(.24,0,0),.29)
			_oval(INK,Vector3(.142*side,.103,.025),Vector3(.008,.038,.034),Vector3.ZERO,.41)
			for j in 4:
				_oval("373c31",Vector3(.121*side,.212,-.048+j*.031),Vector3(.014,.011,.017),Vector3(.07,0,.17*side),.19)
			_box("9a997e",Vector3(.087*side,.161,-.111),Vector3(.034,.006,.007),Vector3(0,-.49*side,0))
			_box(TRIM,Vector3(.102*side,.071,-.067),Vector3(.011,.014,.019),Vector3(.23,0,0),.46)
		_box(LINER,Vector3(0,.209,-.137),Vector3(.068,.047,.012),Vector3(-.22,0,0))
		for j in 3:
			_box(SHELL,Vector3((j-1)*.015,.209,-.145),Vector3(.007,.025,.004),Vector3(-.22,0,-.19))
	elif key.begins_with("Thigh"):
		# Nested knee cup, flexible retaining bands and folded trouser fabric.
		_form(FOLD,[[-.342,.083,.087,0,-.006],[-.325,.091,.097,0,-.003],[-.312,.09,.091,0,.003],[-.298,.083,.087,0,0]],.11,Vector3(.084,0,.089*s))
		_form(LINER,[[-.392,.084,.091,0,-.007],[-.368,.089,.097,0,-.006],[-.36,.087,.095,0,-.006]],.28)
		_oval("4d513f",Vector3(0,-.413,-.103),Vector3(.117,.131,.045),Vector3.ZERO,.31)
		_oval("777761",Vector3(0,-.41,-.115),Vector3(.094,.104,.028),Vector3.ZERO,.36)
		for j in 3:
			_box("41473a",Vector3(0,-.43+j*.019,-.129),Vector3(.053-.009*abs(1-j),.005,.004),Vector3.ZERO,.23)
		for side in [-1,1]:
			_oval(STEEL,Vector3(.054*side,-.405,-.107),Vector3(.013,.013,.009),Vector3.ZERO,.61)
		_box("999274",Vector3(s*.116,-.179,.004),Vector3(.007,.004,.13))
		_box(LINER,Vector3(s*.111,-.224,.004),Vector3(.015,.016,.142))
	elif key.begins_with("Calf"):
		_form(TEXTILE,[[-.206,.071,.078,0,.006],[-.198,.082,.085,0,.008],[-.178,.083,.092,0,.011],[-.165,.077,.082,0,.014]],.17,Vector3(-.083,0,-.045*s))
		for j in 3:
			_box("54594d",Vector3(0,-.304-j*.024,-.073),Vector3(.091,.008,.008),Vector3(0,0,.083 if j%2 else -.083))
	elif key.begins_with("Boot"):
		for j in 5:
			_box("101619",Vector3(0,-.0915,-.16+j*.053),Vector3(.127,.013,.021),Vector3(0,.12*s,0))
		_oval("333b3b",Vector3(0,-.046,-.16),Vector3(.131,.062,.105),Vector3.ZERO,.21)
	elif key.begins_with("Sleeve"):
		_form(FOLD,[[-.265,.07,.073,0,0],[-.248,.081,.081,0,-.003],[-.232,.074,.079,0,0]],.17,Vector3(.059,0,-.053*s))
		_box("9a967e",Vector3(s*.113,-.025,.003),Vector3(.007,.005,.064))
	elif key.begins_with("Forearm"):
		_form(LINER,[[-.252,.055,.059,0,0],[-.247,.062,.065,0,0],[-.229,.062,.066,0,0],[-.224,.054,.06,0,0]],.19)
		for j in 4:
			_oval("3a403d",Vector3(.043*s,-.315,-.046+j*.026),Vector3(.029,.049,.023),Vector3(.12,0,.1*s),.2)
			_oval("54594d",Vector3(.053*s,-.306,-.046+j*.026),Vector3(.012,.023,.019),Vector3(.12,0,.1*s),.21)
		_box("454c43",Vector3(.052*s,-.274,0),Vector3(.014,.049,.064),Vector3(0,0,.13*s))
		if s<0:
			_band(INK,Vector3(0,-.199,0),Vector3(.145,.206,.16),Vector3.ZERO,.26)
			_box(INK,Vector3(-.042,-.201,-.054),Vector3(.065,.055,.025),Vector3(.16,.59,0),.33)
			_box("18373d",Vector3(-.051,-.2,-.066),Vector3(.051,.043,.007),Vector3(.16,.59,0),.48)
			for j in 3:
				_box(LIGHT,Vector3(-.052,-.192-j*.008,-.071),Vector3(.026-.005*j,.003,.003),Vector3(.16,.59,0),.23)
