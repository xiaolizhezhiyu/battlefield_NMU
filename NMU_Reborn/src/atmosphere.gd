extends Node3D
## Windborne details. Each layer is instanced once and animated on the GPU.
const FOLIAGE := preload("res://art/atm_leaves.gdshader")
const MOTES := preload("res://art/atm_dust.gdshader")
const SWIFTS := preload("res://art/atm_swifts.gdshader")
const MIST := preload("res://art/atm_mist.gdshader")

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 96024
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_cloud("Copper leaves", _leaf(), FOLIAGE, 280, rng)
	_cloud("Sunlit motes", quad, MOTES, 640, rng)
	_cloud("Distant swifts", _wings(), SWIFTS, 29, rng)
	# Centers lie outside the playable park. Height, width and life vary per puff.
	var banks := [
		Vector3(-184,15,-135), Vector3(-120,23,-219),
		Vector3(88,23,-215), Vector3(213,16,-60),
		Vector3(184,11,137), Vector3(-47,18,229),
		Vector3(-210,16,41)
	]
	_cloud("Ridge haze", quad, MIST, banks.size()*10, rng, banks)

func _cloud(title: String, mesh: Mesh, shader: Shader, count: int, rng: RandomNumberGenerator, banks: Array = []) -> void:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = mesh
	group.instance_count = count
	for i in count:
		var origin := Vector3.ZERO
		if not banks.is_empty():
			origin = banks[i%banks.size()]
		group.set_instance_transform(i, Transform3D(Basis.IDENTITY,origin))
		group.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	group.custom_aabb = AABB(Vector3(-490,-30,-490),Vector3(980,305,980))
	var layer := MultiMeshInstance3D.new()
	layer.name = title
	layer.multimesh = group
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = shader
	layer.material_override = material
	add_child(layer)

func _leaf() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(0.,-.58),Vector2(-.17,-.38),Vector2(-.29,-.17),
		Vector2(-.21,-.16),Vector2(-.32,.08),Vector2(-.19,.05),
		Vector2(-.20,.27),Vector2(-.10,.21),Vector2(0.,.59),
		Vector2(.11,.24),Vector2(.22,.29),Vector2(.20,.03),Vector2(.32,.09),
		Vector2(.22,-.18),Vector2(.28,-.16),Vector2(.15,-.4)]
	for i in outline.size():
		mesh.add_vertex(Vector3(0.,0.,.065))
		for k in [i,(i+1)%outline.size()]:
			var p: Vector2 = outline[k]
			mesh.add_vertex(Vector3(p.x,p.y,-.06*p.y*p.y))
	return mesh.commit()

func _wings() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		var shoulder := Vector3(.055*side,0.,-.16)
		var front := Vector3(.25*side,.07,-.125)
		var back := Vector3(.21*side,.04,.09)
		var body := Vector3(0.,0.,.15)
		var tip := Vector3(.64*side,.012,.17)
		for v in [Vector3(0.,0.,-.25),shoulder,body,shoulder,front,back,back,body,shoulder,front,tip,back,body,Vector3(0.,0.,.07),Vector3(.095*side,0.,.28)]:
			mesh.add_vertex(v)
	return mesh.commit()
