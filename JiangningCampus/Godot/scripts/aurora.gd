extends Node3D
# Local cosmetic preview, independent of gameplay and network replication.
var phase := 0.0
var pulse := 0.0
var lamp: OmniLight3D

func _ready() -> void:
	hide()
	if not is_multiplayer_authority():
		set_process(false)
		set_process_unhandled_key_input(false)
		return
	lamp = OmniLight3D.new()
	lamp.position = Vector3(-0.202,0.055,-0.121)
	lamp.light_color = Color(0.26,0.89,1.0)
	lamp.omni_range = 0.48
	lamp.light_specular = 0.65
	add_child(lamp)
	for mesh: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			toggle_preview()

func toggle_preview() -> void:
	visible = not visible
	$"../pistol".visible = not visible
	pulse = 1.0

func _process(dt: float) -> void:
	if visible:
		phase += dt
		position.y = -0.25+sin(phase*2.2)*0.006
		rotation.y = sin(phase*0.8)*0.035
		pulse = maxf(0.0,pulse-dt*3.0)
		lamp.light_energy = 0.13+0.045*sin(phase*2.2)+0.85*pulse*pulse
