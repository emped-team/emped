class_name ChallengeBossPatterns
extends RefCounted

## Specialized Giant Boss Pattern Builder for Challenge Mode Theme Campaigns.
##
## Kits:
##   - "titan_quake"     : 강철 요새 총력전 Final Boss 대지 거신 타이탄 (Earth Tremor / Quake patterns)
##   - "flame_warlord"   : 천공 항로 개척전 Final Boss 거대 폭염 투신 (Thunder Sweep / Flame Volley / Ring)
##   - "phantom_archon"  : 그림자 전선 결전 Final Boss 환영 대사제 거신 아바타 (Cleave / Dark Flame / Barrier)
##
## Every pattern enforces:
##   1. Explicit floor telegraph (charge_sec >= 1.15s) + readable boss windup pose.
##   2. Guardable OR dodgeable (breaks_guard = false, safezones >= 3.5m, zero homing).
##   3. Fair damage cap (<= 18.0) & hitstun cap (<= 0.90s < 2.0s).
##   4. Guaranteed post-pattern punish recovery window (punish_recovery_sec >= 0.85s).

const SANITIZER := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")

const KIT_TITAN_QUAKE := "titan_quake"
const KIT_FLAME_WARLORD := "flame_warlord"
const KIT_PHANTOM_ARCHON := "phantom_archon"


static func has_kit(kit_id: String) -> bool:
	return kit_id in [KIT_TITAN_QUAKE, KIT_FLAME_WARLORD, KIT_PHANTOM_ARCHON]


static func get_pattern_names_for_kit(kit_id: String) -> Array[String]:
	match kit_id:
		KIT_TITAN_QUAKE:
			return [
				"QUAKE_PUNCH_CRACK",
				"TITAN_QUAKE_CLEAVE",
				"TREMOR_AFTERSHOCK_TRIO",
				"SEAQUAKE_TSUNAMI_RING",
			]
		KIT_FLAME_WARLORD:
			return [
				"THUNDER_BAGUA_SWEEP",
				"DRAGON_LEAP_SLAM",
				"BOLO_BREATH_VOLLEY",
				"FLAMING_DRAGON_SAFEZONE",
			]
		KIT_PHANTOM_ARCHON:
			return [
				"TOTSUKA_CLEAVE",
				"SUSANOO_METEOR_SLAM",
				"AMATERASU_TRIO",
				"YATA_CATACLYSM_RING",
			]
		_:
			return ["COLOSSAL_CLEAVE", "LEAP_SLAM", "TRIPLE_BARRAGE", "CATACLYSM_SAFEZONE"]


static func _clamp_arena_xz(pos: Vector3, margin: float, half_x: float, half_z: float) -> Vector3:
	var lx := maxf(2.0, half_x - margin)
	var lz := maxf(2.0, half_z - margin)
	return Vector3(clampf(pos.x, -lx, lx), 0.0, clampf(pos.z, -lz, lz))


## Builds a pure pattern specification dict consumed by PveManager.start_boss_raid_pattern().
## Returns:
##   {
##     "pattern": String, "duration": float, "punish_recovery_sec": float,
##     "leap": bool, "leap_target": Vector3, "leap_duration": float,
##     "safezone_center": Vector3, "safezone_radius": float,
##     "pattern_tip": String,
##     "immediate_telegraphs": Array[Dictionary],
##     "pending_telegraphs": Array[Dictionary],
##   }
static func build_pattern_spec(
	kit_id: String,
	pat_idx: int,
	boss_name: String,
	origin: Vector3,
	target_pos: Vector3,
	is_phase2: bool,
	eff_scale: float,
	phase2_atk_mult: float,
	arena_half_x: float = 23.0,
	arena_half_z: float = 17.5
) -> Dictionary:
	var idx := clampi(pat_idx, 0, 3)
	var to_tgt := target_pos - origin
	to_tgt.y = 0.0
	var dir := to_tgt.normalized() if to_tgt.length_squared() > 0.001 else Vector3.LEFT
	var dmg_mult := minf(phase2_atk_mult, 1.15) if is_phase2 else 1.0
	var spd_mult := 0.90 if is_phase2 else 1.0 # Keep telegraphs strictly >= 1.15s even in Phase 2!

	match kit_id:
		KIT_TITAN_QUAKE:
			return _build_titan_quake_pattern(idx, boss_name, origin, target_pos, dir, is_phase2, eff_scale, dmg_mult, spd_mult, arena_half_x, arena_half_z)
		KIT_FLAME_WARLORD:
			return _build_flame_warlord_pattern(idx, boss_name, origin, target_pos, dir, is_phase2, eff_scale, dmg_mult, spd_mult, arena_half_x, arena_half_z)
		KIT_PHANTOM_ARCHON:
			return _build_phantom_archon_pattern(idx, boss_name, origin, target_pos, dir, is_phase2, eff_scale, dmg_mult, spd_mult, arena_half_x, arena_half_z)
		_:
			return {}


static func _make_fair_tel(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate(true)
	out["charge_sec"] = snappedf(maxf(SANITIZER.MIN_BOSS_TELEGRAPH_SEC, float(out.get("charge_sec", 1.35))), 0.01)
	out["damage"] = roundf(clampf(float(out.get("damage", 13.0)), 6.0, SANITIZER.MAX_BOSS_TELEGRAPH_DAMAGE))
	out["hitstun"] = snappedf(clampf(float(out.get("hitstun", 0.65)), 0.30, SANITIZER.MAX_BOSS_TELEGRAPH_DISABLE_SEC), 0.01)
	out["breaks_guard"] = false
	out["homing"] = 0.0
	out["punish_recovery_sec"] = snappedf(maxf(SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, float(out.get("punish_recovery_sec", 0.90))), 0.01)
	return out


static func _build_titan_quake_pattern(
	idx: int,
	boss_name: String,
	origin: Vector3,
	target_pos: Vector3,
	dir: Vector3,
	p2: bool,
	eff_scale: float,
	dmg_mult: float,
	spd_mult: float,
	hx: float,
	hz: float
) -> Dictionary:
	var col_quake := Color(0.76, 0.94, 1.0)
	var col_crack := Color(0.92, 0.98, 1.0)
	var col_sea := Color(0.32, 0.74, 1.0)
	var p2_tag := "[P2 진동 해방] " if p2 else ""
	var flat_orig := Vector3(origin.x, 0.0, origin.z)

	match idx:
		0: # QUAKE_PUNCH_CRACK — 대지 진동 대기 균열 강타 (선형 균열 + 전방 충격 부채꼴)
			var charge_s := snappedf(maxf(1.30, 1.48 * spd_mult), 0.01)
			var rad := snappedf(clampf(3.7 * eff_scale, 8.2, 10.2), 0.1)
			var dmg := roundf(minf(16.0, 13.5 * dmg_mult))
			var punish_rec := 0.95 if not p2 else 0.85
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "titan_quake_punch_crack",
				"pattern": "QUAKE_PUNCH_CRACK",
				"label": "대지 진동 · 대기 균열 강타! (%s)" % boss_name,
				"shape": "cone",
				"origin": flat_orig,
				"dir": dir,
				"radius": rad,
				"charge_sec": charge_s,
				"damage": dmg,
				"kb_horiz": 14.5,
				"hitstun": 0.72,
				"color": col_quake,
				"punish_recovery_sec": punish_rec,
				"quake_fx": true,
			})]
			var pend: Array[Dictionary] = []
			var dur := charge_s
			if p2:
				pend.append({
					"delay": 0.45,
					"track_live": false,
					"origin": flat_orig,
					"spec": _make_fair_tel({
						"id": "titan_quake_fault_line",
						"pattern": "QUAKE_PUNCH_CRACK",
						"label": "대기 균열 · 직선 진동파!",
						"shape": "line",
						"origin": flat_orig,
						"dir": dir,
						"length": 14.5,
						"width": 3.2,
						"charge_sec": 1.18,
						"damage": roundf(minf(15.0, 12.0 * dmg_mult)),
						"kb_horiz": 14.0,
						"hitstun": 0.65,
						"color": col_crack,
						"punish_recovery_sec": punish_rec,
						"quake_fx": true,
					}),
				})
				dur = maxf(charge_s, 1.63)
			return {
				"pattern": "QUAKE_PUNCH_CRACK",
				"duration": dur,
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s대지 거신이 대기를 잡으면 측면 대시 또는 가드 후 0.9초 반격 틈 공략!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": pend,
			}

		1: # TITAN_QUAKE_CLEAVE — 거신 창극 도약 진동 내려찍기
			var slam_pos := _clamp_arena_xz(target_pos, 3.8, hx, hz)
			var charge_s := snappedf(maxf(1.38, 1.56 * spd_mult), 0.01)
			var rad := 6.0 if not p2 else 6.8
			var dmg := roundf(minf(17.0, 14.5 * dmg_mult))
			var punish_rec := 1.00 if not p2 else 0.88
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "titan_polearm_quake_slam",
				"pattern": "TITAN_QUAKE_CLEAVE",
				"label": "거신 창극 · 진동 대지 분쇄!",
				"shape": "circle",
				"origin": slam_pos,
				"dir": dir,
				"radius": rad,
				"charge_sec": charge_s,
				"damage": dmg,
				"kb_horiz": 15.5,
				"hitstun": 0.78,
				"color": col_sea,
				"punish_recovery_sec": punish_rec,
				"quake_fx": true,
			})]
			var pend: Array[Dictionary] = []
			if p2:
				pend.append({
					"delay": 0.50,
					"track_live": false,
					"origin": slam_pos,
					"spec": _make_fair_tel({
						"id": "titan_aftershock_ring",
						"pattern": "TITAN_QUAKE_CLEAVE",
						"label": "진동 여진 링! (중심 안전지대)",
						"shape": "ring",
						"origin": slam_pos,
						"dir": dir,
						"radius": 10.8,
						"safezone_ratio": 0.36,
						"charge_sec": 1.32,
						"damage": roundf(minf(15.0, 12.0 * dmg_mult)),
						"kb_horiz": 14.0,
						"hitstun": 0.65,
						"color": col_quake,
						"punish_recovery_sec": punish_rec,
						"quake_fx": true,
					}),
				})
			return {
				"pattern": "TITAN_QUAKE_CLEAVE",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": true,
				"leap_target": slam_pos,
				"leap_duration": charge_s,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s착지 원 바깥 대시 또는 2층 점프 회피 -> 착지 후 1.0초 무방비 역습!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": pend,
			}

		2: # TREMOR_AFTERSHOCK_TRIO — 3연쇄 진동 여진 (이동 시 확정 회피, 비유도)
			var interval := 0.48 if p2 else 0.56
			var charge_s := snappedf(maxf(1.18, 1.28 * spd_mult), 0.01)
			var p1_pos := _clamp_arena_xz(target_pos, 3.0, hx, hz)
			var p2_pos := _clamp_arena_xz(target_pos + dir * 2.6, 3.0, hx, hz)
			var p3_pos := _clamp_arena_xz(target_pos + dir * 5.2, 3.0, hx, hz)
			var punish_rec := 1.00 if not p2 else 0.88
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "titan_tremor_1",
				"pattern": "TREMOR_AFTERSHOCK_TRIO",
				"label": "진동 여진 · 1파!",
				"shape": "circle",
				"origin": p1_pos,
				"dir": dir,
				"radius": 3.8,
				"charge_sec": charge_s,
				"damage": roundf(minf(13.0, 10.0 * dmg_mult)),
				"kb_horiz": 11.5,
				"hitstun": 0.58,
				"color": col_quake,
				"punish_recovery_sec": punish_rec,
				"quake_fx": true,
			})]
			var pend: Array[Dictionary] = [
				{
					"delay": interval,
					"track_live": true,
					"fallback_pos": p2_pos,
					"arena_half_x": hx,
					"arena_half_z": hz,
					"spec": _make_fair_tel({
						"id": "titan_tremor_2",
						"pattern": "TREMOR_AFTERSHOCK_TRIO",
						"label": "진동 여진 · 2파!",
						"shape": "circle",
						"dir": dir,
						"radius": 4.1,
						"charge_sec": charge_s,
						"damage": roundf(minf(14.0, 11.0 * dmg_mult)),
						"kb_horiz": 12.5,
						"hitstun": 0.62,
						"color": col_sea,
						"punish_recovery_sec": punish_rec,
						"quake_fx": true,
					}),
				},
				{
					"delay": interval * 2.0,
					"track_live": true,
					"fallback_pos": p3_pos,
					"arena_half_x": hx,
					"arena_half_z": hz,
					"spec": _make_fair_tel({
						"id": "titan_tremor_3",
						"pattern": "TREMOR_AFTERSHOCK_TRIO",
						"label": "진동 여진 · 3파 (대균열)!",
						"shape": "circle",
						"dir": dir,
						"radius": 4.6,
						"charge_sec": charge_s,
						"damage": roundf(minf(15.0, 12.5 * dmg_mult)),
						"kb_horiz": 14.0,
						"hitstun": 0.68,
						"color": col_crack,
						"punish_recovery_sec": punish_rec,
						"quake_fx": true,
					}),
				},
			]
			return {
				"pattern": "TREMOR_AFTERSHOCK_TRIO",
				"duration": snappedf(interval * 2.0 + charge_s, 0.01),
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s여진 3연타는 바닥 표시 후 1.2초 뒤 폭발! 이동 회피 또는 강타 카운터로 끊어라!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": pend,
			}

		_: # SEAQUAKE_TSUNAMI_RING — 대격변 · 철벽 요새 대지진 (발밑 안전지대 링!)
			var center := _clamp_arena_xz(origin, 5.0, hx, hz)
			var charge_s := snappedf(maxf(1.65, 1.92 * spd_mult), 0.01)
			var ring_rad := 12.6 if not p2 else 13.6
			var safe_ratio := 0.34
			var dmg := roundf(minf(18.0, 15.5 * dmg_mult))
			var punish_rec := 1.10 if not p2 else 0.95
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "titan_seaquake_tsunami_ring",
				"pattern": "SEAQUAKE_TSUNAMI_RING",
				"label": "대격변 · 철벽 요새 대지진! (보스 발밑 안전지대)",
				"shape": "ring",
				"origin": center,
				"dir": dir,
				"radius": ring_rad,
				"safezone_ratio": safe_ratio,
				"charge_sec": charge_s,
				"damage": dmg,
				"kb_horiz": 16.0,
				"hitstun": 0.80,
				"color": col_sea,
				"punish_recovery_sec": punish_rec,
				"quake_fx": true,
			})]
			var pend: Array[Dictionary] = []
			if p2:
				pend.append({
					"delay": 0.65,
					"track_live": false,
					"origin": center,
					"spec": _make_fair_tel({
						"id": "titan_seaquake_fissure",
						"pattern": "SEAQUAKE_TSUNAMI_RING",
						"label": "대지 균열 충격선!",
						"shape": "line",
						"origin": center,
						"dir": dir,
						"length": 14.5,
						"width": 2.8,
						"charge_sec": 1.22,
						"damage": roundf(minf(14.0, 11.5 * dmg_mult)),
						"kb_horiz": 13.5,
						"hitstun": 0.62,
						"color": col_crack,
						"punish_recovery_sec": punish_rec,
						"quake_fx": true,
					}),
				})
			return {
				"pattern": "SEAQUAKE_TSUNAMI_RING",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": center,
				"safezone_radius": snappedf(ring_rad * safe_ratio, 0.01),
				"pattern_tip": "%s대지진 링 예고 시 보스 발밑 안전지대(%.1fm) 돌입 -> 1.1초 대형 반격 찬스!" % [p2_tag, ring_rad * safe_ratio],
				"immediate_telegraphs": imm,
				"pending_telegraphs": pend,
			}


static func _build_flame_warlord_pattern(
	idx: int,
	boss_name: String,
	origin: Vector3,
	target_pos: Vector3,
	dir: Vector3,
	p2: bool,
	eff_scale: float,
	dmg_mult: float,
	spd_mult: float,
	hx: float,
	hz: float
) -> Dictionary:
	var col_haki := Color(0.68, 0.22, 0.98)
	var col_fire := Color(1.0, 0.36, 0.08)
	var p2_tag := "[P2 폭염 각성] " if p2 else ""
	var flat_orig := Vector3(origin.x, 0.0, origin.z)

	match idx:
		0: # THUNDER_BAGUA_SWEEP
			var charge_s := snappedf(maxf(1.26, 1.44 * spd_mult), 0.01)
			var rad := snappedf(clampf(3.7 * eff_scale, 8.2, 10.4), 0.1)
			var punish_rec := 0.92 if not p2 else 0.82
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "kaido_thunder_bagua_cone",
				"pattern": "THUNDER_BAGUA_SWEEP",
				"label": "뇌격 분쇄 · 횡강타! (%s)" % boss_name,
				"shape": "cone",
				"origin": flat_orig,
				"dir": dir,
				"radius": rad,
				"charge_sec": charge_s,
				"damage": roundf(minf(16.0, 13.5 * dmg_mult)),
				"kb_horiz": 15.0,
				"hitstun": 0.72,
				"color": col_haki,
				"punish_recovery_sec": punish_rec,
			})]
			return {
				"pattern": "THUNDER_BAGUA_SWEEP",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s뇌격 강타 부채꼴 측면 회피 또는 가드 반격 -> 0.9초 반격 틈!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": [],
			}
		1: # DRAGON_LEAP_SLAM
			var slam_pos := _clamp_arena_xz(target_pos, 3.6, hx, hz)
			var charge_s := snappedf(maxf(1.36, 1.54 * spd_mult), 0.01)
			var punish_rec := 0.96 if not p2 else 0.86
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "kaido_ragnaraku_slam",
				"pattern": "DRAGON_LEAP_SLAM",
				"label": "천둥 낙하 · 도약 대지 분쇄!",
				"shape": "circle",
				"origin": slam_pos,
				"dir": dir,
				"radius": 6.2 if not p2 else 7.0,
				"charge_sec": charge_s,
				"damage": roundf(minf(17.0, 14.5 * dmg_mult)),
				"kb_horiz": 16.0,
				"hitstun": 0.76,
				"color": col_haki.lerp(col_fire, 0.35),
				"punish_recovery_sec": punish_rec,
			})]
			return {
				"pattern": "DRAGON_LEAP_SLAM",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": true,
				"leap_target": slam_pos,
				"leap_duration": charge_s,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s도약 착지 원 이탈 후 착지 후딜 0.95초 집중 공격!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": [],
			}
		2: # BOLO_BREATH_VOLLEY
			var interval := 0.45 if p2 else 0.54
			var charge_s := snappedf(maxf(1.16, 1.26 * spd_mult), 0.01)
			var p1_pos := _clamp_arena_xz(target_pos, 2.8, hx, hz)
			var punish_rec := 0.95 if not p2 else 0.85
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "kaido_bolo_1",
				"pattern": "BOLO_BREATH_VOLLEY",
				"label": "적열 화염 포효 · 1탄!",
				"shape": "circle",
				"origin": p1_pos,
				"dir": dir,
				"radius": 3.8,
				"charge_sec": charge_s,
				"damage": roundf(minf(13.0, 10.5 * dmg_mult)),
				"kb_horiz": 12.0,
				"hitstun": 0.58,
				"color": col_fire,
				"punish_recovery_sec": punish_rec,
			})]
			var pend: Array[Dictionary] = [
				{
					"delay": interval,
					"track_live": true,
					"fallback_pos": _clamp_arena_xz(target_pos + dir * 2.8, 2.8, hx, hz),
					"arena_half_x": hx,
					"arena_half_z": hz,
					"spec": _make_fair_tel({
						"id": "kaido_bolo_2",
						"pattern": "BOLO_BREATH_VOLLEY",
						"label": "적열 화염 포효 · 2탄!",
						"shape": "circle",
						"dir": dir,
						"radius": 4.2,
						"charge_sec": charge_s,
						"damage": roundf(minf(14.0, 11.5 * dmg_mult)),
						"kb_horiz": 13.0,
						"hitstun": 0.62,
						"color": col_fire,
						"punish_recovery_sec": punish_rec,
					}),
				},
				{
					"delay": interval * 2.0,
					"track_live": true,
					"fallback_pos": _clamp_arena_xz(target_pos + dir * 5.2, 2.8, hx, hz),
					"arena_half_x": hx,
					"arena_half_z": hz,
					"spec": _make_fair_tel({
						"id": "kaido_bolo_3",
						"pattern": "BOLO_BREATH_VOLLEY",
						"label": "적열 화염 포효 · 3탄!",
						"shape": "circle",
						"dir": dir,
						"radius": 4.6,
						"charge_sec": charge_s,
						"damage": roundf(minf(15.0, 12.5 * dmg_mult)),
						"kb_horiz": 14.0,
						"hitstun": 0.66,
						"color": Color(0.95, 0.20, 0.16),
						"punish_recovery_sec": punish_rec,
					}),
				},
			]
			return {
				"pattern": "BOLO_BREATH_VOLLEY",
				"duration": snappedf(interval * 2.0 + charge_s, 0.01),
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s3연속 화염운석 낙하: 계속 이동하면 확정 회피, 강타로 카운터 브레이크 가능!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": pend,
			}
		_: # FLAMING_DRAGON_SAFEZONE
			var center := _clamp_arena_xz(origin, 5.0, hx, hz)
			var charge_s := snappedf(maxf(1.65, 1.90 * spd_mult), 0.01)
			var ring_rad := 12.6 if not p2 else 13.6
			var safe_ratio := 0.34
			var punish_rec := 1.05 if not p2 else 0.92
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "kaido_flaming_dragon_ring",
				"pattern": "FLAMING_DRAGON_SAFEZONE",
				"label": "폭염 대재앙 · 화염 폭풍 링! (보스 발밑 안전지대)",
				"shape": "ring",
				"origin": center,
				"dir": dir,
				"radius": ring_rad,
				"safezone_ratio": safe_ratio,
				"charge_sec": charge_s,
				"damage": roundf(minf(18.0, 15.5 * dmg_mult)),
				"kb_horiz": 16.5,
				"hitstun": 0.80,
				"color": col_fire,
				"punish_recovery_sec": punish_rec,
			})]
			return {
				"pattern": "FLAMING_DRAGON_SAFEZONE",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": center,
				"safezone_radius": snappedf(ring_rad * safe_ratio, 0.01),
				"pattern_tip": "%s폭염 대재앙 링: 보스 발밑 안전지대(%.1fm) 돌입 또는 2층 회피 후 폭딜!" % [p2_tag, ring_rad * safe_ratio],
				"immediate_telegraphs": imm,
				"pending_telegraphs": [],
			}


static func _build_phantom_archon_pattern(
	idx: int,
	boss_name: String,
	origin: Vector3,
	target_pos: Vector3,
	dir: Vector3,
	p2: bool,
	eff_scale: float,
	dmg_mult: float,
	spd_mult: float,
	hx: float,
	hz: float
) -> Dictionary:
	var col_susanoo := Color(1.0, 0.38, 0.08)
	var col_amaterasu := Color(0.76, 0.14, 0.32)
	var p2_tag := "[P2 완성체 거신 아바타] " if p2 else ""
	var flat_orig := Vector3(origin.x, 0.0, origin.z)

	match idx:
		0: # TOTSUKA_CLEAVE
			var charge_s := snappedf(maxf(1.28, 1.44 * spd_mult), 0.01)
			var rad := snappedf(clampf(3.7 * eff_scale, 8.2, 10.2), 0.1)
			var punish_rec := 0.92 if not p2 else 0.82
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "itachi_totsuka_cleave",
				"pattern": "TOTSUKA_CLEAVE",
				"label": "심판의 대검 · 거신 아바타 대참격! (%s)" % boss_name,
				"shape": "cone",
				"origin": flat_orig,
				"dir": dir,
				"radius": rad,
				"charge_sec": charge_s,
				"damage": roundf(minf(16.0, 13.5 * dmg_mult)),
				"kb_horiz": 14.5,
				"hitstun": 0.72,
				"color": col_susanoo,
				"punish_recovery_sec": punish_rec,
			})]
			return {
				"pattern": "TOTSUKA_CLEAVE",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s심판검 부채꼴 예고 시 측면 회피 또는 가드 후 0.9초 반격!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": [],
			}
		1: # SUSANOO_METEOR_SLAM
			var slam_pos := _clamp_arena_xz(target_pos, 3.6, hx, hz)
			var charge_s := snappedf(maxf(1.36, 1.52 * spd_mult), 0.01)
			var punish_rec := 0.96 if not p2 else 0.86
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "itachi_susanoo_slam",
				"pattern": "SUSANOO_METEOR_SLAM",
				"label": "거신 아바타 · 주홍 대지 분쇄!",
				"shape": "circle",
				"origin": slam_pos,
				"dir": dir,
				"radius": 6.0 if not p2 else 6.8,
				"charge_sec": charge_s,
				"damage": roundf(minf(16.5, 14.0 * dmg_mult)),
				"kb_horiz": 15.0,
				"hitstun": 0.74,
				"color": col_susanoo,
				"punish_recovery_sec": punish_rec,
			})]
			return {
				"pattern": "SUSANOO_METEOR_SLAM",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": true,
				"leap_target": slam_pos,
				"leap_duration": charge_s,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s원형 예고 구역 이탈 후 착지 반격 틈 공략!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": [],
			}
		2: # AMATERASU_TRIO
			var interval := 0.46 if p2 else 0.55
			var charge_s := snappedf(maxf(1.16, 1.26 * spd_mult), 0.01)
			var p1_pos := _clamp_arena_xz(target_pos, 2.8, hx, hz)
			var punish_rec := 0.95 if not p2 else 0.85
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "itachi_amaterasu_1",
				"pattern": "AMATERASU_TRIO",
				"label": "암흑 화염 · 1식!",
				"shape": "circle",
				"origin": p1_pos,
				"dir": dir,
				"radius": 3.7,
				"charge_sec": charge_s,
				"damage": roundf(minf(13.0, 10.5 * dmg_mult)),
				"kb_horiz": 11.5,
				"hitstun": 0.60,
				"color": col_amaterasu,
				"punish_recovery_sec": punish_rec,
			})]
			var pend: Array[Dictionary] = [
				{
					"delay": interval,
					"track_live": true,
					"fallback_pos": _clamp_arena_xz(target_pos + dir * 2.6, 2.8, hx, hz),
					"arena_half_x": hx,
					"arena_half_z": hz,
					"spec": _make_fair_tel({
						"id": "itachi_amaterasu_2",
						"pattern": "AMATERASU_TRIO",
						"label": "암흑 화염 · 2식!",
						"shape": "circle",
						"dir": dir,
						"radius": 4.0,
						"charge_sec": charge_s,
						"damage": roundf(minf(14.0, 11.5 * dmg_mult)),
						"kb_horiz": 12.5,
						"hitstun": 0.62,
						"color": col_amaterasu,
						"punish_recovery_sec": punish_rec,
					}),
				},
				{
					"delay": interval * 2.0,
					"track_live": true,
					"fallback_pos": _clamp_arena_xz(target_pos + dir * 5.0, 2.8, hx, hz),
					"arena_half_x": hx,
					"arena_half_z": hz,
					"spec": _make_fair_tel({
						"id": "itachi_amaterasu_3",
						"pattern": "AMATERASU_TRIO",
						"label": "암흑 화염 · 3식!",
						"shape": "circle",
						"dir": dir,
						"radius": 4.4,
						"charge_sec": charge_s,
						"damage": roundf(minf(15.0, 12.5 * dmg_mult)),
						"kb_horiz": 13.5,
						"hitstun": 0.66,
						"color": col_susanoo,
						"punish_recovery_sec": punish_rec,
					}),
				},
			]
			return {
				"pattern": "AMATERASU_TRIO",
				"duration": snappedf(interval * 2.0 + charge_s, 0.01),
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": Vector3.ZERO,
				"safezone_radius": 0.0,
				"pattern_tip": "%s암흑 화염 3연쇄는 바닥 예고 후 1.2초 뒤 점화! 이동 회피 또는 강타로 캔슬!" % p2_tag,
				"immediate_telegraphs": imm,
				"pending_telegraphs": pend,
			}
		_: # YATA_CATACLYSM_RING
			var center := _clamp_arena_xz(origin, 5.0, hx, hz)
			var charge_s := snappedf(maxf(1.65, 1.88 * spd_mult), 0.01)
			var ring_rad := 12.4 if not p2 else 13.4
			var safe_ratio := 0.34
			var punish_rec := 1.05 if not p2 else 0.92
			var imm: Array[Dictionary] = [_make_fair_tel({
				"id": "itachi_yata_ring",
				"pattern": "YATA_CATACLYSM_RING",
				"label": "주홍 광탄 대결계! (보스 발밑 안전지대)",
				"shape": "ring",
				"origin": center,
				"dir": dir,
				"radius": ring_rad,
				"safezone_ratio": safe_ratio,
				"charge_sec": charge_s,
				"damage": roundf(minf(17.5, 15.0 * dmg_mult)),
				"kb_horiz": 16.0,
				"hitstun": 0.78,
				"color": col_susanoo,
				"punish_recovery_sec": punish_rec,
			})]
			return {
				"pattern": "YATA_CATACLYSM_RING",
				"duration": charge_s,
				"punish_recovery_sec": punish_rec,
				"leap": false,
				"leap_target": Vector3.ZERO,
				"leap_duration": 0.0,
				"safezone_center": center,
				"safezone_radius": snappedf(ring_rad * safe_ratio, 0.01),
				"pattern_tip": "%s주홍 대결계: 보스 발밑 안전지대(%.1fm) 돌입 후 1.0초 반격 틈 공략!" % [p2_tag, ring_rad * safe_ratio],
				"immediate_telegraphs": imm,
				"pending_telegraphs": [],
			}
