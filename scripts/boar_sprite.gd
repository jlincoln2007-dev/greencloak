extends Node2D
## Wild boar — a low bristled body, curved tusks, and a heavy trot.
## Drawn in local space with +X as the facing direction, like the other actors.

var flash: bool = false

var _phase: float = 0.0
var _motion: float = 0.0


func set_flash(on: bool) -> void:
	flash = on
	queue_redraw()


func _process(delta: float) -> void:
	var speed := 0.0
	var parent := get_parent()
	if parent is CharacterBody2D:
		speed = (parent as CharacterBody2D).velocity.length()
	_motion = lerpf(_motion, clampf(speed / 260.0, 0.0, 1.0), delta * 8.0)
	_phase += delta * (3.0 + 12.0 * _motion)
	queue_redraw()


func _draw() -> void:
	if Settings.is_tilted():
		_draw_upright()
		return
	draw_set_transform(
		Settings.view_offset(global_position).rotated(-global_rotation),
		0.0,
		Vector2.ONE
	)

	var hide := Color(0.24, 0.18, 0.13) if not flash else Color(0.85, 0.35, 0.25)
	var light := Color(0.37, 0.28, 0.19) if not flash else Color(1.0, 0.48, 0.35)
	var dark := Color(0.14, 0.1, 0.07) if not flash else Color(0.55, 0.18, 0.12)
	var tusk := Color(0.86, 0.82, 0.68)
	var hoof := Color(0.1, 0.08, 0.06)

	var step := sin(_phase) * 2.4 * _motion

	# Contact shadow.
	_ellipse(Vector2(1, 2), Vector2(26, 15), Color(0, 0, 0, 0.2))

	# Four short legs.
	draw_line(Vector2(-13, -9), Vector2(-13 + step, -16), dark, 3.6)
	draw_line(Vector2(8, -9), Vector2(8 - step, -16), dark, 3.6)
	draw_line(Vector2(-13, 9), Vector2(-13 - step, 16), dark, 3.6)
	draw_line(Vector2(8, 9), Vector2(8 + step, 16), dark, 3.6)
	draw_circle(Vector2(-13 + step, -16), 1.8, hoof)
	draw_circle(Vector2(8 - step, -16), 1.8, hoof)
	draw_circle(Vector2(-13 - step, 16), 1.8, hoof)
	draw_circle(Vector2(8 + step, 16), 1.8, hoof)

	# Body and shoulder.
	_ellipse(Vector2(-2, 0), Vector2(21, 13), hide)
	_ellipse(Vector2(-4, -2), Vector2(17, 9), light)
	_ellipse(Vector2(8, 0), Vector2(11, 10), hide)

	# Bristled spine.
	for i in 7:
		var x := -15.0 + i * 4.0
		draw_line(Vector2(x, -10), Vector2(x - 1.5, -15), dark, 1.6)

	# Tail.
	draw_arc(Vector2(-22, 0), 4.0, -1.2, 2.6, 8, dark, 1.6)

	# Head, snout, ears.
	_ellipse(Vector2(16, 0), Vector2(11, 10), hide)
	_ellipse(Vector2(18, -1), Vector2(8, 6), light)
	_ellipse(Vector2(25, 0), Vector2(6, 4.5), dark.lightened(0.08))
	draw_circle(Vector2(28, -1.5), 0.9, Color(0.08, 0.06, 0.05))
	draw_circle(Vector2(28, 1.5), 0.9, Color(0.08, 0.06, 0.05))
	_poly([Vector2(11, -8), Vector2(7, -14), Vector2(15, -10)], dark)
	_poly([Vector2(11, 8), Vector2(7, 14), Vector2(15, 10)], dark)

	# Curved tusks.
	_tusk_topdown(Vector2(25, -4), -0.3)
	_tusk_topdown(Vector2(25, 4), 0.3)

	# Eye.
	draw_circle(Vector2(19, -4), 1.1, Color(0.95, 0.7, 0.25))


func _draw_upright() -> void:
	var theta := global_rotation
	var facing := Vector2(cos(theta), sin(theta) * Settings.tilt).normalized()
	var side := Vector2(-facing.y, facing.x)

	draw_set_transform(
		Settings.view_offset(global_position).rotated(-theta),
		-theta,
		Vector2.ONE
	)

	var hide := Color(0.24, 0.18, 0.13) if not flash else Color(0.85, 0.35, 0.25)
	var light := Color(0.37, 0.28, 0.19) if not flash else Color(1.0, 0.48, 0.35)
	var dark := Color(0.14, 0.1, 0.07) if not flash else Color(0.55, 0.18, 0.12)
	var tusk := Color(0.86, 0.82, 0.68)
	var hoof := Color(0.1, 0.08, 0.06)

	var walk := sin(_phase) * 2.0 * _motion

	_ground_shadow(Vector2(0, 0), 20.0, 0.22)

	# Legs.
	for s in [-1.0, 1.0]:
		draw_line(Vector2(s * 9.0, -10), Vector2(s * 9.0 + walk * s, -1.5), dark, 3.4)
		draw_circle(Vector2(s * 9.0 + walk * s, -1.2), 2.0, hoof)

	# Body mass and bristled back.
	_ellipse(Vector2(0, -16), Vector2(18, 11), hide)
	_ellipse(Vector2(-2, -18), Vector2(14, 8), light)
	for i in 6:
		var bx := -12.0 + i * 5.0
		draw_line(Vector2(bx, -24), Vector2(bx - 1.5, -29), dark, 1.5)

	# Head lowered toward the facing direction.
	var head := Vector2(0, -22) + facing * 11.0
	_ellipse(head, Vector2(8, 7), hide)
	var snout := head + facing * 6.0
	_ellipse(snout, Vector2(5, 4), dark.lightened(0.06))
	draw_circle(snout + facing * 2.0 + side * 1.4, 0.8, Color(0.08, 0.06, 0.05))
	draw_circle(snout + facing * 2.0 - side * 1.4, 0.8, Color(0.08, 0.06, 0.05))

	# Tusks.
	_tusk_upright(head + facing * 4.0 + side * 3.0, facing, side, tusk)
	_tusk_upright(head + facing * 4.0 - side * 3.0, facing, -side, tusk)

	# Ears.
	_poly([
		head - facing * 3.0 + side * 4.0,
		head - facing * 6.0 + side * 8.0,
		head - facing * 1.0 + side * 7.0,
	], dark)
	_poly([
		head - facing * 3.0 - side * 4.0,
		head - facing * 6.0 - side * 8.0,
		head - facing * 1.0 - side * 7.0,
	], dark)

	# Tail.
	draw_arc(Vector2(0, -14) - facing * 16.0, 4.0, 0.0, TAU * 0.75, 8, dark, 1.5)

	# Eye.
	draw_circle(head + facing * 2.0 + side * 2.5, 1.0, Color(0.95, 0.7, 0.25))


func _tusk_topdown(base: Vector2, ang: float) -> void:
	var dir := Vector2.RIGHT.rotated(ang)
	var n := dir.orthogonal()
	_poly([
		base - n * 1.2,
		base + dir * 4.0 + n * 1.8,
		base + dir * 7.0,
		base + dir * 4.0 - n * 0.2,
	], Color(0.86, 0.82, 0.68))


func _tusk_upright(base: Vector2, dir: Vector2, side: Vector2, color: Color) -> void:
	_poly([
		base,
		base + dir * 6.0 + side * 2.4,
		base + dir * 5.0 + side * 0.8,
		base - side * 0.8,
	], color)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 22:
		var a := TAU * float(i) / 22.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _ground_shadow(at: Vector2, radius: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(at + Vector2(cos(a) * radius, sin(a) * radius * Settings.tilt))
	draw_colored_polygon(pts, Color(0, 0, 0, alpha))
