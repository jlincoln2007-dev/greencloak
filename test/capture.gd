extends Node
## Dev-only: renders a few frames of the game and saves screenshots for review.

func _ready() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame

	var arena: Node = game.get_node("Arena")
	var player: Node = arena.get_node("World/Player")
	var camera: Camera2D = player.get_node("Camera2D")

	# 1. Intro briefing.
	await _wait(6)
	await _save("01_intro")

	arena._end_intro()
	player.global_position = Vector2(520, 330)
	await _wait(6)
	await _save("02_arena")

	# 2. Close-up of the ranger.
	camera.zoom = Vector2(4.5, 4.5)
	await _wait(4)
	await _save("03_hero_bow")
	player._set_weapon(1)
	await _wait(4)
	await _save("04_hero_knives")
	player._set_weapon(2)
	await _wait(4)
	await _save("05_hero_atlatl")

	# 3. Bandit lineup close-up.
	camera.zoom = Vector2(2.6, 2.6)
	var spots := [Vector2(620, 300), Vector2(620, 360), Vector2(620, 420)]
	for i in spots.size():
		var enemy: Node = arena.enemy_scene.instantiate()
		enemy.archetype = i
		enemy.projectile_scene = arena.projectile_scene
		enemy.position = spots[i]
		arena.get_node("World").add_child(enemy)
		enemy.rotation = PI
	player.global_position = Vector2(520, 360)
	await _wait(8)
	await _save("06_bandits")

	# 4. Cover props close-up.
	camera.zoom = Vector2(2.4, 2.4)
	player.global_position = Vector2(320, 260)
	await _wait(4)
	await _save("07_cover")

	# 5. Stealth dressing: tall grass and an alerted bandit.
	camera.zoom = Vector2(2.2, 2.2)
	var patch: Node = arena.hide_patch_scene.instantiate()
	patch.patch_radius = 80.0
	arena.get_node("World").add_child(patch)
	patch.global_position = Vector2(500, 300)
	var foe: Node = arena.enemy_scene.instantiate()
	foe.position = Vector2(680, 330)
	foe.combat_enabled = true
	arena.get_node("World").add_child(foe)
	foe.rotation = PI
	foe._set_alert(2)
	player.global_position = Vector2(540, 300)
	await _wait(30)
	await _save("08_stealth")

	# 6. Tilted view.
	Settings.set_tilted(true)
	player.global_position = Vector2(500, 330)
	camera.zoom = Vector2(1.9, 1.9)
	await _wait(10)
	await _save("09_tilted")
	camera.zoom = Vector2(4.0, 4.0)
	await _wait(4)
	await _save("10_tilted_hero")

	# 7. Wall detail in the tilted view.
	camera.zoom = Vector2(3.4, 3.4)
	player.global_position = Vector2(700, 300)
	await _wait(4)
	await _save("11_wall_tilted")

	# 8. Atlatl darts in flight, top-down and tilted.
	Settings.set_tilted(false)
	player.global_position = Vector2(520, 330)
	player.rotation = 0.0
	player._set_weapon(2)
	player._fire_timer = 0.0
	player._try_fire()
	camera.zoom = Vector2(2.4, 2.4)
	await _wait(7)
	await _save("12_darts_topdown")
	Settings.set_tilted(true)
	player._fire_timer = 0.0
	player._try_fire()
	await _wait(7)
	await _save("13_darts_tilted")

	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/opencode/shot_%s.png" % id)
	print("saved ", id)
