extends CharacterBody2D
## Ranger apprentice — WASD move, mouse aim, weapon swap, cover.

signal health_changed(current: float, maximum: float)
signal ammo_changed(current: int, maximum: int, weapon_name: String)
signal weapon_changed(weapon_name: String)
signal cover_changed(in_cover: bool)
signal hidden_changed(concealed: bool)
signal damaged(amount: float)
signal died

enum Weapon { BOW, KNIVES, ATLATL }

const WEAPON_STATS := {
	Weapon.BOW: {
		"name": "Longbow",
		"max_ammo": 12,
		"cooldown": 0.38,
		"reload": 1.35,
		"damage": 34.0,
		"speed": 540.0,
		"lifetime": 1.55,
		"arc": 1.6, # clears logs and rocks
		"noise": 360.0,
		"kind": 0, # Projectile.Kind.ARROW
	},
	Weapon.KNIVES: {
		"name": "Throwing Knives",
		"max_ammo": 8,
		"cooldown": 0.18,
		"reload": 0.95,
		"damage": 18.0,
		"speed": 620.0,
		"lifetime": 0.55,
		"arc": 0.0, # flat throw
		"noise": 190.0,
		"kind": 1, # KNIFE
	},
	Weapon.ATLATL: {
		"name": "Atlatl",
		"max_ammo": 4,
		"cooldown": 0.85,
		"reload": 1.8,
		"damage": 58.0,
		"speed": 660.0,
		"lifetime": 0.95,
		"arc": 1.0, # clears logs only
		"noise": 440.0,
		"kind": 2, # DART
	},
}

@export var move_speed: float = 210.0
@export var cover_speed: float = 90.0
@export var max_health: float = 100.0
@export var cover_damage_mult: float = 0.35
@export var projectile_scene: PackedScene

var health: float
var weapon: Weapon = Weapon.BOW
var ammo: Dictionary = {
	Weapon.BOW: 12,
	Weapon.KNIVES: 8,
	Weapon.ATLATL: 4,
}
var combat_enabled: bool = false
var in_cover: bool = false
var in_hide_patch: bool = false
var _near_cover: bool = false
var _hide_zones: Array = []
var _alive: bool = true
var _fire_timer: float = 0.0
var _reload_timer: float = 0.0
var _reloading: bool = false
var _takedown_cooldown: float = 0.0
var _footstep_timer: float = 0.0

@onready var _sprite: Node2D = $RangerSprite
@onready var _muzzle: Marker2D = $Muzzle
@onready var _cover_detect: Area2D = $CoverDetect
@onready var _anim_flash: Timer = $HitFlash
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	health = max_health
	_cover_detect.area_entered.connect(_on_cover_area_entered)
	_cover_detect.area_exited.connect(_on_cover_area_exited)
	_cover_detect.body_entered.connect(_on_cover_body_entered)
	_cover_detect.body_exited.connect(_on_cover_body_exited)
	_sync_weapon_visual()
	_emit_ammo()
	health_changed.emit(health, max_health)
	cover_changed.emit(false)
	hidden_changed.emit(false)
	weapon_changed.emit(_weapon_name())


func _physics_process(delta: float) -> void:
	if not _alive or not combat_enabled:
		velocity = Vector2.ZERO
		return

	_fire_timer = maxf(0.0, _fire_timer - delta)
	_takedown_cooldown = maxf(0.0, _takedown_cooldown - delta)
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_reloading = false
			ammo[weapon] = WEAPON_STATS[weapon]["max_ammo"]
			_emit_ammo()

	if Input.is_action_just_pressed("weapon_bow"):
		_set_weapon(Weapon.BOW)
	elif Input.is_action_just_pressed("weapon_knives"):
		_set_weapon(Weapon.KNIVES)
	elif Input.is_action_just_pressed("weapon_atlatl"):
		_set_weapon(Weapon.ATLATL)
	elif Input.is_action_just_pressed("weapon_next"):
		_set_weapon(((int(weapon) + 1) % 3) as Weapon)
	elif Input.is_action_just_pressed("weapon_prev"):
		_set_weapon(((int(weapon) + 2) % 3) as Weapon)

	if Input.is_action_just_pressed("takedown"):
		_try_takedown()

	var want_cover := Input.is_action_pressed("take_cover") and _near_cover
	if want_cover != in_cover:
		in_cover = want_cover
		cover_changed.emit(in_cover)
		hidden_changed.emit(concealed())
		_update_cover_visual()
		if in_cover:
			SFX.play_varied("cover", -4.0)

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := cover_speed if in_cover else move_speed
	velocity = _movement_vector(input_dir) * speed
	move_and_slide()

	# Boots on dry leaves carry: running in the open can be heard.
	_footstep_timer = maxf(0.0, _footstep_timer - delta)
	if velocity.length() > 130.0 and not concealed() and _footstep_timer <= 0.0:
		_footstep_timer = 0.45
		get_tree().call_group("noise_listeners", "hear_noise", global_position, 130.0)

	var mouse := get_global_mouse_position()
	if Settings.is_tilted():
		# Undo the ground-plane foreshortening so aim follows what is on screen.
		mouse.y /= Settings.tilt
	var aim := (mouse - global_position).normalized()
	if aim.length_squared() > 0.001:
		rotation = aim.angle()

	# Keep the camera over the ranger's projected position.
	_camera.position = Settings.view_offset(global_position).rotated(-rotation)

	if Input.is_action_just_pressed("reload") and not _reloading and ammo[weapon] < WEAPON_STATS[weapon]["max_ammo"]:
		_start_reload()

	if Input.is_action_pressed("fire") and not in_cover:
		_try_fire()


func _movement_vector(input_dir: Vector2) -> Vector2:
	if Settings.movement == Settings.Movement.HERO:
		# WASD relative to the ranger's facing: W is forward, A/D strafe.
		return input_dir.rotated(rotation + PI / 2.0)
	return input_dir


func _set_weapon(w: Weapon) -> void:
	if w == weapon:
		return
	_reloading = false
	weapon = w
	_sync_weapon_visual()
	_emit_ammo()
	weapon_changed.emit(_weapon_name())


func _sync_weapon_visual() -> void:
	if _sprite and _sprite.has_method("set_weapon"):
		_sprite.set_weapon(weapon as int)


func _weapon_name() -> String:
	return WEAPON_STATS[weapon]["name"]


func _emit_ammo() -> void:
	ammo_changed.emit(ammo[weapon], WEAPON_STATS[weapon]["max_ammo"], _weapon_name())


func _try_fire() -> void:
	if _reloading or _fire_timer > 0.0:
		return
	if ammo[weapon] <= 0:
		_start_reload()
		return
	if projectile_scene == null:
		return

	var stats: Dictionary = WEAPON_STATS[weapon]
	ammo[weapon] -= 1
	_emit_ammo()
	_fire_timer = stats["cooldown"]
	_play_fire_sfx()
	get_tree().call_group("noise_listeners", "hear_noise", global_position, stats["noise"])

	var proj := projectile_scene.instantiate()
	proj.global_position = _muzzle.global_position
	proj.direction = Vector2.RIGHT.rotated(rotation)
	proj.team = "player"
	if proj.has_method("configure"):
		proj.configure(stats["kind"], stats["speed"], stats["damage"], stats["lifetime"])
	else:
		proj.speed = stats["speed"]
		proj.damage = stats["damage"]
		proj.lifetime = stats["lifetime"]
		proj.kind = stats["kind"]
	# Each weapon looses with its own arc: the bow clears most low cover,
	# the atlatl only the lowest, and knives fly flat.
	if "arc_clearance" in proj:
		proj.arc_clearance = stats["arc"]
	get_tree().current_scene.add_child(proj)

	if ammo[weapon] <= 0:
		_start_reload()


func _play_fire_sfx() -> void:
	match weapon:
		Weapon.KNIVES:
			SFX.play_varied("knife_throw", -2.0)
		Weapon.ATLATL:
			SFX.play_varied("atlatl_fire", -1.0)
		_:
			SFX.play_varied("bow_fire", -2.0)


func _try_takedown() -> void:
	if _takedown_cooldown > 0.0 or not _alive:
		return
	var best = null
	var best_dist := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.has_method("is_takedown_target"):
			continue
		if not enemy.is_takedown_target(global_position):
			continue
		var d := global_position.distance_to(enemy.global_position)
		if d < best_dist:
			best = enemy
			best_dist = d
	if best == null:
		return
	_takedown_cooldown = 0.7
	best.stealth_kill()
	SFX.play_varied("knife_throw", -6.0)


func concealed() -> bool:
	return in_hide_patch or in_cover


func _start_reload() -> void:
	if _reloading:
		return
	_reloading = true
	_reload_timer = WEAPON_STATS[weapon]["reload"]
	SFX.play("reload", -6.0)


func take_damage(amount: float) -> void:
	if not _alive or not combat_enabled:
		return
	var dealt := amount * (cover_damage_mult if in_cover else 1.0)
	health = maxf(0.0, health - dealt)
	health_changed.emit(health, max_health)
	damaged.emit(dealt)
	if _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(true)
	_anim_flash.start()
	SFX.play_varied("player_hurt", -3.0)
	if health <= 0.0:
		_alive = false
		died.emit()
		visible = false
		collision_layer = 0
		collision_mask = 0


func add_health(amount: float) -> void:
	if not _alive:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func needs_health() -> bool:
	return _alive and health < max_health


func refill_ammo() -> void:
	for w in ammo.keys():
		ammo[w] = WEAPON_STATS[w]["max_ammo"]
	_reloading = false
	_emit_ammo()


func needs_ammo() -> bool:
	for w in ammo.keys():
		if ammo[w] < WEAPON_STATS[w]["max_ammo"]:
			return true
	return false


func _update_cover_visual() -> void:
	modulate = Color(0.75, 0.85, 0.75) if in_cover else Color.WHITE
	scale = Vector2(0.92, 0.92) if in_cover else Vector2.ONE


func _on_cover_area_entered(area: Area2D) -> void:
	if area.is_in_group("cover_zone"):
		_near_cover = true
	elif area.is_in_group("hide_zone"):
		if not _hide_zones.has(area):
			_hide_zones.append(area)
		_refresh_hidden()


func _refresh_hidden() -> void:
	var now := not _hide_zones.is_empty()
	if now != in_hide_patch:
		in_hide_patch = now
		hidden_changed.emit(concealed())


func _on_cover_area_exited(area: Area2D) -> void:
	if area.is_in_group("hide_zone"):
		_hide_zones.erase(area)
		_refresh_hidden()
		return
	if area.is_in_group("cover_zone"):
		_near_cover = _cover_detect.get_overlapping_areas().any(
			func(a: Area2D) -> bool: return a.is_in_group("cover_zone")
		)
		if not _near_cover and in_cover:
			in_cover = false
			cover_changed.emit(false)
			hidden_changed.emit(concealed())
			_update_cover_visual()


func _on_cover_body_entered(body: Node2D) -> void:
	if body.is_in_group("cover"):
		_near_cover = true


func _on_cover_body_exited(body: Node2D) -> void:
	if body.is_in_group("cover"):
		_near_cover = _cover_detect.get_overlapping_bodies().any(
			func(b: Node2D) -> bool: return b.is_in_group("cover")
		) or _cover_detect.get_overlapping_areas().any(
			func(a: Area2D) -> bool: return a.is_in_group("cover_zone")
		)
		if not _near_cover and in_cover:
			in_cover = false
			cover_changed.emit(false)
			hidden_changed.emit(concealed())
			_update_cover_visual()


func _on_hit_flash_timeout() -> void:
	if _alive and _sprite and _sprite.has_method("set_flash"):
		_sprite.set_flash(false)
