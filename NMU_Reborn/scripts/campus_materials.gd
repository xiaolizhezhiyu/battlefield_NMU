@tool
extends Node

const LAKE := preload("res://materials/lake.gdshader")
const EXTERIOR := preload("res://materials/exterior.gdshader")
const SHORE := preload("res://materials/shore_distance.png")
const REFLECTION_LAYER := 1 << 18
const RIVER := preload("res://scripts/river.gd")
var reflection_view: SubViewport
var reflection_camera: Camera3D

func _ready() -> void:
	var materials := {}
	var water := ShaderMaterial.new()
	water.shader = LAKE
	water.set_shader_parameter("shore_distance", SHORE)
	var swim_surface := get_node_or_null("../River/WaterSurface") as MeshInstance3D
	if swim_surface:
		swim_surface.material_override = water
	for instance: MeshInstance3D in get_node("../Map").find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var original := instance.mesh.surface_get_material(surface) as StandardMaterial3D
			if original == null:
				continue
			var label := original.resource_name
			if label == "water":
				instance.set_surface_override_material(surface, water)
			elif "_" in label:
				instance.layers |= REFLECTION_LAYER
				if not materials.has(original):
					var exterior := ShaderMaterial.new()
					exterior.shader = EXTERIOR
					exterior.set_shader_parameter("stone_surface",preload("res://assets/concrete_wall_004.jpg"))
					exterior.set_shader_parameter("stone_relief",preload("res://assets/concrete_wall_004_normal.jpg"))
					exterior.set_shader_parameter("base_tint", original.albedo_color)
					exterior.set_shader_parameter("glazed", "_windows_" in label or "_curtain_" in label or "_accent_" in label)
					exterior.set_shader_parameter("rooftop", "_roof_" in label)
					if label.begins_with("library_"):
						exterior.set_shader_parameter("stone_scale", 0.55)
					materials[original] = exterior
				instance.set_surface_override_material(surface, materials[original])
	if not Engine.is_editor_hint():
		reflection_view = SubViewport.new()
		reflection_view.world_3d = get_viewport().world_3d
		reflection_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(reflection_view)
		reflection_camera = Camera3D.new()
		reflection_camera.cull_mask = REFLECTION_LAYER
		reflection_view.add_child(reflection_camera)
		water.set_shader_parameter("reflected_scene", reflection_view.get_texture())
		water.set_shader_parameter("has_reflection", true)
		process_priority = 100

func _process(_delta: float) -> void:
	if not reflection_camera:
		return
	var main := get_viewport().get_camera_3d()
	if not main:
		return
	var viewport_size := Vector2i(get_viewport().get_visible_rect().size * 0.5)
	reflection_view.size = viewport_size.max(Vector2i(2, 2))
	var reflected := main.global_transform
	reflected.origin.y = 2.0 * RIVER.LEVEL - reflected.origin.y
	reflected.basis = Basis.from_scale(Vector3(1,-1,1)) * reflected.basis * Basis.from_scale(Vector3(-1,1,1))
	reflection_camera.global_transform = reflected
	reflection_camera.fov = main.fov
	reflection_camera.far = main.far
