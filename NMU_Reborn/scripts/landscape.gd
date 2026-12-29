extends Node3D

const TYPES := ["ash","oak","aspen","bush","pine"]
const TERRAIN := preload("res://materials/terrain.gdshader")
const SKY_MAP := preload("res://assets/sky_visibility.png")
const ZONES := preload("res://assets/zones.png")
const REFLECTION_LAYER := 1 << 18
const BLADES := 24000
var grass: MultiMeshInstance3D

func _ready() -> void:
	$"../River/Land".material_override = _ground("grass","meadow",false)
	var path := _ground("asphalt","pavers",true)
	for model: MeshInstance3D in $"../Map".find_children("*","MeshInstance3D",true,false):
		if str(model.name).begins_with("paving"):
			model.material_override = path
	_plant()
	_grass()
	_reeds()

func _ground(a: String,b: String,paved: bool) -> Material:
	var m := ShaderMaterial.new()
	m.shader = TERRAIN
	m.set_shader_parameter("paved",paved)
	m.set_shader_parameter("zones",ZONES)
	m.set_shader_parameter("visibility_map",SKY_MAP)
	for suffix in ["a","b"]:
		var prefix := "res://assets/" + (a if suffix=="a" else b)
		m.set_shader_parameter("color_"+suffix,load(prefix+"_color.jpg"))
		m.set_shader_parameter("relief_"+suffix,load(prefix+"_normal.jpg"))
		m.set_shader_parameter("rough_"+suffix,load(prefix+"_rough.jpg"))
	return m

func _plant() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = preload("res://assets/bark_Color.jpg")
	bark.albedo_color = Color(0.67,0.66,0.62)
	bark.normal_enabled = true
	bark.normal_texture = preload("res://assets/bark_NormalGL.jpg")
	bark.roughness = 0.94
	var models := []
	for species in TYPES:
		var src := (load("res://assets/"+species+".glb") as PackedScene).instantiate()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/leaf.gdshader")
		var leaf_type: String = "ash" if species=="bush" else species
		mat.set_shader_parameter("tex",load("res://assets/"+leaf_type+".png"))
		mat.set_shader_parameter("tint",Vector3(0.68,0.90,0.72) if species!="aspen" else Vector3(0.38,0.71,0.65))
		var parts := []
		for child: MeshInstance3D in src.find_children("*","MeshInstance3D",true,false):
			var branch := str(child.name).to_lower().begins_with("branch")
			parts.append([child.mesh,bark if branch else mat,child.transform])
		models.append(parts)
		src.free()
	var cells := {}
	var distant: Array[Vector3]=[]
	var planting:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/planting.json"))
	var auto_count:=planting.size()
	if "garden" in get_parent():planting.append_array(get_parent().garden)
	for i in planting.size():
		var p=planting[i]
		if i<auto_count and get_parent().has_method("clear_view") and get_parent().clear_view(Vector2(p[1],p[2]),p[3]):
			continue
		if p[0]!=3:distant.append(Vector3(p[1],p[3],p[2]))
		var key := Vector3i(floori(p[1]/85.0),int(p[0]),floori(p[2]/85.0))
		if not cells.has(key):
			cells[key]=[]
		var basis := Basis(Vector3.UP,p[4]).scaled(Vector3.ONE*p[3])
		cells[key].append(Transform3D(basis,Vector3(p[1],p[5] if p.size()>5 else -0.035,p[2])))
	for key: Vector3i in cells:
		for part in models[key.y]:
			var mm := MultiMesh.new()
			mm.mesh = part[0]
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.instance_count = cells[key].size()
			for i in mm.instance_count:
				mm.set_instance_transform(i,cells[key][i]*part[2])
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = mm
			batch.material_override = part[1]
			batch.visibility_range_end = 155 if key.y==3 else 490
			batch.visibility_range_end_margin = 22
			if key.y!=3:
				batch.layers |= REFLECTION_LAYER
			add_child(batch)

	_crowns(distant,false)
	if "peripheral_trees" in get_parent():_crowns(get_parent().peripheral_trees,true)

func _crowns(trees:Array,periphery:bool)->void:
	var crown:=SphereMesh.new()
	crown.radial_segments=5
	crown.rings=1
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=crown
	mm.instance_count=trees.size()
	var shades:=[Color("425d3c"),Color("50633f"),Color("7b733e"),Color("665627"),Color("665e31"),Color("9e5e2b"),Color("355642")]
	for i in trees.size():
		var tree:Vector3=trees[i]
		var h:=tree.y
		var pos:=Vector3(tree.x,h*.65,tree.z)
		if periphery:pos.y-=3.5
		var scale_v:=Vector3(h*.76,h*(.63 if periphery else .39),h*.81)
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(scale_v),pos))
		mm.set_instance_color(i,shades[i%shades.size()].srgb_to_linear())
	var batch:=MultiMeshInstance3D.new()
	batch.name="DistrictTrees" if periphery else "AerialCanopy"
	batch.multimesh=mm
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://art/city_canopy.gdshader")
	mat.set_shader_parameter("periphery",periphery)
	batch.material_override=mat
	add_child(batch)

func _grass() -> void:
	# Repeat the same 40 m patch in world space, wrapping only beyond the fade radius.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 201
	for i in 8:
		var base := Vector3(rng.randf_range(-0.115,0.115),-0.006,rng.randf_range(-0.115,0.115))
		var width := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*0.008
		st.set_color(Color.BLACK)
		st.add_vertex(base-width)
		st.add_vertex(base+width)
		st.set_color(Color.WHITE)
		st.add_vertex(base+Vector3.UP*rng.randf_range(0.052,0.148)+width*rng.randf_range(-6,6))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = BLADES
	for i in BLADES:
		var origin := Vector3(rng.randf_range(-20,20),0,rng.randf_range(-20,20))
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU),origin))
	grass = MultiMeshInstance3D.new()
	grass.multimesh = mm
	grass.extra_cull_margin = 32.0
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://materials/grass_blades.gdshader")
	mat.set_shader_parameter("zones",ZONES)
	mat.set_shader_parameter("visibility_map",SKY_MAP)
	grass.material_override = mat
	add_child(grass)

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not grass:
		return
	var pos := cam.global_position
	grass.visible = absf(pos.y)<18.0
	grass.position = Vector3(40.0*roundf(pos.x/40.0),0,40.0*roundf(pos.z/40.0))


func _reeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 922
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 42:
		var a := rng.randf_range(0,TAU)
		var direction := Vector3(sin(a),0,cos(a))
		var side := Vector3(cos(a),0,-sin(a))*rng.randf_range(0.008,0.025)
		var foot := direction*rng.randf_range(0,0.28)
		var h := rng.randf_range(0.22,0.87)
		var bend := direction*rng.randf_range(0.12,0.55)
		var base := foot-Vector3.UP*0.77
		var mid := foot+bend*0.22+Vector3.UP*h*0.62
		var top := foot+bend+Vector3.UP*h
		for v in [base-side,base+side,mid-side,mid-side,base+side,mid+side,mid-side,mid+side,top]:
			st.add_vertex(v)
	st.generate_normals()
	var single := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://materials/reeds.gdshader")
	for ring: PackedVector2Array in $"../River".pools:
		var transforms: Array[Transform3D] = []
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i+1)%ring.size()]
			var length := a.distance_to(b)
			for k in ceili(length/0.44):
				var p := a.lerp(b,k*0.44/maxf(length,0.01))
				if sin(0.26*p.x+0.36*p.y)+cos(0.51*p.x-0.29*p.y)<0.89:
					continue
				p += Vector2(rng.randf_range(-0.45,0.45),rng.randf_range(-0.45,0.45))
				var size := rng.randf_range(0.58,1.18)
				var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
				transforms.append(Transform3D(basis,Vector3(p.x,-0.07,p.y)))
		if transforms.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = single
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i,transforms[i])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.material_override = mat
		batch.visibility_range_end = 410
		batch.layers |= REFLECTION_LAYER
		add_child(batch)
