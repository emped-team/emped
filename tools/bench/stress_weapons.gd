extends SceneTree
# Every body x weapon: full move list against a live opponent, plus weapon swaps mid-attack. Prints STEP markers so errors can be located.
const BODIES := ["body_agile", "body_balanced", "body_heavy"]
const WEAPONS := ["bare_fist", "boxing_gloves", "blade_sword"]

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

func _reset(p: CharacterBody3D, e: CharacterBody3D, base: Vector3) -> void:
	p.global_position = base
	p.velocity = Vector3.ZERO
	p.facing_dir = Vector3(1.0, 0.0, 0.0)
	p.mp = p.max_mp
	p.hp = p.max_hp
	if is_instance_valid(e):
		e.global_position = base + Vector3(1.3, 0.0, 0.0)
		e.velocity = Vector3.ZERO
		e.hp = e.max_hp

func _run() -> void:
	await process_frame
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await _frames(240)
	var btns := _find_all(root, func(n: Node) -> bool: return n is Button and (n as Button).text.begins_with("▶ 바로 대전") and (n as Button).is_visible_in_tree(), [])
	(btns[0] as Button).pressed.emit()
	await _frames(60)
	var fighters := _find_all(root, func(n: Node) -> bool: return n is CharacterBody3D and n.get("body_morph_id") != null, [])
	var p: CharacterBody3D = null
	var e: CharacterBody3D = null
	for f in fighters:
		if (f as Node).get_script().resource_path.ends_with("player.gd"):
			p = f
		else:
			e = f
	if e.get("ai_enabled") != null:
		e.set("ai_enabled", false)
	var base: Vector3 = p.global_position
	var steps := 0
	for body in BODIES:
		for wep in WEAPONS:
			print("STEP equip ", body, " ", wep)
			p.equip_body_morph(body, true)
			p.equip_body_weapon(wep, true)
			await _frames(20)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " C chain")
			for i in 5:
				p.try_weak_attack()
				await _frames(16)
			await _frames(50)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " X")
			p.try_strong_attack()
			await _frames(60)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " C-X")
			p.try_weak_attack()
			await _frames(14)
			p.try_strong_attack()
			await _frames(60)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " charge")
			if p.can_start_charge_strong():
				p.start_charge_strong()
				await _frames(70)
				p.release_charge_strong()
			await _frames(60)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " dash attack")
			p.start_dash()
			await _frames(8)
			p.try_weak_attack()
			await _frames(50)
			p.start_dash()
			await _frames(8)
			p.try_strong_attack()
			await _frames(60)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " air")
			p.try_jump()
			await _frames(12)
			p.try_weak_attack()
			await _frames(16)
			p.try_weak_attack()
			await _frames(16)
			p.try_strong_attack()
			await _frames(90)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " aim C")
			p.try_aim_weak()
			await _frames(60)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " aim X")
			p.try_aim_strong()
			await _frames(70)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " special")
			p.try_special_skill()
			await _frames(90)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " swap mid C")
			p.try_weak_attack()
			await _frames(5)
			p.equip_body_weapon(WEAPONS[(WEAPONS.find(wep) + 1) % 3], false)
			await _frames(30)
			p.equip_body_weapon(wep, false)
			await _frames(10)
			_reset(p, e, base)
			print("STEP ", body, "/", wep, " swap mid X")
			p.try_strong_attack()
			await _frames(8)
			p.equip_body_weapon(WEAPONS[(WEAPONS.find(wep) + 2) % 3], false)
			await _frames(30)
			p.equip_body_weapon(wep, false)
			await _frames(10)
			steps += 1
	print("STRESS_DONE combos=", steps)
	quit()
