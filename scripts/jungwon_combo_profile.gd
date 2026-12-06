class_name JungwonComboProfile
extends RefCounted

# Non-destructive combat preset switcher ("default" vs "jungwon_mp").
# - Keeps "default" (current 3-body baseline + 1323 defender agency) 100% intact.
# - When "jungwon_mp" is active, separates 0-MP pure normal combos from MP-spent
#   combo extensions across all 3 body archetypes (Agile / Balanced / Heavy):
#   1) Agile (날렵이):
#      - 0 MP: C -> X(서머솔트 띄우기) -> V(1차 추격) -> 공중 C -> 공중 C -> 공중 X(내리꽂기 다운)
#      - MP 확장: ... -> 공중 C -> 공중 C -> 공중 XC(MP 어퍼컷) -> V(2차 점프 캔슬!) -> 공중 연계
#   2) Balanced (평범이):
#      - 0 MP: C -> C -> X(1차 바운딩) -> 대시 -> 대시 C(건져올리기) -> X(밀쳐내기 피니시)
#      - MP 확장: ... -> 대시 C -> 대시 XC(고숙련 고딜) / Z+X(저숙련 저딜) [2차 바운딩, 3차 금지!] -> 대시 C -> 마무리
#   3) Heavy (뚱이):
#      - 0 MP: 대시 X(어깨치기 강경직) -> X 홀드(제자리 풀차지 넉백)
#      - MP 확장: 대시 X -> XC(가드 무시 커맨드 잡기 패대기 고바운딩) -> X 홀드(풀차지 홈런 장외 넉백!)

const PROFILE_DEFAULT := "default"
const PROFILE_JUNGWON := "jungwon_mp"

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

static var active_profile: String = PROFILE_JUNGWON


static func normalize_profile(_raw: String) -> String:
	return PROFILE_JUNGWON


static func get_active_profile() -> String:
	active_profile = PROFILE_JUNGWON
	return PROFILE_JUNGWON


static func set_active_profile(_raw: String) -> String:
	active_profile = PROFILE_JUNGWON
	return PROFILE_JUNGWON


static func toggle_active_profile() -> String:
	active_profile = PROFILE_JUNGWON
	return PROFILE_JUNGWON


static func resolve_fighter_profile(_fighter: Object = null) -> String:
	return PROFILE_JUNGWON


static func is_jungwon(_fighter: Object = null) -> bool:
	return true


static func get_profile_badge(_prof: String = "") -> String:
	return "정원 표준"


static func get_profile_button_label(_prof: String = "") -> String:
	return "전투: 정원 표준"


static func get_profile_short_desc(_prof: String = "") -> String:
	return "평타 0MP 2~5타 완결 + MP 소모 시에만 2차 연장/더블바운딩/잡기홈런 개방"


static func _wep_socket(weapon_id: String, default_sock: String = "right_hand") -> String:
	if weapon_id == BODY_MORPH.WEAPON_SWORD and default_sock in ["right_hand", "left_hand", "weapon_tip"]:
		return "weapon_tip"
	return default_sock


static func apply_jungwon_overrides(base_cfg: Dictionary, body_id: String, weapon_id: String) -> Dictionary:
	var cfg: Dictionary = base_cfg.duplicate(true)
	var w_id := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	var col_p: Color = cfg.get("color", Color(0.28, 0.90, 1.0)) as Color
	var col_a: Color = cfg.get("accent", Color(1.0, 0.82, 0.24)) as Color
	var specials: Dictionary = (cfg.get("specials", {}) as Dictionary).duplicate(true)

	match body_id:
		BODY_MORPH.BODY_AGILE:
			cfg["role_badge"] = "공중 MP연장"
			cfg["cx_allowed_steps"] = [1, 2]
			cfg["gimmick"] = "[날렵이] 0MP: C→X→[V]→공중C·C·X(다운) / MP확장: 공중C·C→공중XC(어퍼)→2차[V]! / C·C·C 3타 다운"
			cfg["morph_summary"] = [
				"0 MP 기본: C → X(서머솔트) → [V] 추격 → 공중 C → 공중 C → 공중 X(단타 다운)!",
				"MP 확장(18MP): 공중 C·C → 공중 XC(어퍼컷) → 2차 [V] 추격 → 공중 마무리!",
				"지상 평타: C1 로우킥 → C2 미들킥 → C3 백스핀 하이킥(3타 다운 완결, 잡기 없음)",
				"피격 반격(28MP): 공중/바운드 중 [VV] 백덤블링 무적 탈출!",
			]
			cfg["cx_branch"] = BODY_MORPH._make_move(
				"cx_branch",
				"서머솔트 킥 띄우기! (→[V] 추격)",
				3.8, 0.225, 0.145, 0.365, 0.28, 12.6, 1.24, 2.28, col_p,
				{
					"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
					"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.2,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
				}
			)
			cfg["air_c"] = get_jungwon_air_chain_move("air_c1", w_id)
			cfg["air_x"] = get_jungwon_air_chain_move("air_x_slam", w_id)
			specials["j_x"] = BODY_MORPH._make_move(
				"jw_agile_air_upper",
				"[날렵] 공중 어퍼컷! (→2차 [V]!)",
				5.8, 0.068, 0.19, 0.18, 0.24, 8.2, 1.00, 2.65, col_a,
				{
					"slot": "j_x", "mp_cost": 18.0, "special_mode": "jw_agile_air_upper",
					"opens_chase": true, "causes_bounce": false, "causes_knockdown": false,
					"motion_style": "agile_air_uppercut",
					"emit_socket": _wep_socket(w_id, "right_hand"),
					"step_in_impulse": 3.8, "impact_progress": 0.32,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
				}
			)

		BODY_MORPH.BODY_BALANCED:
			cfg["role_badge"] = "더블 바운딩"
			cfg["cx_allowed_steps"] = [2]
			cfg["gimmick"] = "[평범이] 0MP: C→C→X(1차바운드)→대시C→X(다운) / X→X(바운드) / MP확장: 대시XC·Z+X 2차바운드! / C·C·C 3타 다운"
			cfg["morph_summary"] = [
				"0 MP 기본: C → C → X(회전킥 1차 바운딩) → 대시 C(건져올리기) → X(밀쳐내기 다운)!",
				"MP 확장(20MP): 대시 C → 대시 XC(고딜) / Z+X(이지) [2차 바운딩, 3차 금지]!",
				"지상 기본기: C1 리드잽 → C2 크로스 → C3 어크로스 훅(3타 다운) · X1 강킥 → X2 바운드 킥!",
				"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
			]
			var is_bal_sw := (w_id == BODY_MORPH.WEAPON_SWORD)
			var sock_slam := "weapon_tip" if is_bal_sw else "right_foot"
			var sock_hand := _wep_socket(w_id, "right_hand")
			var sock_pickup := "weapon_tip" if is_bal_sw else "left_hand"
			cfg["cx_branch"] = BODY_MORPH._make_move(
				"cx_branch",
				"투구깨기 1차 바운딩! (→대시 C / DXC!)" if is_bal_sw else "수직 도끼찍기 1차 바운딩! (→대시 C / DXC!)",
				4.4, 0.250, 0.140, 0.375, 0.62, -6.0, 1.06, 2.28, col_p,
				{
					"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "opens_chase": false,
					"chain_finisher": true, "combo_ext_type": "ground_bound",
					"motion_style": "bounce_axe_slam" if is_bal_sw else "mocap_accad_axe_kick",
					"emit_socket": sock_slam, "step_in_impulse": 5.4, "impact_progress": 0.45,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.022,
				}
			)
			var pickup_mv := BODY_MORPH._make_move(
				"d_c",
				"대시 건져올리기! (OTG 픽업 →C / X / DXC)",
				3.4, 0.140, 0.105, 0.250, 0.36, 8.6, 1.08, 2.35, col_a,
				{
					"opens_chase": false, "kneel_stagger": false, "causes_knockdown": false, "causes_bounce": false,
					"otg_capable": true, "otg_mode": "lift", "otg_lift_vy": 8.8, "hits_downed": true,
					"dash_lunge_dist": 1.85,
					"motion_style": "sword_slash_left" if is_bal_sw else "mixamo_uppercut",
					"emit_socket": sock_pickup, "step_in_impulse": 10.8,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "flame", "hitstop_bonus": 0.014,
				}
			)
			cfg["dash_c"] = pickup_mv
			cfg["d_c"] = pickup_mv
			# Phase 5/8: Balanced DXC & ZX preserve pure Ground Bounce with physically honest downward slams!
			specials["d_x"] = BODY_MORPH._make_move(
				"morph_bal_dxc_extend",
				"[보통·DXC] 도약 바운드 내려찍기!!",
				6.8, 0.120, 0.180, 0.220, 0.48, -6.8, 1.12, 2.65, col_p,
				{
					"slot": "d_x", "mp_cost": 20.0, "special_mode": "morph_bal_dxc_extend",
					"causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
					"jw_mp_second_bounce": true, "combo_ext_type": "ground_bound", "dash_lunge_dist": 2.30,
					"motion_style": "bounce_axe_slam" if is_bal_sw else "bal_dive_axe_slam",
					"emit_socket": sock_slam, "step_in_impulse": 8.2, "impact_progress": 0.38,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.022,
				}
			)
			specials["a_b"] = BODY_MORPH._make_move(
				"morph_bal_zx_bounce",
				"[보통·ZX] 확정 바운드 스매시!",
				5.4, 0.150, 0.160, 0.240, 0.55, -6.0, 1.08, 2.45, col_a,
				{
					"slot": "a_b", "mp_cost": 16.0, "special_mode": "morph_bal_zx_bounce",
					"causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
					"jw_mp_second_bounce": true, "combo_ext_type": "ground_bound",
					"motion_style": "bounce_axe_slam" if is_bal_sw else "bal_overhead_smash",
					"emit_socket": sock_hand, "step_in_impulse": 6.4, "impact_progress": 0.40,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.020,
				}
			)

		BODY_MORPH.BODY_HEAVY:
			cfg["role_badge"] = "땅찍 · OTG"
			cfg["cx_allowed_steps"] = [1]
			cfg["gimmick"] = "[뚱이] 땅찍기 & 누운 상대 OTG 추가타 전용! X→X(대지분쇄) · ZX(대지강타 OTG) · DXC(락온 불도저) · VXC(공중찍기) · ZXC(진동파)!"
			cfg["morph_summary"] = [
				"0 MP 기본: X1(땅찍) → X2(대지 분쇄, 저넉백) · 누운 상대 앞 X / C3 / ZX로 OTG 땅찍기!",
				"필살기 5슬롯: ZC(핸드클랩) · ZX(대지강타 OTG) · DXC(락온 펀치) · VXC(공중찍기) · ZXC(대지분쇄 진동파)!",
				"지상 평타: C1 브루트 펀치 → C2 강경직 훅 → C3 대지 땅찍(OTG)",
				"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
			]
			var slam_dx_mv := BODY_MORPH._make_move(
				"d_x",
				"돌파 숄더 브리치!! (강넉백 → OTG!)",
				8.4, 0.190, 0.140, 0.350, 11.8, 4.0, 1.04, 1.02, col_p,
				{
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
					"opens_chase": false, "hyper_armor": true,
					"ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
					"dash_lunge_dist": 1.85, "melee_reach": 1.80, "melee_width": 0.82,
					"motion_style": "heavy_breach_charge", "emit_socket": _wep_socket(w_id, "right_hand"), "step_in_impulse": 11.4, "impact_progress": 0.32,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "magma", "hitstop_bonus": 0.028,
				}
			)
			cfg["dash_x"] = slam_dx_mv
			cfg["d_x"] = slam_dx_mv
			# Phase 5: Do NOT overwrite Heavy specials["a_x"] (ZXC) or specials["d_x"] (DXC) with legacy cmd_grab!

	cfg["specials"] = specials
	return cfg


static func get_jungwon_air_chain_move(step_name: String, weapon_id: String) -> Dictionary:
	var w_id := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	var col_c := Color(0.24, 0.90, 1.0)
	var col_s := Color(0.58, 0.96, 1.0)
	var is_sw := (w_id == BODY_MORPH.WEAPON_SWORD)
	var sock := "weapon_tip" if is_sw else "right_foot"
	match step_name:
		"air_c1":
			return BODY_MORPH._make_move("air_c", "공중 프론트 1타", 3.6, 0.056, 0.12, 0.15, 0.20, 5.4, 0.86, 2.55, col_c, {
				"opens_chase": true,
				"motion_style": "sword_slash_right" if is_sw else "agile_air_front_kick",
				"emit_socket": "weapon_tip" if is_sw else "left_foot", "step_in_impulse": 3.4,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.010,
			})
		"air_c2":
			return BODY_MORPH._make_move("air_c2", "공중 스핀 훅 2타", 4.0, 0.056, 0.12, 0.15, 0.22, 5.6, 0.88, 2.58, col_c, {
				"opens_chase": true,
				"motion_style": "sword_slash_left" if is_sw else "agile_air_spin_kick",
				"emit_socket": "weapon_tip" if is_sw else "left_foot", "step_in_impulse": 3.4,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
			})
		"air_c_ext1":
			return BODY_MORPH._make_move("air_c_ext1", "2차 추격 공중 1타!", 4.2, 0.056, 0.12, 0.15, 0.22, 5.4, 0.86, 2.75, col_s, {
				"opens_chase": true,
				"motion_style": "sword_slash_right" if is_sw else "mixamo_roundhouse_kick",
				"emit_socket": sock, "step_in_impulse": 4.8,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
			})
		"air_c_ext2", "air_x_slam":
			return BODY_MORPH._make_move(
				"air_x" if step_name == "air_x_slam" else "air_c_ext2",
				"공중 바닥 내리꽂기 스파이크!",
				6.0 if step_name == "air_x_slam" else 6.6, 0.064, 0.15, 0.22, 3.0, -9.5, 0.96, 2.80, col_s,
				{
					"is_strong_mp": true, "causes_knockdown": false, "causes_bounce": false, "hits": 1,
					"chain_finisher": true, "self_lift_vy": -6.5,
					"motion_style": "agile_air_dive_spike", "emit_socket": sock, "step_in_impulse": 4.8,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
				}
			)
	return get_jungwon_air_chain_move("air_c1", w_id)


static func get_jungwon_cx_after_dc_move(weapon_id: String) -> Dictionary:
	var w_id := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	var is_sw := (w_id == BODY_MORPH.WEAPON_SWORD)
	var sock := "weapon_tip" if is_sw else "right_foot"
	return BODY_MORPH._make_move(
		"jw_bal_blowback",
		"밀쳐내기 블로우백 피니시!",
		5.4, 0.076, 0.16, 0.24, 13.4, 4.8, 0.94, 2.45, Color(1.0, 0.42, 0.20),
		{
			"is_strong_mp": true, "causes_knockdown": true, "causes_bounce": false,
			"motion_style": "sword_slash_right" if is_sw else "mixamo_mma_kick",
			"emit_socket": sock, "step_in_impulse": 6.8,
			"hit_zone": "body", "ground_reaction": "knockback", "air_reaction": "knockback",
			"vfx_element": "flame", "hitstop_bonus": 0.024,
		}
	)


static func get_jungwon_heavy_cmd_grab_move(weapon_id: String, col: Color = Color(1.0, 0.46, 0.12)) -> Dictionary:
	var w_id := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	return BODY_MORPH._make_move(
		"jw_heavy_cmd_grab",
		"[정원·뚱이] 방어 무시 패대기 잡기!! (고바운드→X홀드!)",
		7.6, 0.275, 0.140, 0.390, 0.35, -8.0, 1.56, 2.75, col,
		{
			"slot": "a_x", "mp_cost": 22.0, "special_mode": "jw_heavy_cmd_grab",
			"ignores_guard": true, "breaks_guard": true,
			"causes_bounce": true, "bounce_vy": 10.6, "opens_chase": true,
			"combo_ext_type": "ground_bound", "hyper_armor": true,
			"motion_style": "mixamo_heavy_slam",
			"emit_socket": _wep_socket(w_id, "right_hand"),
			"step_in_impulse": 4.8, "impact_progress": 0.42,
			"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "ground_bounce",
			"vfx_element": "magma", "hitstop_bonus": 0.030,
		}
	)


static func get_jungwon_charge_move(body_id: String, weapon_id: String, after_cmd_grab_bounce: bool = false) -> Dictionary:
	var w_id := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	if body_id == BODY_MORPH.BODY_HEAVY:
		var is_sw := (w_id == BODY_MORPH.WEAPON_SWORD)
		var kbh := 29.5 if after_cmd_grab_bounce else 18.6
		var kbv := 8.4 if after_cmd_grab_bounce else 6.0
		var dmg := 13.2 if after_cmd_grab_bounce else 11.4
		var lbl := "[정원·뚱이 풀차지] 장외 홈런 스윙!!" if after_cmd_grab_bounce else "[정원·뚱이 X홀드] 풀차지 넉백 스윙!"
		return BODY_MORPH._make_move(
			"jw_heavy_charge_homerun",
			lbl,
			dmg, 0.290, 0.145, 0.410, kbh, kbv, 1.12, 1.05, Color(1.0, 0.52, 0.12),
			{
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "hits_downed": false, "melee_reach": 1.85, "melee_width": 0.85,
				"motion_style": "sword_slash_right" if is_sw else "heavy_homerun_lariat",
				"emit_socket": "weapon_tip" if is_sw else "right_hand",
				"step_in_impulse": 6.0,
				"hit_zone": "body", "ground_reaction": "knockback", "air_reaction": "knockback",
				"vfx_element": "magma", "hitstop_bonus": 0.038,
			}
		)
	return BODY_MORPH.get_charge_move(body_id, w_id)


static func get_jungwon_guide_lines(body_id: String) -> Array[String]:
	match body_id:
		BODY_MORPH.BODY_AGILE:
			return [
				"0 MP 평타: C → X(띄우기) → [V] → 공중 C → 공중 C → 공중 X(내리꽂기)",
				"MP 확장(20MP): ... → 공중 C·C → 공중 XC(어퍼) → 2차 [V] 추격 → 공중 C·C!",
				"피격 반격(28MP): 3히트+ 공중 피격 중 [VV] 백덤블링 무적 탈출!",
			]
		BODY_MORPH.BODY_HEAVY:
			return [
				"0 MP 평타: 대시 X(어깨치기 강경직) → X 홀드(제자리 풀차지 넉백)",
				"MP 확장(22MP): 대시 X → XC(가드무시 패대기 고바운딩) → X 홀드 홈런 장외!",
				"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출 (8초 쿨타임)",
			]
		_:
			return [
				"0 MP 평타: C → C → X(1차 바운드) → →→ 대시 C(건지기) → X(밀쳐내기)",
				"MP 확장(20MP): 대시 C 후 [대시 XC(고딜)] 또는 [Z+X(이지)] 2차 바운드!",
				"절제 규칙: 3차 바운딩 엄격 금지 · 피격 중 [VV] 즉시기상 탈출(28MP)",
			]
