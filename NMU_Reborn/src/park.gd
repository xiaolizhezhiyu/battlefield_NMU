extends Node3D
const SITES=[Vector2(-82,42),Vector2(-82,-42),Vector2(0,0),Vector2(82,-42),Vector2(82,42)]
const NAMES=["林荫庭","博学馆","天元桥","星环广场","东岸书院"]
const TEAM=[Color("#40e7ed"),Color("#ff6b42"),Color("#e8dcc5")]
var solid:Array[Rect2]=[]
var mats={}
var bins={}
var flags=[]
var lamps=[]
var rng=RandomNumberGenerator.new()
var navigation=AStarGrid2D.new()
var font=SystemFont.new()
var env=Environment.new()
var _hedge_poses=[]

var halls=[]
func _build_halls():
	var Hall=preload("res://src/hall.gd")
	halls=[Hall.new(self,Vector2(49,-68),Vector2(21,10.5),"library",6),Hall.new(self,Vector2(51,87),Vector2(21,8.5),"cafe",4)]
func inside(p):
	for h in halls:
		if h.bounds.has_point(p):return h
	return null
func height(p:Vector2)->float:
	for h in halls:
		var offset=(p-h.center).abs()-h.half
		var d=maxf(offset.x,offset.y)
		if d<=0.:return h.level
		if d<4.8:return lerpf(h.level,natural_height(p),smoothstep(.0,4.8,d))
	return natural_height(p)
func natural_height(p:Vector2)->float:
	var x=p.x
	var z=p.y
	var side=min(abs(x),abs(abs(x)-82.0))
	var d=abs(z-4.1*sin(x*.052)-2.4*sin(.095*x))
	var land=smoothstep(9.,22.,d)
	var h=1.2*sin(.049*x+.03*z)+.67*sin(.067*z-.03*x)+.45*cos(.105*x)
	h+=4.3*smoothstep(64.,109.,abs(z))+2.5*smoothstep(104.,145.,abs(x))
	# Keep traffic surfaces above the river, even where the rolling terrain dips.
	var avenue=min(side,abs(abs(z)-42.))
	h*=lerpf(.39,1.,smoothstep(7.,21.,avenue))
	h*=smoothstep(14.,36.,abs(z))
	h=maxf(-.37,h)
	var sidewalk=smoothstep(4.,4.55,avenue)*(1.-smoothstep(6.15,7.75,avenue))
	var ramp=smoothstep(6.5,9.0,max(side,abs(abs(z)-42.)))
	h+=.105*sidewalk*ramp
	var external=smoothstep(155.,279.,p.length())
	h+=external*(13.+10.*sin(x*.04)*cos(z*.033)+7.*sin(z*.065+x*.014))
	return lerp(-3.45,h,max(land,1.-smoothstep(7.,12.,side)))
func at(p:Vector2,off:=0.)->Vector3:
	return Vector3(p.x,height(p)+off,p.y)
func blocked(p:Vector2,margin:=.38)->bool:
	if abs(p.x)>141. or abs(p.y)>105.:return true
	for r in solid:
		if r.grow(margin).has_point(p):return true
	return false
func node3(parent,pos):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n
func simple(col,metal:=0.,rough:=.75,light:=0.):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.metallic=metal
	m.roughness=rough
	if light>0:
		m.emission_enabled=true
		m.emission=Color(col)
		m.emission_energy_multiplier=light
	return m
func skin(file,tint,scale_uv,glass:=false):
	var m=ShaderMaterial.new()
	m.shader=preload("res://art/walls.gdshader")
	m.set_shader_parameter("tex",load("res://assets/"+file+".jpg"))
	m.set_shader_parameter("relief",load("res://assets/"+file+"_normal.jpg"))
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("scale_uv",scale_uv)
	m.set_shader_parameter("glazing",glass)
	return m
func _ready():
	rng.seed=17421
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","Arial"])
	font.font_weight=700
	_lighting()
	mats={"stone":skin("concrete_wall_004",Vector3(1.28,1.22,1.12),4.),"brick":skin("red_brick_03",Vector3(.91,.83,.77),3.),"glass":skin("concrete_wall_004",Vector3.ONE,4.,true),"wood":skin("weathered_brown_planks",Vector3(.7,.61,.48),1.9),"frame":simple("27343c",.63,.31),"edge":simple("b4a58b",.2,.53),"dark":simple("45494b"),"gold":simple("eaa44e",.59,.32),"lit":simple("ffcf81",.16,.25,3.6),"red":simple("ae3820",.32,.5)}
	mats["kerb"]=simple("a6a498",.03,.85)
	mats["sill"]=simple("777772",.1,.79)
	mats["blue"]=simple("1b535e",.31,.52)
	mats["ochre"]=simple("b96530",.11,.71)
	mats["porcelain"]=simple("d4d0b9",.05,.68)
	var windows=ShaderMaterial.new()
	windows.shader=preload("res://art/facade_glass.gdshader")
	windows.set_shader_parameter("panorama",preload("res://assets/sky.hdr"))
	mats["facade"]=windows
	var panels=ShaderMaterial.new()
	panels.shader=preload("res://art/facade_roof.gdshader")
	mats["solar"]=panels
	_build_halls()
	_ground()
	_architecture()
	for hall in halls:hall.build()
	_avenues()
	_furniture()
	_streetscape()
	_vegetation()
	_finish_boxes()
	_grid()
func _streetscape():
	preload("res://src/streetscape.gd").new().build(self,false)
func _lighting():
	var sky=Sky.new()
	var pano=PanoramaSkyMaterial.new()
	pano.panorama=preload("res://assets/sky.hdr")
	sky.sky_material=pano
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.sky_rotation.y=.5
	env.background_energy_multiplier=.86
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.89
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=5.
	env.tonemap_exposure=1.06
	env.ssao_enabled=true
	env.ssao_radius=1.55
	env.ssao_intensity=2.5
	env.ssr_enabled=true
	env.ssr_max_steps=80
	env.fog_enabled=true
	env.fog_density=.0026
	env.fog_sky_affect=.16
	env.fog_light_color=Color("a9b2b9")
	env.fog_light_energy=.68
	env.fog_sun_scatter=.32
	env.glow_enabled=true
	env.glow_intensity=.47
	env.glow_bloom=.045
	var we=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-21,-57,0)
	sun.light_color=Color("ffcf9c")
	sun.light_energy=2.15
	sun.light_angular_distance=1.1
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=230
	sun.directional_shadow_blend_splits=true
	add_child(sun)
func _water_material():return preload("res://art/water.gdshader")
func _land_material():return preload("res://art/land.gdshader")
func _ground():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size=180
	for j in range(-size,size+1):
		for i in range(-size,size+1):
			var p=Vector2(i,j)
			if abs(i)>155:p.x+=sign(i)*(abs(i)-155)*9.2
			if abs(j)>120:p.y+=sign(j)*(abs(j)-120)*5.8
			var y=height(p)
			for hall in halls:
				var dist=(p-hall.center).abs()-hall.half
				y-=.085*(1.-smoothstep(.18,1.6,maxf(dist.x,dist.y)))
			st.add_vertex(Vector3(p.x,y,p.y))
			if i<size and j<size:
				var idx=(j+size)*(2*size+1)+i+size
				var n=idx+2*size+1
				for k in [idx,idx+1,n,n,idx+1,n+1]:st.add_index(k)
	st.generate_normals()
	var surface=MeshInstance3D.new()
	surface.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=_land_material()
	var slots={"lawn":"grass_color","dirt":"brown_mud_leaves_01","road":"asphalt_color","path":"pavers_color","bank":"bank_color","nd":"brown_mud_leaves_01_normal","nr":"asphalt_normal","np":"pavers_normal"}
	for k in slots:mat.set_shader_parameter(k,load("res://assets/"+slots[k]+".jpg"))
	surface.material_override=mat
	add_child(surface)
	var lake=MeshInstance3D.new()
	lake.name="WaterSurface"
	lake.mesh=PlaneMesh.new()
	lake.mesh.size=Vector2(1020,1020)
	lake.position.y=-1.05
	lake.cast_shadow=0
	var wm=ShaderMaterial.new()
	wm.shader=_water_material()
	wm.set_shader_parameter("waves",preload("res://assets/meadow_normal.jpg"))
	lake.material_override=wm
	add_child(lake)
func box(key,pos,span,rot:=0.):
	if not bins.has(key):bins[key]=[]
	bins[key].append(Transform3D(Basis(Vector3.UP,rot).scaled_local(span),pos))
func _finish_boxes():
	for k in bins:
		var mesh=BoxMesh.new()
		batch(mesh,mats[k],bins[k])
func batch(mesh,material,poses):
	if poses.is_empty():return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i])
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=material
	add_child(node)
	return node
func label3(s,pos,scale_size,rot:=0.,col:="e8d7b7"):
	var l=Label3D.new()
	l.font=font
	l.text=s
	l.font_size=96
	l.outline_size=0
	l.pixel_size=scale_size/96.
	l.modulate=Color(col)
	l.position=pos
	l.rotation.y=rot
	l.shaded=true
	add_child(l)
func building(pos:Vector2,width,depth,levels,title,style,angle:=0.,custom_roof:=false):
	var y=height(pos)-.3
	var origin=Vector3(pos.x,y,pos.y)
	var basis=Basis(Vector3.UP,angle)
	var dims=Vector2(width,depth) if abs(sin(angle))<.5 else Vector2(depth,width)
	solid.append(Rect2(pos-dims*.5-Vector2.ONE*.8,dims+Vector2.ONE*1.6))
	var wall="brick" if style==1 else "stone"
	var h=levels*3.75+1.2
	var b=func(key,x,yy,z,sx,sy,sz):
		box(key,origin+basis*Vector3(x,yy,z),Vector3(sx,sy,sz),angle)
	b.call("dark",0,-2,0,width+.6,5.,depth+.6)
	b.call("facade",0,h*.5,0,width,h,depth)
	b.call("frame",0,h+.1,0,width+.44,.36,depth+.44)
	b.call(wall,0,h+.62,0,width+1.,.77,depth+1.)
	# A recessed service deck, parapet caps and modular solar collectors.
	var close_block=abs(pos.x)<145 and abs(pos.y)<115
	if not custom_roof:
		b.call("sill",0,h+1.,0,width-.22,.08,depth-.25)
		for side in [-1.,1.]:
			b.call(wall,0,h+1.27,side*(depth*.5+.25),width+1.,.62,.31)
			b.call("frame",0,h+1.61,side*(depth*.5+.25),width+1.1,.072,.4)
			b.call(wall,side*(width*.5+.25),h+1.27,0,.31,.62,depth+.18)
			b.call("frame",side*(width*.5+.25),h+1.61,0,.4,.072,depth+.2)
		b.call("dark",0,h+1.81,-depth*.2,width*.37,1.61,depth*.31)
		b.call("edge",0,h+2.67,-depth*.2,width*.37+.29,.15,depth*.31+.34)
		var vents=clampi(floori(width*.37/2.3),2,7)
		for j in vents:
			var vx=(j-(vents-1)*.5)*2.2
			b.call("porcelain",vx,h+3.07,-depth*.2,1.85,.72,2.05)
			b.call("frame",vx,h+3.44,-depth*.2,1.48,.039,1.63)
			if close_block:
				for k in [-1,0,1]:
					b.call("edge",vx+k*.36,h+3.475,-depth*.2,.073,.04,1.68)
		if close_block:
			var rows=1 if depth<13.5 else 2
			var unit_length=1.07*floor(width*.315/1.07)
			var stair_x=width*.339*(-1. if pos.x<0. else 1.)
			var stair_z=-depth*.198
			var stair_width=minf(4.35,width*.205)
			b.call(wall,stair_x,h+2.19,stair_z,stair_width,2.38,3.13)
			b.call("edge",stair_x,h+3.465,stair_z,stair_width+.34,.168,3.48)
			b.call("frame",stair_x,h+2.09,stair_z+1.574,1.21,2.11,.087)
			b.call("sill",stair_x,h+2.07,stair_z+1.635,1.06,2.03,.066)
			b.call("porcelain",stair_x,h+3.21,stair_z+1.796,1.45,.095,.59)
			b.call("edge",0,h+1.052,-depth*.402,width*.83,.058,.73)
			b.call("edge",0,h+1.052,depth*.103,.89,.058,depth*.691)
			if style==2:
				var lantern_x=-stair_x
				b.call("frame",lantern_x,h+1.28,stair_z,stair_width+.55,.51,3.81)
				b.call("solar",lantern_x,h+1.6,stair_z,4.28,.21,3.54)
				for i in [-1.,0.,1.]:
					b.call("edge",lantern_x+i*1.07,h+1.728,stair_z,.073,.077,3.65)
			for side in [-1,1]:
				for row in rows:
					var z=depth*.23+(row-(rows-1)*.5)*2.21
					var offset=Vector3(side*width*.238,h+1.37,z)
					var pose=basis*Basis(Vector3.RIGHT,.165)
					if not bins.has("solar"):bins["solar"]=[]
					bins["solar"].append(Transform3D(pose.scaled_local(Vector3(unit_length,.105,1.77)),origin+basis*offset))
					b.call("frame",offset.x,h+1.19,z-.61,unit_length-.24,.38,.089)
					b.call("frame",offset.x,h+1.12,z+.62,unit_length-.24,.23,.085)
	for side in [-1,1]:
		for j in range(levels):
			b.call(wall,0,j*3.75+.69,side*depth*.5,width+.24,1.03,.62)
			b.call("frame",0,j*3.75+1.31,side*(depth*.5+.21),width+.18,.095,.86)
			b.call(wall,side*width*.5,j*3.75+.69,0,.54,1.07,depth+.15)
		for j in range(1+roundi(width/3.3)):
			var x=-width*.5+j*width/roundi(width/3.3)
			if abs(x)<width*.21 and side==1:continue
			b.call(wall,x,h*.5,side*(depth*.5+.28),.54,h,.86)
			b.call("edge",x-.28,h*.5,side*(depth*.5+.65),.095,h,.13)
		for j in range(1+roundi(depth/4.)):
			var z=-depth*.5+j*depth/roundi(depth/4.)
			b.call(wall,side*width*.5,h*.5,z,.83,h,.88)
	var front=depth*.5
	var head=width*.247
	b.call("facade",0,h*.5,front+.5,head*2,h,1.)
	for j in range(1,levels+1):
		b.call("frame",0,3.75*j,front+1.08,head*2-.35,.157,.184)
		b.call("edge",0,3.75*j+.092,front+1.174,head*2-.32,.042,.055)
	b.call(wall,0,h-.18,front+1.3,head*2+2,1.25,3.8)
	for side in [-1,1]:
		b.call(wall,side*head,h*.5,front+1.1,1.55,h,3.4)
		b.call("frame",side*(head-1.),h*.5,front+1.36,.13,h,.2)
		var divisions=maxi(2,roundi(head/1.7))
		for i in range(1,divisions):
			b.call("frame",side*i*head/divisions,h*.5,front+1.06,.096,h,.18)
		b.call("stone",side*(width/2.-1.4),h*.5,front+.37,2.8,h,1.14)
	b.call("stone",0,4.72,front+2,head*2,.64,5.2)
	b.call("lit",0,4.35,front+4.35,head*2-.6,.058,.09)
	if close_block:
		# Recessed double doors, contrasting safety bands and brushed pull handles.
		var doors=1 if head<8. else 2
		var finish="gold" if style==1 else "edge"
		b.call("frame",0,4.75,front+4.62,head*2+.096,.205,.109)
		b.call("wood",0,4.376,front+2.79,head*2-.25,.059,2.79)
		for index in doors:
			var x=(index-(doors-1)*.5)*3.38
			b.call("frame",x,2.14,front+1.28,3.28,3.,.22)
			b.call("facade",x,2.09,front+1.405,3.03,2.78,.14)
			b.call(finish,x,3.66,front+1.405,3.41,.22,.36)
			b.call("lit",x,3.55,front+1.575,2.94,.026,.04)
			b.call("edge",x,.76,front+1.51,3.06,.126,.065)
			b.call("frame",x,2.1,front+1.48,.077,2.78,.078)
			for side in [-1.,1.]:
				b.call("porcelain",x+side*.77,1.94,front+1.494,1.39,.043,.021)
				b.call(finish,x+side*.123,1.85,front+1.622,.041,.85,.046)
				for dy in [-.36,.36]:
					b.call(finish,x+side*.123,1.85+dy,front+1.55,.044,.052,.175)
		for side in [-1.,1.]:
			b.call("frame",side*(head-1.04),2.52,front+4.06,.198,3.69,.198)
			b.call(finish,side*(head-1.04),1.04,front+4.06,.265,.78,.265)
			b.call("lit",side*(head-.66),2.4,front+2.858,.152,1.47,.105)
		for i in range(-2,3):
			b.call("lit",i*head*.347,4.32,front+2.48,.21,.039,.82)
	for i in range(4):
		b.call("stone",0,.1+i*.15,front+3.-i*.38,head*1.81,.22,3.7-i*.49)
	if style==2:
		b.call("stone",width*.34,h*.51,front+.97,5.7,h+1.2,2.)
		label3("图\n书\n馆",origin+basis*Vector3(width*.34,h*.63,front+2.02),2.25,angle,"40332f")
	else:
		label3(title,origin+basis*Vector3(0,h-2.4,front+1.58),1.65,angle)
func _architecture():
	building(Vector2(0,-97),64,18,6,"至 诚 楼",0)
	building(Vector2(-45,-65),46,18,5,"博 学 楼",1)
	building(Vector2(-119,-44),48,20,5,"逸 夫 楼",0,PI/2)
	building(Vector2(122,-52),52,19,9,"天 元 楼",0,-PI/2)
	building(Vector2(-118,52),56,20,5,"明 德 楼",1,PI/2)
	building(Vector2(120,54),48,18,5,"东 岸 书 院",1,-PI/2)
	building(Vector2(-53,86),41,18,6,"厚 德 楼",0,PI)
	for side in [-1,1]:
		for i in range(7):
			var x=i*61-183
			building(Vector2(x,side*(149+rng.randf_range(0,24))),rng.randf_range(33,52),19,rng.randi_range(4,10),"",i%2)
	var art=preload("res://art/ribbon.glb")
	for i in 3:
		var ribbon=art.instantiate()
		add_child(ribbon)
		ribbon.position=at(Vector2(20,-31),.35)
		ribbon.rotation.y=i*PI/3.
	box("stone",at(Vector2(20,-31)),Vector3(9,1.6,7))
	solid.append(Rect2(15.5,-34.5,9,7))

# A one-metre kerbstone follows the grade of the two ground samples at its ends.
func _kerb(a:Vector2,b:Vector2,crosswalk:float):
	var y=.056*smoothstep(6.9,9.1,crosswalk)
	var start=at(a,y-.082)
	var end=at(b,y-.082)
	var x=end-start
	var z=x.normalized().cross(Vector3.UP).normalized()
	var y_axis=z.cross(x.normalized())
	if not bins.has("kerb"):bins["kerb"]=[]
	bins["kerb"].append(Transform3D(Basis(x*.983,y_axis*.18,z*.199),(start+end)*.5))

func _avenues():
	var plant_rng=RandomNumberGenerator.new()
	plant_rng.seed=219
	for sign_side in [-1,1]:
		for col in [-82.,0.,82.]:
			var x=col+sign_side*4.23
			for j in range(-106,106):
				var junction=abs(abs(j+.5)-42.)
				if junction>4.45:_kerb(Vector2(x,j),Vector2(x,j+1),junction)
			for j in [-92,-80,-66,-56,-27,26,55,66,78,89,98]:
				var p=Vector2(col+sign_side*7.65,j)
				if blocked(p,3.2):continue
				var base=at(p)
				# Recessed planters have a continuous stone base extending into the slope.
				box("sill",base+Vector3.UP*.02,Vector3(1.46,.69,4.5))
				box("stone",base+Vector3.UP*.384,Vector3(1.54,.084,4.62))
				box("dark",base+Vector3.UP*.44,Vector3(1.25,.05,4.32))
				for i in 6:
					var v=base+Vector3(plant_rng.randf_range(-.16,.16),.38,-1.79+i*.716)
					var pose=Basis(Vector3.UP,plant_rng.randf_range(0.,TAU)).scaled(Vector3(1.66,plant_rng.randf_range(.71,1.04),1.66))
					_hedge_poses.append(Transform3D(pose,v))
				if (j+int(col))%3==0:
					var b=base+Vector3(.63*-sign_side,0,0)
					box("frame",b+Vector3.UP*1.49,Vector3(.075,2.31,.12))
					box("blue",b+Vector3.UP*2.61,Vector3(.126,1.13,.85))
					box("porcelain",b+Vector3.UP*2.86,Vector3(.139,.19,.64))
					box("ochre",b+Vector3.UP*2.52,Vector3(.139,.12,.64))
		for row in [-42.,42.]:
			var z=row+sign_side*4.23
			for j in range(-143,143):
				var side=min(abs(j+.5),abs(abs(j+.5)-82.))
				if side>4.45:_kerb(Vector2(j,z),Vector2(j+1,z),side)
	# Awnings and freestanding wayfinding panels, turned towards the pedestrian path.
	for i in [-1,1]:
		for j in [-1,1]:
			var p=Vector2(i*11.8,j*49.5)
			var origin=at(p)
			for k in [-1,1]:
				box("frame",origin+Vector3(k*2.,1.18,0),Vector3(.095,2.97,.1))
				box("edge",origin+Vector3(k*2.,2.64,0),Vector3(.102,.084,2.07))
			box("frame",origin+Vector3(0,2.7,0),Vector3(4.74,.14,2.18))
			box("wood",origin+Vector3(0,2.59,0),Vector3(4.52,.083,1.98))
			box("lit",origin+Vector3(0,2.54,-j*.86),Vector3(4.2,.035,.042))
			box("glass",origin+Vector3(0,1.54,.14*j),Vector3(3.92,1.86,.065))
			box("blue",origin+Vector3(1.22,1.53,-.04*j),Vector3(1.14,1.71,.112))
			for line in 6:
				box("porcelain",origin+Vector3(1.22,1.89-line*.143,-.104*j),Vector3(.84,.032,.012))
			box("ochre",origin+Vector3(1.22,2.2,-.104*j),Vector3(.91,.165,.014))
			# A two-sided route diagram is visible from the lawn and the street.
			box("blue",origin+Vector3(0,1.54,.19*j),Vector3(3.86,1.78,.05))
			box("ochre",origin+Vector3(-1.59,1.54,.225*j),Vector3(.62,1.78,.024))
			box("edge",origin+Vector3(.32,1.39,.225*j),Vector3(2.52,.023,.031))
			for k in range(6):
				box("lit",origin+Vector3(-.85+k*.47,1.39,.246*j),Vector3(.062,.062,.022))
			var rot=0. if j==1 else PI
			label3("暮 澜    /    MU LAN",origin+Vector3(.32,1.9,.254*j),.198,rot,"f1ead9")
			for post in [-1,1]:
				box("frame",origin+Vector3(-.5+post*.92,.14,-.35*j),Vector3(.12,.77,.37))
			box("wood",origin+Vector3(-.5,.545,-.35*j),Vector3(2.48,.11,.48))

func _verges():
	# Instanced roadside grass, culled per patch beyond the player.
	var scatter=RandomNumberGenerator.new()
	scatter.seed=718
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var a=scatter.randf_range(0,TAU)
		var d=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))*scatter.randf_range(.006,.015)
		var foot=d*scatter.randf_range(0.,.18)-Vector3.UP*.048
		st.set_color(Color("33421d"))
		st.set_normal(Vector3.UP)
		st.add_vertex(foot-side)
		st.add_vertex(foot+side)
		st.set_color(Color("8a9542"))
		st.add_vertex(foot+Vector3.UP*scatter.randf_range(.14,.25)+d*scatter.randf_range(.01,.09))
	var mesh=st.commit()
	var mat=simple("a29e72",0.,.96)
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var cells={}
	for i in 13500:
		var p=Vector2(scatter.randf_range(-135.,135.),scatter.randf_range(-94.,94.))
		var d=min(abs(p.x),abs(abs(p.x)-82.),abs(abs(p.y)-42.))
		if d<6.77 or d>19. or height(p)<-.62 or inside(p)!=null:continue
		var key=Vector2i(floor(p.x/54.),floor(p.y/54.))
		if not cells.has(key):cells[key]=[]
		cells[key].append(Transform3D(Basis(Vector3.UP,scatter.randf_range(0,TAU)).scaled(Vector3.ONE*scatter.randf_range(.67,1.26)),at(p)))
	for key in cells:
		var strip=batch(mesh,mat,cells[key])
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.visibility_range_end=69.
		strip.visibility_range_end_margin=9.

func _river_grasses():
	var scatter=RandomNumberGenerator.new()
	scatter.seed=773
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a=scatter.randf_range(0,TAU)
		var d=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))*scatter.randf_range(.012,.034)
		var root=d*scatter.randf_range(.02,.29)-Vector3.UP*.23
		var tip=root+Vector3.UP*scatter.randf_range(.63,1.14)+d*scatter.randf_range(.14,.49)
		var mid=root.lerp(tip,.59)+Vector3.UP*.105-d*.12
		for v in [root-side,root+side,mid-side,mid-side,root+side,mid+side,mid-side,mid+side,tip]:
			st.set_color(Color("6b642a").lerp(Color("c6b359"),clampf(v.y,0,1)))
			st.add_vertex(v)
	st.generate_normals()
	var reed=st.commit()
	var straw=simple("9c996b",0.,.87)
	straw.vertex_color_use_as_albedo=true
	straw.cull_mode=BaseMaterial3D.CULL_DISABLED
	var poses=[]
	for i in 1650:
		var x=scatter.randf_range(-158.,158.)
		if min(abs(x),abs(abs(x)-82.))<11.:continue
		var dir=-1 if i%2==0 else 1
		if sin(.43*x)+sin(.117*x+dir*3.)<.3:continue
		var p=Vector2(x,4.1*sin(x*.052)+2.4*sin(.095*x)+dir*scatter.randf_range(16.7,19.8))
		var b=Basis(Vector3.UP,scatter.randf_range(0,TAU)).scaled(Vector3.ONE*scatter.randf_range(.52,1.54))
		poses.append(Transform3D(b,at(p,-.066)))
	batch(reed,straw,poses)

func _furniture():
	_river_grasses()
	_verges()
	for col in [-82,0,82]:
		for s in [-1,1]:
			for i in range(-9,10):
				var p=Vector2(col+s*6.34,i*2)
				box("stone",at(p,.32),Vector3(.37,.95,.4))
				box("edge",at(p,.87),Vector3(.5,.19,.49))
				if i<9:
					for y in [.32,.71]:
						box("frame",at(p+Vector2(0,1),y),Vector3(.094,.09,2.))
			for i in [-4,-3,-2,-1,1,2,3,4]:
				var p=Vector2(col+s*5.6,19.5*i)
				lamp(p)
	for z in [-42,42]:
		for x in range(-135,135,15):
			if abs(x)<8 or abs(abs(x)-82)<9:continue
			var p=Vector2(x,z-sign(z)*5.7)
			lamp(p)
			var seat=Vector2(x+3,z-sign(z)*6.8)
			for j in 4:box("wood",at(seat,.51)+Vector3(0,0,j*.15),Vector3(2.45,.085,.128))
			for j in 3:box("wood",at(seat,.7+j*.15)+Vector3(0,0,.5),Vector3(2.45,.115,.07))
			for s in [-1,1]:
				var ground=height(seat+Vector2(s,.23))-.11
				var seat_top=height(seat)+.5
				var span=maxf(.15,seat_top-ground)
				box("frame",Vector3(seat.x+s,seat_top-span*.5,seat.y+.23),Vector3(.1,span,.55))
				box("frame",at(seat,.64)+Vector3(s,.0,.51),Vector3(.07,.87,.06))
	_place_flags(SITES)
func _place_flags(sites):
	for i in sites.size():
		var p=sites[i]
		var base=at(p)
		box("frame",base+Vector3.UP*4.,Vector3(.104,8.,.104))
		box("gold",base+Vector3.UP*8.,Vector3(.19,.26,.19))
		var flag=MeshInstance3D.new()
		flag.mesh=PlaneMesh.new()
		flag.mesh.orientation=PlaneMesh.FACE_Z
		flag.mesh.size=Vector2(3.2,1.94)
		flag.mesh.subdivide_width=28
		flag.mesh.subdivide_depth=13
		flag.position=base+Vector3(1.6,6.78,0)
		var m=ShaderMaterial.new()
		m.shader=preload("res://art/flag.gdshader")
		m.set_shader_parameter("color",TEAM[2])
		flag.material_override=m
		add_child(flag)
		flags.append(m)
		for j in 36:
			var a=TAU*j/36
			var q=p+Vector2(sin(a),cos(a))*10.
			box("gold",at(q,.024),Vector3(.92,.052,.105),a)
		for a in [-1,1]:
			box("frame",base+Vector3(.44*a,.32,0),Vector3(.57,.62,.84))
			box("lit",base+Vector3(.44*a,.45,.423),Vector3(.47,.063,.013))
func lamp(p):
	var base=at(p)
	box("frame",base+Vector3.UP*2.58,Vector3(.105,5.35,.105))
	box("frame",base+Vector3.UP*.34,Vector3(.24,.8,.24))
	box("frame",base+Vector3(0,5.29,.51),Vector3(.27,.16,1.27))
	box("lit",base+Vector3(0,5.19,.79),Vector3(.22,.059,.65))
func _vegetation():
	var bark=simple("958578")
	bark.albedo_texture=preload("res://assets/bark_Color.jpg")
	bark.normal_enabled=true
	bark.normal_texture=preload("res://assets/bark_NormalGL.jpg")
	var sets=[[],[],[],_hedge_poses.duplicate(),[]]
	for i in 2850:
		var p=Vector2(rng.randf_range(-255,255),rng.randf_range(-188,188))
		var side=min(abs(p.x),abs(abs(p.x)-82.))
		if side<9.35 or abs(abs(p.y)-42.)<8. or height(p)<-.5 or near_hall(p):continue
		var ok=true
		for r in solid:
			if r.grow(3.5).has_point(p):ok=false;break
		if not ok:continue
		var kind=rng.randi_range(0,4)
		if p.length()<142 and kind!=3 and rng.randf()<.61:continue
		var h=rng.randf_range(6.3,13.) if kind!=3 else rng.randf_range(.75,2.2)
		sets[kind].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*h),at(p,-.1)))
	for s in [-1,1]:
		for i in range(-12,13):
			var x=i*10+2.
			if abs(x)<9 or abs(abs(x)-82)<9:continue
			var p=Vector2(x,s*33.)
			sets[0 if s==1 else 1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(7.,10.)),at(p,-.1)))
	for j in [-1,1]:
		for i in [-1,1]:
			for col in [-82.,0.,82.]:
				for row in [22.,31.,53.,62.,71.,84.,95.]:
					var p=Vector2(col+i*9.6,row*j)
					if blocked(p,2.6) or near_hall(p):continue
					var h=rng.randf_range(6.6,9.8)
					sets[0 if j>0 else 2].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*h),at(p,-.08)))
	_tree_batches(sets,bark)
func near_hall(p):
	for hall in halls:
		if hall.bounds.grow(3.6).has_point(p):return true
	return false
func _tree_batches(sets,bark):
	for i in 5:
		var kind=["ash","oak","aspen","bush","pine"][i]
		var obj=load("res://assets/"+kind+".glb").instantiate()
		var leaf=ShaderMaterial.new()
		leaf.shader=preload("res://art/leaf.gdshader")
		leaf.set_shader_parameter("tex",load("res://assets/"+("ash" if i==3 else kind)+".png"))
		for piece in obj.find_children("*","MeshInstance3D",true,false):
			var part=bark if str(piece.name).begins_with("branch") else leaf
			var cells={}
			for pose in sets[i]:
				var cell=Vector2i(floor(pose.origin.x/86.),floor(pose.origin.z/86.))
				if not cells.has(cell):cells[cell]=[]
				cells[cell].append(pose*piece.transform)
			for cell in cells:batch(piece.mesh,part,cells[cell])
		obj.free()
func _grid():
	navigation.region=Rect2i(-70,-52,141,105)
	navigation.cell_size=Vector2(2,2)
	navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for x in range(-70,71):
		for z in range(-52,53):
			var p=Vector2(x*2,z*2)
			if height(p)<-.8 or blocked(p,1.0):navigation.set_point_solid(Vector2i(x,z))
func route(start:Vector2,end:Vector2):
	var a=Vector2i((start/2.).round())
	var b=Vector2i((end/2.).round())
	return navigation.get_point_path(a,b)
