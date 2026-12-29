extends Node3D

const LEVEL := -0.32
const BASIN := preload("res://materials/riverbed.gdshader")
var pools: Array[PackedVector2Array] = []

func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://map/river_geometry.json"))
	for coordinates in data.pools:
		var polygon := PackedVector2Array()
		for point in coordinates:
			polygon.append(Vector2(point[0], point[1]))
		pools.append(polygon)
	var map := get_node("../Map")
	var ground := map.find_child("campus_ground", true, false) as MeshInstance3D
	for instance: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		if instance.name in ["campus_ground", "campus_base"] or str(instance.name).begins_with("water_"):
			instance.hide()
	_add_surface("Land", data.land, ground.mesh.surface_get_material(0), true)
	var bed_material := ShaderMaterial.new()
	bed_material.shader = BASIN
	for layer in ["color","normal","rough"]:
		bed_material.set_shader_parameter("bank_"+layer,load("res://landscape/bank_"+layer+".jpg"))
	_add_surface("Bed", data.bed, bed_material, true)
	_add_surface("WaterSurface", data.surface, null, false)

func contains(point: Vector3) -> bool:
	var location := Vector2(point.x, point.z)
	for polygon in pools:
		if Geometry2D.is_point_in_polygon(location, polygon):
			return true
	return false

func _add_surface(label: String, vertices: Array, material: Material, solid: bool) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(0, vertices.size(), 9):
		for corner in [0, 6, 3]:
			var start: int = index + corner
			builder.add_vertex(Vector3(vertices[start], vertices[start + 1], vertices[start + 2]))
	builder.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = builder.commit()
	instance.material_override = material
	add_child(instance)
	if solid:
		instance.create_trimesh_collision()
