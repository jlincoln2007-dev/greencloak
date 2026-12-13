extends CharacterBody2D
## Forest bandit. Patrols until it perceives the ranger, then fights.
## Perception is cone-based: cover blocks sight, tall grass conceals,
## and noise draws attention. Losing the ranger sends it searching.

signal died(at: Vector2, archetype: int)
signal alert_changed(alerted: bool)

enum State { IDLE, CHASE, ATTACK, DEAD }
enum Alert { UNAWARE, SUSPICIOUS, ALERT, SEARCHING }
enum Archetype { RAIDER, ARCHER, BRUTE }

const ARCHETYPE_STATS := {
	Archetype.RAIDER: {
		"move_speed": 130.0,
		"max_health": 70.0,
		"detect_range": 420.0,
		"attack_range": 280.0,
		"prefer_melee_range": 55.0,
		"retreat_range": 0.0,
		"fire_cooldown": 1.1,
		"melee_damage": 18.0,
		"melee_cooldown": 0.85,
		"ranged": true,
		"proj_speed": 380.0,
		"proj_damage": 14.0,
		"sprite_scale": 1.0,
	},
	Archetype.ARCHER: {
		"move_speed": 118.0,
		"max_health": 50.0,
		"detect_range": 480.0,
		"attack_range": 430.0,
		"prefer_melee_range": 40.0,
		"retreat_range": 200.0,
		"fire_cooldown": 0.85,
		"melee_damage": 10.0,
		"melee_cooldown": 1.0,
		"ranged": true,
		"proj_speed": 440.0,
		"proj_damage": 11.0,
		"sprite_scale": 0.95,
	},
	Archetype.BRUTE: {
		"move_speed": 148.0,
		"max_health": 140.0,
		"detect_range": 420.0,
		"attack_range": 64.0,
		"prefer_melee_range": 52.0,
		"retreat_range": 0.0,
		"fire_cooldown": 2.0,
		"melee_damage": 30.0,
		"melee_cooldown": 1.15,
		"ranged": false,
		"proj_speed": 0.0,
		"proj_damage": 0.0,
		"sprite_scale": 1.22,
	},
}

@export var archetype: Archetype = Archetype.RAIDER
@export var projectile_scene: PackedScene
## When hunting, the bandit seeks the ranger regardless of distance.
@export var hunting: bool = false
## Training-yard watcher: perceives and reports the ranger, but never attacks.
@export var passive_watcher: bool = false
## Cannot be damaged or silently taken down (used for training sentries).
@export var invulnerable: bool = false

var health: float
var combat_enabled: bool = false
var alert: Alert = Alert.UNAWARE

var move_speed: float = 130.0
var max_health: float = 70.0
var detect_range: float = 420.0
var attack_range: float = 280.0
var prefer_melee_range: float = 55.0
var fire_cooldown: float = 1.1
var melee_damage: float = 18.0
var melee_cooldown: float = 0.85

var _ranged: bool = true
var _retreat_range: float = 0.0
var _proj_speed: float = 380.0
var _proj_damage: float = 14.0
var _strafe_sign: float = 1.0

var _state: State = State.IDLE
var _fire_timer: float = 0.0
var _melee_timer: float = 0.0
var _player: Node2D

var _awareness: float = 0.0
var _last_seen: Vector2 = Vector2.ZERO
var _lost_timer: float = 0.0
var _search_timer: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _wander_target: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0

@onready var _sprite: Node2D = $BanditSprite
@onready var _muzzle: Marker2D = $Muzzle
@onready var _hit_flash: Timer = $HitFlash
@onready var _mark: Node2D = $AlertMark


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("noise_listeners")
	_apply_archetype()
	health = max_health
	_strafe_sign = -1.0 if get_instance_id() % 2 == 0 else 1.0
	_player = get_tree().get_first_node_in_group("player")
	_home = global_position
	_wander_target = _home
	_last_seen = _home


func _apply_archetype() -> void:
	var stats: Dictionary = ARCHETYPE_STATS[archetype]
	move_speed = stats["move_speed"]
	max_health = stats["max_health"]
	detect_range = stats["detect_range"]
	attack_range = stats["attack_range"]
	prefer_melee_range = stats["prefer_melee_range"]
	_retreat_range = stats["retreat_range"]
	fire_cooldown = stats["fire_cooldown"]
	melee_damage = stats["melee_damage"]
	melee_cooldown = stats["melee_cooldown"]
	_ranged = stats["ranged"]
	_proj_speed = stats["proj_speed"]
	_proj_damage = stats["proj_damage"]
	if _sprite:
		_sprite.scale = Vector2.ONE * stats["sprite_scale"]
		if _sprite.has_method("set_style"):
			_sprite.set_style(archetype as int)


func _physics_process(delta: float) -> void:
	if _state == State.DEAD or not combat_enabled:
		velocity = Vector2.ZERO
		return

	_fire_timer = maxf(0.0, _fire_timer - delta)
	_melee_timer = maxf(0.0, _melee_timer - delta)

	if _player == null or not is_instance_valid(_player) or not _player.visible:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	# Honor player combat gate if present.
	if "combat_enabled" in _player and not _player.combat_enabled:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_update_perception(delta)

	match alert:
		Alert.UNAWARE:
			_do_wander(delta)
		Alert.SUSPICIOUS, Alert.SEARCHING:
			_do_investigate(delta)
		Alert.ALERT:
			_do_combat(delta)

	move_and_slide()
	queue_redraw()


# --- Perception ---------------------------------------------------------

func _update_perception(delta: float) -> void:
	var sees := _can_see_player()
	if sees:
		_last_seen = _player.global_position
		_lost_timer = 0.0
		var dist := global_position.distance_to(_last_seen)
		var closeness := clampf(1.0 - dist / maxf(_vision_range(), 1.0), 0.0, 1.0)
		var rate := lerpf(0.5, 1.7, closeness)
		if _player.get("in_cover") == true or _player.get("in_hide_patch") == true:
			rate *= 0.6
		_awareness = minf(1.0, _awareness + rate * delta)
	else:
		_awareness = maxf(0.0, _awareness - 0.5 * delta)
		if alert != Alert.UNAWARE:
			_lost_timer += delta

	if hunting:
		_set_alert(Alert.ALERT)
		return

	match alert:
		Alert.UNAWARE:
			if _awareness >= 0.35:
				_set_alert(Alert.SUSPICIOUS)
		Alert.SUSPICIOUS:
			if _awareness >= 1.0:
				_set_alert(Alert.ALERT)
			elif _awareness <= 0.02 and _lost_timer > 0.8:
				_set_alert(Alert.UNAWARE)
		Alert.ALERT:
			if _awareness <= 0.2 and _lost_timer > 2.5:
				_set_alert(Alert.SEARCHING)
				_search_timer = 4.0
		Alert.SEARCHING:
			if _awareness >= 1.0:
				_set_alert(Alert.ALERT)
			else:
				_search_timer -= delta
				if _search_timer <= 0.0:
					_awareness = 0.0
					_set_alert(Alert.UNAWARE)


func _vision_range() -> float:
	return detect_range if alert != Alert.UNAWARE else detect_range * 0.9


func _can_see_player() -> bool:
	if _player == null or not is_instance_valid(_player) or not _player.visible:
		return false
	var to_player: Vector2 = _player.global_position - global_position
	var dist := to_player.length()
	if dist > _vision_range():
		return false
	# Tall grass hides the ranger unless the bandit is right on top of them.
	if _player.get("in_hide_patch") == true and dist > 70.0:
		return false
	if alert != Alert.ALERT and dist > 1.0:
		var facing := Vector2.RIGHT.rotated(rotation)
		var half := deg_to_rad(60.0 if alert == Alert.UNAWARE else 85.0)
		if facing.dot(to_player / dist) < cos(half):
			return false
	return _has_line_of_sight()


func _has_line_of_sight() -> bool:
	if _player == null:
		return false
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		_player.global_position,
		1 | 16
	)
	query.exclude = [self]
	var hit := space.intersect_ray(query)
	return hit.is_empty()


func _set_alert(a: Alert) -> void:
	if a == alert:
		return
	var was_alerted := alert == Alert.ALERT
	alert = a
	if a == Alert.ALERT:
		_lost_timer = 0.0
	if (a == Alert.ALERT) != was_alerted:
		alert_changed.emit(a == Alert.ALERT)
	_update_mark()


func _update_mark() -> void:
	if _mark == null:
		return
	match alert:
		Alert.ALERT:
			_mark.set_kind(2)
		Alert.SUSPICIOUS, Alert.SEARCHING:
			_mark.set_kind(1)
		_:
			_mark.set_kind(0)


func hear_noise(at: Vector2, radius: float) -> void:
	if _state == State.DEAD or not combat_enabled:
		return
	if global_position.distance_to(at) > radius:
		return
	_last_seen = at
	match alert:
		Alert.UNAWARE:
			_awareness = maxf(_awareness, 0.45)
			_set_alert(Alert.SUSPICIOUS)
		Alert.SUSPICIOUS, Alert.SEARCHING:
			_awareness = maxf(_awareness, 0.6)
		_:
			pass


# --- Behaviors ----------------------------------------------------------

func _do_wander(delta: float) -> void:
	_state = State.IDLE
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.8, 3.6)
		_wander_target = _home + Vector2(randf_range(-120, 120), randf_range(-120, 120))
	var to_target := _wander_target - global_position
	if to_target.length() < 10.0:
		velocity = Vector2.ZERO
		# Idle scan: sweep slowly, the way a sentry would.
		rotation += sin(Time.get_ticks_msec() * 0.001 + _strafe_sign) * delta * 0.35
	else:
		var dir := to_target.normalized()
		velocity = dir * move_speed * 0.32
		rotation = lerp_angle(rotation, dir.angle(), delta * 4.0)
	if global_position.distance_to(_home) > 180.0:
		_wander_target = _home


func _do_investigate(delta: float) -> void:
	_state = State.CHASE
	var to_target := _last_seen - global_position
	if to_target.length() > 14.0:
		var dir := to_target.normalized()
		velocity = dir * move_speed * 0.6
		rotation = lerp_angle(rotation, dir.angle(), delta * 5.0)
	else:
		velocity = Vector2.ZERO
		rotation += delta * 1.1 * _strafe_sign


func _do_combat(_delta: float) -> void:
	var to_player := _player.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized()
	rotation = to_player.angle()

	# A training watcher tracks the ranger with its eyes but never strikes.
	if passive_watcher:
		_state = State.ATTACK
		velocity = Vector2.ZERO
		return

	if dist <= prefer_melee_range:
		_state = State.ATTACK
		velocity = Vector2.ZERO
		_try_melee()
	elif _retreat_range > 0.0 and dist < _retreat_range:
		# Keep distance: back off while loosing arrows.
		_state = State.ATTACK
		var away := (-dir + dir.orthogonal() * 0.55 * _strafe_sign).normalized()
		velocity = away * move_speed
		if _ranged and _has_line_of_sight():
			_try_shoot(dir)
	elif _ranged and dist <= attack_range and _has_line_of_sight():
		_state = State.ATTACK
		var tangent := dir.orthogonal() * _strafe_sign
		velocity = tangent * move_speed * 0.35
		_try_shoot(dir)
	else:
		_state = State.CHASE
		velocity = dir * move_speed


# --- Attacks ------------------------------------------------------------

func _try_shoot(dir: Vector2) -> void:
	if _fire_timer > 0.0 or projectile_scene == null:
		return
	_fire_timer = fire_cooldown
	SFX.play_varied("bow_fire", -8.0)
	var proj := projectile_scene.instantiate()
	proj.global_position = _muzzle.global_position
	proj.direction = dir.rotated(randf_range(-0.055, 0.055))
	proj.team = "enemy"
	if proj.has_method("configure"):
		proj.configure(0, _proj_speed, _proj_damage, 1.4) # ARROW
	else:
		proj.speed = _proj_speed
		proj.damage = _proj_damage
		proj.lifetime = 1.4
	get_tree().current_scene.add_child(proj)


func _try_melee() -> void:
	if _melee_timer > 0.0 or _player == null:
		return
	_melee_timer = melee_cooldown
	if _player.has_method("take_damage"):
		_player.take_damage(melee_damage)


# --- Damage & death -----------------------------------------------------

func take_damage(amount: float) -> void:
	if _state == State.DEAD:
		return
	if invulnerable:
		if _sprite and _sprite.has_method("set_flash"):
			_sprite.set_flash(true)
		_hit_flash.start()
		return
	health -= amount
	if _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(true)
	_hit_flash.start()
	SFX.play_varied("hit", -4.0)
	if _player and is_instance_valid(_player):
		_last_seen = _player.global_position
		_awareness = 1.0
		_set_alert(Alert.ALERT)
	if health <= 0.0:
		_die()


func is_takedown_target(from: Vector2) -> bool:
	if invulnerable:
		return false
	if _state == State.DEAD or alert == Alert.ALERT or alert == Alert.SUSPICIOUS:
		return false
	var to_from := from - global_position
	if to_from.length() > 54.0:
		return false
	var facing := Vector2.RIGHT.rotated(rotation)
	return facing.dot(to_from.normalized()) < -0.1


func stealth_kill() -> void:
	if _state == State.DEAD or invulnerable:
		return
	health = 0.0
	_die(true)


func _die(silent: bool = false) -> void:
	_state = State.DEAD
	_set_alert(Alert.UNAWARE)
	if not silent:
		SFX.play_varied("enemy_death", -3.0)
	died.emit(global_position, archetype as int)
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	# Brief fade-out instead of popping out of existence.
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.28)
	tw.tween_callback(queue_free)


func _on_hit_flash_timeout() -> void:
	if _state != State.DEAD and _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(false)


# --- Feedback -----------------------------------------------------------

func _draw() -> void:
	if _state == State.DEAD or not combat_enabled:
		return
	# The cone lies on the ground, so it foreshortens with the view.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))
	var reach := 150.0
	var fov := deg_to_rad(120.0)
	var col := Color(0.85, 0.85, 0.6, 0.05)
	match alert:
		Alert.SUSPICIOUS:
			col = Color(0.95, 0.8, 0.3, 0.07)
			fov = deg_to_rad(170.0)
		Alert.ALERT:
			col = Color(0.9, 0.3, 0.2, 0.07)
		Alert.SEARCHING:
			col = Color(0.6, 0.7, 0.95, 0.06)
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		var a := -fov * 0.5 + fov * float(i) / 12.0
		pts.append(Vector2(cos(a), sin(a)) * reach)
	draw_colored_polygon(pts, col)
