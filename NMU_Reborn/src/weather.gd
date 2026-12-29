extends Node3D
## Each client evaluates the weather from the shared match clock.
var _game
var _env: Environment
var _sun: DirectionalLight3D
var _ground: ShaderMaterial
var _clouds: MeshInstance3D
var _drops: MultiMeshInstance3D
var _sound: AudioStreamPlayer
var _dust: Node3D
var _sun_tint: Color
var _sun_energy: float
var _ambient: float
var _sky_energy: float
var _fog_color: Color
var _fog_sky: float
var _fog_sun: float
var _base_density: float
var _applied_density := -1.
var _dry := true
var _render_clock := 0.
var surface_rain := 0.
static var _rain_loop: AudioStreamWAV

func setup(game) -> void:
	_game = game
	_env = game.daylight
	_sun = game.sunlight
	_sun_tint = _sun.light_color
	_sun_energy = _sun.light_energy
	_ambient = _env.ambient_light_energy
	_sky_energy = _env.background_energy_multiplier
	_fog_color = _env.fog_light_color
	_fog_sky = _env.fog_sky_affect
	_fog_sun = _env.fog_sun_scatter
	_base_density = _env.fog_density
	for node in game.terrain.get_children():
		if node is MeshInstance3D and node.material_override is ShaderMaterial:
			var mat: ShaderMaterial = node.material_override
			if mat.shader and mat.shader.resource_path in ["res://art/land.gdshader","res://art/lakeside.gdshader"]:
				_ground = mat
				break
	if is_instance_valid(game.ambience):
		_dust = game.ambience.get_node_or_null("Sunlit motes")
	_clouds = MeshInstance3D.new()
	_clouds.name = "Passing storm front"
	var dome := SphereMesh.new()
	dome.radius = 1.
	dome.height = 2.
	dome.radial_segments = 32
	dome.rings = 16
	_clouds.mesh = dome
	_clouds.custom_aabb = AABB(Vector3.ONE * -2050., Vector3.ONE * 4100.)
	_attach(_clouds, preload("res://art/weather_front.gdshader"), -110)
	_drops = MultiMeshInstance3D.new()
	_drops.name = "Windblown rain"
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = 5400
	var rng := RandomNumberGenerator.new()
	rng.seed = 198251
	for i in batch.instance_count:
		batch.set_instance_transform(i, Transform3D.IDENTITY)
		batch.set_instance_custom_data(i, Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	batch.custom_aabb = AABB(Vector3(-490,-30,-490),Vector3(980,350,980))
	_drops.multimesh = batch
	_attach(_drops, preload("res://art/weather_rain.gdshader"), 2)
	_sound = AudioStreamPlayer.new()
	_sound.name = "Rain on paving"
	if _rain_loop == null:
		_rain_loop = _build_loop()
	_sound.stream = _rain_loop
	add_child(_sound)

func _attach(node: GeometryInstance3D, shader: Shader, priority: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = priority
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	add_child(node)

func _pulse(t: float, start: float, peak: float, fall: float, end: float) -> float:
	return smoothstep(start,peak,t) * (1. - smoothstep(fall,end,t))

func update_weather(elapsed_seconds: float, dt: float) -> void:
	var t := elapsed_seconds if _game.state in ["play","drop"] else 0.
	var cover := maxf(_pulse(t,19.,43.,63.,89.), .85*_pulse(t,118.,142.,166.,196.))
	var wet := maxf(_pulse(t,30.,46.,77.,111.), .91*_pulse(t,132.,153.,180.,206.))
	if _dry and cover == 0. and wet == 0.:
		return
	_dry = cover == 0. and wet == 0.
	var rain := maxf(_pulse(t,30.,42.,62.,75.), .78*_pulse(t,132.,146.,164.,179.))
	rain *= .89 + .07*sin(t*.67) + .04*cos(t*.32)
	surface_rain=rain
	# Hosts send 15 snapshots per second. Move only the visual phase between them.
	if _game.get("link") != null and _game.link.mode == 2 and absf(_render_clock - t) < .25:
		_render_clock = clampf(_render_clock + dt, t - .06, t + .09)
	else:
		_render_clock = t
	var camera: Camera3D = _game.camera
	var submerged := camera.environment != null
	var local := 0. if submerged else rain * (1. - smoothstep(14.,60.,camera.global_position.y))
	if _env.fog_density != _applied_density:
		_base_density = _env.fog_density
	_env.fog_density = _base_density * (1. + .56*cover + .98*rain)
	_applied_density = _env.fog_density
	_env.fog_light_color = _fog_color.lerp(Color("99acbd"), cover)
	_env.fog_sky_affect = lerpf(_fog_sky,.43,cover)
	_env.fog_sun_scatter = _fog_sun * (1. - .82*cover)
	_env.background_energy_multiplier = _sky_energy * (1. - .35*cover)
	_env.ambient_light_energy = _ambient * (1. + .08*cover)
	_sun.light_energy = _sun_energy * (1. - .62*cover - .14*rain)
	_sun.light_color = _sun_tint.lerp(Color("dce8f1"), cover)
	if is_instance_valid(_dust):
		_dust.visible = cover < .4
	_clouds.visible = cover > .001 and not submerged
	_drops.visible = local > .005
	if _clouds.visible:
		_clouds.material_override.set_shader_parameter("cover",cover)
		_clouds.material_override.set_shader_parameter("weather_clock",_render_clock)
	if _drops.visible:
		_drops.material_override.set_shader_parameter("shower",local)
		_drops.material_override.set_shader_parameter("weather_clock",_render_clock)
	if _ground:
		_ground.set_shader_parameter("shower",rain)
		_ground.set_shader_parameter("wetness",wet)
		_ground.set_shader_parameter("weather_clock",_render_clock)
	if _game.muted or _game.paused or local < .005:
		if _sound.playing: _sound.stop()
	else:
		_sound.volume_db = linear_to_db(local) - 9.
		if not _sound.playing: _sound.play()

func _build_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2471
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio.loop_end = 3 * audio.mix_rate
	var samples := PackedByteArray()
	samples.resize(audio.loop_end * 2)
	var soft := 0.
	var low := 0.
	var patter := 0.
	for i in audio.loop_end:
		var noise := rng.randf_range(-1.,1.)
		soft += (noise-soft)*.28
		low += (noise-low)*.044
		patter *= .986
		if rng.randf() < .0045:
			patter = rng.randf_range(.045,.19)
		var sample := .33*soft + .48*low + (.024 + patter)*noise
		var fade := clampf(mini(i,audio.loop_end-1-i)/96.,0.,1.)
		samples.encode_s16(i*2,roundi(clampf(sample,-1.,1.)*32767.*fade))
	audio.data = samples
	return audio
