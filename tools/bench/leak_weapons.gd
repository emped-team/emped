extends SceneTree
# Memory / node / VRAM growth over repeated weapon swaps (the path My Page save and lobby cycle use)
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

func _mon(tag: String) -> void:
	print("MON %s nodes=%d objs=%d orphans=%d static_mb=%.1f vram_mb=%.1f tex_mb=%.1f buf_mb=%.1f" % [tag,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])

func _run() -> void:
	await process_frame
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await _frames(240)
	var btns := _find_all(root, func(n: Node) -> bool: return n is Button and (n as Button).text.begins_with("▶ 바로 대전") and (n as Button).is_visible_in_tree(), [])
	(btns[0] as Button).pressed.emit()
	await _frames(120)
	var p: CharacterBody3D = null
	for f in _find_all(root, func(n: Node) -> bool: return n is CharacterBody3D and n.get("body_morph_id") != null, []):
		if (f as Node).get_script().resource_path.ends_with("player.gd"):
			p = f
	var ui: Node = _find_all(root, func(n: Node) -> bool: return n.has_method("open_my_page"), [])[0]
	_mon("start")
	var weps := ["boxing_gloves", "blade_sword", "bare_fist"]
	for i in 60:
		p.equip_body_weapon(weps[i % 3], false)
		await _frames(4)
		if i % 15 == 14:
			await _frames(30)
			_mon("swap%02d" % (i + 1))
	var loadout: Dictionary = ui.get("_active_mypage_loadout")
	if not loadout.is_empty():
		for i in 30:
			var l2 := loadout.duplicate(true)
			l2["weapon_id"] = weps[i % 3]
			ui._apply_mypage_loadout_to_player(l2, false)
			await _frames(4)
			if i % 15 == 14:
				await _frames(30)
				_mon("mypage_apply%02d" % (i + 1))
	else:
		print("MON no active mypage loadout")
	quit()
