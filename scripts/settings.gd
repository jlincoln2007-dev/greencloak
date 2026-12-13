extends Node
## Session-wide player preferences and the shared view projection.

signal view_changed
signal window_changed

enum Movement { SCREEN, HERO }

## How much the ground plane is foreshortened in the tilted view.
const TILT_AMOUNT := 0.55
## A windowed game is only readable above this size; the 2D canvas is drawn at
## the window resolution, so a smaller window also means a softer world.
const MIN_WINDOW_SIZE := Vector2i(960, 540)
const SETTINGS_PATH := "user://greencloak_settings.cfg"

var movement: Movement = Movement.SCREEN
## 1.0 = straight top-down. Below 1 the ground plane is foreshortened, as if
## the camera were raised to an angle over the battlefield.
var tilt: float = 1.0
## Fullscreen gives the 2D canvas the whole display, so the world is drawn at
## native resolution instead of being squeezed into a small window and then
## magnified by the camera.
var fullscreen: bool = true


func _ready() -> void:
	# The display hotkey should answer even while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_apply_window()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	set_fullscreen(not fullscreen)


func set_fullscreen(on: bool) -> void:
	if fullscreen == on:
		return
	fullscreen = on
	_apply_window()
	_save_settings()
	window_changed.emit()


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# The editor's embedded game cannot own the display; leave it alone there.
	if Engine.has_method("is_embedded_in_editor") and Engine.is_embedded_in_editor():
		return
	DisplayServer.window_set_min_size(MIN_WINDOW_SIZE)
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(SETTINGS_PATH)


func set_tilted(on: bool) -> void:
	tilt = TILT_AMOUNT if on else 1.0
	view_changed.emit()


func is_tilted() -> bool:
	return tilt < 0.999


## Where a point on the ground plane appears in the world.
func project(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * tilt)


## Offset that moves a flat-positioned visual to its projected spot.
func view_offset(flat_pos: Vector2) -> Vector2:
	return Vector2(0.0, flat_pos.y * (tilt - 1.0))
