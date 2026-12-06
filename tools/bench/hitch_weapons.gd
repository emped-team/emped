extends SceneTree
# How long does a weapon swap freeze the game? Times each call path and the worst frame right after it.
var _last_us: int = 0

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
	print("HITCH %-44s call=%7.1fms  worst_next_frame=%7.1fms" % [tag, call_ms, worst])

func _run() -> void:
	await process_frame
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await _frames(240)
	var btns := _find_all(root, func(n: Node) -> bool: return n is Button and (n as Button).text.begins_with("▶ 바로 대전") and (n as Button).is_visible_in_tree(), [])
	(btns[0] as Button).pressed.emit()
	await _frames(150)
	var p: CharacterBody3D = null
	for f in _find_all(root, func(n: Node) -> bool: return n is CharacterBody3D and n.get("body_morph_id") != null, []):
		if (f as Node).get_script().resource_path.ends_with("player.gd"):
			p = f
	var ui: Node = _find_all(root, func(n: Node) -> bool: return n.has_method("open_my_page"), [])[0]
	print("HITCH baseline worst frame over 60: %.1fms" % (await _worst_frame_ms(60)))
	for round_i in 2:
		for w in ["boxing_gloves", "blade_sword", "bare_fist"]:
			await _measure("r%d equip_body_weapon %s" % [round_i, w], func() -> void: p.equip_body_weapon(w, false))
	var lo: Dictionary = ui.get("_active_mypage_loadout")
	print("HITCH mypage loadout body=", lo.get("body_id", "?"))
	for w in ["boxing_gloves", "blade_sword", "bare_fist"]:
		var l2 := lo.duplicate(true)
		l2["weapon_id"] = w
		await _measure("mypage apply (save&equip path) %s" % w, func() -> void: ui._apply_mypage_loadout_to_player(l2, false))
	for b in ["body_heavy", "body_agile", "body_balanced"]:
		await _measure("equip_body_morph %s" % b, func() -> void: p.equip_body_morph(b, false))
	quit()
