extends CanvasLayer
## Combat HUD — health, weapons, cover, objective, mission intro.

@onready var _health: ProgressBar = $Root/HealthBar
@onready var _ammo: Label = $Root/AmmoLabel
@onready var _weapon: Label = $Root/WeaponLabel
@onready var _objective: Label = $Root/ObjectiveLabel
@onready var _cover_hint: Label = $Root/CoverHint
@onready var _stealth: Label = $Root/StealthLabel
@onready var _spotted: Label = $Root/SpottedLabel
@onready var _banner: Label = $Root/Banner
@onready var _help: Label = $Root/Help
@onready var _intro: Control = $Root/Intro
@onready var _intro_title: Label = $Root/Intro/Title
@onready var _intro_subtitle: Label = $Root/Intro/Subtitle
@onready var _intro_body: Label = $Root/Intro/Body
@onready var _intro_prompt: Label = $Root/Intro/Prompt

var _banner_gen: int = 0
var _score_label: Label


func _ready() -> void:
	_banner.visible = false
	_cover_hint.visible = false
	_stealth.visible = false
	_spotted.visible = false
	_intro.visible = false
	_score_label = get_node_or_null("Root/ScoreLabel")
	_help.text = "WASD move · Mouse aim · LMB fire · F takedown · 1/2/3 weapons · Shift cover · R reload · Esc pause · Enter restart"


func set_help(text: String) -> void:
	_help.text = text


func set_score(value: int, best: int = -1) -> void:
	if _score_label == null:
		return
	var text := "Score %d" % value
	if best >= 0:
		text += "   Best %d" % best
	_score_label.text = text


func bind_player(player: Node) -> void:
	if player.has_signal("health_changed"):
		player.health_changed.connect(_on_health_changed)
	if player.has_signal("ammo_changed"):
		player.ammo_changed.connect(_on_ammo_changed)
	if player.has_signal("weapon_changed"):
		player.weapon_changed.connect(_on_weapon_changed)
	if player.has_signal("cover_changed"):
		player.cover_changed.connect(_on_cover_changed)
	if player.has_signal("hidden_changed"):
		player.hidden_changed.connect(_on_hidden_changed)
	if "health" in player and "max_health" in player:
		_on_health_changed(player.health, player.max_health)
	if player.has_method("_emit_ammo"):
		player._emit_ammo()
	elif "ammo" in player and "weapon" in player:
		_on_weapon_changed("Longbow")


func show_intro(title: String, subtitle: String, body: String, prompt: String) -> void:
	_intro_title.text = title
	_intro_subtitle.text = subtitle
	_intro_body.text = body
	_intro_prompt.text = prompt
	_intro.visible = true
	_banner.visible = false


func hide_intro() -> void:
	_intro.visible = false


func set_objective(text: String) -> void:
	_objective.text = text


func show_banner(text: String, color: Color = Color(0.9, 0.85, 0.55)) -> void:
	_banner_gen += 1
	_banner.text = text
	_banner.modulate = color
	_banner.visible = true


func flash_banner(text: String, color: Color, duration: float = 2.2) -> void:
	show_banner(text, color)
	var gen := _banner_gen
	await get_tree().create_timer(duration).timeout
	if gen == _banner_gen and _banner.visible:
		_banner.visible = false
		_banner_gen += 1


func _on_health_changed(current: float, maximum: float) -> void:
	_health.max_value = maximum
	_health.value = current


func _on_ammo_changed(current: int, maximum: int, weapon_name: String) -> void:
	_ammo.text = "%s  %d / %d" % [weapon_name, current, maximum]
	_weapon.text = "1 Bow · 2 Knives · 3 Atlatl"


func _on_weapon_changed(weapon_name: String) -> void:
	_weapon.text = "Armed: %s   (1 Bow · 2 Knives · 3 Atlatl)" % weapon_name


func _on_cover_changed(in_cover: bool) -> void:
	_cover_hint.visible = in_cover
	_cover_hint.text = "IN COVER" if in_cover else ""


func _on_hidden_changed(concealed: bool) -> void:
	_stealth.visible = concealed
	_stealth.text = "CONCEALED"


func set_spotted(spotted: bool) -> void:
	_spotted.visible = spotted
