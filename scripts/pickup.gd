extends Node2D
## Dropped reward: a vitality herb pouch or an ammo bundle.
## Drifts toward the ranger when close, then applies its effect on touch.

enum Kind { HEALTH, AMMO }

const HEALTH_AMOUNT := 25.0

@export var kind: Kind = Kind.HEALTH

var _t: float = 0.0
var _life: float = 24.0
var _collected: bool = false
var _player: Node2D


func _ready() -> void:
	add_to_group("pickups")
	z_index = 2
	_player = get_tree().get_first_node_in_group("player")
	$Area2D.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _life < 4.0:
		visible = fmod(_life, 0.3) > 0.12
	if _player and is_instance_valid(_player) and _player.visible:
		var to_player := _player.global_position - global_position
		if to_player.length() < 110.0:
			global_position += to_player.normalized() * 220.0 * delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Settings.view_offset(global_position), 0.0, Vector2.ONE)
	var bob := sin(_t * 3.0) * 2.0
	var base := Vector2(0, bob)
	var glow := 0.22 + sin(_t * 3.0) * 0.06

	if kind == Kind.HEALTH:
		draw_circle(base, 11.0, Color(0.35, 0.6, 0.3, glow))
		# Leather pouch
		draw_colored_polygon(
			PackedVector2Array([
				base + Vector2(-6, -4), base + Vector2(6, -4),
				base + Vector2(8, 6), base + Vector2(-8, 6)
			]),
			Color(0.45, 0.3, 0.15)
		)
		draw_line(base + Vector2(-6, -4), base + Vector2(6, -4), Color(0.3, 0.2, 0.1), 2.0)
		# Herb sprig
		draw_line(base + Vector2(0, -4), base + Vector2(0, -12), Color(0.25, 0.5, 0.2), 2.0)
		draw_colored_polygon(
			PackedVector2Array([
				base + Vector2(0, -9), base + Vector2(6, -13), base + Vector2(1, -15)
			]),
			Color(0.4, 0.7, 0.3)
		)
		draw_colored_polygon(
			PackedVector2Array([
				base + Vector2(0, -11), base + Vector2(-6, -15), base + Vector2(-1, -17)
			]),
			Color(0.35, 0.62, 0.28)
		)
	else:
		draw_circle(base, 11.0, Color(0.75, 0.6, 0.25, glow))
		# Bundled arrows
		for i in 3:
			var off := Vector2(-4 + i * 4, 3 - i * 1)
			draw_line(base + off + Vector2(-6, 4), base + off + Vector2(6, -6), Color(0.5, 0.35, 0.16), 1.5)
			draw_colored_polygon(
				PackedVector2Array([
					base + off + Vector2(6, -6),
					base + off + Vector2(2, -5),
					base + off + Vector2(5, -2),
				]),
				Color(0.75, 0.78, 0.82)
			)
		# Strap
		draw_line(base + Vector2(-7, -1), base + Vector2(5, 5), Color(0.35, 0.22, 0.1), 2.5)


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	if kind == Kind.HEALTH and body.has_method("needs_health") and not body.needs_health():
		return
	if kind == Kind.AMMO and body.has_method("needs_ammo") and not body.needs_ammo():
		return

	_collected = true
	if kind == Kind.HEALTH:
		if body.has_method("add_health"):
			body.add_health(HEALTH_AMOUNT)
		_float_text("+%d vitality" % int(HEALTH_AMOUNT), Color(0.65, 0.95, 0.5))
	else:
		if body.has_method("refill_ammo"):
			body.refill_ammo()
		_float_text("Quiver refilled", Color(0.95, 0.85, 0.45))

	SFX.play("pickup", -4.0)
	queue_free()


func _float_text(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 12)
	label.position = Settings.project(global_position) + Vector2(-30, -26)
	label.z_index = 5
	get_tree().current_scene.add_child(label)
	var tw := label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 24.0, 0.9)
	tw.tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.15)
	tw.chain().tween_callback(label.queue_free)
