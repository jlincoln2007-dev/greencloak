extends Area2D
## Shared projectile for arrows, throwing knives, and atlatl darts.

enum Kind { ARROW, KNIFE, DART }

const SPARK_SCENE := preload("res://scenes/spark.tscn")

@export var speed: float = 520.0
@export var damage: float = 25.0
@export var lifetime: float = 1.6
@export var kind: Kind = Kind.ARROW

var direction: Vector2 = Vector2.RIGHT
var team: String = "player" # "player" or "enemy"
## Tallest obstacle this shot can arc over (0 = flat trajectory).
var arc_clearance: float = 0.0

var _resolved: bool = false

@onready var _visual: Polygon2D = $Visual
@onready var _fletch: Polygon2D = $Visual/Fletch
@onready var _tip: Polygon2D = $Visual/Tip
@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_apply_kind_visual()
	if team == "enemy":
		_visual.modulate = Color(0.85, 0.45, 0.4)
		collision_mask = 1 | 2 | 16 # world, player, cover
	else:
		collision_mask = 1 | 4 | 16 # world, enemies, cover
	rotation = direction.angle()
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func configure(p_kind: Kind, p_speed: float, p_damage: float, p_lifetime: float) -> void:
	kind = p_kind
	speed = p_speed
	damage = p_damage
	lifetime = p_lifetime


func _apply_kind_visual() -> void:
	var shape := RectangleShape2D.new()
	_fletch.visible = false
	_tip.visible = false
	match kind:
		Kind.KNIFE:
			_visual.color = Color(0.62, 0.66, 0.72)
			_visual.polygon = PackedVector2Array([
				Vector2(-10, -3), Vector2(2, -2.5), Vector2(12, 0),
				Vector2(2, 2.5), Vector2(-10, 3), Vector2(-6, 0)
			])
			# Leather wrap accent via modulate already; add handle tint node-free.
			shape.size = Vector2(18, 5)
		Kind.DART:
			# Long shaft with a separate steel point and feather flights. The
			# pieces are separate polygons because a single concave tail makes
			# Geometry2D triangulation fail and the dart draws nothing.
			_visual.color = Color(0.5, 0.34, 0.17)
			_visual.polygon = PackedVector2Array([
				Vector2(-14, -2), Vector2(8, -1.5), Vector2(16, 0),
				Vector2(8, 1.5), Vector2(-14, 2)
			])
			_fletch.visible = true
			_tip.visible = true
			shape.size = Vector2(24, 4)
		_:
			_visual.color = Color(0.72, 0.55, 0.28)
			_visual.polygon = PackedVector2Array([
				Vector2(-8, -2), Vector2(8, -1.5), Vector2(12, 0),
				Vector2(8, 1.5), Vector2(-8, 2), Vector2(-6, 0)
			])
			shape.size = Vector2(16, 4)
	_collision.shape = shape


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	if Settings.is_tilted():
		_visual.position = Settings.view_offset(global_position).rotated(-rotation)
		_visual.rotation = atan2(direction.y * Settings.tilt, direction.x) - rotation
	elif _visual.position != Vector2.ZERO or _visual.rotation != 0.0:
		_visual.position = Vector2.ZERO
		_visual.rotation = 0.0


func _on_body_entered(body: Node2D) -> void:
	if _resolved:
		return
	if body.is_in_group("cover"):
		if body.has_method("get_cover_height") and body.get_cover_height() <= arc_clearance:
			return
		_impact(true)
		return
	if body.is_in_group("world"):
		_impact(true)
		return
	if team == "player" and body.is_in_group("training_targets"):
		if body.has_method("take_hit"):
			body.take_hit(int(kind), damage)
		_impact(false)
		return
	if team == "player" and body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		_impact(false)
	elif team == "enemy" and body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		_impact(false)


func _on_area_entered(area: Area2D) -> void:
	if not _resolved and area.is_in_group("cover_block"):
		_impact(true)


func _impact(play_world_tick: bool = false) -> void:
	if _resolved:
		return
	_resolved = true
	if play_world_tick and team == "player":
		SFX.play_varied("hit", -10.0)
	_spawn_spark()
	queue_free()


func _spawn_spark() -> void:
	var spark := SPARK_SCENE.instantiate()
	spark.global_position = global_position
	spark.direction = direction
	if team == "enemy":
		spark.color = Color(0.9, 0.45, 0.35)
	else:
		match kind:
			Kind.KNIFE:
				spark.color = Color(0.82, 0.86, 0.95)
			Kind.DART:
				spark.color = Color(0.8, 0.58, 0.3)
			_:
				spark.color = Color(1.0, 0.9, 0.6)
	get_tree().current_scene.add_child(spark)
