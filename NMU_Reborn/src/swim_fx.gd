extends Node3D
## A single local effect pool follows the swimmer. The map's material is unique
## to the scene, so starting a new round cannot leave an old wake on the water.
var surface:ShaderMaterial
var motes:MultiMeshInstance3D
var foam:MultiMeshInstance3D
var clock=0.
var entered=false
var wake=0.
var origin=Vector2.ZERO
var splash_age=20.
var water_y=-1.05
var last_rain=-1.
var garden

func setup(g):
	water_y=g.water_line
	var mesh=g.terrain.get_node("River/WaterSurface" if g.tour else "WaterSurface")
	surface=mesh.material_override
	if DisplayServer.get_name()=="headless":return
	garden=preload("res://src/river_garden.gd").new()
	add_child(garden)
	garden.setup()
	motes=_particles(360,0)
	foam=_particles(112,1)

func _particles(count,mode):
	var node=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.instance_count=count
	var random=RandomNumberGenerator.new()
	random.seed=31597+mode
	for i in count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(random.randf(),random.randf(),random.randf(),random.randf()))
	batch.custom_aabb=AABB(Vector3(-14,-6,-14),Vector3(28,12,28))
	node.multimesh=batch
	node.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://art/swim_particles.gdshader")
	mat.set_shader_parameter("effect",mode)
	mat.set_shader_parameter("surface_y",water_y)
	node.material_override=mat
	node.hide()
	add_child(node)
	return node

func update_water(g,active,dt):
	clock+=dt
	var rain=g.weather.surface_rain if g.weather else 0.
	if rain!=last_rain:
		if not g.tour:surface.set_shader_parameter("shower",rain)
		last_rain=rain
	if not motes:return
	if active and not entered:
		origin=g.pos
		splash_age=0.
		foam.position=Vector3(origin.x,water_y,origin.y)
	if not active and g.state!="play":splash_age=20.
	entered=active
	splash_age+=dt
	var target=0.
	if active:
		target=(.27+.73*clampf(g.walking/3.7,0.,1.))*(1.-smoothstep(.08,.82,g.water_depth))
		origin=g.pos
	var previous=wake
	wake=move_toward(wake,target,dt*(3.5 if active else 1.65))
	if wake>0. or previous>0.:
		surface.set_shader_parameter("swimmer",Vector4(origin.x,origin.y,wake,clock))
	motes.visible=active and g.camera.environment==g.underwater
	garden.visible=motes.visible
	if motes.visible:
		garden.around(g)
		motes.position=g.camera.position
		motes.material_override.set_shader_parameter("age",clock)
		motes.material_override.set_shader_parameter("source_position",Vector3(g.pos.x,water_y-g.water_depth+.2,g.pos.y))
	foam.visible=splash_age<.94 and not motes.visible
	if foam.visible:foam.material_override.set_shader_parameter("age",splash_age)
