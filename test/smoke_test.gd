extends Node
## Headless smoke test for the Greencloak combat slice.

const RoadGeometry := preload("res://scripts/road.gd")

var _failures: int = 0


func _ready() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame

	var arena: Node = game.get_node("Arena")
	var player: Node = arena.get_node("World/Player")
	var pause_menu: Node = arena.get_node("PauseMenu")

	_check(_walls_clear(), "brick walls stay out of the road")

	_check(arena._intro_active, "intro starts active")
	arena._end_intro()
	_check(player.combat_enabled, "combat enabled after intro")
	_check(not arena._intro_active, "intro ended")

	# Player damage emits signal and shakes the camera.
	var hp_before: float = player.health
	player.take_damage(10.0)
	_check(player.health < hp_before, "player takes damage")
	_check(arena._shake_time > 0.0, "camera shake triggered on damage")

	# Bandits perceive the ranger through a vision cone, then close in.
	var watcher: Node = arena.enemy_scene.instantiate()
	watcher.position = Vector2(400, 200)
	watcher.projectile_scene = arena.projectile_scene
	watcher.combat_enabled = true
	arena.get_node("World").add_child(watcher)
	watcher.rotation = 0.0
	watcher._wander_timer = 9999.0
	watcher._wander_target = watcher.global_position
	var alerted_flag := [false]
	watcher.alert_changed.connect(func(a: bool) -> void: alerted_flag[0] = alerted_flag[0] or a)
	player.global_position = watcher.global_position + Vector2(70, 0)
	var start_pos: Vector2 = watcher.global_position
	for i in 90:
		await get_tree().physics_frame
	_check(watcher.alert == 2, "bandit spots the ranger in its cone")
	_check(alerted_flag[0], "bandit announces it is alerted")
	_check(watcher.global_position.distance_to(start_pos) > 1.0, "alerted bandit closes in")
	watcher.queue_free()
	player.health = player.max_health

	# Tall grass breaks detection.
	var watcher2: Node = arena.enemy_scene.instantiate()
	watcher2.position = Vector2(400, 260)
	watcher2.combat_enabled = true
	arena.get_node("World").add_child(watcher2)
	watcher2.rotation = 0.0
	watcher2._wander_timer = 9999.0
	watcher2._wander_target = watcher2.global_position
	var grass: Node = arena.hide_patch_scene.instantiate()
	grass.patch_radius = 70.0
	arena.get_node("World").add_child(grass)
	grass.global_position = Vector2(640, 260)
	player.global_position = Vector2(640, 260)
	for i in 60:
		await get_tree().physics_frame
	_check(player.in_hide_patch, "player is concealed inside tall grass")
	_check(watcher2._awareness < 0.3, "tall grass keeps the ranger unseen")
	watcher2.queue_free()

	# Silent takedown from behind.
	var victim: Node = arena.enemy_scene.instantiate()
	victim.position = Vector2(200, 620)
	victim.combat_enabled = true
	arena.get_node("World").add_child(victim)
	victim.rotation = 0.0
	player.global_position = victim.global_position + Vector2(-40, 0)
	player._takedown_cooldown = 0.0
	player._try_takedown()
	_check(victim._state == 3, "takedown drops an unaware bandit from behind")

	# Noise draws nearby bandits.
	var listener: Node = arena.enemy_scene.instantiate()
	listener.position = Vector2(900, 300)
	listener.combat_enabled = true
	arena.get_node("World").add_child(listener)
	listener.rotation = 0.0
	get_tree().call_group("noise_listeners", "hear_noise", Vector2(900, 200), 200.0)
	_check(listener.alert == 1, "a nearby bandit investigates noise")

	# Mission rating reflects whether the ranger stayed unseen.
	arena._was_detected = false
	_check(arena._victory_text().contains("silence"), "unseen run earns the silent victory")
	arena._was_detected = true
	_check(arena._victory_text().contains("saw you"), "a spotted run is called out")

	# Pause menu freezes gameplay but stays interactive.
	pause_menu._open()
	_check(get_tree().paused, "pause menu pauses the tree")
	_check(not player.can_process(), "player stops while paused")
	_check(pause_menu.can_process(), "pause menu still processes while paused")
	pause_menu._resume_game()
	_check(not get_tree().paused, "resume unpauses")

	# Movement mode toggle: screen-relative by default, hero-relative on demand.
	Settings.movement = Settings.Movement.SCREEN
	player.rotation = 0.0
	_check(player._movement_vector(Vector2(0, -1)).is_equal_approx(Vector2(0, -1)), "screen-relative W goes up")
	pause_menu._toggle_movement()
	_check(Settings.movement == Settings.Movement.HERO, "pause menu toggles movement mode")
	_check(pause_menu._move.text.contains("Hero"), "pause menu shows hero-relative label")
	_check(player._movement_vector(Vector2(0, -1)).is_equal_approx(Vector2(1, 0)), "hero-relative W moves forward")
	_check(player._movement_vector(Vector2(1, 0)).is_equal_approx(Vector2(0, 1)), "hero-relative D strafes right")
	pause_menu._toggle_movement()
	_check(Settings.movement == Settings.Movement.SCREEN, "pause menu toggles back")

	# View tilt: identity when top-down, foreshortened when tilted.
	Settings.set_tilted(false)
	var ground: Sprite2D = game._ground_tiles[0].node
	_check(Settings.project(Vector2(100, 100)).is_equal_approx(Vector2(100, 100)), "top-down view leaves the plane unchanged")
	_check(ground.texture.get_width() >= 512, "ground uses a higher-resolution texture")
	_check(
		ground.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		"ground is filtered smoothly"
	)
	pause_menu._toggle_view()
	_check(Settings.is_tilted(), "pause menu enables the tilted view")
	_check(Settings.project(Vector2(100, 100)).is_equal_approx(Vector2(100, 100 * Settings.TILT_AMOUNT)), "tilted view foreshortens the ground plane")
	_check(
		is_equal_approx(ground.scale.y, ground.scale.x * Settings.TILT_AMOUNT),
		"tilted view squashes the ground texture with the plane"
	)
	_check(pause_menu._view.text.contains("Tilted"), "pause menu shows tilted label")
	_check(Settings.view_offset(Vector2(0, 100)).is_equal_approx(Vector2(0, 100 * (Settings.TILT_AMOUNT - 1.0))), "view offset projects flat positions")
	pause_menu._toggle_view()
	_check(not Settings.is_tilted(), "pause menu returns to top-down")
	_check(is_equal_approx(ground.scale.y, ground.scale.x), "top-down restores the ground texture")

	# Display preference: fullscreen fills the screen so the 2D canvas is drawn
	# at native resolution rather than a small window stretched by the camera.
	var start_fullscreen: bool = Settings.fullscreen
	_check(InputMap.has_action("toggle_fullscreen"), "F11 fullscreen action is bound")
	_check(pause_menu._window != null and pause_menu._window.visible, "pause menu shows the window toggle")
	_check(
		pause_menu._window.text.contains("Fullscreen") == start_fullscreen,
		"window label matches the display mode"
	)
	pause_menu._toggle_fullscreen()
	_check(Settings.fullscreen != start_fullscreen, "pause menu toggles fullscreen")
	_check(
		pause_menu._window.text.contains("Fullscreen") == Settings.fullscreen,
		"window label follows the toggle"
	)
	pause_menu._toggle_fullscreen()
	_check(Settings.fullscreen == start_fullscreen, "fullscreen toggle restores the original mode")

	# Clear stage one: stage two should spawn with a brute captain.
	_kill_all(arena)
	await get_tree().process_frame
	_check(arena._stage == 2, "stage two begins after first push")
	_check(arena._enemies_alive == 4, "stage two spawns four bandits (got %d)" % arena._enemies_alive)
	var brute: Node = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if "archetype" in e and e.archetype == 2 and e._state != 3:
			brute = e
	_check(brute != null, "brute captain present in stage two")
	if brute:
		_check(brute.max_health >= 140.0, "brute is tougher")
		_check(brute.get_node("BanditSprite").scale.x > 1.1, "brute sprite is larger")

	# Clear stage two: victory.
	_kill_all(arena)
	await get_tree().process_frame
	_check(arena._finished, "mission finished after stage two")
	_check(arena.get_node("HUD")._banner.visible, "victory banner shown")

	# Brute always drops a health pickup; collecting it heals.
	var pickups: Node = arena.get_node("World")
	var loot: Array = get_tree().get_nodes_in_group("pickups")
	_check(loot.size() > 0, "loot dropped")
	var pickup: Node = loot[0]
	for other in loot:
		if other != pickup:
			other.free()
	pickup.kind = 0 # HEALTH
	player.health = 40.0
	pickup.global_position = player.global_position
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_check(player.health > 40.0, "health pickup heals player (%.0f)" % player.health)
	_check(not is_instance_valid(pickup), "pickup consumed")

	# Floating pickup text fades out and cleans itself up.
	await get_tree().create_timer(1.4).timeout
	var stray_labels := 0
	for child in get_children():
		if child is Label:
			stray_labels += 1
	_check(stray_labels == 0, "floating pickup text cleans up")

	# Cover heights and weapon clearance.
	var log_cover: Node = arena.cover_scene.instantiate()
	log_cover.kind = "log"
	arena.get_node("World").add_child(log_cover)
	log_cover.global_position = Vector2(50, 50)
	var rock_cover: Node = arena.cover_scene.instantiate()
	rock_cover.kind = "rock"
	arena.get_node("World").add_child(rock_cover)
	rock_cover.global_position = Vector2(50, -50)
	var wall_cover: Node = arena.cover_scene.instantiate()
	wall_cover.kind = "wall"
	arena.get_node("World").add_child(wall_cover)
	_check(log_cover.get_cover_height() < rock_cover.get_cover_height(), "log is lower than a rock")
	_check(rock_cover.get_cover_height() < wall_cover.get_cover_height(), "rock is lower than a wall")

	# Range hierarchy: knives < atlatl < longbow.
	var stats: Dictionary = player.WEAPON_STATS
	var bow_range: float = stats[0]["speed"] * stats[0]["lifetime"]
	var atl_range: float = stats[2]["speed"] * stats[2]["lifetime"]
	var knife_range: float = stats[1]["speed"] * stats[1]["lifetime"]
	_check(atl_range < bow_range, "atlatl range is shorter than the longbow")
	_check(knife_range < atl_range, "knife range is shorter than the atlatl")

	# The player's shots carry their weapon's clearance.
	var bow_shot: Node = await _fire_and_capture(player, 0)
	var atl_shot: Node = await _fire_and_capture(player, 2)
	var knife_shot: Node = await _fire_and_capture(player, 1)
	_check(bow_shot.arc_clearance > atl_shot.arc_clearance, "longbow clears more than the atlatl")
	_check(atl_shot.arc_clearance > knife_shot.arc_clearance, "atlatl clears more than knives")

	# Behavior: the bow clears a rock, the atlatl clears a log but not a rock.
	var bow_arrow: Node = _spawn_static_projectile(arena, rock_cover, 1.6)
	var atl_log: Node = _spawn_static_projectile(arena, log_cover, 1.0)
	var atl_rock: Node = _spawn_static_projectile(arena, rock_cover, 1.0)
	var knife_log: Node = _spawn_static_projectile(arena, log_cover, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_check(is_instance_valid(bow_arrow), "longbow arrow clears a rock")
	_check(is_instance_valid(atl_log), "atlatl dart clears a log")
	_check(not is_instance_valid(atl_rock), "atlatl dart is stopped by a rock")
	_check(not is_instance_valid(knife_log), "knife is stopped by a log")

	# A self-intersecting silhouette silently renders nothing; make sure the
	# dart actually triangulates and shows its flights and point.
	var dart_visual: Polygon2D = atl_shot.get_node("Visual")
	_check(
		not Geometry2D.triangulate_polygon(dart_visual.polygon).is_empty(),
		"atlatl dart silhouette renders"
	)
	_check(atl_shot.get_node("Visual/Fletch").visible, "atlatl dart shows fletching")
	_check(atl_shot.get_node("Visual/Tip").visible, "atlatl dart shows its point")

	print("SMOKE TEST: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _kill_all(_arena: Node) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.has_method("take_damage") and "archetype" in e:
			e.take_damage(9999.0)


func _walls_clear() -> bool:
	for cover in get_tree().get_nodes_in_group("cover"):
		if cover.kind != "wall":
			continue
		if not RoadGeometry.is_clear(cover.global_position, cover.cover_size, cover.rotation):
			return false
	return true


func _fire_and_capture(player: Node, weapon: int) -> Node:
	var before := get_children()
	player._set_weapon(weapon)
	player._fire_timer = 0.0
	player._try_fire()
	await get_tree().process_frame
	for child in get_children():
		if not before.has(child) and "arc_clearance" in child:
			return child
	return null


func _spawn_static_projectile(arena: Node, target: Node, clearance: float) -> Node:
	var proj: Node = arena.projectile_scene.instantiate()
	proj.team = "player"
	proj.speed = 0.0
	proj.arc_clearance = clearance
	add_child(proj)
	proj.global_position = target.global_position
	return proj


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok  ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
