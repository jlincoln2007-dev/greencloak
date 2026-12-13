extends StaticBody2D
## A practice target in Halt's training yard. Only the matching weapon scores.
## The bow target stands far off, the knife target close, the atlatl mid-range.

signal hit(target: Node, correct: bool, points: int)
signal completed(target: Node)

const WEAPON_NAMES := ["Longbow", "Throwing Knives", "Atlatl"]
const WEAPON_COLORS := [
	Color(0.78, 0.62, 0.32),
	Color(0.72, 0.78, 0.86),
	Color(0.72, 0.5, 0.26),
]

@export var target_weapon: int = 0
@export var required_hits: int = 3
@export var base_points: int = 100

var hits: int = 0

var _flash: float = 0.0
var _glow: float = 0.0


func _ready() -> void:
	add_to_group("training_targets")
	collision_layer = 4
	collision_mask = 0
	Settings.view_changed.connect(queue_redraw)
	queue_redraw()


func weapon_name() -> String:
	return WEAPON_NAMES[clampi(target_weapon, 0, 2)]


func take_hit(kind: int, _damage: float) -> void:
	if hits >= required_hits:
		return
	if kind != target_weapon:
		_glow = 0.5
		hit.emit(self, false, 0)
		return
	hits += 1
	_flash = 1.0
	_glow = 1.0
	hit.emit(self, true, base_points)
	if hits >= required_hits:
		completed.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.0)
	_glow = maxf(0.0, _glow - delta * 1.5)
	if _flash > 0.0 or _glow > 0.0:
		queue_redraw()


func _draw() -> void:
	var done := hits >= required_hits
	var col: Color = WEAPON_COLORS[clampi(target_weapon, 0, 2)]
	var off := Settings.view_offset(global_position).rotated(-rotation)

	# Contact shadow on the ground plane.
	draw_set_transform(off + Vector2(3.0, 5.0), 0.0, Vector2(1.0, Settings.tilt))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.25))

	draw_set_transform(off, 0.0, Vector2(1.0, Settings.tilt))
	# Crossed wooden legs.
	draw_line(Vector2(-9, 4), Vector2(-16, 28), Color(0.34, 0.21, 0.1), 5.0)
	draw_line(Vector2(9, 4), Vector2(16, 28), Color(0.34, 0.21, 0.1), 5.0)
	draw_line(Vector2(-17, 28), Vector2(-5, 28), Color(0.26, 0.15, 0.07), 3.0)
	draw_line(Vector2(17, 28), Vector2(5, 28), Color(0.26, 0.15, 0.07), 3.0)

	# Straw-stuffed body.
	draw_circle(Vector2(0, 0), 18.0, Color(0.58, 0.44, 0.2))
	draw_circle(Vector2(-3, -3), 14.0, Color(0.72, 0.58, 0.28))

	# Painted rings.
	var rings := [14.0, 10.0, 6.0, 2.5]
	var ring_cols := [
		Color(0.88, 0.84, 0.72),
		col,
		Color(0.92, 0.88, 0.72),
		Color(0.52, 0.18, 0.14),
	]
	for i in rings.size():
		draw_circle(Vector2.ZERO, rings[i], ring_cols[i])

	if done:
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(0.65, 0.95, 0.5, 0.85), 2.5)
	if _flash > 0.0:
		draw_circle(Vector2.ZERO, 24.0, Color(1, 1, 1, _flash * 0.35))
	if _glow > 0.0:
		draw_arc(
			Vector2.ZERO,
			24.0 + _glow * 4.0,
			0.0,
			TAU,
			32,
			Color(col.r, col.g, col.b, _glow * 0.5),
			1.5
		)

	# Label stays upright so it is readable in the tilted view.
	draw_set_transform(off + Vector2(0, -44), 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	var label_col := Color(0.7, 0.95, 0.55) if done else Color(0.95, 0.92, 0.8)
	draw_string(
		font,
		Vector2(-44, 0),
		weapon_name(),
		HORIZONTAL_ALIGNMENT_CENTER,
		88,
		12,
		label_col
	)
	draw_string(
		font,
		Vector2(-44, 14),
		"%d / %d" % [hits, required_hits],
		HORIZONTAL_ALIGNMENT_CENTER,
		88,
		11,
		Color(0.8, 0.82, 0.7)
	)
