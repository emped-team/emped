class_name MainGame
extends Node3D

enum GameMode {
	HQ_TRAINING,
	DUEL_1V1,
	FFA_4P,
	TEAM_2V2,
	CHALLENGE,
	TOWER,
	RAID,
}

@onready var arena_node: Node3D = $Arena
@onready var camera_rig: CameraRig = $CameraRig
@onready var player: PlayerFighter = $Player
@onready var enemy_ai: EnemyAIFighter = $EnemyAI
@onready var item_spawner: ItemSpawner = $ItemSpawner
@onready var projectiles_node: Node3D = $Projectiles
@onready var effects_node: Node3D = $Effects
@onready var hud: GameHUD = $UI

const MAX_CHALLENGE_WAVES := 4
const TUTORIAL_DONE_FLAG_PATH := "user://emped_tutorial_done.flag"
const GRAPHICS_SETTINGS_PATH := "user://emped_settings.cfg"
const GRAPHICS_PRESET_DEFAULT := "medium"
const PREWARM_BASE_BODY_IDS: PackedStringArray = [
	"body_male_balanced",
	"body_male_agile",
	"body_male_heavy",
	"body_female_balanced",
	"body_female_agile",
	"body_female_heavy",
]
const EXTRA_WARMUP_SHADER_PATHS: PackedStringArray = [
	"res://shaders/toon_character.gdshader",
	"res://shaders/toon_outline.gdshader",
	"res://shaders/vfx_reach_pressure.gdshader",
	"res://shaders/jungwon_vfx/vfx_air_trail.gdshader",
	"res://shaders/jungwon_vfx/vfx_dust_flipbook.gdshader",
	"res://shaders/jungwon_vfx/vfx_ground_crater.gdshader",
	"res://shaders/jungwon_vfx/vfx_kinetic_ring.gdshader",
	"res://shaders/jungwon_vfx/vfx_otg_pulse_ring.gdshader",
]
const ELITE_SIX_ORDER: Array[CharacterStyleData.AccessoryId] = [
	CharacterStyleData.AccessoryId.LOL_LEESIN,
	CharacterStyleData.AccessoryId.RUBBER_FIST,
	CharacterStyleData.AccessoryId.OP_KAIDO,
]
const RIG_DISPATCHER := preload("res://scripts/rig/rig_dispatcher.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const TUTORIAL_DIR_SCRIPT := preload("res://scripts/tutorial_director.gd")
const CHALLENGE_LAB_GATE := preload("res://scripts/challenge/challenge_lab_gate.gd")
const CHALLENGE_DATA := preload("res://scripts/challenge/challenge_campaign_data.gd")
const CHALLENGE_SANITIZER := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")
const SUSANOO_CHAKRA_SHADER := preload("res://shaders/emped_susanoo_chakra.gdshader")
const PROJECTILE_CORE_SHADER := preload("res://shaders/vfx_projectile_core.gdshader")

var net: NetManager
var bgm: BgmManager
var pve: PveManager
var progression: ProgressionManager
var tutorial: TutorialDirector = null
var current_mode: GameMode = GameMode.HQ_TRAINING
var selected_stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA
var selected_ai_difficulty: EnemyAIFighter.Difficulty = EnemyAIFighter.Difficulty.NORMAL
var selected_pve_chapter_id: String = "ch1_pirate_raid"
var selected_pve_raid_id: String = "raid_ch2_kaido_descent"
var selected_challenge_campaign_id: String = "grand_line"
var selected_challenge_stage_num: int = 1
var _challenge_campaign_active: bool = false
var match_stocks: int = 3
var items_enabled: bool = true
var dummy_mode: EnemyAIFighter.BrainMode = EnemyAIFighter.BrainMode.DUMMY_IDLE
var _tutorial_active: bool = false
var _entering_tutorial: bool = false
var challenge_wave: int = 1
var challenge_score: int = 0
var _challenge_start_ms: int = 0

var is_online_match: bool = false
var _extra_fighters: Array[FighterBase] = []
var _all_fighters: Array[FighterBase] = []
var _peer_to_fighter: Dictionary = {} # peer_id -> FighterBase (Host side)
var _match_generation: int = 0
var _match_over: bool = false
var _menu_open: bool = false
var _snap_accum: float = 0.0
var _last_snap_hp_sig: float = -1.0
var _built_stage_id: int = -1
var _local_hud_fighter: FighterBase = null
var _fighter_awakening_stage: Dictionary = {}
var _wave3_boss_awakened: bool = false

var _pve_stage_override: int = -1
var _pve_awaiting_buff: bool = false
var _pve_boss_fighter: EnemyAIFighter = null
var _pve_boss_base_atk_mult: float = 1.0
var _pve_boss_telegraph_cd: float = 2.6
var _pve_telegraph_nodes: Dictionary = {}
var _pve_enrage_visual: Dictionary = {}
var _pve_counter_flash_timer: float = 0.0
var _pve_counter_hint_cd: float = 0.0
var _pve_reward_granted: bool = false
var _pvp_reward_granted: bool = false
var _graphics_preset: String = GRAPHICS_PRESET_DEFAULT
var _body_prewarm_started: bool = false
var _pve_ko_lifesteal_pct: float = 0.0
var _pve_boss_break_mult: float = 1.0
var _last_pve_acc_id: int = -1

static func is_elite_six_accessory(acc_id: int) -> bool:
	for e_acc in ELITE_SIX_ORDER:
		if int(e_acc) == acc_id:
			return true
	return false

func _init_default_player_loadout() -> void:
	if not is_instance_valid(player):
		return
	player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	sync_player_mypage_skills()

func sync_player_mypage_skills(force_in_headless: bool = false) -> void:
	if not is_instance_valid(player):
		return
	if not force_in_headless and DisplayServer.get_name() == "headless":
		return
	if not FileAccess.file_exists(MY_PAGE_STORE.get_save_path()):
		return
	var loaded := MY_PAGE_STORE.load_mypage_loadout()
	if not loaded.is_empty():
		player.set_mypage_skill_loadout(loaded)

func _on_fighter_ultimate_triggered(fighter: FighterBase, title: String, accent_col: Color, _special_mode: String) -> void:
	if not is_instance_valid(hud) or not is_instance_valid(fighter):
		return
	var clean_title := title.strip_edges()
	if clean_title == "":
		clean_title = "필살기 발동!!"
	if hud.has_method("show_ultimate_cutin"):
		hud.call("show_ultimate_cutin", clean_title, accent_col, fighter.fighter_name)
	elif hud.has_method("show_awakening_cutin"):
		hud.show_awakening_cutin(clean_title, accent_col, fighter.fighter_name)

func _pick_elite_opponents(count: int, exclude_acc: int = -1) -> Array[CharacterStyleData.AccessoryId]:
	var pool: Array[CharacterStyleData.AccessoryId] = []
	for e_acc in ELITE_SIX_ORDER:
		if int(e_acc) != exclude_acc:
			pool.append(e_acc)
	if pool.is_empty():
		pool = ELITE_SIX_ORDER.duplicate()
	var res: Array[CharacterStyleData.AccessoryId] = []
	for i in count:
		res.append(pool[i % pool.size()])
	return res

static func stage_to_id_str(stage: ArenaBuilder.StageId) -> String:
	match stage:
		ArenaBuilder.StageId.ROOFTOP_RING:
			return "rooftop_ring"
		ArenaBuilder.StageId.CLOSED_ARENA:
			return "closed_arena"
		_:
			return "sky_arena"

static func stage_from_any(raw: Variant, fallback: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA) -> ArenaBuilder.StageId:
	if raw is int or raw is float:
		var si := int(raw)
		if si in ArenaBuilder.StageId.values():
			return si as ArenaBuilder.StageId
		return fallback
	var s := str(raw).strip_edges().to_lower()
	if s.is_valid_int():
		var si2 := int(s)
		if si2 in ArenaBuilder.StageId.values():
			return si2 as ArenaBuilder.StageId
	match s:
		"closed_arena", "closed", "barrier_arena":
			return ArenaBuilder.StageId.CLOSED_ARENA
		"rooftop_ring", "rooftop":
			return ArenaBuilder.StageId.ROOFTOP_RING
		"sky_arena", "sky", "colosseum":
			return ArenaBuilder.StageId.SKY_ARENA
	return fallback

func _ensure_arena_built() -> void:
	var sid := int(selected_stage)
	if _built_stage_id == sid and arena_node != null and arena_node.get_child_count() > 0:
		return
	ArenaBuilder.build_arena(arena_node, selected_stage)
	_built_stage_id = sid
	_apply_graphics_preset_to_environment(_graphics_preset)


func _load_graphics_preset() -> String:
	if DisplayServer.get_name() == "headless":
		return GRAPHICS_PRESET_DEFAULT
	var cfg := ConfigFile.new()
	if cfg.load(GRAPHICS_SETTINGS_PATH) == OK:
		var raw := str(cfg.get_value("graphics", "preset", GRAPHICS_PRESET_DEFAULT)).strip_edges().to_lower()
		if raw == "low" or raw == "medium" or raw == "high":
			return raw
	return GRAPHICS_PRESET_DEFAULT


func get_graphics_preset() -> String:
	return _graphics_preset


func _find_arena_world_environment() -> WorldEnvironment:
	if arena_node == null or not is_instance_valid(arena_node):
		return null
	var direct := arena_node.get_node_or_null("WorldEnvironment")
	if direct is WorldEnvironment:
		return direct as WorldEnvironment
	for ch in arena_node.get_children():
		if ch is WorldEnvironment:
			return ch as WorldEnvironment
	return null


func _apply_graphics_preset_to_environment(preset: String) -> void:
	var world_env := _find_arena_world_environment()
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	var is_gl_compat := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	match preset:
		"low":
			env.glow_enabled = false
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.sdfgi_enabled = false
		"high":
			env.ssil_enabled = false
			env.sdfgi_enabled = false
			env.ssao_enabled = not is_gl_compat
			env.glow_enabled = not is_gl_compat
			if env.glow_enabled:
				env.glow_hdr_threshold = 1.38
				env.glow_intensity = 0.22
				env.glow_bloom = 0.04
		_:
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.sdfgi_enabled = false
			env.glow_enabled = not is_gl_compat
			if env.glow_enabled:
				env.glow_hdr_threshold = 1.48
				env.glow_intensity = 0.14
				env.glow_bloom = 0.02


func apply_graphics_preset(preset: String, persist: bool = true) -> void:
	var clean := preset.strip_edges().to_lower()
	if clean != "low" and clean != "medium" and clean != "high":
		clean = GRAPHICS_PRESET_DEFAULT
	_graphics_preset = clean

	var is_headless := DisplayServer.get_name() == "headless"
	var render_method := RenderingServer.get_current_rendering_method()
	var is_gl_compat := OS.has_feature("web") or render_method == "gl_compatibility"

	var vp := get_viewport()
	if vp != null:
		match clean:
			"low":
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
				vp.scaling_3d_scale = 0.85
			"high":
				vp.msaa_3d = Viewport.MSAA_4X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if is_gl_compat else Viewport.SCREEN_SPACE_AA_FXAA
				vp.scaling_3d_scale = 1.0
			_:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if is_gl_compat else Viewport.SCREEN_SPACE_AA_FXAA
				vp.scaling_3d_scale = 1.0

	if not is_headless:
		var shadow_size := 1024 if clean == "low" else (4096 if clean == "high" else 2048)
		RenderingServer.directional_shadow_atlas_set_size(shadow_size, true)

	_apply_graphics_preset_to_environment(clean)

	if persist and not is_headless:
		var cfg := ConfigFile.new()
		cfg.load(GRAPHICS_SETTINGS_PATH)
		cfg.set_value("graphics", "preset", clean)
		cfg.save(GRAPHICS_SETTINGS_PATH)

func _ready() -> void:
	net = NetManager.new()
	net.name = "NetManager"
	add_child(net)
	net.game_packet.connect(_on_net_game_packet)
	net.room_closed.connect(_on_net_room_closed)
	net.host_migrated.connect(_on_net_host_migrated)
	net.peers_updated.connect(_on_net_peers_updated)

	pve = PveManager.new()
	pve.run_completed.connect(_on_pve_run_completed)
	pve.boss_phase_changed.connect(_on_pve_boss_phase_changed)
	pve.boss_staggered.connect(_on_pve_boss_staggered)
	pve.boss_stagger_recovered.connect(_on_pve_boss_stagger_recovered)
	pve.boss_telegraph_started.connect(_on_pve_boss_telegraph_started)
	pve.boss_telegraph_detonated.connect(_on_pve_boss_telegraph_detonated)
	pve.boss_telegraph_interrupted.connect(_on_pve_boss_telegraph_interrupted)
	pve.boss_enrage_completed.connect(_on_pve_boss_enrage_completed)
	pve.boss_defeated.connect(_on_pve_boss_defeated)

	var save_path := "user://emped_profile_headless_tmp.json" if DisplayServer.get_name() == "headless" else ProgressionManager.DEFAULT_SAVE_PATH
	progression = ProgressionManager.new(save_path, true)
	progression.load_profile(save_path)

	bgm = BgmManager.attach(self)
	if effects_node != null:
		effects_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if not effects_node.child_entered_tree.is_connected(_on_effects_child_entered_tree):
			effects_node.child_entered_tree.connect(_on_effects_child_entered_tree)
	if OS.has_feature("web") and FileAccess.file_exists("res://build_stamp.txt"):
		var bf := FileAccess.open("res://build_stamp.txt", FileAccess.READ)
		if bf != null:
			var pck_sha := bf.get_as_text().strip_edges().replace("'", "")
			bf.close()
			if pck_sha != "":
				JavaScriptBridge.eval("var b=document.getElementById('herocraft-build-badge'); if(b && b.textContent.indexOf('PCK:')===-1){b.textContent=/\\]$/.test(b.textContent)?b.textContent.replace(/\\]$/,' · PCK:" + pck_sha + "]'):(b.textContent+' · PCK:" + pck_sha + "');}")
	if DisplayServer.get_name() == "headless":
		bgm.prewarm()
		SfxHelper.prewarm()
		_ensure_arena_built()
		apply_graphics_preset(GRAPHICS_PRESET_DEFAULT, false)
		RigMeshBuilder.prewarm_core()
		VfxHelper.prewarm(effects_node)
		_prewarm_combat_projectile()
	else:
		DisplayServer.window_set_title("HeroCraft — by BioForge")
		bgm.prewarm([BgmManager.Track.LOBBY])
		_ensure_arena_built()
		apply_graphics_preset(_load_graphics_preset(), false)
		RigMeshBuilder.prewarm_core()
		call_deferred("_start_shader_warmup_pass")

	player.projectiles_parent = projectiles_node
	player.vfx_parent = effects_node
	player.camera_rig = camera_rig
	player.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	player.net_input_packet.connect(_on_local_net_input)
	player.stats_changed.connect(_on_any_fighter_stats_changed)
	player.combo_updated.connect(_on_player_combo_metrics)
	player.emote_started.connect(_on_local_player_emote_started)
	player.emote_cancelled.connect(_on_local_player_emote_cancelled)
	player.ultimate_triggered.connect(_on_fighter_ultimate_triggered)

	enemy_ai.projectiles_parent = projectiles_node
	enemy_ai.vfx_parent = effects_node
	enemy_ai.camera_rig = camera_rig
	enemy_ai.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	enemy_ai.stats_changed.connect(_on_any_fighter_stats_changed)
	enemy_ai.ultimate_triggered.connect(_on_fighter_ultimate_triggered)
	player.guard_crushed.connect(_on_guard_crushed)
	enemy_ai.guard_crushed.connect(_on_guard_crushed)

	tutorial = TUTORIAL_DIR_SCRIPT.new()
	tutorial.name = "TutorialDirector"
	add_child(tutorial)
	tutorial.state_changed.connect(_on_tutorial_state_changed)
	tutorial.tutorial_completed.connect(_on_tutorial_completed)
	tutorial.tutorial_stopped.connect(_on_tutorial_stopped)

	_local_hud_fighter = player
	var boot_prof := resolve_boot_combat_profile()
	set_combat_profile(boot_prof, false)
	_init_default_player_loadout()
	hud.bind_main(self)
	_enhance_podium_viewports()
	progression.currencies_changed.emit(progression.get_currencies())
	if NetManager.get_web_query_param("room").strip_edges() != "":
		start_mode(GameMode.HQ_TRAINING)
	elif should_auto_start_tutorial():
		start_tutorial()
	else:
		start_mode(GameMode.HQ_TRAINING)

static func parse_profile_from_url_query(_query_or_url: String) -> String:
	return JUNGWON_PROFILE.PROFILE_JUNGWON

func resolve_boot_combat_profile() -> String:
	return JUNGWON_PROFILE.PROFILE_JUNGWON

func get_combat_profile() -> String:
	return JUNGWON_PROFILE.get_active_profile()

func _sync_fighters_combat_profile() -> void:
	var prof := JUNGWON_PROFILE.get_active_profile()
	var seen: Dictionary = {}
	for f in [player, enemy_ai] + _all_fighters + _extra_fighters:
		if f is FighterBase and is_instance_valid(f):
			var fb := f as FighterBase
			var iid: int = fb.get_instance_id()
			if not seen.has(iid):
				seen[iid] = true
				fb.set_fighter_combat_profile(prof, false)

func set_combat_profile(_prof: String, show_feedback: bool = false) -> String:
	JUNGWON_PROFILE.set_active_profile(JUNGWON_PROFILE.PROFILE_JUNGWON)
	var clean_prof := JUNGWON_PROFILE.get_active_profile()
	_sync_fighters_combat_profile()
	if is_instance_valid(hud) and hud.has_method("refresh_combat_profile_ui"):
		hud.call("refresh_combat_profile_ui", show_feedback)
	return clean_prof

func toggle_combat_profile() -> String:
	return set_combat_profile(JUNGWON_PROFILE.PROFILE_JUNGWON, false)

func _is_pve_mode(mode: GameMode = current_mode) -> bool:
	return mode in [GameMode.CHALLENGE, GameMode.TOWER, GameMode.RAID]

func _on_player_combo_metrics(count: int, _tag: String) -> void:
	if _is_pve_mode() and pve != null and pve.run_active and count > 0:
		pve.record_combat_metrics(0.0, 0.0, count, 0)

func _physics_process(delta: float) -> void:
	if _pve_counter_flash_timer > 0.0:
		_pve_counter_flash_timer = maxf(0.0, _pve_counter_flash_timer - delta)
	if _pve_counter_hint_cd > 0.0:
		_pve_counter_hint_cd = maxf(0.0, _pve_counter_hint_cd - delta)
	if _is_pve_mode() and pve != null and pve.run_active and not _match_over and not _pve_awaiting_buff:
		pve.record_combat_metrics(delta, 0.0, player._hit_combo_count, 0)
		var bstate := pve.get_boss_state()
		var b_enum := int(bstate.get("state", PveManager.BossState.INACTIVE))
		if b_enum != PveManager.BossState.INACTIVE and b_enum != PveManager.BossState.DEFEATED:
			var tick_res := pve.tick_boss(delta, player.global_position)
			bstate = tick_res["boss_state"]
			b_enum = int(bstate.get("state", PveManager.BossState.INACTIVE))
			_sync_pve_telegraph_visuals(bstate.get("telegraphs", []))
			if b_enum == PveManager.BossState.PHASE_TRANSITION and not _pve_enrage_visual.is_empty() and is_instance_valid(_pve_boss_fighter):
				VfxHelper.update_boss_enrage_windup(_pve_enrage_visual, _pve_boss_fighter.global_position, float(bstate.get("enrage_telegraph_ratio", 0.0)), delta)
			elif b_enum != PveManager.BossState.PHASE_TRANSITION and not _pve_enrage_visual.is_empty():
				_clear_pve_enrage_visual()
			if is_instance_valid(_pve_boss_fighter) and not _pve_boss_fighter.is_dead_or_respawning:
				if b_enum in [PveManager.BossState.PHASE_1, PveManager.BossState.PHASE_2]:
					var has_live_tels := (not (bstate.get("telegraphs", []) as Array).is_empty()) or int(bstate.get("pending_telegraph_count", 0)) > 0
					if not has_live_tels:
						_pve_boss_telegraph_cd -= delta
					if _pve_boss_telegraph_cd <= 0.0 and not has_live_tels and not (_pve_boss_fighter.state in [FighterBase.State.STUNNED, FighterBase.State.DOWNED]):
						var st_ext := ArenaBuilder.get_stage_half_extents(ArenaBuilder.current_stage)
						var hx: float = st_ext.x
						var hz: float = st_ext.y
						var pat_res := pve.start_boss_raid_pattern(_pve_boss_fighter.global_position, player.global_position, -1, hx, hz)
						_pve_boss_fighter.begin_pve_raid_pattern(pat_res)
						_pve_boss_telegraph_cd = 2.25 if bool(bstate.get("is_phase2", false)) else 3.05
			if is_instance_valid(hud):
				hud.refresh_pve_boss_hud()
	if is_online_match and net.is_host():
		_snap_accum += delta
		var hp_sig: float = 0.0
		for f in _all_fighters:
			if is_instance_valid(f):
				hp_sig += f.hp + float(f.stocks) * 1000.0
		var hp_changed := (_last_snap_hp_sig >= 0.0 and absf(hp_sig - _last_snap_hp_sig) > 0.05)
		if hp_changed or _snap_accum >= 0.033:
			_snap_accum = 0.0
			_last_snap_hp_sig = hp_sig
			_broadcast_snapshot()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not player.input_blocked and not _pve_awaiting_buff:
		if is_online_match and net.is_host():
			start_online_match(current_mode)
		elif not is_online_match:
			start_mode(current_mode)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not hud.handle_escape():
			hud.toggle_waiting_room()

func set_menu_open(is_open: bool) -> void:
	_menu_open = is_open
	player.input_blocked = is_open
	if not is_open:
		sync_player_mypage_skills()
	_sync_bgm()

func is_menu_open() -> bool:
	return _menu_open

# 지금 PvE 런의 웨이브 아레나 고정값(-1 = 웨이브마다 원래 아레나). R(start_mode)은 이 값을 그대로 다시 쓰고,
# PvE 결과 '재도전'도 같은 값을 넘겨서 R과 같은 아레나로 다시 시작한다.
func get_pve_stage_override() -> int:
	return _pve_stage_override

# 진행 중(또는 방금 끝난) 경기가 챌린지 캠페인인지. 대기방 초안이 이 경기에서 채워졌을 때 '전투 시작'이 같은 캠페인을 다시 여는 데 쓴다.
func is_live_challenge_campaign() -> bool:
	return current_mode == GameMode.CHALLENGE and _challenge_campaign_active

func should_auto_start_tutorial(ignore_headless: bool = false, flag_path: String = TUTORIAL_DONE_FLAG_PATH) -> bool:
	if not ignore_headless and DisplayServer.get_name() == "headless":
		return false
	if NetManager.get_web_query_param("room").strip_edges() != "":
		return false
	return not FileAccess.file_exists(flag_path)

func mark_tutorial_done(flag_path: String = TUTORIAL_DONE_FLAG_PATH, write_in_headless: bool = false) -> void:
	if DisplayServer.get_name() == "headless" and not write_in_headless:
		return
	var f := FileAccess.open(flag_path, FileAccess.WRITE)
	if f != null:
		f.store_string("1\n")
		f.close()

func is_tutorial_active() -> bool:
	return _tutorial_active and tutorial != null and tutorial.active

func set_ai_difficulty(diff: EnemyAIFighter.Difficulty) -> void:
	selected_ai_difficulty = diff

func start_beginner_duel() -> void:
	selected_ai_difficulty = EnemyAIFighter.Difficulty.EASY
	selected_stage = ArenaBuilder.StageId.SKY_ARENA
	if hud != null:
		hud.close_all_modals()
	start_mode(GameMode.DUEL_1V1)

func start_tutorial() -> void:
	_entering_tutorial = true
	_tutorial_active = true
	selected_stage = ArenaBuilder.StageId.SKY_ARENA
	dummy_mode = EnemyAIFighter.BrainMode.DUMMY_IDLE
	if hud != null:
		hud.close_all_modals()
	start_mode(GameMode.HQ_TRAINING)
	_entering_tutorial = false
	if is_instance_valid(player):
		player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	if is_instance_valid(enemy_ai):
		enemy_ai.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		enemy_ai.fighter_name = "훈련 더미 · 평범이"
	player.training_infinite_mp = true
	if tutorial != null:
		tutorial.start_tutorial(player, enemy_ai)
	if hud != null:
		hud.refresh_mode_ui()

func skip_tutorial(open_lobby: bool = true) -> void:
	mark_tutorial_done()
	_end_tutorial_session()
	if is_instance_valid(enemy_ai) and current_mode == GameMode.HQ_TRAINING:
		enemy_ai.fighter_name = "연습 샌드백"
		enemy_ai.set_brain_mode(dummy_mode)
	if hud != null:
		hud.refresh_mode_ui()
		if open_lobby:
			hud.show_lobby()

func _on_tutorial_state_changed(info: Dictionary) -> void:
	if hud != null and hud.has_method("on_tutorial_state_changed"):
		hud.on_tutorial_state_changed(info)

# Every way out of the tutorial (skip, completion, another mode started) ends here: the tutorial forced
# the agile body on the player, so give back the saved My Page body before the lobby or a match reads it.
func _end_tutorial_session() -> void:
	_tutorial_active = false
	if tutorial != null and tutorial.active:
		tutorial.stop_tutorial(false)
	if hud != null and hud.has_method("restore_mypage_loadout"):
		hud.restore_mypage_loadout()

func _on_tutorial_completed(elapsed_sec: float) -> void:
	mark_tutorial_done()
	_end_tutorial_session()
	if hud != null and hud.has_method("on_tutorial_completed"):
		hud.on_tutorial_completed(elapsed_sec)

func _on_tutorial_stopped() -> void:
	_tutorial_active = false
	if hud != null:
		hud.refresh_mode_ui()

func cycle_dummy_mode() -> EnemyAIFighter.BrainMode:
	match dummy_mode:
		EnemyAIFighter.BrainMode.DUMMY_IDLE:
			dummy_mode = EnemyAIFighter.BrainMode.DUMMY_GUARD
		EnemyAIFighter.BrainMode.DUMMY_GUARD:
			dummy_mode = EnemyAIFighter.BrainMode.DUMMY_ATTACK
		_:
			dummy_mode = EnemyAIFighter.BrainMode.DUMMY_IDLE
	if current_mode == GameMode.HQ_TRAINING and not is_online_match and is_instance_valid(enemy_ai):
		enemy_ai.set_brain_mode(dummy_mode)
	return dummy_mode

func _clear_match_entities() -> void:
	_clear_pve_telegraph_visuals()
	_pve_boss_fighter = null
	for p in projectiles_node.get_children():
		p.queue_free()
	VfxHelper.recycle_children(effects_node)
	for f in _extra_fighters:
		if is_instance_valid(f):
			f.queue_free()
	_extra_fighters.clear()
	_peer_to_fighter.clear()
	_all_fighters.clear()

	# Restore base scene nodes visibility & puppet flags
	player.net_client_puppet = false
	player.net_peer_id = 0
	player.visible = true
	player.scale = Vector3.ONE
	enemy_ai.net_client_puppet = false
	enemy_ai.net_peer_id = 0
	enemy_ai.visible = true
	enemy_ai.scale = Vector3.ONE
	if enemy_ai.visual_root:
		enemy_ai.visual_root.scale = Vector3.ONE
		enemy_ai.visual_root.position = Vector3.ZERO
	enemy_ai.boss_hit_hook = Callable()
	enemy_ai.pve_managed_boss = false
	enemy_ai.pve_enrage_windup_timer = 0.0
	enemy_ai.pve_boss_is_staggered = false
	enemy_ai.pve_boss_is_phase2 = false
	enemy_ai.boss_scale_mult = 1.0
	enemy_ai.challenge_fair_kit_enabled = false
	enemy_ai.challenge_character_id = ""
	enemy_ai.challenge_is_elite = false
	enemy_ai.cancel_pve_raid_pattern()
	enemy_ai.reset_pve_modifiers(false)
	enemy_ai.set_physics_process(true)
	if camera_rig:
		camera_rig.set_boss_scale_hint(1.0)

func _mode_to_net_str(mode: GameMode) -> String:
	match mode:
		GameMode.TEAM_2V2:
			return "2v2"
		GameMode.FFA_4P:
			return "FFA"
		_:
			return "1v1"

func _has_any_awakened_fighter() -> bool:
	for f in _all_fighters:
		if is_instance_valid(f) and f.is_awakened and not f.is_dead_or_respawning:
			return true
	return false

func _play_bgm_track(track: BgmManager.Track, vol_db: float, crossfade_sec: float = 0.45, force_restart: bool = false) -> void:
	if bgm == null:
		return
	if bgm.get_current_track() != track or force_restart:
		bgm.set_volume_db(vol_db)
	bgm.play_track(track, crossfade_sec, force_restart)

func _sync_bgm(crossfade_sec: float = 0.45, force_restart: bool = false) -> void:
	if bgm == null:
		return
	if _menu_open:
		_play_bgm_track(BgmManager.Track.LOBBY, -12.0, crossfade_sec, force_restart)
	elif _match_over:
		return
	elif _has_any_awakened_fighter():
		_play_bgm_track(BgmManager.Track.AWAKENING, -9.0, 0.35, force_restart)
	elif current_mode == GameMode.HQ_TRAINING:
		_play_bgm_track(BgmManager.Track.LOBBY, -12.0, crossfade_sec, force_restart)
	else:
		_play_bgm_track(BgmManager.Track.BATTLE, -10.0, crossfade_sec, force_restart)

func _reset_awakening_tracking() -> void:
	_fighter_awakening_stage.clear()
	for f in _all_fighters:
		if is_instance_valid(f):
			var st: int = f.awakening_stage if (f.is_awakened and not f.is_dead_or_respawning) else 0
			_fighter_awakening_stage[f.get_instance_id()] = st

func _on_effects_child_entered_tree(child: Node) -> void:
	if not _is_pve_mode() or not (child is Label3D):
		return
	var lbl := child as Label3D
	var t := lbl.text.strip_edges()
	if t.begins_with("⚡ "):
		if t.ends_with("!!") or t.contains("[Q]"):
			lbl.text = "⚡ 코어 오버드라이브!!"
		else:
			lbl.text = "⚡ 코어 오의 발동!"
		return
	elif t.contains("연쇄 충돌!"):
		lbl.text = "충격파 연쇄 폭발!"
		return
	elif t.begins_with("Q2 "):
		lbl.text = "질풍 검기 장전!"
		return
	elif t.contains("재입력)"):
		lbl.text = "추격 표식 각인!"
		return
	var sanitized_lbl := FighterBase._sanitize_rig_morph_callout(lbl.text, "", lbl.text.contains("[각성]"))
	if sanitized_lbl != lbl.text:
		lbl.text = sanitized_lbl

func _enforce_pve_enemy_core_aura(f: FighterBase) -> void:
	if not _is_pve_mode() or not is_instance_valid(f) or f == player or not f.is_awakened or f.sd_rig == null:
		return
	if str(f.sd_rig.get("_awakening_form")) == "core_aura":
		return
	var awk_col: Color = f.accessory_cfg.get("color", Color(1.0, 0.36, 0.14)) as Color
	if f == _pve_boss_fighter and pve != null:
		var bst := pve.get_boss_state()
		awk_col = Color(0.62, 0.90, 1.0) if str(bst.get("boss_kit_id", "")) == "titan_quake" else Color(1.0, 0.30, 0.12)
	if f.sd_rig.has_method("set_awakening_form"):
		f.sd_rig.set_awakening_form("core_aura", awk_col, int(f.accessory_id))
	if f.sd_rig.has_method("get_awakening_rig_scale"):
		f.sd_rig.scale = Vector3.ONE * f.sd_rig.get_awakening_rig_scale()
	var vis_bm := str(f.get_meta("pve_vis_bm", BodyMorphData.BODY_BALANCED))
	if f.sd_rig.has_method("_apply_palette_to_rig_mats"):
		var bm_pal := BODY_MORPH.get_body_palette(vis_bm).duplicate()
		bm_pal["rim"] = awk_col.lightened(0.35)
		f.sd_rig.call("_apply_palette_to_rig_mats", bm_pal)

func _get_awakening_display(f: FighterBase, stage: int) -> Dictionary:
	if stage >= 2:
		var s2: Dictionary = RIG_DISPATCHER.get_stage2_awakening_info(int(f.accessory_id))
		if not s2.is_empty():
			return {
				"title": str(s2.get("title", "2단계 최종 각성!!")),
				"color": s2.get("color", Color(0.58, 0.18, 0.98)),
			}
	var aw: Dictionary = CharacterStyleData.get_awakening_info(f.accessory_id)
	return {
		"title": str(aw.get("title", "각성 발동!!")),
		"color": aw.get("color", GameHUD.COL_GOLD),
	}

func _on_any_fighter_stats_changed() -> void:
	if net != null and is_instance_valid(player):
		var st_i := int(player.style_id)
		var ac_i := int(player.accessory_id)
		if net.my_style != st_i or net.my_acc != ac_i:
			net.set_loadout(st_i, ac_i)
		if _is_pve_mode() and pve != null and pve.run_active and _last_pve_acc_id != ac_i:
			_last_pve_acc_id = ac_i
			_apply_player_pve_modifiers(false)

	var local_f: FighterBase = _local_hud_fighter if is_instance_valid(_local_hud_fighter) else player
	var aw_changed := false
	for f in _all_fighters:
		if not is_instance_valid(f):
			continue
		if _is_pve_mode() and f != local_f and f.is_awakened:
			_enforce_pve_enemy_core_aura(f)
		var fid := f.get_instance_id()
		var cur_stage: int = f.awakening_stage if (f.is_awakened and not f.is_dead_or_respawning) else 0
		var prev_stage: int = int(_fighter_awakening_stage.get(fid, 0))
		if cur_stage != prev_stage:
			_fighter_awakening_stage[fid] = cur_stage
			aw_changed = true
			if cur_stage > prev_stage and f != local_f and is_instance_valid(hud):
				if _is_pve_mode():
					if f == _pve_boss_fighter:
						continue
					var pve_col: Color = f.accessory_cfg.get("color", GameHUD.COL_GOLD) as Color
					hud.show_awakening_cutin("코어 오버드라이브 발동!!", pve_col, f.fighter_name)
					continue
				var disp := _get_awakening_display(f, cur_stage)
				hud.show_awakening_cutin(str(disp["title"]), disp["color"] as Color, f.fighter_name)

	if aw_changed:
		_sync_bgm(0.35)

func start_story_chapter(chapter_id: String = "", force_stage: int = -1) -> void:
	_challenge_campaign_active = false
	if chapter_id != "":
		selected_pve_chapter_id = chapter_id
	_pve_stage_override = force_stage
	start_mode(GameMode.CHALLENGE)

func is_challenge_lab_unlocked() -> bool:
	return CHALLENGE_LAB_GATE.is_challenge_unlocked()

func start_challenge_campaign(campaign_id: String = "grand_line", start_stage: int = 1, bypass_gate_for_test: bool = false, force_stage: int = -1) -> bool:
	if not bypass_gate_for_test and not CHALLENGE_LAB_GATE.is_challenge_unlocked():
		return false
	var camp := CHALLENGE_DATA.get_campaign(campaign_id)
	if camp.is_empty():
		return false
	selected_challenge_campaign_id = campaign_id
	selected_challenge_stage_num = clampi(start_stage, 1, maxi(1, int(camp.get("stage_count", 6))))
	_challenge_campaign_active = true
	_pve_stage_override = force_stage
	start_mode(GameMode.CHALLENGE)
	return true

func start_endless_tower(_start_floor: int = 1) -> void:
	_pve_stage_override = -1
	start_mode(GameMode.TOWER)

func start_boss_raid(raid_id: String = "") -> void:
	if raid_id != "":
		selected_pve_raid_id = raid_id
	_pve_stage_override = -1
	start_mode(GameMode.RAID)

func start_mode(mode: GameMode) -> void:
	# Before the online branch too: the host's roster reads player.accessory_id, and the tutorial must not
	# keep ticking (infinite MP) inside an online match
	if not _entering_tutorial and _tutorial_active:
		_end_tutorial_session()

	# If currently Host of a multi-player room, launch online match for everyone!
	if not _entering_tutorial and net != null and net.is_host() and net.peers.size() >= 2 and not _is_pve_mode(mode):
		start_online_match(mode)
		return

	_pve_awaiting_buff = false
	_pve_reward_granted = false
	_pvp_reward_granted = false
	player.input_blocked = _menu_open

	if _is_pve_mode(mode):
		_start_pve_mode(mode)
		return

	if pve != null:
		pve.reset_run()
	_pve_stage_override = -1
	_last_pve_acc_id = -1

	is_online_match = false
	current_mode = mode
	_match_generation += 1
	_match_over = false
	_wave3_boss_awakened = false

	_ensure_arena_built()
	_clear_match_entities()
	if is_instance_valid(enemy_ai):
		if enemy_ai.has_meta("pve_vis_bm"):
			enemy_ai.remove_meta("pve_vis_bm")
		if enemy_ai.has_meta("pve_vis_bw"):
			enemy_ai.remove_meta("pve_vis_bw")

	_all_fighters.append(player)
	_all_fighters.append(enemy_ai)

	var is_hq := (mode == GameMode.HQ_TRAINING)
	player.training_infinite_mp = is_hq
	player.team_id = 0 if mode == GameMode.TEAM_2V2 else -1
	player.reset_pve_modifiers(false)
	# Enforce Fair Play 1.0x stat neutralization on standard PVP & HQ Training (and hide gear stats when ENABLE_GEAR_ENHANCEMENT_UI == false)
	if progression != null and ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI:
		var _fair_chk := progression.get_match_stat_bonus(player.accessory_id, mode)
		player.pve_atk_mult = float(_fair_chk.get("atk_mult", 1.0))
		player.pve_incoming_dmg_mult = float(_fair_chk.get("incoming_damage_mult", 1.0))

	if mode == GameMode.HQ_TRAINING:
		enemy_ai.team_id = -1
		enemy_ai.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
		enemy_ai.fighter_name = "연습 샌드백 · 평범이"
		enemy_ai.set_difficulty(EnemyAIFighter.Difficulty.NORMAL)
		enemy_ai.set_boss_wave(0)
		enemy_ai.set_brain_mode(dummy_mode)
	elif mode == GameMode.DUEL_1V1:
		enemy_ai.team_id = -1
		var duel_picks := _pick_elite_opponents(1, int(player.accessory_id))
		var duel_acc := duel_picks[0]
		var duel_bid := BODY_MORPH.get_body_id_for_accessory(int(duel_acc))
		if duel_bid == "":
			duel_bid = BODY_MORPH.BODY_BALANCED
		var duel_meta := BODY_MORPH.get_body_meta(duel_bid)
		enemy_ai.equip_body_morph(duel_bid, true)
		enemy_ai.fighter_name = "AI %s" % str(duel_meta.get("short", "평범이"))
		enemy_ai.set_difficulty(selected_ai_difficulty)
		enemy_ai.set_boss_wave(0)
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	elif mode == GameMode.FFA_4P:
		var ffa_bodies: Array[String] = [BODY_MORPH.BODY_AGILE, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_HEAVY]
		var b0 := ffa_bodies[1] if player.body_morph_id == ffa_bodies[0] else ffa_bodies[0]
		var b1 := ffa_bodies[2] if b0 != ffa_bodies[2] else ffa_bodies[1]
		var b2 := ffa_bodies[0] if (b0 != ffa_bodies[0] and b1 != ffa_bodies[0]) else (ffa_bodies[1] if (b0 != ffa_bodies[1] and b1 != ffa_bodies[1]) else ffa_bodies[2])
		var n0 := str(BODY_MORPH.get_body_meta(b0).get("short", "평범이"))
		var n1 := str(BODY_MORPH.get_body_meta(b1).get("short", "뚱이"))
		var n2 := str(BODY_MORPH.get_body_meta(b2).get("short", "날렵이"))
		enemy_ai.team_id = -1
		enemy_ai.equip_body_morph(b0, true)
		enemy_ai.fighter_name = "AI %s" % n0
		enemy_ai.set_difficulty(selected_ai_difficulty)
		enemy_ai.set_boss_wave(0)
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

		var bot2 := _spawn_bot("AI %s" % n1, CharacterStyleData.StyleId.BRAWLER, BODY_MORPH.get_backing_accessory_id(b1), -1)
		bot2.equip_body_morph(b1, true)
		bot2.fighter_name = "AI %s" % n1
		var bot3 := _spawn_bot("AI %s" % n2, CharacterStyleData.StyleId.BRAWLER, BODY_MORPH.get_backing_accessory_id(b2), -1)
		bot3.equip_body_morph(b2, true)
		bot3.fighter_name = "AI %s" % n2
		_all_fighters.append(bot2)
		_all_fighters.append(bot3)
	elif mode == GameMode.TEAM_2V2:
		var ally_b := BODY_MORPH.BODY_BALANCED if player.body_morph_id != BODY_MORPH.BODY_BALANCED else BODY_MORPH.BODY_AGILE
		var red1_b := BODY_MORPH.BODY_HEAVY
		var red2_b := BODY_MORPH.BODY_AGILE if ally_b != BODY_MORPH.BODY_AGILE else BODY_MORPH.BODY_BALANCED
		var ally_n := str(BODY_MORPH.get_body_meta(ally_b).get("short", "평범이"))
		var red1_n := str(BODY_MORPH.get_body_meta(red1_b).get("short", "뚱이"))
		var red2_n := str(BODY_MORPH.get_body_meta(red2_b).get("short", "날렵이"))
		enemy_ai.team_id = 1
		enemy_ai.equip_body_morph(red1_b, true)
		enemy_ai.fighter_name = "[RED] %s" % red1_n
		enemy_ai.set_difficulty(selected_ai_difficulty)
		enemy_ai.set_boss_wave(0)
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

		var ally := _spawn_bot("[BLUE] %s" % ally_n, CharacterStyleData.StyleId.BRAWLER, BODY_MORPH.get_backing_accessory_id(ally_b), 0)
		ally.equip_body_morph(ally_b, true)
		ally.fighter_name = "[BLUE] %s" % ally_n
		var red2 := _spawn_bot("[RED] %s" % red2_n, CharacterStyleData.StyleId.BRAWLER, BODY_MORPH.get_backing_accessory_id(red2_b), 1)
		red2.equip_body_morph(red2_b, true)
		red2.fighter_name = "[RED] %s" % red2_n
		_all_fighters.append(ally)
		_all_fighters.append(red2)

	sync_player_mypage_skills()
	_sync_fighters_combat_profile()
	_place_and_bind_fighters(is_hq)

func start_online_match(mode: GameMode) -> void:
	if not net.is_host():
		return
	# 온라인 방의 스테이지·스톡·아이템은 대기방 초안(=게스트에게 방송된 방 설정) 하나만 따른다.
	# '전투 시작'뿐 아니라 R·'다시 하기'·로비/HQ 빠른 시작·연습장 버튼으로 열어도 같은 값이 시작 패킷에 실린다.
	if is_instance_valid(hud):
		hud.commit_room_draft_rules_for_online_start()
	current_mode = mode
	var roster: Array = []
	var peer_list: Array = net.peers.duplicate()
	var human_count := peer_list.size()

	# Build roster slots (preserve each peer's actual team, style, accessory, and migrated host id)
	for i in human_count:
		var p: Dictionary = peer_list[i]
		var pid := int(p.get("peer_id", i + 1))
		var pname := str(p.get("name", "P%d" % pid))
		var t_id := -1
		if mode == GameMode.TEAM_2V2:
			var raw_tid := int(p.get("team_id", -1))
			if raw_tid == 0 or raw_tid == 1:
				t_id = raw_tid
			else:
				t_id = 0 if i < 2 else 1
		var is_local_host := (pid == net.my_peer_id)
		var fallback_acc := int(ELITE_SIX_ORDER[i % ELITE_SIX_ORDER.size()])
		var raw_acc := int(p.get("acc", fallback_acc))
		var ac_idx := int(player.accessory_id) if is_local_host else (raw_acc if is_elite_six_accessory(raw_acc) else fallback_acc)
		var st_idx := CharacterStyleData.get_mercenary_native_style(ac_idx)
		roster.append({
			"peer_id": pid,
			"name": pname,
			"is_bot": false,
			"team_id": t_id,
			"style": st_idx,
			"acc": ac_idx,
		})

	var target_total := 4 if mode in [GameMode.FFA_4P, GameMode.TEAM_2V2] else maxi(2, human_count)
	var bot_idx := 0
	var bot_accs: Array[int] = [
		int(CharacterStyleData.AccessoryId.RUBBER_FIST),
		int(CharacterStyleData.AccessoryId.OP_KAIDO),
		int(CharacterStyleData.AccessoryId.LOL_LEESIN),
	]
	while roster.size() < target_total:
		var t_id := -1
		if mode == GameMode.TEAM_2V2:
			t_id = 1 if roster.size() >= 2 else 0
		var b_acc: int = bot_accs[bot_idx % bot_accs.size()]
		var b_bid := BODY_MORPH.get_body_id_for_accessory(b_acc)
		var b_short := str(BODY_MORPH.get_body_meta(b_bid).get("short", "평범이"))
		roster.append({
			"peer_id": 0,
			"name": ("[RED] " if t_id == 1 else ("[BLUE] " if t_id == 0 else "")) + "AI " + b_short,
			"is_bot": true,
			"team_id": t_id,
			"style": CharacterStyleData.get_mercenary_native_style(b_acc),
			"acc": b_acc,
		})
		bot_idx += 1

	net.update_room_settings("", _mode_to_net_str(mode), target_total, int(selected_stage), 1)
	var start_pkt := {
		"k": "start",
		"mode": int(mode),
		"stage": int(selected_stage),
		"stage_key": stage_to_id_str(selected_stage),
		"stocks": match_stocks,
		"items": items_enabled,
		"roster": roster,
	}
	net.send_to_all(start_pkt)
	_apply_online_start(start_pkt, true)

func _apply_online_start(pkt: Dictionary, host_authority: bool) -> void:
	if _tutorial_active:
		_end_tutorial_session()
	is_online_match = true
	current_mode = int(pkt.get("mode", int(GameMode.DUEL_1V1))) as GameMode
	if pkt.has("stage_key"):
		selected_stage = stage_from_any(pkt.get("stage_key", "sky_arena"))
	else:
		selected_stage = stage_from_any(pkt.get("stage", int(ArenaBuilder.StageId.SKY_ARENA)))
	match_stocks = int(pkt.get("stocks", 3))
	items_enabled = bool(pkt.get("items", true))
	_match_generation += 1
	_match_over = false
	_pve_awaiting_buff = false
	_pve_reward_granted = false
	_pvp_reward_granted = false
	_wave3_boss_awakened = false
	_snap_accum = 0.0
	if pve != null:
		pve.reset_run()

	_ensure_arena_built()
	_clear_match_entities()
	if is_instance_valid(enemy_ai):
		if enemy_ai.has_meta("pve_vis_bm"):
			enemy_ai.remove_meta("pve_vis_bm")
		if enemy_ai.has_meta("pve_vis_bw"):
			enemy_ai.remove_meta("pve_vis_bw")

	# Hide unused scene EnemyAI node during online roster spawning (we instantiate exact slots cleanly)
	enemy_ai.visible = false
	enemy_ai.is_dead_or_respawning = true
	enemy_ai.stocks = 0
	enemy_ai.set_physics_process(false)

	var roster: Array = pkt.get("roster", [])
	var is_hq := (current_mode == GameMode.HQ_TRAINING)
	var my_pid := net.my_peer_id
	var my_fighter: FighterBase = player
	var saved_local_wep := player.body_weapon_id if is_instance_valid(player) else BODY_MORPH.WEAPON_BARE

	for entry in roster:
		var pid := int(entry.get("peer_id", 0))
		var is_bot := bool(entry.get("is_bot", false))
		var t_id := int(entry.get("team_id", -1))
		var st_id := int(entry.get("style", 0)) as CharacterStyleData.StyleId
		var ac_id := int(entry.get("acc", 0)) as CharacterStyleData.AccessoryId
		var fname := str(entry.get("name", "Fighter"))

		var f: FighterBase
		if pid == my_pid and pid > 0:
			f = player
			f.net_peer_id = pid
			f.net_client_puppet = not host_authority
			my_fighter = f
		elif not is_bot:
			var rf := RemotePlayerFighter.new()
			rf.style_id = st_id
			rf.accessory_id = ac_id
			rf.net_peer_id = pid
			rf.net_client_puppet = not host_authority
			rf.projectiles_parent = projectiles_node
			rf.vfx_parent = effects_node
			rf.camera_rig = camera_rig
			rf.stats_changed.connect(_on_any_fighter_stats_changed)
			rf.ultimate_triggered.connect(_on_fighter_ultimate_triggered)
			if host_authority:
				rf.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
				rf.guard_crushed.connect(_on_guard_crushed)
			add_child(rf)
			_extra_fighters.append(rf)
			f = rf
		else:
			var bot := _spawn_bot(fname, st_id, ac_id, t_id)
			bot.net_client_puppet = not host_authority
			f = bot

		f.team_id = t_id
		f.training_infinite_mp = is_hq
		f.reset_pve_modifiers(false)
		var online_bid := BODY_MORPH.get_body_id_for_accessory(int(ac_id))
		if online_bid != "":
			if f == player:
				f.body_weapon_id = saved_local_wep
			f.equip_body_morph(online_bid, true)
		else:
			f.apply_style(st_id, true)
			f.equip_accessory(ac_id)
		f.fighter_name = fname
		_all_fighters.append(f)
		if pid > 0:
			_peer_to_fighter[pid] = f

	_place_and_bind_fighters(is_hq, my_fighter, host_authority)
	if not host_authority and net.is_online() and is_instance_valid(player) and player.body_morph_id != "":
		player._net_ignore_bw_timer = 1.0
		net.send_to_host({"k": "wep", "bw": BODY_MORPH.encode_weapon_net_code(player.body_weapon_id)})
	hud.close_all_modals()

func _reset_node_physics_interp(node: Node) -> void:
	if is_instance_valid(node) and node.has_method("reset_physics_interpolation"):
		node.reset_physics_interpolation()

func _prewarm_combat_projectile() -> void:
	var cp_script: Script = CombatProjectile
	if cp_script != null and cp_script.has_method("prewarm"):
		cp_script.call("prewarm")

func _place_and_bind_fighters(is_hq: bool, hud_local_fighter: FighterBase = null, run_spawner: bool = true) -> void:
	var spawns: Array[Vector3] = [
		Vector3(-4.8, 0.25, 0.0),
		Vector3(4.8, 0.25, 0.0),
		Vector3(-4.8, 0.25, -4.0),
		Vector3(4.8, 0.25, 4.0),
	]
	if current_mode == GameMode.FFA_4P:
		spawns = [
			Vector3(-6.2, 0.25, 4.2),
			Vector3(6.2, 0.25, -4.2),
			Vector3(-6.2, 0.25, -4.2),
			Vector3(6.2, 0.25, 4.2),
		]
	elif current_mode == GameMode.TEAM_2V2:
		spawns = [
			Vector3(-5.8, 0.25, 3.0),
			Vector3(-5.8, 0.25, -3.0),
			Vector3(5.8, 0.25, 3.0),
			Vector3(5.8, 0.25, -3.0),
		]

	for i in _all_fighters.size():
		var f := _all_fighters[i]
		var sp := spawns[i % spawns.size()]
		var dir := Vector3.RIGHT if sp.x < 0.0 else Vector3.LEFT
		f.reset_for_match(sp, dir)
		_reset_node_physics_interp(f)
		f.stocks = 99 if is_hq else match_stocks
		f.opponent = _all_fighters[(i + 1) % _all_fighters.size()]
		f.stats_changed.emit()

	item_spawner.reset_spawner()
	item_spawner.set_enabled(run_spawner and items_enabled and not is_hq)

	var local_f := hud_local_fighter if hud_local_fighter != null else player
	_local_hud_fighter = local_f
	_reset_awakening_tracking()
	camera_rig.set_boss_scale_hint(1.0)
	camera_rig.set_fighters(_all_fighters)
	_reset_node_physics_interp(camera_rig)
	hud.bind_fighters_list(local_f, _all_fighters)
	hud.reset_banners()
	hud.refresh_mode_ui()
	_sync_bgm(0.45, not is_hq and not _menu_open)

func _broadcast_snapshot() -> void:
	var arr: Array = []
	for f in _all_fighters:
		if is_instance_valid(f):
			arr.append(f.to_net_snapshot())
	net.send_to_all({"k": "snap", "f": arr})

func _on_local_net_input(pkt: Dictionary) -> void:
	if is_online_match and net.is_online() and not net.is_host():
		net.send_to_host(pkt)

func _on_local_player_emote_started(emote_id: String, is_victory: bool) -> void:
	if is_online_match and net != null and net.is_online():
		net.send_to_all({"t": "emote", "eid": emote_id, "vic": is_victory})

func _on_local_player_emote_cancelled() -> void:
	if is_online_match and net != null and net.is_online():
		net.send_to_all({"t": "emote", "eid": "", "vic": false})

func _find_fighter_by_peer_id(pid: int) -> FighterBase:
	if pid <= 0:
		return null
	var mapped = _peer_to_fighter.get(pid, null)
	if is_instance_valid(mapped) and mapped is FighterBase:
		return mapped as FighterBase
	for f in _all_fighters + _extra_fighters:
		if is_instance_valid(f) and f is FighterBase and (f as FighterBase).net_peer_id == pid:
			return f as FighterBase
	return null

func _trigger_victory_ceremony(winner: FighterBase, custom_emote_id: String = "") -> void:
	if not is_instance_valid(winner) or winner.is_dead_or_respawning:
		return
	var vic_eid := custom_emote_id.strip_edges()
	if vic_eid == "":
		if winner == player and progression != null:
			vic_eid = progression.get_equipped_victory_emote()
		elif winner.active_emote_id != "":
			vic_eid = winner.active_emote_id
		else:
			vic_eid = "emote_dust_shoulder"
	winner.start_emote(vic_eid, true, winner == player)
	if camera_rig != null:
		camera_rig.set_dramatic_focus(winner.global_position + Vector3(0.0, 1.0, 0.0), 0.72, 3.4)
		camera_rig.kick_fov(-7.0, 3.2)

func _on_net_game_packet(from_peer: int, data: Dictionary) -> void:
	var pkt_t := str(data.get("t", ""))
	var k := str(data.get("k", ""))
	if pkt_t == "emote" or k == "emote":
		var eid := str(data.get("eid", "")).strip_edges()
		var is_vic := bool(data.get("vic", false))
		var target_f := _find_fighter_by_peer_id(from_peer)
		if is_instance_valid(target_f) and target_f != player:
			if eid == "":
				target_f.cancel_emote(false)
			else:
				target_f.start_emote(eid, is_vic, false)
				if is_vic and camera_rig != null:
					camera_rig.set_dramatic_focus(target_f.global_position + Vector3(0.0, 1.0, 0.0), 0.72, 3.4)
					camera_rig.kick_fov(-7.0, 3.2)
		return
	if k == "start" and not net.is_host():
		_apply_online_start(data, false)
	elif k == "in" and net.is_host() and is_online_match:
		var f = _peer_to_fighter.get(from_peer, null)
		if is_instance_valid(f) and f is RemotePlayerFighter:
			(f as RemotePlayerFighter).apply_remote_input(data)
	elif k == "wep" and net.is_host() and is_online_match:
		var f = _peer_to_fighter.get(from_peer, null)
		if is_instance_valid(f) and f is FighterBase:
			var fb := f as FighterBase
			var bw_id := BODY_MORPH.decode_weapon_net_code(str(data.get("bw", "f")))
			fb.equip_body_weapon(bw_id, false)
			net._tx_force_keyframe = true
	elif k == "snap" and not net.is_host() and is_online_match:
		var arr: Array = data.get("f", [])
		for i in mini(arr.size(), _all_fighters.size()):
			var f := _all_fighters[i]
			if is_instance_valid(f) and arr[i] is Dictionary:
				f.apply_net_snapshot(arr[i])
	elif k == "banner" and not net.is_host() and is_online_match:
		var txt := str(data.get("txt", ""))
		var is_over := bool(data.get("over", false))
		if is_over:
			_match_over = true
			var win_p := int(data.get("win_peer", -1))
			var win_t := int(data.get("win_team", -9))
			var won := (win_p == net.my_peer_id) or (win_t == player.team_id and player.team_id >= 0)
			if won:
				_trigger_victory_ceremony(player)
			elif win_p > 0:
				var remote_w := _find_fighter_by_peer_id(win_p)
				if is_instance_valid(remote_w) and remote_w.active_emote_id == "":
					_trigger_victory_ceremony(remote_w)
			var rw_sub := _grant_pvp_match_reward_once(won)
			hud.show_match_result_custom(txt, won, rw_sub)
			if won:
				_play_bgm_track(BgmManager.Track.VICTORY, -8.0, 0.25, true)
			elif bgm != null:
				bgm.stop_bgm(0.8)
		else:
			camera_rig.add_shake(0.8)
			if data.has("victim"):
				var is_ro := bool(data.get("ringout", false))
				hud.show_ko_stamp("K.O.!!" if not is_ro else "RING OUT!!", GameHUD.COL_CRIMSON, "%s 격파!" % str(data.get("victim", "")))
				SfxHelper.play(effects_node, "ko_gong", -3.0)
			else:
				hud.show_event_banner(txt, 1.35, Color(1.0, 0.78, 0.22))

func _on_net_room_closed(reason: String) -> void:
	if is_online_match:
		is_online_match = false
		start_mode(GameMode.HQ_TRAINING)
		hud.show_event_banner(reason, 2.0, Color(1.0, 0.45, 0.3))

func _on_net_host_migrated(_new_host_id: int, _new_host_name: String, am_i_host: bool) -> void:
	if not is_online_match or not am_i_host:
		return
	for f in _all_fighters:
		if not is_instance_valid(f):
			continue
		f.net_client_puppet = false
		if not f.ko_or_ringout.is_connected(_on_fighter_ko_or_ringout):
			f.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
		if not f.guard_crushed.is_connected(_on_guard_crushed):
			f.guard_crushed.connect(_on_guard_crushed)
	var is_hq := (current_mode == GameMode.HQ_TRAINING)
	item_spawner.set_enabled(items_enabled and not is_hq)
	_snap_accum = 0.0
	_broadcast_snapshot()

func _on_net_peers_updated(peers: Array) -> void:
	if not is_online_match:
		return
	var active_pids: Dictionary = {}
	for p in peers:
		if p is Dictionary:
			active_pids[int(p.get("peer_id", 0))] = true
	for pid in _peer_to_fighter.keys():
		if not active_pids.has(pid):
			var rf = _peer_to_fighter[pid]
			_peer_to_fighter.erase(pid)
			if is_instance_valid(rf) and rf != player:
				rf.stocks = 0
				rf.is_dead_or_respawning = true
				rf.visible = false
				rf.set_physics_process(false)
	if net.is_host() and not _match_over and current_mode != GameMode.HQ_TRAINING:
		var res := _evaluate_match_winner()
		if res["ended"]:
			_finish_online_or_local_match(res)

func _spawn_bot(bot_name: String, st_id: CharacterStyleData.StyleId, acc_id: CharacterStyleData.AccessoryId, t_id: int) -> EnemyAIFighter:
	var bot := EnemyAIFighter.new()
	bot.style_id = st_id
	bot.accessory_id = acc_id
	bot.custom_display_name = bot_name
	bot.team_id = t_id
	bot.projectiles_parent = projectiles_node
	bot.vfx_parent = effects_node
	bot.camera_rig = camera_rig
	bot.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	bot.guard_crushed.connect(_on_guard_crushed)
	bot.stats_changed.connect(_on_any_fighter_stats_changed)
	bot.ultimate_triggered.connect(_on_fighter_ultimate_triggered)
	add_child(bot)
	bot.fighter_name = bot_name
	bot.set_difficulty(selected_ai_difficulty)
	bot.set_boss_wave(0)
	bot.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	_extra_fighters.append(bot)
	return bot

func _on_guard_crushed(_fighter: FighterBase) -> void:
	if _match_over:
		return
	hud.show_event_banner("GUARD CRUSH!", 1.1, Color(1.0, 0.32, 0.18))

func _grant_pvp_match_reward_once(won: bool) -> String:
	if _pvp_reward_granted or progression == null or _is_pve_mode() or current_mode == GameMode.HQ_TRAINING:
		return ""
	_pvp_reward_granted = true
	var rank_str := "C"
	if won:
		if player.stocks >= match_stocks:
			rank_str = "S"
		elif player.stocks >= 2:
			rank_str = "A"
		else:
			rank_str = "B"
	var rw_res := progression.grant_match_reward(current_mode, rank_str, 1, won)
	var lv_info: Dictionary = rw_res.get("level_up", {})
	var txt := "[Fair Play PVP · %s등급]  대전 완료!" % rank_str
	if bool(lv_info.get("leveled_up", false)):
		txt += "  ★ LV.%d 달성!" % int(lv_info.get("new_level", progression.level))
	return txt

func _finish_online_or_local_match(result: Dictionary) -> void:
	_match_over = true
	item_spawner.set_enabled(false)
	var gen := _match_generation
	var win_txt: String = result["text"]
	var win_peer: int = int(result["win_peer"])
	var win_team: int = int(result["win_team"])
	var win_fighter: FighterBase = result.get("winner", null) as FighterBase
	var host_won := (win_peer == player.net_peer_id and not is_online_match) or (is_online_match and win_peer == net.my_peer_id) or (win_team == player.team_id and player.team_id >= 0)
	if is_instance_valid(win_fighter):
		_trigger_victory_ceremony(win_fighter)
	elif host_won and is_instance_valid(player) and not player.is_dead_or_respawning:
		_trigger_victory_ceremony(player)
	var rw_sub := _grant_pvp_match_reward_once(host_won)
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if gen != _match_generation:
			return
		hud.show_match_result_custom(win_txt, host_won, rw_sub)
		if host_won:
			_play_bgm_track(BgmManager.Track.VICTORY, -8.0, 0.25, true)
		elif bgm != null:
			bgm.stop_bgm(0.8)
		if is_online_match and net.is_host():
			# 스테이지는 다시 보내지 않는다: 방 설정의 스테이지는 경기 시작·방장의 대기방 선택 때 이미 방송됐고,
			# 경기 중에 방장이 대기방에서 바꾼 값을 끝난 경기의 스테이지로 덮으면 게스트 대기방만 되돌아간다.
			net.update_room_settings("", "", 0, -1, 0)
			net.send_to_all({"k": "banner", "txt": win_txt, "over": true, "win_peer": win_peer, "win_team": win_team})
	)

func _on_fighter_ko_or_ringout(fighter: FighterBase, reason: String) -> void:
	if _match_over:
		return
	if is_online_match and not net.is_host():
		return

	var gen := _match_generation
	var is_ringout := (reason == "RING OUT!") or reason.to_upper().contains("RING OUT")
	var banner_color := Color(1.0, 0.35, 0.25) if is_ringout else Color(1.0, 0.85, 0.2)
	var ko_txt := "%s %s" % [fighter.fighter_name, reason]
	camera_rig.add_shake(0.95)
	camera_rig.add_fov_punch(6.0)
	camera_rig.trigger_slowmo(0.24, 0.22)
	camera_rig.trigger_impact_frame(2, banner_color, 0.28)
	hud.show_ko_stamp("K.O.!!" if not is_ringout else "RING OUT!!", GameHUD.COL_CRIMSON, "%s 격파!" % fighter.fighter_name)
	SfxHelper.play(effects_node, "ko_gong", -3.0)
	if is_online_match and net.is_host():
		net.send_to_all({"k": "banner", "txt": ko_txt, "over": false, "ringout": is_ringout, "victim": fighter.fighter_name})

	if current_mode == GameMode.HQ_TRAINING:
		fighter.stocks = 99
		_sync_bgm()
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if gen != _match_generation or not is_instance_valid(fighter):
				return
			var off_x := -2.5 if fighter == player else 2.5
			fighter.respawn_at_center(Vector3(off_x, 4.5, 0.0))
			_reset_node_physics_interp(fighter)
		)
		return

	if _is_pve_mode() and pve != null and pve.run_active:
		if fighter != player:
			challenge_score += 500 * maxi(1, pve.current_wave)
			pve.record_combat_metrics(0.0, 0.0, player._hit_combo_count, 1)
			if _pve_ko_lifesteal_pct > 0.0 and not player.is_dead_or_respawning:
				player.hp = minf(player.max_hp, player.hp + player.max_hp * _pve_ko_lifesteal_pct)
				player.stats_changed.emit()
			if fighter == _pve_boss_fighter:
				_clear_pve_telegraph_visuals()
				var bst := pve.get_boss_state()
				if int(bst.get("state", PveManager.BossState.INACTIVE)) != PveManager.BossState.DEFEATED:
					pve.apply_boss_hit(999999.0, 0.0, true)

		if player.stocks <= 0:
			_match_over = true
			item_spawner.set_enabled(false)
			_clear_pve_telegraph_visuals()
			get_tree().create_timer(1.1).timeout.connect(func() -> void:
				if gen == _match_generation and pve != null and pve.run_active:
					pve.finish_run(false)
			)
			return

		var enemies_left := 0
		for f in _all_fighters:
			if is_instance_valid(f) and f != player and f.stocks > 0:
				enemies_left += 1
		if enemies_left == 0:
			_handle_pve_wave_cleared(gen)
			return
		elif fighter == player and player.stocks > 0:
			_sync_bgm()
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if gen != _match_generation or _match_over or not is_instance_valid(player):
					return
				player.respawn_at_center(Vector3(-3.5, 6.0, 0.0))
				_reset_node_physics_interp(player)
			)
		else:
			_sync_bgm()
		return

	var result := _evaluate_match_winner()
	if result["ended"]:
		_finish_online_or_local_match(result)
	elif fighter.stocks > 0:
		_sync_bgm()
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if gen != _match_generation or _match_over or not is_instance_valid(fighter):
				return
			var off_x := randf_range(-2.4, 2.4)
			var off_z := randf_range(-1.8, 1.8)
			fighter.respawn_at_center(Vector3(off_x, 6.5, off_z))
			_reset_node_physics_interp(fighter)
		)
	else:
		_sync_bgm()

# ==============================================================================
# PVE INTEGRATED FLOW (STORY CHAPTERS, ENDLESS TOWER, BOSS RAID, BUFF & RANK)
# ==============================================================================

func _start_pve_mode(mode: GameMode) -> void:
	is_online_match = false
	current_mode = mode
	_match_generation += 1
	_match_over = false
	_pve_awaiting_buff = false
	_pve_reward_granted = false
	_wave3_boss_awakened = false
	_pve_boss_fighter = null
	_clear_pve_telegraph_visuals()

	if mode == GameMode.TOWER:
		pve.start_endless_run(1, 1)
	elif mode == GameMode.RAID:
		pve.start_boss_raid(selected_pve_raid_id, 1)
	elif _challenge_campaign_active:
		pve.start_challenge_campaign(selected_challenge_campaign_id, selected_challenge_stage_num, 1)
	else:
		pve.start_story_chapter(selected_pve_chapter_id, 1)

	challenge_wave = pve.current_wave
	challenge_score = 0
	_challenge_start_ms = Time.get_ticks_msec()

	player.training_infinite_mp = false
	player.team_id = 0
	player.reset_pve_modifiers(false)
	player.reset_for_match(Vector3(-4.5, 0.25, 0.0), Vector3.RIGHT)
	_reset_node_physics_interp(player)
	player.stocks = match_stocks
	_last_pve_acc_id = int(player.accessory_id)
	_apply_player_pve_modifiers(true)
	_spawn_current_pve_wave()

func _spawn_current_pve_wave() -> void:
	var wave_data := pve.get_current_wave_config()
	if wave_data.is_empty():
		pve.finish_run(true)
		return

	challenge_wave = pve.current_wave
	_wave3_boss_awakened = false
	_pve_boss_fighter = null
	_clear_pve_telegraph_visuals()

	var stage_str := str(wave_data.get("stage", "SKY_ARENA"))
	if _pve_stage_override >= 0:
		selected_stage = _pve_stage_override as ArenaBuilder.StageId
	else:
		selected_stage = stage_from_any(stage_str)
	_ensure_arena_built()

	for p in projectiles_node.get_children():
		p.queue_free()
	VfxHelper.recycle_children(effects_node)
	for f in _extra_fighters:
		if is_instance_valid(f):
			f.queue_free()
	_extra_fighters.clear()
	_all_fighters.clear()
	_all_fighters.append(player)
	_all_fighters.append(enemy_ai)

	# Keep player stocks/HP across waves while resetting position cleanly for wave start
	player.global_position = Vector3(-5.2, 0.25, 0.0)
	player.velocity = Vector3.ZERO
	player.knockback_vel = Vector3.ZERO
	player.facing_dir = Vector3.RIGHT
	player.state = FighterBase.State.IDLE
	player.is_dead_or_respawning = false
	player.invincible_timer = 0.8
	player._clear_combat_timers()
	_reset_node_physics_interp(player)
	_apply_player_pve_modifiers(false)

	enemy_ai.visible = true
	enemy_ai.scale = Vector3.ONE
	if enemy_ai.visual_root:
		enemy_ai.visual_root.scale = Vector3.ONE
		enemy_ai.visual_root.position = Vector3.ZERO
	enemy_ai.team_id = 1
	enemy_ai.boss_hit_hook = Callable()
	enemy_ai.pve_managed_boss = false
	enemy_ai.pve_enrage_windup_timer = 0.0
	enemy_ai.pve_boss_is_staggered = false
	enemy_ai.pve_boss_is_phase2 = false
	enemy_ai.boss_scale_mult = 1.0
	enemy_ai.challenge_fair_kit_enabled = false
	enemy_ai.challenge_character_id = ""
	enemy_ai.challenge_is_elite = false
	enemy_ai.cancel_pve_raid_pattern()
	enemy_ai.reset_pve_modifiers(false)
	enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

	var wave_boss_scale := 1.0
	var enemies: Array = wave_data.get("enemies", [])
	for idx in enemies.size():
		var e: Dictionary = enemies[idx]
		var e_name := str(e.get("name", "적 파이터"))
		var st_id: CharacterStyleData.StyleId = e.get("style_id", CharacterStyleData.StyleId.BRAWLER)
		var ac_id: CharacterStyleData.AccessoryId = e.get("accessory_id", CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
		var spawn_pos: Vector3 = e.get("spawn_pos", Vector3(5.4, 0.35, 0.0))
		var e_hp := float(e.get("hp", 50.0))
		var e_atk := float(e.get("atk_mult", 1.0))
		var e_diff_str := str(e.get("difficulty", "NORMAL")).to_upper()
		var is_boss := bool(e.get("is_boss", false))
		var is_escort := bool(e.get("is_escort", false))
		var sc_mult := float(e.get("scale_mult", 1.0))

		var ai_f: EnemyAIFighter
		if idx == 0:
			ai_f = enemy_ai
			ai_f.apply_style(st_id, true)
			ai_f.equip_accessory(ac_id)
		else:
			ai_f = _spawn_bot(e_name, st_id, ac_id, 1)
			_all_fighters.append(ai_f)
		var vis_bm: String = BodyMorphData.BODY_BALANCED
		var vis_bw: String = BodyMorphData.WEAPON_GLOVES
		if is_boss or sc_mult >= 1.4:
			vis_bm = BodyMorphData.BODY_HEAVY
			vis_bw = BodyMorphData.WEAPON_SWORD if st_id == CharacterStyleData.StyleId.WIND_SAMURAI else BodyMorphData.WEAPON_GLOVES
		elif st_id == CharacterStyleData.StyleId.SPY:
			vis_bm = BodyMorphData.BODY_AGILE
			vis_bw = BodyMorphData.WEAPON_GLOVES
		elif st_id == CharacterStyleData.StyleId.WIND_SAMURAI:
			vis_bm = BodyMorphData.BODY_BALANCED
			vis_bw = BodyMorphData.WEAPON_SWORD
		elif st_id == CharacterStyleData.StyleId.ESPER:
			vis_bm = BodyMorphData.BODY_AGILE
			vis_bw = BodyMorphData.WEAPON_BARE
		ai_f.set_meta("pve_vis_bm", vis_bm)
		ai_f.set_meta("pve_vis_bw", vis_bw)
		if ai_f.sd_rig != null and ai_f.sd_rig.has_method("apply_body_morph_visuals"):
			ai_f.sd_rig.apply_body_morph_visuals(vis_bm, ai_f.held_item_visual, vis_bw)

		ai_f.team_id = 1
		ai_f.custom_display_name = e_name
		ai_f.fighter_name = e_name
		ai_f.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
		match e_diff_str:
			"EASY":
				ai_f.set_difficulty(EnemyAIFighter.Difficulty.EASY)
			"HARD":
				ai_f.set_difficulty(EnemyAIFighter.Difficulty.HARD)
			"BOSS":
				ai_f.set_difficulty(EnemyAIFighter.Difficulty.BOSS)
			_:
				ai_f.set_difficulty(EnemyAIFighter.Difficulty.NORMAL)
		if e.has("reaction_scale"):
			ai_f.set_reaction_speed(float(e["reaction_scale"]))
		else:
			ai_f.set_reaction_speed(1.0)
		ai_f.set_boss_wave(3 if (is_boss or is_escort) else (2 if e_diff_str == "HARD" else 1))
		ai_f.reset_for_match(spawn_pos, Vector3.LEFT)
		if ai_f.sd_rig != null and ai_f.sd_rig.has_method("apply_body_morph_visuals"):
			if str(ai_f.sd_rig.get("_body_morph_id")) != vis_bm or str(ai_f.sd_rig.get("_body_weapon_id")) != vis_bw:
				ai_f.sd_rig.apply_body_morph_visuals(vis_bm, ai_f.held_item_visual, vis_bw)
				ai_f._reset_rig_neutral_pose()
		ai_f._ai_stage2_awakened_this_stock = true
		_reset_node_physics_interp(ai_f)
		ai_f.scale = Vector3.ONE
		ai_f.challenge_fair_kit_enabled = bool(e.get("challenge_fair_kit", false)) or bool(wave_data.get("challenge_fair_rules", false)) or pve.is_challenge_campaign_mode()
		ai_f.challenge_character_id = str(e.get("challenge_character_id", ""))
		ai_f.challenge_is_elite = bool(e.get("is_elite", false))
		ai_f.pve_atk_mult = e_atk
		ai_f.max_hp = e_hp
		ai_f.hp = e_hp
		ai_f.mp = 100.0 if is_boss else 50.0
		ai_f.stocks = int(e.get("stocks", 1))
		ai_f.boss_hit_hook = Callable()

		if is_boss:
			_pve_boss_fighter = ai_f
			_pve_boss_base_atk_mult = e_atk
			_pve_boss_telegraph_cd = 1.8
			ai_f.pve_managed_boss = true
			ai_f.pve_enrage_windup_timer = 0.0
			ai_f.pve_boss_is_staggered = false
			ai_f.boss_hit_hook = Callable(self, "_on_pve_boss_hit")
			var bstate := pve.get_boss_state()
			if int(bstate.get("state", PveManager.BossState.INACTIVE)) != PveManager.BossState.INACTIVE:
				ai_f.max_hp = float(bstate.get("max_hp", e_hp))
				ai_f.hp = float(bstate.get("hp", e_hp))
				wave_boss_scale = float(bstate.get("effective_boss_scale", sc_mult))
			else:
				wave_boss_scale = maxf(2.0, sc_mult)
			var acc_col: Color = Color(0.76, 0.94, 1.0) if str(bstate.get("boss_kit_id", "")) == "titan_quake" else ai_f.accessory_cfg.get("color", Color(1.0, 0.28, 0.14))
			ai_f.set_boss_giant_scale(wave_boss_scale, false, acc_col)
		elif sc_mult > 1.05:
			if ai_f.visual_root:
				ai_f.visual_root.scale = Vector3.ONE * sc_mult

	if enemies.is_empty():
		enemy_ai.visible = false
		enemy_ai.is_dead_or_respawning = true
		enemy_ai.stocks = 0
		enemy_ai.set_physics_process(false)

	for f in _all_fighters:
		f.opponent = (_pve_boss_fighter if is_instance_valid(_pve_boss_fighter) else enemy_ai) if f == player else player
		f.stats_changed.emit()

	item_spawner.reset_spawner()
	item_spawner.set_enabled(items_enabled)
	_local_hud_fighter = player
	_reset_awakening_tracking()
	camera_rig.set_boss_scale_hint(wave_boss_scale)
	camera_rig.set_fighters(_all_fighters)
	_reset_node_physics_interp(camera_rig)
	hud.bind_fighters_list(player, _all_fighters)
	hud.reset_banners()
	hud.refresh_mode_ui()
	hud.refresh_pve_boss_hud()
	_sync_bgm(0.45, pve.current_wave == 1 and not _menu_open)

	var wave_title := str(wave_data.get("title", "WAVE %d" % pve.current_wave))
	var mut: Dictionary = wave_data.get("mutator", {})
	if not mut.is_empty() and str(mut.get("id", "none")) != "none":
		wave_title += "  [%s]" % str(mut.get("name", ""))
	elif current_mode == GameMode.CHALLENGE:
		if pve.is_challenge_campaign_mode():
			var camp := PveManager.get_challenge_campaign(pve.active_run_id)
			var camp_t := str(camp.get("title", "챌린지"))
			var tot_st := pve.get_active_total_waves()
			wave_title = "[%s] STAGE %d / %d — %s" % [camp_t, pve.current_wave, tot_st, wave_title]
		else:
			var ch := PveManager.get_chapter(pve.active_run_id)
			var tot := (ch.get("waves", []) as Array).size()
			wave_title = "WAVE %d / %d — %s" % [pve.current_wave, tot, wave_title]
	hud.show_event_banner(wave_title, 2.0, Color(1.0, 0.80, 0.22))

func _apply_player_pve_modifiers(is_run_start: bool) -> void:
	if progression == null or pve == null or not is_instance_valid(player):
		return
	var use_gear_enh := ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI or DisplayServer.get_name() == "headless"
	var bonus: Dictionary = progression.get_match_stat_bonus(player.accessory_id, current_mode) if use_gear_enh else {
		"atk_mult": 1.0,
		"incoming_damage_mult": 1.0,
		"hp_mult": 1.0,
		"mp_mult": 1.0,
		"passives": [],
	}
	var mods := pve.get_aggregated_modifiers()
	var passives: Array = bonus.get("passives", [])

	var counter_mp_mult := 1.0
	var awk_pass_mult := 1.0
	_pve_boss_break_mult = 1.0
	_pve_ko_lifesteal_pct = 0.0
	player.pve_has_transcendent_crown = false

	if "aether_resonance" in passives:
		counter_mp_mult = 0.80
	if "overdrive_surge" in passives:
		awk_pass_mult = 1.20
		_pve_boss_break_mult = 1.12
	if "transcendent_crown" in passives:
		player.pve_has_transcendent_crown = true
		_pve_ko_lifesteal_pct = 0.08

	var mut_grav := 1.0
	var mut_mp_regen := 1.0
	var mut_kb := 1.0
	var mut_awk := 1.0
	if current_mode == GameMode.TOWER:
		var fd := pve.build_endless_floor(pve.current_floor)
		var eff: Dictionary = (fd.get("mutator", {}) as Dictionary).get("effects", {})
		mut_grav = float(eff.get("gravity_mult", 1.0))
		mut_mp_regen = float(eff.get("global_mp_regen_mult", 1.0))
		mut_kb = float(eff.get("global_kb_mult", 1.0))
		mut_awk = float(eff.get("global_awk_mult", 1.0))

	player.pve_atk_mult = float(bonus.get("atk_mult", 1.0))
	player.pve_incoming_dmg_mult = float(bonus.get("incoming_damage_mult", 1.0)) * float(mods.get("def_mult", 1.0))
	player.pve_hp_mult = float(bonus.get("hp_mult", 1.0))
	player.pve_hp_flat_bonus = float(mods.get("max_hp_bonus", 0.0))
	player.pve_mp_mult = float(bonus.get("mp_mult", 1.0))
	player.pve_mp_flat_bonus = float(mods.get("max_mp_bonus", 0.0))
	player.pve_guard_hp_bonus = float(mods.get("guard_hp_bonus", 0.0))
	player.pve_mp_regen_mult = float(mods.get("mp_regen_mult", 1.0)) * mut_mp_regen
	player.pve_mp_on_hit_mult = float(mods.get("mp_on_hit_mult", 1.0))
	player.pve_mp_cost_mult = float(mods.get("mp_cost_mult", 1.0))
	player.pve_cdr = float(mods.get("cooldown_reduction", 0.0))
	player.pve_awk_dur_bonus = float(mods.get("awakening_duration_bonus", 0.0))
	player.pve_awk_gain_mult = float(mods.get("awakening_gain_mult", 1.0)) * awk_pass_mult * mut_awk
	player.pve_move_speed_mult = float(mods.get("move_speed_mult", 1.0))
	player.pve_jump_mult = float(mods.get("jump_mult", 1.0))
	player.pve_gravity_mult = mut_grav
	player.pve_kb_mult = float(mods.get("knockback_mult", 1.0)) * mut_kb
	player.pve_counter_mp_mult = counter_mp_mult
	player.pve_damage_hook = Callable(self, "_on_pve_player_damage_calc")
	player.damage_taken_hook = Callable(self, "_on_pve_player_damage_taken")
	player.recompute_resource_caps(false, false)

	if is_run_start:
		player.hp = player.max_hp
		var start_mp_ratio := 0.65 if ("aether_resonance" in passives) else 0.50
		player.mp = maxf(player.mp, player.max_mp * start_mp_ratio)

	var ws := float(mods.get("wave_shield", 0.0))
	player.pve_shield_hp = ws
	player.pve_max_shield_hp = ws
	player.stats_changed.emit()

func _on_pve_player_damage_calc(base_dmg: float, target: FighterBase, is_air: bool, is_special: bool, is_counter: bool) -> Dictionary:
	if pve == null or not pve.run_active:
		return {"damage": base_dmg, "lifesteal_heal": 0.0, "is_crit": false}
	var tgt_ratio := clampf(target.hp / maxf(target.max_hp, 1.0), 0.0, 1.0) if is_instance_valid(target) else 1.0
	return pve.compute_player_hit_damage(base_dmg, tgt_ratio, is_air, is_special, is_counter, player._hit_combo_count)

func _on_pve_player_damage_taken(dmg: float) -> void:
	if pve != null and pve.run_active:
		pve.record_combat_metrics(0.0, dmg, player._hit_combo_count, 0)

func _on_pve_boss_hit(hp_dmg: float, is_heavy: bool, is_guarding: bool) -> Dictionary:
	if pve == null or not pve.run_active:
		return {"applied_damage": hp_dmg}
	var stag := (hp_dmg * 0.18) if is_guarding else (hp_dmg * (1.20 if is_heavy else 0.72) * _pve_boss_break_mult)
	var res := pve.apply_boss_hit(hp_dmg, stag, is_heavy)
	if bool(res.get("telegraph_counter_hit", false)) and not bool(res.get("telegraph_interrupted", false)) and not bool(res.get("phase_changed", false)) and not bool(res.get("defeated", false)):
		_pve_counter_flash_timer = 0.24
		if _pve_counter_hint_cd <= 0.0 and is_instance_valid(_pve_boss_fighter):
			_pve_counter_hint_cd = 0.35
			var b_pos := _pve_boss_fighter.global_position
			VfxHelper.spawn_hit_sparks(effects_node, b_pos + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.88, 0.22), 10, 2.8, 0.22)
			VfxHelper.spawn_floating_text(effects_node, b_pos + Vector3(0.0, 2.45, 0.0), "COUNTER ×1.35!", Color(1.0, 0.88, 0.22), 0.85)
			SfxHelper.play(effects_node, "hit_counter", -5.0, 1.12)
			if camera_rig and is_instance_valid(player):
				camera_rig.punch_impact(b_pos - player.global_position, 0.65)
	if is_instance_valid(hud):
		hud.refresh_pve_boss_hud()
	return res

func _handle_pve_wave_cleared(gen: int) -> void:
	item_spawner.set_enabled(false)
	_clear_pve_telegraph_visuals()

	var has_next := false
	if current_mode == GameMode.TOWER:
		has_next = true
	elif current_mode == GameMode.CHALLENGE:
		var tot_waves := pve.get_active_total_waves()
		has_next = pve.current_wave < tot_waves

	if not has_next:
		_match_over = true
		challenge_score += player.stocks * 400
		var boss_won := pve != null and pve.is_boss_defeated()
		var burst_pos := _pve_boss_fighter.global_position if is_instance_valid(_pve_boss_fighter) else (player.global_position if is_instance_valid(player) else Vector3.ZERO)
		VfxHelper.spawn_burst(effects_node, burst_pos + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.86, 0.22), 0.6, 5.8, 0.42)
		VfxHelper.spawn_shockwave_ring(effects_node, burst_pos + Vector3(0.0, 0.18, 0.0), Color(1.0, 0.86, 0.22), 0.5, 7.2, 0.40)
		VfxHelper.spawn_haki_lightning(effects_node, burst_pos + Vector3(0.0, 1.1, 0.0), 4.8, 8, 0.48)
		SfxHelper.play(effects_node, "pve_victory", -2.0)
		if camera_rig:
			camera_rig.trigger_slowmo(0.20, 0.30)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.88, 0.22), 0.34)
		_trigger_victory_ceremony(player)
		if is_instance_valid(hud):
			hud.show_ko_stamp("BOSS CLEAR!!" if boss_won else "VICTORY!!", GameHUD.COL_GOLD, "전투 승리!!  //  결과 정산 중...", 1.2)
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if gen == _match_generation and pve != null and pve.run_active:
				pve.finish_run(true)
		)
		return

	_pve_awaiting_buff = true
	player.input_blocked = true
	player.velocity = Vector3.ZERO
	player.knockback_vel = Vector3.ZERO

	var mods := pve.get_aggregated_modifiers()
	var heal_pct := 0.20 + float(mods.get("wave_heal_pct", 0.0))
	player.hp = minf(player.max_hp, player.hp + player.max_hp * heal_pct)
	player.mp = minf(player.max_mp, player.mp + player.max_mp * 0.45)
	player.stats_changed.emit()

	var choices := pve.roll_buff_choices(3)
	var clr_label := "%d층 돌파!" % pve.current_floor if current_mode == GameMode.TOWER else ("STAGE %d CLEAR!" % pve.current_wave if pve.is_challenge_campaign_mode() else "WAVE %d CLEAR!" % pve.current_wave)
	hud.show_event_banner("%s  로그라이트 버프 선택!" % clr_label, 0.9, Color(0.35, 0.96, 0.55))

	get_tree().create_timer(0.85).timeout.connect(func() -> void:
		if gen != _match_generation or _match_over or not _pve_awaiting_buff:
			return
		if choices.is_empty():
			select_pve_buff("")
		else:
			hud.show_pve_buff_modal(choices, current_mode == GameMode.TOWER, pve.current_floor, pve.current_wave)
	)

func select_pve_buff(buff_id: String) -> void:
	if not _pve_awaiting_buff or pve == null or not pve.run_active:
		return
	if buff_id != "":
		pve.apply_buff(buff_id)
	_pve_awaiting_buff = false
	player.input_blocked = _menu_open
	if current_mode == GameMode.TOWER:
		pve.advance_endless_floor()
	elif pve.is_challenge_campaign_mode():
		pve.advance_challenge_stage()
	else:
		pve.advance_story_wave()
	_spawn_current_pve_wave()

func finish_endless_tower_early() -> void:
	if not _pve_awaiting_buff or pve == null or not pve.run_active:
		return
	_pve_awaiting_buff = false
	_match_over = true
	player.input_blocked = _menu_open
	pve.finish_run(true)

func _on_pve_run_completed(summary: Dictionary) -> void:
	if _pve_reward_granted or progression == null:
		return
	_pve_reward_granted = true
	_pve_awaiting_buff = false
	_clear_pve_telegraph_visuals()
	var reward_res := progression.grant_pve_run_reward(summary)
	var cleared := bool(summary.get("cleared", false))
	if cleared:
		_play_bgm_track(BgmManager.Track.VICTORY, -8.0, 0.25, true)
	elif bgm != null:
		bgm.stop_bgm(0.8)
	if is_instance_valid(hud):
		hud.show_pve_result_modal(summary, reward_res)

func _on_pve_boss_phase_changed(_new_phase: int, _awakening_form: String, _awakening_title: String) -> void:
	_clear_pve_attack_telegraph_visuals()
	_clear_pve_enrage_visual()
	var bstate := pve.get_boss_state() if pve != null else {}
	var dur := float(bstate.get("transition_duration", PveManager.PHASE_TRANSITION_DURATION))
	var rad := float(bstate.get("enrage_radius", 7.0))
	if is_instance_valid(_pve_boss_fighter) and not _pve_boss_fighter.is_dead_or_respawning:
		_pve_boss_fighter.cancel_pve_raid_pattern()
		_pve_boss_fighter.pve_boss_is_staggered = false
		_pve_boss_fighter.invincible_timer = maxf(_pve_boss_fighter.invincible_timer, dur)
		_pve_boss_fighter.pve_enrage_windup_timer = dur
		_pve_boss_fighter.state = FighterBase.State.IDLE
		_pve_boss_fighter._active_move = {}
		_pve_boss_fighter._special_mode = ""
		_pve_boss_fighter.guard_shield.visible = false
		var bpos := _pve_boss_fighter.global_position
		_pve_enrage_visual = VfxHelper.spawn_boss_enrage_windup(effects_node, bpos, rad, Color(0.98, 0.18, 0.16))
		VfxHelper.spawn_floating_text(effects_node, bpos + Vector3(0.0, 3.8, 0.0), "⚠ 거대 보스 광폭화 예고!", Color(1.0, 0.36, 0.18), 1.45)
		SfxHelper.play(effects_node, "boss_enrage_warn", -2.0)
		if camera_rig:
			camera_rig.trigger_boss_dramatic_beat(bpos, 0.28, 0.14, -4.6, 0.42, 0.55, 0.58)
	if is_instance_valid(hud):
		hud.refresh_pve_boss_hud()

func _on_pve_boss_enrage_completed(_awakening_form: String, awakening_title: String) -> void:
	_clear_pve_enrage_visual()
	if is_instance_valid(_pve_boss_fighter) and not _pve_boss_fighter.is_dead_or_respawning:
		_pve_boss_fighter.pve_enrage_windup_timer = 0.0
		_pve_boss_fighter.pve_boss_is_staggered = false
		_pve_boss_fighter._ai_stage1_awakened_this_stock = true
		_pve_boss_fighter._ai_stage2_awakened_this_stock = true
		_pve_boss_fighter.awakening_gauge = 100.0
		if not _pve_boss_fighter.is_awakened:
			if not (_pve_boss_fighter.state in [FighterBase.State.IDLE, FighterBase.State.MOVE, FighterBase.State.AIMING, FighterBase.State.DASH, FighterBase.State.BRAKE, FighterBase.State.GUARD]):
				_pve_boss_fighter.state = FighterBase.State.IDLE
				_pve_boss_fighter._active_move = {}
				_pve_boss_fighter._special_mode = ""
			_pve_boss_fighter.try_activate_awakening()
		_enforce_pve_enemy_core_aura(_pve_boss_fighter)
		var bstate := pve.get_boss_state() if pve != null else {}
		_pve_boss_fighter.pve_atk_mult = _pve_boss_base_atk_mult * float(bstate.get("atk_mult", 1.16))
		var col := Color(0.62, 0.90, 1.0) if str(bstate.get("boss_kit_id", "")) == "titan_quake" else Color(1.0, 0.30, 0.12)
		var eff_sc := float(bstate.get("effective_boss_scale", 2.65))
		_pve_boss_fighter.set_boss_giant_scale(eff_sc, true, col)
		_pve_boss_telegraph_cd = 1.25

		var bpos := _pve_boss_fighter.global_position
		var rad := float(bstate.get("enrage_radius", 7.0))
		var dmg := float(bstate.get("enrage_damage", 15.0))
		var kb := float(bstate.get("enrage_kb", 14.5))

		VfxHelper.spawn_flame_pillar(effects_node, bpos, 7.8, 2.5, col, 0.68)
		VfxHelper.spawn_shockwave_ring(effects_node, bpos + Vector3(0.0, 0.22, 0.0), col, 0.8, rad * 1.25, 0.45)
		VfxHelper.spawn_haki_lightning(effects_node, bpos + Vector3(0.0, 1.4, 0.0), rad * 0.95, 10, 0.56)
		VfxHelper.spawn_burst(effects_node, bpos + Vector3(0.0, 1.3, 0.0), col, 0.7, rad * 0.78, 0.36)
		VfxHelper.spawn_anime_impact_frame(effects_node, col, 0.060)
		SfxHelper.play(effects_node, "boss_enrage_burst", -1.5)
		if camera_rig:
			camera_rig.set_boss_scale_hint(eff_sc)
			var punch_d := (player.global_position - bpos) if is_instance_valid(player) else Vector3.LEFT
			camera_rig.punch_impact(punch_d, 1.65)
			camera_rig.kick_fov(5.5, 0.24)
			camera_rig.trigger_impact_frame(2, col, 0.30)
			camera_rig.add_shake(0.95)

		# Shockwave Knockback / Evasion Check
		for f in _all_fighters:
			if not is_instance_valid(f) or f.is_dead_or_respawning or f.team_id == 1:
				continue
			if absf(f.global_position.y - bpos.y) > 2.6:
				if f == player:
					VfxHelper.spawn_floating_text(effects_node, f.global_position + Vector3(0.0, 2.2, 0.0), "EVADE!!", Color(0.35, 0.96, 1.0), 1.05)
				continue
			var rel := f.global_position - bpos
			rel.y = 0.0
			var dist := rel.length()
			if dist <= rad:
				var kb_d := rel.normalized() if dist > 0.05 else Vector3.LEFT
				var norm_enr_dmg := dmg / maxf(_pve_boss_fighter.get_str_mult(), 0.75)
				f.receive_hit(_pve_boss_fighter, norm_enr_dmg, kb_d, kb, 5.2, 0.65, col, false, false, false, false, 8.0, true)
			elif f == player and dist <= rad + 3.4:
				VfxHelper.spawn_floating_text(effects_node, f.global_position + Vector3(0.0, 2.2, 0.0), "EVADE!!", Color(0.35, 0.96, 1.0), 1.05)

		if is_instance_valid(hud):
			var clean_enrage_title := awakening_title.strip_edges() if awakening_title.strip_edges() != "" else "2페이즈 광폭화 · 코어 폭주!!"
			hud.show_awakening_cutin(clean_enrage_title, Color(1.0, 0.36, 0.14), _pve_boss_fighter.fighter_name)
			hud.refresh_pve_boss_hud()

func _on_pve_boss_telegraph_interrupted(_interrupted_telegraphs: Array) -> void:
	_clear_pve_attack_telegraph_visuals()
	_pve_counter_flash_timer = 0.0
	if is_instance_valid(_pve_boss_fighter) and not _pve_boss_fighter.is_dead_or_respawning:
		_pve_boss_fighter.cancel_pve_raid_pattern()
		var bpos := _pve_boss_fighter.global_position
		VfxHelper.spawn_counter_break_burst(effects_node, bpos)
		SfxHelper.play(effects_node, "counter_break", -1.5)
		if camera_rig:
			var hit_d := (bpos - player.global_position) if is_instance_valid(player) else Vector3.RIGHT
			camera_rig.punch_impact(hit_d, 1.50)
			camera_rig.kick_fov(-4.2, 0.22)
			camera_rig.trigger_slowmo(0.22, 0.16)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.88, 0.22), 0.26)
	if is_instance_valid(hud):
		hud.show_event_banner("COUNTER BREAK!! 패턴 저지 · 1.65배 폭딜!", 1.85, Color(1.0, 0.88, 0.20))

func _on_pve_boss_staggered(duration_sec: float, _stagger_damage_mult: float) -> void:
	_clear_pve_attack_telegraph_visuals()
	if is_instance_valid(_pve_boss_fighter) and not _pve_boss_fighter.is_dead_or_respawning:
		_pve_boss_fighter.cancel_pve_raid_pattern()
		_pve_boss_fighter.pve_boss_is_staggered = true
		_pve_boss_fighter.state = FighterBase.State.STUNNED
		_pve_boss_fighter._hitstun_timer = duration_sec
		_pve_boss_fighter._active_move = {}
		_pve_boss_fighter._special_mode = ""
		_pve_boss_fighter.guard_shield.visible = false
		VfxHelper.spawn_shockwave_ring(effects_node, _pve_boss_fighter.global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.82, 0.16), 0.6, 6.2, 0.34)
		VfxHelper.spawn_floating_text(effects_node, _pve_boss_fighter.global_position + Vector3(0.0, 3.6, 0.0), "GROGGY BREAK!! 1.65x", Color(1.0, 0.84, 0.16), 1.45)
		SfxHelper.play(effects_node, "guard_break", -2.5)
	if is_instance_valid(hud):
		hud.show_event_banner("BOSS GROGGY BREAK!! 1.65배 폭딜 찬스!", 1.8, Color(1.0, 0.82, 0.16))
		hud.refresh_pve_boss_hud()

func _on_pve_boss_stagger_recovered(_new_max_stagger: float) -> void:
	if is_instance_valid(_pve_boss_fighter):
		_pve_boss_fighter.pve_boss_is_staggered = false
	if is_instance_valid(hud):
		hud.refresh_pve_boss_hud()

func _on_pve_boss_defeated(_boss_id: String) -> void:
	_clear_pve_telegraph_visuals()
	if is_instance_valid(hud):
		hud.refresh_pve_boss_hud()

func _on_pve_boss_telegraph_started(tel: Dictionary) -> void:
	if effects_node == null:
		return
	var uid := int(tel.get("uid", 0))
	if uid <= 0 or _pve_telegraph_nodes.has(uid):
		return
	var entry := VfxHelper.create_pve_telegraph_visual(effects_node, tel)
	if not entry.is_empty():
		_pve_telegraph_nodes[uid] = entry

func _sync_pve_telegraph_visuals(active_tels: Array) -> void:
	var live_uids := {}
	var flash_override := 1.0 if _pve_counter_flash_timer > 0.0 else -1.0
	for t in active_tels:
		if not (t is Dictionary):
			continue
		var uid := int(t.get("uid", 0))
		live_uids[uid] = true
		if not _pve_telegraph_nodes.has(uid):
			_on_pve_boss_telegraph_started(t)
		var entry: Dictionary = _pve_telegraph_nodes.get(uid, {})
		var prog := clampf(float(t.get("progress", 0.0)), 0.02, 1.0)
		VfxHelper.update_pve_telegraph_visual(entry, prog, flash_override)
	for uid in _pve_telegraph_nodes.keys():
		if not live_uids.has(uid):
			VfxHelper.recycle_pve_telegraph_visual(_pve_telegraph_nodes[uid])
			_pve_telegraph_nodes.erase(uid)

func _clear_pve_attack_telegraph_visuals() -> void:
	for uid in _pve_telegraph_nodes.keys():
		VfxHelper.recycle_pve_telegraph_visual(_pve_telegraph_nodes[uid])
	_pve_telegraph_nodes.clear()

func _clear_pve_enrage_visual() -> void:
	if not _pve_enrage_visual.is_empty():
		var ref := _pve_enrage_visual
		_pve_enrage_visual = {}
		VfxHelper.recycle_boss_enrage_windup(ref)

func _clear_pve_telegraph_visuals() -> void:
	_clear_pve_attack_telegraph_visuals()
	_clear_pve_enrage_visual()

func _on_pve_boss_telegraph_detonated(tel: Dictionary) -> void:
	var uid := int(tel.get("uid", 0))
	if _pve_telegraph_nodes.has(uid):
		VfxHelper.recycle_pve_telegraph_visual(_pve_telegraph_nodes[uid])
		_pve_telegraph_nodes.erase(uid)

	var origin: Vector3 = tel.get("origin", Vector3.ZERO)
	var col: Color = tel.get("color", Color(1.0, 0.25, 0.12))
	var shape := str(tel.get("shape", "circle"))
	var rad := float(tel.get("radius", 3.5))
	var len_m := float(tel.get("length", 10.0))
	var wid_m := float(tel.get("width", 2.2))
	var dir: Vector3 = (tel.get("dir", Vector3.LEFT) as Vector3).normalized()
	if dir.length_squared() < 0.001:
		dir = Vector3.LEFT

	var fx_pos := origin + (dir * (len_m * 0.5) if shape == "line" else Vector3.ZERO)
	var pat_tag := str(tel.get("pattern", ""))
	if shape == "line":
		VfxHelper.spawn_energy_beam(effects_node, origin + Vector3(0.0, 0.95, 0.0), dir, len_m, wid_m * 0.36, col.lightened(0.35), col, 0.36)
	elif shape == "cone":
		VfxHelper.spawn_slash_arc(effects_node, origin + Vector3(0.0, 1.35, 0.0) + dir * (rad * 0.25), dir, col, Vector3(rad * 0.65, 0.45, 1.0), 0.34, 14.0)
		VfxHelper.spawn_slash_arc(effects_node, origin + Vector3(0.0, 1.85, 0.0) + dir * (rad * 0.30), dir, col.lightened(0.30), Vector3(rad * 0.58, 0.40, 1.0), 0.32, -16.0)
		VfxHelper.spawn_shockwave_ring(effects_node, origin + dir * (rad * 0.45) + Vector3(0.0, 0.20, 0.0), col, 0.8, rad * 0.72, 0.32)
	elif shape == "ring":
		VfxHelper.spawn_shockwave_ring(effects_node, origin + Vector3(0.0, 0.22, 0.0), col, maxf(rad * 0.32, 1.5), rad * 1.05, 0.42)
		VfxHelper.spawn_flame_pillar(effects_node, origin, 6.2, 2.2, col, 0.45)
	else:
		var is_leap := (pat_tag == "LEAP_SLAM")
		VfxHelper.spawn_burst(effects_node, fx_pos + Vector3(0.0, 0.65, 0.0), col, 0.65, maxf(rad, 3.8) * 1.18, 0.36)
		VfxHelper.spawn_shockwave_ring(effects_node, origin + Vector3(0.0, 0.16, 0.0), col, 0.6, maxf(rad, 4.8) * (1.18 if is_leap else 1.02), 0.36)
		if is_leap:
			VfxHelper.spawn_dust(effects_node, origin + Vector3(0.0, 0.25, 0.0), 8)
	if bool(tel.get("quake_fx", false)):
		VfxHelper.spawn_shockwave_ring(effects_node, origin + Vector3(0.0, 0.35, 0.0), Color(0.86, 0.96, 1.0), 0.7, maxf(rad, 5.2), 0.44)
	SfxHelper.play(effects_node, "boss_telegraph_boom", -2.5)
	if camera_rig:
		camera_rig.add_shake(0.76 if (pat_tag == "LEAP_SLAM" or shape == "ring") else 0.56)
		camera_rig.punch_impact(dir, 0.95 if (pat_tag == "LEAP_SLAM" or shape == "cone") else 0.72)

	if not is_instance_valid(_pve_boss_fighter) or _pve_boss_fighter.is_dead_or_respawning:
		return

	var safe_ratio := clampf(float(tel.get("safezone_ratio", 0.32)), 0.25, 0.65)
	var tel_stun := minf(float(tel.get("hitstun", 0.65)), CHALLENGE_SANITIZER.MAX_BOSS_TELEGRAPH_DISABLE_SEC)
	var tel_breaks_g := bool(tel.get("breaks_guard", false))
	for f in _all_fighters:
		if not is_instance_valid(f) or f.is_dead_or_respawning or f.team_id == 1:
			continue
		if absf(f.global_position.y - origin.y) > 2.4:
			continue
		var rel := f.global_position - origin
		rel.y = 0.0
		var dist := rel.length()
		var hit := false
		if shape == "circle":
			hit = dist <= rad
		elif shape == "ring":
			hit = dist <= rad and dist >= rad * safe_ratio
		elif shape == "line":
			var along := rel.dot(dir)
			var perp := (rel - dir * along).length()
			hit = along >= -0.35 and along <= len_m and perp <= wid_m * 0.55
		elif shape == "cone":
			hit = dist <= rad and (dist < 0.5 or dir.dot(rel / dist) >= 0.35)
		if hit:
			var kb_d := rel.normalized() if dist > 0.05 else dir
			var norm_tel_dmg := float(tel.get("damage", 13.0)) / maxf(_pve_boss_fighter.get_str_mult(), 0.75)
			f.receive_hit(_pve_boss_fighter, norm_tel_dmg, kb_d, float(tel.get("kb_horiz", 13.0)), 4.6, tel_stun, col, tel_breaks_g, false, false, false, 8.0, true)

func _evaluate_match_winner() -> Dictionary:
	if current_mode == GameMode.TEAM_2V2:
		var blue_alive := 0
		var red_alive := 0
		var blue_lead: FighterBase = null
		var red_lead: FighterBase = null
		for f in _all_fighters:
			if is_instance_valid(f) and f.stocks > 0:
				if f.team_id == 0:
					blue_alive += 1
					if blue_lead == null or f == player:
						blue_lead = f
				else:
					red_alive += 1
					if red_lead == null or f == player:
						red_lead = f
		if red_alive == 0:
			return {"ended": true, "text": "BLUE TEAM WIN!", "win_peer": -1, "win_team": 0, "winner": blue_lead}
		if blue_alive == 0:
			return {"ended": true, "text": "RED TEAM WIN!", "win_peer": -1, "win_team": 1, "winner": red_lead}
		return {"ended": false}
	else:
		var alive_fighters: Array[FighterBase] = []
		for f in _all_fighters:
			if is_instance_valid(f) and f.stocks > 0:
				alive_fighters.append(f)
		if not is_online_match and player.stocks <= 0:
			var opp_w: FighterBase = alive_fighters[0] if not alive_fighters.is_empty() else null
			return {"ended": true, "text": "YOU LOSE!", "win_peer": -1, "win_team": -9, "winner": opp_w}
		if alive_fighters.size() <= 1:
			if alive_fighters.size() == 1:
				var w := alive_fighters[0]
				var txt := "YOU WIN!" if (not is_online_match and w == player) else ("%s WIN!" % w.fighter_name)
				return {"ended": true, "text": txt, "win_peer": w.net_peer_id, "win_team": -9, "winner": w}
			return {"ended": true, "text": "DRAW!", "win_peer": -1, "win_team": -9, "winner": null}
		return {"ended": false}


func _web_notify_boot(js_expr: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(js_expr)

func get_warmup_shader_list() -> Array[Shader]:
	var shaders: Array[Shader] = []
	var seen_paths: Dictionary = {}
	var append_unique := func(sh: Shader) -> void:
		if sh == null:
			return
		var rp := sh.resource_path
		if not rp.is_empty():
			if seen_paths.has(rp):
				return
			seen_paths[rp] = true
		shaders.append(sh)

	for rsh in RigMeshBuilder.get_all_rig_shaders():
		append_unique.call(rsh)
	var proj_shader: Shader = PROJECTILE_CORE_SHADER
	if proj_shader == null and ResourceLoader.exists("res://shaders/vfx_projectile_core.gdshader"):
		proj_shader = load("res://shaders/vfx_projectile_core.gdshader") as Shader
	for core_sh in [
		SUSANOO_CHAKRA_SHADER,
		VfxHelper.SLASH_SHADER,
		VfxHelper.ELEMENT_SHADER,
		VfxHelper.HAKI_SHADER,
		VfxHelper.GROUND_DECAL_SHADER,
		VfxHelper.PVE_TELEGRAPH_SHADER,
		VfxHelper.CEL_SMOKE_SHADER,
		VfxHelper.STARBURST_SHADER,
		VfxHelper.IMPACT_FRAME_SHADER,
		proj_shader,
		ArenaBuilder.FLOOR_SHADER,
		ArenaBuilder.PILLAR_SHADER,
		ArenaBuilder.CLOUDS_SHADER,
		ArenaBuilder.BANNER_SHADER,
	]:
		append_unique.call(core_sh)

	for extra_path in EXTRA_WARMUP_SHADER_PATHS:
		if not seen_paths.has(extra_path) and ResourceLoader.exists(extra_path):
			var esh := ResourceLoader.load(extra_path) as Shader
			append_unique.call(esh)

	var jv_dir := DirAccess.open("res://shaders/jungwon_vfx")
	if jv_dir != null:
		jv_dir.list_dir_begin()
		var fname := jv_dir.get_next()
		while not fname.is_empty():
			if not jv_dir.current_is_dir():
				var clean_name := fname.trim_suffix(".remap")
				if clean_name.ends_with(".gdshader"):
					var full_p := "res://shaders/jungwon_vfx/%s" % clean_name
					if not seen_paths.has(full_p) and ResourceLoader.exists(full_p):
						var jsh := ResourceLoader.load(full_p) as Shader
						append_unique.call(jsh)
			fname = jv_dir.get_next()
		jv_dir.list_dir_end()

	return shaders


func _start_body_prewarm_pass() -> void:
	if _body_prewarm_started or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_body_prewarm_started = true
	for bid in PREWARM_BASE_BODY_IDS:
		if not is_inside_tree():
			return
		if ModularAvatarAssembler.is_body_fully_prewarmed(bid):
			continue
		# Frame 1 for this body: cache body + default head/wig GLB PackedScenes (0 orphan nodes)
		ModularAvatarAssembler.prewarm_body_glb(bid, false)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		# Subsequent idle frames: incrementally prewarm 1 retargeted animation library per frame
		for lib_key in ModularAvatarAssembler.FIGHTER_ANIM_LIB_KEYS:
			if ModularAvatarAssembler.is_body_fully_prewarmed(bid):
				break
			ModularAvatarAssembler.prewarm_body_anim_lib_step(bid, lib_key)
			await get_tree().process_frame
			if not is_inside_tree():
				return


func _start_shader_warmup_pass() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_inside_tree() or effects_node == null or not is_instance_valid(effects_node):
		_web_notify_boot("window.__empedFinishBoot && window.__empedFinishBoot()")
		return
	var shaders := get_warmup_shader_list()
	var total_shaders := shaders.size()
	_web_notify_boot("window.__empedSetStage && window.__empedSetStage('shaders', 0, %d)" % total_shaders)
	await get_tree().process_frame
	if not is_inside_tree():
		return

	# Stagger secondary audio & VFX asset prewarm (1 per frame so main thread never freezes)
	for tr in [BgmManager.Track.BATTLE, BgmManager.Track.AWAKENING, BgmManager.Track.VICTORY]:
		if bgm != null and is_instance_valid(bgm):
			bgm.prewarm([tr])
		await get_tree().process_frame
		if not is_inside_tree():
			return
	SfxHelper.prewarm()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	VfxHelper.prewarm(effects_node)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_prewarm_combat_projectile()
	await get_tree().process_frame
	if not is_inside_tree():
		return

	var warmup_root := Node3D.new()
	warmup_root.name = "ShaderWarmupPass"
	add_child(warmup_root)
	var canvas_warmup := CanvasLayer.new()
	canvas_warmup.name = "ShaderWarmupCanvas"
	canvas_warmup.layer = -5
	add_child(canvas_warmup)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.002, 0.002)

	const BATCH_SIZE := 2
	var idx := 0
	while idx < total_shaders:
		if not is_inside_tree() or not is_instance_valid(warmup_root) or not is_instance_valid(canvas_warmup):
			return
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		if cam != null:
			warmup_root.global_transform = cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -1.2))
		var batch_nodes: Array[Node] = []
		var end_idx := mini(idx + BATCH_SIZE, total_shaders)
		for bi in range(idx, end_idx):
			var sh: Shader = shaders[bi]
			if sh == null:
				continue
			if sh == VfxHelper.IMPACT_FRAME_SHADER or sh.get_mode() == Shader.MODE_CANVAS_ITEM:
				var cr := ColorRect.new()
				cr.size = Vector2(2.0, 2.0)
				cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var cmat := ShaderMaterial.new()
				cmat.shader = sh
				if sh == VfxHelper.IMPACT_FRAME_SHADER:
					cmat.set_shader_parameter("flash_alpha", 0.0)
					cmat.set_shader_parameter("speedline_alpha", 0.0)
				cr.material = cmat
				canvas_warmup.add_child(cr)
				batch_nodes.append(cr)
			elif sh.get_mode() == Shader.MODE_SPATIAL:
				var mi := MeshInstance3D.new()
				mi.mesh = quad
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var mat := ShaderMaterial.new()
				mat.shader = sh
				mi.material_override = mat
				mi.position = Vector3(float(bi - idx) * 0.004, 0.0, 0.0)
				warmup_root.add_child(mi)
				batch_nodes.append(mi)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		for bn in batch_nodes:
			if is_instance_valid(bn):
				bn.queue_free()
		idx = end_idx
		_web_notify_boot("window.__empedSetStage && window.__empedSetStage('shaders', %d, %d)" % [idx, total_shaders])

	# Emit 1 tiny invisible GPUParticles3D for 1 frame to warm up first-hit particle pipeline
	if not is_inside_tree() or not is_instance_valid(warmup_root):
		if is_instance_valid(canvas_warmup):
			canvas_warmup.queue_free()
		_web_notify_boot("window.__empedFinishBoot && window.__empedFinishBoot()")
		return
	var is_gl_compat := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if not is_gl_compat:
		var vp_fin := get_viewport()
		var cam_fin := vp_fin.get_camera_3d() if vp_fin != null else null
		if cam_fin != null:
			warmup_root.global_transform = cam_fin.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -1.2))
		var gpu_warm := GPUParticles3D.new()
		gpu_warm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gpu_warm.amount = 1
		gpu_warm.lifetime = 0.08
		gpu_warm.one_shot = true
		var gpu_pm := ParticleProcessMaterial.new()
		gpu_pm.scale_min = 0.001
		gpu_pm.scale_max = 0.001
		gpu_warm.process_material = gpu_pm
		var gpu_bm := BoxMesh.new()
		gpu_bm.size = Vector3(0.002, 0.002, 0.002)
		gpu_warm.draw_pass_1 = gpu_bm
		var gpu_mat := StandardMaterial3D.new()
		gpu_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gpu_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.005)
		gpu_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gpu_warm.material_override = gpu_mat
		warmup_root.add_child(gpu_warm)
		gpu_warm.emitting = true
		await get_tree().process_frame
		if is_instance_valid(gpu_warm):
			gpu_warm.queue_free()
		if not is_inside_tree():
			return

	if is_instance_valid(warmup_root):
		warmup_root.queue_free()
	if is_instance_valid(canvas_warmup):
		canvas_warmup.queue_free()
	_web_notify_boot("window.__empedFinishBoot && window.__empedFinishBoot()")
	call_deferred("_start_body_prewarm_pass")

# ==============================================================================
# LOBBY / WAITING ROOM / MYROOM 3D PODIUM CINEMATIC LIGHTING & FRAMING
# ==============================================================================

var _podium_env_cache: Dictionary = {}
var _podium_mesh_cache: Dictionary = {}

func _enhance_podium_viewports() -> void:
	if hud == null or not is_instance_valid(hud):
		return
	var lobby_stage: Dictionary = hud._lobby_preview
	if not lobby_stage.is_empty() and bool(lobby_stage.get("ready", false)):
		_enhance_single_podium_stage(lobby_stage, false, -1)
	var myroom_stage: Dictionary = hud._myroom_preview
	if not myroom_stage.is_empty() and bool(myroom_stage.get("ready", false)):
		_enhance_single_podium_stage(myroom_stage, false, -2)
	var emote_stage_v: Variant = hud.get("_emote_shop_preview")
	if emote_stage_v is Dictionary and not (emote_stage_v as Dictionary).is_empty() and bool((emote_stage_v as Dictionary).get("ready", false)):
		_enhance_single_podium_stage(emote_stage_v as Dictionary, false, -3)
	var room_slots: Array = hud._room_3d_stage.get("slots", [])
	for idx in room_slots.size():
		var sl: Variant = room_slots[idx]
		if sl is Dictionary and not (sl as Dictionary).is_empty() and bool((sl as Dictionary).get("ready", false)):
			_enhance_single_podium_stage(sl as Dictionary, true, idx)

	for ov in [hud._lobby_overlay, hud._myroom_overlay, hud._room_overlay]:
		if ov != null and not ov.visibility_changed.is_connected(_on_podium_overlay_visibility_changed):
			ov.visibility_changed.connect(_on_podium_overlay_visibility_changed, CONNECT_DEFERRED)
	if is_instance_valid(player) and not player.stats_changed.is_connected(_on_podium_player_stats_changed):
		player.stats_changed.connect(_on_podium_player_stats_changed, CONNECT_DEFERRED)

	call_deferred("_apply_all_podium_hero_framing")

func _on_podium_overlay_visibility_changed() -> void:
	_apply_all_podium_hero_framing()

func _on_podium_player_stats_changed() -> void:
	if hud == null or not is_instance_valid(hud):
		return
	var any_podium_visible := (
		(hud._lobby_overlay != null and hud._lobby_overlay.visible)
		or (hud._myroom_overlay != null and hud._myroom_overlay.visible)
		or (hud._room_overlay != null and hud._room_overlay.visible)
	)
	if any_podium_visible:
		_apply_all_podium_hero_framing()

func _get_podium_studio_env(env_key: String, top_col: Color, horiz_col: Color, ground_col: Color) -> Environment:
	if _podium_env_cache.has(env_key):
		return _podium_env_cache[env_key] as Environment
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = horiz_col
	sky_mat.sky_curve = 0.22
	sky_mat.ground_bottom_color = ground_col
	sky_mat.ground_horizon_color = horiz_col * 0.55
	sky_mat.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.58, 0.84)
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	if not OS.has_feature("web"):
		env.glow_enabled = true
		env.glow_hdr_threshold = 1.15
		env.glow_intensity = 0.28
		env.glow_bloom = 0.05
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	else:
		env.glow_enabled = false
	_podium_env_cache[env_key] = env
	return env

func _get_podium_cached_mesh(key: String, builder: Callable) -> Mesh:
	if _podium_mesh_cache.has(key):
		return _podium_mesh_cache[key] as Mesh
	var m: Mesh = builder.call()
	_podium_mesh_cache[key] = m
	return m

func _enhance_single_podium_stage(stage: Dictionary, is_slot: bool, slot_idx: int) -> void:
	var vp: SubViewport = stage.get("viewport", null)
	var pivot: Node3D = stage.get("pivot", null)
	var svc: SubViewportContainer = stage.get("container", null)
	if vp == null or pivot == null:
		return
	if bool(stage.get("_cinematic_enhanced", false)):
		return
	stage["_cinematic_enhanced"] = true
	stage["_slot_idx"] = slot_idx
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	var is_blue_slot := is_slot and slot_idx < 2
	var team_col := Color(0.20, 0.82, 1.0) if is_blue_slot else Color(1.0, 0.26, 0.46)
	if not is_slot:
		team_col = Color(1.0, 0.72, 0.24)

	# 1) Studio Sky Backdrop + ACES + Cool-Tinted Shadow Contrast (replaces washed-out flat ambient)
	for ch in vp.get_children():
		if ch is WorldEnvironment:
			var we := ch as WorldEnvironment
			if not is_slot:
				we.environment = _get_podium_studio_env("studio_lobby", Color(0.022, 0.032, 0.068), Color(0.072, 0.112, 0.210), Color(0.016, 0.022, 0.048))
			elif is_blue_slot:
				we.environment = _get_podium_studio_env("studio_blue", Color(0.024, 0.045, 0.125), Color(0.11, 0.28, 0.54), Color(0.03, 0.04, 0.10))
			else:
				we.environment = _get_podium_studio_env("studio_red", Color(0.048, 0.022, 0.092), Color(0.44, 0.11, 0.22), Color(0.05, 0.025, 0.07))
		elif ch is DirectionalLight3D:
			var key_l := ch as DirectionalLight3D
			key_l.name = "PodiumKeyLight"
			key_l.shadow_enabled = false
			key_l.rotation_degrees = Vector3(-24.0, 36.0, 0.0)
			key_l.light_color = Color(0.98, 0.96, 0.94) if not is_slot else Color(1.0, 0.90, 0.74)
			key_l.light_energy = 1.38 if not is_slot else 1.42
		elif is_slot and ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.mesh is PlaneMesh:
				var deck_mat := StandardMaterial3D.new()
				deck_mat.albedo_color = Color(0.045, 0.052, 0.085)
				deck_mat.metallic = 0.68
				deck_mat.roughness = 0.20
				mi.material_override = deck_mat
			elif mi.mesh is BoxMesh:
				var bar_mat := StandardMaterial3D.new()
				bar_mat.albedo_color = team_col
				bar_mat.emission_enabled = true
				bar_mat.emission = team_col
				bar_mat.emission_energy_multiplier = 1.45
				mi.material_override = bar_mat

	# 2) Subtle Gold Rim Light on Lobby Stage / Electric-Cyan Rim on Room Slots + Subtle Floor Bounce Fill
	var rim_l := DirectionalLight3D.new()
	rim_l.name = "PodiumRimLight"
	rim_l.shadow_enabled = false
	rim_l.rotation_degrees = Vector3(-16.0, -142.0, 0.0)
	rim_l.light_color = Color(1.0, 0.84, 0.42) if not is_slot else (Color(0.28, 0.84, 1.0) if is_blue_slot else Color(0.42, 0.82, 1.0))
	rim_l.light_energy = 0.86 if not is_slot else 0.82
	vp.add_child(rim_l)

	var bounce_l := DirectionalLight3D.new()
	bounce_l.name = "PodiumFloorBounce"
	bounce_l.shadow_enabled = false
	bounce_l.rotation_degrees = Vector3(38.0, -24.0, 0.0)
	bounce_l.light_color = Color(0.42, 0.58, 0.92)
	bounce_l.light_energy = 0.24
	vp.add_child(bounce_l)

	# 3) Studio Floor & Flanking Arena Light Pillars in Viewport
	var collar_mat := StandardMaterial3D.new()
	collar_mat.albedo_color = Color(0.09, 0.10, 0.16)
	collar_mat.metallic = 0.74
	collar_mat.roughness = 0.24

	if not is_slot:
		var studio_floor := MeshInstance3D.new()
		studio_floor.name = "PodiumStudioFloor"
		studio_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		studio_floor.mesh = _get_podium_cached_mesh("studio_floor_disc", func() -> Mesh:
			var cm := CylinderMesh.new()
			cm.top_radius = 1.42
			cm.bottom_radius = 1.42
			cm.height = 0.04
			cm.radial_segments = 32
			return cm
		)
		studio_floor.position = Vector3(0.0, -0.095, 0.0)
		var sf_mat := StandardMaterial3D.new()
		sf_mat.albedo_color = Color(0.036, 0.048, 0.088)
		sf_mat.metallic = 0.72
		sf_mat.roughness = 0.22
		studio_floor.material_override = sf_mat
		vp.add_child(studio_floor)
	else:
		var pillar_mesh := _get_podium_cached_mesh("studio_fin_bar", func() -> Mesh:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 2.1, 0.06)
			return bm
		)
		var fin_mat := StandardMaterial3D.new()
		fin_mat.albedo_color = team_col
		fin_mat.emission_enabled = true
		fin_mat.emission = team_col
		fin_mat.emission_energy_multiplier = 1.28
		var fin_x := 1.18
		var fin_z := -1.55
		for sx_v in [-fin_x, fin_x]:
			var sx: float = float(sx_v)
			var fin := MeshInstance3D.new()
			fin.name = "StudioLightFin_%d" % int(sx * 10.0)
			fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fin.mesh = pillar_mesh
			fin.material_override = fin_mat
			fin.position = Vector3(sx, 0.98, fin_z)
			vp.add_child(fin)

	# 4) Stepped Circular Glowing Podium Collar, Inner Inlay Ring & Holographic Rim Aura
	var outer_collar := MeshInstance3D.new()
	outer_collar.name = "PodiumOuterCollar"
	outer_collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer_collar.mesh = _get_podium_cached_mesh("podium_outer_collar", func() -> Mesh:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.84
		cm.bottom_radius = 0.94
		cm.height = 0.055
		cm.radial_segments = 24
		return cm
	)
	outer_collar.position = Vector3(0.0, -0.052, 0.0)
	outer_collar.material_override = collar_mat
	pivot.add_child(outer_collar)

	var inner_ring := MeshInstance3D.new()
	inner_ring.name = "PodiumInnerRing"
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner_ring.mesh = _get_podium_cached_mesh("podium_inner_torus", func() -> Mesh:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.44
		tm.outer_radius = 0.48
		tm.rings = 24
		tm.ring_segments = 8
		return tm
	)
	inner_ring.position = Vector3(0.0, 0.042, 0.0)
	inner_ring.scale = Vector3(1.0, 0.24, 1.0)
	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = team_col
	inner_mat.emission_enabled = true
	inner_mat.emission = team_col
	inner_mat.emission_energy_multiplier = 1.25
	inner_ring.material_override = inner_mat
	pivot.add_child(inner_ring)
	stage["_inner_ring_mat"] = inner_mat

	var aura_rim := MeshInstance3D.new()
	aura_rim.name = "PodiumAuraRim"
	aura_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_rim.mesh = _get_podium_cached_mesh("podium_aura_collar", func() -> Mesh:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.72
		cm.bottom_radius = 0.76
		cm.height = 0.14
		cm.radial_segments = 20
		cm.cap_top = false
		cm.cap_bottom = false
		return cm
	)
	aura_rim.position = Vector3(0.0, 0.08, 0.0)
	var aura_mat := RigMeshBuilder.make_aura_mat(team_col, Color.WHITE, 0.30, 1.12, 1.8, 2.4).duplicate(false) as ShaderMaterial
	aura_rim.material_override = aura_mat
	pivot.add_child(aura_rim)
	stage["_aura_rim_mat"] = aura_mat

	if svc != null:
		svc.resized.connect(func() -> void:
			_apply_podium_hero_framing(stage)
		, CONNECT_DEFERRED)

func _apply_all_podium_hero_framing() -> void:
	if hud == null or not is_instance_valid(hud):
		return
	if not hud._lobby_preview.is_empty() and bool(hud._lobby_preview.get("ready", false)):
		_apply_podium_hero_framing(hud._lobby_preview)
	if not hud._myroom_preview.is_empty() and bool(hud._myroom_preview.get("ready", false)):
		_apply_podium_hero_framing(hud._myroom_preview)
	var emote_stage_v2: Variant = hud.get("_emote_shop_preview")
	if emote_stage_v2 is Dictionary and not (emote_stage_v2 as Dictionary).is_empty() and bool((emote_stage_v2 as Dictionary).get("ready", false)):
		_apply_podium_hero_framing(emote_stage_v2 as Dictionary)
	var room_slots: Array = hud._room_3d_stage.get("slots", [])
	for sl_v in room_slots:
		if sl_v is Dictionary and not (sl_v as Dictionary).is_empty() and bool((sl_v as Dictionary).get("ready", false)):
			_apply_podium_hero_framing(sl_v as Dictionary)

func _apply_podium_hero_framing(stage: Dictionary) -> void:
	var cam: Camera3D = stage.get("camera", null)
	if cam == null:
		return
	var is_slot := bool(stage.get("is_slot", false))
	var slot_idx := int(stage.get("_slot_idx", -1))
	var form_id := str(stage.get("form_id", ""))
	var ring_mat: StandardMaterial3D = stage.get("ring_mat", null)

	if ring_mat != null:
		var rc := ring_mat.emission
		var inner_mat: StandardMaterial3D = stage.get("_inner_ring_mat", null)
		if inner_mat != null:
			inner_mat.albedo_color = rc
			inner_mat.emission = rc
		var aura_mat: ShaderMaterial = stage.get("_aura_rim_mat", null)
		if aura_mat != null:
			aura_mat.set_shader_parameter("core_color", rc)

	var cur_z := cam.position.z
	var cur_y := cam.position.y
	if absf(cam.position.x) < 0.001 or not stage.has("_ui_base_z"):
		stage["_ui_base_z"] = cur_z
		stage["_ui_base_y"] = cur_y
	var base_z := float(stage.get("_ui_base_z", cur_z))
	var base_y := float(stage.get("_ui_base_y", cur_y))
	var x_off := -0.06 if not is_slot else (-0.14 if slot_idx < 2 else 0.14)

	if form_id in ["susanoo", "drake_dragon", "kurama_9tails", "drake_hybrid"]:
		var min_giant_z := 4.65 if form_id in ["susanoo", "drake_dragon"] else 4.10
		var dist := maxf(base_z, min_giant_z)
		var target_y := 1.08 if form_id == "drake_dragon" else 0.96
		var cam_y := maxf(0.88, base_y * 0.94)
		cam.look_at_from_position(Vector3(x_off, cam_y, dist), Vector3(0.0, target_y, 0.0), Vector3.UP)
	else:
		var dist := clampf(base_z * (1.04 if not is_slot else 0.94), 3.65 if not is_slot else 3.40, 9.0)
		var cam_y := 1.00 if not is_slot else 0.86
		var target_y := 0.90 if not is_slot else 0.92
		cam.look_at_from_position(Vector3(x_off, cam_y, dist), Vector3(0.0, target_y, 0.0), Vector3.UP)

