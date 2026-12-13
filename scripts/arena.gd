extends Node2D
## Forest road ambush — intro briefing, then clear the bandits in two pushes.

const RoadGeometry := preload("res://scripts/road.gd")

signal objective_complete
signal player_failed

enum Bandit { RAIDER, ARCHER, BRUTE }

const STAGE_ONE := [
	{"pos": Vector2(780, 160), "type": Bandit.RAIDER},
	{"pos": Vector2(980, 250), "type": Bandit.ARCHER},
	{"pos": Vector2(880, 480), "type": Bandit.RAIDER},
	{"pos": Vector2(600, 120), "type": Bandit.ARCHER},
	{"pos": Vector2(1100, 400), "type": Bandit.RAIDER},
]

const STAGE_TWO := [
	{"pos": Vector2(1180, 180), "type": Bandit.BRUTE},
	{"pos": Vector2(1050, 560), "type": Bandit.RAIDER},
	{"pos": Vector2(1220, 520), "type": Bandit.ARCHER},
	{"pos": Vector2(760, 620), "type": Bandit.RAIDER},
]

@export var enemy_scene: PackedScene
@export var cover_scene: PackedScene
@export var projectile_scene: PackedScene
@export var pickup_scene: PackedScene
@export var hide_patch_scene: PackedScene

var _enemies_alive: int = 0
var _stage: int = 1
var _finished: bool = false
var _intro_active: bool = true
var _alerted: Dictionary = {}
var _was_detected: bool = false

var _shake_time: float = 0.0
var _shake_duration: float = 0.2
var _shake_strength: float = 5.0

@onready var _player: CharacterBody2D = $World/Player
@onready var _world: Node2D = $World
@onready var _hud: CanvasLayer = $HUD
@onready var _camera: Camera2D = $World/Player/Camera2D


func _ready() -> void:
	if projectile_scene and _player:
		_player.projectile_scene = projectile_scene
	_hud.bind_player(_player)
	_player.died.connect(_on_player_died)
	_player.damaged.connect(_on_player_damaged)
	_spawn_cover()
	_spawn_hide_patches()
	_spawn_group(STAGE_ONE)
	_update_objective()
	_camera.make_current()
	_camera.zoom = Vector2(1.9, 1.9)
	_begin_intro()


func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var falloff := _shake_time / maxf(_shake_duration, 0.001)
		var amount := _shake_strength * falloff
		_camera.offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO


func _add_shake(strength: float, duration: float) -> void:
	if strength >= _shake_strength * (_shake_time / maxf(_shake_duration, 0.001)):
		_shake_strength = strength
		_shake_duration = duration
		_shake_time = duration


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if _intro_active:
		if event.is_action_pressed("confirm_intro") or event.is_action_pressed("fire") or event.is_action_pressed("restart"):
			_end_intro()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _begin_intro() -> void:
	_intro_active = true
	_player.combat_enabled = false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if "combat_enabled" in enemy:
			enemy.combat_enabled = false
	SFX.start_ambient()
	SFX.play("intro", -4.0)
	_hud.show_intro(
		"GREENCLOAK",
		"The Forest Road",
		"Bandits have sealed the oak road to the border villages.\nYour master sent you alone — quiet as mist, quick as a hawk.\n\nSlip through the tall grass. Keep to cover. Strike from behind (F) before they see you.\nLongbow for distance. Knives up close. Atlatl when you need a killing throw.\n\nClear the road.",
		"Press Space or click to begin"
	)
	_hud.set_objective("Briefing…")


func _end_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	_hud.hide_intro()
	_player.combat_enabled = true
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if "combat_enabled" in enemy:
			enemy.combat_enabled = true
	_update_objective()


func _spawn_cover() -> void:
	var layouts := [
		{"pos": Vector2(320, 260), "size": Vector2(90, 30), "kind": "log", "rot": 0.2},
		{"pos": Vector2(520, 180), "size": Vector2(56, 56), "kind": "rock", "rot": 0.0},
		{"pos": Vector2(700, 340), "size": Vector2(110, 28), "kind": "wall", "rot": -0.15},
		{"pos": Vector2(420, 430), "size": Vector2(64, 64), "kind": "tree", "rot": 0.0},
		{"pos": Vector2(860, 220), "size": Vector2(80, 28), "kind": "log", "rot": 0.4},
		{"pos": Vector2(940, 420), "size": Vector2(50, 50), "kind": "rock", "rot": 0.3},
		{"pos": Vector2(240, 480), "size": Vector2(70, 70), "kind": "tree", "rot": 0.0},
		{"pos": Vector2(640, 520), "size": Vector2(100, 26), "kind": "wall", "rot": 0.1},
		{"pos": Vector2(1080, 300), "size": Vector2(60, 60), "kind": "tree", "rot": 0.0},
		{"pos": Vector2(160, 200), "size": Vector2(48, 48), "kind": "rock", "rot": 0.0},
		{"pos": Vector2(180, 330), "size": Vector2(44, 44), "kind": "rock", "rot": 0.0},
		{"pos": Vector2(300, 390), "size": Vector2(78, 26), "kind": "log", "rot": -0.3},
		{"pos": Vector2(320, 160), "size": Vector2(68, 68), "kind": "tree", "rot": 0.0},
		{"pos": Vector2(480, 540), "size": Vector2(58, 58), "kind": "rock", "rot": 0.5},
		{"pos": Vector2(600, 440), "size": Vector2(66, 66), "kind": "tree", "rot": 0.0},
		{"pos": Vector2(760, 140), "size": Vector2(46, 46), "kind": "rock", "rot": 0.0},
		{"pos": Vector2(840, 520), "size": Vector2(88, 28), "kind": "log", "rot": 0.3},
		{"pos": Vector2(1000, 180), "size": Vector2(92, 26), "kind": "wall", "rot": 0.2},
		{"pos": Vector2(1160, 340), "size": Vector2(54, 54), "kind": "rock", "rot": 0.1},
		{"pos": Vector2(1240, 460), "size": Vector2(62, 62), "kind": "tree", "rot": 0.0},
		{"pos": Vector2(980, 600), "size": Vector2(80, 24), "kind": "wall", "rot": -0.1},
	]
	for spec in layouts:
		var at: Vector2 = spec.pos
		var size: Vector2 = spec.size
		var rot: float = spec.rot
		# Ruined walls belong beside the road, never across it.
		if spec.kind == "wall":
			at = RoadGeometry.keep_clear(at, size, rot)
		var cover := cover_scene.instantiate()
		cover.position = at
		cover.cover_size = size
		cover.kind = spec.kind
		cover.rotation = rot
		_world.add_child(cover)


func _spawn_hide_patches() -> void:
	if hide_patch_scene == null:
		return
	var spots := [
		{"pos": Vector2(380, 330), "r": 64.0},
		{"pos": Vector2(620, 250), "r": 72.0},
		{"pos": Vector2(760, 470), "r": 66.0},
		{"pos": Vector2(1010, 330), "r": 70.0},
		{"pos": Vector2(200, 420), "r": 58.0},
		{"pos": Vector2(1180, 440), "r": 64.0},
		{"pos": Vector2(540, 600), "r": 60.0},
		{"pos": Vector2(900, 150), "r": 58.0},
	]
	for spot in spots:
		var patch := hide_patch_scene.instantiate()
		patch.position = spot.pos
		patch.patch_radius = spot.r
		_world.add_child(patch)


func _spawn_group(specs: Array, hunt: bool = false) -> void:
	for spec in specs:
		var enemy := enemy_scene.instantiate()
		enemy.position = spec.pos
		enemy.archetype = spec.type
		enemy.projectile_scene = projectile_scene
		enemy.combat_enabled = not _intro_active
		enemy.hunting = hunt and spec.type == Bandit.BRUTE
		enemy.died.connect(_on_enemy_died)
		if enemy.has_signal("alert_changed"):
			enemy.alert_changed.connect(_on_enemy_alert_changed.bind(enemy))
		_world.add_child(enemy)
		_enemies_alive += 1


func _on_enemy_alert_changed(alerted: bool, enemy: Node) -> void:
	var id := enemy.get_instance_id()
	if alerted:
		_alerted[id] = true
		if _stage == 1 and not _finished:
			_was_detected = true
	else:
		_alerted.erase(id)
	if _hud:
		_hud.set_spotted(not _alerted.is_empty())


func _on_enemy_died(at: Vector2, archetype: int) -> void:
	_enemies_alive = maxi(0, _enemies_alive - 1)
	_drop_loot(at, archetype)
	if _enemies_alive > 0:
		_update_objective()
		return

	if _stage == 1 and not _finished:
		_start_stage_two()
	elif not _finished:
		_finished = true
		SFX.play("victory", -2.0)
		_hud.show_banner(_victory_text(), Color(0.7, 0.9, 0.55))
		_hud.set_objective("Objective complete · Enter to restart")
		objective_complete.emit()


func _victory_text() -> String:
	if _was_detected:
		return "Road secured — but they saw you coming."
	return "Road secured in silence — a true greencloak."


func _start_stage_two() -> void:
	_stage = 2
	SFX.play("intro", -7.0)
	_hud.flash_banner("The bandit captain sounds the horn!", Color(0.95, 0.72, 0.4), 2.4)
	_spawn_group(STAGE_TWO, true)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if "combat_enabled" in enemy:
			enemy.combat_enabled = true
	_update_objective()


func _drop_loot(at: Vector2, archetype: int) -> void:
	if pickup_scene == null:
		return
	var kind := -1
	match archetype:
		Bandit.BRUTE:
			kind = 0 # HEALTH
		Bandit.ARCHER:
			if randf() < 0.65:
				kind = 1 # AMMO
		_:
			var roll := randf()
			if roll < 0.35:
				kind = 1
			elif roll < 0.6:
				kind = 0
	if kind < 0:
		return
	var pickup := pickup_scene.instantiate()
	pickup.kind = kind
	pickup.position = at + Vector2(randf_range(-10, 10), randf_range(-10, 10))
	_world.add_child(pickup)


func _on_player_damaged(amount: float) -> void:
	_add_shake(minf(10.0, 3.0 + amount * 0.25), 0.25)


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	SFX.play("defeat", -2.0)
	_hud.show_banner("You fall among the oaks…", Color(0.9, 0.4, 0.35))
	_hud.set_objective("Defeat · Enter to try again")
	player_failed.emit()


func _update_objective() -> void:
	if _finished or _intro_active:
		return
	if _stage == 1:
		_hud.set_objective("Clear the forest road — %d bandits remain" % _enemies_alive)
	else:
		_hud.set_objective("Face the bandit captain — %d remain" % _enemies_alive)
