extends Node2D
## Drifting firefly motes over the clearing.

var _flies: Array[Dictionary] = []
var _t: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 20:
		_flies.append({
			"base": Vector2(rng.randf_range(40, 1240), rng.randf_range(80, 680)),
			"phase": rng.randf() * TAU,
			"speed": rng.randf_range(0.35, 1.0),
			"radius": rng.randf_range(8, 26),
		})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for f in _flies:
		var offset: Vector2 = Vector2(
			cos(_t * f.speed + f.phase),
			sin(_t * f.speed * 0.7 + f.phase)
		) * f.radius
		var p: Vector2 = Settings.project(f.base + offset) + Vector2(0, -10)
		var glow := 0.5 + 0.5 * sin(_t * 2.5 + f.phase)
		draw_circle(p, 2.4, Color(0.85, 0.95, 0.5, 0.08 + glow * 0.1))
		draw_circle(p, 1.0, Color(1.0, 0.95, 0.6, 0.45 + glow * 0.45))
