class_name Crosshair
extends Control

# Marks the middle of the screen: the Place button aims there, so you can aim by moving the phone.

var ui_scale := 1.0
var spread := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var c := size / 2
	var arm := 10.0 * ui_scale
	var gap := (4.0 + spread * 10.0) * ui_scale
	for outline in [true, false]:
		var color := Color(0, 0, 0, 0.5) if outline else Color.WHITE
		var width := (4.0 if outline else 2.0) * ui_scale
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(c + dir * gap, c + dir * (gap + arm), color, width, true)


func kick() -> void:
	spread = 1.0
	queue_redraw()
	var tween := create_tween()
	tween.tween_method(_set_spread, 1.0, 0.0, 0.18)


func _set_spread(value: float) -> void:
	spread = value
	queue_redraw()
