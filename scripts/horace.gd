extends CharacterBody2D
## Horace — the apprentice's rival and friend. He follows the ranger, flees
## from a charging boar, and if he falls the hunt is lost.

signal downed
signal health_changed(current: float, maximum: float)

@export var max_health: float = 100.0
@export var follow_speed: float = 172.0
@export var follow_distance: float = 78.0

var health: float
var follow_target: Node2D
var threat: Node2D
var is_downed: bool = false

@onready var _sprite: Node2D = $HoraceSprite
@onready var _hit_flash: Timer = $HitFlash


func _ready() -> void:
	add_to_group("allies")
	health = max_health
	follow_target = get_tree().get_first_node_in_group("player")
	health_changed.emit(health, max_health)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_downed:
		velocity = Vector2.ZERO
		return
	if follow_target == null or not is_instance_valid(follow_target):
		follow_target = get_tree().get_first_node_in_group("player")

	var desired := Vector2.ZERO
	var fleeing := false
	if threat != null and is_instance_valid(threat):
		var threat_dist := global_position.distance_to(threat.global_position)
		if threat_dist < 240.0:
			fleeing = true
			desired = (global_position - threat.global_position).normalized()
			rotation = lerp_angle(
				rotation,
				(threat.global_position - global_position).angle(),
				delta * 9.0
			)

	if not fleeing and follow_target != null and is_instance_valid(follow_target):
		var to_target := follow_target.global_position - global_position
		if to_target.length() > follow_distance:
			desired = to_target.normalized()
			rotation = lerp_angle(rotation, desired.angle(), delta * 8.0)

	velocity = desired * follow_speed
	move_and_slide()
	queue_redraw()


func take_damage(amount: float) -> void:
	if is_downed:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(true)
	_hit_flash.start()
	SFX.play_varied("player_hurt", -5.0)
	queue_redraw()
	if health <= 0.0:
		_fall()


func _fall() -> void:
	is_downed = true
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	modulate = Color(0.62, 0.42, 0.42)
	if _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(false)
	downed.emit()
	queue_redraw()


func _on_hit_flash_timeout() -> void:
	if not is_downed and _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(false)


func _draw() -> void:
	if is_downed:
		return
	var off := Settings.view_offset(global_position)
	draw_set_transform(off + Vector2(0, -44), 0.0, Vector2.ONE)
	var width := 46.0
	var ratio := clampf(health / max_health, 0.0, 1.0)
	draw_rect(Rect2(-width * 0.5 - 1.0, -1.0, width + 2.0, 7.0), Color(0.04, 0.06, 0.05, 0.8))
	draw_rect(Rect2(-width * 0.5, 0.0, width * ratio, 5.0), Color(0.55, 0.8, 0.4))
	if ratio < 0.35:
		draw_rect(Rect2(-width * 0.5, 0.0, width * ratio, 5.0), Color(0.9, 0.45, 0.3))
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-30, -6),
		"HORACE",
		HORIZONTAL_ALIGNMENT_CENTER,
		60,
		10,
		Color(0.85, 0.86, 0.7, 0.9)
	)
