extends StaticBody2D
## Solid cover prop — blocks projectiles; nearby zone lets the ranger take cover.
## Each prop is drawn as a shaded 2.5D piece of scenery (top face + side face,
## a consistent upper-left key light, and a soft contact shadow).

@export var cover_size: Vector2 = Vector2(72, 28)
@export var kind: String = "rock" # rock, log, wall, tree

## How tall the prop stands. A shot can arc over anything no taller than its clearance.
const COVER_HEIGHTS := {
	"log": 1.0,
	"rock": 1.6,
	"wall": 3.0,
	"tree": 3.0,
}

var cover_height: float = 1.6
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("cover")
	cover_height = COVER_HEIGHTS.get(kind, 2.0)
	_rng.seed = get_instance_id()
	_build()
	Settings.view_changed.connect(queue_redraw)
	queue_redraw()


func get_cover_height() -> float:
	return cover_height


func _build() -> void:
	var shape := RectangleShape2D.new()
	shape.size = cover_size
	$CollisionShape2D.shape = shape

	if kind == "tree":
		var r := mini(cover_size.x, cover_size.y) * 0.55
		shape.size = Vector2(r * 1.6, r * 1.6)

	var zone: Area2D = $CoverZone
	zone.add_to_group("cover_zone")
	var zone_shape := RectangleShape2D.new()
	zone_shape.size = cover_size + Vector2(48, 48)
	$CoverZone/CollisionShape2D.shape = zone_shape


func _draw() -> void:
	# Re-seed on every draw so generated detail never changes between redraws.
	_rng.seed = get_instance_id()
	var off := Settings.view_offset(global_position).rotated(-rotation)
	if kind == "tree":
		draw_set_transform(off, 0.0, Vector2.ONE)
	else:
		draw_set_transform(off, 0.0, Vector2(1.0, Settings.tilt))
	match kind:
		"log":
			_draw_log()
		"wall":
			_draw_wall()
		"tree":
			_draw_tree()
		_:
			_draw_rock()


func _shadow(offset: Vector2, radius: Vector2, alpha: float = 0.28) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(offset + Vector2(cos(a) * radius.x, sin(a) * radius.x * 0.55))
	draw_colored_polygon(pts, Color(0, 0, 0, alpha))


func _ring(radius: Vector2, count: int, jitter: float = 0.0, scale: float = 1.0, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in count:
		var a := TAU * i / count
		var j := 1.0 + (_rng.randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
		pts.append(Vector2(cos(a) * radius.x, sin(a) * radius.y) * scale * j + offset)
	return pts


# --- Rock ---------------------------------------------------------------

func _draw_rock() -> void:
	var r := minf(cover_size.x, cover_size.y) * 0.5
	_shadow(Vector2(3, 5), Vector2(r * 1.05, r * 0.7))

	var base := _ring(Vector2(r, r * 0.8), 11, 0.16)
	var side := PackedVector2Array()
	for p in base:
		side.append(p + Vector2(3.0, 4.0))
	draw_colored_polygon(side, Color(0.22, 0.23, 0.2))
	draw_colored_polygon(base, Color(0.36, 0.37, 0.34))

	var top := _ring(Vector2(r, r * 0.8), 11, 0.0, 0.74, Vector2(-1.5, -2.0))
	draw_colored_polygon(top, Color(0.48, 0.49, 0.45))
	var cap := _ring(Vector2(r, r * 0.8), 11, 0.0, 0.44, Vector2(-3.0, -3.5))
	draw_colored_polygon(cap, Color(0.58, 0.59, 0.54))

	# Cracks.
	for i in 3:
		var a := _rng.randf() * TAU
		var start := Vector2(cos(a), sin(a)) * r * 0.25
		var mid := start + Vector2(cos(a + 0.5), sin(a + 0.5)) * r * 0.32
		var end := mid + Vector2(cos(a + 0.15), sin(a + 0.15)) * r * 0.28
		draw_polyline(PackedVector2Array([start, mid, end]), Color(0.22, 0.23, 0.2, 0.8), 1.2)

	# Moss gathers on the shaded lower edge.
	for i in 5:
		var a := _rng.randf_range(0.2, PI - 0.2)
		var p := Vector2(cos(a), sin(a)) * r * _rng.randf_range(0.45, 0.8)
		draw_circle(p, _rng.randf_range(2.5, 5.0), Color(0.3, 0.45, 0.2, 0.5))


# --- Log ----------------------------------------------------------------

func _draw_log() -> void:
	var half := cover_size * 0.5
	var h := cover_size.y * 0.5
	_shadow(Vector2(2, 4), Vector2(half.x, h * 0.9))

	# Underside / side of the trunk.
	draw_rect(Rect2(Vector2(-half.x + 1.5, -h + 3.5), cover_size), Color(0.24, 0.15, 0.07))
	# Rounded body.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-half.x, 0), Vector2(-half.x + h * 0.55, -h), Vector2(half.x - h * 0.55, -h),
		Vector2(half.x, 0), Vector2(half.x - h * 0.55, h), Vector2(-half.x + h * 0.55, h)
	]), Color(0.42, 0.28, 0.14))
	# Lit crown.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-half.x + 3, -h * 0.35), Vector2(-half.x + h * 0.55, -h + 1.5),
		Vector2(half.x - h * 0.55, -h + 1.5), Vector2(half.x - 3, -h * 0.35)
	]), Color(0.55, 0.38, 0.19))
	draw_line(
		Vector2(-half.x + h * 0.6, -h + 2.5), Vector2(half.x - h * 0.6, -h + 2.5),
		Color(0.64, 0.46, 0.24), 1.6
	)

	# Bark grain.
	for i in 10:
		var y := _rng.randf_range(-h + 3.0, h - 3.0)
		var x0 := _rng.randf_range(-half.x + 4.0, half.x * 0.35)
		var pts := PackedVector2Array()
		for k in 4:
			pts.append(Vector2(x0 + k * cover_size.x * 0.16, y + sin(k * 1.7 + i) * 1.6))
		draw_polyline(pts, Color(0.3, 0.19, 0.09, 0.75), 1.1)

	# Cut end with growth rings.
	var cap := Vector2(half.x - 1.0, 0)
	draw_circle(cap, h * 0.98, Color(0.52, 0.38, 0.2))
	for i in 3:
		draw_arc(cap, h * (0.75 - i * 0.22), 0, TAU, 18, Color(0.36, 0.25, 0.12), 1.0)
	draw_circle(cap, h * 0.18, Color(0.3, 0.2, 0.1))

	# Moss on the shaded side.
	for i in 5:
		var p := Vector2(_rng.randf_range(-half.x + 8, half.x - 10), _rng.randf_range(0, h - 2))
		draw_circle(p, _rng.randf_range(2.0, 4.2), Color(0.32, 0.48, 0.2, 0.5))


# --- Ruined wall --------------------------------------------------------

func _draw_wall() -> void:
	var half := cover_size * 0.5
	# Compensate for the view tilt so the wall face keeps its on-screen height.
	var depth := clampf(8.0 / Settings.tilt, 8.0, 16.0)
	_shadow(Vector2(2, 3), Vector2(half.x, half.y * 0.9))

	var top := Rect2(Vector2(-half.x, -half.y), Vector2(cover_size.x, cover_size.y - depth))
	var front := Rect2(Vector2(-half.x, top.end.y), Vector2(cover_size.x, depth))

	# Front face of the ruin, in shadow.
	_draw_bricks(front, 2, Color(0.36, 0.34, 0.3), Color(0.2, 0.19, 0.17))
	# Top face, catching the light.
	_draw_bricks(
		top,
		maxi(1, int(round(top.size.y / 8.0))),
		Color(0.55, 0.53, 0.46),
		Color(0.32, 0.31, 0.27)
	)

	# Moss creeping over the base and a couple of cracks.
	for i in 4:
		var p := Vector2(
			_rng.randf_range(-half.x + 4, half.x - 4),
			_rng.randf_range(top.end.y - 2, half.y)
		)
		draw_circle(p, _rng.randf_range(2.0, 4.5), Color(0.3, 0.46, 0.2, 0.5))
	for i in 2:
		var p := Vector2(
			_rng.randf_range(-half.x + 6, half.x - 6),
			_rng.randf_range(-half.y + 2, top.end.y)
		)
		draw_polyline(PackedVector2Array([
			p,
			p + Vector2(_rng.randf_range(-5, 5), _rng.randf_range(3, 7)),
			p + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(6, 12)),
		]), Color(0.2, 0.19, 0.17, 0.8), 1.2)


func _draw_bricks(rect: Rect2, rows: int, base: Color, mortar: Color) -> void:
	draw_rect(rect, mortar)
	var row_h := rect.size.y / rows
	# One brick size per face keeps the courses even.
	var brick_w := 15.0
	for row in rows:
		var y := rect.position.y + row * row_h
		# Running bond: every other course is offset by half a brick.
		var offset := brick_w * 0.5 * (row % 2)
		var x := rect.position.x - offset
		while x < rect.end.x:
			var bx := maxf(x, rect.position.x + 1.0)
			var bw := minf(x + brick_w - 2.0, rect.end.x - 1.0) - bx
			if bw > 4.0:
				var tone := base.lerp(base.darkened(0.18), _rng.randf())
				var brick := Rect2(Vector2(bx, y + 1.0), Vector2(bw, row_h - 2.0))
				draw_rect(brick, tone)
				draw_line(brick.position, brick.position + Vector2(brick.size.x, 0), Color(1, 1, 1, 0.08), 1.0)
				draw_line(
					brick.position + Vector2(0, brick.size.y),
					brick.position + brick.size,
					Color(0, 0, 0, 0.18),
					1.0
				)
			x += brick_w
	# A few missing bricks show the rubble behind the face.
	for i in 3:
		var p := Vector2(
			_rng.randf_range(rect.position.x + 4, rect.end.x - 8),
			_rng.randf_range(rect.position.y + 2, rect.end.y - 4)
		)
		draw_rect(
			Rect2(p, Vector2(_rng.randf_range(4, 8), _rng.randf_range(2, 4))),
			mortar.darkened(0.2)
		)


# --- Tree ---------------------------------------------------------------

func _draw_tree() -> void:
	var r := mini(cover_size.x, cover_size.y) * 0.55
	var canopy := r * 1.45
	# In the tilted view the tree stands up: the canopy rises above the base.
	var lift := canopy * 0.9 if Settings.is_tilted() else 0.0
	_shadow(Vector2(7, 9), Vector2(canopy * 0.95, canopy * 0.6), 0.3)

	# Root flare and trunk.
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		var dir := Vector2(cos(a), sin(a))
		draw_colored_polygon(PackedVector2Array([
			dir * 2.0 + dir.orthogonal() * 2.5,
			dir * (9.0 + _rng.randf_range(0, 4)),
			dir * 2.0 - dir.orthogonal() * 2.5,
		]), Color(0.34, 0.22, 0.11))
	draw_circle(Vector2.ZERO, 7.0, Color(0.4, 0.27, 0.13))
	draw_circle(Vector2(-1.5, -1.5), 4.0, Color(0.48, 0.33, 0.16))
	for i in 4:
		draw_arc(Vector2.ZERO, 3.0 + i * 1.2, 0.4, 2.4, 8, Color(0.28, 0.18, 0.09, 0.8), 0.9)
	if lift > 0.0:
		draw_line(Vector2.ZERO, Vector2(0, -lift), Color(0.34, 0.22, 0.11), 9.0)
		draw_line(Vector2(-2, 0), Vector2(-2, -lift), Color(0.47, 0.32, 0.15), 3.0)

	# Canopy clusters: dark base, mid body, lit crown.
	var clusters: Array[Dictionary] = []
	for i in 16:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * canopy
		clusters.append({
			"p": Vector2(cos(a), sin(a)) * d + Vector2(-2.0, -3.0 - lift),
			"r": _rng.randf_range(canopy * 0.28, canopy * 0.5),
		})
	for c in clusters:
		draw_circle(c.p + Vector2(2.5, 3.5), c.r, Color(0.08, 0.15, 0.07))
	for c in clusters:
		draw_circle(c.p, c.r, Color(0.16, 0.3, 0.13))
	for c in clusters:
		draw_circle(c.p + Vector2(-1.5, -2.0), c.r * 0.72, Color(0.22, 0.38, 0.16))
	for c in clusters:
		draw_circle(c.p + Vector2(-3.0, -4.0), c.r * 0.38, Color(0.3, 0.48, 0.2))

	# Leaf speckles.
	for i in 26:
		var a := _rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * canopy
		draw_circle(p + Vector2(-2, -3 - lift), _rng.randf_range(0.8, 1.8), Color(0.4, 0.58, 0.26, 0.7))
