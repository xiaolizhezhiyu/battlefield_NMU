extends CharacterBody3D

# Movement adapted from TheDahoom's FPS Multiplayer Template.
# Shooting, pistol kick, and two-hit respawn follow template 1.2.4.
const SPEED := 5.5
const JUMP_VELOCITY := 4.5
const SWIM_SPEED := 2.7
const RIVER := preload("res://scripts/river.gd")
const START := Vector3(18, 2, -24)
const HITS_TO_RESPAWN := 2
@onready var camera: Camera3D = $Camera3D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var muzzle_flash: GPUParticles3D = $Camera3D/pistol/Muzzle
@onready var raycast: RayCast3D = $Camera3D/RayCast3D
@onready var gunshot_sound: AudioStreamPlayer3D = $Camera3D/pistol/GunshotSound
@onready var crosshair: CanvasLayer = $Crosshair
var health := HITS_TO_RESPAWN
var swimming := false
var underwater: Environment
@onready var river := get_node("../../River") as RIVER

func _enter_tree() -> void:
	set_multiplayer_authority(str(name).to_int())

func _ready() -> void:
	raycast.add_exception(self)
	if not is_multiplayer_authority():
		crosshair.hide()
		return
	position = _spawn_position()
	$Avatar.hide()
	camera.make_current()
	underwater = get_viewport().world_3d.environment.duplicate()
	underwater.fog_enabled = true
	underwater.fog_light_color = Color("#376c67")
	underwater.fog_density = 0.09
	underwater.background_color = Color("#366764")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _spawn_position() -> Vector3:
	return START + Vector3(get_multiplayer_authority() % 5, 0, 0)

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * 0.003)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.003, -1.55, 1.55)
	if event.is_action_pressed("shoot") and anim_player.current_animation != "shoot":
		_shoot()
	elif event.is_action_pressed("respawn"):
		receive_damage.rpc_id(get_multiplayer_authority(), HITS_TO_RESPAWN)

func _shoot() -> void:
	play_shoot_effects.rpc()
	if not raycast.is_colliding():
		return
	var hit := raycast.get_collider()
	if hit is CharacterBody3D and hit.has_method("receive_damage"):
		hit.receive_damage.rpc_id(hit.get_multiplayer_authority(), 1)

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	var in_river := river.contains(global_position)
	swimming = in_river and (global_position.y < RIVER.LEVEL - 0.23 or (swimming and not is_on_floor()))
	var direction := Vector3.ZERO
	var ascent := 0.0
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		rotate_y(-look.x * 2.2 * delta)
		camera.rotation.x = clampf(camera.rotation.x - look.y * 2.2 * delta, -1.55, 1.55)
		var input_dir := Input.get_vector("left", "right", "up", "down")
		direction = transform.basis * Vector3(input_dir.x, 0, input_dir.y)
		if swimming:
			direction = camera.global_basis * Vector3(input_dir.x, 0, input_dir.y)
			ascent = float(Input.is_action_pressed("ui_accept")) - float(Input.is_action_pressed("swim_dive"))
		elif Input.is_action_just_pressed("ui_accept") and is_on_floor():
			velocity.y = JUMP_VELOCITY
	if swimming:
		var float_speed := clampf((RIVER.LEVEL - 1.16 - global_position.y) * 2.2, -0.8, 0.8)
		var swim_velocity := direction * SWIM_SPEED
		swim_velocity.y += ascent * 2.3 + float_speed * (1.0 - absf(ascent))
		if swim_velocity.y > 0.0:
			swim_velocity.y = minf(swim_velocity.y, maxf(0.0, (RIVER.LEVEL + 0.42 - global_position.y) * 8.0))
		velocity = velocity.move_toward(swim_velocity, delta * 9.0)
	else:
		if not is_on_floor():
			velocity += get_gravity() * delta
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	move_and_slide()
	var submerged := camera.global_position.y < RIVER.LEVEL and river.contains(camera.global_position)
	camera.environment = underwater if submerged else null
	if anim_player.current_animation != "shoot":
		if direction != Vector3.ZERO and is_on_floor():
			anim_player.play("move")
		else:
			anim_player.play("idle")
	if position.y < -18.0:
		_respawn()

@rpc("call_local")
func play_shoot_effects() -> void:
	anim_player.stop()
	anim_player.play("shoot")
	muzzle_flash.restart()
	muzzle_flash.emitting = true
	gunshot_sound.play()

@rpc("any_peer", "call_local", "reliable")
func receive_damage(amount: int = 1) -> void:
	if not is_multiplayer_authority():
		return
	health -= amount
	if health <= 0:
		_respawn()

func _respawn() -> void:
	health = HITS_TO_RESPAWN
	position = _spawn_position()
	velocity = Vector3.ZERO
	swimming = false
	camera.environment = null

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "shoot":
		anim_player.play("idle")
