extends Node
## Headless smoke test for Halt's training yard: trials, scoring, and links.

const RoadGeometry := preload("res://scripts/road.gd")

var _failures: int = 0


func _ready() -> void:
	var training: Node = load("res://scenes/training.tscn").instantiate()
	add_child(training)
	await get_tree().process_frame

	var player: Node = training.get_node("World/Player")
	var hud: Node = training.get_node("HUD")
	var pause_menu: Node = training.get_node("PauseMenu")

	_check(_walls_clear(), "brick walls stay out of the road")

	_check(training._intro_active, "training intro starts active")
	training._end_intro()
	_check(player.combat_enabled, "combat enabled after the briefing")
	_check(not training._intro_active, "training intro ended")

	_check(training._targets.size() == 3, "three practice targets")
	_check(training._sentries.size() == 3, "three training sentries")
	_check(training._sentries[0].passive_watcher, "sentries are passive watchers")
	_check(training._sentries[0].invulnerable, "sentries cannot be killed")
	_check(hud._score_label != null, "training HUD shows a score line")

	# Correct weapon hits the matching target and scores.
	var bow_target: Node = training._targets[0]
	var before: int = training.score
	bow_target.take_hit(bow_target.target_weapon, 10.0)
	_check(training.score > before, "a matching weapon hit scores")
	_check(bow_target.hits == 1, "the target records the hit")

	# A wrong weapon is feedback only: no score, no progress.
	before = training.score
	var wrong_weapon: int = (bow_target.target_weapon + 1) % 3
	bow_target.take_hit(wrong_weapon, 10.0)
	_check(training.score == before, "a wrong weapon does not score")
	_check(bow_target.hits == 1, "a wrong weapon does not progress the target")

	# The goal area completes the stealth trial when the ranger reaches it.
	before = training.score
	player.global_position = training.GOAL_POS
	for i in 6:
		await get_tree().physics_frame
	_check(training._stealth_done, "reaching the gate completes the stealth trial")
	_check(training.score > before, "the stealth trial awards a score")
	_check(not training._sentries[0].combat_enabled, "sentries stand down after the trial")

	# Pause menu has the link back to the learning area.
	pause_menu._open()
	_check(get_tree().paused, "pause menu pauses the training yard")
	pause_menu._resume_game()
	_check(pause_menu._back != null and pause_menu._back.visible, "pause menu shows the back button")
	_check(pause_menu.back_scene == "res://scenes/main.tscn", "back button targets the learning area")
	_check(pause_menu.extra_scene == "res://scenes/boar_hunt.tscn", "extra button targets the hunt")
	_check(pause_menu._extra != null and pause_menu._extra.visible, "pause menu shows the hunt link")
	_check(pause_menu._window != null and pause_menu._window.visible, "pause menu shows the window toggle")

	# Finish the remaining target hits and complete every trial.
	for target in training._targets:
		while target.hits < target.required_hits:
			target.take_hit(target.target_weapon, 10.0)
	await get_tree().process_frame
	_check(training._weapons_done, "all weapon trials complete")
	_check(training._all_done, "the full training run completes")
	_check(training.best_score >= training.score, "the best score is kept")

	print("TRAINING SMOKE TEST: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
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
