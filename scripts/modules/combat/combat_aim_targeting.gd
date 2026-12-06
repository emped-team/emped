class_name CombatAimTargeting
extends RefCounted

## Leaf module for FighterBase enemy targeting, Z lock-on reticle updates, and front-cone soft lock.
## CRITICAL: Preserves MICRO_LOCK_COS_LIMIT = 0.793353 (cos(37.5 deg) -> front 75-deg cone, +-37.5 deg).
## Keeps zero cyclic reference to FighterBase.

const MICRO_LOCK_COS_LIMIT := 0.793353 # cos(37.5 deg) -> front 75-deg cone (±37.5 deg)

const PASSTHROUGH_MODES := [
	"dash_attack", "flame_rush", "cyber_phantom", "aim_chidori", "zoro_sanzen_sekai",
	"aim_rasengan", "aim_ice_time", "aim_light_sword", "aim_law_radio",
	"shanks_kamusari", "aim_yasuo_e", "aim_leesin_q2", "yasuo_last_breath",
	"naruto_twin_rasen", "kaido_ragnaraku", "kaido_flaming_dragon",
	"itachi_crow_dash", "pain_asura_rush", "zed_shadow_dash", "lux_prism_dash",
	"leesin_iron_rush", "luffy_jet_rifle", "sasuke_lightning_dash",
	"magma_hound_dash", "ice_capsule_dash", "light_kick_beam",
	"law_takt_surge", "shanks_charge", "yasuo_gale_dash", "zoro_asura_dash",
	"aim_hiraishin", "aim_law_shambles",
	"awk_cyber_overdrive_dash", "awk_cyber_dimension", "awk_yasuo_gale_twin",
	"awk_yasuo_hellfire_dash", "awk_yasuo_nightbringer_r", "awk_leesin_dragon_rush",
	"awk_zed_nebula_dash", "awk_zed_galaxy_mark", "awk_lux_prism_rush",
]


static func _is_fighter_node(node: Variant) -> bool:
	return node is CharacterBody3D and is_instance_valid(node) and node.has_method("receive_hit")


static func is_passthrough_mode(mode_name: String) -> bool:
	return (mode_name in PASSTHROUGH_MODES) or mode_name.ends_with("_dash") or mode_name.ends_with("_rush")


static func apply_micro_soft_lock_on(f) -> void:
	if f._is_aiming() or f._aim_was_active or f.is_dead_or_respawning:
		return
	var is_post_passthrough: bool = f._passthrough_lock_timer > 0.0
	var max_dist: float = f.PASSTHROUGH_LOCK_RADIUS if is_post_passthrough else f.MICRO_LOCK_RADIUS
	var max_y: float = 2.2 if is_post_passthrough else 1.8
	var flat_face := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z)
	flat_face = flat_face.normalized() if flat_face.length_squared() > 0.001 else Vector3.FORWARD
	var best_target = null
	var best_score := 9999.0
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var other = node
		if other.is_dead_or_respawning or other.is_invincible():
			continue
		if absf(other.global_position.y - f.global_position.y) > max_y:
			continue
		var diff: Vector3 = other.global_position - f.global_position
		diff.y = 0.0
		var d := diff.length()
		if d < 0.02 or d > max_dist:
			continue
		var dir_n := diff / d
		var dot := flat_face.dot(dir_n)
		if not is_post_passthrough and dot < f.MICRO_LOCK_COS_LIMIT:
			continue
		var score := d - dot * 0.45
		if score < best_score:
			best_score = score
			best_target = other
	if is_instance_valid(best_target):
		var to_t: Vector3 = best_target.global_position - f.global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			f.facing_dir = to_t.normalized()
			f._update_visual_facing()


static func find_nearby_bounced_enemy(f, max_dist: float, st_stunned: int, hs_ground_bounce: int) -> Node:
	var best: Node = null
	var best_d := max_dist
	var flat_face := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z)
	flat_face = flat_face.normalized() if flat_face.length_squared() > 0.001 else Vector3.FORWARD
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var tf = node
		if tf.is_dead_or_respawning or tf.state != st_stunned:
			continue
		if tf.hit_state == hs_ground_bounce or (tf._victim_jw_bounce_count >= 1 and (not tf.is_on_floor() or tf.global_position.y > 0.12)):
			var d: float = f.global_position.distance_to(tf.global_position)
			if d <= best_d:
				var flat_to := Vector3(tf.global_position.x - f.global_position.x, 0.0, tf.global_position.z - f.global_position.z)
				var flat_d := flat_to.length()
				if flat_d >= 0.35 and flat_face.dot(flat_to / flat_d) < f.MICRO_LOCK_COS_LIMIT:
					continue
				best_d = d
				best = tf
	return best


static func find_nearby_airborne_stunned_enemy(f, max_dist: float, st_stunned: int) -> Node:
	var best: Node = null
	var best_d := max_dist
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var tf = node
		if tf.is_dead_or_respawning or tf.state != st_stunned:
			continue
		if not tf.is_on_floor() or tf.velocity.y > 1.8 or tf.global_position.y > 0.30:
			var d: float = f.global_position.distance_to(tf.global_position)
			if d <= best_d:
				best_d = d
				best = tf
	return best


static func get_aim_point(f, default_dist: float = 4.8) -> Vector3:
	if f._is_aiming() or f._aim_was_active:
		if is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning:
			return f._aim_locked_target.global_position
		if f._aim_was_active and f.aim_cursor_pos.is_finite() and not f.aim_cursor_pos.is_zero_approx():
			return f.aim_cursor_pos
		var front_t = f._find_enemy_in_direction(f.facing_dir, maxf(default_dist, 5.5))
		if is_instance_valid(front_t):
			return front_t.global_position
	return f.global_position + f.facing_dir * default_dist


static func get_locked_aim_point(f, default_dist: float = 5.5) -> Vector3:
	if f._has_locked_aim_point:
		return f._locked_aim_point
	return f.get_aim_point(default_dist)


static func find_safe_blink_pos(f, target_pos: Vector3, desired_pos: Vector3, max_drop: float = 2.4) -> Vector3:
	var w3d: World3D = f.get_world_3d()
	if w3d == null:
		return desired_pos
	var space_state := w3d.direct_space_state
	if space_state == null:
		return desired_pos
	var base_dir := target_pos - desired_pos
	base_dir.y = 0.0
	if base_dir.length_squared() < 0.001:
		base_dir = f.facing_dir
	else:
		base_dir = base_dir.normalized()
	var candidates: Array[Vector3] = [
		desired_pos,
		target_pos + base_dir * 1.45,
		target_pos + base_dir.rotated(Vector3.UP, PI * 0.5) * 1.45,
		target_pos + base_dir.rotated(Vector3.UP, -PI * 0.5) * 1.45,
		target_pos,
		f.global_position,
	]
	for c in candidates:
		var from_p := Vector3(c.x, maxf(c.y, target_pos.y) + 1.8, c.z)
		var to_p := Vector3(c.x, c.y - max_drop, c.z)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p)
		q.collision_mask = 1
		var hit := space_state.intersect_ray(q)
		if not hit.is_empty():
			var floor_y: float = hit["position"].y
			var out := c
			out.y = maxf(c.y, floor_y + 0.05)
			return out
	return f.global_position


static func find_magnet_target(f, cursor: Vector3, max_dist: float, snap_radius: float = 2.2) -> Node:
	var best: Node = null
	var best_d := snap_radius
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var other = node
		if other.is_dead_or_respawning:
			continue
		if f.global_position.distance_to(other.global_position) > max_dist + 0.5:
			continue
		var d := Vector2(cursor.x - other.global_position.x, cursor.z - other.global_position.z).length()
		if d <= best_d:
			best_d = d
			best = other
	return best


static func find_enemy_in_direction(f, dir_n: Vector3, max_dist: float, exclude: Node = null, range_3d: bool = false, min_dot: float = MICRO_LOCK_COS_LIMIT) -> Node:
	# range_3d: gate max_dist on true 3D distance (same reach as _find_nearest_enemy) instead of flat distance.
	# Default min_dot = MICRO_LOCK_COS_LIMIT (cos(37.5 deg) ≈ 0.793353 -> front 75-deg cone).
	var flat_dir := Vector3(dir_n.x, 0.0, dir_n.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	else:
		flat_dir = flat_dir.normalized()
	var best: Node = null
	var best_score := -1.0
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or node == exclude or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var other = node
		if other.is_dead_or_respawning:
			continue
		if range_3d and f.global_position.distance_to(other.global_position) > max_dist:
			continue
		var to_f: Vector3 = other.global_position - f.global_position
		to_f.y = 0.0
		var d := to_f.length()
		if d < 0.05 or d > max_dist:
			continue
		var dot := flat_dir.dot(to_f / d)
		if dot >= min_dot:
			var score := dot * 2.0 - (d / maxf(max_dist, 1.0)) * 0.5
			if score > best_score:
				best_score = score
				best = other
	return best


static func update_aim_lock_on(f, delta: float, st_idle: int, st_move: int, st_aiming: int) -> void:
	if not (f.state in [st_idle, st_move, st_aiming]):
		return
	# Authentic GetAmped Z Lock-On: stationary stance, crisp auto-lock on nearest enemy,
	# direction keys switch lock target or smoothly steer manual aim cursor within TEC range!
	f._aim_anim_t += delta
	f._aim_switch_cd = maxf(0.0, f._aim_switch_cd - delta)
	var max_r: float = f.get_aim_range()
	var aim_in: Vector3 = f._get_aim_input_vector()
	var prev_locked = f._aim_locked_target

	if not f._aim_was_active:
		f._aim_was_active = true
		f._aim_manual_mode = false
		f._aim_locked_target = f._find_enemy_in_direction(f.facing_dir, max_r) # front cone only: Z never spins you to an enemy behind
		if is_instance_valid(f._aim_locked_target):
			f.aim_cursor_pos = f._aim_locked_target.global_position
		else:
			f.aim_cursor_pos = f.global_position + f.facing_dir * minf(4.8, max_r)
	else:
		if aim_in.length_squared() > 0.04:
			var dir_n := aim_in.normalized()
			var switched := false
			if f._aim_switch_cd <= 0.0:
				var other = f._find_enemy_in_direction(dir_n, max_r, f._aim_locked_target, false, 0.45)
				if is_instance_valid(other):
					f._aim_locked_target = other
					f._aim_manual_mode = false
					f._aim_switch_cd = 0.22
					switched = true
			if not switched:
				var keep_lock := false
				if not f._aim_manual_mode and is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning:
					var to_cur_t: Vector3 = f._aim_locked_target.global_position - f.global_position
					to_cur_t.y = 0.0
					if to_cur_t.length() <= max_r + 1.0 and to_cur_t.length() > 0.05 and dir_n.dot(to_cur_t.normalized()) >= 0.45:
						keep_lock = true
				if keep_lock:
					f.aim_cursor_pos = f._aim_locked_target.global_position
				else:
					f._aim_manual_mode = true
					f._aim_locked_target = null
					var next_cur: Vector3 = f.aim_cursor_pos + dir_n * (11.5 * delta)
					next_cur.y = f.global_position.y
					var off := Vector2(next_cur.x - f.global_position.x, next_cur.z - f.global_position.z)
					if off.length() > max_r:
						off = off.normalized() * max_r
					f.aim_cursor_pos = Vector3(f.global_position.x + off.x, f.global_position.y, f.global_position.z + off.y)
					var magnet = f._find_magnet_target(f.aim_cursor_pos, max_r, 1.8)
					if is_instance_valid(magnet):
						f._aim_locked_target = magnet
						f._aim_manual_mode = false
						f.aim_cursor_pos = magnet.global_position
					else:
						f.facing_dir = f.facing_dir.lerp(dir_n, clampf(delta * 18.0, 0.0, 1.0)).normalized()
			else:
				f.aim_cursor_pos = f._aim_locked_target.global_position
		else:
			if not f._aim_manual_mode and is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning and f.global_position.distance_to(f._aim_locked_target.global_position) <= max_r + 1.2:
				f.aim_cursor_pos = f._aim_locked_target.global_position
			elif f._aim_manual_mode and Vector2(f.aim_cursor_pos.x - f.global_position.x, f.aim_cursor_pos.z - f.global_position.z).length() <= max_r + 1.0:
				var m_t = f._find_magnet_target(f.aim_cursor_pos, max_r, 1.6)
				if is_instance_valid(m_t):
					f._aim_locked_target = m_t
					f._aim_manual_mode = false
					f.aim_cursor_pos = m_t.global_position
			else:
				f._aim_manual_mode = false
				f._aim_locked_target = f._find_enemy_in_direction(f.facing_dir, max_r) # front cone only: Z never spins you to an enemy behind
				if is_instance_valid(f._aim_locked_target):
					f.aim_cursor_pos = f._aim_locked_target.global_position
				else:
					f.aim_cursor_pos = f.global_position + f.facing_dir * minf(4.8, max_r)

	if is_instance_valid(f._aim_locked_target) and f._aim_locked_target != prev_locked:
		SfxHelper.play(f.vfx_parent, "ukemi", -14.0, 1.75)

	var to_cur: Vector3 = f.aim_cursor_pos - f.global_position
	to_cur.y = 0.0
	if to_cur.length_squared() > 0.01 and f.state in [st_idle, st_move, st_aiming]:
		f.facing_dir = to_cur.normalized()

	var is_locked := is_instance_valid(f._aim_locked_target)
	var col := Color(0.22, 0.96, 1.0, 0.96) if is_locked else Color(0.28, 0.88, 1.0, 0.78)

	# Keep range perimeter ring & trajectory dots hidden (clean arcade lock-on!)
	if f.aim_range_ring:
		f.aim_range_ring.visible = false
	for d in f.aim_dots:
		d.visible = false

	# 1) Crisp Pulsing Under-Foot Cyan-Gold Lock-On Brackets at locked target / aim cursor
	if f.aim_ring:
		f.aim_ring.visible = true
		f.aim_ring.global_position = Vector3(f.aim_cursor_pos.x, f.aim_cursor_pos.y + 0.10, f.aim_cursor_pos.z)
		f.aim_ring.rotate_y(delta * (3.6 if is_locked else 1.8))
		var pulse := 1.0 + sin(f._aim_anim_t * 10.0) * (0.11 if is_locked else 0.04)
		f.aim_ring.scale = Vector3(pulse, 1.0, pulse)
		if f._aim_ring_mat:
			f._aim_ring_mat.albedo_color = col
			f._aim_ring_mat.emission = Color(col.r, col.g, col.b)

	# 2) Crisp Rotating Cyan-Gold Diamond Target Ring above locked target
	if f.aim_crosshair:
		if is_locked:
			f.aim_crosshair.visible = true
			var bob := sin(f._aim_anim_t * 9.5) * 0.14
			f.aim_crosshair.global_position = f._aim_locked_target.global_position + Vector3(0.0, 2.45 + bob, 0.0)
			f.aim_crosshair.rotate_y(delta * 4.5)
		else:
			f.aim_crosshair.visible = false

	# 3) Thin Cyan-Gold Laser Sight Line between fighter and target/cursor while Z is held
	if f._aim_line:
		var line_start: Vector3 = f.global_position + Vector3(0.0, 0.88, 0.0)
		var line_end: Vector3 = (
			f._aim_locked_target.global_position + Vector3(0.0, 0.88, 0.0)
			if is_locked
			else Vector3(f.aim_cursor_pos.x, f.global_position.y + 0.88, f.aim_cursor_pos.z)
		)
		var diff := line_end - line_start
		var dist := diff.length()
		if dist > 0.25 and diff.is_finite():
			f._aim_line.visible = true
			f._aim_line.global_position = (line_start + line_end) * 0.5
			f._aim_line.scale = Vector3(1.0, 1.0, dist)
			if absf(diff.normalized().dot(Vector3.UP)) < 0.99:
				f._aim_line.look_at(line_end, Vector3.UP)
			if f._aim_line_mat:
				f._aim_line_mat.albedo_color = Color(0.24, 0.96, 1.0, 0.82 if is_locked else 0.45)
				f._aim_line_mat.emission = Color(0.24, 0.96, 1.0)
		else:
			f._aim_line.visible = false


static func set_aim_visual(f, show_ring: bool) -> void:
	if not show_ring:
		f._aim_was_active = false
		f._aim_manual_mode = false
		f._aim_locked_target = null
		if f.aim_range_ring: f.aim_range_ring.visible = false
		if f.aim_ring: f.aim_ring.visible = false
		if f.aim_crosshair: f.aim_crosshair.visible = false
		if f._aim_line: f._aim_line.visible = false
		for d in f.aim_dots:
			d.visible = false


static func find_enemy_inside_law_room(f) -> Node:
	if f.active_law_room_timer <= 0.0:
		return null
	var best: Node = null
	var best_d := INF
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var tf = node
		if tf.is_dead_or_respawning:
			continue
		if tf.global_position.distance_to(f.active_law_room_pos) <= f.active_law_room_radius:
			var d: float = tf.global_position.distance_to(f.global_position)
			if d < best_d:
				best_d = d
				best = tf
	return best


static func soft_lock_on(f, radius: float) -> void:
	var target = f._find_enemy_in_direction(f.facing_dir, radius)
	if is_instance_valid(target):
		var to_t: Vector3 = target.global_position - f.global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			f.facing_dir = to_t.normalized()
			f._update_visual_facing()


static func find_nearest_enemy(f, max_dist: float) -> Node:
	var best: Node = null
	var best_d := max_dist
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not is_instance_valid(node) or f.is_allied_with(node):
			continue
		if not _is_fighter_node(node):
			continue
		var other = node
		if other.is_dead_or_respawning:
			continue
		var d: float = f.global_position.distance_to(other.global_position)
		if d <= best_d:
			best_d = d
			best = other
	return best


static func find_nearest_field_item(f, max_dist: float) -> FieldItem:
	var best: FieldItem = null
	var best_d := max_dist
	for node in f.get_tree().get_nodes_in_group("field_items"):
		if not is_instance_valid(node):
			continue
		var item := node as FieldItem
		if item == null:
			continue
		var d := Vector2(f.global_position.x - item.global_position.x, f.global_position.z - item.global_position.z).length()
		if d <= best_d and absf(f.global_position.y - item.global_position.y) <= 1.8:
			best_d = d
			best = item
	return best
