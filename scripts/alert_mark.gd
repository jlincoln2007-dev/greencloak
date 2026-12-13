extends Node2D
## Floating "?" / "!" above a bandit's head. Ignores the body's rotation.

var kind: int = 0


func set_kind(k: int) -> void:
	if kind == k:
		return
	kind = k
	queue_redraw()


func _process(_delta: float) -> void:
	var parent := get_parent()
	if parent is Node2D:
		global_position = Settings.project((parent as Node2D).global_position) + Vector2(0, -32)
	rotation = 0.0


func _draw() -> void:
	if kind == 0:
		return
	var font := ThemeDB.fallback_font
	var text := "?" if kind == 1 else "!"
	var col := Color(0.95, 0.85, 0.35) if kind == 1 else Color(0.95, 0.4, 0.3)
	draw_string(font, Vector2(-3, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0, 0, 0, 0.65))
	draw_string(font, Vector2(-4, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
