extends Node2D
## Short-lived impact spark drawn as a handful of radiating slivers.

var color: Color = Color(1.0, 0.9, 0.6)
var direction: Vector2 = Vector2.RIGHT
var line_count: int = 5
var spread: float = 0.9
var length_scale: float = 1.0
var lifetime: float = 0.18

var _lines: Array[PackedVector2Array] = []
var _t: float = 0.0


func _ready() -> void:
	_t = lifetime
	for i in line_count:
		var a := randf_range(-spread, spread)
		var l := randf_range(4.0, 11.0) * length_scale
		_lines.append(PackedVector2Array([Vector2.ZERO, Vector2.RIGHT.rotated(a) * l]))
	rotation = direction.angle()


func _process(delta: float) -> void:
	_t -= delta
	modulate.a = clampf(_t / lifetime, 0.0, 1.0)
	queue_redraw()
	if _t <= 0.0:
		queue_free()


func _draw() -> void:
	draw_set_transform(
		Settings.view_offset(global_position).rotated(-rotation),
		0.0,
		Vector2.ONE
	)
	for line in _lines:
		draw_line(line[0], line[1], color, 1.5)
