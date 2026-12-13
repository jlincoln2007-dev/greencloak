extends Node2D
## Horace — a Battleschool trainee in a brown tunic, carrying a boar spear.
## Deliberately distinct from the greencloaked ranger: no hood, lighter build,
## and a long spear instead of a bow.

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
	_motion = lerpf(_motion, clampf(speed / 180.0, 0.0, 1.0), delta * 8.0)
	_phase += delta * (3.2 + 9.0 * _motion)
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

	var tunic := Color(0.46, 0.3, 0.17) if not flash else Color(0.9, 0.45, 0.35)
	var tunic_light := Color(0.58, 0.4, 0.23) if not flash else Color(1.0, 0.6, 0.45)
	var leather := Color(0.36, 0.23, 0.12)
	var leather_dark := Color(0.22, 0.14, 0.07)
	var skin := Color(0.8, 0.62, 0.47) if not flash else Color(1.0, 0.65, 0.5)
	var skin_shadow := Color(0.6, 0.44, 0.32)
	var hair := Color(0.34, 0.21, 0.11)
	var steel := Color(0.72, 0.75, 0.78)
	var wood := Color(0.48, 0.31, 0.15)

	var step := sin(_phase) * 2.4 * _motion

	# Contact shadow.
	draw_circle(Vector2(1, 2), 13.0, Color(0, 0, 0, 0.16))

	# Legs.
	draw_line(Vector2(-3 + step, -5), Vector2(-3 + step, 6), leather_dark, 3.6)
	draw_line(Vector2(-3 - step, 5), Vector2(-3 - step, 12), leather_dark, 3.6)
	draw_circle(Vector2(-3 + step, 6), 2.0, leather)
	draw_circle(Vector2(-3 - step, 12), 2.0, leather)

	# Torso and belt.
	_poly([
		Vector2(7, -6), Vector2(2, -8), Vector2(-5, -6), Vector2(-6, 4),
		Vector2(0, 7), Vector2(6, 5),
	], tunic)
	draw_line(Vector2(2, -8), Vector2(6, -6), tunic_light, 1.4)
	draw_line(Vector2(-4.5, -5.5), Vector2(-4.5, 5.5), leather_dark, 2.6)
	draw_circle(Vector2(-4.4, 0.4), 1.8, Color(0.75, 0.6, 0.28))

	# Arms.
	draw_line(Vector2(2, -6), Vector2(10, -4), tunic, 3.6)
	draw_line(Vector2(2, 5), Vector2(9, 3), tunic, 3.6)
	draw_circle(Vector2(10.5, -4), 2.2, leather)
	draw_circle(Vector2(9.5, 3), 2.2, leather)

	# Boar spear.
	draw_line(Vector2(7, 1), Vector2(34, 1), wood, 2.2)
	_poly([Vector2(34, 1), Vector2(28, -2.2), Vector2(28, 4.2)], steel)
	draw_line(Vector2(28, 1), Vector2(30, 1), leather, 2.4)
	draw_line(Vector2(12, -1.5), Vector2(12, 3.5), leather_dark, 1.6)

	# Head: hair rather than a hood.
	draw_circle(Vector2(3, 0), 7.0, skin_shadow)
	draw_circle(Vector2(4.2, -0.4), 6.2, skin)
	draw_circle(Vector2(2.2, -0.6), 6.4, hair)
	draw_circle(Vector2(4.8, -1.2), 4.4, skin)
	_poly([Vector2(9.2, -0.2), Vector2(6.8, -1.4), Vector2(6.8, 1.4)], skin_shadow)
	draw_circle(Vector2(5.2, -2.2), 0.7, Color(0.15, 0.12, 0.1))


func _draw_upright() -> void:
	var theta := global_rotation
	var facing := Vector2(cos(theta), sin(theta) * Settings.tilt).normalized()
	var side := Vector2(-facing.y, facing.x)

	draw_set_transform(
		Settings.view_offset(global_position).rotated(-theta),
		-theta,
		Vector2.ONE
	)

	var tunic := Color(0.46, 0.3, 0.17) if not flash else Color(0.9, 0.45, 0.35)
	var tunic_light := Color(0.58, 0.4, 0.23) if not flash else Color(1.0, 0.6, 0.45)
	var leather := Color(0.36, 0.23, 0.12)
	var leather_dark := Color(0.22, 0.14, 0.07)
	var skin := Color(0.8, 0.62, 0.47) if not flash else Color(1.0, 0.65, 0.5)
	var skin_shadow := Color(0.6, 0.44, 0.32)
	var hair := Color(0.34, 0.21, 0.11)
	var steel := Color(0.72, 0.75, 0.78)
	var wood := Color(0.48, 0.31, 0.15)

	var walk := sin(_phase) * 2.2 * _motion

	_ground_shadow(Vector2(0, 0), 10.0, 0.24)

	# Legs.
	draw_line(Vector2(-2.6, -7), Vector2(-2.6 + walk, -1.2), leather_dark, 3.0)
	draw_line(Vector2(2.6, -7), Vector2(2.6 - walk, -1.2), leather_dark, 3.0)
	draw_circle(Vector2(-2.6 + walk, -1.0), 1.9, leather)
	draw_circle(Vector2(2.6 - walk, -1.0), 1.9, leather)

	# Torso and belt.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5.0, -7), Vector2(5.0, -7), Vector2(5.4, -16), Vector2(-5.4, -16),
	]), tunic)
	draw_line(Vector2(-4.6, -15.2), Vector2(-4.2, -8), tunic_light, 1.3)
	draw_line(Vector2(-5.2, -8.6), Vector2(5.2, -8.6), leather_dark, 2.2)
	draw_circle(Vector2(0.8, -8.6), 1.2, Color(0.75, 0.6, 0.28))

	# Arms.
	var shoulder := Vector2(0, -15)
	draw_line(shoulder + side * 2.0, shoulder + side * 2.0 + facing * 5.0, tunic, 2.6)
	draw_line(shoulder - side * 2.0, shoulder - side * 2.0 + facing * 3.0 - side * 2.5, tunic, 2.4)

	# Boar spear, held forward.
	var spear_base := shoulder - side * 3.0 - facing * 2.0
	var spear_tip := spear_base + facing * 30.0
	draw_line(spear_base, spear_tip, wood, 1.8)
	draw_colored_polygon(PackedVector2Array([
		spear_tip,
		spear_tip - facing * 6.0 + side * 1.7,
		spear_tip - facing * 6.0 - side * 1.7,
	]), steel)
	draw_circle(spear_base + facing * 4.0, 1.6, leather)

	# Head.
	var head := Vector2(0, -22.5) + Vector2(0, sin(_phase * 0.5) * 0.4)
	draw_circle(head, 5.4, skin_shadow)
	draw_circle(head + facing * 0.8, 4.8, skin)
	draw_circle(head - facing * 1.0, 4.6, hair)
	if facing.y > -0.25:
		draw_circle(head + facing * 2.4 + side * 1.1, 0.6, Color(0.15, 0.12, 0.1))
		draw_circle(head + facing * 2.4 - side * 1.1, 0.6, Color(0.15, 0.12, 0.1))
		draw_circle(head + facing * 3.4, 0.9, skin_shadow)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _ground_shadow(at: Vector2, radius: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(at + Vector2(cos(a) * radius, sin(a) * radius * Settings.tilt))
	draw_colored_polygon(pts, Color(0, 0, 0, alpha))
