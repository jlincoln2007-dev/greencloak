extends Node2D
## Top-down greencloak ranger — layered hood and cloak, quiver, held weapon,
## and a light walk cycle. Drawn in local space with +X as the facing direction.

enum WeaponVisual { BOW, KNIVES, ATLATL }

var weapon: WeaponVisual = WeaponVisual.BOW
var flash: bool = false

var _phase: float = 0.0
var _motion: float = 0.0


func set_weapon(w: WeaponVisual) -> void:
	weapon = w
	queue_redraw()


func set_flash(on: bool) -> void:
	flash = on
	queue_redraw()


func _process(delta: float) -> void:
	var speed := 0.0
	var parent := get_parent()
	if parent is CharacterBody2D:
		speed = (parent as CharacterBody2D).velocity.length()
	_motion = lerpf(_motion, clampf(speed / 200.0, 0.0, 1.0), delta * 8.0)
	_phase += delta * (3.5 + 9.0 * _motion)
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
	var cloak_dark := Color(0.07, 0.16, 0.08) if not flash else Color(0.45, 0.16, 0.12)
	var cloak := Color(0.13, 0.3, 0.16) if not flash else Color(0.82, 0.3, 0.22)
	var cloak_light := Color(0.2, 0.4, 0.21) if not flash else Color(1.0, 0.45, 0.32)
	var tunic := Color(0.3, 0.39, 0.23) if not flash else Color(0.9, 0.45, 0.35)
	var tunic_light := Color(0.4, 0.5, 0.29) if not flash else Color(1.0, 0.6, 0.45)
	var leather := Color(0.42, 0.28, 0.14)
	var leather_dark := Color(0.27, 0.17, 0.08)
	var skin := Color(0.8, 0.62, 0.47) if not flash else Color(1.0, 0.65, 0.5)
	var skin_shadow := Color(0.6, 0.44, 0.32)
	var hood := Color(0.11, 0.25, 0.13) if not flash else Color(0.75, 0.26, 0.2)
	var steel := Color(0.72, 0.75, 0.78)
	var wood := Color(0.5, 0.32, 0.15)

	var sway := sin(_phase) * 1.6 * _motion
	var step := sin(_phase) * 2.6 * _motion

	# Contact shadow.
	draw_circle(Vector2(1, 2), 13.0, Color(0, 0, 0, 0.16))
	draw_circle(Vector2(0, 0), 10.5, Color(0, 0, 0, 0.14))

	# --- Cloak, flowing behind (-X) ---
	_poly([
		Vector2(-2, -9), Vector2(-10, -13 + sway), Vector2(-20, -11 + sway),
		Vector2(-24, -4 + sway * 0.5), Vector2(-23, 3 - sway * 0.5),
		Vector2(-18, 12 - sway), Vector2(-9, 13), Vector2(-2, 9)
	], cloak_dark)
	_poly([
		Vector2(-2, -8), Vector2(-8, -10.5 + sway), Vector2(-17, -8 + sway),
		Vector2(-19, -2), Vector2(-17, 6 - sway), Vector2(-8, 10), Vector2(-2, 7)
	], cloak)
	# Rim light on the upper edge.
	_poly([
		Vector2(-3, -8), Vector2(-9, -11 + sway), Vector2(-18, -9 + sway),
		Vector2(-20, -5), Vector2(-16, -7 + sway), Vector2(-8, -8.5), Vector2(-3, -6)
	], cloak_light)
	# Fold creases.
	draw_line(Vector2(-6, -6), Vector2(-18, -6 + sway), cloak_dark, 1.0)
	draw_line(Vector2(-5, 3), Vector2(-16, 7 - sway), cloak_dark, 1.0)
	draw_line(Vector2(-8, -9 + sway), Vector2(-12, 9), cloak_dark, 0.9)

	# --- Legs / boots ---
	_boot(Vector2(-3 + step, -5.5), -0.08, leather, leather_dark)
	_boot(Vector2(-3 - step, 5.5), 0.08, leather, leather_dark)

	# --- Quiver across the back ---
	_poly([
		Vector2(-7, -9), Vector2(-3, -7.5), Vector2(-1, 0.5), Vector2(-5, -1)
	], leather_dark)
	_poly([
		Vector2(-6.5, -8.5), Vector2(-4, -7.5), Vector2(-2.5, -0.5), Vector2(-5, -1.5)
	], leather)
	for i in 3:
		var base := Vector2(-5.5 - i * 1.3, -7.2 + i * 1.7)
		draw_line(base, base + Vector2(-5.5, -1.2), wood, 1.1)
		_poly([
			base + Vector2(-5.5, -1.2), base + Vector2(-8.2, -2.6), base + Vector2(-6.2, 0.4)
		], Color(0.72, 0.3, 0.26))

	# --- Torso ---
	_poly([
		Vector2(7, -6.5), Vector2(2, -8.5), Vector2(-5, -6), Vector2(-6, 4),
		Vector2(0, 7.5), Vector2(6, 5.5)
	], tunic)
	draw_line(Vector2(2, -8), Vector2(6.5, -6), tunic_light, 1.4)
	draw_line(Vector2(2, -7.8), Vector2(-4.5, -5.4), tunic_light, 1.0)
	# Chest strap.
	draw_line(Vector2(5, -6), Vector2(-4, 4.5), leather, 1.8)

	# --- Belt, buckle, pouch ---
	draw_line(Vector2(-4.5, -5.5), Vector2(-4.5, 5.5), leather_dark, 2.6)
	draw_circle(Vector2(-4.4, 0.4), 1.8, Color(0.75, 0.6, 0.28))
	_poly([Vector2(-6.5, 2), Vector2(-2.5, 2), Vector2(-2.5, 6), Vector2(-6.5, 6)], leather)
	draw_line(Vector2(-4.5, 2), Vector2(-4.5, 6), leather_dark, 1.0)

	# --- Arms (off hand -Y, bow hand +Y) ---
	draw_line(Vector2(2, -6), Vector2(10, -4), tunic, 3.6)
	draw_line(Vector2(2, 5), Vector2(9, 3), tunic, 3.6)
	draw_circle(Vector2(10.5, -4), 2.2, leather)
	draw_circle(Vector2(9.5, 3), 2.2, leather)

	# --- Weapon ---
	match weapon:
		WeaponVisual.KNIVES:
			_knife(Vector2(12, -4), -0.25, steel, leather_dark)
			_knife(Vector2(11, 3.5), 0.3, steel, leather_dark)
		WeaponVisual.ATLATL:
			draw_line(Vector2(8, 0.5), Vector2(21, -1), wood, 2.6)
			draw_line(Vector2(9, 1.5), Vector2(25, -1.5), Color(0.55, 0.38, 0.18), 1.6)
			_poly([
				Vector2(25, -1.5), Vector2(21, -3.4), Vector2(21.5, 0.1)
			], steel)
			_poly([Vector2(8, -1.5), Vector2(11, -3), Vector2(12, 1), Vector2(8.5, 2.5)], leather)
		_:
			# Recurve bow with a nocked arrow.
			draw_arc(Vector2(15, 0), 11.0, -1.25, 1.25, 16, wood, 2.4)
			draw_arc(Vector2(15, 0), 11.0, -1.25, 1.25, 16, Color(0.62, 0.42, 0.2), 1.0)
			draw_line(Vector2(18.5, -10.4), Vector2(18.5, 10.4), Color(0.85, 0.8, 0.65), 1.0)
			draw_line(Vector2(13.5, 0), Vector2(23.5, 0), Color(0.6, 0.44, 0.22), 1.2)
			_poly([Vector2(23.5, 0), Vector2(20.8, -1.6), Vector2(20.8, 1.6)], steel)
			draw_circle(Vector2(15, 0), 2.0, leather)

	# --- Head and hood ---
	draw_circle(Vector2(2.5, 0), 7.6, hood)
	draw_circle(Vector2(4.2, 0.2), 4.6, skin)
	draw_circle(Vector2(3.4, -0.2), 4.4, skin_shadow)
	draw_circle(Vector2(4.6, 0.3), 4.0, skin)
	# Nose hint toward the facing direction.
	_poly([Vector2(8.6, 0.3), Vector2(6.2, -1.1), Vector2(6.2, 1.7)], skin_shadow)
	# Hood rim: thick arc over the back half of the head.
	draw_arc(Vector2(2.5, 0), 6.4, 1.35, 4.95, 14, hood, 3.2)
	draw_arc(Vector2(2.5, 0), 7.6, -0.7, 2.9, 16, Color(0.07, 0.16, 0.09), 1.6)
	# Hood point trailing back.
	_poly([
		Vector2(-3.8, -2.5), Vector2(-8.5, 0), Vector2(-3.8, 2.5), Vector2(-2.0, 0)
	], hood)
	# Collar.
	draw_arc(Vector2(0.5, 0), 8.2, -1.2, 1.2, 10, cloak_light, 2.0)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _boot(p: Vector2, ang: float, leather: Color, dark: Color) -> void:
	var dir := Vector2.RIGHT.rotated(ang)
	var n := dir.orthogonal()
	_poly([p - dir * 3 - n * 2.3, p + dir * 4 - n * 1.9, p + dir * 4.5 + n * 2.0, p - dir * 3 + n * 2.3], dark)
	draw_circle(p + dir * 3.1, 1.9, leather)


func _knife(origin: Vector2, ang: float, steel: Color, grip: Color) -> void:
	var dir := Vector2.RIGHT.rotated(ang)
	var n := dir.orthogonal()
	_poly([
		origin - dir * 1.5,
		origin + dir * 2.0 - n * 1.3,
		origin + dir * 9.0,
		origin + dir * 2.0 + n * 1.3
	], steel)
	draw_line(origin - dir * 1.5, origin - dir * 4.5, grip, 2.4)


# --- Tilted view: upright 3/4 ranger -------------------------------------

func _draw_upright() -> void:
	var cloak := Color(0.13, 0.3, 0.16) if not flash else Color(0.82, 0.3, 0.22)
	var cloak_dark := Color(0.07, 0.16, 0.08) if not flash else Color(0.45, 0.16, 0.12)
	var cloak_light := Color(0.2, 0.4, 0.21) if not flash else Color(1.0, 0.45, 0.32)
	var tunic := Color(0.3, 0.39, 0.23) if not flash else Color(0.9, 0.45, 0.35)
	var tunic_light := Color(0.4, 0.5, 0.29) if not flash else Color(1.0, 0.6, 0.45)
	var leather := Color(0.42, 0.28, 0.14)
	var leather_dark := Color(0.27, 0.17, 0.08)
	var skin := Color(0.8, 0.62, 0.47) if not flash else Color(1.0, 0.65, 0.5)
	var skin_shadow := Color(0.6, 0.44, 0.32)
	var hood := Color(0.11, 0.25, 0.13) if not flash else Color(0.75, 0.26, 0.2)
	var steel := Color(0.72, 0.75, 0.78)
	var wood := Color(0.5, 0.32, 0.15)

	var theta := global_rotation
	var facing := Vector2(cos(theta), sin(theta) * Settings.tilt).normalized()
	var side := Vector2(-facing.y, facing.x)
	var walk := sin(_phase) * 2.2 * _motion
	var sway := sin(_phase) * 1.4 * _motion

	# Un-rotate the art frame: the body stays upright, only the facing turns.
	draw_set_transform(
		Settings.view_offset(global_position).rotated(-theta),
		-theta,
		Vector2.ONE
	)

	_ground_shadow(Vector2(1, 1), 9.0, 0.24)

	# Cloak trailing behind the hips (convex trapezoid: front edge, then hem).
	var hip := Vector2(0, -9)
	var back := -facing
	var hem := hip + back * 7.0 + Vector2(0, 2)
	draw_colored_polygon(PackedVector2Array([
		hip - side * 4.2 + Vector2(0, -6),
		hem - side * 8.0,
		hem + side * 8.0,
		hip + side * 4.2 + Vector2(0, -6),
	]), cloak_dark)
	var hem2 := hip + back * 5.5 + Vector2(0, 1)
	draw_colored_polygon(PackedVector2Array([
		hip - side * 3.4 + Vector2(0, -5.5),
		hem2 - side * 6.0,
		hem2 + side * 6.0,
		hip + side * 3.4 + Vector2(0, -5.5),
	]), cloak)
	draw_line(hem2 - side * 6.0, hem2 + side * 6.0, cloak_light, 1.1)

	# Legs and boots.
	draw_line(Vector2(-2.6, -7), Vector2(-2.6 + walk, -1.2), leather_dark, 3.0)
	draw_line(Vector2(2.6, -7), Vector2(2.6 - walk, -1.2), leather_dark, 3.0)
	draw_circle(Vector2(-2.6 + walk, -1.0), 1.9, leather)
	draw_circle(Vector2(2.6 - walk, -1.0), 1.9, leather)

	# Torso and belt.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5.0, -7), Vector2(5.0, -7), Vector2(5.6, -15), Vector2(-5.6, -15)
	]), tunic)
	draw_line(Vector2(-4.6, -14.4), Vector2(-4.2, -8), tunic_light, 1.3)
	draw_line(Vector2(-5.2, -8.6), Vector2(5.2, -8.6), leather_dark, 2.2)
	draw_circle(Vector2(0.8, -8.6), 1.2, Color(0.75, 0.6, 0.28))

	# Quiver over the shoulder.
	var q_base := Vector2(0, -12) - facing * 3.0
	var q_tip := q_base - facing * 2.0 + side * 4.0 + Vector2(0, -5)
	draw_line(q_base, q_tip, leather, 3.4)
	for i in 3:
		var t := q_tip + side * (float(i) - 1.0) * 1.6
		draw_line(t, t + Vector2(0, -4.5), wood, 1.0)
		draw_colored_polygon(PackedVector2Array([
			t + Vector2(0, -4.5), t + Vector2(-1.6, -6.4), t + Vector2(1.0, -6.0)
		]), Color(0.72, 0.3, 0.26))

	# Arms reaching for the weapon.
	var shoulder := Vector2(0, -14)
	var hand := shoulder + facing * 8.0 + side * 2.5
	draw_line(shoulder + side * 1.5, hand, tunic, 2.8)
	draw_line(shoulder - side * 2.0, shoulder - side * 2.0 + facing * 4.0 + side * 3.0, tunic, 2.4)
	_draw_weapon_upright(hand, facing, side, steel, wood, leather_dark)

	# Head and hood.
	var head := Vector2(0, -21.5) + Vector2(0, sin(_phase * 0.5) * 0.4)
	draw_circle(head, 5.6, hood)
	if facing.y > -0.25:
		var face := head + facing * 1.6 + Vector2(0, 0.4)
		draw_circle(face, 3.7, skin)
		draw_circle(face + Vector2(0, 1.0), 2.5, skin_shadow.lerp(skin, 0.45))
		draw_circle(face, 2.8, skin)
		draw_circle(face + facing * 1.9, 0.85, skin_shadow)
		draw_circle(face + side * 1.3 - facing * 0.3, 0.55, Color(0.15, 0.12, 0.1))
		draw_circle(face - side * 1.3 - facing * 0.3, 0.55, Color(0.15, 0.12, 0.1))
	else:
		draw_circle(head - facing * 1.0, 4.2, hood.darkened(0.2))
	draw_arc(head, 5.6, 0.0, TAU, 12, hood.lightened(0.08), 0.8)
	draw_colored_polygon(PackedVector2Array([
		head - facing * 2.0 + side * 3.5,
		head - facing * 7.0,
		head - facing * 2.0 - side * 3.5,
	]), hood)


func _draw_weapon_upright(hand: Vector2, facing: Vector2, side: Vector2, steel: Color, wood: Color, grip: Color) -> void:
	match weapon:
		WeaponVisual.KNIVES:
			for s in [-1.0, 1.0]:
				var o: Vector2 = hand + side * float(s) * 1.2
				draw_colored_polygon(PackedVector2Array([
					o - facing * 1.0 + side * 1.2, o + facing * 8.0, o - facing * 1.0 - side * 1.2
				]), steel)
				draw_line(o - facing * 1.0, o - facing * 3.2, grip, 2.0)
		WeaponVisual.ATLATL:
			draw_line(hand - facing * 2.0, hand + facing * 11.0, wood, 1.8)
			draw_line(hand - facing * 1.0 + side * 1.0, hand + facing * 13.0 - side * 1.0, Color(0.55, 0.38, 0.18), 1.0)
			draw_colored_polygon(PackedVector2Array([
				hand + facing * 13.0 - side * 1.0,
				hand + facing * 10.0 - side * 2.4,
				hand + facing * 10.4 + side * 0.4,
			]), steel)
		_:
			var center := hand + facing * 5.0
			var pts := PackedVector2Array()
			for i in 9:
				var a := lerpf(-1.15, 1.15, float(i) / 8.0)
				pts.append(center + facing * cos(a) * 7.5 + side * sin(a) * 7.5)
			draw_polyline(pts, wood, 1.9)
			draw_line(pts[0], pts[8], Color(0.85, 0.8, 0.65), 0.7)
			draw_line(hand, hand + facing * 13.0, Color(0.6, 0.44, 0.22), 1.0)
			draw_colored_polygon(PackedVector2Array([
				hand + facing * 13.0,
				hand + facing * 10.6 - side * 1.2,
				hand + facing * 10.6 + side * 1.2,
			]), steel)
	draw_circle(hand, 1.6, grip)


func _ground_shadow(at: Vector2, radius: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(at + Vector2(cos(a) * radius, sin(a) * radius * Settings.tilt))
	draw_colored_polygon(pts, Color(0, 0, 0, alpha))
