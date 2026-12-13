extends Node2D
## Top-down forest bandit — ragged leather, shortbow, axe at belt.
## Style variants: raider (brown), archer (green hood), brute (bare-chested, red sash).
## Drawn in local space with +X as the facing direction, with a walk cycle.

enum Style { RAIDER, ARCHER, BRUTE }

var style: Style = Style.RAIDER
var flash: bool = false

var _phase: float = 0.0
var _motion: float = 0.0


func set_style(s: Style) -> void:
	style = s
	queue_redraw()


func set_flash(on: bool) -> void:
	flash = on
	queue_redraw()


func _process(delta: float) -> void:
	var speed := 0.0
	var parent := get_parent()
	if parent is CharacterBody2D:
		speed = (parent as CharacterBody2D).velocity.length()
	_motion = lerpf(_motion, clampf(speed / 140.0, 0.0, 1.0), delta * 8.0)
	_phase += delta * (3.0 + 9.0 * _motion)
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
	var rag := Color(0.38, 0.22, 0.14)
	var rag_dark := Color(0.25, 0.14, 0.1)
	var cloak := Color(0.3, 0.18, 0.11)
	var leather := Color(0.48, 0.3, 0.16)
	var leather_dark := Color(0.3, 0.18, 0.08)
	var skin := Color(0.72, 0.55, 0.42)
	var skin_shadow := Color(0.55, 0.39, 0.29)
	var hair := Color(0.18, 0.11, 0.07)
	var steel := Color(0.62, 0.64, 0.68)
	var steel_light := Color(0.78, 0.8, 0.84)
	var wood := Color(0.4, 0.26, 0.12)
	var sash := Color(0.55, 0.18, 0.14)
	var hood := Color(0.32, 0.3, 0.18)

	match style:
		Style.ARCHER:
			rag = Color(0.3, 0.4, 0.22)
			rag_dark = Color(0.17, 0.25, 0.12)
			cloak = Color(0.22, 0.32, 0.16)
			leather = Color(0.4, 0.3, 0.16)
			sash = Color(0.6, 0.52, 0.2)
			hood = Color(0.2, 0.34, 0.16)
		Style.BRUTE:
			rag = skin
			rag_dark = Color(0.5, 0.32, 0.22)
			cloak = Color(0.32, 0.16, 0.12)
			leather = Color(0.32, 0.2, 0.12)
			sash = Color(0.62, 0.14, 0.12)
			steel = Color(0.5, 0.52, 0.56)
			hood = hair

	if flash:
		rag = Color(0.92, 0.42, 0.32)
		rag_dark = Color(0.8, 0.3, 0.24)
		cloak = Color(0.75, 0.25, 0.2)
		skin = Color(0.95, 0.6, 0.45)
		skin_shadow = Color(0.85, 0.42, 0.3)

	var sway := sin(_phase) * 1.4 * _motion
	var step := sin(_phase) * 2.4 * _motion
	var bulk := 1.25 if style == Style.BRUTE else 1.0

	# Contact shadow.
	draw_circle(Vector2(1, 2), 11.0 * bulk, Color(0, 0, 0, 0.18))
	draw_circle(Vector2(0, 0), 9.0 * bulk, Color(0, 0, 0, 0.14))

	# --- Tattered cloak behind ---
	_poly([
		Vector2(-2, -8), Vector2(-9, -12 + sway), Vector2(-18, -9 + sway),
		Vector2(-20, -2), Vector2(-16, 9 - sway), Vector2(-7, 12), Vector2(-2, 7)
	], cloak.darkened(0.35))
	_poly([
		Vector2(-2, -7), Vector2(-7, -9.5 + sway), Vector2(-15, -7 + sway),
		Vector2(-16, 0), Vector2(-13, 7 - sway), Vector2(-6, 9), Vector2(-2, 6)
	], cloak)
	# Ragged hem notches.
	for i in 3:
		var p := Vector2(-13 + i * 3.5, 6 - i)
		_poly([p, p + Vector2(-2.5, 3.0), p + Vector2(1.5, 2.2)], cloak.darkened(0.35))
	draw_line(Vector2(-5, -5), Vector2(-14, -4 + sway), cloak.darkened(0.4), 0.9)

	# --- Legs ---
	_boot(Vector2(-3 + step, -4.5 * bulk), leather, leather_dark, bulk)
	_boot(Vector2(-3 - step, 4.5 * bulk), leather, leather_dark, bulk)

	# --- Torso ---
	if style == Style.BRUTE:
		_poly([
			Vector2(7, -8), Vector2(1, -10), Vector2(-6, -7), Vector2(-7, 5),
			Vector2(0, 9), Vector2(6, 7)
		], rag)
		# Muscle shading and war paint.
		draw_line(Vector2(4, -5), Vector2(-2, 6), skin_shadow, 1.6)
		draw_line(Vector2(5, -7.5), Vector2(-2, -4), skin_shadow, 1.0)
		draw_line(Vector2(3, -2), Vector2(-4, 1), Color(0.62, 0.14, 0.12), 2.2)
		draw_line(Vector2(4, 2), Vector2(-3, 5), Color(0.62, 0.14, 0.12), 2.2)
	else:
		_poly([
			Vector2(6.5, -6), Vector2(1.5, -8), Vector2(-5, -5.8), Vector2(-6, 4),
			Vector2(-0.5, 7), Vector2(5.5, 5)
		], rag)
		draw_line(Vector2(1.5, -7.5), Vector2(6, -5.5), rag.lightened(0.12), 1.2)

	# --- Sash / belt ---
	draw_line(Vector2(-5, -4.5), Vector2(-4, 4.5), sash, style == Style.BRUTE and 4.0 or 2.6)
	if style == Style.BRUTE:
		_poly([Vector2(-6.5, 2), Vector2(-2.5, 2.5), Vector2(-3.5, 7.5), Vector2(-7, 6.5)], sash)
	else:
		draw_circle(Vector2(-4.6, 0.2), 1.5, Color(0.6, 0.5, 0.25))
		_poly([Vector2(-6.5, 1.5), Vector2(-3, 1.5), Vector2(-3, 5), Vector2(-6.5, 5)], leather_dark)

	# --- Arms ---
	draw_line(Vector2(2, -5.5), Vector2(9, -3.5), rag, 3.4)
	draw_line(Vector2(2, 4.5), Vector2(8.5, 3), rag, 3.4)
	draw_circle(Vector2(9.5, -3.5), 1.9, skin_shadow)
	draw_circle(Vector2(9, 3), 1.9, skin_shadow)

	# --- Weapons ---
	match style:
		Style.BRUTE:
			draw_line(Vector2(6, 0), Vector2(19, 3), wood, 3.2)
			_poly([
				Vector2(17, -4), Vector2(23, -2), Vector2(24, 6), Vector2(18, 8)
			], steel)
			draw_line(Vector2(18, -3), Vector2(22, -1), steel_light, 1.2)
			draw_line(Vector2(19, 5), Vector2(23, 6), steel_light, 1.2)
		Style.ARCHER:
			draw_arc(Vector2(13, 0), 10.5, -1.2, 1.2, 14, wood, 2.2)
			draw_line(Vector2(16.8, -9.8), Vector2(16.8, 9.8), Color(0.82, 0.78, 0.6), 0.9)
			draw_line(Vector2(11, 0), Vector2(20, 0), Color(0.55, 0.4, 0.2), 1.1)
		_:
			draw_arc(Vector2(13, 1), 8.5, -1.0, 1.0, 12, wood, 2.0)
			draw_line(Vector2(13, -6.5), Vector2(13, 8.5), Color(0.8, 0.75, 0.55), 0.8)
			# Hand axe at the hip.
			draw_line(Vector2(-5, 3), Vector2(-5, 9), wood, 1.8)
			_poly([
				Vector2(-9, 2), Vector2(-5, 1), Vector2(-4, 5), Vector2(-9.5, 5.5)
			], steel)

	# --- Head ---
	draw_circle(Vector2(2, 0), 6.4 * (1.05 if style == Style.BRUTE else 1.0), skin)
	draw_circle(Vector2(1.2, -0.4), 5.8, skin_shadow)
	draw_circle(Vector2(2.6, 0.2), 5.4, skin)
	_poly([Vector2(7.6, 0.2), Vector2(5.4, -1.0), Vector2(5.4, 1.5)], skin_shadow)

	match style:
		Style.ARCHER:
			# Pointed hood.
			draw_arc(Vector2(2, 0), 6.6, 1.3, 5.0, 12, hood, 3.4)
			_poly([Vector2(-3.2, -2.2), Vector2(-8.5, 0), Vector2(-3.2, 2.2)], hood)
			draw_arc(Vector2(2, 0), 7.0, -0.6, 2.8, 12, hood.darkened(0.3), 1.2)
		Style.BRUTE:
			# Bald, scarred, topknot.
			draw_circle(Vector2(0.5, 0), 3.2, hair)
			_poly([Vector2(-2, -1.5), Vector2(-7, -0.5), Vector2(-2.5, 1.5)], hair)
			draw_line(Vector2(-1, -4), Vector2(3, -2.5), Color(0.6, 0.3, 0.24), 1.2)
			draw_line(Vector2(5.8, -2.2), Vector2(6.6, -0.6), skin_shadow, 1.0)
			draw_line(Vector2(5.8, 2.2), Vector2(6.6, 0.6), skin_shadow, 1.0)
		_:
			# Bandana + scruffy beard.
			_poly([
				Vector2(0.5, -5.5), Vector2(5.5, -4.2), Vector2(5.2, 4.2),
				Vector2(0.2, 5.2), Vector2(-3.5, 0)
			], hair)
			draw_line(Vector2(-1, -4.5), Vector2(6, -3.2), Color(0.5, 0.2, 0.15), 1.4)
			_poly([Vector2(4.6, 2.2), Vector2(6.8, 0.2), Vector2(5.0, -1.2)], hair)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _boot(p: Vector2, leather: Color, dark: Color, bulk: float) -> void:
	var dir := Vector2.RIGHT
	var n := dir.orthogonal()
	_poly([
		p - dir * 3 - n * 2.2 * bulk, p + dir * 3.8 - n * 1.8 * bulk,
		p + dir * 4.2 + n * 1.8 * bulk, p - dir * 3 + n * 2.2 * bulk
	], dark)
	draw_circle(p + dir * 3.0, 1.7 * bulk, leather)


# --- Tilted view: upright 3/4 bandit -------------------------------------

func _draw_upright() -> void:
	var rag := Color(0.38, 0.22, 0.14)
	var cloak := Color(0.3, 0.18, 0.11)
	var leather := Color(0.48, 0.3, 0.16)
	var leather_dark := Color(0.3, 0.18, 0.08)
	var skin := Color(0.72, 0.55, 0.42)
	var skin_shadow := Color(0.55, 0.39, 0.29)
	var hair := Color(0.18, 0.11, 0.07)
	var steel := Color(0.62, 0.64, 0.68)
	var steel_light := Color(0.78, 0.8, 0.84)
	var wood := Color(0.4, 0.26, 0.12)
	var sash := Color(0.55, 0.18, 0.14)
	var hood := Color(0.32, 0.3, 0.18)

	match style:
		Style.ARCHER:
			rag = Color(0.3, 0.4, 0.22)
			cloak = Color(0.22, 0.32, 0.16)
			leather = Color(0.4, 0.3, 0.16)
			sash = Color(0.6, 0.52, 0.2)
			hood = Color(0.2, 0.34, 0.16)
		Style.BRUTE:
			rag = skin
			cloak = Color(0.32, 0.16, 0.12)
			leather = Color(0.32, 0.2, 0.12)
			sash = Color(0.62, 0.14, 0.12)
			steel = Color(0.5, 0.52, 0.56)
			hood = hair

	if flash:
		rag = Color(0.92, 0.42, 0.32)
		cloak = Color(0.75, 0.25, 0.2)
		skin = Color(0.95, 0.6, 0.45)
		skin_shadow = Color(0.85, 0.42, 0.3)

	var theta := global_rotation
	var facing := Vector2(cos(theta), sin(theta) * Settings.tilt).normalized()
	var side := Vector2(-facing.y, facing.x)
	var walk := sin(_phase) * 2.0 * _motion
	var bulk := 1.25 if style == Style.BRUTE else 1.0

	draw_set_transform(
		Settings.view_offset(global_position).rotated(-theta),
		-theta,
		Vector2.ONE
	)

	_ground_shadow(Vector2(1, 1), 8.5 * bulk, 0.25)

	# Tattered cloak (convex trapezoid: front edge, then hem).
	var hip := Vector2(0, -8)
	var back := -facing
	var hem := hip + back * 6.5 + Vector2(0, 2)
	draw_colored_polygon(PackedVector2Array([
		hip - side * 3.8 + Vector2(0, -5),
		hem - side * 6.5,
		hem + side * 6.5,
		hip + side * 3.8 + Vector2(0, -5),
	]), cloak)
	var hem2 := hip + back * 8.0 + Vector2(0, 2.5)
	draw_colored_polygon(PackedVector2Array([
		hip - side * 4.6 + Vector2(0, -6),
		hem2 - side * 8.0,
		hem2 + side * 8.0,
		hip + side * 4.6 + Vector2(0, -6),
	]), cloak.darkened(0.35))

	# Legs.
	draw_line(Vector2(-2.4 * bulk, -6), Vector2(-2.4 * bulk + walk, -1.2), leather_dark, 2.8 * bulk)
	draw_line(Vector2(2.4 * bulk, -6), Vector2(2.4 * bulk - walk, -1.2), leather_dark, 2.8 * bulk)
	draw_circle(Vector2(-2.4 * bulk + walk, -1.0), 1.8 * bulk, leather)
	draw_circle(Vector2(2.4 * bulk - walk, -1.0), 1.8 * bulk, leather)

	# Torso.
	var tw := 5.0 * bulk
	draw_colored_polygon(PackedVector2Array([
		Vector2(-tw, -6.5 * bulk), Vector2(tw, -6.5 * bulk),
		Vector2(tw * 1.1, -15.0 * bulk), Vector2(-tw * 1.1, -15.0 * bulk)
	]), rag)
	if style == Style.BRUTE:
		draw_line(Vector2(-2, -13), Vector2(2, -8), skin_shadow, 1.4)
		draw_line(Vector2(-4, -11), Vector2(4, -11), Color(0.62, 0.14, 0.12), 1.6)
	else:
		draw_line(Vector2(-4.5, -14), Vector2(-3.5, -7.5), rag.lightened(0.12), 1.2)

	# Sash.
	draw_line(Vector2(-5.0, -8.0), Vector2(5.0, -7.6), sash, 2.4 * bulk)

	# Arms and weapon.
	var shoulder := Vector2(0, -13.5 * bulk)
	var hand := shoulder + facing * 7.5 + side * 2.2
	draw_line(shoulder + side * 1.4, hand, rag, 2.8)
	draw_line(shoulder - side * 2.0, shoulder - side * 2.0 + facing * 3.5 + side * 2.6, rag, 2.4)
	draw_circle(hand, 1.7, skin_shadow)

	match style:
		Style.BRUTE:
			draw_line(hand - facing * 3.0, hand + facing * 10.0, wood, 2.6)
			draw_colored_polygon(PackedVector2Array([
				hand + facing * 10.0 + side * 3.5,
				hand + facing * 10.0 - side * 3.5,
				hand + facing * 6.5 - side * 5.0,
				hand + facing * 6.5 + side * 5.0,
			]), steel)
			draw_line(hand + facing * 8.0 + side * 3.0, hand + facing * 8.0 - side * 3.0, steel_light, 1.0)
		Style.ARCHER:
			var center := hand + facing * 4.5
			var pts := PackedVector2Array()
			for i in 9:
				var a := lerpf(-1.15, 1.15, float(i) / 8.0)
				pts.append(center + facing * cos(a) * 7.0 + side * sin(a) * 7.0)
			draw_polyline(pts, wood, 1.8)
			draw_line(pts[0], pts[8], Color(0.82, 0.78, 0.6), 0.7)
			draw_line(hand, hand + facing * 11.0, Color(0.55, 0.4, 0.2), 0.9)
		_:
			var center := hand + facing * 4.0
			var pts := PackedVector2Array()
			for i in 9:
				var a := lerpf(-1.1, 1.1, float(i) / 8.0)
				pts.append(center + facing * cos(a) * 6.0 + side * sin(a) * 6.0)
			draw_polyline(pts, wood, 1.7)
			draw_line(pts[0], pts[8], Color(0.8, 0.75, 0.55), 0.6)
			# Hand axe at the belt.
			draw_line(Vector2(-4, -6), Vector2(-5, -1), wood, 1.6)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-7, -7), Vector2(-3.5, -7.5), Vector2(-3, -4), Vector2(-7.5, -4.5)
			]), steel)

	# Head: face peeking out of hood / hair.
	var hr := 5.2 * (1.05 if style == Style.BRUTE else 1.0)
	var head := Vector2(0, -20.0 * bulk)
	var cover_col := hair
	if style == Style.ARCHER:
		cover_col = hood
	draw_circle(head, hr, skin)
	draw_circle(head - facing * 1.4, hr * 0.98, cover_col)
	draw_circle(head + facing * 1.8, hr * 0.66, skin)
	draw_circle(head + facing * 2.7, hr * 0.4, skin_shadow)
	if facing.y > -0.3:
		draw_circle(head + facing * 2.2 + side * 1.2, 0.5, Color(0.15, 0.12, 0.1))
		draw_circle(head + facing * 2.2 - side * 1.2, 0.5, Color(0.15, 0.12, 0.1))
	if style == Style.BRUTE:
		draw_line(head - facing * 2.0 + side * 3.0, head - facing * 2.0 - side * 3.0, Color(0.62, 0.14, 0.12), 1.4)
		draw_line(head - facing * 4.5, head - facing * 7.5, hair, 2.0)
	else:
		# Knot of the bandana / hood tail.
		draw_circle(head - facing * hr * 0.9 + side * 2.0, 1.2, cover_col.darkened(0.15))


func _ground_shadow(at: Vector2, radius: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(at + Vector2(cos(a) * radius, sin(a) * radius * Settings.tilt))
	draw_colored_polygon(pts, Color(0, 0, 0, alpha))
