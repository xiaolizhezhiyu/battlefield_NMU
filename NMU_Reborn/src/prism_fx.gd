extends Node3D
## A single instanced mesh draws all ribbons, ripples and faceted sparks.
## Its transform stores the world-space path, its custom data the animation.
const CAPACITY := 24
const LIFE := [.56, .79, .71, .245]
var _batch: MultiMesh
var _events: Array[Dictionary] = []
var _serial := 0

func setup(_game) -> void:
	_batch = MultiMesh.new()
	_batch.transform_format = MultiMesh.TRANSFORM_3D
	_batch.use_custom_data = true
	_batch.mesh = _geometry()
	_batch.instance_count = CAPACITY
	_batch.visible_instance_count = 0
	_batch.custom_aabb = AABB(Vector3(-500,-40,-500), Vector3(1000,390,1000))
	var display := MultiMeshInstance3D.new()
	display.name = "Prism arcs"
	display.multimesh = _batch
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/prism_arc.gdshader")
	material.render_priority = 5
	display.material_override = material
	add_child(display)

func cast(a: Vector3, b: Vector3, team: int, kind: int) -> void:
	if _batch == null or not a.is_finite() or not b.is_finite(): return
	kind = clampi(kind, 0, 3)
	var span := a.distance_to(b)
	var forward := (b - a) / span if span > .001 else Vector3.BACK
	var guide := Vector3.UP if absf(forward.y) < .94 else Vector3.RIGHT
	var side := guide.cross(forward).normalized()
	var path := Basis(side,forward.cross(side),forward * maxf(span,.001))
	var transform_world := Transform3D(path,a)
	_serial += 1
	var ev := {"path":global_transform.affine_inverse() * transform_world,
		"age":0., "life":LIFE[kind], "data":Color(0.,float(kind),float(team&1),fmod(_serial*.618034,1.))}
	if _events.size() == CAPACITY:
		_events.pop_front()
		_events.append(ev)
		tick(0.)
	else:
		var index := _events.size()
		_events.append(ev)
		_batch.set_instance_transform(index,ev.path)
		_batch.set_instance_custom_data(index,ev.data)
		_batch.visible_instance_count = index + 1

func tick(dt: float) -> void:
	if _events.is_empty(): return
	var write := 0
	for i in _events.size():
		var ev := _events[i]
		ev.age += dt
		if ev.age >= ev.life: continue
		ev.data.r = ev.age / ev.life
		_events[write] = ev
		_batch.set_instance_transform(write,ev.path)
		_batch.set_instance_custom_data(write,ev.data)
		write += 1
	_events.resize(write)
	_batch.visible_instance_count = write

func _geometry() -> ArrayMesh:
	# Strip id determines the deformation in the vertex shader. All surfaces
	# share one pipeline. Planar detail uses two triangles per particle.
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	for part in 29:
		var steps := 84 if part <= 2 else (56 if part <= 4 else 1)
		for i in steps + 1:
			var start := verts.size()
			var u := float(i) / steps
			verts.push_back(Vector3(u,-1.,part))
			verts.push_back(Vector3(u,1.,part))
			if i < steps:
				indices.append_array(PackedInt32Array([start,start+1,start+2,start+2,start+1,start+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
