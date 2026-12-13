extends Node
## Headless smoke test for The Boar Hunt: trail, boars, Horace, win and fail.

const RoadGeometry := preload("res://scripts/road.gd")

var _failures: int = 0


func _ready() -> void:
	var hunt: Node = load("res://scenes/boar_hunt.tscn").instantiate()
	add_child(hunt)
	await get_tree().process_frame

	var player: Node = hunt.get_node("World/Player")
	var hud: Node = hunt.get_node("HUD")
	var pause_menu: Node = hunt.get_node("PauseMenu")

	_check(hunt.snowy, "the hunt uses the winter ground")
	_check(hunt._intro_active, "hunt intro starts active")
	_check(_walls_clear(), "brick walls stay out of the road")
	_check(hunt._trail != null, "the tracking trail is spawned")
	_check(hunt._horace != null, "Horace is in the party")
	_check(hunt._boar_one != null, "the first boar is in the wallow")
	_check(not hunt._boar_one.hostile_from_start, "the first boar starts unaware")
	_check(hunt._boar_one.target == player, "the first boar hunts the ranger")
	_check(hud._score_label != null, "hunt HUD shows a score line")

	hunt._end_intro()
	_check(player.combat_enabled, "combat enabled after the briefing")
	_check(not hunt._intro_active, "hunt intro ended")

	# Follow the trail print by print.
	var trail: Node = hunt._trail
	var before: int = hunt.score
	for p in trail.points:
		player.global_position = p
		await get_tree().process_frame
	_check(trail.is_complete(), "following the prints completes the trail")
	_check(hunt.score > before, "the trail awards a score")
	_check(hunt._trail_done, "the level records the completed trail")
	_check(hunt._phase == hunt.PHASE_HUNT, "the hunt is still on the first boar")

	# The first boar can be shot down; that brings out the second.
	before = hunt.score
	hunt._boar_one.take_damage(9999.0)
	await get_tree().process_frame
	_check(hunt._phase == hunt.PHASE_PROTECT, "the first kill starts the protection phase")
	_check(hunt.score > before, "the first boar awards a score")

	await get_tree().create_timer(1.4).timeout
	_check(hunt._boar_two != null, "the second boar breaks cover")
	if hunt._boar_two != null:
		_check(hunt._boar_two.hostile_from_start, "the second boar is hostile from the start")
		_check(hunt._boar_two.target == hunt._horace, "the second boar charges Horace")
		_check(hunt._horace.threat == hunt._boar_two, "Horace knows the boar is coming")

	# A boar that reaches its quarry wounds it.
	var horace_health: float = hunt._horace.health
	hunt._boar_two.global_position = hunt._horace.global_position + Vector2(20, 0)
	hunt._boar_two._damage_timer = 0.0
	hunt._boar_two._check_contact()
	_check(hunt._horace.health < horace_health, "the second boar can wound Horace")

	# Kill the second boar and win the hunt.
	before = hunt.score
	hunt._boar_two.take_damage(9999.0)
	await get_tree().process_frame
	_check(hunt._finished, "the hunt ends when the second boar falls")
	_check(hunt._victory, "the hunt is won with Horace alive")
	_check(hunt.score > before, "the rescue and time bonuses score")
	_check(hunt.best_score >= hunt.score, "the hunt keeps a best score")

	# Pause menu links to the learning area and the training yard.
	pause_menu._open()
	_check(get_tree().paused, "pause menu pauses the hunt")
	pause_menu._resume_game()
	_check(pause_menu.back_scene == "res://scenes/main.tscn", "back button targets the learning area")
	_check(pause_menu._back != null and pause_menu._back.visible, "pause menu shows the back button")
	_check(
		pause_menu.extra_scene == "res://scenes/training.tscn",
		"extra button targets the training yard"
	)
	_check(pause_menu._extra != null and pause_menu._extra.visible, "pause menu shows the training link")
	_check(pause_menu._window != null and pause_menu._window.visible, "pause menu shows the window toggle")

	hunt.queue_free()
	await get_tree().process_frame

	# A fresh hunt fails if Horace is downed.
	var second: Node = load("res://scenes/boar_hunt.tscn").instantiate()
	add_child(second)
	await get_tree().process_frame
	second._end_intro()
	second._horace.take_damage(9999.0)
	await get_tree().process_frame
	_check(second._finished, "downing Horace ends the hunt")
	_check(second._phase == second.PHASE_FAILED, "Horace downed is a mission failure")
	_check(not second._victory, "the downed hunt is not a victory")

	print("BOAR HUNT SMOKE TEST: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _walls_clear() -> bool:
	for cover in get_tree().get_nodes_in_group("cover"):
		if cover.kind != "wall":
			continue
		if not RoadGeometry.is_clear(cover.global_position, cover.cover_size, cover.rotation):
			return false
	return true


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok  ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
