extends SceneTree
# Cold-start My Page path: how long each click (weapon / body select, save) freezes the game.

func _init() -> void:
	_run()

func _find_all(n: Node, pred: Callable, acc: Array) -> Array:
	if pred.call(n):
		acc.append(n)
	for c in n.get_children():
		_find_all(c, pred, acc)
	return acc

func _frames(n: int) -> void:
	for f in n:
		await process_frame

func _worst_frame_ms(n: int) -> float:
	var worst := 0.0
	var t := Time.get_ticks_usec()
	for f in n:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - t) / 1000.0)
		t = now
	return worst

func _measure(tag: String, fn: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	fn.call()
	var call_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var worst := await _worst_frame_ms(20)
	print("HITCH %-40s call=%7.1fms  worst_next_frame=%7.1fms" % [tag, call_ms, worst])

func _run() -> void:
	await process_frame
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await _frames(240)
	var ui: Node = _find_all(root, func(n: Node) -> bool: return n.has_method("open_my_page"), [])[0]
	var panel: Node = ui.get("_my_page_panel")
	print("HITCH baseline worst frame over 60: %.1fms" % (await _worst_frame_ms(60)))
	await _measure("open_my_page", func() -> void: ui.open_my_page(0))
	for step in [["weapon_id", "boxing_gloves"], ["weapon_id", "blade_sword"], ["weapon_id", "bare_fist"],
			["body_id", "body_male_heavy"], ["weapon_id", "boxing_gloves"], ["weapon_id", "blade_sword"],
			["body_id", "body_female_agile"], ["weapon_id", "boxing_gloves"], ["body_id", "body_female_heavy"],
			["body_id", "body_male_balanced"], ["weapon_id", "blade_sword"]]:
		await _measure("select %s=%s" % step, func() -> void: panel.apply_part_selection(step[0], step[1]))
	await _measure("save_and_equip", func() -> void: panel.save_and_equip())
	await _measure("close_panel", func() -> void: panel.close_panel())
	quit()
