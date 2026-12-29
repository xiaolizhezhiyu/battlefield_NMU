extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var color := Color(1, 1, 1, 0.92)
	draw_line(center + Vector2(-9, 0), center + Vector2(-3, 0), color, 2.0)
	draw_line(center + Vector2(3, 0), center + Vector2(9, 0), color, 2.0)
	draw_line(center + Vector2(0, -9), center + Vector2(0, -3), color, 2.0)
	draw_line(center + Vector2(0, 3), center + Vector2(0, 9), color, 2.0)
