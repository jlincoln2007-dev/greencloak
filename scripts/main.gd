extends Node2D
## Boot scene — painted forest floor, the oak road, scattered detail and light.
## Everything is generated at runtime so the project needs no imported art.

const ARENA_RECT := Rect2(-200, -200, 1680, 1120)
## Ground is tiled in 256-unit squares, but each square is painted at a higher
## texel density so it survives the camera zoom and the tilted close-up.
const GROUND_TILE := 256
const GROUND_TEXTURE_SIZE := 512
const RoadGeometry := preload("res://scripts/road.gd")

## Winter variant: snow palette, sparse dry grass, no flowers or fireflies.
@export var snowy: bool = false

var _rng := RandomNumberGenerator.new()
var _decor: Array[Dictionary] = []
var _ground_tiles: Array[Dictionary] = []
var _light_spots: Array[Dictionary] = []
var _ground_scale: float = float(GROUND_TILE) / float(GROUND_TEXTURE_SIZE)


func _ready() -> void:
	_rng.seed = 20251205
	_build_ground()
	_build_decor()
	_build_lights()
	Settings.view_changed.connect(_apply_view)
	_apply_view()
	queue_redraw()


func _apply_view() -> void:
	for entry in _ground_tiles:
		var tile: Sprite2D = entry.node
		tile.position = Settings.project(entry.base)
		# Squash the tile itself, not just its position, so the painted ground
		# follows the same foreshortening as the path and decor.
		tile.scale = Vector2(_ground_scale, _ground_scale * Settings.tilt)
	for entry in _light_spots:
		var light: PointLight2D = entry.node
		light.position = Settings.project(entry.pos)
		light.scale = Vector2(1.0, Settings.tilt)
	queue_redraw()


# --- Ground -------------------------------------------------------------

func _build_ground() -> void:
	var tex := _make_grass_texture()
	var cols := 8
	var rows := 6
	for i in cols:
		for j in rows:
			var tile := Sprite2D.new()
			tile.texture = tex
			tile.centered = false
			tile.position = Vector2(-256 + i * GROUND_TILE, -256 + j * GROUND_TILE)
			tile.scale = Vector2(_ground_scale, _ground_scale)
			# The higher-resolution ground is filtered smoothly instead of
			# showing its texel grid when the camera zooms in.
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			# Mirror a checkerboard so tile edges match seamlessly.
			tile.flip_h = i % 2 == 1
			tile.flip_v = j % 2 == 1
			tile.z_index = -3
			add_child(tile)
			_ground_tiles.append({"node": tile, "base": tile.position})


func _make_grass_texture() -> ImageTexture:
	var size := GROUND_TEXTURE_SIZE
	# Texels per world unit. Noise, blades, and specks are scaled by this so
	# raising the texture resolution adds detail without changing the look.
	var texel := float(size) / float(GROUND_TILE)
	var density := texel * texel
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var broad := FastNoiseLite.new()
	broad.seed = 7
	broad.frequency = 0.022 / texel
	var fine := FastNoiseLite.new()
	fine.seed = 19
	fine.frequency = 0.16 / texel
	var grain := FastNoiseLite.new()
	grain.seed = 31
	grain.frequency = 0.55 / texel
	for y in size:
		for x in size:
			var n := broad.get_noise_2d(x, y) * 0.5 + 0.5
			var f := fine.get_noise_2d(x, y) * 0.5 + 0.5
			var c: Color
			if snowy:
				c = Color(0.72, 0.78, 0.84).lerp(Color(0.9, 0.94, 0.98), n)
				c = c.lerp(Color(0.6, 0.68, 0.77), (1.0 - f) * 0.5)
				if _rng.randf() < 0.01 / density:
					c = c.darkened(0.05)
			else:
				c = Color(0.19, 0.29, 0.145).lerp(Color(0.3, 0.42, 0.2), n)
				c = c.lerp(Color(0.15, 0.23, 0.115), (1.0 - f) * 0.4)
				if _rng.randf() < 0.015 / density:
					c = c.lightened(0.07)
			# Fine grain that only the higher-resolution texture can carry.
			var g := grain.get_noise_2d(x, y) * 0.02
			c = c.lightened(g) if g >= 0.0 else c.darkened(-g)
			img.set_pixel(x, y, c)

	# Individual blades for close-up detail; in winter only dry stalks break the snow.
	var blades := int((260.0 if snowy else 1500.0) * density)
	for i in blades:
		var x := _rng.randi_range(0, size - 1)
		var y := _rng.randi_range(0, size - 1)
		var length := _rng.randi_range(int(2.0 * texel), int(5.0 * texel))
		var tone: Color
		if snowy:
			tone = Color(0.48, 0.45, 0.36).lerp(Color(0.64, 0.6, 0.48), _rng.randf())
		else:
			tone = Color(0.31, 0.45, 0.22).lerp(Color(0.14, 0.22, 0.1), _rng.randf())
		for k in length:
			img.set_pixel(x, wrapi(y - k, 0, size), tone)
	if snowy:
		# Ice crystals catching the low sun.
		for i in int(90.0 * density):
			img.set_pixel(
				_rng.randi_range(1, size - 2),
				_rng.randi_range(1, size - 2),
				Color(0.96, 0.98, 1.0)
			)
	else:
		# Clover specks.
		for i in int(70.0 * density):
			img.set_pixel(
				_rng.randi_range(1, size - 2),
				_rng.randi_range(1, size - 2),
				Color(0.36, 0.5, 0.25)
			)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# --- Trail --------------------------------------------------------------

func _path_point(t: float) -> Vector2:
	return RoadGeometry.point(t)


func _path_outline(width_scale: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var samples := 90
	for i in samples + 1:
		var t := float(i) / samples
		var p := _path_point(t)
		var dir := (_path_point(minf(1.0, t + 0.01)) - _path_point(maxf(0.0, t - 0.01))).normalized()
		var n := dir.orthogonal()
		var w := RoadGeometry.base_half_width(t) * width_scale
		left.append(p + n * w)
		right.append(p - n * w)
	var poly := left
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	return poly


func _draw_path() -> void:
	if snowy:
		draw_colored_polygon(_path_outline(1.14), Color(0.58, 0.65, 0.74, 0.4))
		draw_colored_polygon(_path_outline(1.0), Color(0.78, 0.83, 0.89))
		draw_colored_polygon(_path_outline(0.55), Color(0.87, 0.91, 0.95))
		# A few stones and frozen ruts showing through the snow.
		for i in 26:
			var t := _rng.randf()
			var p := _path_point(t) + _rng.randf_range(-28, 28) * Vector2.UP.rotated(_rng.randf() * TAU)
			var r := _rng.randf_range(1.5, 3.5)
			draw_circle(p + Vector2(0.7, 0.7), r, Color(0.55, 0.6, 0.68, 0.5))
			draw_circle(p, r, Color(0.42, 0.46, 0.5).lerp(Color(0.6, 0.64, 0.68), _rng.randf()))
		return
	draw_colored_polygon(_path_outline(1.14), Color(0.27, 0.24, 0.14, 0.55))
	draw_colored_polygon(_path_outline(1.0), Color(0.36, 0.29, 0.17))
	draw_colored_polygon(_path_outline(0.6), Color(0.43, 0.35, 0.2))

	# Wheel ruts.
	for side in [-1.0, 1.0]:
		var rut := PackedVector2Array()
		var shine := PackedVector2Array()
		for i in 91:
			var t := float(i) / 90.0
			var p := _path_point(t)
			var dir := (_path_point(minf(1.0, t + 0.01)) - _path_point(maxf(0.0, t - 0.01))).normalized()
			var n := dir.orthogonal()
			rut.append(p + n * 11.0 * side)
			shine.append(p + n * (11.0 * side + 3.5))
		draw_polyline(rut, Color(0.3, 0.24, 0.135), 6.0)
		draw_polyline(shine, Color(0.46, 0.38, 0.22, 0.7), 2.0)

	# Pebbles, roots, and tufts crowding the verge.
	for i in 70:
		var t := _rng.randf()
		var p := _path_point(t) + _rng.randf_range(-26, 26) * Vector2.UP.rotated(_rng.randf() * TAU)
		var r := _rng.randf_range(1.5, 4.0)
		draw_circle(p + Vector2(0.7, 0.7), r, Color(0.22, 0.19, 0.12, 0.7))
		draw_circle(p, r, Color(0.5, 0.45, 0.33).lerp(Color(0.38, 0.33, 0.23), _rng.randf()))
		draw_circle(p + Vector2(-0.6, -0.6), r * 0.45, Color(0.62, 0.57, 0.44, 0.8))
	for i in 12:
		var t := _rng.randf()
		var p := _path_point(t)
		var dir := (_path_point(minf(1.0, t + 0.01)) - _path_point(maxf(0.0, t - 0.01))).normalized()
		var n := dir.orthogonal()
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var a := p + n * 26.0 * side
		var b := a + dir * _rng.randf_range(10, 26) + n * side * _rng.randf_range(-4, 6)
		draw_line(a, b, Color(0.3, 0.22, 0.12), _rng.randf_range(1.5, 2.5))


# --- Ground decor -------------------------------------------------------

func _build_decor() -> void:
	if snowy:
		for i in 80:
			_decor.append({
				"type": "tuft",
				"pos": _random_ground_point(true),
				"size": _rng.randf_range(0.5, 1.1),
				"tone": _rng.randf(),
			})
		for i in 46:
			_decor.append({
				"type": "pebble",
				"pos": _random_ground_point(false),
				"size": _rng.randf_range(0.5, 1.4),
			})
		for i in 20:
			_decor.append({
				"type": "drift",
				"pos": _random_ground_point(false),
				"size": _rng.randf_range(0.7, 1.6),
				"tone": _rng.randf(),
			})
		for i in 8:
			_decor.append({
				"type": "leaf",
				"pos": _random_ground_point(true),
				"tone": _rng.randf(),
			})
		return
	for i in 170:
		var p := _random_ground_point(true)
		_decor.append({"type": "tuft", "pos": p, "size": _rng.randf_range(0.6, 1.5), "tone": _rng.randf()})
	for i in 24:
		_decor.append({"type": "flower", "pos": _random_ground_point(true), "tone": _rng.randf()})
	for i in 34:
		_decor.append({"type": "pebble", "pos": _random_ground_point(false), "size": _rng.randf_range(0.6, 1.6)})
	for i in 22:
		_decor.append({"type": "leaf", "pos": _random_ground_point(false), "tone": _rng.randf()})
	for i in 9:
		_decor.append({"type": "mushroom", "pos": _random_ground_point(true), "size": _rng.randf_range(0.7, 1.3)})
	for i in 12:
		_decor.append({"type": "fern", "pos": _random_ground_point(true), "size": _rng.randf_range(0.7, 1.3)})


func _random_ground_point(away_from_path: bool) -> Vector2:
	for attempt in 24:
		var p := Vector2(
			_rng.randf_range(ARENA_RECT.position.x + 40, ARENA_RECT.end.x - 40),
			_rng.randf_range(ARENA_RECT.position.y + 40, ARENA_RECT.end.y - 40)
		)
		if not away_from_path or _distance_to_path(p) > 40.0:
			return p
	return Vector2.ZERO


func _distance_to_path(p: Vector2) -> float:
	return RoadGeometry.distance_to(p)


func _draw_decor() -> void:
	for d in _decor:
		match d.type:
			"tuft":
				_draw_tuft(d.pos, d.size, d.tone)
			"flower":
				_draw_flower(d.pos, d.tone)
			"pebble":
				_draw_pebble(d.pos, d.size)
			"leaf":
				_draw_leaf(d.pos, d.tone)
			"mushroom":
				_draw_mushroom(d.pos, d.size)
			"fern":
				_draw_fern(d.pos, d.size)
			"drift":
				_draw_drift(d.pos, d.size, d.tone)


func _draw_tuft(pos: Vector2, size: float, tone: float) -> void:
	var col := Color(0.22, 0.36, 0.17).lerp(Color(0.36, 0.5, 0.24), tone)
	if snowy:
		col = Color(0.44, 0.42, 0.33).lerp(Color(0.63, 0.59, 0.46), tone)
	for i in 5:
		var a := -PI * 0.5 + (float(i) - 2.0) * 0.3 + sin(tone * TAU + i) * 0.12
		var length := (5.0 + size * 5.0) * (0.75 + 0.25 * sin(i * 2.3 + tone))
		var tip := pos + Vector2(cos(a), sin(a)) * length
		draw_line(pos, tip, col, 1.4)
	draw_circle(pos, 1.6, Color(0.4, 0.38, 0.3) if snowy else Color(0.16, 0.26, 0.12))


func _draw_flower(pos: Vector2, tone: float) -> void:
	var petal := Color(0.85, 0.8, 0.45) if tone < 0.55 else Color(0.72, 0.55, 0.85)
	if tone > 0.85:
		petal = Color(0.9, 0.62, 0.45)
	draw_line(pos, pos + Vector2(0, -6), Color(0.24, 0.4, 0.18), 1.2)
	for i in 5:
		var a := TAU * i / 5.0 + tone
		draw_circle(pos + Vector2(0, -6) + Vector2(cos(a), sin(a)) * 1.8, 1.3, petal)
	draw_circle(pos + Vector2(0, -6), 1.1, Color(0.95, 0.85, 0.4))


func _draw_pebble(pos: Vector2, size: float) -> void:
	var r := 2.0 * size
	draw_circle(pos + Vector2(0.6, 0.6), r, Color(0.18, 0.2, 0.14, 0.6))
	draw_circle(pos, r, Color(0.42, 0.43, 0.37))
	draw_circle(pos + Vector2(-0.5, -0.5) * size, r * 0.5, Color(0.56, 0.57, 0.49))


func _draw_leaf(pos: Vector2, tone: float) -> void:
	var col := Color(0.55, 0.4, 0.15).lerp(Color(0.4, 0.28, 0.12), tone)
	var a := tone * TAU
	var dir := Vector2.RIGHT.rotated(a)
	var n := dir.orthogonal()
	draw_colored_polygon(
		PackedVector2Array([
			pos - dir * 3.0, pos + n * 1.6, pos + dir * 3.0, pos - n * 1.6
		]),
		col
	)
	draw_line(pos - dir * 3.0, pos + dir * 3.0, col.darkened(0.25), 0.8)


func _draw_drift(pos: Vector2, size: float, tone: float) -> void:
	var col := Color(0.94, 0.97, 1.0, 0.7).lerp(Color(0.8, 0.86, 0.93, 0.55), tone)
	draw_circle(pos + Vector2(2, 3) * size, 10.0 * size, Color(0.55, 0.62, 0.72, 0.16))
	draw_circle(pos, 9.0 * size, col)
	draw_circle(pos + Vector2(-3, -2) * size, 5.0 * size, Color(0.99, 1.0, 1.0, 0.5))


func _draw_mushroom(pos: Vector2, size: float) -> void:
	draw_line(pos, pos + Vector2(0, -3.5) * size, Color(0.85, 0.82, 0.72), 2.0 * size)
	draw_circle(pos + Vector2(0, -4) * size, 3.2 * size, Color(0.62, 0.25, 0.18))
	draw_circle(pos + Vector2(-0.8, -4.6) * size, 1.2 * size, Color(0.88, 0.82, 0.7))
	draw_circle(pos + Vector2(1.2, -3.6) * size, 0.8 * size, Color(0.88, 0.82, 0.7))


func _draw_fern(pos: Vector2, size: float) -> void:
	var stem := Color(0.25, 0.42, 0.18)
	for i in 4:
		var a := -PI * 0.5 + (float(i) - 1.5) * 0.5
		var tip := pos + Vector2(cos(a), sin(a)) * 9.0 * size
		draw_line(pos, tip, stem, 1.2)
		for k in 3:
			var f := (float(k) + 1.0) / 3.5
			var p := pos.lerp(tip, f)
			var side := Vector2(cos(a), sin(a)).orthogonal() * (2.5 - f * 1.5) * size
			draw_line(p, p + side, stem.lightened(0.1), 0.9)
			draw_line(p, p - side, stem.lightened(0.1), 0.9)


# --- Atmosphere ---------------------------------------------------------

func _build_lights() -> void:
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.78, 0.84, 0.95) if snowy else Color(0.9, 0.93, 0.84)
	add_child(ambient)

	var tex := _make_light_texture()
	var spots := [
		{"pos": Vector2(430, 260), "scale": 3.4, "color": Color(1.0, 0.88, 0.6), "energy": 0.5},
		{"pos": Vector2(920, 470), "scale": 3.9, "color": Color(1.0, 0.9, 0.65), "energy": 0.42},
		{"pos": Vector2(230, 560), "scale": 2.7, "color": Color(0.72, 0.86, 1.0), "energy": 0.28},
		{"pos": Vector2(1140, 220), "scale": 3.1, "color": Color(1.0, 0.85, 0.55), "energy": 0.36},
	]
	for spot in spots:
		var light := PointLight2D.new()
		light.texture = tex
		light.texture_scale = spot.scale
		light.color = spot.color
		light.energy = spot.energy
		if snowy:
			light.color = light.color.lerp(Color(0.8, 0.88, 1.0), 0.55)
			light.energy *= 0.65
		light.z_index = 3
		add_child(light)
		_light_spots.append({"node": light, "pos": spot.pos})

	if not snowy:
		var flies := Node2D.new()
		flies.set_script(preload("res://scripts/fireflies.gd"))
		flies.z_index = 6
		add_child(flies)


func _make_light_texture() -> ImageTexture:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(center) / (size * 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Settings.tilt))
	_draw_path()
	_draw_decor()
