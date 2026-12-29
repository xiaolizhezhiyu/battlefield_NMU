extends Node3D
## Campus walking tour, photography and running events. Coordinates are metres in the map's XZ plane.
const MODEL = preload("res://map/nmu-jiangning-v2.glb")
const WATER = preload("res://scripts/river.gd")
const SKIN = preload("res://scripts/campus_materials.gd")
const PLANTS = preload("res://scripts/landscape.gd")
const CELL := 24.0
const REFLECT := 1 << 18
var spots: Array[Dictionary] = []
var _barriers := {}
var _levels := {}
var _perimeter := PackedVector2Array()
var _batches := {}
var _walks := []
var _obstacles := []
var garden := []
var peripheral_trees := []
var _materials := {}
var _font := SystemFont.new()

func _init() -> void:
	_view("图书馆", Vector2(19,-14), Vector3(19,10,-61))
	_view("至诚楼", Vector2(-166,76), Vector3(-230,8.5,75))
	_view("天元湖", Vector2(97,77), Vector3(48,1.2,64))
	_view("天元楼", Vector2(16,314), Vector3(-108,26,293))
	_view("博学楼", Vector2(-13,181.5), Vector3(-49,7.5,182.25))
	_view("逸夫楼", Vector2(-11,103.25), Vector3(-49.32,7.7,103.45))

func _view(title:String, p:Vector2, target:Vector3) -> void:
	spots.append({"name":title,"pos":p,"yaw":atan2(p.x-target.x,p.y-target.z),"target":target})

func _ready() -> void:
	var map := MODEL.instantiate()
	map.name = "Map"
	add_child(map)
	var river := WATER.new()
	river.name = "River"
	add_child(river)
	var skin := SKIN.new()
	skin.name = "CampusMaterials"
	add_child(skin)
	# Only intersect projected footprint and terrain triangles in the current cell.
	for mesh: MeshInstance3D in map.find_children("*","MeshInstance3D",true,false):
		var label := String(mesh.name)
		if label.ends_with("_glazing") or label.begins_with("library_corner"):
			_index(mesh,true)
		elif label.begins_with("paving") or label.begins_with("sport_"):
			_index(mesh,false)
	_index(river.get_node("Bed"),false,true)
	# Preserve concave perimeter corners from the source footprint.
	_perimeter = PackedVector2Array([Vector2(349.35,-117.45),Vector2(172.97,-335.24),Vector2(-53.71,-627.73),Vector2(-271.75,-510.64),Vector2(-543.92,-11.38),Vector2(-98.59,432.4),Vector2(-80.,422.5),Vector2(135.1,615.5),Vector2(249.6,500.6),Vector2(276.1,482.4),Vector2(302.1,471.1),Vector2(354.9,453.9),Vector2(310.8,385.9),Vector2(272.6,318.2),Vector2(261.9,281.7),Vector2(498.4,275.4),Vector2(501.6,305.3),Vector2(557.9,303.4),Vector2(602.4,206.6),Vector2(406.,-43.6)])
	_city_backdrop()
	_architecture()
	_flush()
	var park := PLANTS.new()
	park.name = "Landscape"
	add_child(park)

func _index(obj:MeshInstance3D, solid:bool, bed:=false) -> void:
	var faces := (global_transform.affine_inverse()*obj.global_transform)*obj.mesh.get_faces()
	var table := _barriers if solid else _levels
	for i in range(0,faces.size(),3):
		var a := faces[i]
		var b := faces[i+1]
		var c := faces[i+2]
		if not bed and (a.y<0.025 or absf(a.y-b.y)>.01 or absf(a.y-c.y)>.01):
			continue
		var x := Vector2(a.x,a.z)
		var y := Vector2(b.x,b.z)
		var z := Vector2(c.x,c.z)
		var twice := (y-x).cross(z-x)
		if absf(twice)<0.0001:
			continue
		var lo := Vector2i(((x.min(y).min(z)-Vector2.ONE)/CELL).floor())
		var hi := Vector2i(((x.max(y).max(z)+Vector2.ONE)/CELL).floor())
		var tri := [x,y,z,a.y,(b.y-a.y)/twice,(c.y-a.y)/twice]
		for u in range(lo.x,hi.x+1):
			for v in range(lo.y,hi.y+1):
				var key := Vector2i(u,v)
				if not table.has(key):table[key]=[]
				table[key].append(tri)

func height(p:Vector2) -> float:
	for lane in _walks:
		var v:Vector3 = lane[0]*Vector3(p.x,0.,p.y)
		if absf(v.x)<lane[1] and v.z>=0. and v.z<=lane[2]:return .16
	for t in _levels.get(Vector2i((p/CELL).floor()),[]):
		if Geometry2D.point_is_inside_triangle(p,t[0],t[1],t[2]):
			var local:Vector2 = p-t[0]
			return t[3]+local.cross(t[2]-t[0])*t[4]+(t[1]-t[0]).cross(local)*t[5]
	return 0.0

func blocked(p:Vector2) -> bool:
	if _perimeter.size()>2 and not Geometry2D.is_point_in_polygon(p,_perimeter):
		return true
	for obstacle in _obstacles:
		var q:Vector3 = obstacle[0]*Vector3(p.x,0,p.y)
		if absf(q.x)<obstacle[1] and absf(q.z)<obstacle[2]:return true
	for t in _barriers.get(Vector2i((p/CELL).floor()),[]):
		if Geometry2D.point_is_inside_triangle(p,t[0],t[1],t[2]):
			return true
		for i in 3:
			if Geometry2D.get_closest_point_to_segment(p,t[i],t[(i+1)%3]).distance_squared_to(p)<.68:
				return true
	return false

func at(p:Vector2,off:=0.0) -> Vector3:
	return Vector3(p.x,height(p)+off,p.y)

func clear_view(p:Vector2, crown:float) -> bool:
	for walk in _walks:
		var q:Vector3 = walk[0]*Vector3(p.x,0.,p.y)
		if absf(q.x)<walk[1]+.72+crown*.17 and q.z>=-1. and q.z<=walk[2]+1.:
			return true
	var lettering := Geometry2D.get_closest_point_to_segment(p,Vector2(19.,-14.),Vector2(42.8,-59.))
	if p.distance_to(lettering) < crown*.33+2.:
		return true
	for spot in spots:
		var aim:Vector3 = spot.target
		var goal := Vector2(aim.x,aim.z)
		var nearest := Geometry2D.get_closest_point_to_segment(p,spot.pos,goal)
		if p.distance_to(nearest) < 2.1+crown*.33:
			return true
	return false

func _mat(color:String,metal:=0.,rough:=.72) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.metallic=metal
	mat.roughness=rough
	return mat

func _box(surface:String,anchor:Transform3D,p:Vector3,size:Vector3) -> void:
	if not _batches.has(surface):_batches[surface]=[]
	_batches[surface].append(anchor*Transform3D(Basis.from_scale(size),p))

func _flush() -> void:
	for key in _batches:
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=_batches[key].size()
		for i in mm.instance_count:mm.set_instance_transform(i,_batches[key][i])
		var parts := MultiMeshInstance3D.new()
		parts.name="Tour_"+key
		parts.multimesh=mm
		parts.material_override=_materials[key]
		parts.layers|=REFLECT
		add_child(parts)
	_batches.clear()

func _letters(text:String,anchor:Transform3D,offset:Vector3,size:float,key:="bronze") -> void:
	if key=="bronze":
		# The enclosed Chinese library inscription has compound contours.
		# Stack raised faces so the system font retains all counters.
		for j in 3:
			var face:=Label3D.new()
			face.font=_font
			face.text=text
			face.font_size=120
			face.outline_size=0
			face.pixel_size=size/120.
			face.modulate=Color("302317") if j<2 else Color("553428")
			face.transform=anchor*Transform3D(Basis.IDENTITY,offset+Vector3(0,0,j*.038))
			face.layers|=REFLECT
			add_child(face)
		return
	var letters:=TextMesh.new()
	letters.font=_font
	letters.text=text
	letters.font_size=96
	letters.pixel_size=size/96.
	letters.depth=.105
	letters.curve_step=.7
	var signboard:=MeshInstance3D.new()
	signboard.mesh=letters
	signboard.transform=anchor*Transform3D(Basis.IDENTITY,offset)
	signboard.material_override=_materials[key]
	signboard.layers|=REFLECT
	add_child(signboard)

func _facade(center:Vector3,yaw:float,width:float,h:float,title:String) -> void:
	var root:=Transform3D(Basis(Vector3.UP,yaw),center)
	_obstacles.append([root.affine_inverse(),width*.5+.24,1.34])
	_box("glass",root,Vector3(0,h*.5,.53),Vector3(width,h,.74))
	_box("stone",root,Vector3(0,h-.28,1.12),Vector3(width+1.9,.95,2.8))
	_box("stone",root,Vector3(0,4.5,1.49),Vector3(width+1.7,.55,3.64))
	_box("trim",root,Vector3(0,4.29,3.35),Vector3(width+1.78,.15,.16))
	_box("lit",root,Vector3(0,4.19,3.2),Vector3(width+.74,.037,.065))
	for side in [-1,1]:
		_box("stone",root,Vector3(side*(width*.5+.25),h*.5,1.04),Vector3(1.32,h,2.25))
		_box("trim",root,Vector3(side*(width*.5-.51),h*.5,1.03),Vector3(.17,h,1.52))
	for j in range(1,ceili(h/2.0)):
		_box("frame",root,Vector3(0,j*2.,.963),Vector3(width,.082,.13))
	var panels := ceili(width/1.42)
	for i in range(1,panels):
		var x := (float(i)/panels-.5)*width
		_box("frame",root,Vector3(x,h*.5,.98),Vector3(.085,h,.15))
		if abs(x)<width*.3:
			_box("bronze",root,Vector3(x+.13,1.28,1.11),Vector3(.033,.89,.056))
	if title!="":
		_letters(title,root,Vector3(0,6.35,1.23),1.32,"gold")

func _walk(center:Vector3,yaw:float,width:float,length:float) -> void:
	var tr := Transform3D(Basis(Vector3.UP,yaw),center)
	_walks.append([tr.affine_inverse(),width*.5,length])
	_box("paving",tr,Vector3(0,.015,length*.5),Vector3(width,.29,length))
	for s in [-1,1]:
		_box("trim",tr,Vector3(s*(width*.5-.41),.159,length*.5),Vector3(.098,.012,length))
		_box("stone",tr,Vector3(s*width*.5,.11,length*.5),Vector3(.18,.18,length))
		for i in range(6,int(length-1),9):
			var x:float=s*(width*.5+.49)
			_box("frame",tr,Vector3(x,.41,i),Vector3(.19,.82,.19))
			_box("lit",tr,Vector3(x,.79,i),Vector3(.22,.13,.22))
			_box("trim",tr,Vector3(x,.87,i),Vector3(.24,.044,.24))

# Extra facade and garden details are visual interpretations of the lakeside
# teaching blocks. All offsets are local to the entrance, in metres.
func _teaching_court(center:Vector3,yifu:bool) -> void:
	var axis:=Transform3D(Basis(Vector3.UP,1.576),center)
	var accent:="mint" if yifu else "clay"
	# Deep piers and thin slatted sunshades frame the central entrance.
	for s in [-1,1]:
		var x:float=s*6.68
		_box("stone",axis,Vector3(x,8.15,1.29),Vector3(1.42,16.3,2.78))
		_box(accent,axis,Vector3(x,9.64,2.69),Vector3(.47,12.68,.074))
		_box("trim",axis,Vector3(x,16.34,1.28),Vector3(1.61,.14,2.96))
		for j in 3:
			_box("edge",axis,Vector3(x+s*(.84+j*.25),7.51,1.05),Vector3(.11,14.64,1.42))
		_box("stone",axis,Vector3(s*4.98,2.17,3.04),Vector3(.35,4.31,.47))
		_box("frame",axis,Vector3(s*4.98,.44,3.04),Vector3(.48,.88,.55))
		var pillar:=axis.translated_local(Vector3(s*4.98,0.,3.04))
		_obstacles.append([pillar.affine_inverse(),.47,.54])
	# The asymmetrical wings are separate extruded volumes in the source model.
	for spec in [[-15.8,15.5,4],[19.55,24.65,5]]:
		var offset:float=spec[0]
		var span:float=spec[1]
		var floors:int=spec[2]
		for j in floors:
			# Only the north classroom wing continues above the atrium roof.
			if j==4:
				offset=22.95
				span=17.63
			var y:=j*3.7+1.08
			_box("trim",axis,Vector3(offset,y,.26),Vector3(span,.115,.95))
			_box("edge",axis,Vector3(offset,y+.11,.705),Vector3(span,.149,.086))
		_box("edge",axis,Vector3(offset,3.7*floors+.34,.42),Vector3(span,.26,1.38))
		_box("frame",axis,Vector3(offset,3.7*floors+.17,1.),Vector3(span,.073,.16))
	for j in 17:
		var z:=.5 if yifu else .22
		_box("edge",axis,Vector3(-5.6+j*.7,14.51,1.59),Vector3(.12,.54,2.82+z))
	# Street furniture and compact border planting, outside the walking corridor.
	var rng:=RandomNumberGenerator.new()
	rng.seed=385 if yifu else 105
	for side in [-1,1]:
		for z in [10.5,20.7,31.2]:
			var t:=axis.translated_local(Vector3(side*5.49,0.,z))
			_box("paving",t,Vector3(0.,.055,0.),Vector3(3.63,.11,3.8))
			for i in 5:
				_box("wood",t,Vector3(side*(.19+i*.128),.61,0.),Vector3(.11,.07,2.54))
			for i in 3:
				_box("wood",t,Vector3(side*.78,.79+i*.14,0.),Vector3(.075,.116,2.54))
			for k in [-1,1]:
				_box("frame",t,Vector3(side*.43,.34,k*1.),Vector3(.58,.51,.094))
				_box("frame",t,Vector3(side*.82,.84,k*1.),Vector3(.086,.58,.095))
			_obstacles.append([t.translated_local(Vector3(side*.45,0,0)).affine_inverse(),.67,1.51])
			var tree:=axis*Vector3(side*rng.randf_range(8.3,9.6),0.,z+2.8)
			garden.append([1 if yifu else 0,tree.x,tree.z,rng.randf_range(6.1,8.9),rng.randf()*TAU])
			var bed:=axis.translated_local(Vector3(side*5.25,0.,z+4.4))
			_box("stone",bed,Vector3(0.,.18,0.),Vector3(1.78,.36,4.14))
			_box("trim",bed,Vector3(0.,.368,0.),Vector3(1.84,.038,4.2))
			_obstacles.append([bed.affine_inverse(),1.16,2.36])
			for n in 9:
				var shrub:=bed*Vector3(rng.randf_range(-.43,.43),0.,-1.63+n*.405)
				garden.append([3,shrub.x,shrub.z,rng.randf_range(.97,1.39),rng.randf()*TAU,.33])

func _architecture() -> void:
	_font.font_names=PackedStringArray(["Microsoft YaHei","SimHei","Noto Sans CJK SC"])
	_font.font_weight=700
	_materials={"bronze":_mat("503e2f",.5,.38),"gold":_mat("dfb474",.35,.41),"frame":_mat("22313b",.52,.32),"trim":_mat("7d7464",.57,.4),"lit":_mat("fcdca2")}
	_materials["mint"]=_mat("36736c",.53,.31)
	_materials["clay"]=_mat("885239",.46,.42)
	_materials["edge"]=_mat("b8b1a1",.22,.48)
	_materials["wood"]=_mat("94613b",.05,.62)
	_materials.lit.emission_enabled=true
	_materials.lit.emission=Color("ffcd7f")
	_materials.lit.emission_energy_multiplier=2.25
	for key in ["stone","glass"]:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://materials/exterior.gdshader")
		mat.set_shader_parameter("base_tint",Color("d9c6ae") if key=="stone" else Color("4a686f"))
		mat.set_shader_parameter("glazed",key=="glass")
		mat.set_shader_parameter("stone_scale",.78)
		mat.set_shader_parameter("stone_surface",preload("res://assets/concrete_wall_004.jpg"))
		mat.set_shader_parameter("stone_relief",preload("res://assets/concrete_wall_004_normal.jpg"))
		_materials[key]=mat
	var tiles:=ShaderMaterial.new()
	tiles.shader=preload("res://art/walls.gdshader")
	tiles.set_shader_parameter("tex",preload("res://assets/pavers_color.jpg"))
	tiles.set_shader_parameter("relief",preload("res://assets/pavers_normal.jpg"))
	tiles.set_shader_parameter("scale_uv",3.25)
	tiles.set_shader_parameter("tint",Vector3(1.45,1.56,1.57))
	_materials["paving"]=tiles
	_walk(Vector3(19,0,-61.),.0208,9.7,51.)
	_walk(Vector3(-231.66,0,75.4),1.578,10.4,72.)
	_walk(Vector3(-48.85,0,182.25),1.576,7.2,53.)
	_walk(Vector3(-49.32,0,103.45),1.576,7.2,53.)
	_facade(Vector3(19,0,-61.0),.0208,23.,20.25,"")
	var library:=Transform3D(Basis(Vector3.UP,.0208),Vector3(19,0,-61.))
	_box("stone",library,Vector3(23.8,11.28,1.0),Vector3(6.7,22.56,2.87))
	for i in 3:_letters("图书馆"[i],library,Vector3(23.8,16.3-i*3.74,2.55),2.34)
	for i in range(4):
		_box("trim",library,Vector3(20.45+i*.116,11.22,2.49),Vector3(.047,22.29,.12))
	_facade(Vector3(-231.66,0,75.4),1.578,28.7,14.95,"至 诚 楼")
	_facade(Vector3(-48.85,0,182.25),1.576,12.1,13.95,"博 学 楼")
	_facade(Vector3(-49.32,0,103.45),1.576,12.1,13.95,"逸 夫 楼")
	_teaching_court(Vector3(-49.32,0,103.45),true)
	_teaching_court(Vector3(-48.85,0,182.25),false)
	var tower:=Transform3D(Basis(Vector3.UP,.752),Vector3(-96.8,0,311.75))
	_box("frame",tower,Vector3(0,56.1,1.65),Vector3(19.85,4.98,1.3))
	_letters("天 元 楼",tower,Vector3(0,56.1,2.41),2.65,"gold")
	for i in range(-6,7):
		_box("trim",tower,Vector3(i*1.43,60.61,1.28),Vector3(.133,3.68,.68))
	# The original generated trees are aligned to the path edges. Choose spaced
	# visual lamps only on paved margins, keeping each principal vista clear.
	var lamps:Array[Vector2]=[]
	var contours=JSON.parse_string(FileAccess.get_file_as_string("res://assets/planting.json"))
	for item in contours:
		if int(item[0])==3:continue
		var p:=Vector2(item[1],item[2])
		if absf(p.x)>370. or absf(p.y)>440.:continue
		var near:=false
		for k in lamps:
			if k.distance_squared_to(p)<27.*27.:
				near=true
				break
		if near:continue
		for side in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			var q:Vector2=p+side*3.17
			if absf(height(q)-.12)>.01 or blocked(q) or clear_view(q,6.):continue
			lamps.append(q)
			var axis:=Transform3D(Basis(Vector3.UP,atan2(side.x,side.y)),at(q))
			_box("frame",axis,Vector3(0,2.59,0),Vector3(.113,5.18,.113))
			_box("trim",axis,Vector3(0,.35,0),Vector3(.221,.7,.221))
			_box("frame",axis,Vector3(0,5.18,.49),Vector3(.26,.127,1.22))
			_box("lit",axis,Vector3(0,5.1,.75),Vector3(.203,.044,.672))
			break

# An artistic, non-navigable skyline. No street addresses or outside locations
# are inferred from the campus source. Background grade stays below the riverbed.
func _city_backdrop() -> void:
	var ground:=SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width:=128
	for j in range(-width,width+1):
		for i in range(-width,width+1):
			var p:=Vector2(i*24.,j*24.)
			var hills:=smoothstep(1325.,2050.,p.length())
			var ridge:=94.+49.*sin(p.x*.007+p.y*.002)+41.*cos(p.y*.012)+18.*cos(p.x*.023+p.y*.016)
			ground.add_vertex(Vector3(p.x,-3.72+hills*ridge,p.y))
			if i==width or j==width:continue
			var k:=(j+width)*(2*width+1)+i+width
			var next:=k+width*2+1
			for v in [k,k+1,next,next,k+1,next+1]:ground.add_index(v)
	ground.generate_normals()
	var plane:=MeshInstance3D.new()
	plane.name="JiangningHorizon"
	plane.mesh=ground.commit()
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grass:=ShaderMaterial.new()
	grass.shader=preload("res://art/city_ground.gdshader")
	plane.material_override=grass
	add_child(plane)
	var rng:=RandomNumberGenerator.new()
	rng.seed=40312
	var shapes:Array[Transform3D]=[]
	var tints:Array[Color]=[]
	var envelope:PackedVector2Array=Geometry2D.offset_polygon(_perimeter,82.)[0]
	var palette:=[Color("afaca1"),Color("9ca39e"),Color("acab9d"),Color("ada08e"),Color("ac9a87"),Color("909e9f")]
	var orient:=Basis(Vector3.UP,.15)
	for row in range(-9,10):
		for col in range(-8,9):
			var origin:=Vector2(col*182.,row*155.)
			if origin.length()>1435.:continue
			var scheme:=rng.randi_range(0,4)
			var tone:Color=palette[rng.randi_range(0,palette.size()-1)]
			var base:=rng.randf_range(10.,25.) if scheme<3 else rng.randf_range(26.,53.)
			for x in [-1,0,1]:
				for z in [-1,0,1]:
					var p:Vector2=(origin+Vector2(x*51.+rng.randf_range(-2.6,2.6),z*40.+rng.randf_range(-3.5,3.5))).rotated(-.15)
					if Geometry2D.is_point_in_polygon(p,envelope):continue
					if scheme==0 or rng.randf()>.86:
						for n in range(11):
							var v:=p+Vector2(rng.randf_range(-17.,17.),rng.randf_range(-16.,16.))
							peripheral_trees.append(Vector3(v.x,rng.randf_range(5.7,13.),v.y))
						continue
					var h:=base*rng.randf_range(.78,1.28)
					var size:=Vector3(rng.randf_range(27.,39.),h,rng.randf_range(15.,26.))
					if scheme==4:size=Vector3(size.z,h,size.x*.79)
					var center:=Vector3(p.x,h*.5-4.,p.y)
					shapes.append(Transform3D(orient.scaled_local(size),center))
					tints.append(tone)
					shapes.append(Transform3D(orient.scaled_local(Vector3(size.x*.37,2.3,size.z*.6)),center+Vector3.UP*(h*.5+.94)))
					tints.append(tone.darkened(.24))
			for sign_x in [-1,1]:
				for k in 9:
					var p:Vector2=(origin+Vector2(sign_x*76.,k*14.-56.)).rotated(-.15)
					if not Geometry2D.is_point_in_polygon(p,envelope):
						peripheral_trees.append(Vector3(p.x,rng.randf_range(6.,10.),p.y))
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=BoxMesh.new()
	mm.instance_count=shapes.size()
	for i in shapes.size():
		mm.set_instance_transform(i,shapes[i])
		mm.set_instance_color(i,tints[i].srgb_to_linear())
	var city:=MultiMeshInstance3D.new()
	city.name="DistantCity"
	city.multimesh=mm
	city.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://art/city_blocks.gdshader")
	city.material_override=shader
	city.layers|=REFLECT
	add_child(city)
	_verge()

func _verge()->void:
	var curb:=SurfaceTool.new()
	curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides:Array[Vector2]=[]
	var n:=_perimeter.size()
	var clockwise:=Geometry2D.is_polygon_clockwise(_perimeter)
	for i in n:
		var here:=_perimeter[i]
		var prev:Vector2=(here-_perimeter[(i+n-1)%n]).normalized()
		var next:Vector2=(_perimeter[(i+1)%n]-here).normalized()
		var normal:Vector2=(prev+next).normalized().orthogonal()*( -1. if clockwise else 1.)
		if Geometry2D.is_point_in_polygon(here+normal*.1,_perimeter):normal=-normal
		sides.append(normal/maxf(.58,absf(normal.dot(prev.orthogonal()))))
	var cross_section:=[[.0,-.045],[5.,-.12],[10.,-.33],[11.,-.36],[28.,-.59],[29.,-.55],[35.,-.85],[50.,-3.78]]
	var shade:=[Color("69784d"),Color("b1a994"),Color("b6ae9b"),Color("494e51"),Color("b8b09a"),Color("939482"),Color("63754b")]
	for i in n:
		var j:=(i+1)%n
		var a:=_perimeter[i]
		var b:=_perimeter[j]
		for m in shade.size():
			for corner in [0,1,2,2,1,3]:
				var v:int=i if corner%2==0 else j
				var dist:Array=cross_section[m+(1 if corner>1 else 0)]
				var pt:Vector2=_perimeter[v]+sides[v]*dist[0]
				curb.set_color(shade[m].srgb_to_linear())
				curb.set_normal(Vector3.UP)
				curb.add_vertex(Vector3(pt.x,dist[1],pt.y))
		for k in range(3,int(a.distance_to(b)),11):
			var frac:=float(k)/a.distance_to(b)
			var tree:=a.lerp(b,frac)+sides[i].lerp(sides[j],frac)*6.9
			peripheral_trees.append(Vector3(tree.x,10.+2.*sin(k),tree.y))
	var part:=MeshInstance3D.new()
	part.mesh=curb.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	part.material_override=material
	part.name="PerimeterRoad"
	add_child(part)
