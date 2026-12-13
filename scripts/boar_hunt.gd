extends "res://scripts/main.gd"
## The Boar Hunt — the first field test of the apprenticeship.
##
## Follow the tracks in the snow to the wallow. Kill the boar. Then a second
## boar breaks cover and goes for Horace: keep him alive or the hunt is lost.
## Best score is kept in user:// so the level can be replayed.

const TRACK_TRAIL_SCENE := preload("res://scenes/track_trail.tscn")

const START_POS := Vector2(150, 560)
const BOAR_ONE_POS := Vector2(1090, 160)
const BOAR_TWO_POS := Vector2(860, 470)

const TRACK_POINTS := [
	Vector2(238, 540), Vector2(322, 508), Vector2(402, 474), Vector2(486, 436),
	Vector2(566, 406), Vector2(644, 372), Vector2(720, 340), Vector2(796, 310),
	Vector2(868, 282), Vector2(936, 250), Vector2(1000, 218), Vector2(1056, 192),
]

const COVER_LAYOUT := [
	{"pos": Vector2(300, 630), "size": Vector2(88, 28), "kind": "log", "rot": 0.12},
	{"pos": Vector2(252, 418), "size": Vector2(54, 54), "kind": "rock", "rot": 0.0},
	{"pos": Vector2(418, 596), "size": Vector2(62, 62), "kind": "tree", "rot": 0.0},
	{"pos": Vector2(520, 330), "size": Vector2(50, 50), "kind": "rock", "rot": 0.0},
	{"pos": Vector2(606, 626), "size": Vector2(92, 26), "kind": "wall", "rot": -0.12},
	{"pos": Vector2(704, 470), "size": Vector2(84, 26), "kind": "log", "rot": 0.28},
	{"pos": Vector2(760, 236), "size": Vector2(64, 64), "kind": "tree", "rot": 0.0},
	{"pos": Vector2(876, 590), "size": Vector2(50, 50), "kind": "rock", "rot": 0.0},
	{"pos": Vector2(930, 376), "size": Vector2(86, 26), "kind": "log", "rot": 0.18},
	{"pos": Vector2(1046, 552), "size": Vector2(62, 62), "kind": "tree", "rot": 0.0},
	{"pos": Vector2(1162, 330), "size": Vector2(56, 56), "kind": "rock", "rot": 0.0},
	{"pos": Vector2(1188, 512), "size": Vector2(90, 28), "kind": "wall", "rot": 0.1},
	{"pos": Vector2(624, 166), "size": Vector2(60, 60), "kind": "tree", "rot": 0.0},
	{"pos": Vector2(486, 124), "size": Vector2(48, 48), "kind": "rock", "rot": 0.0},
]

const GRASS_SPOTS := [
	{"pos": Vector2(352, 520), "r": 56.0},
	{"pos": Vector2(544, 516), "r": 60.0},
	{"pos": Vector2(682, 384), "r": 58.0},
	{"pos": Vector2(824, 500), "r": 56.0},
	{"pos": Vector2(988, 320), "r": 60.0},
	{"pos": Vector2(1120, 428), "r": 54.0},
]

const TRACK_POINT_SCORE := 10
const TRAIL_BONUS := 150
const FIRST_BOAR_SCORE := 300
const SECOND_BOAR_SCORE := 400
const HORACE_BONUS := 300
const TIME_BONUS_BASE := 240
const SAVE_PATH := "user://greencloak_boar_hunt.cfg"

const PHASE_HUNT := 1
const PHASE_PROTECT := 2
const PHASE_WON := 3
const PHASE_FAILED := 4

@export var cover_scene: PackedScene
@export var hide_patch_scene: PackedScene
@export var projectile_scene: PackedScene
@export var boar_scene: PackedScene
@export var ally_scene: PackedScene

var score: int = 0
var best_score: int = 0

var _phase: int = PHASE_HUNT
var _finished: bool = false
var _victory: bool = false
var _intro_active: bool = true
var _elapsed: float = 0.0
var _tracked: int = 0
var _trail_done: bool = false

var _boar_one
var _boar_two
var _horace
var _trail

var _shake_time: float = 0.0
var _shake_duration: float = 0.2
var _shake_strength: float = 5.0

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
		"WASD move · Mouse aim · LMB fire · 1/2/3 weapons · Shift cover · R reload · Esc pause"
	)
	_player.died.connect(_on_player_died)
	_player.damaged.connect(_on_player_damaged)
	_spawn_cover()
	_spawn_grass()
	_spawn_horace()
	_spawn_trail()
	_boar_one = _spawn_boar(BOAR_ONE_POS, false, 170.0)
	_camera.make_current()
	_camera.zoom = Vector2(1.9, 1.9)
	_begin_intro()


func _process(delta: float) -> void:
	if not _intro_active and not _finished:
		_elapsed += delta
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var falloff := _shake_time / maxf(_shake_duration, 0.001)
		var amount := _shake_strength * falloff
		_camera.offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO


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
	if _boar_one:
		_boar_one.combat_enabled = false
	if _horace:
		_horace.follow_target = _player
	SFX.start_ambient()
	SFX.play("intro", -4.0)
	_hud.show_intro(
		"THE BOAR HUNT",
		"The Snowy Forest — The Ruins of Gorlan",
		"Halt sends you and Horace to track a rogue boar before it reaches the villages.\n\n"
		+ "Follow the tracks in the snow. Stay behind cover, and keep Horace close.\n"
		+ "A cornered boar charges without warning; good cover breaks the charge.\n\n"
		+ "Bring him home.",
		"Press Space or click to begin"
	)
	_hud.set_objective("Briefing…")


func _end_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	_hud.hide_intro()
	_player.combat_enabled = true
	if _boar_one:
		_boar_one.combat_enabled = true
	_refresh_objective()


# --- Hunt dressing ------------------------------------------------------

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
		if "winter" in patch:
			patch.winter = true
		_world.add_child(patch)


func _spawn_horace() -> void:
	_horace = ally_scene.instantiate()
	_horace.position = START_POS + Vector2(-46, 38)
	_world.add_child(_horace)
	_horace.follow_target = _player
	_horace.downed.connect(_on_horace_downed)


func _spawn_trail() -> void:
	_trail = TRACK_TRAIL_SCENE.instantiate()
	_trail.points = PackedVector2Array(TRACK_POINTS)
	_trail.progress.connect(_on_trail_progress)
	_trail.completed.connect(_on_trail_completed)
	_world.add_child(_trail)


func _spawn_boar(at: Vector2, hostile: bool, hp: float) -> Node2D:
	var boar := boar_scene.instantiate() as Node2D
	boar.position = at
	boar.max_health = hp
	boar.hostile_from_start = hostile
	boar.target = _horace if hostile and _horace else _player
	boar.combat_enabled = not _intro_active
	boar.died.connect(_on_boar_died)
	boar.struck.connect(_on_boar_struck)
	_world.add_child(boar)
	return boar


# --- Tracking trial -----------------------------------------------------

func _on_trail_progress(found: int, total: int) -> void:
	if _intro_active or _finished or _phase != PHASE_HUNT:
		return
	var gained := found - _tracked
	if gained > 0:
		_tracked = found
		_add_score(gained * TRACK_POINT_SCORE)
	if _phase == PHASE_HUNT and not _finished:
		_hud.set_objective("Follow the tracks — %d / %d" % [found, total])


func _on_trail_completed() -> void:
	if _intro_active or _trail_done or _finished or _phase != PHASE_HUNT:
		return
	_trail_done = true
	_add_score(TRAIL_BONUS)
	_hud.flash_banner("The trail ends at a churned wallow.", Color(0.82, 0.88, 0.7), 2.0)
	if _phase == PHASE_HUNT and not _finished:
		_hud.set_objective("Kill the boar")


# --- The hunt -----------------------------------------------------------

func _on_boar_died(_at: Vector2) -> void:
	if _finished:
		return
	if _phase == PHASE_HUNT:
		_add_score(FIRST_BOAR_SCORE)
		_phase = PHASE_PROTECT
		queue_redraw()
		_hud.flash_banner(
			"The boar is down — but a second breaks cover!",
			Color(0.95, 0.6, 0.35),
			2.2
		)
		_hud.set_objective("Protect Horace — kill the charging boar")
		_spawn_second_boar()
	elif _phase == PHASE_PROTECT:
		_add_score(SECOND_BOAR_SCORE)
		_win()


func _spawn_second_boar() -> void:
	await get_tree().create_timer(1.15).timeout
	if _finished or _phase != PHASE_PROTECT:
		return
	_boar_two = _spawn_boar(BOAR_TWO_POS, true, 150.0)
	if _horace and is_instance_valid(_horace):
		_horace.threat = _boar_two
	_hud.flash_banner("Horace!  The boar is charging him!", Color(0.95, 0.4, 0.3), 2.2)


func _on_boar_struck(target: Node2D, _damage: float) -> void:
	if target == _player:
		_add_shake(7.0, 0.28)
	elif target == _horace:
		_add_shake(5.0, 0.22)


func _on_player_damaged(amount: float) -> void:
	_add_shake(minf(10.0, 3.0 + amount * 0.25), 0.25)


func _add_shake(strength: float, duration: float) -> void:
	if strength >= _shake_strength * (_shake_time / maxf(_shake_duration, 0.001)):
		_shake_strength = strength
		_shake_duration = duration
		_shake_time = duration


# --- Outcome ------------------------------------------------------------

func _win() -> void:
	if _finished:
		return
	_finished = true
	_phase = PHASE_WON
	_victory = true
	var time_bonus := maxi(0, TIME_BONUS_BASE - int(_elapsed * 3.0))
	_add_score(HORACE_BONUS + time_bonus)
	_save_best()
	SFX.play("victory", -2.0)
	_hud.flash_banner(
		"Horace lives — the hunt is won!",
		Color(0.75, 0.92, 0.55),
		3.0
	)
	_hud.set_objective("Hunt complete · %s · Score %d" % [_rank(score), score])
	queue_redraw()


func _on_horace_downed() -> void:
	_fail("Horace falls in the snow…")


func _on_player_died() -> void:
	_fail("You fall beneath the boar…")


func _fail(text: String) -> void:
	if _finished:
		return
	_finished = true
	_phase = PHASE_FAILED
	_player.combat_enabled = false
	for boar in [_boar_one, _boar_two]:
		if boar and is_instance_valid(boar):
			boar.combat_enabled = false
	SFX.play("defeat", -2.0)
	_hud.show_banner(text, Color(0.9, 0.4, 0.35))
	_hud.set_objective("The hunt is lost · Enter to restart")
	queue_redraw()


func _refresh_objective() -> void:
	if _finished or _intro_active:
		return
	if _phase == PHASE_HUNT:
		if _trail_done:
			_hud.set_objective("Kill the boar")
		else:
			_hud.set_objective("Follow the tracks — %d / %d" % [_tracked, TRACK_POINTS.size()])
	elif _phase == PHASE_PROTECT:
		_hud.set_objective("Protect Horace — kill the charging boar")


func _rank(value: int) -> String:
	if value >= 1200:
		return "Greencloak"
	if value >= 900:
		return "Ranger"
	if value >= 600:
		return "Hunter"
	return "Novice"


func _add_score(points: int) -> void:
	score = maxi(0, score + points)
	_hud.set_score(score, best_score)


func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("boar_hunt", "best_score", 0))


func _save_best() -> void:
	if score <= best_score:
		return
	best_score = score
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("boar_hunt", "best_score", best_score)
	cfg.save(SAVE_PATH)
	_hud.set_score(score, best_score)


# --- Ground markings ----------------------------------------------------

func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))

	# Start marker.
	draw_arc(START_POS, 24.0, 0.0, TAU, 32, Color(0.82, 0.88, 0.7, 0.45), 2.0)
	draw_circle(START_POS, 5.0, Color(0.6, 0.66, 0.5, 0.8))

	# The wallow: churned snow and a broken ring of reeds.
	draw_circle(BOAR_ONE_POS, 42.0, Color(0.42, 0.36, 0.28, 0.22))
	draw_arc(BOAR_ONE_POS, 46.0, 0.0, TAU, 36, Color(0.62, 0.55, 0.4, 0.5), 2.0)
	for i in 14:
		var a := TAU * float(i) / 14.0
		var base := BOAR_ONE_POS + Vector2(cos(a), sin(a)) * 46.0
		var tip := base + Vector2(cos(a), sin(a)) * 10.0 + Vector2(0, -6)
		draw_line(base, tip, Color(0.55, 0.5, 0.36, 0.7), 1.4)

	# The thicket the second boar breaks from.
	if _phase >= PHASE_PROTECT:
		draw_circle(BOAR_TWO_POS, 34.0, Color(0.32, 0.26, 0.18, 0.2))
		draw_arc(BOAR_TWO_POS, 36.0, 0.0, TAU, 28, Color(0.8, 0.42, 0.3, 0.45), 2.0)

	_draw_world_label(START_POS, "START", -34.0, Color(0.84, 0.9, 0.72, 0.9))
	_draw_world_label(BOAR_ONE_POS, "THE WALLOW", -58.0, Color(0.9, 0.84, 0.65, 0.9))
	if _phase >= PHASE_PROTECT:
		_draw_world_label(BOAR_TWO_POS, "THICKET", -46.0, Color(0.95, 0.62, 0.48, 0.85))


func _draw_world_label(at: Vector2, text: String, dy: float, color: Color) -> void:
	draw_set_transform(
		Vector2(0.0, at.y * (Settings.tilt - 1.0)) + Vector2(0.0, dy),
		0.0,
		Vector2.ONE
	)
	draw_string(
		ThemeDB.fallback_font,
		at + Vector2(-60, 0),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		120,
		12,
		color
	)
