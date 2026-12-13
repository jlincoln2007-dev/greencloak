extends Node2D
## A line of boar tracks in the snow. The ranger follows them in order;
## each print darkened by proximity, with the next one quietly pulsing.

signal progress(found: int, total: int)
signal completed

@export var points: PackedVector2Array = PackedVector2Array()
@export var reveal_radius: float = 52.0

var _found: Array[bool] = []
var _next: int = 0
var _complete: bool = false
var _player: Node2D
var _t: float = 0.0


func _ready() -> void:
	z_index = 0
	_player = get_tree().get_first_node_in_group("player")
	Settings.view_changed.connect(queue_redraw)
	if not points.is_empty():
		setup(points)


func setup(pts: PackedVector2Array) -> void:
	points = pts
	_found.clear()
	_found.resize(points.size())
	_found.fill(false)
	_next = 0
	_complete = false
	queue_redraw()


func is_complete() -> bool:
	return _complete


func _process(delta: float) -> void:
	_t += delta
	if _complete:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null or _next >= points.size():
		return
	if _player.global_position.distance_to(points[_next]) <= reveal_radius:
		_found[_next] = true
		_next += 1
		progress.emit(_next, points.size())
		if _next >= points.size():
			_complete = true
			completed.emit()
	queue_redraw()


func _draw() -> void:
	if points.is_empty():
		return
	# Ground-plane tracks foreshorten with the view.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))

	# A faint churned line under the prints.
	for i in range(1, points.size()):
		draw_line(points[i - 1], points[i], Color(0.52, 0.57, 0.64, 0.16), 3.0)

	for i in points.size():
		_draw_print(points[i], _dir_at(i), _found[i])

	if not _complete and _next < points.size():
		var p := points[_next]
		var dir := _dir_at(_next)
		var n := dir.orthogonal()
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		draw_arc(
			p,
			16.0 + pulse * 7.0,
			0.0,
			TAU,
			24,
			Color(0.85, 0.9, 0.96, 0.25 + 0.25 * pulse),
			1.5
		)
		# Three small chevrons showing the direction of travel.
		for k in 3:
			var c := p - dir * (34.0 + k * 7.0)
			draw_line(c - dir * 5.0 + n * 5.0, c, Color(0.8, 0.86, 0.92, 0.4), 1.4)
			draw_line(c - dir * 5.0 - n * 5.0, c, Color(0.8, 0.86, 0.92, 0.4), 1.4)


func _dir_at(index: int) -> Vector2:
	if points.size() < 2:
		return Vector2.RIGHT
	if index <= 0:
		return (points[1] - points[0]).normalized()
	if index >= points.size() - 1:
		return (points[index] - points[index - 1]).normalized()
	return (points[index + 1] - points[index - 1]).normalized()


func _draw_print(pos: Vector2, dir: Vector2, found: bool) -> void:
	var n := dir.orthogonal()
	var col := Color(0.3, 0.28, 0.26, 0.85) if found else Color(0.42, 0.4, 0.38, 0.42)
	draw_circle(pos + Vector2(0.5, 0.8), 6.0, Color(0.55, 0.6, 0.68, 0.14))
	for s in [-1.0, 1.0]:
		var c: Vector2 = pos + n * 3.4 * s
		draw_colored_polygon(
			PackedVector2Array([
				c - dir * 4.0 + n * 1.3,
				c + dir * 4.0 + n * 1.3,
				c + dir * 4.0 - n * 1.3,
				c - dir * 4.0 - n * 1.3,
			]),
			col
		)
		draw_circle(pos + n * 6.6 * s - dir * 3.5, 0.9, col)
