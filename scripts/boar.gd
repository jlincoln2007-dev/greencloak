extends CharacterBody2D
## Wild boar — grazes, notices a threat, paws the ground, then charges in a
## straight line. It cannot be taken down silently; it must be shot.

signal died(at: Vector2)
signal struck(target: Node2D, damage: float)

enum State { GRAZE, ALERT, TELEGRAPH, CHARGE, RECOVER, DEAD }

@export var max_health: float = 170.0
@export var notice_radius: float = 300.0
@export var walk_speed: float = 64.0
@export var chase_speed: float = 180.0
@export var charge_speed: float = 520.0
@export var contact_damage: float = 28.0
## A boar that has already found its quarry (the second boar, going for Horace).
@export var hostile_from_start: bool = false

var health: float
var target: Node2D
var combat_enabled: bool = false
var state: State = State.GRAZE

var _player: Node2D
var _home: Vector2
var _wander_target: Vector2
var _wander_timer: float = 0.0
var _state_time: float = 0.0
var _charge_dir: Vector2 = Vector2.RIGHT
var _damage_timer: float = 0.0

@onready var _sprite: Node2D = $BoarSprite
@onready var _hit_flash: Timer = $HitFlash


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("noise_listeners")
	health = max_health
	_home = global_position
	_wander_target = _home
	_player = get_tree().get_first_node_in_group("player")
	if target == null:
		target = _player


func set_target(node: Node2D) -> void:
	target = node


func _physics_process(delta: float) -> void:
	_damage_timer = maxf(0.0, _damage_timer - delta)
	if state == State.DEAD:
		return
	if not combat_enabled:
		velocity = Vector2.ZERO
		return
	if target == null or not is_instance_valid(target):
		target = _player
	if target == null or not is_instance_valid(target):
		velocity = Vector2.ZERO
		return

	_state_time -= delta
	match state:
		State.GRAZE:
			_do_graze(delta)
		State.ALERT:
			_do_alert(delta)
		State.TELEGRAPH:
			_do_telegraph(delta)
		State.CHARGE:
			_do_charge(delta)
		State.RECOVER:
			_do_recover(delta)

	move_and_slide()
	if state == State.CHARGE and get_slide_collision_count() > 0:
		_set_state(State.RECOVER)
	_check_contact()
	queue_redraw()


func _do_graze(delta: float) -> void:
	velocity = Vector2.ZERO
	if hostile_from_start or global_position.distance_to(target.global_position) <= notice_radius:
		_set_state(State.ALERT)
		return

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(2.0, 4.0)
		_wander_target = _home + Vector2(randf_range(-80, 80), randf_range(-80, 80))
	var to_target := _wander_target - global_position
	if to_target.length() < 12.0:
		rotation += sin(Time.get_ticks_msec() * 0.001) * delta * 0.3
	else:
		var dir := to_target.normalized()
		velocity = dir * walk_speed
		rotation = lerp_angle(rotation, dir.angle(), delta * 3.0)


func _do_alert(delta: float) -> void:
	velocity = Vector2.ZERO
	_face_target(delta * 8.0)
	if _state_time <= 0.0:
		_set_state(State.TELEGRAPH)


func _do_telegraph(delta: float) -> void:
	velocity = Vector2.ZERO
	_face_target(delta * 10.0)
	if _state_time <= 0.0:
		_charge_dir = (target.global_position - global_position).normalized()
		rotation = _charge_dir.angle()
		_set_state(State.CHARGE)


func _do_charge(_delta: float) -> void:
	velocity = _charge_dir * charge_speed
	if _state_time <= 0.0:
		_set_state(State.RECOVER)


func _do_recover(delta: float) -> void:
	velocity = Vector2.ZERO
	_face_target(delta * 5.0)
	if _state_time <= 0.0:
		_set_state(State.ALERT)


func _face_target(delta: float) -> void:
	var to_target := target.global_position - global_position
	if to_target.length_squared() > 1.0:
		rotation = lerp_angle(rotation, to_target.angle(), delta)


func _check_contact() -> void:
	if _damage_timer > 0.0 or target == null or not is_instance_valid(target):
		return
	if global_position.distance_to(target.global_position) > 34.0:
		return
	if target.has_method("take_damage"):
		target.take_damage(contact_damage)
		struck.emit(target, contact_damage)
		_damage_timer = 0.8


func _set_state(next: State) -> void:
	state = next
	match next:
		State.GRAZE:
			_state_time = 0.0
		State.ALERT:
			_state_time = 0.35
		State.TELEGRAPH:
			_state_time = 0.65
		State.CHARGE:
			_state_time = 0.9
		State.RECOVER:
			_state_time = 0.9
		State.DEAD:
			_state_time = 0.0
	queue_redraw()


func hear_noise(at: Vector2, radius: float) -> void:
	if state == State.DEAD or not combat_enabled:
		return
	if global_position.distance_to(at) > radius:
		return
	if state == State.GRAZE:
		_set_state(State.ALERT)


func take_damage(amount: float) -> void:
	if state == State.DEAD:
		return
	health -= amount
	if _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(true)
	_hit_flash.start()
	SFX.play_varied("hit", -3.0)
	if state == State.GRAZE or state == State.ALERT:
		_set_state(State.ALERT)
	if health <= 0.0:
		_die()


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	SFX.play_varied("enemy_death", -2.0)
	died.emit(global_position)
	collision_layer = 0
	collision_mask = 0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _on_hit_flash_timeout() -> void:
	if state != State.DEAD and _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(false)


func _draw() -> void:
	if not combat_enabled or state == State.DEAD:
		return
	# A charge warning painted on the ground, in front of the boar.
	if state == State.TELEGRAPH:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))
		var pts := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			var a := lerpf(-0.22, 0.22, float(i) / 8.0)
			pts.append(Vector2(cos(a), sin(a)) * 180.0)
		draw_colored_polygon(pts, Color(0.9, 0.25, 0.15, 0.14))
		draw_line(Vector2.ZERO, Vector2.RIGHT * 180.0, Color(0.95, 0.3, 0.2, 0.45), 2.0)
	elif state == State.CHARGE:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))
		for i in 5:
			var back := Vector2(-16.0 - i * 10.0, randf_range(-8, 8))
			draw_circle(back, randf_range(2.0, 4.5), Color(0.86, 0.9, 0.95, 0.16))
