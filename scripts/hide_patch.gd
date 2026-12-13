extends Area2D
## Tall grass the ranger can slip into. While inside, bandits cannot see
## them from more than a few paces away. Purely a concealment zone: no collision.

@export var patch_radius: float = 70.0:
	set(value):
		patch_radius = value
		queue_redraw()
## Winter reeds: dry stalks and frosted seed heads instead of summer grass.
@export var winter: bool = false:
	set(value):
		winter = value
		queue_redraw()

var _t: float = 0.0
var _tufts: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("hide_zone")
	z_index = -1
	var shape := CircleShape2D.new()
	shape.radius = patch_radius * 0.85
	$CollisionShape2D.shape = shape
	var rng := RandomNumberGenerator.new()
	rng.seed = get_instance_id()
	for i in int(patch_radius * 1.7):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * patch_radius
		_tufts.append({
			"p": Vector2(cos(a), sin(a)) * d,
			"h": rng.randf_range(9.0, 21.0),
			"phase": rng.randf() * TAU,
			"tone": rng.randf(),
		})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))
	# Damp, shaded ground under the stand.
	if winter:
		draw_circle(Vector2.ZERO, patch_radius, Color(0.5, 0.57, 0.67, 0.18))
	else:
		draw_circle(Vector2.ZERO, patch_radius, Color(0.07, 0.13, 0.05, 0.22))
	for t in _tufts:
		var base: Vector2 = t.p
		var sway := sin(_t * 1.6 + t.phase) * 2.6
		var tip := base + Vector2(sway, -t.h)
		var col := Color(0.16, 0.31, 0.13).lerp(Color(0.33, 0.51, 0.22), t.tone)
		if winter:
			col = Color(0.4, 0.36, 0.27).lerp(Color(0.62, 0.55, 0.39), t.tone)
		draw_line(base, tip, col, 1.7)
		draw_line(base + Vector2(2.0, 0), tip + Vector2(2.5, 2.0), col.darkened(0.22), 1.2)
		if t.tone > 0.75:
			draw_circle(tip, 1.2, Color(0.92, 0.94, 0.96, 0.8) if winter else Color(0.85, 0.82, 0.45, 0.7))
