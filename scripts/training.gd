extends "res://scripts/main.gd"
## Halt's training yard — the first trials of a Ranger's apprentice.
##
## Two trials share one score:
##   I.  Cross the yard to the far gate without being seen.
##   II. Hit each practice target with its matching weapon.
## The best score is kept in user:// so the apprentice can always return and
## try to better it. The pause menu links back to the learning area.

const START_POS := Vector2(150, 360)
const GOAL_POS := Vector2(1210, 360)

const STEALTH_BASE := 300
const STEALTH_TIME_BONUS := 120
const DETECTION_PENALTY := 75
const SAVE_PATH := "user://greencloak_training.cfg"

const COVER_LAYOUT := [
	{"pos": Vector2(330, 250), "size": Vector2(84, 28), "kind": "log", "rot": 0.15},
	{"pos": Vector2(470, 350), "size": Vector2(54, 54), "kind": "rock", "rot": 0.0},
	{"pos": Vector2(600, 230), "size": Vector2(64, 64), "kind": "tree", "rot": 0.0},
	{"pos": Vector2(700, 380), "size": Vector2(92, 26), "kind": "wall", "rot": -0.1},
	{"pos": Vector2(840, 260), "size": Vector2(50, 50), "kind": "rock", "rot": 0.0},
	{"pos": Vector2(960, 420), "size": Vector2(86, 28), "kind": "log", "rot": 0.3},
	{"pos": Vector2(1080, 250), "size": Vector2(62, 62), "kind": "tree", "rot": 0.0},
	{"pos": Vector2(1150, 500), "size": Vector2(52, 52), "kind": "rock", "rot": 0.0},
]

const GRASS_SPOTS := [
	{"pos": Vector2(280, 330), "r": 62.0},
	{"pos": Vector2(430, 440), "r": 66.0},
	{"pos": Vector2(620, 300), "r": 68.0},
	{"pos": Vector2(780, 480), "r": 62.0},
	{"pos": Vector2(930, 320), "r": 66.0},
	{"pos": Vector2(1080, 410), "r": 64.0},
	{"pos": Vector2(1180, 280), "r": 56.0},
]

const SENTRIES := [
	{"pos": Vector2(430, 210), "rot": 0.1},
	{"pos": Vector2(760, 430), "rot": PI},
	{"pos": Vector2(1000, 250), "rot": PI * 0.5},
]

const TARGET_SPECS := [
	{"pos": Vector2(1060, 150), "weapon": 0, "points": 100},
	{"pos": Vector2(520, 600), "weapon": 1, "points": 75},
	{"pos": Vector2(850, 600), "weapon": 2, "points": 150},
]

@export var enemy_scene: PackedScene
@export var cover_scene: PackedScene
@export var hide_patch_scene: PackedScene
@export var projectile_scene: PackedScene
@export var target_scene: PackedScene

var score: int = 0
var best_score: int = 0

var _sentries: Array = []
var _targets: Array = []
var _goal: Area2D

var _intro_active: bool = true
var _stealth_done: bool = false
var _weapons_done: bool = false
var _all_done: bool = false
var _finished: bool = false
var _stealth_time: float = 0.0
var _spotted: bool = false
var _alerted: Dictionary = {}
var _penalized: Dictionary = {}

@onready var _world: Node2D = $World
@onready var _hud: CanvasLayer = $HUD
@onready var _player: CharacterBody2D = $World/Player
@onready var _camera: Camera2D = $World/Player/Camera2D


func _ready() -> void:
	super._ready()
	_load_best()
	_player.projectile_scene = projectile_scene
	_hud.bind_player(_player)
	_hud.set_score(score, best_score)
	_hud.set_help(
		"WASD move · Mouse aim · LMB fire · F takedown · 1/2/3 weapons · Shift cover · R reload · Esc pause (Back to Learning)"
	)
	_player.died.connect(_on_player_died)
	_spawn_cover()
	_spawn_grass()
	_spawn_sentries()
	_spawn_targets()
	_spawn_goal()
	_camera.make_current()
	_camera.zoom = Vector2(1.9, 1.9)
	_begin_intro()


func _process(delta: float) -> void:
	if not _intro_active and not _stealth_done and not _finished:
		_stealth_time += delta
	var now := not _alerted.is_empty()
	if now != _spotted:
		_spotted = now
		_hud.set_spotted(now)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if _intro_active:
		if (
			event.is_action_pressed("confirm_intro")
			or event.is_action_pressed("fire")
			or event.is_action_pressed("restart")
		):
			_end_intro()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _begin_intro() -> void:
	_intro_active = true
	_player.combat_enabled = false
	for s in _sentries:
		s.combat_enabled = false
	SFX.start_ambient()
	SFX.play("intro", -4.0)
	_hud.show_intro(
		"THE TRIALS OF THE APPRENTICE",
		"Halt's Training Yard — The Ruins of Gorlan",
		"Before the boar hunt and the ruins beyond, every ranger apprentice must master the quiet arts.\n\n"
		+ "Cross the yard to the far gate without being seen. Then prove your hand with the longbow, the throwing knife, and the atlatl. Your master is watching.\n\n"
		+ "Score high enough and he may call you greencloak.",
		"Press Space or click to begin"
	)
	_hud.set_objective("Briefing…")


func _end_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	_hud.hide_intro()
	_player.combat_enabled = true
	for s in _sentries:
		s.combat_enabled = true
	_refresh_objective()


# --- Yard dressing ------------------------------------------------------

func _spawn_cover() -> void:
	for spec in COVER_LAYOUT:
		var at: Vector2 = spec.pos
		var size: Vector2 = spec.size
		var rot: float = spec.rot
		if spec.kind == "wall":
			at = RoadGeometry.keep_clear(at, size, rot)
		var cover := cover_scene.instantiate()
		cover.position = at
		cover.cover_size = size
		cover.kind = spec.kind
		cover.rotation = rot
		_world.add_child(cover)


func _spawn_grass() -> void:
	if hide_patch_scene == null:
		return
	for spot in GRASS_SPOTS:
		var patch := hide_patch_scene.instantiate()
		patch.position = spot.pos
		patch.patch_radius = spot.r
		_world.add_child(patch)


func _spawn_sentries() -> void:
	for spec in SENTRIES:
		var sentry := enemy_scene.instantiate()
		sentry.position = spec.pos
		sentry.rotation = spec.rot
		sentry.combat_enabled = false
		sentry.passive_watcher = true
		sentry.invulnerable = true
		sentry.projectile_scene = projectile_scene
		sentry.alert_changed.connect(_on_sentry_alert.bind(sentry))
		_world.add_child(sentry)
		_sentries.append(sentry)


func _spawn_targets() -> void:
	for spec in TARGET_SPECS:
		var target := target_scene.instantiate()
		target.position = spec.pos
		target.target_weapon = spec.weapon
		target.base_points = spec.points
		target.required_hits = 3
		target.hit.connect(_on_target_hit)
		target.completed.connect(_on_target_completed)
		_world.add_child(target)
		_targets.append(target)


func _spawn_goal() -> void:
	_goal = Area2D.new()
	_goal.collision_layer = 0
	_goal.collision_mask = 2
	_goal.monitoring = true
	_goal.monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 38.0
	shape.shape = circle
	_goal.add_child(shape)
	_goal.position = GOAL_POS
	_goal.body_entered.connect(_on_goal_body_entered)
	_world.add_child(_goal)


# --- Stealth trial ------------------------------------------------------

func _on_goal_body_entered(body: Node2D) -> void:
	if _stealth_done or _intro_active:
		return
	if not body.is_in_group("player"):
		return
	_complete_stealth()


func _complete_stealth() -> void:
	if _stealth_done:
		return
	_stealth_done = true
	var time_bonus := maxi(0, STEALTH_TIME_BONUS - int(_stealth_time * 1.5))
	var gained := STEALTH_BASE + time_bonus
	_add_score(gained, "Stealth Trial")
	for s in _sentries:
		s.combat_enabled = false
	_alerted.clear()
	_spotted = false
	_hud.set_spotted(false)
	var clean := _penalized.is_empty()
	var text := (
		"Gate reached in silence  +%d" % gained
		if clean
		else "Gate reached — but eyes followed you  +%d" % gained
	)
	_hud.flash_banner(text, Color(0.75, 0.95, 0.55), 2.4)
	_refresh_objective()
	_check_all_done()


func _on_sentry_alert(alerted: bool, sentry: Node) -> void:
	var id := sentry.get_instance_id()
	if alerted:
		_alerted[id] = true
		if not _stealth_done and not _penalized.has(id):
			_penalized[id] = true
			_add_score(-DETECTION_PENALTY, "Spotted")
			_hud.flash_banner(
				"Spotted!  -%d" % DETECTION_PENALTY,
				Color(0.95, 0.45, 0.35),
				1.6
			)
	else:
		_alerted.erase(id)


# --- Weapon trials ------------------------------------------------------

func _on_target_hit(target: Node, correct: bool, points: int) -> void:
	if _all_done:
		return
	if correct:
		_add_score(points, target.weapon_name())
	else:
		_hud.flash_banner(
			"Wrong weapon — use the %s" % target.weapon_name(),
			Color(0.95, 0.7, 0.4),
			1.2
		)
	_refresh_objective()


func _on_target_completed(_target: Node) -> void:
	var done := true
	for t in _targets:
		if t.hits < t.required_hits:
			done = false
			break
	if done and not _weapons_done:
		_weapons_done = true
		_hud.flash_banner("The target range is cleared!", Color(0.75, 0.95, 0.55), 2.4)
		_refresh_objective()
		_check_all_done()


# --- Score & state ------------------------------------------------------

func _add_score(points: int, _reason: String = "") -> void:
	score = maxi(0, score + points)
	_hud.set_score(score, best_score)


func _target_progress(weapon: int) -> int:
	for t in _targets:
		if t.target_weapon == weapon:
			return mini(t.hits, t.required_hits)
	return 0


func _refresh_objective() -> void:
	if _all_done or _finished:
		return
	if not _stealth_done:
		_hud.set_objective("Trial I · Reach the gate unseen · Score %d" % score)
		return
	_hud.set_objective(
		"Trial II · Longbow %d/3 · Knives %d/3 · Atlatl %d/3 · Score %d"
		% [_target_progress(0), _target_progress(1), _target_progress(2), score]
	)


func _check_all_done() -> void:
	if _all_done:
		return
	if not (_stealth_done and _weapons_done):
		return
	_all_done = true
	_finished = true
	_save_best()
	_hud.flash_banner(
		"All trials complete — %s" % _rank(score),
		Color(0.8, 0.95, 0.6),
		3.0
	)
	_hud.set_objective("Training complete · Score %d · Esc → Back to Learning" % score)


func _rank(value: int) -> String:
	if value >= 1200:
		return "Greencloak"
	if value >= 900:
		return "Ranger"
	if value >= 600:
		return "Apprentice"
	return "Novice"


func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("training", "best_score", 0))


func _save_best() -> void:
	if score <= best_score:
		return
	best_score = score
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("training", "best_score", best_score)
	cfg.save(SAVE_PATH)
	_hud.set_score(score, best_score)


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	_hud.show_banner("The master calls an end to the trial.", Color(0.9, 0.45, 0.4))
	_hud.set_objective("Trial failed · Enter to restart")


# --- Yard markings ------------------------------------------------------

func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))

	# Start post.
	draw_arc(START_POS, 24.0, 0.0, TAU, 32, Color(0.78, 0.88, 0.55, 0.45), 2.0)
	draw_circle(START_POS, 5.0, Color(0.55, 0.65, 0.35, 0.8))

	# Goal gate: two posts, a crossbar, and a glowing threshold.
	var gate_col := Color(0.55, 0.42, 0.2)
	draw_line(GOAL_POS + Vector2(-26, 18), GOAL_POS + Vector2(-26, -30), gate_col, 5.0)
	draw_line(GOAL_POS + Vector2(26, 18), GOAL_POS + Vector2(26, -30), gate_col, 5.0)
	draw_line(GOAL_POS + Vector2(-30, -30), GOAL_POS + Vector2(30, -30), gate_col, 4.0)
	draw_arc(GOAL_POS, 38.0, 0.0, TAU, 40, Color(0.7, 0.9, 0.55, 0.5), 2.5)
	draw_circle(GOAL_POS, 30.0, Color(0.65, 0.85, 0.5, 0.08))

	# Upright lettering stays readable in the tilted view.
	draw_set_transform(Vector2(0, START_POS.y * (Settings.tilt - 1.0)), 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		START_POS + Vector2(-42, -34),
		"START",
		HORIZONTAL_ALIGNMENT_CENTER,
		84,
		12,
		Color(0.8, 0.88, 0.62, 0.85)
	)
	draw_set_transform(Vector2(0, GOAL_POS.y * (Settings.tilt - 1.0)), 0.0, Vector2.ONE)
	draw_string(
		font,
		GOAL_POS + Vector2(-42, -48),
		"GATE",
		HORIZONTAL_ALIGNMENT_CENTER,
		84,
		12,
		Color(0.82, 0.9, 0.6, 0.9)
	)
