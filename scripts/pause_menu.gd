extends CanvasLayer
## Escape-key pause overlay with resume / restart / scene link / quit.

## Optional scene links shown as extra buttons (training yard, learning area).
@export var back_scene: String = ""
@export var back_label: String = "Back to Learning"
@export var extra_scene: String = ""
@export var extra_label: String = "Boar Hunt"

@onready var _root: Control = $Root
@onready var _resume: Button = $Root/Panel/Buttons/Resume
@onready var _restart: Button = $Root/Panel/Buttons/Restart
@onready var _move: Button = $Root/Panel/Buttons/MoveToggle
@onready var _view: Button = $Root/Panel/Buttons/ViewToggle
@onready var _window: Button = $Root/Panel/Buttons/WindowToggle
@onready var _back: Button = get_node_or_null("Root/Panel/Buttons/Back")
@onready var _extra: Button = get_node_or_null("Root/Panel/Buttons/Extra")
@onready var _quit: Button = $Root/Panel/Buttons/Quit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	_resume.pressed.connect(_resume_game)
	_restart.pressed.connect(_restart_mission)
	_move.pressed.connect(_toggle_movement)
	_view.pressed.connect(_toggle_view)
	_window.pressed.connect(_toggle_fullscreen)
	_quit.pressed.connect(_quit_game)
	Settings.window_changed.connect(_update_window_label)
	if _back:
		if back_scene.is_empty():
			_back.visible = false
		else:
			_back.visible = true
			_back.text = back_label
			_back.pressed.connect(_go_back)
	if _extra:
		if extra_scene.is_empty():
			_extra.visible = false
		else:
			_extra.visible = true
			_extra.text = extra_label
			_extra.pressed.connect(_go_extra)
	_update_move_label()
	_update_view_label()
	_update_window_label()


func _toggle_movement() -> void:
	Settings.movement = (
		Settings.Movement.HERO
		if Settings.movement == Settings.Movement.SCREEN
		else Settings.Movement.SCREEN
	)
	_update_move_label()


func _update_move_label() -> void:
	_move.text = (
		"Movement: Hero-relative"
		if Settings.movement == Settings.Movement.HERO
		else "Movement: Screen-relative"
	)


func _toggle_view() -> void:
	Settings.set_tilted(not Settings.is_tilted())
	_update_view_label()


func _update_view_label() -> void:
	_view.text = "View: Tilted" if Settings.is_tilted() else "View: Top-down"


func _toggle_fullscreen() -> void:
	Settings.toggle_fullscreen()
	_update_window_label()


func _update_window_label() -> void:
	_window.text = "Window: Fullscreen" if Settings.fullscreen else "Window: Windowed"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _root.visible:
			_resume_game()
		else:
			_open()
		get_viewport().set_input_as_handled()


func _open() -> void:
	_root.visible = true
	get_tree().paused = true
	_resume.grab_focus()


func _resume_game() -> void:
	if not _root.visible:
		return
	_root.visible = false
	get_tree().paused = false


func _restart_mission() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _go_back() -> void:
	if back_scene.is_empty():
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(back_scene)


func _go_extra() -> void:
	if extra_scene.is_empty():
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(extra_scene)


func _quit_game() -> void:
	get_tree().quit()
