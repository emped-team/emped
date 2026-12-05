class_name GameHUD
extends CanvasLayer

const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const CUSTOM_LAB := preload("res://scripts/custom_fighter_lab.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")
const MOBILE_TOUCH_PAD := preload("res://scripts/mobile_touch_pad.gd")
const CHALLENGE_LAB_GATE := preload("res://scripts/challenge/challenge_lab_gate.gd")
const CHALLENGE_DATA := preload("res://scripts/challenge/challenge_campaign_data.gd")
const EMOTE_CATALOG := preload("res://scripts/emote_gacha_catalog.gd")
const EMOTE_ANIMATOR := preload("res://scripts/rig/emote_animator.gd")
const MY_PAGE_PANEL := preload("res://scripts/ui/my_page_panel.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")

# HeroCraft (by BioForge) Shonen Fighting Arcade Lobby -> 3D Podium Waiting Room -> 3D My Room
# + Naruto Storm Angled Shonen In-Match HUD (Godot 4.7 responsive Control layout)

const COL_BG_DARK := Color(0.068, 0.052, 0.068, 0.94)
const COL_BG_SCREEN := UIShonenTheme.COL_BG_CANVAS
const COL_BG_PANEL := UIShonenTheme.COL_BG_LACQUER
const COL_BG_CARD := UIShonenTheme.COL_BG_PANEL_HI
const COL_BORDER := UIShonenTheme.COL_WARM_RIM
const COL_CYAN := UIShonenTheme.COL_SKY_ACCENT
const COL_BLUE := UIShonenTheme.COL_COBALT
const COL_ORANGE := UIShonenTheme.COL_VERMILION
const COL_GOLD := UIShonenTheme.COL_GOLD
const COL_CRIMSON := UIShonenTheme.COL_CRIMSON
const COL_GREEN := UIShonenTheme.COL_EMERALD
const COL_PURPLE := UIShonenTheme.COL_VIOLET
const COL_TEXT := UIShonenTheme.COL_IVORY
const COL_SUBTEXT := UIShonenTheme.COL_SUBTEXT

const UNIVERSE_ORDER: Array[String] = ["오리지널"]

const ELITE_SIX_ORDER: Array[CharacterStyleData.AccessoryId] = [
	CharacterStyleData.AccessoryId.LOL_LEESIN,
	CharacterStyleData.AccessoryId.RUBBER_FIST,
	CharacterStyleData.AccessoryId.OP_KAIDO,
]

const COL_SLATE_BG := Color(0.036, 0.050, 0.092, 1.0)
const COL_SLATE_PANEL := Color(0.058, 0.080, 0.140, 0.96)
const COL_SLATE_CARD := Color(0.086, 0.116, 0.194, 0.98)
const COL_SLATE_RIM := Color(0.22, 0.29, 0.44, 0.88)
const COL_GOLD_SOFT := Color(0.92, 0.74, 0.30, 1.0)

static func _sanitize_ip_text(txt: String) -> String:
	var out := txt
	out = out.replace("상디 발차기", "스피드 발차기")
	out = out.replace("상디", "날렵")
	out = out.replace("루피", "평범이")
	out = out.replace("카이도우", "뚱이")
	out = out.replace("리신", "날렵이")
	out = out.replace("나루토", "오리지널")
	out = out.replace("원피스", "오리지널")
	return out

static func _get_elite_hero_meta(acc_id: int) -> Dictionary:
	var bid := BODY_MORPH.get_body_id_for_accessory(acc_id)
	if bid != "":
		var bmeta := BODY_MORPH.get_body_meta(bid)
		return {
			"name": str(bmeta["name"]),
			"role": _sanitize_ip_text(str(bmeta["role"])),
			"gimmick": _sanitize_ip_text(str(bmeta["gimmick"])),
			"color": bmeta["color"] as Color,
			"body_id": bid,
		}
	var fallback_bid := BODY_MORPH.BODY_BALANCED
	var fb_meta := BODY_MORPH.get_body_meta(fallback_bid)
	return {
		"name": str(fb_meta.get("name", "평범이")),
		"role": _sanitize_ip_text(str(fb_meta.get("role", "밸런스"))),
		"gimmick": _sanitize_ip_text(str(fb_meta.get("gimmick", "3체형 기본 전투"))),
		"color": fb_meta.get("color", COL_GOLD_SOFT) as Color,
		"body_id": fallback_bid,
	}

const PRESET_ROOMS: Array[Dictionary] = [
	{
		"no": "001",
		"title": "천공 콜로세움 1:1 초보환영",
		"mode": MainGame.GameMode.DUEL_1V1,
		"mode_tag": "1:1 듀얼",
		"stage": ArenaBuilder.StageId.SKY_ARENA,
		"players": "1/2",
		"status": "대기중",
		"accent": UIShonenTheme.COL_VERMILION,
	},
	{
		"no": "002",
		"title": "HeroCraft 3체형 올스타 4인 난투",
		"mode": MainGame.GameMode.FFA_4P,
		"mode_tag": "4인 난투",
		"stage": ArenaBuilder.StageId.SKY_ARENA,
		"players": "3/4",
		"status": "모집중",
		"accent": UIShonenTheme.COL_GOLD,
	},
	{
		"no": "003",
		"title": "2:2 레드 vs 블루 팀전",
		"mode": MainGame.GameMode.TEAM_2V2,
		"mode_tag": "2:2 팀전",
		"stage": ArenaBuilder.StageId.ROOFTOP_RING,
		"players": "2/4",
		"status": "대기중",
		"accent": UIShonenTheme.COL_CRIMSON,
	},
	{
		"no": "004",
		"title": "네온 옥상 링아웃 1:1 진검승부",
		"mode": MainGame.GameMode.DUEL_1V1,
		"mode_tag": "1:1 듀얼",
		"stage": ArenaBuilder.StageId.ROOFTOP_RING,
		"players": "1/2",
		"status": "대기중",
		"accent": UIShonenTheme.COL_COBALT,
	},
	{
		"no": "005",
		"title": "결계 격투장 벽꽝 진검승부 (번지 0%)",
		"mode": MainGame.GameMode.DUEL_1V1,
		"mode_tag": "1:1 듀얼",
		"stage": ArenaBuilder.StageId.CLOSED_ARENA,
		"players": "1/2",
		"status": "모집중",
		"accent": UIShonenTheme.COL_EMERALD,
	},
]

var _main: MainGame
var _player: FighterBase
var _fighters: Array[FighterBase] = []
var _root: Control
var _hud_layer: Control
var _ui_theme: Theme

# Player HUD (Top-Left Naruto Storm Angled Frame)
var _p_badge_panel: PanelContainer
var _p_badge_lbl: Label
var _p_name_lbl: Label
var _p_acc_chip: Label
var _p_stocks_lbl: Label
var _p_hp_bar: ProgressBar
var _p_hp_trail: ProgressBar
var _p_hp_val_lbl: Label
var _p_mp_bar: ProgressBar
var _p_mp_fill: StyleBoxFlat
var _p_mp_val_lbl: Label
var _p_mp_decay_chip: PanelContainer
var _p_mp_decay_style: StyleBoxFlat
var _p_mp_decay_lbl: Label
var _mp_decay_pulse_t: float = 0.0
var _p_gd_bar: ProgressBar
var _p_gd_fill: StyleBoxFlat
var _p_gd_val_lbl: Label
var _p_awk_row: Control
var _p_awk_bar: ProgressBar
var _p_awk_fill: StyleBoxFlat
var _p_awk_val_lbl: Label
var _p_awk_btn: Button
var _p_item_chip: PanelContainer
var _p_item_lbl: Label
var _p_pve_chip: PanelContainer
var _p_pve_lbl: Label
var _p_badge_style: StyleBoxFlat = null
var _last_p_style_id: int = -1
var _last_p_acc_id: int = -1
var _last_p_body_morph: String = "__init__"
var _last_p_custom_sig: String = ""
var _last_p_body_weapon: String = ""
var _last_p_awakened: bool = false
var _last_p_awakening_stage: int = 0
var _hud_cache_p_hp_f: float = -1.0
var _hud_cache_p_mhp_f: float = -1.0
var _hud_cache_p_hp_i: int = -1
var _hud_cache_p_mhp_i: int = -1
var _hud_cache_p_mp_f: float = -1.0
var _hud_cache_p_mmp_f: float = -1.0
var _hud_cache_p_mp_i: int = -1
var _hud_cache_p_sp_ready: int = -1
var _hud_cache_p_mp_decay: int = -1
var _hud_cache_combo_lab_vis: int = -1
var _hud_cache_combo_dmg_tenths: int = -1
var _hud_cache_combo_max_tenths: int = -1
var _hud_cache_combo_just_cnt: int = -1
var _hud_cache_combo_just_act: int = -1
var _hud_cache_combo_st_f: int = -1
var _hud_cache_combo_rec_f: int = -1
var _hud_cache_p_gd_f: float = -1.0
var _hud_cache_p_mgd_f: float = -1.0
var _hud_cache_p_gd_pct: int = -1
var _hud_cache_p_awk_mode: int = -1
var _hud_cache_p_awk_val: int = -1
var _hud_cache_p_awk_bar_val: float = -1.0
var _hud_cache_p_awk_max: float = -1.0
var _hud_cache_p_awk_btn_vis: int = -1
var _hud_cache_p_stocks: int = -999
var _hud_cache_p_max_stocks: int = -999
var _hud_cache_p_hq: int = -1
var _hud_cache_p_item_type: int = -999
var _hud_cache_p_item_dur: int = -999
var _hud_cache_p_pve_active: int = -1
var _hud_cache_p_pve_enh: int = -1
var _hud_cache_p_pve_sh: int = -1
var _hud_cache_p_pve_bcnt: int = -1
var _hud_cache_p_pve_atkx100: int = -1
var _hud_cache_boss_id: int = 0
var _hud_cache_boss_vis: int = -1
var _hud_cache_boss_hp_f: float = -1.0
var _hud_cache_boss_mhp_f: float = -1.0
var _hud_cache_boss_hp_i: int = -1
var _hud_cache_boss_mhp_i: int = -1
var _hud_cache_boss_phase: String = ""
var _hud_cache_boss_st_vis: int = -1
var _hud_cache_boss_st_f: float = -1.0
var _hud_cache_boss_st_max: float = -1.0
var _hud_cache_boss_st_mode: int = -1
var _hud_cache_boss_st_pct: int = -1
var _hud_cache_boss_enrage_vis: int = -1
var _hud_cache_boss_enrage_pct: int = -1
var _hud_cache_boss_enrage_tenths: int = -1
var _stock_str_cache: Dictionary = {}
var _lobby_dirty: bool = true
var _room_dirty: bool = true
var _myroom_dirty: bool = true
var _challenge_list_dirty: bool = true

# Top-Center Mode Pill, HQ Dock, & Boss HP Bar
var _mode_pill_lbl: Label
var _hq_bar: HBoxContainer
var _hq_sub_bar: HBoxContainer = null
var _hq_profile_btn: Button = null
var _hq_emote_shop_btn: Button = null
var _hq_settings_btn: Button = null
var _lobby_profile_btn: Button = null
var _lobby_emote_shop_btn: Button = null
var _lobby_mypage_btn: Button = null
var _hq_mypage_btn: Button = null
var _my_page_panel: Control = null
var _active_mypage_loadout: Dictionary = {}
var _mypage_return_to_lobby: bool = true
var _lobby_settings_btn: Button = null
var _dummy_btn: Button
var _pad_toggle_btn: Button
var _match_top_row: HBoxContainer
var _match_menu_btn: Button
var _match_pad_toggle_btn: Button
var _match_settings_btn: Button = null
var _touch_pad: Control = null
var _touch_pad_enabled: bool = false
var _hud_key_bar: PanelContainer = null
var _boss_panel: PanelContainer
var _boss_name_lbl: Label
var _boss_phase_lbl: Label
var _boss_hp_bar: ProgressBar
var _boss_hp_trail: ProgressBar
var _boss_hp_lbl: Label
var _boss_stagger_bar: ProgressBar
var _boss_stagger_fill: StyleBoxFlat
var _boss_stagger_lbl: Label
var _boss_enrage_strip: PanelContainer
var _boss_enrage_style: StyleBoxFlat
var _boss_enrage_title_lbl: Label
var _boss_enrage_timer_lbl: Label
var _boss_enrage_sub_lbl: Label
var _boss_enrage_bar: ProgressBar
var _boss_enrage_fill: StyleBoxFlat
var _boss_enrage_pulse_t: float = 0.0
var _boss_fighter: FighterBase = null

# Top-Right Dynamic Opponents / Allies Stack
var _others_container: VBoxContainer
var _other_cards: Dictionary = {}
var _other_card_entries: Array[Dictionary] = []

# Bottom Quick Loadout Dock (HQ Training 3-Body × Shared Weapon Switcher)
var _quick_acc_btns: Dictionary = {}
var _quick_weapon_btns: Dictionary = {}
var _dock_univ_btn: Button
var _dock_acc_container: HBoxContainer
var _dock_universe: String = "오리지널"

# Center Event / Result Banner
var _banner_center_box: CenterContainer
var _banner_panel: PanelContainer
var _banner_lbl: Label
var _sub_banner_lbl: Label
var _result_btn_row: HBoxContainer
var _banner_timer: float = 0.0
var _match_ended: bool = false

# Arcade Combo Counter (Right-Mid) + Grade Ribbon & Milestone Popup
var _combo_box: VBoxContainer
var _combo_just_badge: PanelContainer
var _combo_just_lbl: Label
var _combo_grade_panel: PanelContainer
var _combo_grade_style: StyleBoxFlat
var _combo_rank_lbl: Label
var _combo_count_lbl: Label
var _combo_dmg_lbl: Label
var _combo_milestone_lbl: Label
var _combo_move_lbl: Label
var _combo_pop_scale: float = 1.0
var _combo_milestone_timer: float = 0.0
var _last_combo_count: int = 0

# Training Mode Combo Lab Telemetry Panel (HQ_TRAINING only)
var _training_combo_panel: PanelContainer
var _training_combo_dmg_lbl: Label
var _training_combo_max_lbl: Label
var _training_combo_just_panel: PanelContainer
var _training_combo_just_style: StyleBoxFlat
var _training_combo_just_lbl: Label
var _training_combo_frame_lbl: Label
var _training_combo_tip_lbl: Label
var _just_flash_pulse_t: float = 0.0

# Shonen [Q] Awakening Slanted Cut-In Banner (0.9s)
const CUTIN_DURATION := 0.9
var _cutin_root: Control
var _cutin_bg: ColorRect
var _cutin_mat: ShaderMaterial
var _cutin_content: VBoxContainer
var _cutin_char_lbl: Label
var _cutin_title_lbl: Label
var _cutin_timer: float = 0.0

# Arcade K.O.!! / FINISH!! Impact Stamp
var _ko_root: Control
var _ko_burst_bg: ColorRect
var _ko_burst_mat: ShaderMaterial
var _ko_stack: VBoxContainer
var _ko_sub_lbl: Label
var _ko_stamp_lbl: Label
var _ko_timer: float = 0.0
var _ko_duration: float = 1.35

# Bottom-Right Collapsible Command Mini Cheat-Sheet ([Tab] or [H])
var _cmd_sheet_wrap: VBoxContainer
var _cmd_sheet_toggle_btn: Button
var _cmd_sheet_panel: PanelContainer
var _cmd_sheet_title_lbl: Label
var _cmd_sheet_rows_vbox: VBoxContainer
var _cmd_sheet_rows_cache: Array[Dictionary] = []
var _cmd_sheet_open: bool = true

# Screen 1: Full-Screen GetAmped Main Lobby (Normal Game / Challenge+Training + Inline My Info)
var _lobby_overlay: ColorRect
var _lobby_margin: MarginContainer
var _lobby_bot_h: HBoxContainer
var _lobby_cta_col: VBoxContainer
var _lobby_left_panel: PanelContainer
var _lobby_right_panel: PanelContainer
var _lobby_main_tab: String = "normal"
var _lobby_tab_normal_btn: Button
var _lobby_tab_challenge_btn: Button
var _lobby_tab_room_btn: Button
var _lobby_tab_custom_btn: Button
var _lobby_normal_container: VBoxContainer
var _lobby_challenge_container: VBoxContainer
var _lobby_challenge_stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA
var _lobby_chal_stage_btns: Dictionary = {}
var _chal_dynamic_vbox: VBoxContainer
var _lobby_rank_lbl: Label
var _lobby_currency_lbl: Label
var _lobby_enh_title_lbl: Label
var _lobby_enh_bonus_lbl: Label
var _lobby_enh_pity_bar: ProgressBar
var _lobby_enh_rate_lbl: Label
var _lobby_enh_cost_lbl: Label
var _lobby_enh_btn: Button
var _lobby_enh_feedback_lbl: Label
var _lobby_preview: Dictionary = {}
var _lobby_loadout_lbl: Label
var _lobby_role_chip_lbl: Label
var _lobby_role_chip_style: StyleBoxFlat
var _lobby_univ_lbl: Label
var _lobby_player_tag_lbl: Label
var _lobby_stat_bars: Dictionary = {}
var _lobby_stat_vals: Dictionary = {}
var _lobby_squad_btns: Array[Button] = []
var _lobby_univ_btns: Dictionary = {}
var _lobby_acc_grid: GridContainer
var _lobby_acc_btns: Dictionary = {}
var _lobby_acc_card_bars: Dictionary = {}
var _lobby_acc_card_sub_lbls: Dictionary = {}
var _lobby_active_univ: String = "전체"
var _lobby_filter_btns: Dictionary = {}
var _lobby_active_filter: String = "전체"
var _lobby_room_list_vbox: VBoxContainer
var _lobby_code_edit: LineEdit
var _lobby_chat_scroll: ScrollContainer
var _lobby_chat_vbox: VBoxContainer
var _lobby_chat_edit: LineEdit
var _lobby_quick_btn: Button
var _lobby_multi_btn: Button
var _lobby_practice_btn: Button
var _lobby_guide_btn: Button
var _lobby_left_deck_tab_btn: Button
var _lobby_left_enh_tab_btn: Button
var _lobby_left_deck_box: VBoxContainer
var _lobby_left_enh_box: VBoxContainer
var _lobby_left_subtab: String = "deck"
var _lobby_squad_hint_lbl: Label
var _lobby_squad_card_names: Array[Label] = []
var _lobby_squad_card_roles: Array[Label] = []
var _lobby_squad_card_badges: Array[Label] = []
var _lobby_squad_card_bars: Array[ColorRect] = []
var _lobby_acc_badge_lbls: Dictionary = {}
var _lobby_hero_tut_btn: Button
var _lobby_hero_friend_btn: Button
var _lobby_hero_ai_btn: Button
var _lobby_hero_raid_btn: Button
var _welcome_overlay: ColorRect
var _welcome_card: PanelContainer
var _welcome_dismissed: bool = false
var _tutorial_banner_panel: PanelContainer
var _tutorial_step_lbl: Label
var _tutorial_progress_lbl: Label
var _tutorial_title_lbl: Label
var _tutorial_keycaps_box: HBoxContainer
var _tutorial_desc_lbl: Label
var _tutorial_hint_lbl: Label
var _tutorial_skip_btn: Button
var _tutorial_complete_overlay: ColorRect
var _tutorial_complete_sub_lbl: Label
var _lobby_toast_panel: PanelContainer
var _lobby_toast_lbl: Label
var _lobby_toast_timer: float = 0.0
var _pending_auto_copy_share: bool = false

# Screen 2: Full-Screen RED/BLUE Waiting Room
var _room_overlay: ColorRect
var _room_margin: MarginContainer
var _room_title_lbl: Label
const ROOM_DEFAULT_TITLE := "[001] 천공 콜로세움 1:1 초보환영"
var _room_selected_title: String = ROOM_DEFAULT_TITLE
# 대기방 초안: 대기방 카드·로비 '대기방 설정'·온라인 방 정보로 고른 모드·스테이지·스톡·아이템·챕터.
# 메뉴가 열려 있어도 뒤의 경기는 계속 돌기 때문에 _main.current_mode 등(진행 중 경기 규칙)에는
# '전투 시작'(_commit_room_draft_to_main)에서만 옮긴다. 오프라인에서는 메뉴를 닫고 경기로 돌아가면 버린다.
var _room_draft_valid: bool = false
var _room_draft_gen: int = -1  # 초안을 채운 때의 _main._match_generation (그 뒤 새 경기가 시작되면 낡은 초안)
var _room_draft_mode: MainGame.GameMode = MainGame.GameMode.DUEL_1V1
var _room_draft_stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA
var _room_draft_stocks: int = 3
var _room_draft_items: bool = true
var _room_draft_chapter_id: String = ""
var _room_stage_preview_panel: PanelContainer
var _room_stage_preview_lbl: Label
var _room_stage_sub_lbl: Label = null
var _room_summary_panel: PanelContainer
var _room_summary_lbl: Label
var _room_right_panel: PanelContainer
var _room_right_scroll: ScrollContainer
var _room_rchat_panel: PanelContainer
var _room_mode_btns: Dictionary = {}
var _room_stage_btns: Dictionary = {}
var _room_stock_btns: Dictionary = {}
var _room_item_btn: Button
var _net_url_edit: LineEdit
var _net_name_edit: LineEdit
var _net_code_edit: LineEdit
var _net_code_box: PanelContainer
var _net_code_display: Label
var _net_ping_lbl: Label
var _net_copy_btn: Button
var _net_status_lbl: Label
var _net_lobby_actions_row: HBoxContainer
var _net_ready_btn: Button
var _net_team_blue_btn: Button
var _net_team_red_btn: Button
var _room_left_team_hdr: Label
var _room_right_team_hdr: Label
var _room_slot_cards: Array[Dictionary] = []
var _room_3d_stage: Dictionary = {}
var _room_slot_last_sig: Array[String] = ["", "", "", ""]
var _room_stage_thumb_rect: TextureRect
var _room_stage_thumbs: Dictionary = {}
var _room_squad_btns: Array[Button] = []
var _room_quick_role_lbl: Label
var _room_quick_acc_lbl: Label
var _room_net_adv_box: VBoxContainer
var _room_chat_scroll: ScrollContainer
var _room_chat_vbox: VBoxContainer
var _room_chat_edit: LineEdit
var _net_start_btn: Button
var _room_ai_diff_btns: Dictionary = {}
var _room_adv_btn: Button

# Screen 3: Full-Screen 3D My Room & All-Star Armory
var _myroom_overlay: ColorRect
var _myroom_margin: MarginContainer
var _myroom_title_lbl: Label
var _myroom_left_panel: PanelContainer
var _myroom_preview: Dictionary = {}
var _myroom_preview_lbl: Label
var _myroom_univ_chip: Label
var _myroom_desc_lbl: Label
var _myroom_stat_bars: Dictionary = {}
var _myroom_stat_vals: Dictionary = {}
var _myroom_squad_btns: Array[Button] = []
var _myroom_selected_squad_slot: int = 0
var _myroom_univ_btns: Dictionary = {}
var _myroom_acc_grid: GridContainer
var _myroom_acc_btns: Dictionary = {}
var _myroom_active_univ: String = "전체"
var _myroom_done_btn: Button
var _myroom_currency_lbl: Label
var _myroom_enh_title_lbl: Label
var _myroom_enh_aura_lbl: Label
var _myroom_enh_bonus_lbl: Label
var _myroom_enh_pity_bar: ProgressBar
var _myroom_enh_pity_lbl: Label
var _myroom_enh_cost_lbl: Label
var _myroom_enh_btn: Button
var _myroom_enh_feedback_lbl: Label

# In-Match Responsive HUD Panels
var _hud_left_panel: PanelContainer
var _hud_top_center: VBoxContainer
var _hud_bottom_wrap: VBoxContainer
var _hud_help_lbl: Label
var _pve_buff_frame: PanelContainer
var _pve_res_panel: PanelContainer

# Screen 4: In-Game PVE 3-Choice Roguelite Buff Modal (_pve_buff_overlay)
var _pve_buff_overlay: ColorRect
var _pve_buff_title_lbl: Label
var _pve_buff_sub_lbl: Label
var _pve_buff_card_btns: Array[Button] = []
var _pve_buff_card_titles: Array[Label] = []
var _pve_buff_card_rarities: Array[Label] = []
var _pve_buff_card_descs: Array[Label] = []
var _pve_buff_card_stacks: Array[Label] = []
var _pve_buff_card_stripes: Array[ColorRect] = []
var _pve_buff_choices_cache: Array[Dictionary] = []
var _pve_buff_cashout_btn: Button

# Screen 5: PVE S/A/B/C Rank & Reward Settlement Modal (_pve_result_overlay)
var _pve_result_overlay: ColorRect
var _pve_res_banner_lbl: Label
var _pve_res_mode_lbl: Label
var _pve_res_rank_stage: PanelContainer
var _pve_res_rank_lbl: Label
var _pve_res_rank_title_lbl: Label
var _pve_res_score_lbl: Label
var _pve_res_score_bar: ProgressBar
var _pve_res_score_fill: StyleBoxFlat
var _pve_res_breakdown_vals: Dictionary = {}
var _pve_res_badges: Array[Dictionary] = []
var _pve_res_loot_cards: Array[Dictionary] = []
var _pve_res_record_lbl: Label
var _pve_res_rewards_lbl: Label
var _pve_res_level_lbl: Label
var _pve_res_buffs_lbl: Label
var _pve_res_next_btn: Button
var _pve_res_retry_btn: Button
var _pve_res_lobby_btn: Button
var _pve_res_train_btn: Button
var _pve_res_anim_tween: Tween = null
var _last_pve_summary: Dictionary = {}

# Screen 6: Theme Challenge Campaigns Modal (?lab=1 prototype gate)
var _challenge_campaign_overlay: ColorRect
var _challenge_campaign_margin: MarginContainer
var _challenge_campaign_tab_btns: Dictionary = {}
var _challenge_campaign_stage_grid: GridContainer
var _challenge_campaign_selected_id: String = "grand_line"
var _challenge_campaign_title_lbl: Label
var _challenge_campaign_sub_lbl: Label
var _challenge_campaign_boss_lbl: Label
var _challenge_campaign_start_btn: Button
var _challenge_campaign_boss_btn: Button

# --- CUSTOM FIGHTER LAB (DEV MODULAR PROTOTYPE STUDIO) ---
var _custom_lab_overlay: ColorRect
var _custom_lab_margin: MarginContainer
var _custom_lab_left_panel: PanelContainer
var _custom_lab_title_lbl: Label
var _custom_lab_mode_pill: Label
var _custom_lab_preview: Dictionary = {}
var _custom_lab_body_info_lbl: Label
var _custom_lab_skills_summary_lbl: Label
var _custom_lab_skill_detail_lbl: Label
var _custom_lab_stat_bars: Dictionary = {}
var _custom_lab_stat_vals: Dictionary = {}
var _custom_lab_demo_btns: Dictionary = {}
var _custom_lab_body_btns: Dictionary = {}
var _custom_lab_face_btns: Dictionary = {}
var _custom_lab_head_btns: Dictionary = {}
var _custom_lab_top_btns: Dictionary = {}
var _custom_lab_bottom_btns: Dictionary = {}
var _custom_lab_weapon_btns: Dictionary = {}
var _custom_lab_skill_btns: Dictionary = {}
var _custom_lab_deploy_hq_btn: Button
var _custom_lab_deploy_duel_btn: Button
var _custom_lab_cfg: Dictionary = {}

# Screen 7: Audio / BGM / Dynamic Camera Settings Modal (_settings_overlay)
var _modal_return_to_lobby: bool = false
var _room_return_to_lobby: bool = false
var _settings_overlay: ColorRect = null
var _settings_card: PanelContainer = null
var _settings_active_bgm_lbl: Label = null
var _settings_bgm_btns: Dictionary = {}
var _settings_bgm_slider: HSlider = null
var _settings_bgm_val_lbl: Label = null
var _settings_bgm_mute_btn: Button = null
var _settings_bgm_power_btn: Button = null
var _settings_sfx_slider: HSlider = null
var _settings_sfx_val_lbl: Label = null
var _settings_sfx_mute_btn: Button = null
var _settings_cam_dyn_btn: Button = null
var _settings_cam_classic_btn: Button = null
var _settings_cam_desc_lbl: Label = null
var _settings_syncing: bool = false

# Screen 8: PVP Victory/Taunt Emote Random Box Shop & Locker (_emote_shop_overlay)
var _emote_shop_overlay: ColorRect = null
var _emote_shop_margin: MarginContainer = null
var _emote_shop_left_panel: PanelContainer = null
var _emote_shop_preview: Dictionary = {}
var _emote_coins_lbl: Label = null
var _emote_tokens_lbl: Label = null
var _emote_pity_lbl: Label = null
var _emote_pity_epic_bar: ProgressBar = null
var _emote_pity_leg_bar: ProgressBar = null
var _emote_prob_lbl: Label = null
var _emote_flash_rect: ColorRect = null
var _emote_reveal_banner: PanelContainer = null
var _emote_reveal_banner_style: StyleBoxFlat = null
var _emote_reveal_lbl: Label = null
var _emote_reveal_sub_lbl: Label = null
var _emote_preview_name_lbl: Label = null
var _emote_preview_quote_lbl: Label = null
var _emote_pull_results_hbox: HBoxContainer = null
var _emote_pull_1_btn: Button = null
var _emote_pull_5_btn: Button = null
var _emote_equipped_summary_lbl: Label = null
var _emote_locker_vbox: VBoxContainer = null
var _emote_body_btns: Dictionary = {}
var _emote_preview_body_id: String = "body_balanced"
var _emote_preview_emote_id: String = "emote_dust_shoulder"
var _emote_preview_elapsed: float = 0.0
var _emote_preview_vfx: Node3D = null
var _emote_box_shake_timer: float = 0.0
var _emote_flash_timer: float = 0.0
var _emote_flash_color: Color = Color(1.0, 0.78, 0.20, 1.0)
var _emote_last_pull_results: Array = []

func _ready() -> void:
	_ui_theme = _build_theme()
	_build_ui()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	call_deferred("_apply_responsive_layout")

func _on_viewport_size_changed() -> void:
	call_deferred("_apply_responsive_layout")

func bind_main(main_ref: MainGame) -> void:
	_main = main_ref
	if _main and _main.net:
		_main.net.status_changed.connect(func(msg: String) -> void:
			if _net_status_lbl:
				_net_status_lbl.text = msg
			_refresh_room_overlay()
		)
		_main.net.room_created.connect(func(code: String, _p: Array) -> void:
			_sync_net_loadout()
			_apply_room_info_to_draft(_main.net.current_room_info, code)
			_refresh_room_overlay()
			if _pending_auto_copy_share and code != "":
				_pending_auto_copy_share = false
				var r_url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
				var share_url := NetManager.build_share_url(code, r_url)
				DisplayServer.clipboard_set(share_url)
				if _net_status_lbl:
					_net_status_lbl.text = "방 [%s] 생성 & 카톡 초대 링크 자동 복사 완료!" % code
				show_lobby_toast("초대 링크 복사 완료! (방 코드: %s) 카톡에 붙여넣기 하세요." % code, 4.5)
		)
		_main.net.room_joined.connect(func(code: String, _id: int, _p: Array) -> void:
			_sync_net_loadout()
			_apply_room_info_to_draft(_main.net.current_room_info, code)
			_refresh_room_overlay()
		)
		_main.net.peers_updated.connect(func(_p: Array) -> void: _refresh_room_overlay())
		_main.net.room_closed.connect(func(_r: String) -> void:
			_update_ping_display(-1)
			_room_draft_discard()  # 방이 없어졌으니 다음에 열 때 지금 경기 기준으로 다시 채운다
			_refresh_room_overlay()
		)
		_main.net.room_list_updated.connect(func(_rooms: Array) -> void: _rebuild_lobby_room_list())
		_main.net.ping_updated.connect(func(ping_ms: int) -> void: _update_ping_display(ping_ms))
		_main.net.chat_received.connect(_on_net_chat_received)
		_main.net.peer_state_updated.connect(func(_pid: int, _chg: String, _p: Array) -> void: _refresh_room_overlay())
		_main.net.room_info_updated.connect(func(info: Dictionary) -> void:
			if _main and _main.net and not _main.net.is_host():
				_apply_room_info_to_draft(info, _main.net.room_code)
			_refresh_room_overlay()
		)
		_main.net.host_migrated.connect(_on_net_host_migrated)
		if _main.net.has_signal("match_start_received") and not _main.net.match_start_received.is_connected(_on_net_match_start_received):
			_main.net.match_start_received.connect(_on_net_match_start_received)

	if _main and _main.progression:
		var prog := _main.progression
		if not prog.currencies_changed.is_connected(_on_progression_currencies_changed):
			prog.currencies_changed.connect(_on_progression_currencies_changed)
		if not prog.leveled_up.is_connected(_on_progression_leveled_up):
			prog.leveled_up.connect(_on_progression_leveled_up)
		if not prog.accessory_enhanced.is_connected(_on_progression_accessory_enhanced):
			prog.accessory_enhanced.connect(_on_progression_accessory_enhanced)
		if not prog.mission_updated.is_connected(_on_progression_mission_event):
			prog.mission_updated.connect(_on_progression_mission_event)
		if not prog.mission_claimed.is_connected(_on_progression_mission_claimed):
			prog.mission_claimed.connect(_on_progression_mission_claimed)
		if not prog.profile_loaded.is_connected(_on_progression_profile_loaded):
			prog.profile_loaded.connect(_on_progression_profile_loaded)
		if not prog.emote_gacha_pulled.is_connected(_on_emote_state_changed):
			prog.emote_gacha_pulled.connect(_on_emote_state_changed)
		if not prog.emote_unlocked.is_connected(_on_emote_unlocked_changed):
			prog.emote_unlocked.connect(_on_emote_unlocked_changed)
		if not prog.emote_equipped_changed.is_connected(_on_emote_equipped_changed):
			prog.emote_equipped_changed.connect(_on_emote_equipped_changed)
	if _main and _main.bgm:
		if not _main.bgm.bgm_selection_changed.is_connected(_on_bgm_selection_changed):
			_main.bgm.bgm_selection_changed.connect(_on_bgm_selection_changed)
		if not _main.bgm.track_changed.is_connected(_on_bgm_track_changed):
			_main.bgm.track_changed.connect(_on_bgm_track_changed)
	if _main and _main.pve:
		if not _main.pve.buff_applied.is_connected(_on_pve_buff_applied_refresh):
			_main.pve.buff_applied.connect(_on_pve_buff_applied_refresh)

	_refresh_currency_bar()
	_refresh_enhancement_panels()
	_rebuild_challenge_pve_list()
	_load_and_apply_saved_mypage_loadout()

	var q_room := NetManager.get_web_query_param("room").strip_edges().to_upper()
	if q_room != "":
		_welcome_dismissed = true
		if _main:
			_main.mark_tutorial_done()
		if _room_overlay and not _room_overlay.visible:
			call_deferred("toggle_waiting_room")
		call_deferred("_auto_join_query_room", q_room)
	elif _main != null and _main.should_auto_start_tutorial():
		# First launch boots directly into live 3D tutorial (handled by main._ready)
		pass
	else:
		show_lobby()

func bind_fighters(player: FighterBase, enemy: FighterBase) -> void:
	bind_fighters_list(player, [player, enemy])

func bind_fighters_list(player: FighterBase, all_fighters: Array) -> void:
	_player = player
	_fighters.clear()
	_boss_fighter = null
	for f in all_fighters:
		if is_instance_valid(f) and f is FighterBase:
			_fighters.append(f)
			if not f.stats_changed.is_connected(_refresh_hud):
				f.stats_changed.connect(_refresh_hud)
			if f != _player and f.fighter_name.begins_with("[BOSS]"):
				_boss_fighter = f

	if is_instance_valid(_player) and not _player.combo_updated.is_connected(_on_player_combo_updated):
		_player.combo_updated.connect(_on_player_combo_updated)
	if _touch_pad != null:
		_touch_pad.bind_player(_player as PlayerFighter if _player is PlayerFighter else null)

	if _p_hp_trail and is_instance_valid(_player):
		_p_hp_trail.max_value = _player.max_hp
		_p_hp_trail.value = _player.hp

	if _boss_panel:
		_boss_panel.visible = is_instance_valid(_boss_fighter)
		if is_instance_valid(_boss_fighter):
			var clean_bn := _boss_fighter.fighter_name.trim_prefix("[BOSS]").strip_edges()
			_boss_name_lbl.text = "BOSS // %s" % clean_bn
			_boss_hp_trail.max_value = _boss_fighter.max_hp
			_boss_hp_trail.value = _boss_fighter.hp
	if _boss_enrage_strip:
		_boss_enrage_strip.visible = false

	_hud_cache_p_hp_f = -1.0
	_last_p_body_morph = "__init__"
	_hud_cache_p_mhp_f = -1.0
	_hud_cache_p_mp_f = -1.0
	_hud_cache_p_mmp_f = -1.0
	_hud_cache_p_mp_decay = -1
	_hud_cache_combo_lab_vis = -1
	_hud_cache_combo_dmg_tenths = -1
	_hud_cache_combo_max_tenths = -1
	_hud_cache_combo_just_cnt = -1
	_hud_cache_combo_just_act = -1
	_hud_cache_combo_st_f = -1
	_hud_cache_combo_rec_f = -1
	_hud_cache_p_gd_f = -1.0
	_hud_cache_p_mgd_f = -1.0
	_hud_cache_p_awk_mode = -1
	_hud_cache_p_stocks = -999
	_hud_cache_p_item_type = -999
	_hud_cache_p_pve_active = -1
	_hud_cache_boss_id = 0
	_hud_cache_boss_vis = -1
	_hud_cache_boss_hp_f = -1.0
	_hud_cache_boss_mhp_f = -1.0
	_hud_cache_boss_phase = ""
	_hud_cache_boss_st_vis = -1
	_hud_cache_boss_st_mode = -1
	_hud_cache_boss_enrage_vis = -1
	_hud_cache_boss_enrage_pct = -1
	_hud_cache_boss_enrage_tenths = -1

	_rebuild_other_cards()
	# main.start_mode applies a Custom Lab deploy right before this bind; re-equipping the My Page body
	# here would clear custom_lab_active and silently undo the deploy (start_mode clears the lab otherwise).
	if not _active_mypage_loadout.is_empty() and is_instance_valid(_player) and not _player.custom_lab_active:
		_apply_mypage_loadout_to_player(_active_mypage_loadout, false)
	_refresh_hud()
	_lobby_dirty = true
	_room_dirty = true
	_myroom_dirty = true
	if _lobby_overlay != null and _lobby_overlay.visible:
		_refresh_lobby_overlay()
	if _room_overlay != null and _room_overlay.visible:
		_refresh_room_overlay()
	if _myroom_overlay != null and _myroom_overlay.visible:
		_refresh_myroom_overlay()

func refresh_mode_ui() -> void:
	if _main == null:
		return
	var is_tut := _main.is_tutorial_active()
	var is_hq := (_main.current_mode == MainGame.GameMode.HQ_TRAINING)
	if _hq_bar:
		_hq_bar.visible = is_hq and not is_tut
	if _hq_sub_bar:
		_hq_sub_bar.visible = is_hq and not is_tut
	refresh_combat_profile_ui(false)
	if _training_combo_panel:
		var show_lab := is_hq and not is_tut
		_training_combo_panel.visible = show_lab
		_hud_cache_combo_lab_vis = 1 if show_lab else 0
	if _match_top_row:
		_match_top_row.visible = (not is_hq) and not is_tut
	if _match_menu_btn:
		_match_menu_btn.visible = (not is_hq) and not is_tut
	_sync_touch_pad_visibility()
	if _dock_univ_btn:
		_dock_univ_btn.visible = false
	if _dock_acc_container:
		_dock_acc_container.visible = is_hq
	if _hud_help_lbl:
		var is_3body_hud := is_instance_valid(_player) and _player.body_morph_id != ""
		_hud_help_lbl.text = (
			"[방향×2] 대시  |  [V] 점프·공중시동  |  [C] 평타연타  |  [X] 강타  |  [X 꾹] 체형 D꾹  |  [X+C] 가드"
			if (is_tut or is_hq or is_3body_hud) else
			"[방향×2] 대시  |  [V] 점프·공중시동  |  [C] 평타연타  |  [X] 강타  |  [X 꾹] 체형 D꾹  |  [X+C] 가드  |  [F] 잡기"
		)
		call_deferred("_apply_responsive_layout")
	if _mode_pill_lbl:
		if is_tut:
			_mode_pill_lbl.text = "30초 실전 튜토리얼  |  MP 무한  |  %s" % _short_stage_name(_main.selected_stage)
		else:
			match _main.current_mode:
				MainGame.GameMode.HQ_TRAINING:
					_mode_pill_lbl.text = "연습장  |  MP 무한  |  %s" % _short_stage_name(_main.selected_stage)
				MainGame.GameMode.DUEL_1V1:
					_mode_pill_lbl.text = "1:1 듀얼  |  %s  |  %d스톡" % [_short_stage_name(_main.selected_stage), _main.match_stocks]
				MainGame.GameMode.FFA_4P:
					_mode_pill_lbl.text = "4인 난투  |  %s  |  %d스톡" % [_short_stage_name(_main.selected_stage), _main.match_stocks]
				MainGame.GameMode.TEAM_2V2:
					_mode_pill_lbl.text = "2:2 팀전  |  %s  |  %d스톡" % [_short_stage_name(_main.selected_stage), _main.match_stocks]
				MainGame.GameMode.CHALLENGE:
					var tot_w := _main.pve.get_active_total_waves() if (_main.pve and _main.pve.run_active) else MainGame.MAX_CHALLENGE_WAVES
					var ch_tag := "스토리 W%d/%d" % [_main.challenge_wave, tot_w]
					if _main.pve and _main.pve.run_active:
						var wcfg := _main.pve.get_current_wave_config()
						var wt := str(wcfg.get("short_title", wcfg.get("title", "")))
						if _main.pve.is_challenge_campaign_mode():
							var c_info := PveManager.get_challenge_campaign(_main.pve.active_run_id)
							var c_name := str(c_info.get("title", "챌린지"))
							ch_tag = "%s S%d/%d %s" % [c_name, _main.challenge_wave, tot_w, wt]
						elif wt != "":
							ch_tag = "W%d/%d %s" % [_main.challenge_wave, tot_w, wt]
					_mode_pill_lbl.text = "%s  |  %d점  |  %s" % [ch_tag, _main.challenge_score, _short_stage_name(_main.selected_stage)]
				MainGame.GameMode.TOWER:
					var fl := _main.pve.current_floor if (_main.pve and _main.pve.current_floor > 0) else maxi(1, _main.challenge_wave)
					var best_f := _main.progression.best_tower_floor if _main.progression else 0
					_mode_pill_lbl.text = "무한의 탑 %d층  |  최고 %d층  |  %s" % [fl, best_f, _short_stage_name(_main.selected_stage)]
				MainGame.GameMode.RAID:
					_mode_pill_lbl.text = "보스 레이드  |  %s" % _short_stage_name(_main.selected_stage)
			if _main.is_online_match and _main.net and _main.net.current_ping_ms >= 0:
				_mode_pill_lbl.text += "  |  %dms" % _main.net.current_ping_ms
	_sync_tutorial_hud_visibility()
	_update_dummy_btn_label()
	_lobby_dirty = true
	_room_dirty = true
	_myroom_dirty = true
	if _lobby_overlay != null and _lobby_overlay.visible:
		_refresh_lobby_overlay()
	if _room_overlay != null and _room_overlay.visible:
		_refresh_room_overlay()
	if _myroom_overlay != null and _myroom_overlay.visible:
		_refresh_myroom_overlay()

func _mode_to_net_str(mode: MainGame.GameMode) -> String:
	match mode:
		MainGame.GameMode.TEAM_2V2:
			return "2v2"
		MainGame.GameMode.FFA_4P:
			return "FFA"
		_:
			return "1v1"

func _mode_tag_from_net(mode_str: String) -> String:
	match mode_str.strip_edges().to_upper():
		"2V2", "TEAM", "TEAM_2V2":
			return "2:2 팀전"
		"FFA", "FFA_4P", "4P":
			return "4인 난투"
		_:
			return "1:1 듀얼"

func _net_str_to_mode(mode_str: String) -> MainGame.GameMode:
	match mode_str.strip_edges().to_upper():
		"2V2", "TEAM", "TEAM_2V2":
			return MainGame.GameMode.TEAM_2V2
		"FFA", "FFA_4P", "4P":
			return MainGame.GameMode.FFA_4P
		_:
			return MainGame.GameMode.DUEL_1V1

func _net_filter_mode_arg(filter_label: String) -> String:
	match filter_label:
		"1:1 듀얼":
			return "1v1"
		"4인 난투":
			return "FFA"
		"2:2 팀전":
			return "2v2"
		_:
			return ""

func _sync_net_loadout() -> void:
	if _main and _main.net and is_instance_valid(_player):
		_main.net.set_loadout(int(_player.style_id), int(_player.accessory_id))
		if _main.net.is_online() and not _main.net.is_host() and _main.is_online_match and _player.body_morph_id != "":
			_player._net_ignore_bw_timer = 1.0
			_main.net.send_to_host({"k": "wep", "bw": BODY_MORPH.encode_weapon_net_code(_player.body_weapon_id)})

# 온라인 방 정보(방송값)는 대기방 초안에만 반영한다. 지금 하고 있는 로컬 경기 규칙은 그대로 두고,
# 실제 온라인 경기 규칙은 방장의 시작 패킷(_apply_online_start)이 정한다.
func _apply_room_info_to_draft(info: Dictionary, code: String = "") -> void:
	if _main == null or info.is_empty():
		return
	_room_draft_ensure()
	if info.has("mode"):
		_room_draft_mode = _net_str_to_mode(str(info.get("mode", "1v1")))
	if info.has("stage"):
		_room_draft_stage = MainGame.stage_from_any(info.get("stage", int(_room_draft_stage)), _room_draft_stage)
	var title := str(info.get("title", "")).strip_edges()
	if title != "":
		_room_selected_title = "[%s] %s" % [code, title] if code != "" else title

func _room_draft_ensure() -> void:
	if _main == null:
		return
	if _room_draft_valid and _room_draft_gen != _main._match_generation:
		# 초안을 잡은 뒤 새 경기가 시작됐다. 오프라인이면 그 경기 기준으로 다시 채운다.
		# 온라인 방에서는 온라인 경기가 시작됐을 때만(방 설정이 그 경기 값으로 다시 방송됨) 다시 채우고,
		# 방에서 친구를 기다리며 하는 로컬 연습 경기는 방 설정을 바꾸지 않으므로 초안(=방 설정)을 그대로 둔다.
		var in_room := _main.net != null and _main.net.is_online()
		if not in_room:
			_room_draft_discard()
		elif _main.is_online_match:
			_room_draft_valid = false
	if _room_draft_valid:
		return
	_room_draft_valid = true
	_room_draft_gen = _main._match_generation
	_room_draft_mode = _main.current_mode
	_room_draft_stage = _main.selected_stage
	_room_draft_stocks = _main.match_stocks
	_room_draft_items = _main.items_enabled
	_room_draft_chapter_id = _main.selected_pve_chapter_id

func _room_draft_discard_if_offline() -> void:
	# 온라인 방에 있는 동안은 방 설정이 방 자체의 값이라 유지한다(방이 닫히면 room_closed 에서 버림).
	if _main != null and _main.net != null and _main.net.is_online():
		return
	_room_draft_discard()

func _room_draft_discard() -> void:
	_room_draft_valid = false
	_room_selected_title = ROOM_DEFAULT_TITLE  # 로비 카드가 붙인 제목('[스토리] CH.3 …')도 초안과 함께 버린다

func _commit_room_draft_to_main() -> void:
	if _main == null:
		return
	_room_draft_ensure()
	_main.current_mode = _room_draft_mode
	_main.selected_stage = _room_draft_stage
	_main.match_stocks = _room_draft_stocks
	_main.items_enabled = _room_draft_items
	if _room_draft_chapter_id != "":
		_main.selected_pve_chapter_id = _room_draft_chapter_id

func _update_ping_display(ping_ms: int) -> void:
	if _net_ping_lbl:
		var is_online := (_main != null and _main.net != null and _main.net.is_online())
		_net_ping_lbl.visible = is_online
		if ping_ms >= 0:
			_net_ping_lbl.text = "PING %dms" % ping_ms
			var col := COL_GREEN if ping_ms < 80 else (COL_GOLD if ping_ms < 160 else COL_CRIMSON)
			_net_ping_lbl.add_theme_color_override("font_color", col)
		else:
			_net_ping_lbl.text = "PING --ms"
			_net_ping_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	if _main and _main.is_online_match and _hud_layer and _hud_layer.visible:
		refresh_mode_ui()

func _on_net_chat_received(pid: int, sender_name: String, text: String, _ts: int) -> void:
	if _room_chat_vbox == null:
		return
	var is_me := (_main != null and _main.net != null and pid == _main.net.my_peer_id)
	var col := COL_GOLD if is_me else COL_CYAN
	var tag := "[%s]" % (sender_name if sender_name != "" else ("P%d" % pid))
	_append_chat_line(_room_chat_vbox, _room_chat_scroll, tag, text, col)

func _on_net_host_migrated(_new_host_id: int, new_host_name: String, am_i_host: bool) -> void:
	if _room_chat_vbox:
		var msg := "내가 새 방장이 되었습니다!" if am_i_host else ("%s 님이 새 방장이 되었습니다." % new_host_name)
		_append_chat_line(_room_chat_vbox, _room_chat_scroll, "[시스템]", msg, COL_GOLD)
	_refresh_room_overlay()
	if _main and _main.is_online_match:
		show_event_banner("방장 위임: %s" % ("내가 새 방장!" if am_i_host else new_host_name), 1.8, COL_GOLD)

func _on_net_match_start_received(_start_data: Dictionary) -> void:
	# Force-sync guest match entry: immediately clear any open modal/waiting room so guest enters live arena cleanly.
	close_all_modals()

func _trigger_lobby_relay_sync() -> void:
	if _main == null or _main.net == null:
		return
	if DisplayServer.get_name() == "headless":
		return
	var r_url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
	_main.net.wakeup_relay(r_url)
	_main.net.request_room_list(r_url, _net_filter_mode_arg(_lobby_active_filter))

func _auto_join_query_room(room_code: String) -> void:
	if room_code == "":
		return
	if _net_code_edit:
		_net_code_edit.text = room_code
	if DisplayServer.get_name() == "headless":
		return
	if _main and _main.net:
		_sync_net_loadout()
		var r_url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
		_main.net.join_room(r_url, room_code, _get_player_nickname())

func _sync_tutorial_hud_visibility() -> void:
	var active_tut := (_main != null and _main.is_tutorial_active())
	if _tutorial_banner_panel != null:
		_tutorial_banner_panel.visible = active_tut
	if _training_combo_panel != null:
		var show_lab := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING and not active_tut)
		_training_combo_panel.visible = show_lab
		_hud_cache_combo_lab_vis = 1 if show_lab else 0

func open_welcome_modal() -> void:
	if _welcome_overlay != null:
		_welcome_overlay.visible = true
		_sync_touch_pad_visibility()

func dismiss_welcome_modal() -> void:
	_welcome_dismissed = true
	if _welcome_overlay != null:
		_welcome_overlay.visible = false
	if _main:
		_main.mark_tutorial_done()
	if not _has_any_modal_open() and (_hud_layer == null or not _hud_layer.visible):
		show_lobby()
	else:
		_sync_touch_pad_visibility()

func show_lobby_toast(msg: String, duration: float = 3.5) -> void:
	if _lobby_toast_panel == null or _lobby_toast_lbl == null:
		return
	_lobby_toast_lbl.text = msg
	_lobby_toast_panel.visible = true
	_lobby_toast_timer = maxf(0.5, duration)

func on_tutorial_state_changed(info: Dictionary) -> void:
	_sync_tutorial_hud_visibility()
	if not bool(info.get("active", false)):
		return
	var s_num := int(info.get("step", 1))
	var tot := int(info.get("total", 6))
	var title := str(info.get("title", ""))
	var desc := str(info.get("desc", ""))
	var hint := str(info.get("hint", ""))
	var prog := str(info.get("progress_text", ""))
	var flashed := bool(info.get("cleared_flash", false))
	var keycaps: Array = info.get("keycaps", [])
	if _tutorial_step_lbl:
		_tutorial_step_lbl.text = "STEP %d / %d" % [s_num, tot]
	if _tutorial_title_lbl:
		_tutorial_title_lbl.text = "★ STEP 완료! 다음 미션 준비 중..." if flashed else title
		_tutorial_title_lbl.add_theme_color_override("font_color", COL_GREEN if flashed else UIShonenTheme.COL_IVORY)
	if _tutorial_desc_lbl:
		_tutorial_desc_lbl.text = desc
	if _tutorial_hint_lbl:
		_tutorial_hint_lbl.text = hint
	if _tutorial_progress_lbl:
		_tutorial_progress_lbl.text = prog
	if _tutorial_keycaps_box:
		for c in _tutorial_keycaps_box.get_children():
			_tutorial_keycaps_box.remove_child(c)
			c.queue_free()
		for kc in keycaps:
			var kp := PanelContainer.new()
			kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var kp_st := UIShonenTheme.make_keycap_style(COL_GOLD)
			kp_st.bg_color = Color(0.14, 0.12, 0.16, 0.98)
			kp_st.border_color = COL_GOLD
			kp.add_theme_stylebox_override("panel", kp_st)
			var kl := Label.new()
			kl.text = str(kc)
			kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIShonenTheme.style_bold_label(kl, 14, Color.WHITE, 0)
			kp.add_child(kl)
			_tutorial_keycaps_box.add_child(kp)
	call_deferred("_apply_responsive_layout")

func _hide_all_overlay_screens(clear_match_banners: bool = false) -> void:
	for ov: Control in [
		_welcome_overlay,
		_tutorial_complete_overlay,
		_settings_overlay,
		_emote_shop_overlay,
		_my_page_panel,
		_lobby_overlay,
		_room_overlay,
		_myroom_overlay,
		_custom_lab_overlay,
		_challenge_campaign_overlay,
		_pve_buff_overlay,
		_pve_result_overlay,
	]:
		if ov != null:
			ov.visible = false
	if _pve_res_anim_tween != null and _pve_res_anim_tween.is_valid():
		_pve_res_anim_tween.kill()
		_pve_res_anim_tween = null
	if _my_page_panel != null and _my_page_panel.get_preview_viewport() != null:
		_my_page_panel.get_preview_viewport().set_preview_active(false)
	if _boss_enrage_strip:
		_boss_enrage_strip.visible = false
	_hud_cache_boss_enrage_vis = 0
	if clear_match_banners:
		_match_ended = false
		_banner_timer = 0.0
		if _banner_panel:
			_banner_panel.visible = false
		if _sub_banner_lbl:
			_sub_banner_lbl.visible = false
		if _result_btn_row:
			_result_btn_row.visible = false
		_cutin_timer = 0.0
		if _cutin_root:
			_cutin_root.visible = false
			_cutin_root.modulate.a = 1.0
		_ko_timer = 0.0
		if _ko_root:
			_ko_root.visible = false
			_ko_root.modulate.a = 1.0
	var vp := get_viewport()
	if vp and vp.gui_get_focus_owner() != null:
		vp.gui_release_focus()

func on_tutorial_completed(elapsed_sec: float) -> void:
	_sync_tutorial_hud_visibility()
	if _tutorial_complete_overlay != null:
		_hide_all_overlay_screens(false)
		if _tutorial_complete_sub_lbl != null:
			_tutorial_complete_sub_lbl.text = "%.1f초 만에 HeroCraft 6대 핵심 조작을 모두 익혔습니다!\n이제 입문 AI와 첫 대전을 하거나 친구와 방을 만들어 보세요." % maxf(0.1, elapsed_sec)
		_tutorial_complete_overlay.visible = true
		if _hud_layer:
			_hud_layer.visible = false
		_sync_touch_pad_visibility()
		if _main:
			_main.set_menu_open(true)

func show_lobby() -> void:
	if _lobby_overlay == null:
		return
	_modal_return_to_lobby = false
	_room_return_to_lobby = false
	_hide_all_overlay_screens(true)
	_lobby_overlay.visible = true
	refresh_challenge_lab_gate()
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	ensure_lobby_preview_ready()
	_sync_net_loadout()
	_trigger_lobby_relay_sync()
	_refresh_lobby_overlay()
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")
	_focus_control(_lobby_quick_btn)

func open_waiting_room() -> void:
	if _room_overlay == null:
		return
	if _room_overlay.visible:
		_refresh_room_overlay()
		return
	var came_from_lobby := (_lobby_overlay != null and _lobby_overlay.visible)
	_room_return_to_lobby = came_from_lobby
	_hide_all_overlay_screens(false)
	_room_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	ensure_room_podiums_ready()
	_sync_net_loadout()
	if _main and _main.net and DisplayServer.get_name() != "headless":
		var r_url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
		_main.net.wakeup_relay(r_url)
	_refresh_room_overlay()
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")
	_focus_control(_net_start_btn)

func toggle_waiting_room() -> void:
	if _room_overlay == null:
		return
	if _room_overlay.visible:
		if _room_return_to_lobby:
			show_lobby()
		else:
			close_all_modals()
		return
	open_waiting_room()

func _build_my_page_screen(parent: Control) -> void:
	_my_page_panel = MY_PAGE_PANEL.new()
	_my_page_panel.loadout_saved.connect(_on_mypage_loadout_saved)
	_my_page_panel.closed.connect(_on_mypage_closed)
	parent.add_child(_my_page_panel)

func open_my_page(initial_tab: int = 0) -> void:
	if _my_page_panel == null:
		return
	_mypage_return_to_lobby = (_lobby_overlay != null and _lobby_overlay.visible)
	_hide_all_overlay_screens(false)
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	_my_page_panel.open_panel(_active_mypage_loadout, initial_tab)
	_sync_preview_viewports()

func toggle_my_page() -> void:
	if _my_page_panel == null:
		return
	if _my_page_panel.visible:
		_my_page_panel.close_panel()
		return
	open_my_page(0)

func _on_mypage_closed() -> void:
	if _mypage_return_to_lobby:
		show_lobby()
		_focus_control(_lobby_mypage_btn)
	else:
		close_all_modals()

func _on_mypage_loadout_saved(loadout: Dictionary) -> void:
	_set_active_mypage_loadout(loadout)
	show_lobby_toast("마이페이지 커스텀 아바타 저장 및 장착 완료!", 3.2)

# Lobby/room build buttons go through the My Page loadout: each body keeps its own look, and the pick
# survives match start (bind_fighters_list re-applies the saved loadout, which used to undo lobby picks).
func _equip_player_body(morph_id: String) -> void:
	if _active_mypage_loadout.is_empty():
		_player.equip_body_morph(morph_id, false)
		return
	var nxt := MY_PAGE_STORE.switch_body(_active_mypage_loadout, MY_PAGE_STORE.body_for_morph(_active_mypage_loadout, morph_id))
	MY_PAGE_STORE.save_mypage_loadout(nxt)
	_set_active_mypage_loadout(nxt)

func _equip_player_weapon(weapon_id: String) -> void:
	if not _active_mypage_loadout.is_empty():
		_active_mypage_loadout["weapon_id"] = weapon_id
		MY_PAGE_STORE.save_mypage_loadout(_active_mypage_loadout)
		if _main != null and _main.progression != null and _main.progression.has_method("set_mypage_loadout"):
			_main.progression.set_mypage_loadout(_active_mypage_loadout, true)
	_player.equip_body_weapon(weapon_id, false)

func _set_active_mypage_loadout(loadout: Dictionary) -> void:
	_active_mypage_loadout = MY_PAGE_STORE.sanitize_loadout(loadout)
	if _main != null and _main.progression != null and _main.progression.has_method("set_mypage_loadout"):
		_main.progression.set_mypage_loadout(_active_mypage_loadout, true)
	_apply_mypage_loadout_to_player(_active_mypage_loadout, false)
	if not _lobby_preview.is_empty():
		_lobby_preview["last_sig"] = ""
	_sync_net_loadout()
	_refresh_lobby_loadout_display()
	_refresh_hud()

# Puts the saved My Page body/weapon back on the player after something forced another body on it (the
# tutorial equips the agile body). Lobby labels, the net loadout and the next match's opponent pick read
# the fighter, so they would otherwise show the forced body until the next match start re-binds.
func restore_mypage_loadout() -> void:
	if _active_mypage_loadout.is_empty() or not is_instance_valid(_player):
		return
	_apply_mypage_loadout_to_player(_active_mypage_loadout, true)
	_sync_net_loadout()
	_refresh_lobby_loadout_display()
	_refresh_hud()

func _load_and_apply_saved_mypage_loadout() -> void:
	# Headless (QA) boots always start as a fresh install, never with a body saved by the exe or an earlier suite
	var loaded := MY_PAGE_STORE.get_default_loadout() if DisplayServer.get_name() == "headless" else MY_PAGE_STORE.load_mypage_loadout()
	if not loaded.is_empty():
		_active_mypage_loadout = loaded
		if _main != null and _main.progression != null and _main.progression.has_method("set_mypage_loadout"):
			_main.progression.set_mypage_loadout(_active_mypage_loadout, false)
		_apply_mypage_loadout_to_player(_active_mypage_loadout, false)

func _apply_mypage_loadout_to_player(loadout: Dictionary, reset_resources: bool = false) -> void:
	if not is_instance_valid(_player) or loadout.is_empty():
		return
	var clean := MY_PAGE_STORE.sanitize_loadout(loadout)
	var bmeta := MY_PAGE_STORE.get_body_meta(String(clean["body_id"]))
	var morph_id := String(bmeta.get("body_morph_id", BODY_MORPH.BODY_BALANCED))
	var wep_id := String(clean.get("weapon_id", BODY_MORPH.WEAPON_BARE))
	var has_v2 := is_instance_valid(_player.sd_rig) and _player.sd_rig.has_method("apply_modular_v2_loadout")
	# My Page body first: equip_body_morph then reuses it instead of building (and throwing away) the default avatar
	if has_v2:
		_player.sd_rig.apply_modular_v2_loadout(MY_PAGE_STORE.to_assembler_config(clean))
	_player.equip_body_morph(morph_id, reset_resources)
	_player.equip_body_weapon(wep_id, reset_resources)
	if has_v2:
		EYE_PROJECTOR.apply_to_rig(
			_player.sd_rig,
			String(clean.get("eye_style", "eye_male_01_hero")),
			MY_PAGE_STORE.get_eye_transform(clean)
		)

func toggle_myroom() -> void:
	if _myroom_overlay == null:
		return
	if _myroom_overlay.visible:
		if _modal_return_to_lobby:
			show_lobby()
		else:
			close_all_modals()
		return
	_modal_return_to_lobby = (_lobby_overlay != null and _lobby_overlay.visible)
	_hide_all_overlay_screens(false)
	_myroom_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	ensure_myroom_preview_ready()
	_refresh_myroom_overlay()
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")
	_focus_control(_myroom_done_btn)

func toggle_custom_lab() -> void:
	if _custom_lab_overlay == null:
		return
	if _custom_lab_overlay.visible:
		show_lobby()
		return
	_hide_all_overlay_screens(false)
	if _custom_lab_cfg.is_empty():
		_custom_lab_cfg = CUSTOM_LAB.get_barebones_config()
	_custom_lab_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	ensure_custom_lab_preview_ready()
	_refresh_custom_lab_overlay()
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")
	_focus_control(_custom_lab_deploy_hq_btn)

func toggle_settings_modal() -> void:
	if _settings_overlay == null:
		return
	if _settings_overlay.visible:
		if _modal_return_to_lobby:
			show_lobby()
		else:
			close_all_modals()
		return
	_modal_return_to_lobby = (_lobby_overlay != null and _lobby_overlay.visible)
	_hide_all_overlay_screens(false)
	_settings_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	_refresh_settings_modal()
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")

func toggle_emote_shop() -> void:
	if _emote_shop_overlay == null:
		return
	if _emote_shop_overlay.visible:
		if _modal_return_to_lobby:
			show_lobby()
		else:
			close_all_modals()
		return
	_modal_return_to_lobby = (_lobby_overlay != null and _lobby_overlay.visible)
	_hide_all_overlay_screens(false)
	_emote_shop_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	ensure_emote_shop_preview_ready()
	if is_instance_valid(_player) and _player.body_morph_id != "":
		_emote_preview_body_id = _player.body_morph_id
	if _main != null and _main.progression != null and _emote_last_pull_results.is_empty():
		_emote_preview_emote_id = _main.progression.get_equipped_victory_emote()
	_sync_emote_shop_preview_rig(true)
	preview_emote_in_shop(_emote_preview_emote_id, false)
	_refresh_emote_shop_overlay()
	_apply_emote_shop_camera_framing()
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")

func close_all_modals() -> void:
	_modal_return_to_lobby = false
	_room_return_to_lobby = false
	_room_draft_discard_if_offline()  # '전투 시작' 없이 경기로 돌아가면 대기방에서 고른 값은 버린다
	_hide_all_overlay_screens(false)
	if _hud_layer:
		_hud_layer.visible = true
	_sync_tutorial_hud_visibility()
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(false)
	_sync_preview_viewports()
	_refresh_hud()
	call_deferred("_apply_responsive_layout")

func handle_escape() -> bool:
	var vp := get_viewport()
	if vp:
		var foc := vp.gui_get_focus_owner()
		if foc is LineEdit:
			vp.gui_release_focus()
			return true
	if _welcome_overlay != null and _welcome_overlay.visible:
		dismiss_welcome_modal()
		return true
	if _settings_overlay != null and _settings_overlay.visible:
		toggle_settings_modal()
		return true
	if _emote_shop_overlay != null and _emote_shop_overlay.visible:
		toggle_emote_shop()
		return true
	if _my_page_panel != null and _my_page_panel.visible:
		_my_page_panel.close_panel()
		return true
	if _tutorial_complete_overlay != null and _tutorial_complete_overlay.visible:
		show_lobby()
		return true
	if _pve_buff_overlay != null and _pve_buff_overlay.visible:
		return true
	if _pve_result_overlay != null and _pve_result_overlay.visible:
		show_lobby()
		return true
	if _custom_lab_overlay != null and _custom_lab_overlay.visible:
		show_lobby()
		return true
	if _challenge_campaign_overlay != null and _challenge_campaign_overlay.visible:
		show_lobby()
		return true
	if _myroom_overlay != null and _myroom_overlay.visible:
		toggle_myroom()
		return true
	if _room_overlay != null and _room_overlay.visible:
		toggle_waiting_room()
		return true
	if _lobby_overlay != null and _lobby_overlay.visible:
		return true
	return false

func _focus_control(ctrl: Control) -> void:
	if ctrl != null and ctrl.is_visible_in_tree() and ctrl.focus_mode != Control.FOCUS_NONE:
		ctrl.call_deferred("grab_focus")

func _sync_preview_viewports() -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	var any_pve_modal := (_pve_buff_overlay != null and _pve_buff_overlay.visible) or (_pve_result_overlay != null and _pve_result_overlay.visible)
	var lobby_vp: SubViewport = _lobby_preview.get("viewport", null)
	if lobby_vp:
		var want_lobby := (not is_headless) and (not any_pve_modal) and _lobby_overlay != null and _lobby_overlay.visible
		lobby_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_lobby else SubViewport.UPDATE_DISABLED
	var myroom_vp: SubViewport = _myroom_preview.get("viewport", null)
	if myroom_vp:
		var want_myroom := (not is_headless) and (not any_pve_modal) and _myroom_overlay != null and _myroom_overlay.visible
		myroom_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_myroom else SubViewport.UPDATE_DISABLED
	var custom_vp: SubViewport = _custom_lab_preview.get("viewport", null)
	if custom_vp:
		var want_custom := (not is_headless) and (not any_pve_modal) and _custom_lab_overlay != null and _custom_lab_overlay.visible
		custom_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_custom else SubViewport.UPDATE_DISABLED
	var emote_vp: SubViewport = _emote_shop_preview.get("viewport", null)
	if emote_vp:
		var want_emote := (not is_headless) and (not any_pve_modal) and _emote_shop_overlay != null and _emote_shop_overlay.visible
		emote_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_emote else SubViewport.UPDATE_DISABLED
	if _my_page_panel != null and _my_page_panel.get_preview_viewport() != null:
		var want_mp := (not is_headless) and (not any_pve_modal) and _my_page_panel.visible
		_my_page_panel.get_preview_viewport().set_preview_active(want_mp)
	var want_room := (not is_headless) and (not any_pve_modal) and _room_overlay != null and _room_overlay.visible
	var slots_arr: Array = _room_3d_stage.get("slots", [])
	for sl_v in slots_arr:
		var sl: Dictionary = sl_v
		var sl_vp: SubViewport = sl.get("viewport", null)
		if sl_vp == null:
			continue
		if not want_room:
			sl_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif bool(sl.get("active", false)):
			sl_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		else:
			sl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _apply_responsive_layout() -> void:
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp else Vector2(1280.0, 720.0)
	if vp_sz.x <= 10.0 or vp_sz.y <= 10.0:
		vp_sz = Vector2(1280.0, 720.0)

	var compact_w := vp_sz.x < 1220.0
	var short_h := vp_sz.y < 690.0
	var pad_x := 12 if compact_w else 16
	var pad_y := 8 if short_h else 12

	for mg in [_lobby_margin, _room_margin, _myroom_margin, _custom_lab_margin, _challenge_campaign_margin, _emote_shop_margin]:
		if mg != null:
			mg.add_theme_constant_override("margin_left", pad_x)
			mg.add_theme_constant_override("margin_right", pad_x)
			mg.add_theme_constant_override("margin_top", pad_y)
			mg.add_theme_constant_override("margin_bottom", pad_y)

	# 1) In-Match HUD responsive margins & dock sizing
	if _hud_left_panel != null:
		_hud_left_panel.custom_minimum_size.x = 292.0 if compact_w else 332.0
	if _hud_top_center != null:
		var tut_vis := (_tutorial_banner_panel != null and _tutorial_banner_panel.visible)
		var half_w := (244.0 if compact_w else 284.0) if tut_vis else (196.0 if compact_w else 224.0)
		_hud_top_center.offset_left = -half_w
		_hud_top_center.offset_right = half_w
	if _tutorial_banner_panel != null:
		_tutorial_banner_panel.custom_minimum_size.x = 480.0 if compact_w else 556.0
	if _boss_panel != null:
		_boss_panel.custom_minimum_size.x = 356.0 if compact_w else 410.0
	if _boss_enrage_strip != null:
		_boss_enrage_strip.custom_minimum_size.x = 356.0 if compact_w else 410.0
	if _hud_help_lbl != null:
		var help_max_w := maxf(320.0, vp_sz.x - 64.0)
		UIShonenTheme.autofit_label_font(_hud_help_lbl, 11, 9, help_max_w)
	for k in _quick_acc_btns.keys():
		var b: Button = _quick_acc_btns[k]
		if is_instance_valid(b):
			b.add_theme_font_size_override("font_size", 10 if compact_w else 11)
	if _dock_univ_btn != null:
		_dock_univ_btn.add_theme_font_size_override("font_size", 10 if compact_w else 11)

	# 2) Lobby responsive sizes & text autofit (Elite-6 clean slate 2-column layout)
	if _lobby_left_panel != null:
		_lobby_left_panel.custom_minimum_size.x = 0.0
	if _lobby_right_panel != null:
		_lobby_right_panel.custom_minimum_size.x = 400.0 if compact_w else 440.0
	if _lobby_bot_h != null:
		_lobby_bot_h.custom_minimum_size.y = 88.0 if short_h else 104.0
	if _lobby_cta_col != null:
		_lobby_cta_col.custom_minimum_size.x = 220.0 if compact_w else 250.0
	if _welcome_card != null:
		_welcome_card.custom_minimum_size.x = minf(620.0, maxf(460.0, vp_sz.x - 48.0))
	if _lobby_univ_lbl != null and _lobby_univ_lbl.size.x > 20.0:
		UIShonenTheme.autofit_label_font(_lobby_univ_lbl, 13, 11, _lobby_univ_lbl.size.x)

	# 3) Waiting Room responsive sizes, top subtitle autofit & per-slot camera sync
	if _room_right_panel != null:
		_room_right_panel.custom_minimum_size.x = 290.0 if compact_w else clampf(vp_sz.x * 0.275, 310.0, 380.0)
	if _room_rchat_panel != null:
		_room_rchat_panel.custom_minimum_size.y = 122.0 if short_h else clampf(vp_sz.y * 0.21, 136.0, 210.0)
	if _room_summary_lbl != null:
		var sum_w := _room_summary_panel.size.x - 24.0 if (_room_summary_panel != null and _room_summary_panel.size.x > 80.0) else (vp_sz.x * 0.64 - 44.0)
		UIShonenTheme.autofit_label_font(_room_summary_lbl, 12, 9, sum_w)
	if _room_title_lbl != null and _room_title_lbl.size.x > 40.0:
		UIShonenTheme.autofit_label_font(_room_title_lbl, 17, 12, _room_title_lbl.size.x)

	var r_slots: Array = _room_3d_stage.get("slots", [])
	for sl_v in r_slots:
		var sl: Dictionary = sl_v
		if bool(sl.get("ready", false)) and bool(sl.get("active", false)):
			_update_preview_camera_framing(sl, str(sl.get("form_id", "")), float(sl.get("rig_scale", 1.0)), true)
	if not _lobby_preview.is_empty() and bool(_lobby_preview.get("ready", false)):
		_update_preview_camera_framing(_lobby_preview, str(_lobby_preview.get("form_id", "")), float(_lobby_preview.get("rig_scale", 1.0)), false)
	if not _myroom_preview.is_empty() and bool(_myroom_preview.get("ready", false)):
		_update_preview_camera_framing(_myroom_preview, str(_myroom_preview.get("form_id", "")), float(_myroom_preview.get("rig_scale", 1.0)), false)
	if not _custom_lab_preview.is_empty() and bool(_custom_lab_preview.get("ready", false)):
		_update_preview_camera_framing(_custom_lab_preview, str(_custom_lab_preview.get("form_id", "")), float(_custom_lab_preview.get("rig_scale", 1.0)), false)
	if not _emote_shop_preview.is_empty() and bool(_emote_shop_preview.get("ready", false)):
		_apply_emote_shop_camera_framing()

	# Lobby top tabs compact scaling for 1152px
	var nav_fs := 12 if compact_w else 13
	for nb in [_lobby_tab_normal_btn, _lobby_tab_room_btn, _lobby_emote_shop_btn, _lobby_settings_btn, _lobby_profile_btn, _lobby_guide_btn]:
		if is_instance_valid(nb):
			nb.add_theme_font_size_override("font_size", nav_fs)
	for st_k in _room_stage_btns.keys():
		var sb: Button = _room_stage_btns[st_k]
		if is_instance_valid(sb):
			sb.add_theme_font_size_override("font_size", 10 if compact_w else 11)
	if _settings_card != null:
		_settings_card.custom_minimum_size.x = minf(660.0, maxf(480.0, vp_sz.x - 48.0)) if compact_w else 640.0
	if _emote_shop_left_panel != null:
		_emote_shop_left_panel.custom_minimum_size.x = 344.0 if compact_w else 388.0

	# 4) MyRoom & Custom Lab responsive left panels & titles
	if _myroom_left_panel != null:
		_myroom_left_panel.custom_minimum_size.x = 316.0 if compact_w else 340.0
	if _myroom_title_lbl != null and _myroom_title_lbl.size.x > 40.0:
		UIShonenTheme.autofit_label_font(_myroom_title_lbl, 18, 12, _myroom_title_lbl.size.x)
	if _custom_lab_left_panel != null:
		_custom_lab_left_panel.custom_minimum_size.x = 310.0 if compact_w else 336.0
	if _custom_lab_title_lbl != null and _custom_lab_title_lbl.size.x > 40.0:
		UIShonenTheme.autofit_label_font(_custom_lab_title_lbl, 18, 11, _custom_lab_title_lbl.size.x)

	# 5) PVE Modals fit safely inside narrower viewports
	if _pve_buff_frame != null:
		_pve_buff_frame.custom_minimum_size.x = minf(940.0, maxf(680.0, vp_sz.x - 64.0))
	if _pve_res_panel != null:
		_pve_res_panel.custom_minimum_size.x = minf(860.0, maxf(680.0, vp_sz.x - 64.0))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = event.keycode
		if _pve_result_overlay != null and _pve_result_overlay.visible:
			if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
				if _pve_res_next_btn != null and _pve_res_next_btn.visible:
					_pve_res_next_btn.emit_signal("pressed")
				elif _pve_res_retry_btn != null and _pve_res_retry_btn.visible:
					_pve_res_retry_btn.emit_signal("pressed")
				var vp_r := get_viewport()
				if vp_r:
					vp_r.set_input_as_handled()
			return
		if _pve_buff_overlay != null and _pve_buff_overlay.visible:
			var picked_idx := -1
			if kc == KEY_1 or kc == KEY_KP_1:
				picked_idx = 0
			elif kc == KEY_2 or kc == KEY_KP_2:
				picked_idx = 1
			elif kc == KEY_3 or kc == KEY_KP_3:
				picked_idx = 2
			if picked_idx >= 0 and picked_idx < _pve_buff_choices_cache.size():
				_on_pve_buff_card_pressed(picked_idx)
				var vp_b := get_viewport()
				if vp_b:
					vp_b.set_input_as_handled()
			return
		if _hud_layer == null or not _hud_layer.visible:
			return
		if kc == KEY_TAB or kc == KEY_H:
			var vp := get_viewport()
			if vp and vp.gui_get_focus_owner() is LineEdit:
				return
			toggle_command_sheet()
			if vp:
				vp.set_input_as_handled()

func _on_player_combo_updated(count: int, move_label: String) -> void:
	if _combo_box == null:
		return
	if count >= 2:
		_combo_box.visible = true
		_combo_count_lbl.text = "%d HIT!" % count
		_combo_move_lbl.text = move_label

		var grade_txt := "GOOD!"
		var count_col := COL_CYAN
		var grade_bg := Color(0.10, 0.24, 0.38, 0.96)
		var grade_txt_col := COL_TEXT
		if count >= 20:
			grade_txt = "UNBELIEVABLE!!"
			count_col = COL_GOLD
			grade_bg = COL_CRIMSON
			grade_txt_col = COL_GOLD
		elif count >= 15:
			grade_txt = "AMAZING!!"
			count_col = COL_CRIMSON
			grade_bg = Color(0.68, 0.12, 0.20, 0.98)
			grade_txt_col = COL_GOLD
		elif count >= 10:
			grade_txt = "EXCELLENT!"
			count_col = COL_ORANGE
			grade_bg = Color(0.76, 0.26, 0.08, 0.98)
			grade_txt_col = Color.WHITE
		elif count >= 5:
			grade_txt = "GREAT!"
			count_col = COL_GOLD
			grade_bg = Color(0.56, 0.36, 0.06, 0.96)
			grade_txt_col = COL_GOLD

		_combo_rank_lbl.text = grade_txt
		_combo_rank_lbl.add_theme_color_override("font_color", grade_txt_col)
		_combo_count_lbl.add_theme_color_override("font_color", count_col)
		if _combo_grade_style:
			_combo_grade_style.bg_color = grade_bg

		# Milestone celebration banner when crossing 10 / 20 / 30 hits!
		if _combo_milestone_lbl:
			if count >= 20 and _last_combo_count < 20:
				_combo_milestone_lbl.text = "20 HIT! // UNBELIEVABLE!!"
				_combo_milestone_lbl.add_theme_color_override("font_color", COL_GOLD)
				_combo_milestone_lbl.visible = true
				_combo_milestone_timer = 1.15
			elif count >= 10 and _last_combo_count < 10:
				_combo_milestone_lbl.text = "10 HIT! // RUSH BONUS"
				_combo_milestone_lbl.add_theme_color_override("font_color", COL_ORANGE)
				_combo_milestone_lbl.visible = true
				_combo_milestone_timer = 0.95
			elif count >= 30 and (count % 10 == 0) and _last_combo_count < count:
				_combo_milestone_lbl.text = "%d HIT! // GODLIKE!!" % count
				_combo_milestone_lbl.add_theme_color_override("font_color", COL_GOLD)
				_combo_milestone_lbl.visible = true
				_combo_milestone_timer = 1.25

		_combo_pop_scale = 1.14 if count >= 10 else 1.10
		_combo_box.pivot_offset = Vector2(_combo_box.size.x, _combo_box.size.y * 0.5)
		_last_combo_count = count
		_refresh_combo_and_decay_telemetry()
	else:
		_combo_box.visible = false
		_combo_box.scale = Vector2.ONE
		_combo_pop_scale = 1.0
		_last_combo_count = 0
		if _combo_milestone_lbl:
			_combo_milestone_lbl.visible = false
			_combo_milestone_timer = 0.0
		if _combo_dmg_lbl:
			_combo_dmg_lbl.visible = false
		if _combo_just_badge:
			_combo_just_badge.visible = false

func show_awakening_cutin(title: String, accent_col: Color = COL_GOLD, fighter_label: String = "") -> void:
	if _cutin_root == null:
		return
	var who := fighter_label.strip_edges()
	if who == "" and is_instance_valid(_player):
		who = str(_player.accessory_cfg.get("short", _player.fighter_name))
	_cutin_char_lbl.text = "AWAKENING  //  %s" % (who if who != "" else "Q 각성 발동")
	_cutin_title_lbl.text = title
	_cutin_title_lbl.add_theme_color_override("font_color", accent_col.lightened(0.24))
	if _cutin_mat:
		_cutin_mat.set_shader_parameter("accent_col", accent_col)
		_cutin_mat.set_shader_parameter("cutin_time", 0.0)
		_cutin_mat.set_shader_parameter("band_open", 1.0)
		_cutin_mat.set_shader_parameter("flash_amt", 0.80)
	_cutin_root.visible = true
	_cutin_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_cutin_timer = CUTIN_DURATION

func show_ko_stamp(stamp_text: String = "K.O.!!", accent_col: Color = COL_CRIMSON, sub_text: String = "ROUND FINISH", duration: float = 1.35) -> void:
	if _ko_root == null:
		return
	_ko_stamp_lbl.text = stamp_text
	_ko_stamp_lbl.add_theme_color_override("font_color", COL_GOLD)
	_ko_sub_lbl.text = sub_text
	_ko_sub_lbl.visible = (sub_text != "")
	if _ko_burst_mat:
		_ko_burst_mat.set_shader_parameter("accent_col", accent_col)
		_ko_burst_mat.set_shader_parameter("burst_time", 0.0)
		_ko_burst_mat.set_shader_parameter("burst_scale", 1.0)
	_ko_root.visible = true
	_ko_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_ko_duration = maxf(duration, 0.4)
	_ko_timer = _ko_duration

func toggle_command_sheet() -> void:
	set_command_sheet_open(not _cmd_sheet_open)

func set_command_sheet_open(open: bool) -> void:
	_cmd_sheet_open = open
	if _cmd_sheet_panel:
		_cmd_sheet_panel.visible = open
	if _cmd_sheet_toggle_btn:
		_cmd_sheet_toggle_btn.text = "기술표 [Tab/H] ▼" if open else "기술표 [Tab/H] ▲"

func _refresh_command_sheet() -> void:
	if _cmd_sheet_rows_cache.is_empty() or not is_instance_valid(_player):
		return
	var rows: Array = []
	if _player.custom_lab_active:
		if _cmd_sheet_title_lbl:
			_cmd_sheet_title_lbl.text = "[커스텀] %s" % _player.fighter_name
		var sc: Dictionary = _player.style_cfg
		var ac: Dictionary = _player.accessory_cfg
		var acc_c: Color = ac.get("color", COL_PURPLE)
		var cc: Dictionary = _player.custom_lab_config
		var zc_e := CUSTOM_LAB.get_skill_entry("zc", str(cc.get("skill_zc", "zc_none")))
		var zx_e := CUSTOM_LAB.get_skill_entry("zx", str(cc.get("skill_zx", "zx_none")))
		var zxc_e := CUSTOM_LAB.get_skill_entry("zxc", str(cc.get("skill_zxc", "zxc_none")))
		rows = [
			{"key": "C · X", "move": str(sc.get("desc", "기본 콤보 · 브레이크")), "col": COL_TEXT},
			{"key": "X+C · F", "move": "가드/카운터 · 근접 잡기", "col": Color(0.55, 0.88, 1.0)},
			{"key": "Z+C", "move": "%s (%dMP)" % [str(zc_e.get("label", "기본 장풍")), int(zc_e.get("mp_cost", 10))], "col": COL_CYAN},
			{"key": "Z+X", "move": "%s (%dMP)" % [str(zx_e.get("label", "전진 강타")), int(zx_e.get("mp_cost", 20))], "col": COL_ORANGE},
			{"key": "Z+XC", "move": "%s (%dMP)" % [str(zxc_e.get("label", "기합 폭발")), int(zxc_e.get("mp_cost", 32))], "col": acc_c},
			{"key": "Z (꾹)", "move": "수동 록온 (오토에임 OFF)", "col": COL_GOLD},
		]
	elif _player.body_morph_id != "":
		var bmeta := BODY_MORPH.get_body_meta(_player.body_morph_id)
		var bw_id: String = _player.body_weapon_id if "body_weapon_id" in _player else BODY_MORPH.WEAPON_BARE
		var wmeta := BODY_MORPH.get_weapon_meta(bw_id)
		var w_short: String = str(wmeta.get("name", "맨손 타격"))
		var bcol: Color = bmeta.get("color", COL_CYAN) as Color
		# Same source as fighter_base release_charge_strong() (Heavy's X hold is the Jungwon full-charge swing, not the base slam)
		var cmv := JUNGWON_PROFILE.get_jungwon_charge_move(_player.body_morph_id, bw_id)
		var ch_lbl := str(cmv.get("label", "체형 D꾹!!"))
		if ch_lbl.contains("] "):
			ch_lbl = ch_lbl.split("] ", false, 1)[1]
		if _cmd_sheet_title_lbl:
			_cmd_sheet_title_lbl.text = "[%s × %s]" % [str(bmeta.get("name", "날렵이")), w_short]
		if _player.body_morph_id == BODY_MORPH.BODY_AGILE:
			rows = [
				{"key": "0MP 기본 콤보", "move": "C → X(서머솔트) → V → 공중 C·C → X(다운)", "col": COL_TEXT},
				{"key": "공중 XC (MP)", "move": "공중 어퍼컷! (적중 시 2차 V 추격 해금)", "col": COL_CYAN},
				{"key": "C → C → C", "move": "로우킥 → 미들킥 → 백스핀 하이킥(3타 다운)", "col": COL_GOLD},
				{"key": "X (꾹 · D꾹)", "move": ch_lbl, "col": COL_ORANGE},
				{"key": "피격 중 V·V", "move": "공중/바운드 능동 탈출 (-28 MP)", "col": bcol},
				{"key": "Z+C / Z+X", "move": "견제기 / 추적 기술 (MP · 잡기 없음)", "col": Color(0.76, 0.88, 1.0)},
			]
		elif _player.body_morph_id == BODY_MORPH.BODY_HEAVY:
			rows = [
				{"key": "0MP 기본 콤보", "move": "X(땅찍 바운드) → X(대지 분쇄 다운)", "col": COL_TEXT},
				{"key": "누운 상대 OTG", "move": "X / C3 / Z+X 땅찍기 추가타!", "col": COL_ORANGE},
				{"key": "X (꾹 · D꾹)", "move": ch_lbl, "col": COL_GOLD},
				{"key": "C → C → C", "move": "강타 → 강경직 → 대지 땅찍(3타 다운)", "col": COL_CRIMSON},
				{"key": "피격 중 V·V", "move": "공중/바운드 능동 탈출 (-28 MP)", "col": bcol},
				{"key": "Z+C / Z+X", "move": "핸드 클랩 충격파 / 대지 강타 OTG (MP)", "col": Color(0.76, 0.88, 1.0)},
			]
		else:
			rows = [
				{"key": "0MP 기본 콤보", "move": "C·C·X(1차바운드) → 대시C → X(다운)", "col": COL_TEXT},
				{"key": "대시 XC (고딜)", "move": "고숙련 대시 훅 2차 바운드! (20MP)", "col": COL_ORANGE},
				{"key": "Z+X (이지모드)", "move": "안정 록온 훅 2차 바운드! (20MP)", "col": COL_CYAN},
				{"key": "C → C → C", "move": "잽 → 스트레이트 → 도끼 강타(3타 다운)", "col": COL_GOLD},
				{"key": "피격 중 V·V", "move": "공중/바운드 능동 탈출 (-28 MP)", "col": bcol},
				{"key": "X (꾹 · D꾹)", "move": ch_lbl, "col": Color(0.76, 0.88, 1.0)},
			]
	else:
		var acc_name := str(_player.accessory_cfg.get("name", ""))
		var acc_univ := _universe_display_short(str(_player.accessory_cfg.get("universe", "")))
		if _cmd_sheet_title_lbl:
			_cmd_sheet_title_lbl.text = "[%s] %s" % [acc_univ, acc_name]
		rows = UIShonenTheme.parse_accessory_command_rows(_player.accessory_id, _player.style_cfg, _player.accessory_cfg)
	var count := mini(rows.size(), _cmd_sheet_rows_cache.size())
	for i in count:
		var r_data: Dictionary = rows[i]
		var r_ui: Dictionary = _cmd_sheet_rows_cache[i]
		var k_lbl: Label = r_ui["key_lbl"]
		var m_lbl: Label = r_ui["move_lbl"]
		var k_st: StyleBoxFlat = r_ui["key_style"]
		var row_col: Color = r_data["col"]
		k_lbl.text = str(r_data["key"])
		m_lbl.text = str(r_data["move"])
		m_lbl.add_theme_color_override("font_color", COL_TEXT if i < 2 else row_col.lightened(0.18))
		k_st.bg_color = Color(row_col.r * 0.34 + 0.07, row_col.g * 0.28 + 0.05, row_col.b * 0.24 + 0.06, 0.98)

func _process(delta: float) -> void:
	if _touch_pad != null:
		var want_pad := _touch_pad_enabled and _hud_layer != null and _hud_layer.visible and (not _has_any_modal_open())
		if want_pad != _touch_pad.visible:
			_sync_touch_pad_visibility()
		if _touch_pad.visible and is_instance_valid(_player) and ("_btns" in _touch_pad):
			var bdict: Dictionary = _touch_pad._btns
			if bdict.has("v"):
				var v_entry: Dictionary = bdict["v"]
				var can_vv := _player.can_combo_escape_now()
				var want_sub := "VV탈출!" if can_vv else "점프/추격"
				if str(v_entry.get("sub", "")) != want_sub:
					v_entry["sub"] = want_sub
					v_entry["color"] = Color(1.0, 0.80, 0.22, 0.96) if can_vv else Color(0.28, 0.94, 0.66, 0.92)
					_touch_pad.queue_redraw()
	if _lobby_toast_timer > 0.0:
		_lobby_toast_timer -= delta
		if _lobby_toast_timer <= 0.0 and _lobby_toast_panel != null:
			_lobby_toast_panel.visible = false

	if not _match_ended and _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	# Smooth fighting-game delayed damage trail bars (zero work / writes when HUD hidden or settled)
	if _hud_layer != null and _hud_layer.visible:
		var trail_spd := delta * 46.0
		if _p_hp_trail and _p_hp_bar:
			var pv := _p_hp_bar.value
			var ptv := _p_hp_trail.value
			if ptv > pv:
				_p_hp_trail.value = move_toward(ptv, pv, trail_spd)
			elif ptv != pv:
				_p_hp_trail.value = pv

		if _boss_hp_trail and _boss_hp_bar and _boss_panel and _boss_panel.visible:
			var bv := _boss_hp_bar.value
			var btv := _boss_hp_trail.value
			if btv > bv:
				_boss_hp_trail.value = move_toward(btv, bv, trail_spd * 1.4)
			elif btv != bv:
				_boss_hp_trail.value = bv

		if _boss_enrage_strip != null and _boss_enrage_strip.visible and _boss_enrage_style != null:
			_boss_enrage_pulse_t += delta * 14.0
			var pw := 0.5 + 0.5 * sin(_boss_enrage_pulse_t)
			_boss_enrage_style.border_color = COL_CRIMSON.lerp(COL_GOLD, pw)

		for i in _other_card_entries.size():
			var refs: Dictionary = _other_card_entries[i]
			var tr: ProgressBar = refs["hp_trail"]
			var hb: ProgressBar = refs["hp_bar"]
			var hv := hb.value
			var tv := tr.value
			if tv > hv:
				tr.value = move_toward(tv, hv, trail_spd)
			elif tv != hv:
				tr.value = hv

		if _combo_box != null and _combo_box.visible and _combo_pop_scale > 1.0:
			_combo_pop_scale = lerpf(_combo_pop_scale, 1.0, clampf(delta * 16.0, 0.0, 1.0))
			if absf(_combo_pop_scale - 1.0) < 0.005:
				_combo_pop_scale = 1.0
			var piv_tgt := Vector2(_combo_box.size.x, _combo_box.size.y * 0.5)
			if _combo_box.pivot_offset != piv_tgt:
				_combo_box.pivot_offset = piv_tgt
			_combo_box.scale = Vector2.ONE * _combo_pop_scale

		if _combo_milestone_timer > 0.0:
			_combo_milestone_timer -= delta
			if _combo_milestone_timer <= 0.0 and _combo_milestone_lbl:
				_combo_milestone_lbl.visible = false

		_refresh_combo_and_decay_telemetry()

	# Tick Shonen [Q] Awakening Slanted Cut-In (0.9s total: snap-in -> hold -> fade)
	if _cutin_timer > 0.0 and _cutin_root != null:
		_cutin_timer = maxf(0.0, _cutin_timer - delta)
		var elapsed := CUTIN_DURATION - _cutin_timer
		var norm := clampf(elapsed / CUTIN_DURATION, 0.0, 1.0)
		if _cutin_mat:
			_cutin_mat.set_shader_parameter("cutin_time", elapsed)
			var flash := maxf(0.0, 1.0 - elapsed / 0.14) * 0.78
			_cutin_mat.set_shader_parameter("flash_amt", flash)
			var open_v := clampf(elapsed / 0.08, 0.25, 1.0)
			if norm > 0.74:
				open_v = lerpf(1.0, 0.15, (norm - 0.74) / 0.26)
			_cutin_mat.set_shader_parameter("band_open", open_v)
		var fade_a := 1.0 if norm <= 0.70 else clampf(1.0 - (norm - 0.70) / 0.30, 0.0, 1.0)
		_cutin_root.modulate.a = fade_a
		if _cutin_timer <= 0.0:
			_cutin_root.visible = false
			_cutin_root.modulate.a = 1.0

	# Tick Arcade K.O.!! / FINISH!! Stamp Burst
	if _ko_timer > 0.0 and _ko_root != null:
		_ko_timer = maxf(0.0, _ko_timer - delta)
		var elapsed := _ko_duration - _ko_timer
		var norm := clampf(elapsed / maxf(_ko_duration, 0.01), 0.0, 1.0)
		var burst_sc := lerpf(1.45, 1.0, clampf(elapsed / 0.14, 0.0, 1.0))
		if _ko_burst_mat:
			_ko_burst_mat.set_shader_parameter("burst_time", elapsed)
			_ko_burst_mat.set_shader_parameter("burst_scale", burst_sc)
		var ko_a := 1.0 if norm <= 0.74 else clampf(1.0 - (norm - 0.74) / 0.26, 0.0, 1.0)
		_ko_root.modulate.a = ko_a
		if _ko_timer <= 0.0:
			_ko_root.visible = false
			_ko_root.modulate.a = 1.0

	# Animate live 3D Character Turnaround Pedestals ONLY when visible & non-headless
	if DisplayServer.get_name() != "headless":
		var arch := _player.get_weapon_archetype() if is_instance_valid(_player) else "fist"
		if _lobby_overlay != null and _lobby_overlay.visible and not _lobby_preview.is_empty() and bool(_lobby_preview.get("ready", false)):
			var lpiv: Node3D = _lobby_preview["pivot"]
			var lrig: SDCharacterRig = _lobby_preview["rig"]
			if not bool(_lobby_preview.get("dragging", false)):
				lpiv.rotation.y += delta * 0.42
			lrig.update_pose(delta, 0, true, 0.0, "", "", 0.0, arch)
		if _myroom_overlay != null and _myroom_overlay.visible and not _myroom_preview.is_empty() and bool(_myroom_preview.get("ready", false)):
			var mpiv: Node3D = _myroom_preview["pivot"]
			var mrig: SDCharacterRig = _myroom_preview["rig"]
			if not bool(_myroom_preview.get("dragging", false)):
				mpiv.rotation.y += delta * 0.34
			mrig.update_pose(delta, 0, true, 0.0, "", "", 0.0, arch)
		if _custom_lab_overlay != null and _custom_lab_overlay.visible and not _custom_lab_preview.is_empty() and bool(_custom_lab_preview.get("ready", false)):
			var cpiv: Node3D = _custom_lab_preview["pivot"]
			var crig: SDCharacterRig = _custom_lab_preview["rig"]
			if not bool(_custom_lab_preview.get("dragging", false)):
				cpiv.rotation.y += delta * 0.34
			var c_arch := CUSTOM_LAB.get_weapon_archetype(_custom_lab_cfg)
			crig.update_pose(delta, 0, true, 0.0, "", "", 0.0, c_arch)
		if _emote_shop_overlay != null and _emote_shop_overlay.visible:
			_tick_emote_shop_preview(delta)
		if _room_overlay != null and _room_overlay.visible and not _room_3d_stage.is_empty():
			var r_slots: Array = _room_3d_stage.get("slots", [])
			var drag_i: int = int(_room_3d_stage.get("drag_slot", -1))
			for idx in r_slots.size():
				var sl: Dictionary = r_slots[idx]
				if not bool(sl.get("ready", false)):
					continue
				var s_rig: SDCharacterRig = sl.get("rig", null)
				if s_rig != null and s_rig.visible:
					var rpiv: Node3D = sl["rig_pivot"]
					if drag_i != idx:
						var target_yaw: float = float(sl.get("base_yaw", 0.0)) + sin(Time.get_ticks_msec() * 0.0014 + float(idx) * 1.1) * 0.06
						rpiv.rotation.y = lerp_angle(rpiv.rotation.y, target_yaw, clampf(delta * 2.2, 0.0, 1.0))
					s_rig.update_pose(delta, 0, true, 0.0, "", "", 0.0, str(sl.get("arch", "fist")))

func show_event_banner(text: String, duration: float = 1.5, color: Color = COL_GOLD) -> void:
	if _match_ended:
		return
	var upper := text.to_upper()
	if upper.contains("JUST") or text.contains("저스트"):
		return
	if upper.contains("K.O") or upper.contains("RING OUT") or upper.contains("FINISH") or text.contains("격파"):
		var stamp := "RING OUT!!" if upper.contains("RING OUT") else ("FINISH!!" if upper.contains("FINISH") else "K.O.!!")
		show_ko_stamp(stamp, color if color != COL_GOLD else COL_CRIMSON, text, minf(duration, 1.35))
		return
	_banner_lbl.text = text
	_banner_lbl.add_theme_color_override("font_color", color)
	_banner_lbl.add_theme_font_size_override("font_size", 26)
	_banner_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(color, 10, 18, 9))
	if _banner_center_box:
		var top_y := 252.0 if (_boss_enrage_strip != null and _boss_enrage_strip.visible) else 178.0
		_banner_center_box.anchor_left = 0.0
		_banner_center_box.anchor_right = 1.0
		_banner_center_box.anchor_top = 0.0
		_banner_center_box.anchor_bottom = 0.0
		_banner_center_box.offset_left = 0.0
		_banner_center_box.offset_right = 0.0
		_banner_center_box.offset_top = top_y
		_banner_center_box.offset_bottom = top_y + 62.0
	_sub_banner_lbl.visible = false
	_result_btn_row.visible = false
	_banner_panel.visible = true
	_banner_timer = duration

func show_match_result(player_won: bool) -> void:
	show_match_result_custom("YOU WIN!" if player_won else "YOU LOSE!", player_won)

func show_match_result_custom(title: String, player_won: bool, reward_subtitle: String = "") -> void:
	_match_ended = true
	_banner_timer = 0.0
	if _banner_center_box:
		_banner_center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner_lbl.add_theme_font_size_override("font_size", 44)
	_banner_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(COL_GOLD, 12, 24, 18))
	_banner_lbl.text = title
	_banner_lbl.add_theme_color_override("font_color", COL_GREEN if player_won else COL_CRIMSON)
	var is_guest_online := (_main != null and _main.net != null and _main.net.is_online() and not _main.net.is_host())
	var base_sub := "방장이 재경기를 시작하거나 대기방으로 이동할 때까지 대기하세요" if is_guest_online else "R 키로 즉시 재경기하거나 아래 버튼을 선택하세요"
	if reward_subtitle != "":
		_sub_banner_lbl.text = "%s\n%s" % [reward_subtitle, base_sub]
	else:
		_sub_banner_lbl.text = base_sub
	_sub_banner_lbl.visible = true
	_result_btn_row.visible = true
	_banner_panel.visible = true
	show_ko_stamp("FINISH!!" if player_won else "K.O.!!", COL_GOLD if player_won else COL_CRIMSON, title, 1.15)

func reset_banners() -> void:
	_match_ended = false
	_banner_timer = 0.0
	_banner_panel.visible = false
	_sub_banner_lbl.visible = false
	_result_btn_row.visible = false
	if _pve_buff_overlay:
		_pve_buff_overlay.visible = false
	if _pve_result_overlay:
		_pve_result_overlay.visible = false
	if _pve_res_anim_tween != null and _pve_res_anim_tween.is_valid():
		_pve_res_anim_tween.kill()
		_pve_res_anim_tween = null
	if _my_page_panel != null and _my_page_panel.get_preview_viewport() != null:
		_my_page_panel.get_preview_viewport().set_preview_active(false)
	if _boss_enrage_strip:
		_boss_enrage_strip.visible = false
	_hud_cache_boss_enrage_vis = 0
	_sync_preview_viewports()
	_cutin_timer = 0.0
	if _cutin_root:
		_cutin_root.visible = false
		_cutin_root.modulate.a = 1.0
	_ko_timer = 0.0
	if _ko_root:
		_ko_root.visible = false
		_ko_root.modulate.a = 1.0
	_combo_milestone_timer = 0.0
	_last_combo_count = 0
	if _combo_milestone_lbl:
		_combo_milestone_lbl.visible = false
	_refresh_hud()

func _get_player_nickname() -> String:
	if _net_name_edit != null:
		var n := _net_name_edit.text.strip_edges()
		if n != "":
			return n
	return "플레이어"

func _format_player_hud_name(fighter_name: String, acc_name: String) -> String:
	var f_clean := fighter_name.strip_edges()
	var a_clean := acc_name.strip_edges()
	var nick := _get_player_nickname()
	if _main != null and _main.is_online_match and nick != "" and nick != "플레이어" and nick != a_clean:
		return "%s · %s" % [nick, a_clean] if a_clean != "" else nick
	if f_clean != "" and f_clean != a_clean and not (f_clean in ["Fighter", "격투가", "스파이", "에스퍼", "검사", "근접", "기동", "마도", "검객", "용병"]):
		return "%s · %s" % [f_clean, a_clean] if a_clean != "" else f_clean
	if nick != "" and nick != "플레이어" and nick != a_clean:
		return "%s · %s" % [nick, a_clean] if a_clean != "" else nick
	return "1P · %s" % a_clean if a_clean != "" else "1P · 파이터"

func _short_stage_name(stage: ArenaBuilder.StageId) -> String:
	match stage:
		ArenaBuilder.StageId.CLOSED_ARENA:
			return "결계 격투장 (벽꽝)"
		ArenaBuilder.StageId.ROOFTOP_RING:
			return "네온 타워 옥상"
		_:
			return "천공 콜로세움"

func _rebuild_other_cards() -> void:
	if _others_container == null:
		return
	for c in _others_container.get_children():
		_others_container.remove_child(c)
		c.queue_free()
	_other_cards.clear()
	_other_card_entries.clear()

	for f in _fighters:
		if f == _player or not is_instance_valid(f):
			continue
		if f == _boss_fighter:
			continue
		var is_ally := (is_instance_valid(_player) and _player.is_allied_with(f))
		var accent := COL_CYAN if is_ally else COL_CRIMSON

		var card := _make_hud_panel(accent, true)
		card.custom_minimum_size = Vector2(256, 0)
		_others_container.add_child(card)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)

		var stock_lbl := Label.new()
		stock_lbl.add_theme_font_size_override("font_size", 12)
		stock_lbl.add_theme_color_override("font_color", accent)
		top.add_child(stock_lbl)

		var title_lbl := Label.new()
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.clip_text = true
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", COL_TEXT)
		top.add_child(title_lbl)

		var hp_row := _make_arcade_hp_row(accent, 14, true, true)
		v.add_child(hp_row["container"])

		var gd_row := _make_slim_bar_row("GD", COL_CYAN, 7, false, 24, true)
		v.add_child(gd_row["container"])

		var entry := {
			"fighter": f,
			"title": title_lbl,
			"hp_bar": hp_row["bar"],
			"hp_trail": hp_row["trail"],
			"hp_lbl": hp_row["val"],
			"gd_bar": gd_row["bar"],
			"gd_fill": gd_row["fill"],
			"stocks_lbl": stock_lbl,
			"c_name": "",
			"c_hp_f": -1.0,
			"c_mhp_f": -1.0,
			"c_hp_i": -1,
			"c_mhp_i": -1,
			"c_gd_f": -1.0,
			"c_mgd_f": -1.0,
			"c_gd_pct": -1,
			"c_stocks": -999,
			"c_max_s": -999,
			"c_hq": -1,
		}
		_other_cards[f] = entry
		_other_card_entries.append(entry)

func _read_player_float(prop: String, fallback: float = 0.0) -> float:
	if not is_instance_valid(_player):
		return fallback
	var v: Variant = _player.get(prop)
	return float(v) if v != null else fallback

func _read_player_int(prop: String, fallback: int = 0) -> int:
	if not is_instance_valid(_player):
		return fallback
	var v: Variant = _player.get(prop)
	return int(v) if v != null else fallback

func _read_player_bool(prop: String, fallback: bool = false) -> bool:
	if not is_instance_valid(_player):
		return fallback
	var v: Variant = _player.get(prop)
	return bool(v) if v != null else fallback

func _refresh_combo_and_decay_telemetry() -> void:
	if _hud_layer != null and not _hud_layer.visible:
		return
	if _p_mp_decay_chip:
		_p_mp_decay_chip.visible = false

	var show_lab := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING and not _main.is_tutorial_active())
	var lab_i := 1 if show_lab else 0
	if lab_i != _hud_cache_combo_lab_vis:
		_hud_cache_combo_lab_vis = lab_i
		if _training_combo_panel:
			_training_combo_panel.visible = show_lab

	var c_dmg := _read_player_float("combo_total_damage", 0.0)
	var c_max := _read_player_float("combo_max_damage", 0.0)
	var st_f := _read_player_int("last_move_startup_f", 0)
	var rec_f := _read_player_int("last_move_recovery_f", 0)

	var dmg_tenths := int(round(maxf(0.0, c_dmg) * 10.0))
	var max_tenths := int(round(maxf(0.0, c_max) * 10.0))

	if dmg_tenths != _hud_cache_combo_dmg_tenths:
		_hud_cache_combo_dmg_tenths = dmg_tenths
		if _training_combo_dmg_lbl:
			_training_combo_dmg_lbl.text = "누적 대미지: %.1f" % (float(dmg_tenths) * 0.1)
			_training_combo_dmg_lbl.add_theme_color_override("font_color", COL_CYAN.lightened(0.28) if dmg_tenths > 0 else COL_TEXT)
		if _combo_dmg_lbl:
			_combo_dmg_lbl.visible = (dmg_tenths > 0)
			if dmg_tenths > 0:
				_combo_dmg_lbl.text = "%.1f DMG" % (float(dmg_tenths) * 0.1)

	if max_tenths != _hud_cache_combo_max_tenths:
		_hud_cache_combo_max_tenths = max_tenths
		if _training_combo_max_lbl:
			_training_combo_max_lbl.text = "최고 기록: %.1f" % (float(max_tenths) * 0.1)

	# CEO/JW directive: completely disable/hide JUST! / JUST CANCEL popup & counter UI
	if _training_combo_just_panel != null and _training_combo_just_panel.visible:
		_training_combo_just_panel.visible = false
	if _training_combo_just_lbl != null and _training_combo_just_lbl.text != "":
		_training_combo_just_lbl.text = ""
	if _combo_just_badge != null and _combo_just_badge.visible:
		_combo_just_badge.visible = false
	if _combo_just_lbl != null and _combo_just_lbl.text != "":
		_combo_just_lbl.text = ""
	_hud_cache_combo_just_cnt = 0
	_hud_cache_combo_just_act = 0

	if st_f != _hud_cache_combo_st_f or rec_f != _hud_cache_combo_rec_f:
		_hud_cache_combo_st_f = st_f
		_hud_cache_combo_rec_f = rec_f
		if _training_combo_frame_lbl:
			if st_f > 0 or rec_f > 0:
				_training_combo_frame_lbl.text = "발생 %dF · 후딜 %dF" % [st_f, rec_f]
				_training_combo_frame_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
			else:
				_training_combo_frame_lbl.text = "발생 --F · 후딜 --F"
				_training_combo_frame_lbl.add_theme_color_override("font_color", COL_SUBTEXT)

func _refresh_hud() -> void:
	var hud_visible := (_hud_layer == null or _hud_layer.visible)
	if is_instance_valid(_player):
		var style_changed := (int(_player.style_id) != _last_p_style_id)
		var acc_changed := (int(_player.accessory_id) != _last_p_acc_id)
		var bm_now: String = _player.body_morph_id if "body_morph_id" in _player else ""
		var body_changed := (bm_now != _last_p_body_morph)
		var custom_sig_now := ""
		if _player.custom_lab_active:
			var cc: Dictionary = _player.custom_lab_config
			custom_sig_now = "CL:%s:%s:%s:%s:%s:%s:%s:%s:%s" % [
				str(cc.get("body_type", "")), str(cc.get("face_id", "")), str(cc.get("head_id", "")),
				str(cc.get("top_id", "")), str(cc.get("bottom_id", "")), str(cc.get("weapon_id", "")),
				str(cc.get("skill_zc", "")), str(cc.get("skill_zx", "")), str(cc.get("skill_zxc", ""))
			]
		var custom_changed := (custom_sig_now != _last_p_custom_sig)
		var bw_now: String = _player.body_weapon_id if "body_weapon_id" in _player else BODY_MORPH.WEAPON_BARE
		var weapon_changed := (bw_now != _last_p_body_weapon)
		var awk_stage_now: int = _player.awakening_stage if "awakening_stage" in _player else (1 if _player.is_awakened else 0)
		var awk_changed := (_player.is_awakened != _last_p_awakened) or (awk_stage_now != _last_p_awakening_stage)
		if _player.is_awakened and (not _last_p_awakened or awk_stage_now > _last_p_awakening_stage):
			if _hud_layer != null and _hud_layer.visible:
				if _player.body_morph_id != "":
					var bm_aw := BODY_MORPH.get_body_meta(_player.body_morph_id)
					var aw_t_bm := str(_player.style_cfg.get("awk_title", "체형 각성!!"))
					var aw_c_bm: Color = _player.style_cfg.get("awk_color", bm_aw.get("color", COL_GOLD)) as Color
					show_awakening_cutin(aw_t_bm, aw_c_bm, "[%s] %s" % [str(bm_aw.get("role", "3체형")), str(bm_aw.get("name", "파이터"))])
				else:
					var acc_name_c: String = str(_player.accessory_cfg.get("name", ""))
					var role_c: String = "LAB" if _player.custom_lab_active else CharacterStyleData.get_mercenary_role_badge(int(_player.accessory_id))
					var aw_info := CharacterStyleData.get_awakening_info(_player.accessory_id)
					var aw_title := str(aw_info.get("title", "각성 발동!!"))
					var aw_col: Color = _player.accessory_cfg.get("color", COL_GOLD) if _player.custom_lab_active else aw_info.get("color", COL_GOLD)
					if awk_stage_now >= 2 and _player.accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO and not _player.custom_lab_active:
						aw_title = "2단계 각성 · 청룡 인수형!!"
						aw_col = Color(0.68, 0.24, 1.0)
					show_awakening_cutin(aw_title, aw_col, "[%s] %s" % [role_c, acc_name_c])

		if style_changed or acc_changed or body_changed or custom_changed or weapon_changed:
			var acc_name: String = str(_player.accessory_cfg.get("name", ""))
			var acc_col: Color = _player.accessory_cfg.get("color", COL_GOLD)
			if _player.custom_lab_active:
				_p_name_lbl.text = _player.fighter_name
				_p_acc_chip.text = str(_player.accessory_cfg.get("desc", "커스텀 연구실 · 노장비"))
			elif _player.body_morph_id != "":
				var bmeta_hud := BODY_MORPH.get_body_meta(_player.body_morph_id)
				var wmeta_hud := BODY_MORPH.get_weapon_meta(bw_now)
				_p_name_lbl.text = _format_player_hud_name(_player.fighter_name, str(bmeta_hud.get("name", acc_name)))
				_p_acc_chip.text = "[%s × %s]" % [str(bmeta_hud.get("name", "체형")), str(wmeta_hud.get("name", "맨손 타격"))]
			else:
				var fb_meta := _get_elite_hero_meta(int(_player.accessory_id))
				var wmeta_fb := BODY_MORPH.get_weapon_meta(bw_now)
				_p_name_lbl.text = _format_player_hud_name(_player.fighter_name, str(fb_meta.get("name", "평범이")))
				_p_acc_chip.text = "[%s × %s]" % [str(fb_meta.get("name", "평범이")), str(wmeta_fb.get("name", "맨손 타격"))]
			_p_acc_chip.add_theme_color_override("font_color", acc_col.lightened(0.28))
			if _p_badge_panel:
				if _p_badge_style == null:
					_p_badge_style = StyleBoxFlat.new()
					_p_badge_style.border_color = UIShonenTheme.COL_INK_PURE
					_p_badge_style.set_border_width_all(3)
					_p_badge_style.set_corner_radius_all(2)
					_p_badge_style.skew = Vector2(-0.16, 0.0)
					_p_badge_style.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
					_p_badge_style.shadow_size = 2
					_p_badge_style.shadow_offset = Vector2(2, 2)
					_p_badge_panel.add_theme_stylebox_override("panel", _p_badge_style)
				_p_badge_style.bg_color = acc_col.darkened(0.12)
			if _p_badge_lbl:
				if _player.custom_lab_active:
					_p_badge_lbl.text = "LAB"
				elif _player.body_morph_id == BODY_MORPH.BODY_AGILE:
					_p_badge_lbl.text = "날"
				elif _player.body_morph_id == BODY_MORPH.BODY_BALANCED:
					_p_badge_lbl.text = "평"
				elif _player.body_morph_id == BODY_MORPH.BODY_HEAVY:
					_p_badge_lbl.text = "뚱"
				else:
					var rb: String = CharacterStyleData.get_mercenary_role_badge(int(_player.accessory_id))
					_p_badge_lbl.text = rb.substr(0, 1)

		if hud_visible:
			var p_mhp := _player.max_hp
			var p_hp := _player.hp
			if p_mhp != _hud_cache_p_mhp_f:
				_hud_cache_p_mhp_f = p_mhp
				_p_hp_bar.max_value = p_mhp
				_p_hp_trail.max_value = p_mhp
			if p_hp != _hud_cache_p_hp_f:
				_hud_cache_p_hp_f = p_hp
				_p_hp_bar.value = p_hp
			var p_hp_i := int(ceil(p_hp))
			var p_mhp_i := int(p_mhp)
			if p_hp_i != _hud_cache_p_hp_i or p_mhp_i != _hud_cache_p_mhp_i:
				_hud_cache_p_hp_i = p_hp_i
				_hud_cache_p_mhp_i = p_mhp_i
				_p_hp_val_lbl.text = "%d / %d" % [p_hp_i, p_mhp_i]

			var p_mmp := _player.max_mp
			var p_mp := _player.mp
			if p_mmp != _hud_cache_p_mmp_f:
				_hud_cache_p_mmp_f = p_mmp
				_p_mp_bar.max_value = p_mmp
			if p_mp != _hud_cache_p_mp_f:
				_hud_cache_p_mp_f = p_mp
				_p_mp_bar.value = p_mp
			var sp_ready := p_mp >= float(_player.accessory_cfg.get("mp_cost", 25.0))
			var sp_ready_i := 1 if sp_ready else 0
			var p_mp_i := int(floor(p_mp))
			if p_mp_i != _hud_cache_p_mp_i or sp_ready_i != _hud_cache_p_sp_ready:
				_hud_cache_p_mp_i = p_mp_i
				_p_mp_val_lbl.text = "%d%s" % [p_mp_i, " MAX" if sp_ready else ""]
			if sp_ready_i != _hud_cache_p_sp_ready:
				_hud_cache_p_sp_ready = sp_ready_i
				if _p_mp_fill:
					_p_mp_fill.bg_color = Color(0.24, 0.78, 0.98) if sp_ready else Color(0.22, 0.42, 0.72)

			var p_mgd := _player.max_guard_hp
			var p_gd := _player.guard_hp
			if p_mgd != _hud_cache_p_mgd_f:
				_hud_cache_p_mgd_f = p_mgd
				_p_gd_bar.max_value = p_mgd
			if p_gd != _hud_cache_p_gd_f or p_mgd != _hud_cache_p_mgd_f:
				_hud_cache_p_gd_f = p_gd
				_p_gd_bar.value = p_gd
				var p_gd_ratio := clampf(p_gd / maxf(p_mgd, 1.0), 0.0, 1.0)
				var gd_pct := int(round(p_gd_ratio * 100.0))
				if gd_pct != _hud_cache_p_gd_pct:
					_hud_cache_p_gd_pct = gd_pct
					_p_gd_val_lbl.text = "%d%%" % gd_pct
					_p_gd_fill.bg_color = _guard_color(p_gd_ratio)

			var hide_awk_hud := (_player.body_morph_id != "" or _player.custom_lab_active)
			if _p_awk_row:
				_p_awk_row.visible = not hide_awk_hud
			if _p_awk_bar and not hide_awk_hud:
				var awk_max := _player.max_awakening_gauge
				if awk_max != _hud_cache_p_awk_max:
					_hud_cache_p_awk_max = awk_max
					_p_awk_bar.max_value = awk_max
				var awk_mode := 2 if _player.is_awakened else (1 if _player.awakening_gauge >= awk_max else 0)
				var awk_bar_val := 0.0
				var awk_disp_val := 0
				if awk_mode == 2:
					var t_clamp := maxf(_player.awakening_timer, 0.0)
					awk_bar_val = clampf((t_clamp / maxf(FighterBase.AWAKENING_DURATION, 0.01)) * awk_max, 0.0, awk_max)
					awk_disp_val = int(round(t_clamp * 10.0))
				elif awk_mode == 1:
					awk_bar_val = awk_max
					awk_disp_val = 100
				else:
					awk_bar_val = _player.awakening_gauge
					awk_disp_val = int(floor(_player.awakening_gauge))
				if awk_bar_val != _hud_cache_p_awk_bar_val:
					_hud_cache_p_awk_bar_val = awk_bar_val
					_p_awk_bar.value = awk_bar_val
				if awk_mode != _hud_cache_p_awk_mode or awk_disp_val != _hud_cache_p_awk_val:
					_hud_cache_p_awk_val = awk_disp_val
					if awk_mode == 2:
						_p_awk_val_lbl.text = "각성 %.1fs" % maxf(_player.awakening_timer, 0.0)
					elif awk_mode == 1:
						_p_awk_val_lbl.text = "[Q] READY!"
					else:
						_p_awk_val_lbl.text = "%d%%" % awk_disp_val
				if awk_mode != _hud_cache_p_awk_mode:
					_hud_cache_p_awk_mode = awk_mode
					if awk_mode == 2:
						_p_awk_fill.bg_color = Color(1.0, 0.78, 0.18)
					elif awk_mode == 1:
						_p_awk_fill.bg_color = Color(1.0, 0.56, 0.14)
					else:
						_p_awk_fill.bg_color = Color(0.86, 0.42, 0.14)
			if _p_awk_btn:
				var awk_btn_vis := 1 if (not hide_awk_hud and not _player.is_awakened and _player.awakening_gauge >= _player.max_awakening_gauge) else 0
				if awk_btn_vis != _hud_cache_p_awk_btn_vis:
					_hud_cache_p_awk_btn_vis = awk_btn_vis
					_p_awk_btn.visible = (awk_btn_vis == 1)

			var is_hq := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING)
			var hq_i := 1 if is_hq else 0
			var max_p_stocks := _main.match_stocks if _main else 3
			if hq_i != _hud_cache_p_hq or _player.stocks != _hud_cache_p_stocks or max_p_stocks != _hud_cache_p_max_stocks:
				_hud_cache_p_hq = hq_i
				_hud_cache_p_stocks = _player.stocks
				_hud_cache_p_max_stocks = max_p_stocks
				_p_stocks_lbl.text = "∞" if is_hq else _format_stocks(_player.stocks, max_p_stocks)

			var it_type: int = int(_player.held_item_type)
			var it_dur: int = int(_player.held_item_durability)
			if it_type != _hud_cache_p_item_type or it_dur != _hud_cache_p_item_dur:
				_hud_cache_p_item_type = it_type
				_hud_cache_p_item_dur = it_dur
				if it_type == FieldItem.ItemType.POWER_BAT:
					_p_item_lbl.text = "장착 아이템: 파워 배트 (%d회)" % it_dur
					_p_item_chip.visible = true
				elif it_type == FieldItem.ItemType.BOMB:
					_p_item_lbl.text = "장착 아이템: 폭탄 (C/X 투척)"
					_p_item_chip.visible = true
				else:
					_p_item_chip.visible = false

			if _p_pve_chip and _p_pve_lbl:
				var is_pve_now := (_main != null and (_main.current_mode in [MainGame.GameMode.CHALLENGE, MainGame.GameMode.TOWER, MainGame.GameMode.RAID]))
				var pve_act_i := 1 if (is_pve_now and _main.pve != null) else 0
				if pve_act_i == 1:
					var mods := _main.pve.get_aggregated_modifiers()
					var enh_lv := 0
					var sh_i := int(ceil(_player.pve_shield_hp)) if "pve_shield_hp" in _player else 0
					var b_cnt := int(mods.get("buff_count", 0))
					var atk_m := float(mods.get("atk_mult", 1.0)) * (_player.pve_atk_mult if "pve_atk_mult" in _player else 1.0)
					var atk_x100 := int(round(atk_m * 100.0))
					if pve_act_i != _hud_cache_p_pve_active or enh_lv != _hud_cache_p_pve_enh or sh_i != _hud_cache_p_pve_sh or b_cnt != _hud_cache_p_pve_bcnt or atk_x100 != _hud_cache_p_pve_atkx100:
						_hud_cache_p_pve_active = pve_act_i
						_hud_cache_p_pve_enh = enh_lv
						_hud_cache_p_pve_sh = sh_i
						_hud_cache_p_pve_bcnt = b_cnt
						_hud_cache_p_pve_atkx100 = atk_x100
						var parts: Array[String] = []
						if sh_i > 0:
							parts.append("실드 %d" % sh_i)
						if b_cnt > 0:
							parts.append("버프 %d종" % b_cnt)
						if atk_m > 1.01:
							parts.append("ATK×%.2f" % atk_m)
						_p_pve_chip.visible = not parts.is_empty()
						if _p_pve_chip.visible:
							_p_pve_lbl.text = "PVE | " + " · ".join(parts)
				elif _hud_cache_p_pve_active != 0:
					_hud_cache_p_pve_active = 0
					_p_pve_chip.visible = false

			_refresh_combo_and_decay_telemetry()

		if style_changed or acc_changed or body_changed or custom_changed or awk_changed or weapon_changed:
			_last_p_style_id = int(_player.style_id)
			_last_p_acc_id = int(_player.accessory_id)
			_last_p_body_morph = bm_now
			_last_p_custom_sig = custom_sig_now
			_last_p_body_weapon = bw_now
			_last_p_awakened = _player.is_awakened
			_last_p_awakening_stage = awk_stage_now
			_refresh_command_sheet()

			for a_id in _quick_acc_btns.keys():
				var hmeta_q := _get_elite_hero_meta(int(a_id))
				var q_col: Color = hmeta_q.get("color", COL_GOLD) as Color
				_style_dock_btn(_quick_acc_btns[a_id], a_id == _player.accessory_id, q_col)
			for w_id_q in _quick_weapon_btns.keys():
				var wm_q := BODY_MORPH.get_weapon_meta(str(w_id_q))
				var qw_col: Color = wm_q.get("color", COL_GOLD) as Color
				_style_dock_btn(_quick_weapon_btns[w_id_q], str(w_id_q) == bw_now, qw_col)

			_lobby_dirty = true
			_room_dirty = true
			_myroom_dirty = true
			if _lobby_overlay != null and _lobby_overlay.visible:
				_refresh_lobby_loadout_display()
			if _room_overlay != null and _room_overlay.visible:
				_refresh_room_overlay()
			if _myroom_overlay != null and _myroom_overlay.visible:
				_sync_preview_rig(_myroom_preview)

	if not hud_visible:
		return

	if is_instance_valid(_boss_fighter) and _boss_panel and _boss_panel.visible:
		refresh_pve_boss_hud()

	var max_s := _main.match_stocks if _main else 3
	var hq_flag := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING)
	var hq_int := 1 if hq_flag else 0
	for i in _other_card_entries.size():
		var refs: Dictionary = _other_card_entries[i]
		var f: FighterBase = refs["fighter"]
		if not is_instance_valid(f):
			continue
		if refs["c_name"] != f.fighter_name:
			refs["c_name"] = f.fighter_name
			refs["title"].text = f.fighter_name
		var f_mhp := f.max_hp
		var f_hp := f.hp
		if refs["c_mhp_f"] != f_mhp:
			refs["c_mhp_f"] = f_mhp
			refs["hp_bar"].max_value = f_mhp
			refs["hp_trail"].max_value = f_mhp
		if refs["c_hp_f"] != f_hp:
			refs["c_hp_f"] = f_hp
			refs["hp_bar"].value = f_hp
		var f_hp_i := int(ceil(f_hp))
		var f_mhp_i := int(f_mhp)
		if refs["c_hp_i"] != f_hp_i or refs["c_mhp_i"] != f_mhp_i:
			refs["c_hp_i"] = f_hp_i
			refs["c_mhp_i"] = f_mhp_i
			refs["hp_lbl"].text = "%d/%d" % [f_hp_i, f_mhp_i]
		var f_mgd := f.max_guard_hp
		var f_gd := f.guard_hp
		if refs["c_mgd_f"] != f_mgd:
			refs["c_mgd_f"] = f_mgd
			refs["gd_bar"].max_value = f_mgd
		if refs["c_gd_f"] != f_gd or refs["c_mgd_f"] != f_mgd:
			refs["c_gd_f"] = f_gd
			refs["gd_bar"].value = f_gd
			var f_gd_ratio := clampf(f_gd / maxf(f_mgd, 1.0), 0.0, 1.0)
			var f_gd_pct := int(round(f_gd_ratio * 100.0))
			if refs["c_gd_pct"] != f_gd_pct:
				refs["c_gd_pct"] = f_gd_pct
				refs["gd_fill"].bg_color = _guard_color(f_gd_ratio)
		if refs["c_hq"] != hq_int or refs["c_stocks"] != f.stocks or refs["c_max_s"] != max_s:
			refs["c_hq"] = hq_int
			refs["c_stocks"] = f.stocks
			refs["c_max_s"] = max_s
			refs["stocks_lbl"].text = "∞" if hq_flag else _format_stocks(f.stocks, max_s)

func refresh_pve_boss_hud() -> void:
	if _boss_panel == null:
		return
	var has_boss := is_instance_valid(_boss_fighter) and not _boss_fighter.is_dead_or_respawning
	if not has_boss:
		if _hud_cache_boss_vis != 0:
			_hud_cache_boss_vis = 0
			_boss_panel.visible = false
		if _boss_enrage_strip and _hud_cache_boss_enrage_vis != 0:
			_hud_cache_boss_enrage_vis = 0
			_boss_enrage_strip.visible = false
		return
	if _hud_cache_boss_vis != 1:
		_hud_cache_boss_vis = 1
		_boss_panel.visible = true
	var b_id := _boss_fighter.get_instance_id()
	if b_id != _hud_cache_boss_id:
		_hud_cache_boss_id = b_id
		_hud_cache_boss_hp_f = -1.0
		_hud_cache_boss_mhp_f = -1.0
		_hud_cache_boss_hp_i = -1
		_hud_cache_boss_mhp_i = -1
		_hud_cache_boss_phase = ""
		_hud_cache_boss_st_vis = -1
		_hud_cache_boss_st_mode = -1
		_hud_cache_boss_enrage_vis = -1
		_hud_cache_boss_enrage_pct = -1
		_hud_cache_boss_enrage_tenths = -1
	var b_mhp := _boss_fighter.max_hp
	var b_hp := _boss_fighter.hp
	if b_mhp != _hud_cache_boss_mhp_f:
		_hud_cache_boss_mhp_f = b_mhp
		_boss_hp_bar.max_value = b_mhp
		_boss_hp_trail.max_value = b_mhp
	if b_hp != _hud_cache_boss_hp_f:
		_hud_cache_boss_hp_f = b_hp
		_boss_hp_bar.value = b_hp
	var b_hp_i := int(ceil(b_hp))
	var b_mhp_i := int(b_mhp)
	if b_hp_i != _hud_cache_boss_hp_i or b_mhp_i != _hud_cache_boss_mhp_i:
		_hud_cache_boss_hp_i = b_hp_i
		_hud_cache_boss_mhp_i = b_mhp_i
		_boss_hp_lbl.text = "%d / %d" % [b_hp_i, b_mhp_i]

	var bstate: Dictionary = _main.pve.get_boss_state() if (_main and _main.pve) else {}
	var has_pve_boss := (not bstate.is_empty() and str(bstate.get("id", "")) != "")
	var pve_b_i := 1 if has_pve_boss else 0
	if _boss_phase_lbl:
		if has_pve_boss:
			var ph_key := "G" if bool(bstate.get("is_staggered", false)) else ("I" if bool(bstate.get("is_invulnerable", false)) else ("2" if bool(bstate.get("is_phase2", false)) else "1"))
			if _hud_cache_boss_st_vis != pve_b_i:
				_boss_phase_lbl.visible = true
			if ph_key != _hud_cache_boss_phase:
				_hud_cache_boss_phase = ph_key
				if ph_key == "G":
					_boss_phase_lbl.text = "GROGGY!! ×1.65"
					_boss_phase_lbl.add_theme_color_override("font_color", COL_GOLD)
				elif ph_key == "I":
					_boss_phase_lbl.text = "ENRAGE 예고!"
					_boss_phase_lbl.add_theme_color_override("font_color", COL_GOLD)
				elif ph_key == "2":
					_boss_phase_lbl.text = "PHASE 2 · 광폭화"
					_boss_phase_lbl.add_theme_color_override("font_color", COL_CRIMSON.lightened(0.25))
				else:
					_boss_phase_lbl.text = "PHASE 1"
					_boss_phase_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
		elif _hud_cache_boss_st_vis != pve_b_i:
			_boss_phase_lbl.visible = false
	if _boss_stagger_bar and _boss_stagger_lbl:
		var st_row := _boss_stagger_bar.get_parent() as Control
		if st_row and _hud_cache_boss_st_vis != pve_b_i:
			st_row.visible = has_pve_boss
		if has_pve_boss:
			var cur_st := float(bstate.get("stagger", 0.0))
			var max_st := maxf(1.0, float(bstate.get("max_stagger", 100.0)))
			if max_st != _hud_cache_boss_st_max:
				_hud_cache_boss_st_max = max_st
				_boss_stagger_bar.max_value = max_st
			if cur_st != _hud_cache_boss_st_f:
				_hud_cache_boss_st_f = cur_st
				_boss_stagger_bar.value = cur_st
			var ratio := clampf(cur_st / max_st, 0.0, 1.0)
			var is_brk := bool(bstate.get("is_staggered", false))
			var st_mode := 2 if is_brk else (1 if ratio >= 0.75 else 0)
			var st_pct := int(round(ratio * 100.0))
			if st_mode != _hud_cache_boss_st_mode or st_pct != _hud_cache_boss_st_pct:
				_hud_cache_boss_st_pct = st_pct
				_boss_stagger_lbl.text = "BREAK!" if is_brk else ("%d%%" % st_pct)
			if st_mode != _hud_cache_boss_st_mode:
				_hud_cache_boss_st_mode = st_mode
				if _boss_stagger_fill:
					_boss_stagger_fill.bg_color = COL_CRIMSON if st_mode == 2 else (COL_ORANGE if st_mode == 1 else COL_GOLD)
	if _boss_enrage_strip:
		var is_enr := has_pve_boss and bool(bstate.get("is_enrage_telegraph", false))
		var enr_vis := 1 if is_enr else 0
		if enr_vis != _hud_cache_boss_enrage_vis:
			_hud_cache_boss_enrage_vis = enr_vis
			_boss_enrage_strip.visible = is_enr
		if is_enr:
			var e_ratio := clampf(float(bstate.get("enrage_telegraph_ratio", 0.0)), 0.0, 1.0)
			var e_pct := int(round(e_ratio * 100.0))
			var e_tenths := int(ceil(maxf(0.0, float(bstate.get("transition_timer", 0.0))) * 10.0))
			if e_pct != _hud_cache_boss_enrage_pct:
				_hud_cache_boss_enrage_pct = e_pct
				if _boss_enrage_bar:
					_boss_enrage_bar.value = float(e_pct)
				if _boss_enrage_fill:
					_boss_enrage_fill.bg_color = COL_CRIMSON.lerp(COL_GOLD, e_ratio)
			if e_tenths != _hud_cache_boss_enrage_tenths:
				_hud_cache_boss_enrage_tenths = e_tenths
				if _boss_enrage_timer_lbl:
					_boss_enrage_timer_lbl.text = "%.1fs" % (float(e_tenths) * 0.1)
	_hud_cache_boss_st_vis = pve_b_i

func _guard_color(ratio: float) -> Color:
	if ratio >= 0.70:
		return COL_CYAN
	elif ratio >= 0.30:
		return COL_GOLD
	return COL_CRIMSON

func _format_stocks(count: int, total: int = 3) -> String:
	var cap := maxi(1, mini(total, 5))
	var clamped_cnt := clampi(count, 0, cap)
	var key := (cap << 8) | clamped_cnt
	if _stock_str_cache.has(key):
		return _stock_str_cache[key]
	var parts: Array[String] = []
	for i in cap:
		parts.append("◆" if i < clamped_cnt else "◇")
	var res := " ".join(parts)
	_stock_str_cache[key] = res
	return res

func _update_dummy_btn_label() -> void:
	if _dummy_btn == null or _main == null:
		return
	match _main.dummy_mode:
		EnemyAIFighter.BrainMode.DUMMY_IDLE:
			_dummy_btn.text = "더미:대기"
		EnemyAIFighter.BrainMode.DUMMY_GUARD:
			_dummy_btn.text = "더미:가드"
		EnemyAIFighter.BrainMode.DUMMY_ATTACK:
			_dummy_btn.text = "더미:반격"

func _build_theme() -> Theme:
	return UIShonenTheme.build_shonen_theme()

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HUDRoot"
	_root.theme = _ui_theme
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_hud_layer = Control.new()
	_hud_layer.name = "InMatchHUD"
	_hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud_layer)

	_build_in_match_hud(_hud_layer)
	_build_lobby_screen(_root)
	_build_waiting_room_screen(_root)
	_build_myroom_screen(_root)
	_build_custom_lab_screen(_root)
	_build_challenge_campaign_modal(_root)
	_build_pve_buff_modal(_root)
	_build_pve_result_modal(_root)
	_build_welcome_modal(_root)
	_build_tutorial_complete_modal(_root)
	_build_settings_modal(_root)
	_build_emote_shop_screen(_root)
	_build_my_page_screen(_root)
	_build_toast_banner(_root)

# ==============================================================================
# IN-MATCH HUD (Naruto Storm Angled Gauges + Universe-Switched 18-Accessory Dock)
# ==============================================================================

func _build_in_match_hud(parent: Control) -> void:
	# 1) Top-Left Player Arcade Frame (offset_left = 24 keeps skewed gauges inside viewport!)
	var left_panel := _make_hud_panel(COL_CYAN, false)
	left_panel.anchor_left = 0.0
	left_panel.anchor_top = 0.0
	left_panel.offset_left = 24
	left_panel.offset_top = 14
	left_panel.custom_minimum_size = Vector2(332, 0)
	_hud_left_panel = left_panel
	parent.add_child(left_panel)

	var l_hbox := HBoxContainer.new()
	l_hbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(l_hbox)

	_p_badge_panel = PanelContainer.new()
	_p_badge_panel.custom_minimum_size = Vector2(46, 46)
	_p_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l_hbox.add_child(_p_badge_panel)
	_p_badge_lbl = Label.new()
	_p_badge_lbl.text = "근"
	_p_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(_p_badge_lbl, 22, UIShonenTheme.COL_IVORY, 3)
	_p_badge_panel.add_child(_p_badge_lbl)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 4)
	l_hbox.add_child(lv)

	var p_head := HBoxContainer.new()
	lv.add_child(p_head)
	_p_name_lbl = Label.new()
	_p_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_name_lbl.clip_text = true
	_p_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_p_name_lbl, 14, COL_TEXT, 2)
	p_head.add_child(_p_name_lbl)

	_p_stocks_lbl = Label.new()
	UIShonenTheme.style_bold_label(_p_stocks_lbl, 14, COL_GOLD, 2)
	p_head.add_child(_p_stocks_lbl)

	_p_acc_chip = Label.new()
	_p_acc_chip.clip_text = true
	_p_acc_chip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_p_acc_chip, 11, COL_GOLD, 2)
	lv.add_child(_p_acc_chip)

	var hp_row := _make_arcade_hp_row(COL_GREEN, 16, true, true)
	_p_hp_bar = hp_row["bar"]
	_p_hp_trail = hp_row["trail"]
	_p_hp_val_lbl = hp_row["val"]
	lv.add_child(hp_row["container"])

	var mp_row := _make_slim_bar_row("MP", COL_CYAN, 11, true, 26, true)
	_p_mp_bar = mp_row["bar"]
	_p_mp_fill = mp_row["fill"]
	_p_mp_val_lbl = mp_row["val"]
	lv.add_child(mp_row["container"])

	_p_mp_decay_chip = null
	_p_mp_decay_style = null
	_p_mp_decay_lbl = null

	var gd_row := _make_slim_bar_row("GD", COL_GOLD, 8, true, 26, true)
	_p_gd_bar = gd_row["bar"]
	_p_gd_fill = gd_row["fill"]
	_p_gd_val_lbl = gd_row["val"]
	lv.add_child(gd_row["container"])

	var awk_row := _make_slim_bar_row("AWK", COL_ORANGE, 8, true, 30, true)
	_p_awk_row = awk_row["container"]
	_p_awk_bar = awk_row["bar"]
	_p_awk_fill = awk_row["fill"]
	_p_awk_val_lbl = awk_row["val"]
	lv.add_child(_p_awk_row)

	_p_awk_btn = _make_compact_pill_btn("[Q] 각성 발동!", COL_ORANGE)
	_p_awk_btn.custom_minimum_size = Vector2(0, 22)
	_p_awk_btn.add_theme_font_size_override("font_size", 11)
	_p_awk_btn.visible = false
	_p_awk_btn.pressed.connect(func() -> void:
		if is_instance_valid(_player):
			_player.try_activate_awakening()
	)
	lv.add_child(_p_awk_btn)

	_p_item_chip = PanelContainer.new()
	_p_item_chip.visible = false
	var ic_st := StyleBoxFlat.new()
	ic_st.bg_color = Color(0.24, 0.16, 0.04, 0.92)
	ic_st.border_color = COL_GOLD
	ic_st.set_border_width_all(2)
	ic_st.set_corner_radius_all(2)
	ic_st.set_content_margin_all(4)
	_p_item_chip.add_theme_stylebox_override("panel", ic_st)
	lv.add_child(_p_item_chip)
	_p_item_lbl = Label.new()
	UIShonenTheme.style_bold_label(_p_item_lbl, 11, COL_GOLD, 2)
	_p_item_chip.add_child(_p_item_lbl)

	_p_pve_chip = PanelContainer.new()
	_p_pve_chip.visible = false
	var pve_st := StyleBoxFlat.new()
	pve_st.bg_color = Color(0.10, 0.18, 0.28, 0.92)
	pve_st.border_color = COL_CYAN
	pve_st.set_border_width_all(2)
	pve_st.set_corner_radius_all(2)
	pve_st.set_content_margin_all(4)
	_p_pve_chip.add_theme_stylebox_override("panel", pve_st)
	lv.add_child(_p_pve_chip)
	_p_pve_lbl = Label.new()
	_p_pve_lbl.clip_text = true
	_p_pve_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_p_pve_lbl, 10, COL_CYAN.lightened(0.25), 1)
	_p_pve_chip.add_child(_p_pve_lbl)

	# 2) Top-Center Stack: Mode Pill + HQ Dock / Match Button + Boss Bar
	var top_center := VBoxContainer.new()
	top_center.anchor_left = 0.5
	top_center.anchor_right = 0.5
	top_center.offset_left = -244
	top_center.offset_right = 244
	top_center.offset_top = 10
	top_center.add_theme_constant_override("separation", 5)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_top_center = top_center
	parent.add_child(top_center)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_st := StyleBoxFlat.new()
	p_st.bg_color = Color(0.11, 0.08, 0.10, 0.94)
	p_st.border_color = UIShonenTheme.COL_INK_PURE
	p_st.border_width_left = 4
	p_st.border_width_right = 4
	p_st.border_width_top = 2
	p_st.border_width_bottom = 3
	p_st.set_corner_radius_all(2)
	p_st.skew = Vector2(-0.18, 0.0)
	p_st.content_margin_left = 16
	p_st.content_margin_right = 16
	p_st.content_margin_top = 4
	p_st.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", p_st)
	top_center.add_child(pill)

	_mode_pill_lbl = Label.new()
	_mode_pill_lbl.text = "연습장"
	UIShonenTheme.style_bold_label(_mode_pill_lbl, 12, UIShonenTheme.COL_GOLD, 2)
	pill.add_child(_mode_pill_lbl)

	_hq_bar = HBoxContainer.new()
	_hq_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_hq_bar.add_theme_constant_override("separation", 5)
	top_center.add_child(_hq_bar)

	var btn_lobby := _make_compact_pill_btn("로비", Color(0.24, 0.20, 0.24))
	btn_lobby.pressed.connect(show_lobby)
	_hq_bar.add_child(btn_lobby)

	var btn_room := _make_compact_pill_btn("대기방", COL_BLUE)
	btn_room.pressed.connect(toggle_waiting_room)
	_hq_bar.add_child(btn_room)

	_dummy_btn = _make_compact_pill_btn("더미:대기", Color(0.26, 0.22, 0.24))
	_dummy_btn.pressed.connect(func() -> void:
		if _main:
			_main.cycle_dummy_mode()
			_update_dummy_btn_label()
	)
	_hq_bar.add_child(_dummy_btn)

	var btn_quick := _make_compact_pill_btn("1:1 대전", COL_ORANGE)
	btn_quick.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.DUEL_1V1)
	)
	_hq_bar.add_child(btn_quick)

	var btn_chal := _make_compact_pill_btn("보스전", COL_CRIMSON)
	btn_chal.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			# start_mode(CHALLENGE) 는 직전에 한 챌린지 캠페인 플래그를 그대로 물려받으므로 스토리 챕터로 명시 시작
			_main.start_story_chapter()
	)
	_hq_bar.add_child(btn_chal)

	_pad_toggle_btn = _make_compact_pill_btn("패드:OFF", Color(0.18, 0.24, 0.30))
	_pad_toggle_btn.pressed.connect(toggle_touch_pad)
	_hq_bar.add_child(_pad_toggle_btn)

	_hq_sub_bar = HBoxContainer.new()
	_hq_sub_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_hq_sub_bar.add_theme_constant_override("separation", 6)
	top_center.add_child(_hq_sub_bar)

	_hq_profile_btn = _make_compact_pill_btn("전투: 정원 표준", Color(0.42, 0.22, 0.08))
	_hq_profile_btn.visible = false
	_hq_profile_btn.pressed.connect(func() -> void:
		if _main:
			_main.toggle_combat_profile()
	)
	_hq_sub_bar.add_child(_hq_profile_btn)

	_hq_emote_shop_btn = _make_compact_pill_btn("★ 비틱 상점", Color(0.42, 0.28, 0.08))
	_hq_emote_shop_btn.pressed.connect(toggle_emote_shop)
	_hq_sub_bar.add_child(_hq_emote_shop_btn)

	_hq_mypage_btn = _make_compact_pill_btn("★ 마이페이지", COL_ORANGE)
	_hq_mypage_btn.pressed.connect(toggle_my_page)
	_hq_sub_bar.add_child(_hq_mypage_btn)

	_hq_settings_btn = _make_compact_pill_btn("♪ 설정 · BGM", Color(0.16, 0.28, 0.44))
	_hq_settings_btn.pressed.connect(toggle_settings_modal)
	_hq_sub_bar.add_child(_hq_settings_btn)

	_match_top_row = HBoxContainer.new()
	_match_top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_match_top_row.add_theme_constant_override("separation", 5)
	_match_top_row.visible = false
	top_center.add_child(_match_top_row)

	_match_menu_btn = _make_compact_pill_btn("대기방 / 로비 (Esc)", Color(0.22, 0.18, 0.21))
	_match_menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_match_menu_btn.visible = false
	_match_menu_btn.pressed.connect(toggle_waiting_room)
	_match_top_row.add_child(_match_menu_btn)

	_match_pad_toggle_btn = _make_compact_pill_btn("패드:OFF", Color(0.18, 0.24, 0.30))
	_match_pad_toggle_btn.pressed.connect(toggle_touch_pad)
	_match_top_row.add_child(_match_pad_toggle_btn)

	_match_settings_btn = _make_compact_pill_btn("♪ 설정 · BGM", Color(0.16, 0.28, 0.44))
	_match_settings_btn.pressed.connect(toggle_settings_modal)
	_match_top_row.add_child(_match_settings_btn)

	_build_tutorial_banner(top_center)

	# Dedicated Giant BOSS HP Bar
	_boss_panel = _make_hud_panel(COL_GOLD, false)
	_boss_panel.visible = false
	_boss_panel.custom_minimum_size = Vector2(420, 0)
	top_center.add_child(_boss_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bv)
	var b_top := HBoxContainer.new()
	b_top.add_theme_constant_override("separation", 6)
	bv.add_child(b_top)
	_boss_name_lbl = Label.new()
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_lbl.clip_text = true
	_boss_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_boss_name_lbl.add_theme_font_size_override("font_size", 14)
	_boss_name_lbl.add_theme_color_override("font_color", COL_GOLD)
	b_top.add_child(_boss_name_lbl)
	_boss_phase_lbl = Label.new()
	_boss_phase_lbl.visible = false
	UIShonenTheme.style_bold_label(_boss_phase_lbl, 11, COL_ORANGE, 2)
	b_top.add_child(_boss_phase_lbl)
	_boss_hp_lbl = Label.new()
	_boss_hp_lbl.add_theme_font_size_override("font_size", 13)
	_boss_hp_lbl.add_theme_color_override("font_color", COL_TEXT)
	b_top.add_child(_boss_hp_lbl)
	var b_hp := _make_arcade_hp_row(COL_CRIMSON, 18, false, true)
	_boss_hp_bar = b_hp["bar"]
	_boss_hp_trail = b_hp["trail"]
	bv.add_child(b_hp["container"])
	var b_st := _make_slim_bar_row("BRK", COL_GOLD, 7, true, 30, true, 54)
	_boss_stagger_bar = b_st["bar"]
	_boss_stagger_fill = b_st["fill"]
	_boss_stagger_lbl = b_st["val"]
	(b_st["container"] as Control).visible = false
	bv.add_child(b_st["container"])

	# Phase 2 Boss Enrage Telegraph Warning Strip (right under Boss HP panel)
	_boss_enrage_strip = PanelContainer.new()
	_boss_enrage_strip.visible = false
	_boss_enrage_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_enrage_strip.custom_minimum_size = Vector2(410, 0)
	_boss_enrage_style = UIShonenTheme.make_enrage_warning_style(COL_CRIMSON)
	_boss_enrage_strip.add_theme_stylebox_override("panel", _boss_enrage_style)
	top_center.add_child(_boss_enrage_strip)

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 2)
	ev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_enrage_strip.add_child(ev)

	var e_top := HBoxContainer.new()
	e_top.add_theme_constant_override("separation", 6)
	e_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(e_top)

	_boss_enrage_title_lbl = Label.new()
	_boss_enrage_title_lbl.text = "[!] BOSS ENRAGE IMMINENT"
	_boss_enrage_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_enrage_title_lbl.clip_text = true
	_boss_enrage_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_boss_enrage_title_lbl, 11, COL_GOLD, 2)
	e_top.add_child(_boss_enrage_title_lbl)

	_boss_enrage_timer_lbl = Label.new()
	_boss_enrage_timer_lbl.text = "1.4s"
	_boss_enrage_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIShonenTheme.style_bold_label(_boss_enrage_timer_lbl, 12, UIShonenTheme.COL_IVORY, 2)
	e_top.add_child(_boss_enrage_timer_lbl)

	_boss_enrage_sub_lbl = Label.new()
	_boss_enrage_sub_lbl.text = "보스 광폭화 예고! 회피 또는 방어 대비!"
	_boss_enrage_sub_lbl.clip_text = true
	_boss_enrage_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_boss_enrage_sub_lbl, 10, UIShonenTheme.COL_IVORY, 1)
	ev.add_child(_boss_enrage_sub_lbl)

	var e_bar_row := _make_slim_bar_row("CHG", COL_CRIMSON, 6, false, 28, true, 0)
	_boss_enrage_bar = e_bar_row["bar"]
	_boss_enrage_bar.max_value = 100.0
	_boss_enrage_bar.value = 0.0
	_boss_enrage_fill = e_bar_row["fill"]
	ev.add_child(e_bar_row["container"])

	# 3) Top-Right Dynamic Opponents / Allies Stack (offset_right = -24 keeps skewed gauges inside!)
	_others_container = VBoxContainer.new()
	_others_container.anchor_left = 1.0
	_others_container.anchor_right = 1.0
	_others_container.offset_left = -284
	_others_container.offset_top = 14
	_others_container.offset_right = -24
	_others_container.add_theme_constant_override("separation", 8)
	_others_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_others_container)

	# 4) Center Event & Result Banner
	_banner_center_box = CenterContainer.new()
	_banner_center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner_center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_banner_center_box)

	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(COL_GOLD, 12, 24, 18))
	_banner_center_box.add_child(_banner_panel)

	var banner_vbox := VBoxContainer.new()
	banner_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_vbox.add_theme_constant_override("separation", 10)
	_banner_panel.add_child(banner_vbox)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(_banner_lbl, 44, COL_GOLD, 6)
	banner_vbox.add_child(_banner_lbl)

	_sub_banner_lbl = Label.new()
	_sub_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(_sub_banner_lbl, 14, COL_SUBTEXT, 2)
	_sub_banner_lbl.visible = false
	banner_vbox.add_child(_sub_banner_lbl)

	_result_btn_row = HBoxContainer.new()
	_result_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_btn_row.add_theme_constant_override("separation", 10)
	_result_btn_row.visible = false
	banner_vbox.add_child(_result_btn_row)

	var rematch_btn := _make_pill_btn("다시 하기 (R)", COL_BLUE)
	rematch_btn.pressed.connect(func() -> void:
		if _main:
			if _main.net and _main.net.is_online() and not _main.net.is_host():
				toggle_waiting_room()
				return
			_main.start_mode(_main.current_mode)
	)
	_result_btn_row.add_child(rematch_btn)

	var room_btn := _make_pill_btn("대전 대기방", COL_CRIMSON)
	room_btn.pressed.connect(toggle_waiting_room)
	_result_btn_row.add_child(room_btn)

	var lobby_res_btn := _make_pill_btn("메인 로비", COL_ORANGE)
	lobby_res_btn.pressed.connect(show_lobby)
	_result_btn_row.add_child(lobby_res_btn)

	var hq_btn := _make_pill_btn("연습장", COL_GREEN)
	hq_btn.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	_result_btn_row.add_child(hq_btn)

	# 5) Right-Mid Arcade Combo Counter + Shonen Grade Ribbon & Milestone Popup
	_combo_box = VBoxContainer.new()
	_combo_box.anchor_left = 1.0
	_combo_box.anchor_right = 1.0
	_combo_box.anchor_top = 0.44
	_combo_box.anchor_bottom = 0.44
	_combo_box.offset_left = -280
	_combo_box.offset_right = -24
	_combo_box.offset_top = -34
	_combo_box.offset_bottom = 86
	_combo_box.add_theme_constant_override("separation", 2)
	_combo_box.visible = false
	_combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_combo_box)

	var grade_align := HBoxContainer.new()
	grade_align.alignment = BoxContainer.ALIGNMENT_END
	grade_align.add_theme_constant_override("separation", 6)
	grade_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_box.add_child(grade_align)

	_combo_just_badge = PanelContainer.new()
	_combo_just_badge.visible = false
	_combo_just_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jb_st := StyleBoxFlat.new()
	jb_st.bg_color = Color(0.10, 0.06, 0.02, 0.96)
	jb_st.border_color = COL_GOLD
	jb_st.set_border_width_all(2)
	jb_st.skew = Vector2(-0.20, 0.0)
	jb_st.set_corner_radius_all(2)
	jb_st.content_margin_left = 8
	jb_st.content_margin_right = 8
	jb_st.content_margin_top = 2
	jb_st.content_margin_bottom = 2
	_combo_just_badge.add_theme_stylebox_override("panel", jb_st)
	grade_align.add_child(_combo_just_badge)

	_combo_just_lbl = Label.new()
	_combo_just_lbl.text = ""
	_combo_just_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_combo_just_lbl, 14, COL_GOLD, 3)
	_combo_just_badge.add_child(_combo_just_lbl)

	_combo_grade_panel = PanelContainer.new()
	_combo_grade_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_grade_style = StyleBoxFlat.new()
	_combo_grade_style.bg_color = COL_CRIMSON
	_combo_grade_style.border_color = UIShonenTheme.COL_INK_PURE
	_combo_grade_style.border_width_left = 3
	_combo_grade_style.border_width_top = 2
	_combo_grade_style.border_width_right = 3
	_combo_grade_style.border_width_bottom = 3
	_combo_grade_style.skew = Vector2(-0.20, 0.0)
	_combo_grade_style.set_corner_radius_all(2)
	_combo_grade_style.content_margin_left = 10
	_combo_grade_style.content_margin_right = 10
	_combo_grade_style.content_margin_top = 2
	_combo_grade_style.content_margin_bottom = 2
	_combo_grade_panel.add_theme_stylebox_override("panel", _combo_grade_style)
	grade_align.add_child(_combo_grade_panel)

	_combo_rank_lbl = Label.new()
	_combo_rank_lbl.text = "GOOD!"
	_combo_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_combo_rank_lbl, 14, COL_GOLD, 3)
	_combo_grade_panel.add_child(_combo_rank_lbl)

	_combo_count_lbl = Label.new()
	_combo_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_combo_count_lbl, 46, COL_GOLD, 9)
	_combo_box.add_child(_combo_count_lbl)

	_combo_dmg_lbl = Label.new()
	_combo_dmg_lbl.text = "0.0 DMG"
	_combo_dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_dmg_lbl.visible = false
	_combo_dmg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_combo_dmg_lbl, 14, Color(0.74, 0.96, 1.0), 5)
	_combo_box.add_child(_combo_dmg_lbl)

	_combo_milestone_lbl = Label.new()
	_combo_milestone_lbl.text = "10 HIT!"
	_combo_milestone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_milestone_lbl.visible = false
	_combo_milestone_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_combo_milestone_lbl, 15, COL_GOLD, 4)
	_combo_box.add_child(_combo_milestone_lbl)

	_combo_move_lbl = Label.new()
	_combo_move_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_move_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_combo_move_lbl, 13, COL_TEXT, 3)
	_combo_box.add_child(_combo_move_lbl)

	# 5A) Training Mode Combo Lab Telemetry Panel (HQ_TRAINING only, left-mid free space)
	_training_combo_panel = PanelContainer.new()
	_training_combo_panel.name = "TrainingComboLabPanel"
	_training_combo_panel.anchor_left = 0.0
	_training_combo_panel.anchor_right = 0.0
	_training_combo_panel.anchor_top = 0.50
	_training_combo_panel.anchor_bottom = 0.50
	_training_combo_panel.offset_left = 24
	_training_combo_panel.offset_right = 282
	_training_combo_panel.offset_top = -56
	_training_combo_panel.offset_bottom = 0
	_training_combo_panel.custom_minimum_size = Vector2(258, 0)
	_training_combo_panel.visible = false
	_training_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clab_st := StyleBoxFlat.new()
	clab_st.bg_color = Color(0.068, 0.052, 0.072, 0.92)
	clab_st.border_color = UIShonenTheme.COL_INK_PURE
	clab_st.border_width_left = 5
	clab_st.border_width_top = 2
	clab_st.border_width_right = 2
	clab_st.border_width_bottom = 3
	clab_st.set_corner_radius_all(3)
	clab_st.content_margin_left = 10
	clab_st.content_margin_right = 10
	clab_st.content_margin_top = 8
	clab_st.content_margin_bottom = 8
	clab_st.shadow_size = 4
	clab_st.shadow_offset = Vector2(2, 2)
	clab_st.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	_training_combo_panel.add_theme_stylebox_override("panel", clab_st)
	parent.add_child(_training_combo_panel)

	var clab_v := VBoxContainer.new()
	clab_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_v.add_theme_constant_override("separation", 5)
	_training_combo_panel.add_child(clab_v)

	var clab_head := HBoxContainer.new()
	clab_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_head.add_theme_constant_override("separation", 6)
	clab_v.add_child(clab_head)

	var clab_title := Label.new()
	clab_title.text = "콤보 연구 계기판"
	clab_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clab_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(clab_title, 12, COL_GOLD, 2)
	clab_head.add_child(clab_title)

	_training_combo_just_panel = PanelContainer.new()
	_training_combo_just_panel.visible = false
	_training_combo_just_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_training_combo_just_style = StyleBoxFlat.new()
	_training_combo_just_style.bg_color = Color(0.16, 0.13, 0.10, 0.94)
	_training_combo_just_style.border_color = COL_GOLD.darkened(0.35)
	_training_combo_just_style.set_border_width_all(1)
	_training_combo_just_style.set_corner_radius_all(2)
	_training_combo_just_style.content_margin_left = 6
	_training_combo_just_style.content_margin_right = 6
	_training_combo_just_style.content_margin_top = 1
	_training_combo_just_style.content_margin_bottom = 1
	_training_combo_just_panel.add_theme_stylebox_override("panel", _training_combo_just_style)
	clab_head.add_child(_training_combo_just_panel)

	_training_combo_just_lbl = Label.new()
	_training_combo_just_lbl.text = ""
	_training_combo_just_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_training_combo_just_lbl, 10, COL_GOLD, 1)
	_training_combo_just_panel.add_child(_training_combo_just_lbl)

	var clab_sep := ColorRect.new()
	clab_sep.custom_minimum_size = Vector2(0, 1)
	clab_sep.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35)
	clab_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_v.add_child(clab_sep)

	var clab_dmg_row := HBoxContainer.new()
	clab_dmg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_dmg_row.add_theme_constant_override("separation", 6)
	clab_v.add_child(clab_dmg_row)

	_training_combo_dmg_lbl = Label.new()
	_training_combo_dmg_lbl.text = "누적 대미지: 0.0"
	_training_combo_dmg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_training_combo_dmg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_training_combo_dmg_lbl, 11, COL_TEXT, 1)
	clab_dmg_row.add_child(_training_combo_dmg_lbl)

	_training_combo_max_lbl = Label.new()
	_training_combo_max_lbl.text = "최고 기록: 0.0"
	_training_combo_max_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_training_combo_max_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_training_combo_max_lbl, 11, COL_GOLD, 1)
	clab_dmg_row.add_child(_training_combo_max_lbl)

	_training_combo_frame_lbl = Label.new()
	_training_combo_frame_lbl.text = "발생 --F · 후딜 --F"
	_training_combo_frame_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_training_combo_frame_lbl, 11, COL_SUBTEXT, 1)
	clab_v.add_child(_training_combo_frame_lbl)

	_training_combo_tip_lbl = Label.new()
	_training_combo_tip_lbl.text = "C·X 기본 콤보와 점프/대시 연계로 대미지·프레임을 확인하세요!"
	_training_combo_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_training_combo_tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_regular_label(_training_combo_tip_lbl, 10, COL_SUBTEXT)
	clab_v.add_child(_training_combo_tip_lbl)

	# 5B) Bottom-Right Collapsible Command Mini Cheat-Sheet ([Tab] or [H])
	_cmd_sheet_wrap = VBoxContainer.new()
	_cmd_sheet_wrap.name = "CommandCheatSheet"
	_cmd_sheet_wrap.anchor_left = 1.0
	_cmd_sheet_wrap.anchor_right = 1.0
	_cmd_sheet_wrap.anchor_top = 1.0
	_cmd_sheet_wrap.anchor_bottom = 1.0
	_cmd_sheet_wrap.offset_left = -284
	_cmd_sheet_wrap.offset_right = -14
	_cmd_sheet_wrap.offset_top = -278
	_cmd_sheet_wrap.offset_bottom = -74
	_cmd_sheet_wrap.alignment = BoxContainer.ALIGNMENT_END
	_cmd_sheet_wrap.add_theme_constant_override("separation", 4)
	_cmd_sheet_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_cmd_sheet_wrap)

	var toggle_row := HBoxContainer.new()
	toggle_row.alignment = BoxContainer.ALIGNMENT_END
	toggle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cmd_sheet_wrap.add_child(toggle_row)

	_cmd_sheet_toggle_btn = _make_compact_pill_btn("기술표 [Tab/H] ▼", Color(0.24, 0.18, 0.22))
	_cmd_sheet_toggle_btn.pressed.connect(toggle_command_sheet)
	toggle_row.add_child(_cmd_sheet_toggle_btn)

	_cmd_sheet_panel = PanelContainer.new()
	_cmd_sheet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cmd_sheet_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(COL_GOLD, 8, 9, 7))
	_cmd_sheet_wrap.add_child(_cmd_sheet_panel)

	var cs_v := VBoxContainer.new()
	cs_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cs_v.add_theme_constant_override("separation", 3)
	_cmd_sheet_panel.add_child(cs_v)

	_cmd_sheet_title_lbl = Label.new()
	_cmd_sheet_title_lbl.text = "[날렵이 × 맨손 타격]"
	_cmd_sheet_title_lbl.clip_text = true
	_cmd_sheet_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cmd_sheet_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_cmd_sheet_title_lbl, 11, COL_GOLD, 2)
	cs_v.add_child(_cmd_sheet_title_lbl)

	var cs_sep := ColorRect.new()
	cs_sep.custom_minimum_size = Vector2(0, 1)
	cs_sep.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45)
	cs_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cs_v.add_child(cs_sep)

	_cmd_sheet_rows_vbox = VBoxContainer.new()
	_cmd_sheet_rows_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cmd_sheet_rows_vbox.add_theme_constant_override("separation", 2)
	cs_v.add_child(_cmd_sheet_rows_vbox)

	_cmd_sheet_rows_cache.clear()
	for _r_idx in 6:
		var r_h := HBoxContainer.new()
		r_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r_h.add_theme_constant_override("separation", 6)
		_cmd_sheet_rows_vbox.add_child(r_h)

		var k_box := PanelContainer.new()
		k_box.custom_minimum_size = Vector2(46, 0)
		k_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k_st := UIShonenTheme.make_keycap_style(COL_GOLD)
		k_box.add_theme_stylebox_override("panel", k_st)
		r_h.add_child(k_box)

		var k_lbl := Label.new()
		k_lbl.text = "Z+XC"
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(k_lbl, 10, Color.WHITE, 1)
		k_box.add_child(k_lbl)

		var m_lbl := Label.new()
		m_lbl.text = ""
		m_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_lbl.clip_text = true
		m_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		m_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(m_lbl, 11, COL_TEXT, 1)
		r_h.add_child(m_lbl)

		_cmd_sheet_rows_cache.append({
			"key_lbl": k_lbl,
			"move_lbl": m_lbl,
			"key_style": k_st,
		})

	# 5C) Shonen [Q] Awakening Slanted Cut-In Banner (Center Full-Width Slash)
	_cutin_root = Control.new()
	_cutin_root.name = "AwakeningCutIn"
	_cutin_root.anchor_left = 0.0
	_cutin_root.anchor_right = 1.0
	_cutin_root.anchor_top = 0.28
	_cutin_root.anchor_bottom = 0.62
	_cutin_root.visible = false
	_cutin_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_cutin_root)

	_cutin_bg = ColorRect.new()
	_cutin_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cutin_bg.color = Color(0.08, 0.04, 0.06, 0.92)
	_cutin_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_mat = UIShonenTheme.create_cutin_material(COL_GOLD)
	if _cutin_mat:
		_cutin_bg.material = _cutin_mat
	_cutin_root.add_child(_cutin_bg)

	var cutin_center := CenterContainer.new()
	cutin_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cutin_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(cutin_center)

	_cutin_content = VBoxContainer.new()
	_cutin_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_cutin_content.add_theme_constant_override("separation", 4)
	_cutin_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cutin_center.add_child(_cutin_content)

	var cutin_tag_align := HBoxContainer.new()
	cutin_tag_align.alignment = BoxContainer.ALIGNMENT_CENTER
	cutin_tag_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_content.add_child(cutin_tag_align)

	var cutin_tag_pill := PanelContainer.new()
	cutin_tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ct_st := StyleBoxFlat.new()
	ct_st.bg_color = UIShonenTheme.COL_INK_PURE
	ct_st.border_color = COL_GOLD
	ct_st.set_border_width_all(2)
	ct_st.skew = Vector2(-0.22, 0.0)
	ct_st.content_margin_left = 14
	ct_st.content_margin_right = 14
	ct_st.content_margin_top = 2
	ct_st.content_margin_bottom = 2
	cutin_tag_pill.add_theme_stylebox_override("panel", ct_st)
	cutin_tag_align.add_child(cutin_tag_pill)

	_cutin_char_lbl = Label.new()
	_cutin_char_lbl.text = "AWAKENING  //  Q 각성 발동"
	_cutin_char_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin_char_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_cutin_char_lbl, 14, COL_GOLD, 3)
	cutin_tag_pill.add_child(_cutin_char_lbl)

	_cutin_title_lbl = Label.new()
	_cutin_title_lbl.text = "전투 각성 발동!!"
	_cutin_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_cutin_title_lbl, 36, UIShonenTheme.COL_IVORY, 8)
	_cutin_content.add_child(_cutin_title_lbl)

	# 5D) Arcade K.O.!! / FINISH!! Impact Starburst Stamp
	_ko_root = Control.new()
	_ko_root.name = "KOImpactStamp"
	_ko_root.anchor_left = 0.0
	_ko_root.anchor_right = 1.0
	_ko_root.anchor_top = 0.18
	_ko_root.anchor_bottom = 0.72
	_ko_root.visible = false
	_ko_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_ko_root)

	_ko_burst_bg = ColorRect.new()
	_ko_burst_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ko_burst_bg.color = Color(0.10, 0.02, 0.04, 0.0)
	_ko_burst_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_burst_mat = UIShonenTheme.create_ko_burst_material(COL_CRIMSON)
	if _ko_burst_mat:
		_ko_burst_bg.material = _ko_burst_mat
	_ko_root.add_child(_ko_burst_bg)

	var ko_center := CenterContainer.new()
	ko_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ko_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_root.add_child(ko_center)

	_ko_stack = VBoxContainer.new()
	_ko_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	_ko_stack.add_theme_constant_override("separation", 2)
	_ko_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ko_center.add_child(_ko_stack)

	_ko_sub_lbl = Label.new()
	_ko_sub_lbl.text = "ROUND FINISH"
	_ko_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ko_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_ko_sub_lbl, 16, UIShonenTheme.COL_IVORY, 4)
	_ko_stack.add_child(_ko_sub_lbl)

	_ko_stamp_lbl = Label.new()
	_ko_stamp_lbl.text = "K.O.!!"
	_ko_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ko_stamp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_ko_stamp_lbl, 68, COL_GOLD, 12)
	_ko_stack.add_child(_ko_stamp_lbl)

	# 6) Bottom Quick-Loadout Dock with Universe Switcher (ALL 19 Accessories 1-Click!)
	var bottom_wrap := VBoxContainer.new()
	bottom_wrap.anchor_left = 0.0
	bottom_wrap.anchor_right = 1.0
	bottom_wrap.anchor_top = 1.0
	bottom_wrap.anchor_bottom = 1.0
	bottom_wrap.offset_left = 12
	bottom_wrap.offset_right = -12
	bottom_wrap.offset_top = -66
	bottom_wrap.offset_bottom = -8
	bottom_wrap.add_theme_constant_override("separation", 4)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_bottom_wrap = bottom_wrap
	parent.add_child(bottom_wrap)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 4)
	dock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_wrap.add_child(dock_row)

	_dock_univ_btn = _make_dock_btn("3체형")
	_dock_univ_btn.visible = false
	dock_row.add_child(_dock_univ_btn)

	_dock_acc_container = HBoxContainer.new()
	_dock_acc_container.add_theme_constant_override("separation", 3)
	_dock_acc_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_row.add_child(_dock_acc_container)
	_rebuild_dock_accessories()

	var key_bar := PanelContainer.new()
	_hud_key_bar = key_bar
	key_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	key_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kb_st := StyleBoxFlat.new()
	kb_st.bg_color = Color(0.06, 0.048, 0.062, 0.90)
	kb_st.border_color = UIShonenTheme.COL_INK_PURE
	kb_st.set_border_width_all(2)
	kb_st.set_corner_radius_all(2)
	kb_st.content_margin_left = 12
	kb_st.content_margin_right = 12
	kb_st.content_margin_top = 3
	kb_st.content_margin_bottom = 3
	key_bar.add_theme_stylebox_override("panel", kb_st)
	bottom_wrap.add_child(key_bar)

	var help_lbl := Label.new()
	help_lbl.text = "[방향×2] 대시  |  [C] 평타  |  [X] 강타 · [X 꾹] 체형 D꾹  |  [V] 점프·띄운 뒤 공중추격  |  [X+C] 가드"
	help_lbl.add_theme_font_size_override("font_size", 11)
	help_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	_hud_help_lbl = help_lbl
	key_bar.add_child(help_lbl)

	# 7) Mobile Fighting-Game Virtual Touch Pad (auto-ON on touch/mobile, toggleable on PC via [패드] button!)
	_touch_pad_enabled = MOBILE_TOUCH_PAD.detect_mobile_or_touch()
	_touch_pad = MOBILE_TOUCH_PAD.new()
	_touch_pad.visible = false
	parent.add_child(_touch_pad)
	_update_touch_pad_buttons()
	_sync_touch_pad_visibility()

func toggle_touch_pad() -> void:
	set_touch_pad_enabled(not _touch_pad_enabled)

func set_touch_pad_enabled(enabled: bool) -> void:
	_touch_pad_enabled = enabled
	_update_touch_pad_buttons()
	_sync_touch_pad_visibility()

func get_touch_pad() -> Control:
	return _touch_pad

func _update_touch_pad_buttons() -> void:
	var txt := "패드:ON" if _touch_pad_enabled else "패드:OFF"
	var bg := Color(0.10, 0.36, 0.44) if _touch_pad_enabled else Color(0.18, 0.24, 0.30)
	for btn: Button in [_pad_toggle_btn, _match_pad_toggle_btn]:
		if btn == null:
			continue
		btn.text = txt
		var st := StyleBoxFlat.new()
		st.bg_color = bg
		st.border_color = COL_CYAN if _touch_pad_enabled else UIShonenTheme.COL_INK_PURE
		st.set_border_width_all(2)
		st.set_corner_radius_all(3)
		st.content_margin_left = 9
		st.content_margin_right = 9
		st.content_margin_top = 3
		st.content_margin_bottom = 3
		btn.add_theme_stylebox_override("normal", st)

func refresh_combat_profile_ui(_show_feedback: bool = false) -> void:
	var lbl := "전투: 정원 표준"
	if _hq_profile_btn != null:
		_hq_profile_btn.text = lbl
		_hq_profile_btn.visible = false
	if _lobby_profile_btn != null:
		_lobby_profile_btn.text = lbl
		_lobby_profile_btn.visible = false
	_refresh_command_sheet()

func _has_any_modal_open() -> bool:
	for ov: Control in [
		_lobby_overlay,
		_room_overlay,
		_myroom_overlay,
		_custom_lab_overlay,
		_settings_overlay,
		_emote_shop_overlay,
		_challenge_campaign_overlay,
		_welcome_overlay,
		_tutorial_complete_overlay,
		_pve_buff_overlay,
		_pve_result_overlay,
	]:
		if ov != null and ov.visible:
			return true
	return false

func _sync_touch_pad_visibility() -> void:
	var show_pad := _touch_pad_enabled and _hud_layer != null and _hud_layer.visible and (not _has_any_modal_open())
	if _touch_pad != null:
		if not show_pad and _touch_pad.visible:
			_touch_pad.reset_all_touches()
		_touch_pad.visible = show_pad
	if _cmd_sheet_wrap != null:
		_cmd_sheet_wrap.visible = not show_pad
	if _hud_key_bar != null:
		_hud_key_bar.visible = not show_pad

func _rebuild_dock_accessories() -> void:
	if _dock_acc_container == null:
		return
	for c in _dock_acc_container.get_children():
		_dock_acc_container.remove_child(c)
		c.queue_free()
	_quick_acc_btns.clear()
	_quick_weapon_btns.clear()

	if _dock_univ_btn:
		_dock_univ_btn.visible = false

	for idx in ELITE_SIX_ORDER.size():
		var a_id := ELITE_SIX_ORDER[idx]
		var meta := _get_elite_hero_meta(int(a_id))
		var h_col: Color = meta.get("color", COL_GOLD) as Color
		var bid := str(meta.get("body_id", ""))
		var lbl := "%d %s" % [idx + 1, str(meta["name"])]
		var b := _make_dock_btn(lbl)
		b.pressed.connect(func() -> void:
			if is_instance_valid(_player) and _player.can_swap_loadout():
				if bid != "":
					_equip_player_body(bid)
				else:
					_player.equip_accessory(a_id)
		)
		_dock_acc_container.add_child(b)
		_quick_acc_btns[a_id] = b
		var is_active := is_instance_valid(_player) and _player.accessory_id == a_id
		_style_dock_btn(b, is_active, h_col)

	var w_sep := VSeparator.new()
	w_sep.custom_minimum_size = Vector2(2, 18)
	_dock_acc_container.add_child(w_sep)
	var cur_bw: String = _player.body_weapon_id if (is_instance_valid(_player) and "body_weapon_id" in _player) else BODY_MORPH.WEAPON_BARE
	for w_id in BODY_MORPH.WEAPON_ORDER:
		var wm := BODY_MORPH.get_weapon_meta(w_id)
		var w_col: Color = wm.get("color", COL_GOLD) as Color
		var wb := _make_dock_btn(str(wm.get("short", "맨손")))
		var cap_w := w_id
		wb.pressed.connect(func() -> void:
			if is_instance_valid(_player) and _player.can_swap_loadout():
				_equip_player_weapon(cap_w)
				_sync_net_loadout()
		)
		_dock_acc_container.add_child(wb)
		_quick_weapon_btns[w_id] = wb
		_style_dock_btn(wb, w_id == cur_bw, w_col)
	call_deferred("_apply_responsive_layout")

func _universe_display_short(univ: String) -> String:
	match univ:
		"원피스":
			return "원피스"
		"나루토":
			return "나루토"
		"롤(LoL)":
			return "롤 LoL"
		"오리지널":
			return "오리지널"
	return univ

func _universe_color(univ: String) -> Color:
	match univ:
		"원피스":
			return COL_CRIMSON
		"나루토":
			return COL_ORANGE
		"롤(LoL)":
			return COL_CYAN
		"오리지널":
			return COL_PURPLE
	return COL_GOLD

# ==============================================================================
# SHARED 3D CHARACTER TURNAROUND PEDESTAL (Isolated Clipped SubViewport + Auto-Framing)
# ==============================================================================

func _create_pedestal_viewport_rig(interactive_drag: bool, is_room_slot: bool, base_yaw: float = 0.0) -> Dictionary:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.clip_contents = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP if interactive_drag else Control.MOUSE_FILTER_PASS

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.use_hdr_2d = false
	vp.use_occlusion_culling = false
	vp.physics_object_picking = false
	vp.gui_disable_input = true
	vp.audio_listener_enable_2d = false
	vp.audio_listener_enable_3d = false
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.70 if OS.has_feature("web") else (0.75 if is_room_slot else 0.85)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(vp)

	# Warm Shonen Dojo Spotlight Lighting (obsidian-crimson studio + warm sunlight key)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.070, 0.115) if is_room_slot else Color(0.028, 0.042, 0.080)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.86, 0.80)
	env.ambient_light_energy = 0.84 if is_room_slot else 0.76
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false
	we.environment = env
	vp.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.shadow_enabled = false
	key_light.rotation_degrees = Vector3(-26.0, 28.0, 0.0) if is_room_slot else Vector3(-28.0, 34.0, 0.0)
	key_light.light_energy = 1.04 if is_room_slot else 1.02
	key_light.light_color = Color(1.0, 0.95, 0.86)
	vp.add_child(key_light)

	var cam := Camera3D.new()
	cam.fov = 31.0 if is_room_slot else 33.0
	vp.add_child(cam)

	if is_room_slot:
		var deck := MeshInstance3D.new()
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var d_mesh := PlaneMesh.new()
		d_mesh.size = Vector2(8.0, 8.0)
		deck.mesh = d_mesh
		deck.position = Vector3(0.0, -0.08, 0.0)
		var d_mat := StandardMaterial3D.new()
		d_mat.albedo_color = Color(0.075, 0.055, 0.070)
		d_mat.metallic = 0.50
		d_mat.roughness = 0.36
		deck.material_override = d_mat
		vp.add_child(deck)

		var rear_bar := MeshInstance3D.new()
		rear_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rb_mesh := BoxMesh.new()
		rb_mesh.size = Vector3(7.0, 0.06, 0.08)
		rear_bar.mesh = rb_mesh
		rear_bar.position = Vector3(0.0, -0.02, -1.6)
		var rb_mat := StandardMaterial3D.new()
		rb_mat.albedo_color = COL_GOLD
		rb_mat.emission_enabled = true
		rb_mat.emission = Color(0.98, 0.54, 0.14)
		rb_mat.emission_energy_multiplier = 1.45
		rear_bar.material_override = rb_mat
		vp.add_child(rear_bar)
	else:
		# Clean subtle gold accent rim line along the back of the slate-navy studio stage
		var back_rim := MeshInstance3D.new()
		back_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var btor := TorusMesh.new()
		btor.inner_radius = 1.18
		btor.outer_radius = 1.21
		btor.rings = 36
		btor.ring_segments = 6
		back_rim.mesh = btor
		back_rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		back_rim.position = Vector3(0.0, 0.96, -1.65)
		var brmat := StandardMaterial3D.new()
		brmat.albedo_color = Color(0.92, 0.74, 0.30, 0.35)
		brmat.emission_enabled = true
		brmat.emission = Color(0.92, 0.74, 0.30)
		brmat.emission_energy_multiplier = 0.35
		brmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		brmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		back_rim.material_override = brmat
		vp.add_child(back_rim)

	var pivot := Node3D.new()
	pivot.name = "TurnaroundPivot"
	vp.add_child(pivot)

	# Warm Obsidian-Bronze Dojo Pedestal Base
	var base := MeshInstance3D.new()
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.68 if is_room_slot else 0.70
	bcyl.bottom_radius = 0.78
	bcyl.height = 0.12 if is_room_slot else 0.11
	bcyl.radial_segments = 16 if is_room_slot else 24
	base.mesh = bcyl
	base.position = Vector3(0.0, -0.02, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.10, 0.15, 0.26) if is_room_slot else Color(0.14, 0.10, 0.11)
	bmat.metallic = 0.64 if is_room_slot else 0.58
	bmat.roughness = 0.28 if is_room_slot else 0.30
	base.material_override = bmat
	pivot.add_child(base)

	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rtor := TorusMesh.new()
	rtor.inner_radius = 0.66 if is_room_slot else 0.68
	rtor.outer_radius = 0.74 if is_room_slot else 0.75
	rtor.rings = 20 if is_room_slot else 28
	rtor.ring_segments = 8
	ring.mesh = rtor
	ring.position = Vector3(0.0, 0.04, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = COL_CYAN if is_room_slot else COL_GOLD
	rmat.emission_enabled = true
	rmat.emission = COL_CYAN if is_room_slot else COL_GOLD
	rmat.emission_energy_multiplier = 1.6 if is_room_slot else 1.45
	ring.material_override = rmat
	pivot.add_child(ring)

	var beam: MeshInstance3D = null
	var beam_mat: StandardMaterial3D = null
	if is_room_slot:
		beam = MeshInstance3D.new()
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var beam_mesh := CylinderMesh.new()
		beam_mesh.top_radius = 0.56
		beam_mesh.bottom_radius = 0.72
		beam_mesh.height = 2.6
		beam_mesh.radial_segments = 14
		beam_mesh.cap_top = false
		beam_mesh.cap_bottom = false
		beam.mesh = beam_mesh
		beam.position = Vector3(0.0, 1.32, 0.0)
		beam_mat = StandardMaterial3D.new()
		beam_mat.albedo_color = Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.10)
		beam_mat.emission_enabled = true
		beam_mat.emission = COL_CYAN
		beam_mat.emission_energy_multiplier = 0.85
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = beam_mat
		beam.visible = false
		pivot.add_child(beam)

	var rig_pivot := Node3D.new()
	rig_pivot.position = Vector3(0.0, 0.06 if is_room_slot else 0.05, 0.0)
	rig_pivot.rotation.y = base_yaw
	pivot.add_child(rig_pivot)

	var rig := SDCharacterRig.new()
	rig_pivot.add_child(rig)
	rig.build()
	rig._disable_shadows_recursive(rig)
	if is_room_slot:
		rig.visible = false

	var data := {
		"container": svc,
		"viewport": vp,
		"camera": cam,
		"pivot": pivot,
		"rig_pivot": rig_pivot,
		"rig": rig,
		"ring_mat": rmat,
		"beam": beam,
		"beam_mat": beam_mat,
		"base_yaw": base_yaw,
		"arch": "fist",
		"active": not is_room_slot,
		"form_id": "",
		"rig_scale": 1.0,
		"dragging": false,
		"is_slot": is_room_slot,
	}

	_update_preview_camera_framing(data, "", 1.0, is_room_slot)
	svc.resized.connect(func() -> void:
		_update_preview_camera_framing(data, str(data.get("form_id", "")), float(data.get("rig_scale", 1.0)), is_room_slot)
	)
	return data

func _update_preview_camera_framing(stage: Dictionary, form_id: String, rig_scale: float, is_slot: bool) -> void:
	var cam: Camera3D = stage.get("camera", null)
	if cam == null:
		return
	var svc: SubViewportContainer = stage.get("container", null)
	var vp_sz := svc.size if (svc != null and svc.size.x > 16.0 and svc.size.y > 16.0) else (Vector2(182.0, 290.0) if is_slot else Vector2(160.0, 170.0))
	var aspect := clampf(vp_sz.x / maxf(vp_sz.y, 1.0), 0.42, 2.2)

	var half_w := 1.00 if is_slot else 1.02
	var half_h := 1.14 if is_slot else 1.24
	var target_y := 0.92 if is_slot else 0.98
	var preview_rig_scale := 1.0

	if form_id != "":
		match form_id:
			"susanoo":
				preview_rig_scale = 0.80
				half_w = 1.66
				half_h = 1.32
				target_y = 1.00
			"kaido_dragon":
				preview_rig_scale = 0.72
				half_w = 1.66
				half_h = 1.46
				target_y = 1.18
			"kurama_9tails", "kaido_hybrid":
				preview_rig_scale = 0.88
				half_w = 1.48
				half_h = 1.24
				target_y = 0.96
			_:
				preview_rig_scale = clampf(lerpf(1.0, rig_scale, 0.25), 0.92, 1.10)
				half_w = 1.26
				half_h = 1.20
				target_y = 0.94

	var rig: SDCharacterRig = stage.get("rig", null)
	if rig != null:
		rig.scale = Vector3.ONE * preview_rig_scale

	var fov_deg := 31.0 if is_slot else 34.5
	cam.fov = fov_deg
	var tan_half_v := tan(deg_to_rad(fov_deg * 0.5))
	var dist_v := half_h / tan_half_v
	var dist_h := half_w / (tan_half_v * aspect)
	var dist := clampf(maxf(dist_v, dist_h), 3.6 if is_slot else 4.05, 13.5)
	var cam_y := target_y + clampf((dist - 3.8) * 0.08, 0.14, 0.55)
	cam.look_at_from_position(Vector3(0.0, cam_y, dist), Vector3(0.0, target_y, 0.0), Vector3.UP)

func _apply_emote_shop_camera_framing() -> void:
	if _emote_shop_preview.is_empty() or not bool(_emote_shop_preview.get("ready", false)):
		return
	var cam: Camera3D = _emote_shop_preview.get("camera", null)
	if cam == null:
		return
	var svc: SubViewportContainer = _emote_shop_preview.get("container", null)
	var vp_sz := svc.size if (svc != null and svc.size.x > 16.0 and svc.size.y > 16.0) else Vector2(360.0, 260.0)
	var aspect := clampf(vp_sz.x / maxf(vp_sz.y, 1.0), 0.55, 2.2)

	var rig: SDCharacterRig = _emote_shop_preview.get("rig", null)
	if rig != null:
		rig.scale = Vector3.ONE

	# Full-body head-to-toe + floating crown / jumping Neon-L hologram headroom with generous top & bottom margin
	var fov_deg := 36.0
	var half_h := 1.92
	var half_w := 1.62
	var target_y := 1.30
	cam.fov = fov_deg
	var tan_half_v := tan(deg_to_rad(fov_deg * 0.5))
	var dist_v := half_h / tan_half_v
	var dist_h := half_w / (tan_half_v * aspect)
	var dist := clampf(maxf(dist_v, dist_h), 5.95, 13.5)
	var cam_y := target_y + 0.14
	cam.set_meta("_ui_base_z", dist)
	cam.set_meta("_ui_base_y", cam_y)
	cam.look_at_from_position(Vector3(0.0, cam_y, dist), Vector3(0.0, target_y, 0.0), Vector3.UP)

func _create_3d_preview_stage(interactive_drag: bool, min_size: Vector2) -> Dictionary:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = min_size
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(COL_GOLD, 3, 3))

	var overlay_box := Control.new()
	overlay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay_box.clip_contents = true
	frame.add_child(overlay_box)

	if interactive_drag:
		var hint_bg := PanelContainer.new()
		hint_bg.anchor_left = 1.0
		hint_bg.anchor_right = 1.0
		hint_bg.anchor_top = 0.0
		hint_bg.anchor_bottom = 0.0
		hint_bg.offset_left = -132
		hint_bg.offset_right = -10
		hint_bg.offset_top = 10
		hint_bg.offset_bottom = 30
		hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h_st := StyleBoxFlat.new()
		h_st.bg_color = Color(0.036, 0.052, 0.098, 0.78)
		h_st.border_color = Color(0.92, 0.74, 0.30, 0.45)
		h_st.set_border_width_all(1)
		h_st.set_corner_radius_all(6)
		h_st.content_margin_left = 8
		h_st.content_margin_right = 8
		h_st.content_margin_top = 2
		h_st.content_margin_bottom = 2
		hint_bg.add_theme_stylebox_override("panel", h_st)
		overlay_box.add_child(hint_bg)

		var hint := Label.new()
		hint.text = "◀ 360° 회전 ▶"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(hint, 10, Color(0.86, 0.90, 0.96), 0)
		hint_bg.add_child(hint)

	return {
		"frame": frame,
		"overlay_box": overlay_box,
		"interactive_drag": interactive_drag,
		"ready": false,
		"dragging": false,
		"is_slot": false,
		"form_id": "",
		"rig_scale": 1.0,
	}

func _ensure_single_preview_ready(stage: Dictionary) -> void:
	if stage.is_empty() or bool(stage.get("ready", false)):
		return
	var overlay_box: Control = stage.get("overlay_box", null)
	if overlay_box == null:
		return
	var interactive_drag := bool(stage.get("interactive_drag", false))
	var vp_data := _create_pedestal_viewport_rig(interactive_drag, false, 0.0)
	for k in vp_data.keys():
		stage[k] = vp_data[k]
	stage["ready"] = true
	var svc: SubViewportContainer = stage["container"]
	overlay_box.add_child(svc)
	overlay_box.move_child(svc, 0)
	if interactive_drag:
		svc.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				stage["dragging"] = ev.pressed
			elif ev is InputEventMouseMotion and bool(stage.get("dragging", false)):
				var p: Node3D = stage["pivot"]
				p.rotation.y += ev.relative.x * 0.014
		)
	if _main != null:
		_main._enhance_podium_viewports()
	if stage == _emote_shop_preview:
		# Connected AFTER _enhance_podium_viewports() so our full-body + VFX headroom framing always wins on resize!
		if not svc.resized.is_connected(_apply_emote_shop_camera_framing):
			svc.resized.connect(_apply_emote_shop_camera_framing, CONNECT_DEFERRED)
		_apply_emote_shop_camera_framing()
		call_deferred("_apply_emote_shop_camera_framing")

func ensure_lobby_preview_ready() -> void:
	_ensure_single_preview_ready(_lobby_preview)

func ensure_myroom_preview_ready() -> void:
	_ensure_single_preview_ready(_myroom_preview)

func ensure_custom_lab_preview_ready() -> void:
	_ensure_single_preview_ready(_custom_lab_preview)

func ensure_emote_shop_preview_ready() -> void:
	_ensure_single_preview_ready(_emote_shop_preview)

func ensure_room_podiums_ready() -> void:
	if _room_3d_stage.is_empty():
		return
	if _room_stage_thumb_rect != null and _room_stage_thumb_rect.texture == null and _main != null:
		_room_draft_ensure()
		_room_stage_thumb_rect.texture = _make_stage_thumb_texture(_room_draft_stage)
	if bool(_room_3d_stage.get("slots_ready", false)):
		return
	_room_3d_stage["slots_ready"] = true
	var base_yaws := [0.22, 0.14, -0.14, -0.22]
	var built_slots: Array = []
	for idx in _room_slot_cards.size():
		var sc: Dictionary = _room_slot_cards[idx]
		var clip_host: Control = sc.get("clip_host", null)
		var slot_3d := _create_pedestal_viewport_rig(true, true, base_yaws[idx])
		slot_3d["ready"] = true
		var svc: SubViewportContainer = slot_3d["container"]
		if clip_host != null:
			clip_host.add_child(svc)
			clip_host.move_child(svc, 0)
		var cap_idx := idx
		svc.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					_room_3d_stage["drag_slot"] = cap_idx
				elif int(_room_3d_stage.get("drag_slot", -1)) == cap_idx:
					_room_3d_stage["drag_slot"] = -1
			elif ev is InputEventMouseMotion and int(_room_3d_stage.get("drag_slot", -1)) == cap_idx:
				var rp: Node3D = slot_3d["rig_pivot"]
				rp.rotation.y += ev.relative.x * 0.015
		)
		sc["slot_3d"] = slot_3d
		built_slots.append(slot_3d)
	_room_3d_stage["slots"] = built_slots
	_room_slot_last_sig = ["", "", "", ""]
	if _main != null:
		_main._enhance_podium_viewports()

func _sync_preview_rig(stage: Dictionary) -> void:
	if stage.is_empty() or not bool(stage.get("ready", false)) or not is_instance_valid(_player):
		return
	var acc_col: Color = _player.accessory_cfg.get("color", COL_CYAN)
	var awk_st_now: int = _player.awakening_stage if "awakening_stage" in _player else (1 if _player.is_awakened else 0)
	var bm_now: String = _player.body_morph_id if "body_morph_id" in _player else ""
	var bw_now: String = _player.body_weapon_id if "body_weapon_id" in _player else BODY_MORPH.WEAPON_BARE
	var mp_sig := MY_PAGE_STORE.get_loadout_signature(_active_mypage_loadout) if not _active_mypage_loadout.is_empty() else ""
	var sig := "%s:%s:%s:%d:%d:%s:%d:%s" % [mp_sig, bm_now, bw_now, int(_player.style_id), int(_player.accessory_id), str(_player.is_awakened), awk_st_now, acc_col.to_html()]
	if str(stage.get("last_sig", "")) == sig:
		return
	stage["last_sig"] = sig

	var rig: SDCharacterRig = stage["rig"]
	var rmat: StandardMaterial3D = stage["ring_mat"]
	rmat.albedo_color = acc_col
	rmat.emission = acc_col

	var aw_form := ""
	if not _active_mypage_loadout.is_empty() and rig.has_method("apply_modular_v2_loadout"):
		var mp_cfg := MY_PAGE_STORE.to_assembler_config(_active_mypage_loadout)
		rig.apply_modular_v2_loadout(mp_cfg)
		# Same order as the match rig (_apply_mypage_loadout_to_player): the body-morph pass reuses the My Page body
		# and mounts the equipped weapon on its hands (the v2 rebuild alone left the preview bare-handed).
		var mp_bm := String(MY_PAGE_STORE.get_body_meta(String(mp_cfg["body_id"])).get("body_morph_id", bm_now))
		rig.apply_body_morph_visuals(mp_bm, null, bw_now)
		if _player.is_awakened:
			aw_form = "core_aura"
			rig.set_awakening_form(aw_form, acc_col, int(_player.accessory_id))
		else:
			rig.set_awakening_form("", acc_col)
		# Eyes last: set_awakening_form("") re-applies the body palette, which replaces the head materials the sticker sits on
		EYE_PROJECTOR.apply_to_rig(
			rig,
			String(_active_mypage_loadout.get("eye_style", "eye_male_01_hero")),
			MY_PAGE_STORE.get_eye_transform(_active_mypage_loadout)
		)
	elif bm_now != "":
		rig.apply_body_morph_visuals(bm_now, null, bw_now)
		if _player.is_awakened:
			aw_form = "core_aura"
			rig.set_awakening_form(aw_form, acc_col, int(_player.accessory_id))
		else:
			rig.set_awakening_form("", acc_col)
	else:
		rig.apply_style_visuals(_player.style_id, _player.style_cfg)
		# Build live sculpted 3D accessory meshes directly on preview rig (including torso/shoulders/back/hands/head)
		rig.apply_accessory_visuals(int(_player.accessory_id), acc_col)
		if _player.is_awakened:
			var aw_col := acc_col
			if awk_st_now >= 2 and _player.accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO:
				aw_form = "kaido_hybrid"
				aw_col = Color(0.58, 0.18, 0.98)
			else:
				var aw := CharacterStyleData.get_awakening_info(_player.accessory_id)
				aw_form = str(aw.get("form", ""))
				aw_col = aw.get("color", acc_col)
			rig.set_awakening_form(aw_form, aw_col, int(_player.accessory_id))
		else:
			rig.set_awakening_form("", acc_col)
	var r_scale := rig.get_awakening_rig_scale() if aw_form != "" else 1.0
	stage["form_id"] = aw_form
	stage["rig_scale"] = r_scale
	_update_preview_camera_framing(stage, aw_form, r_scale, bool(stage.get("is_slot", false)))

func _clone_socket_meshes(src: Node3D, dst: Node3D) -> void:
	if src == null or dst == null:
		return
	for old_c in dst.get_children():
		old_c.queue_free()
	for child in src.get_children():
		if child.is_queued_for_deletion():
			continue
		if is_instance_valid(_player) and child == _player.held_item_visual:
			continue
		var dup := child.duplicate()
		if dup != null:
			dst.add_child(dup)

func _get_slot_weapon_archetype(style_id: CharacterStyleData.StyleId, acc_id: CharacterStyleData.AccessoryId) -> String:
	match acc_id:
		CharacterStyleData.AccessoryId.WIND_KATANA, CharacterStyleData.AccessoryId.LOL_ZED, CharacterStyleData.AccessoryId.NARUTO_PAIN:
			return "dual_sword"
		CharacterStyleData.AccessoryId.CYBER_BLADE, CharacterStyleData.AccessoryId.ADMIRAL_LIGHT, CharacterStyleData.AccessoryId.OP_LAW, CharacterStyleData.AccessoryId.OP_SHANKS, CharacterStyleData.AccessoryId.LOL_YASUO:
			return "sword"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER, CharacterStyleData.AccessoryId.LOL_LUX, CharacterStyleData.AccessoryId.OP_KAIDO:
			return "heavy"
	if style_id == CharacterStyleData.StyleId.WIND_SAMURAI:
		return "sword"
	return "fist"

func _cycle_player_accessory(step: int) -> void:
	if not is_instance_valid(_player):
		return
	var bodies := BODY_MORPH.BODY_ORDER
	if bodies.is_empty():
		return
	var cur_bid := _player.body_morph_id if (_player.body_morph_id != "") else BODY_MORPH.get_body_id_for_accessory(int(_player.accessory_id))
	var cur_i := bodies.find(cur_bid)
	if cur_i < 0:
		cur_i = 0
	var next_i := posmod(cur_i + step, bodies.size())
	_equip_player_body(bodies[next_i])
	_sync_net_loadout()
	_refresh_hud()
	_refresh_room_overlay()

func _cycle_player_weapon(step: int) -> void:
	if not is_instance_valid(_player):
		return
	var weps := BODY_MORPH.WEAPON_ORDER
	if weps.is_empty():
		return
	var cur_w := _player.body_weapon_id if ("body_weapon_id" in _player and _player.body_weapon_id != "") else BODY_MORPH.WEAPON_BARE
	var cur_i := weps.find(cur_w)
	if cur_i < 0:
		cur_i = 0
	var next_i := posmod(cur_i + step, weps.size())
	_equip_player_weapon(weps[next_i])
	_sync_net_loadout()
	_refresh_hud()
	_refresh_room_overlay()

func _make_stage_thumb_texture(stage_id: ArenaBuilder.StageId) -> ImageTexture:
	if _room_stage_thumbs.has(stage_id):
		return _room_stage_thumbs[stage_id]
	var w := 256
	var h := 104
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	var is_sky := (stage_id == ArenaBuilder.StageId.SKY_ARENA)
	for py in h:
		var ny := float(py) / float(h - 1)
		for px in w:
			var nx := (float(px) / float(w - 1)) * 2.0 - 1.0
			var c := Color(0.18, 0.45, 0.85)
			if is_sky:
				# Crisp Sky Colosseum gradient + clouds + floating arena & side platforms
				c = Color(0.16, 0.44, 0.86).lerp(Color(0.58, 0.84, 0.99), ny)
				# Distant floating sky gate halo
				var arch_d := absf(sqrt(nx * nx * 1.4 + pow((ny - 0.34) * 1.6, 2.0)) - 0.34)
				if arch_d < 0.025 and ny < 0.56:
					c = c.lerp(Color(0.65, 0.94, 1.0), 0.72)
				# Lower clouds
				var cloud_top := 0.74 + sin(nx * 5.0) * 0.04 + cos(nx * 11.0) * 0.02
				if ny > cloud_top:
					c = c.lerp(Color(0.95, 0.98, 1.0), clampf((ny - cloud_top) * 9.0, 0.0, 0.92))
				# Side floating platforms
				if ny > 0.46 and ny < 0.56 and absf(absf(nx) - 0.56) < 0.16:
					c = Color(0.32, 0.46, 0.68) if ny < 0.52 else Color(0.24, 0.86, 1.0)
				# Main central arena deck + cyan neon trim + gold center circle
				var deck_y := (ny - 0.62) / 0.19
				var deck_x := nx / 0.50
				var radial := sqrt(deck_x * deck_x + deck_y * deck_y)
				if radial < 1.02:
					if radial > 0.90:
						c = Color(0.25, 0.90, 1.0)
					elif radial < 0.36 and radial > 0.28:
						c = Color(1.0, 0.82, 0.26)
					elif radial < 0.28:
						c = Color(0.22, 0.34, 0.52)
					else:
						var grid := (int(floor((nx + 1.0) * 16.0)) + int(floor(ny * 28.0))) % 2
						c = Color(0.36, 0.46, 0.62) if grid == 0 else Color(0.30, 0.40, 0.56)
				elif ny >= 0.63 and ny <= 0.78 and absf(nx) < 0.42:
					c = Color(0.14, 0.20, 0.32)
			elif stage_id == ArenaBuilder.StageId.CLOSED_ARENA:
				# Enclosed Barrier Dojo: obsidian vaulted hall + stone arena + cyan/crimson barrier walls
				c = Color(0.06, 0.08, 0.14).lerp(Color(0.14, 0.16, 0.24), ny)
				# Glowing cyan/crimson barrier wall pillars & energy lattice along top/sides
				if ny > 0.20 and ny < 0.62 and absf(nx) < 0.80:
					var wall_band := absf(ny - 0.36) < 0.018 or absf(ny - 0.50) < 0.016
					var pillar_band := fmod(absf(nx) * 8.0, 1.0) < 0.09
					if absf(nx) > 0.72:
						c = Color(0.96, 0.24, 0.34) if ny < 0.42 else Color(0.22, 0.90, 1.0)
					elif wall_band or pillar_band:
						c = c.lerp(Color(0.24, 0.88, 1.0) if absf(nx) < 0.45 else Color(0.95, 0.28, 0.38), 0.68)
				# Rectangular stone floor + glowing cyan/crimson boundary lines
				if ny >= 0.52 and ny <= 0.88 and absf(nx) <= 0.82:
					var edge_x := absf(nx) > 0.75
					var edge_y := ny < 0.56 or ny > 0.84
					if edge_x or edge_y:
						c = Color(0.96, 0.26, 0.36) if edge_x else Color(0.22, 0.92, 1.0)
					else:
						var tile := (int(floor((nx + 1.0) * 14.0)) + int(floor(ny * 22.0))) % 2
						c = Color(0.25, 0.27, 0.34) if tile == 0 else Color(0.20, 0.22, 0.29)
						var ring_d := sqrt(pow(nx / 0.28, 2.0) + pow((ny - 0.70) / 0.10, 2.0))
						if absf(ring_d - 0.92) < 0.12:
							c = Color(0.26, 0.90, 1.0)
						elif absf(nx) < 0.015 or absf(ny - 0.70) < 0.012:
							c = c.lerp(Color(0.96, 0.34, 0.38), 0.55)
			else:
				# Neon Tower Rooftop: sunset sky + skyscraper silhouettes + golden H helipad
				c = Color(0.18, 0.10, 0.34).lerp(Color(0.95, 0.44, 0.22), pow(ny, 0.9))
				# Skyscraper skyline
				var b_idx := int(floor((nx + 1.0) * 9.0))
				var b_h := 0.38 + float((b_idx * 37) % 5) * 0.08
				if ny > b_h:
					c = Color(0.08, 0.07, 0.14)
					if ((px + py * 3) % 13 == 0) and ny < 0.75:
						c = Color(1.0, 0.56, 0.22) if (b_idx % 2 == 0) else Color(0.26, 0.86, 1.0)
				# Helipad deck
				if ny > 0.54 and ny < 0.84 and absf(nx) < 0.52:
					if ny > 0.75:
						c = Color(0.12, 0.11, 0.18)
					elif absf(nx) > 0.46 or ny < 0.57:
						c = Color(1.0, 0.74, 0.18) if ((px / 6 + py / 4) % 2 == 0) else Color(0.14, 0.12, 0.18)
					else:
						c = Color(0.20, 0.19, 0.28)
						var h_d := sqrt(pow(nx / 0.22, 2.0) + pow((ny - 0.65) / 0.08, 2.0))
						if absf(h_d - 0.90) < 0.14:
							c = Color(1.0, 0.78, 0.20)
						if (absf(absf(nx) - 0.07) < 0.025 and absf(ny - 0.65) < 0.045) or (absf(nx) < 0.07 and absf(ny - 0.65) < 0.012):
							c = Color(1.0, 0.88, 0.38)
			var off := (py * w + px) * 4
			bytes[off] = clampi(int(c.r * 255.0), 0, 255)
			bytes[off + 1] = clampi(int(c.g * 255.0), 0, 255)
			bytes[off + 2] = clampi(int(c.b * 255.0), 0, 255)
			bytes[off + 3] = 255
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	var tex := ImageTexture.create_from_image(img)
	_room_stage_thumbs[stage_id] = tex
	return tex

func _create_waiting_room_3d_stage() -> Dictionary:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(0, 210)
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(COL_ORANGE, 10, 4, 4))

	var overlay_box := Control.new()
	overlay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay_box.clip_contents = true
	frame.add_child(overlay_box)

	return {
		"frame": frame,
		"overlay_box": overlay_box,
		"slots": [],
		"drag_slot": -1,
	}

# The player fights in the My Page body (same build as the fighter), so the My Page look is what they look like
func _mypage_body_is_on_player() -> bool:
	if _active_mypage_loadout.is_empty() or not is_instance_valid(_player) or _player.body_morph_id == "":
		return false
	var mp_body := String(_active_mypage_loadout.get("body_id", ""))
	return String(MY_PAGE_STORE.get_body_meta(mp_body).get("body_morph_id", "")) == _player.body_morph_id

# Mounts the build's default v2 body/head/wig (the look every non-My Page fighter has). assemble_modular_v2 also
# drops the picked skin/hair tints; the body-morph pass after this reuses the body and applies the build palette.
func _reset_room_slot_rig_to_default_look(rig: SDCharacterRig, body_morph_id: String) -> void:
	var dflt := ModularAvatarAssembler._default_v2_loadout_for_body_morph(body_morph_id)
	dflt["apply_toon"] = false
	rig.apply_modular_v2_loadout(dflt)

func _sync_waiting_room_3d_slot(idx: int, active: bool, style_id: CharacterStyleData.StyleId, acc_id: CharacterStyleData.AccessoryId, accent: Color, is_awakened: bool) -> void:
	if _room_3d_stage.is_empty():
		return
	var slots_arr: Array = _room_3d_stage.get("slots", [])
	if idx < 0 or idx >= slots_arr.size():
		return
	var sl: Dictionary = slots_arr[idx]
	if sl.is_empty() or not bool(sl.get("ready", false)):
		return
	var rmat: StandardMaterial3D = sl["ring_mat"]
	var beam: MeshInstance3D = sl["beam"]
	var bmat: StandardMaterial3D = sl["beam_mat"]
	var rig: SDCharacterRig = sl["rig"]
	var sl_vp: SubViewport = sl.get("viewport", null)

	sl["active"] = active
	var ring_col := accent if active else Color(0.22, 0.28, 0.42)
	rmat.albedo_color = ring_col
	rmat.emission = ring_col
	rmat.emission_energy_multiplier = 1.8 if active else 0.65
	beam.visible = active
	if active:
		bmat.albedo_color = Color(accent.r, accent.g, accent.b, 0.09)
		bmat.emission = accent

	# My own podium (1P locally; online, the slot whose peer is me) shows my My Page avatar like the lobby preview
	var is_self_slot := idx == 0
	if _main != null and _main.net != null and _main.net.is_online():
		is_self_slot = idx < _main.net.peers.size() and int((_main.net.peers[idx] as Dictionary).get("peer_id", -1)) == _main.net.my_peer_id
	var slot_bw: String = _player.body_weapon_id if (is_self_slot and is_instance_valid(_player) and "body_weapon_id" in _player) else BODY_MORPH.WEAPON_BARE
	# Only while I fight in my My Page body: an old accessory loadout keeps its own podium look, and a body forced on
	# me (the tutorial equips agile) is drawn as that fighter, not as my My Page body of another build
	var use_mp := is_self_slot and _mypage_body_is_on_player() and rig.has_method("apply_modular_v2_loadout")
	var mp_sig := MY_PAGE_STORE.get_loadout_signature(_active_mypage_loadout) if use_mp else ""
	var sig := "%s:%s:%s:%d:%d:%s:%s" % [mp_sig, str(active), slot_bw, int(style_id), int(acc_id), str(is_awakened), ring_col.to_html()]
	var changed := (_room_slot_last_sig[idx] != sig)
	if changed:
		_room_slot_last_sig[idx] = sig
		rig.visible = active
		if active:
			var slot_bid := BODY_MORPH.get_body_id_for_accessory(int(acc_id))
			var use_bm := (slot_bid != "" and (not is_awakened or (is_instance_valid(_player) and _player.body_morph_id != "")))
			var aw_form := ""
			if use_mp:
				# Same build as _sync_preview_rig: My Page v2 body, the body-morph pass for the weapon, aura, eyes last
				var mp_cfg := MY_PAGE_STORE.to_assembler_config(_active_mypage_loadout)
				var mp_bid := String(MY_PAGE_STORE.get_body_meta(String(mp_cfg["body_id"])).get("body_morph_id", slot_bid))
				var mp_col: Color = BODY_MORPH.get_body_meta(mp_bid).get("color", accent) as Color
				rig.apply_modular_v2_loadout(mp_cfg)
				rig.apply_body_morph_visuals(mp_bid, null, slot_bw)
				if is_awakened:
					aw_form = "core_aura"
					rig.set_awakening_form(aw_form, mp_col, int(acc_id))
				else:
					rig.set_awakening_form("", mp_col)
				EYE_PROJECTOR.apply_to_rig(
					rig,
					String(_active_mypage_loadout.get("eye_style", "eye_male_01_hero")),
					MY_PAGE_STORE.get_eye_transform(_active_mypage_loadout)
				)
				sl["mp_look"] = true
			elif use_bm:
				# If this rig last held my My Page look, the body-morph pass would reuse that body of the same build
				# (can_reuse_for_body) and put my body, head, wig and colours on someone else's podium
				# (online: the host's slot after I join; locally: the AI slot I sat in online). Put the default back first.
				if bool(sl.get("mp_look", false)):
					_reset_room_slot_rig_to_default_look(rig, slot_bid)
					sl["mp_look"] = false
				var bm_col: Color = BODY_MORPH.get_body_meta(slot_bid).get("color", accent) as Color
				rig.apply_body_morph_visuals(slot_bid, null, slot_bw)
				if is_awakened:
					aw_form = "core_aura"
					rig.set_awakening_form(aw_form, bm_col, int(acc_id))
				else:
					rig.set_awakening_form("", bm_col)
			else:
				var st_cfg := CharacterStyleData.get_style_config(style_id)
				var acc_cfg := CharacterStyleData.get_accessory_config(acc_id)
				var acc_col: Color = acc_cfg.get("color", accent)
				rig.apply_style_visuals(style_id, st_cfg)
				rig.apply_accessory_visuals(int(acc_id), acc_col)
				if is_awakened:
					var aw_col := acc_col
					if is_instance_valid(_player) and _player.awakening_stage >= 2 and acc_id == CharacterStyleData.AccessoryId.OP_KAIDO:
						aw_form = "kaido_hybrid"
						aw_col = Color(0.58, 0.18, 0.98)
					else:
						var aw := CharacterStyleData.get_awakening_info(acc_id)
						aw_form = str(aw.get("form", ""))
						aw_col = aw.get("color", acc_col)
					rig.set_awakening_form(aw_form, aw_col, int(acc_id))
				else:
					rig.set_awakening_form("", acc_col)
			rig._disable_shadows_recursive(rig)
			var r_scale := rig.get_awakening_rig_scale() if aw_form != "" else 1.0
			sl["form_id"] = aw_form
			sl["rig_scale"] = r_scale
			sl["arch"] = _get_slot_weapon_archetype(style_id, acc_id)
			var yaw_base := 0.22 if idx == 0 else (0.14 if idx == 1 else (-0.14 if idx == 2 else -0.22))
			if aw_form in ["susanoo", "kaido_dragon"]:
				yaw_base = 0.34 if idx < 2 else -0.34
			sl["base_yaw"] = yaw_base
			_update_preview_camera_framing(sl, aw_form, r_scale, true)
		else:
			sl["form_id"] = ""
			sl["rig_scale"] = 1.0
			_update_preview_camera_framing(sl, "", 1.0, true)

	if sl_vp != null:
		var want_room := (DisplayServer.get_name() != "headless") and _room_overlay != null and _room_overlay.visible
		if not want_room:
			sl_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif active:
			sl_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		elif changed:
			sl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _build_tutorial_banner(top_center: VBoxContainer) -> void:
	_tutorial_banner_panel = PanelContainer.new()
	_tutorial_banner_panel.visible = false
	_tutorial_banner_panel.custom_minimum_size = Vector2(540, 0)
	_tutorial_banner_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := UIShonenTheme.make_panel_box(COL_GOLD, 12, 10, 6, Color(0.08, 0.09, 0.14, 0.96), Color(0.05, 0.05, 0.09, 0.96))
	_tutorial_banner_panel.add_theme_stylebox_override("panel", st)
	top_center.add_child(_tutorial_banner_panel)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 5)
	_tutorial_banner_panel.add_child(tv)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	tv.add_child(hdr_h)

	var step_chip := PanelContainer.new()
	step_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc_st := StyleBoxFlat.new()
	sc_st.bg_color = COL_GOLD
	sc_st.border_color = UIShonenTheme.COL_INK_PURE
	sc_st.set_border_width_all(2)
	sc_st.set_corner_radius_all(3)
	sc_st.content_margin_left = 8
	sc_st.content_margin_right = 8
	sc_st.content_margin_top = 2
	sc_st.content_margin_bottom = 2
	step_chip.add_theme_stylebox_override("panel", sc_st)
	hdr_h.add_child(step_chip)

	_tutorial_step_lbl = Label.new()
	_tutorial_step_lbl.text = "STEP 1 / 6"
	UIShonenTheme.style_bold_label(_tutorial_step_lbl, 13, UIShonenTheme.COL_INK_PURE, 0)
	step_chip.add_child(_tutorial_step_lbl)

	_tutorial_title_lbl = Label.new()
	_tutorial_title_lbl.text = "이동 및 대시"
	_tutorial_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_title_lbl.clip_text = true
	_tutorial_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(_tutorial_title_lbl, 17, UIShonenTheme.COL_IVORY, 2)
	hdr_h.add_child(_tutorial_title_lbl)

	_tutorial_skip_btn = _make_compact_pill_btn("건너뛰기 → 로비", Color(0.26, 0.22, 0.26))
	_tutorial_skip_btn.add_theme_font_size_override("font_size", 12)
	_tutorial_skip_btn.pressed.connect(func() -> void:
		if _main:
			_main.skip_tutorial(true)
	)
	hdr_h.add_child(_tutorial_skip_btn)

	var mid_h := HBoxContainer.new()
	mid_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_h.add_theme_constant_override("separation", 10)
	tv.add_child(mid_h)

	_tutorial_keycaps_box = HBoxContainer.new()
	_tutorial_keycaps_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_keycaps_box.add_theme_constant_override("separation", 5)
	mid_h.add_child(_tutorial_keycaps_box)

	_tutorial_desc_lbl = Label.new()
	_tutorial_desc_lbl.text = "방향키로 이동하고 같은 방향을 두 번 눌러 대시하세요!"
	_tutorial_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(_tutorial_desc_lbl, 14, UIShonenTheme.COL_IVORY)
	mid_h.add_child(_tutorial_desc_lbl)

	var bot_row := HBoxContainer.new()
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_row.add_theme_constant_override("separation", 8)
	tv.add_child(bot_row)

	_tutorial_progress_lbl = Label.new()
	_tutorial_progress_lbl.text = "0 / 1"
	UIShonenTheme.style_bold_label(_tutorial_progress_lbl, 12, COL_GREEN, 1)
	bot_row.add_child(_tutorial_progress_lbl)

	_tutorial_hint_lbl = Label.new()
	_tutorial_hint_lbl.text = "훈련 더미는 먼저 공격하지 않습니다 — 키감을 천천히 익혀보세요!"
	_tutorial_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tutorial_hint_lbl.clip_text = true
	_tutorial_hint_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_regular_label(_tutorial_hint_lbl, 12, COL_SUBTEXT)
	bot_row.add_child(_tutorial_hint_lbl)

func _build_welcome_modal(parent: Control) -> void:
	_welcome_overlay = ColorRect.new()
	_welcome_overlay.name = "WelcomeGuideOverlay"
	_welcome_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_welcome_overlay.color = Color(0.02, 0.02, 0.04, 0.80)
	_welcome_overlay.visible = false
	parent.add_child(_welcome_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_welcome_overlay.add_child(center)

	_welcome_card = _make_screen_panel(COL_GOLD)
	_welcome_card.custom_minimum_size = Vector2(610, 0)
	center.add_child(_welcome_card)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 12)
	_welcome_card.add_child(wv)

	var hdr := _make_panel_header_strip("HeroCraft 처음 오셨나요? 한눈에 가이드", "초보자 안내", COL_GOLD)
	wv.add_child(hdr)

	var intro_lbl := Label.new()
	intro_lbl.text = "HeroCraft는 키보드만으로 즐기는 오리지널 3체형 격투 액션 게임입니다."
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(intro_lbl, 15, UIShonenTheme.COL_IVORY, 0)
	wv.add_child(intro_lbl)

	var tips_box := _make_sub_panel(COL_CYAN)
	wv.add_child(tips_box)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tips_box.add_child(tv)

	for tip_line in [
		"1. 조작법 (마우스 0%): 방향키 이동 · [C] 약공격 · [X] 강공격 · [X+C] 가드 · [V] 점프 · [Z] 록온",
		"2. 3체형 × 공용 무기: 날렵이·평범이·뚱이와 공용 무기 조합으로 완전히 다른 콤보를 즐기세요!",
		"3. 비틱 상점 & 10초 멀티: [★ 비틱 상점]에서 승리/도발 이모션을 뽑고, [방 만들기]로 친구를 초대하세요."
	]:
		var tl := Label.new()
		tl.text = tip_line
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIShonenTheme.style_regular_label(tl, 14, COL_TEXT)
		tv.add_child(tl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	wv.add_child(btn_row)

	var tut_btn := _make_pill_btn("★ 30초 조작 튜토리얼 시작 (추천!)", COL_GREEN, true)
	tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_btn.custom_minimum_size = Vector2(0, 48)
	UIShonenTheme.style_button_font(tut_btn, 16, true, 1)
	tut_btn.pressed.connect(func() -> void:
		_welcome_overlay.visible = false
		_welcome_dismissed = true
		if _main:
			_main.start_tutorial()
	)
	btn_row.add_child(tut_btn)

	var lobby_btn := _make_pill_btn("▶ 바로 로비 입장", COL_BLUE, true)
	lobby_btn.custom_minimum_size = Vector2(180, 48)
	UIShonenTheme.style_button_font(lobby_btn, 15, true, 1)
	lobby_btn.pressed.connect(dismiss_welcome_modal)
	btn_row.add_child(lobby_btn)

func _build_tutorial_complete_modal(parent: Control) -> void:
	_tutorial_complete_overlay = ColorRect.new()
	_tutorial_complete_overlay.name = "TutorialCompleteOverlay"
	_tutorial_complete_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_complete_overlay.color = Color(0.02, 0.02, 0.04, 0.78)
	_tutorial_complete_overlay.visible = false
	parent.add_child(_tutorial_complete_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_complete_overlay.add_child(center)

	var card := _make_screen_panel(COL_GREEN)
	card.custom_minimum_size = Vector2(540, 0)
	center.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	card.add_child(cv)

	var hdr := _make_panel_header_strip("튜토리얼 완료! 준비 완료!", "초보 탈출", COL_GREEN)
	cv.add_child(hdr)

	_tutorial_complete_sub_lbl = Label.new()
	_tutorial_complete_sub_lbl.text = "핵심 6가지 조작을 모두 마스터했습니다! 바로 첫 대전을 즐겨보세요."
	_tutorial_complete_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(_tutorial_complete_sub_lbl, 15, UIShonenTheme.COL_IVORY)
	cv.add_child(_tutorial_complete_sub_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	cv.add_child(btn_row)

	var ai_btn := _make_pill_btn("▶ 입문 AI와 첫 대전 시작!", COL_ORANGE, true)
	ai_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ai_btn.custom_minimum_size = Vector2(0, 48)
	UIShonenTheme.style_button_font(ai_btn, 16, true, 1)
	ai_btn.pressed.connect(func() -> void:
		_tutorial_complete_overlay.visible = false
		if _main:
			_main.start_beginner_duel()
	)
	btn_row.add_child(ai_btn)

	var lobby_btn := _make_pill_btn("◀ 로비로 이동하기", COL_BLUE, true)
	lobby_btn.custom_minimum_size = Vector2(180, 48)
	UIShonenTheme.style_button_font(lobby_btn, 15, true, 1)
	lobby_btn.pressed.connect(func() -> void:
		_tutorial_complete_overlay.visible = false
		show_lobby()
	)
	btn_row.add_child(lobby_btn)

func _build_toast_banner(parent: Control) -> void:
	_lobby_toast_panel = PanelContainer.new()
	_lobby_toast_panel.visible = false
	_lobby_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lobby_toast_panel.anchor_left = 0.5
	_lobby_toast_panel.anchor_right = 0.5
	_lobby_toast_panel.anchor_top = 1.0
	_lobby_toast_panel.anchor_bottom = 1.0
	_lobby_toast_panel.offset_left = -280
	_lobby_toast_panel.offset_right = 280
	_lobby_toast_panel.offset_top = -76
	_lobby_toast_panel.offset_bottom = -28
	_lobby_toast_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(COL_GREEN, 12, 10, 6, Color(0.06, 0.16, 0.12, 0.96), Color(0.04, 0.10, 0.08, 0.96)))
	parent.add_child(_lobby_toast_panel)

	_lobby_toast_lbl = Label.new()
	_lobby_toast_lbl.text = ""
	_lobby_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lobby_toast_lbl.clip_text = true
	_lobby_toast_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_lobby_toast_lbl, 14, UIShonenTheme.COL_IVORY, 0)
	_lobby_toast_panel.add_child(_lobby_toast_lbl)

func _make_beginner_action_card(title_txt: String, sub_txt: String, accent: Color, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 66)
	btn.clip_contents = true
	_set_card_btn_active(btn, true, accent, true)
	btn.pressed.connect(cb)

	var mg := MarginContainer.new()
	mg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mg.add_theme_constant_override("margin_left", 14)
	mg.add_theme_constant_override("margin_right", 10)
	mg.add_theme_constant_override("margin_top", 6)
	mg.add_theme_constant_override("margin_bottom", 6)
	btn.add_child(mg)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	mg.add_child(vb)

	var tl := Label.new()
	tl.text = title_txt
	tl.clip_text = true
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(tl, 15, UIShonenTheme.COL_GOLD_PALE if accent == COL_GREEN else Color.WHITE, 1)
	vb.add_child(tl)

	var sl := Label.new()
	sl.text = sub_txt
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_regular_label(sl, 12, UIShonenTheme.COL_IVORY)
	vb.add_child(sl)
	return btn

# ==============================================================================
# SCREEN 1: CLEAN ELITE-6 ARENA MAIN LOBBY (_lobby_overlay)
# ==============================================================================

func _make_clean_slate_panel(border_col: Color = COL_SLATE_RIM, bg_col: Color = COL_SLATE_PANEL, pad_x: int = 16, pad_y: int = 14, radius: int = 12) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	p.add_theme_stylebox_override("panel", st)
	return p

func _style_clean_slate_pill(btn: Button, active: bool, accent: Color) -> void:
	if btn == null:
		return
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(16)
	st.set_border_width_all(1)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	if active:
		st.bg_color = Color(accent.r * 0.40 + 0.08, accent.g * 0.36 + 0.09, accent.b * 0.34 + 0.14, 0.98)
		st.border_color = COL_GOLD_SOFT if accent == COL_GOLD_SOFT or accent == COL_ORANGE else accent.lightened(0.32)
	else:
		st.bg_color = Color(0.085, 0.115, 0.195, 0.92)
		st.border_color = Color(0.24, 0.31, 0.46, 0.85)
	var hov := st.duplicate()
	hov.bg_color = st.bg_color.lightened(0.10)
	hov.border_color = COL_GOLD_SOFT
	var prs := st.duplicate()
	prs.bg_color = st.bg_color.darkened(0.10)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_color_override("font_color", Color.WHITE if active else Color(0.84, 0.88, 0.95))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

func _style_clean_action_btn(btn: Button, accent: Color, is_primary: bool = false) -> void:
	if btn == null:
		return
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(10)
	st.set_border_width_all(1)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	if is_primary:
		st.bg_color = accent
		st.border_color = Color(1.0, 0.84, 0.42, 0.85)
	else:
		st.bg_color = Color(accent.r * 0.32 + 0.06, accent.g * 0.30 + 0.08, accent.b * 0.34 + 0.14, 0.96)
		st.border_color = Color(accent.r * 0.68 + 0.18, accent.g * 0.68 + 0.18, accent.b * 0.72 + 0.22, 0.88)
	var hov := st.duplicate()
	hov.bg_color = st.bg_color.lightened(0.12)
	hov.border_color = COL_GOLD_SOFT
	var prs := st.duplicate()
	prs.bg_color = st.bg_color.darkened(0.12)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

func _style_clean_hero_card(btn: Button, active: bool, accent: Color) -> void:
	if btn == null:
		return
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(8)
	st.set_border_width_all(1)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	if active:
		st.bg_color = Color(accent.r * 0.28 + 0.075, accent.g * 0.24 + 0.095, accent.b * 0.26 + 0.155, 0.98)
		st.border_color = accent.lightened(0.28)
		st.border_width_top = 2
		st.border_width_bottom = 2
	else:
		st.bg_color = COL_SLATE_CARD
		st.border_color = Color(0.20, 0.26, 0.40, 0.82)
	var hov := st.duplicate()
	hov.bg_color = st.bg_color.lightened(0.08)
	hov.border_color = accent.lightened(0.22) if active else Color(0.45, 0.56, 0.76, 0.90)
	var prs := st.duplicate()
	prs.bg_color = st.bg_color.darkened(0.08)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)

func _build_lobby_screen(parent: Control) -> void:
	_lobby_overlay = ColorRect.new()
	_lobby_overlay.name = "MainLobbyScreen"
	_lobby_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lobby_overlay.color = COL_SLATE_BG
	if DisplayServer.get_name() != "headless":
		UIShonenTheme.apply_shonen_backdrop(_lobby_overlay, Color(0.16, 0.26, 0.48))
		if _lobby_overlay.material is ShaderMaterial:
			var sm := _lobby_overlay.material as ShaderMaterial
			sm.set_shader_parameter("col_center", Color(0.068, 0.098, 0.172, 1.0))
			sm.set_shader_parameter("col_edge", Color(0.020, 0.028, 0.056, 1.0))
			sm.set_shader_parameter("col_slash", Color(0.16, 0.28, 0.54, 1.0))
			sm.set_shader_parameter("col_gold", COL_GOLD_SOFT)
			sm.set_shader_parameter("slash_strength", 0.08)
	_lobby_overlay.visible = false
	parent.add_child(_lobby_overlay)

	# Clear unused legacy enhancement/currency/room-table/challenge references cleanly
	_lobby_rank_lbl = null
	_lobby_currency_lbl = null
	_lobby_enh_title_lbl = null
	_lobby_enh_bonus_lbl = null
	_lobby_enh_pity_bar = null
	_lobby_enh_rate_lbl = null
	_lobby_enh_cost_lbl = null
	_lobby_enh_btn = null
	_lobby_enh_feedback_lbl = null
	_lobby_stat_bars.clear()
	_lobby_stat_vals.clear()
	_lobby_univ_btns.clear()
	_lobby_filter_btns.clear()
	_lobby_room_list_vbox = null
	_lobby_left_deck_tab_btn = null
	_lobby_left_enh_tab_btn = null
	_lobby_left_deck_box = null
	_lobby_left_enh_box = null
	_lobby_tab_challenge_btn = null
	_lobby_tab_custom_btn = null
	_lobby_normal_container = null
	_lobby_challenge_container = null
	_lobby_chal_stage_btns.clear()
	_chal_dynamic_vbox = null
	_lobby_hero_tut_btn = null
	_lobby_hero_friend_btn = null
	_lobby_hero_ai_btn = null
	_lobby_hero_raid_btn = null
	_lobby_bot_h = null
	_lobby_cta_col = null

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_lobby_margin = margin
	_lobby_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	margin.add_child(root_v)

	# --- SLIM TOP BAR (48px): Title + 2 Mode Pills + 2 Right Utility Pills ---
	var top_bar := _make_clean_slate_panel(Color(0.24, 0.32, 0.48, 0.78), Color(0.048, 0.068, 0.122, 0.96), 16, 6, 10)
	top_bar.custom_minimum_size = Vector2(0, 48)
	root_v.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	top_bar.add_child(top_h)

	var title_lbl := Label.new()
	title_lbl.text = "HeroCraft · BioForge"
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(title_lbl, 18, Color(0.96, 0.88, 0.62), 0)
	top_h.add_child(title_lbl)

	var nav_row := HBoxContainer.new()
	nav_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 6)
	top_h.add_child(nav_row)

	_lobby_tab_normal_btn = Button.new()
	_lobby_tab_normal_btn.text = "대전 로비"
	_lobby_tab_normal_btn.focus_mode = Control.FOCUS_ALL
	_lobby_tab_normal_btn.custom_minimum_size = Vector2(92, 32)
	UIShonenTheme.style_button_font(_lobby_tab_normal_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_tab_normal_btn, true, COL_GOLD_SOFT)
	_lobby_tab_normal_btn.pressed.connect(func() -> void: set_lobby_main_tab("normal"))
	nav_row.add_child(_lobby_tab_normal_btn)

	_lobby_mypage_btn = Button.new()
	_lobby_mypage_btn.name = "LobbyMyPageButton"
	_lobby_mypage_btn.text = "★ 마이페이지"
	_lobby_mypage_btn.focus_mode = Control.FOCUS_ALL
	_lobby_mypage_btn.custom_minimum_size = Vector2(110, 32)
	UIShonenTheme.style_button_font(_lobby_mypage_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_mypage_btn, false, COL_ORANGE)
	_lobby_mypage_btn.pressed.connect(open_my_page)
	nav_row.add_child(_lobby_mypage_btn)

	_lobby_tab_challenge_btn = Button.new()
	_lobby_tab_challenge_btn.text = "챌린지 캠페인"
	_lobby_tab_challenge_btn.focus_mode = Control.FOCUS_ALL
	_lobby_tab_challenge_btn.custom_minimum_size = Vector2(104, 32)
	UIShonenTheme.style_button_font(_lobby_tab_challenge_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_tab_challenge_btn, false, COL_ORANGE)
	_lobby_tab_challenge_btn.pressed.connect(toggle_challenge_campaigns)
	_lobby_tab_challenge_btn.visible = CHALLENGE_LAB_GATE.is_challenge_unlocked()
	nav_row.add_child(_lobby_tab_challenge_btn)

	_lobby_tab_room_btn = Button.new()
	_lobby_tab_room_btn.text = "멀티 대기방"
	_lobby_tab_room_btn.focus_mode = Control.FOCUS_ALL
	_lobby_tab_room_btn.custom_minimum_size = Vector2(98, 32)
	UIShonenTheme.style_button_font(_lobby_tab_room_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_tab_room_btn, false, COL_BLUE)
	_lobby_tab_room_btn.pressed.connect(toggle_waiting_room)
	nav_row.add_child(_lobby_tab_room_btn)

	_lobby_emote_shop_btn = Button.new()
	_lobby_emote_shop_btn.text = "★ 비틱 상점"
	_lobby_emote_shop_btn.focus_mode = Control.FOCUS_ALL
	_lobby_emote_shop_btn.custom_minimum_size = Vector2(100, 32)
	UIShonenTheme.style_button_font(_lobby_emote_shop_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_emote_shop_btn, false, COL_GOLD_SOFT)
	_lobby_emote_shop_btn.pressed.connect(toggle_emote_shop)
	nav_row.add_child(_lobby_emote_shop_btn)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 6)
	top_h.add_child(util_row)

	_lobby_settings_btn = Button.new()
	_lobby_settings_btn.text = "♪ 설정 · 배경음"
	_lobby_settings_btn.focus_mode = Control.FOCUS_ALL
	_lobby_settings_btn.custom_minimum_size = Vector2(104, 32)
	UIShonenTheme.style_button_font(_lobby_settings_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_settings_btn, false, COL_CYAN)
	_lobby_settings_btn.pressed.connect(toggle_settings_modal)
	util_row.add_child(_lobby_settings_btn)

	_lobby_profile_btn = Button.new()
	_lobby_profile_btn.text = "전투: 정원 표준"
	_lobby_profile_btn.visible = false
	_lobby_profile_btn.focus_mode = Control.FOCUS_ALL
	_lobby_profile_btn.custom_minimum_size = Vector2(108, 32)
	UIShonenTheme.style_button_font(_lobby_profile_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_profile_btn, true, COL_GOLD)
	_lobby_profile_btn.pressed.connect(func() -> void:
		if _main:
			_main.toggle_combat_profile()
	)
	util_row.add_child(_lobby_profile_btn)
	refresh_combat_profile_ui(false)

	var top_prac_btn := Button.new()
	top_prac_btn.text = "연습장"
	top_prac_btn.focus_mode = Control.FOCUS_ALL
	top_prac_btn.custom_minimum_size = Vector2(72, 32)
	UIShonenTheme.style_button_font(top_prac_btn, 13, false, 0)
	_style_clean_slate_pill(top_prac_btn, false, COL_GREEN)
	top_prac_btn.pressed.connect(func() -> void:
		if _main:
			_main.clear_custom_lab_mode()
			close_all_modals()
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	util_row.add_child(top_prac_btn)

	_lobby_guide_btn = Button.new()
	_lobby_guide_btn.text = "조작법"
	_lobby_guide_btn.focus_mode = Control.FOCUS_ALL
	_lobby_guide_btn.custom_minimum_size = Vector2(72, 32)
	UIShonenTheme.style_button_font(_lobby_guide_btn, 13, false, 0)
	_style_clean_slate_pill(_lobby_guide_btn, false, COL_CYAN)
	_lobby_guide_btn.pressed.connect(open_welcome_modal)
	util_row.add_child(_lobby_guide_btn)

	# --- MAIN 2-COLUMN BODY (~57% Open 3D Stage | ~43% Action & Elite-6 Roster) ---
	var mid_h := HBoxContainer.new()
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_h.add_theme_constant_override("separation", 16)
	root_v.add_child(mid_h)

	# LEFT / CENTER COLUMN: Open 3D Hero Stage + Bottom-Left Nameplate + 4-Slot Tag Deck
	var left_col_panel := PanelContainer.new()
	left_col_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col_panel.size_flags_stretch_ratio = 0.57
	var lc_st := StyleBoxEmpty.new()
	left_col_panel.add_theme_stylebox_override("panel", lc_st)
	_lobby_left_panel = left_col_panel
	mid_h.add_child(left_col_panel)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 12)
	left_col_panel.add_child(left_v)

	# Generous, unobstructed 3D Hero Stage
	_lobby_preview = _create_3d_preview_stage(true, Vector2(360, 260))
	var stage_frame: PanelContainer = _lobby_preview["frame"]
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stage_st := StyleBoxFlat.new()
	stage_st.bg_color = Color(0.028, 0.042, 0.082, 0.98)
	stage_st.border_color = Color(0.92, 0.74, 0.30, 0.45)
	stage_st.set_border_width_all(1)
	stage_st.set_corner_radius_all(12)
	stage_st.set_content_margin_all(2)
	stage_frame.add_theme_stylebox_override("panel", stage_st)
	left_v.add_child(stage_frame)

	# Clean Bottom-Left Hero Nameplate overlay inside 3D Stage
	var stage_overlay: Control = _lobby_preview["overlay_box"]
	var nameplate := PanelContainer.new()
	nameplate.anchor_left = 0.0
	nameplate.anchor_right = 0.0
	nameplate.anchor_top = 1.0
	nameplate.anchor_bottom = 1.0
	nameplate.offset_left = 16
	nameplate.offset_bottom = -14
	nameplate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var np_st := StyleBoxFlat.new()
	np_st.bg_color = Color(0.030, 0.044, 0.084, 0.86)
	np_st.border_color = Color(0.92, 0.74, 0.30, 0.55)
	np_st.border_width_left = 4
	np_st.border_width_top = 1
	np_st.border_width_right = 1
	np_st.border_width_bottom = 1
	np_st.set_corner_radius_all(8)
	np_st.content_margin_left = 14
	np_st.content_margin_right = 16
	np_st.content_margin_top = 8
	np_st.content_margin_bottom = 8
	nameplate.add_theme_stylebox_override("panel", np_st)
	stage_overlay.add_child(nameplate)

	var np_v := VBoxContainer.new()
	np_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np_v.add_theme_constant_override("separation", 4)
	nameplate.add_child(np_v)

	var np_top := HBoxContainer.new()
	np_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np_top.add_theme_constant_override("separation", 10)
	np_v.add_child(np_top)

	_lobby_loadout_lbl = Label.new()
	_lobby_loadout_lbl.text = "날렵이 · 맨손 타격"
	_lobby_loadout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(_lobby_loadout_lbl, 26, Color.WHITE, 0)
	np_top.add_child(_lobby_loadout_lbl)

	var role_chip := PanelContainer.new()
	role_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	role_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lobby_role_chip_style = StyleBoxFlat.new()
	_lobby_role_chip_style.bg_color = Color(0.84, 0.16, 0.24, 0.92)
	_lobby_role_chip_style.set_corner_radius_all(6)
	_lobby_role_chip_style.content_margin_left = 9
	_lobby_role_chip_style.content_margin_right = 9
	_lobby_role_chip_style.content_margin_top = 2
	_lobby_role_chip_style.content_margin_bottom = 2
	role_chip.add_theme_stylebox_override("panel", _lobby_role_chip_style)
	np_top.add_child(role_chip)

	_lobby_role_chip_lbl = Label.new()
	_lobby_role_chip_lbl.text = "공중 연타"
	_lobby_role_chip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_lobby_role_chip_lbl, 12, Color.WHITE, 0)
	role_chip.add_child(_lobby_role_chip_lbl)

	_lobby_univ_lbl = Label.new()
	_lobby_univ_lbl.text = "같은 무기라도 체형마다 완전히 다른 콤보!"
	_lobby_univ_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_regular_label(_lobby_univ_lbl, 13, Color(0.86, 0.90, 0.97))
	np_v.add_child(_lobby_univ_lbl)

	# Clean Compact 3-Weapon + Skill Tome Slot Bar directly beneath pedestal
	var deck_panel := _make_clean_slate_panel(COL_SLATE_RIM, COL_SLATE_PANEL, 14, 10, 10)
	left_v.add_child(deck_panel)

	var deck_v := VBoxContainer.new()
	deck_v.add_theme_constant_override("separation", 8)
	deck_panel.add_child(deck_v)

	var deck_hdr := HBoxContainer.new()
	deck_hdr.add_theme_constant_override("separation", 8)
	deck_v.add_child(deck_hdr)

	var deck_title := Label.new()
	deck_title.text = "공용 무기 & 기술서 슬롯 (체형별 완전 변형)"
	UIShonenTheme.style_bold_label(deck_title, 13, Color(0.96, 0.88, 0.62), 0)
	deck_hdr.add_child(deck_title)

	_lobby_squad_hint_lbl = Label.new()
	_lobby_squad_hint_lbl.text = "같은 무기라도 날렵·평범·뚱이가 완전 변형!"
	_lobby_squad_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_squad_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lobby_squad_hint_lbl.clip_text = true
	_lobby_squad_hint_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_regular_label(_lobby_squad_hint_lbl, 11, Color(0.68, 0.75, 0.88))
	deck_hdr.add_child(_lobby_squad_hint_lbl)

	var squad_row := HBoxContainer.new()
	squad_row.add_theme_constant_override("separation", 10)
	deck_v.add_child(squad_row)

	_lobby_squad_btns.clear()
	_lobby_squad_card_names.clear()
	_lobby_squad_card_roles.clear()
	_lobby_squad_card_badges.clear()
	_lobby_squad_card_bars.clear()
	for slot_i in 4:
		var is_tome_slot := (slot_i >= BODY_MORPH.WEAPON_ORDER.size())
		var w_id := BODY_MORPH.get_weapon_id_by_slot(slot_i) if not is_tome_slot else ""
		var wmeta := BODY_MORPH.get_weapon_meta(w_id) if not is_tome_slot else {}
		var w_col: Color = (wmeta.get("color", COL_GOLD_SOFT) as Color) if not is_tome_slot else COL_PURPLE
		var sb := Button.new()
		sb.text = ""
		sb.focus_mode = Control.FOCUS_ALL
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 56)
		sb.clip_contents = true
		_style_clean_hero_card(sb, slot_i == 0, w_col)
		var cap_slot := slot_i
		sb.pressed.connect(func() -> void:
			if cap_slot >= BODY_MORPH.WEAPON_ORDER.size():
				show_lobby_toast("기술서(Skill Tome) 슬롯: 향후 PVE 던전 파밍 스킬 조합이 추가됩니다!", 3.0)
				return
			if is_instance_valid(_player):
				_equip_player_weapon(BODY_MORPH.get_weapon_id_by_slot(cap_slot))
				_sync_net_loadout()
				_refresh_lobby_loadout_display()
		)
		squad_row.add_child(sb)
		_lobby_squad_btns.append(sb)

		var cm := MarginContainer.new()
		cm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cm.add_theme_constant_override("margin_left", 10)
		cm.add_theme_constant_override("margin_right", 8)
		cm.add_theme_constant_override("margin_top", 6)
		cm.add_theme_constant_override("margin_bottom", 6)
		sb.add_child(cm)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 3)
		cm.add_child(cv)

		var r1 := HBoxContainer.new()
		r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r1.add_theme_constant_override("separation", 5)
		cv.add_child(r1)

		var k_chip := Label.new()
		k_chip.text = "기술서" if is_tome_slot else ("W%d" % (slot_i + 1))
		k_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(k_chip, 11, COL_PURPLE.lightened(0.25) if is_tome_slot else COL_GOLD_SOFT, 0)
		r1.add_child(k_chip)

		var nm_lbl := Label.new()
		nm_lbl.text = "Skill Tome" if is_tome_slot else str(wmeta.get("name", "맨손 타격"))
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm_lbl.clip_text = true
		nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm_lbl, 14, Color(0.86, 0.80, 0.96) if is_tome_slot else Color.WHITE, 0)
		r1.add_child(nm_lbl)
		_lobby_squad_card_names.append(nm_lbl)

		var bd_lbl := Label.new()
		bd_lbl.text = "예정" if is_tome_slot else ("장착" if slot_i == 0 else "")
		bd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(bd_lbl, 10, COL_PURPLE.lightened(0.28) if is_tome_slot else COL_GOLD_SOFT, 0)
		r1.add_child(bd_lbl)
		_lobby_squad_card_badges.append(bd_lbl)

		var r2 := HBoxContainer.new()
		r2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r2.add_theme_constant_override("separation", 6)
		cv.add_child(r2)

		var role_bar := ColorRect.new()
		role_bar.custom_minimum_size = Vector2(14, 4)
		role_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		role_bar.color = w_col
		role_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r2.add_child(role_bar)
		_lobby_squad_card_bars.append(role_bar)

		var rl_lbl := Label.new()
		rl_lbl.text = "PVE 파밍 스킬 조합" if is_tome_slot else str(wmeta.get("badge", "기본 체술"))
		rl_lbl.clip_text = true
		rl_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_regular_label(rl_lbl, 11, Color(0.72, 0.78, 0.88))
		r2.add_child(rl_lbl)
		_lobby_squad_card_roles.append(rl_lbl)

	# RIGHT ACTION & ROSTER PANEL (~43% width, generous 14px spacing)
	var right_panel := _make_clean_slate_panel(COL_SLATE_RIM, COL_SLATE_PANEL, 16, 14, 12)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.43
	_lobby_right_panel = right_panel
	mid_h.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 12)
	right_panel.add_child(rv)

	# Section 1: Elite 6 Hero Grid (2x3)
	var roster_hdr := HBoxContainer.new()
	roster_hdr.add_theme_constant_override("separation", 8)
	rv.add_child(roster_hdr)

	var roster_title := Label.new()
	roster_title.text = "3체형 베이스 선택 (날렵 · 평범 · 뚱)"
	roster_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_bold_label(roster_title, 15, Color.WHITE, 0)
	roster_hdr.add_child(roster_title)

	var roster_sub := Label.new()
	roster_sub.text = "전원 즉시 출전"
	UIShonenTheme.style_bold_label(roster_sub, 11, COL_GOLD_SOFT, 0)
	roster_hdr.add_child(roster_sub)

	_lobby_acc_grid = GridContainer.new()
	_lobby_acc_grid.columns = 1
	_lobby_acc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_acc_grid.add_theme_constant_override("h_separation", 8)
	_lobby_acc_grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(_lobby_acc_grid)
	_rebuild_lobby_accessory_grid()

	# Section 2: 3 Clear Primary Buttons
	var cta_v := VBoxContainer.new()
	cta_v.add_theme_constant_override("separation", 8)
	rv.add_child(cta_v)

	_lobby_quick_btn = Button.new()
	_lobby_quick_btn.text = "▶ 바로 대전 (1:1 AI)"
	_lobby_quick_btn.focus_mode = Control.FOCUS_ALL
	_lobby_quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_quick_btn.custom_minimum_size = Vector2(0, 46)
	UIShonenTheme.style_button_font(_lobby_quick_btn, 16, true, 0)
	_style_clean_action_btn(_lobby_quick_btn, Color(0.90, 0.34, 0.14), true)
	_lobby_quick_btn.pressed.connect(func() -> void:
		if _main:
			_main.clear_custom_lab_mode()
			close_all_modals()
			_main.start_mode(MainGame.GameMode.DUEL_1V1)
	)
	cta_v.add_child(_lobby_quick_btn)

	var sec_row := HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 10)
	cta_v.add_child(sec_row)

	_lobby_multi_btn = Button.new()
	_lobby_multi_btn.text = "멀티 대기방 / 코드 입장"
	_lobby_multi_btn.focus_mode = Control.FOCUS_ALL
	_lobby_multi_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_multi_btn.custom_minimum_size = Vector2(0, 40)
	_lobby_multi_btn.clip_text = true
	_lobby_multi_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_button_font(_lobby_multi_btn, 13, false, 0)
	_style_clean_action_btn(_lobby_multi_btn, COL_BLUE, false)
	_lobby_multi_btn.pressed.connect(func() -> void:
		var code := _lobby_code_edit.text.strip_edges().to_upper() if _lobby_code_edit else ""
		_sync_net_loadout()
		if _main and _main.net and code.length() >= 4:
			if _net_code_edit:
				_net_code_edit.text = code
			var url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
			_main.net.join_room(url, code, _get_player_nickname())
		toggle_waiting_room()
	)
	sec_row.add_child(_lobby_multi_btn)

	_lobby_practice_btn = Button.new()
	_lobby_practice_btn.text = "연습장 입장"
	_lobby_practice_btn.focus_mode = Control.FOCUS_ALL
	_lobby_practice_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_practice_btn.custom_minimum_size = Vector2(0, 40)
	UIShonenTheme.style_button_font(_lobby_practice_btn, 13, false, 0)
	_style_clean_action_btn(_lobby_practice_btn, COL_GREEN, false)
	_lobby_practice_btn.pressed.connect(func() -> void:
		if _main:
			_main.clear_custom_lab_mode()
			close_all_modals()
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	sec_row.add_child(_lobby_practice_btn)

	# Section 3: Slim Room Code Quick Join + Compact Lobby Chat
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 6)
	rv.add_child(code_row)

	var code_lbl := Label.new()
	code_lbl.text = "방 코드"
	UIShonenTheme.style_bold_label(code_lbl, 12, Color(0.76, 0.82, 0.92), 0)
	code_row.add_child(code_lbl)

	_lobby_code_edit = LineEdit.new()
	_lobby_code_edit.placeholder_text = "4자리 (예: A7K2)"
	_lobby_code_edit.max_length = 6
	_lobby_code_edit.custom_minimum_size = Vector2(96, 30)
	_lobby_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_child(_lobby_code_edit)

	var l_join_btn := Button.new()
	l_join_btn.text = "참가"
	l_join_btn.focus_mode = Control.FOCUS_ALL
	l_join_btn.custom_minimum_size = Vector2(60, 30)
	UIShonenTheme.style_button_font(l_join_btn, 12, false, 0)
	_style_clean_action_btn(l_join_btn, COL_GREEN, false)
	l_join_btn.pressed.connect(func() -> void:
		var code := _lobby_code_edit.text.strip_edges().to_upper()
		if _net_code_edit:
			_net_code_edit.text = code
		_sync_net_loadout()
		if _main and _main.net and code.length() >= 4:
			var url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
			_main.net.join_room(url, code, _get_player_nickname())
		toggle_waiting_room()
	)
	code_row.add_child(l_join_btn)

	var l_host_btn := Button.new()
	l_host_btn.text = "방 만들기"
	l_host_btn.focus_mode = Control.FOCUS_ALL
	l_host_btn.custom_minimum_size = Vector2(78, 30)
	UIShonenTheme.style_button_font(l_host_btn, 12, false, 0)
	_style_clean_action_btn(l_host_btn, COL_BLUE, false)
	l_host_btn.pressed.connect(func() -> void:
		_sync_net_loadout()
		_pending_auto_copy_share = true
		if _main and _main.net:
			var url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
			_room_draft_ensure()
			var net_mode := _mode_to_net_str(_room_draft_mode)
			var max_p := 2 if net_mode == "1v1" else 4
			var nick := _get_player_nickname()
			_main.net.create_room(url, nick, "%s의 대전방" % nick, net_mode, max_p, true)
		toggle_waiting_room()
	)
	code_row.add_child(l_host_btn)

	# Compact Lobby Chat
	var chat_box := _make_clean_slate_panel(Color(0.16, 0.22, 0.35, 0.85), Color(0.032, 0.046, 0.088, 0.94), 10, 8, 8)
	chat_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_box.custom_minimum_size = Vector2(0, 96)
	rv.add_child(chat_box)

	var chat_v := VBoxContainer.new()
	chat_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_v.add_theme_constant_override("separation", 6)
	chat_box.add_child(chat_v)

	_lobby_chat_scroll = ScrollContainer.new()
	_lobby_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lobby_chat_scroll.custom_minimum_size = Vector2(0, 36)
	_lobby_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_v.add_child(_lobby_chat_scroll)

	_lobby_chat_vbox = VBoxContainer.new()
	_lobby_chat_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_chat_vbox.add_theme_constant_override("separation", 2)
	_lobby_chat_scroll.add_child(_lobby_chat_vbox)

	var chat_in_row := HBoxContainer.new()
	chat_in_row.add_theme_constant_override("separation", 6)
	chat_v.add_child(chat_in_row)

	_lobby_chat_edit = LineEdit.new()
	_lobby_chat_edit.placeholder_text = "로비 채팅 (Enter 전송)..."
	_lobby_chat_edit.keep_editing_on_text_submit = true
	_lobby_chat_edit.custom_minimum_size = Vector2(100, 28)
	_lobby_chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_chat_edit.text_submitted.connect(_on_lobby_chat_submitted)
	chat_in_row.add_child(_lobby_chat_edit)

	var send_btn := Button.new()
	send_btn.text = "전송"
	send_btn.focus_mode = Control.FOCUS_NONE
	send_btn.custom_minimum_size = Vector2(54, 28)
	UIShonenTheme.style_button_font(send_btn, 12, false, 0)
	_style_clean_action_btn(send_btn, COL_BLUE, false)
	send_btn.pressed.connect(func() -> void: _on_lobby_chat_submitted(_lobby_chat_edit.text))
	chat_in_row.add_child(send_btn)

	_append_chat_line(_lobby_chat_vbox, _lobby_chat_scroll, "[HeroCraft]", "같은 무기(맨손·복싱 글러브·한 자루의 검)도 날렵이·평범이·뚱이에 따라 평타와 콤보가 완전히 달라집니다!", COL_GOLD_SOFT)

func _set_lobby_left_subtab(tab_key: String) -> void:
	_lobby_left_subtab = tab_key
	_refresh_lobby_loadout_display()

func set_lobby_main_tab(tab_key: String) -> void:
	_lobby_main_tab = tab_key
	if _lobby_tab_normal_btn:
		_style_clean_slate_pill(_lobby_tab_normal_btn, true, COL_GOLD_SOFT)
	if _lobby_tab_room_btn:
		_style_clean_slate_pill(_lobby_tab_room_btn, false, COL_BLUE)

func _refresh_challenge_stage_btns() -> void:
	for st_id in _lobby_chal_stage_btns.keys():
		_set_card_btn_active(_lobby_chal_stage_btns[st_id], st_id == _lobby_challenge_stage, COL_GOLD)

func _make_challenge_card(title_txt: String, badge_txt: String, desc_txt: String, accent: Color, primary_lbl: String, primary_cb: Callable, secondary_lbl: String, secondary_cb: Callable) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(accent, 9, 12, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 4)
	row.add_child(left_v)
	var t_lbl := Label.new()
	t_lbl.text = title_txt
	left_v.add_child(t_lbl)
	var d_lbl := Label.new()
	d_lbl.text = desc_txt
	left_v.add_child(d_lbl)
	var btn_col := VBoxContainer.new()
	row.add_child(btn_col)
	var p_btn := _make_pill_btn(primary_lbl, accent, true)
	p_btn.pressed.connect(primary_cb)
	btn_col.add_child(p_btn)
	if secondary_lbl != "" and secondary_cb.is_valid():
		var s_btn := _make_compact_pill_btn(secondary_lbl, Color(0.28, 0.23, 0.26))
		s_btn.pressed.connect(secondary_cb)
		btn_col.add_child(s_btn)
	return card

func _rebuild_lobby_accessory_grid() -> void:
	if _lobby_acc_grid == null:
		return
	for c in _lobby_acc_grid.get_children():
		_lobby_acc_grid.remove_child(c)
		c.queue_free()
	_lobby_acc_btns.clear()
	_lobby_acc_badge_lbls.clear()
	_lobby_acc_card_bars.clear()
	_lobby_acc_card_sub_lbls.clear()

	for a_id in ELITE_SIX_ORDER:
		var meta := _get_elite_hero_meta(int(a_id))
		var acc_col: Color = meta.get("color", COL_GOLD_SOFT) as Color
		var hero_nm := str(meta["name"])
		var role_txt := str(meta["role"])
		var gimmick_txt := str(meta["gimmick"])
		var bid := str(meta.get("body_id", ""))

		var btn := Button.new()
		btn.text = ""
		btn.focus_mode = Control.FOCUS_ALL
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.clip_contents = true
		btn.tooltip_text = "%s (%s) — %s" % [hero_nm, role_txt, gimmick_txt]
		_style_clean_hero_card(btn, false, acc_col)
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				if bid != "":
					_equip_player_body(bid)
				else:
					_player.equip_accessory(a_id)
				_refresh_lobby_loadout_display()
		)
		_lobby_acc_grid.add_child(btn)
		_lobby_acc_btns[a_id] = btn

		var rm := MarginContainer.new()
		rm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rm.add_theme_constant_override("margin_left", 0)
		rm.add_theme_constant_override("margin_right", 10)
		rm.add_theme_constant_override("margin_top", 6)
		rm.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(rm)

		var row_h := HBoxContainer.new()
		row_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_h.add_theme_constant_override("separation", 10)
		rm.add_child(row_h)

		var accent_bar := ColorRect.new()
		accent_bar.custom_minimum_size = Vector2(4, 0)
		accent_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
		accent_bar.color = Color(0.24, 0.30, 0.44, 0.70)
		accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_h.add_child(accent_bar)
		_lobby_acc_card_bars[a_id] = accent_bar

		var card_v := VBoxContainer.new()
		card_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_v.alignment = BoxContainer.ALIGNMENT_CENTER
		card_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_v.add_theme_constant_override("separation", 3)
		row_h.add_child(card_v)

		var top_r := HBoxContainer.new()
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_theme_constant_override("separation", 6)
		card_v.add_child(top_r)

		var nm_lbl := Label.new()
		nm_lbl.text = hero_nm
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm_lbl.clip_text = true
		nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm_lbl, 15, Color.WHITE, 0)
		top_r.add_child(nm_lbl)

		var b_lbl := Label.new()
		b_lbl.text = role_txt
		b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(b_lbl, 11, Color(0.72, 0.78, 0.90), 0)
		top_r.add_child(b_lbl)
		_lobby_acc_badge_lbls[a_id] = b_lbl

		var sub_lbl := Label.new()
		sub_lbl.text = gimmick_txt
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_regular_label(sub_lbl, 11, Color(0.68, 0.75, 0.88))
		card_v.add_child(sub_lbl)
		_lobby_acc_card_sub_lbls[a_id] = sub_lbl

func _add_table_hdr_lbl(parent: HBoxContainer, txt: String, min_w: int, align: HorizontalAlignment, expand: bool = false) -> void:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(min_w, 0)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", COL_SUBTEXT)
	parent.add_child(l)

func _make_lobby_room_row(
	no_txt: String,
	title_txt: String,
	m_tag: String,
	stage_id: ArenaBuilder.StageId,
	players_txt: String,
	status_txt: String,
	status_col: Color,
	accent: Color,
	on_press: Callable
) -> Button:
	var row_btn := Button.new()
	row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_btn.custom_minimum_size = Vector2(0, 44)
	row_btn.focus_mode = Control.FOCUS_ALL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.145, 0.118, 0.136, 0.98)
	st.border_color = UIShonenTheme.COL_INK_PURE
	st.border_width_left = 7
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 3
	st.set_corner_radius_all(2)
	st.shadow_color = Color(0.02, 0.01, 0.02, 0.72)
	st.shadow_size = 2
	st.shadow_offset = Vector2(2, 2)
	var hov := st.duplicate()
	hov.bg_color = Color(0.235, 0.165, 0.155, 0.99)
	hov.border_color = COL_GOLD
	var prs := st.duplicate()
	prs.bg_color = Color(accent.r * 0.42 + 0.08, accent.g * 0.34 + 0.06, accent.b * 0.28 + 0.06, 0.99)
	prs.border_color = COL_GOLD
	var foc := hov.duplicate()
	row_btn.add_theme_stylebox_override("normal", st)
	row_btn.add_theme_stylebox_override("hover", hov)
	row_btn.add_theme_stylebox_override("pressed", prs)
	row_btn.add_theme_stylebox_override("focus", foc)

	var stripe := ColorRect.new()
	stripe.color = accent
	stripe.anchor_left = 0.0
	stripe.anchor_right = 0.0
	stripe.anchor_top = 0.0
	stripe.anchor_bottom = 1.0
	stripe.offset_left = 2
	stripe.offset_right = 7
	stripe.offset_top = 2
	stripe.offset_bottom = -3
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_btn.add_child(stripe)

	var rh := HBoxContainer.new()
	rh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rh.offset_left = 12
	rh.offset_right = -10
	rh.add_theme_constant_override("separation", 8)
	rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_btn.add_child(rh)

	var no_lbl := Label.new()
	no_lbl.text = no_txt
	no_lbl.custom_minimum_size = Vector2(44, 0)
	no_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	no_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(no_lbl, 13, COL_GOLD, 2)
	rh.add_child(no_lbl)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t_lbl.clip_text = true
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(t_lbl, 13, COL_TEXT, 2)
	rh.add_child(t_lbl)

	var mode_chip := PanelContainer.new()
	mode_chip.custom_minimum_size = Vector2(82, 0)
	mode_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mc_st := StyleBoxFlat.new()
	mc_st.bg_color = Color(accent.r * 0.28 + 0.05, accent.g * 0.24 + 0.04, accent.b * 0.22 + 0.05, 0.96)
	mc_st.border_color = UIShonenTheme.COL_INK_PURE
	mc_st.set_border_width_all(1)
	mc_st.skew = Vector2(-0.14, 0.0)
	mc_st.content_margin_left = 6
	mc_st.content_margin_right = 6
	mc_st.content_margin_top = 2
	mc_st.content_margin_bottom = 2
	mode_chip.add_theme_stylebox_override("panel", mc_st)
	rh.add_child(mode_chip)

	var m_lbl := Label.new()
	m_lbl.text = m_tag
	m_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	m_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(m_lbl, 11, accent.lightened(0.32), 1)
	mode_chip.add_child(m_lbl)

	var st_lbl := Label.new()
	st_lbl.text = _short_stage_name(stage_id)
	st_lbl.custom_minimum_size = Vector2(104, 0)
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_lbl.add_theme_font_size_override("font_size", 11)
	st_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	rh.add_child(st_lbl)

	var p_lbl := Label.new()
	p_lbl.text = players_txt
	p_lbl.custom_minimum_size = Vector2(46, 0)
	p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(p_lbl, 12, COL_TEXT, 1)
	rh.add_child(p_lbl)

	var s_lbl := Label.new()
	s_lbl.text = status_txt
	s_lbl.custom_minimum_size = Vector2(64, 0)
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(s_lbl, 11, status_col, 1)
	rh.add_child(s_lbl)

	row_btn.pressed.connect(on_press)
	return row_btn

func _rebuild_lobby_room_list() -> void:
	if _lobby_room_list_vbox == null:
		return
	for f_key in _lobby_filter_btns.keys():
		_set_card_btn_active(_lobby_filter_btns[f_key], f_key == _lobby_active_filter, COL_ORANGE)
	for c in _lobby_room_list_vbox.get_children():
		c.queue_free()

	if _main and _main.net:
		for raw_r in _main.net.public_rooms:
			if not (raw_r is Dictionary):
				continue
			var r: Dictionary = raw_r
			var r_code := str(r.get("code", "")).strip_edges().to_upper()
			if r_code == "":
				continue
			var m_str := str(r.get("mode", "1v1"))
			var m_tag := _mode_tag_from_net(m_str)
			if _lobby_active_filter != "전체" and m_tag != _lobby_active_filter:
				continue
			var st_val := int(r.get("stage", 0))
			var stage_id: ArenaBuilder.StageId = (st_val as ArenaBuilder.StageId) if (st_val in ArenaBuilder.StageId.values()) else ArenaBuilder.StageId.SKY_ARENA
			var in_game := bool(r.get("in_game", false))
			var count_txt := str(r.get("count_text", "%d/%d" % [int(r.get("players", 1)), int(r.get("max_players", 4))]))
			var r_title := str(r.get("title", "%s의 방" % str(r.get("host_name", "Host"))))
			var accent := COL_BLUE if m_str == "2v2" else (COL_GOLD if m_str == "FFA" else COL_CYAN)
			_lobby_room_list_vbox.add_child(_make_lobby_room_row(
				r_code,
				"[LIVE] %s" % r_title,
				m_tag,
				stage_id,
				count_txt,
				"대전중" if in_game else "온라인",
				COL_GOLD if in_game else COL_CYAN,
				accent,
				func() -> void:
					if _net_code_edit:
						_net_code_edit.text = r_code
					_sync_net_loadout()
					if _main and _main.net:
						var url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
						_main.net.join_room(url, r_code, _get_player_nickname())
					toggle_waiting_room()
			))

	for r in PRESET_ROOMS:
		var m_tag := str(r["mode_tag"])
		if _lobby_active_filter != "전체" and m_tag != _lobby_active_filter:
			continue
		_lobby_room_list_vbox.add_child(_make_lobby_room_row(
			str(r["no"]),
			str(r["title"]),
			m_tag,
			r["stage"],
			str(r["players"]),
			str(r["status"]),
			COL_GREEN,
			r["accent"],
			func() -> void:
				if _main:
					_room_draft_ensure()
					_room_draft_mode = r["mode"]
					_room_draft_stage = r["stage"]
				_room_selected_title = "[%s] %s" % [str(r["no"]), str(r["title"])]
				toggle_waiting_room()
		))

func _on_lobby_chat_submitted(raw_text: String) -> void:
	var txt := raw_text.strip_edges()
	if txt != "":
		_lobby_chat_edit.text = ""
		_append_chat_line(_lobby_chat_vbox, _lobby_chat_scroll, "[%s]" % _get_player_nickname(), txt, COL_TEXT)
	if _lobby_chat_edit:
		_lobby_chat_edit.call_deferred("grab_focus")
		_lobby_chat_edit.call_deferred("set_caret_column", _lobby_chat_edit.text.length())

func _append_chat_line(vbox: VBoxContainer, scroll: ScrollContainer, sender: String, msg: String, col: Color) -> void:
	if vbox == null:
		return
	var lbl := Label.new()
	lbl.text = "%s %s" % [sender, msg]
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(lbl, 12, col)
	vbox.add_child(lbl)
	while vbox.get_child_count() > 40:
		vbox.get_child(0).queue_free()
	if scroll:
		scroll.call_deferred("set_v_scroll", 999999)

func _refresh_lobby_loadout_display() -> void:
	if not is_instance_valid(_player) or _lobby_loadout_lbl == null:
		return
	var meta := _get_elite_hero_meta(int(_player.accessory_id))
	var acc_col: Color = meta.get("color", COL_GOLD_SOFT) as Color
	var cur_bid: String = _player.body_morph_id if ("body_morph_id" in _player and _player.body_morph_id != "") else str(meta.get("body_id", BODY_MORPH.BODY_AGILE))
	var cur_wid: String = _player.body_weapon_id if "body_weapon_id" in _player else BODY_MORPH.WEAPON_BARE
	var cur_wmeta := BODY_MORPH.get_weapon_meta(cur_wid)

	_lobby_loadout_lbl.text = "%s · %s" % [str(meta.get("name", "날렵이")), str(cur_wmeta.get("name", "맨손 타격"))]
	if _lobby_role_chip_lbl:
		_lobby_role_chip_lbl.text = _sanitize_ip_text(BODY_MORPH.get_weapon_morph_role_tag(cur_bid, cur_wid))
	if _lobby_role_chip_style:
		_lobby_role_chip_style.bg_color = acc_col.darkened(0.18)
	if _lobby_univ_lbl:
		_lobby_univ_lbl.text = _sanitize_ip_text(BODY_MORPH.get_weapon_morph_summary(cur_bid, cur_wid))
		_lobby_univ_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
	if _lobby_squad_hint_lbl:
		_lobby_squad_hint_lbl.text = "같은 무기라도 체형마다 완전 변형! · C평타 · X꾹(D꾹) · 띄운 뒤 [V]"

	for s_idx in mini(_lobby_squad_btns.size(), 4):
		var sb := _lobby_squad_btns[s_idx]
		sb.visible = true
		if s_idx >= BODY_MORPH.WEAPON_ORDER.size():
			sb.tooltip_text = "기술서 (Skill Tome) — 향후 PVE 파밍으로 스킬 조합 해금 예정"
			if s_idx < _lobby_squad_card_names.size():
				_lobby_squad_card_names[s_idx].text = "Skill Tome"
			if s_idx < _lobby_squad_card_badges.size():
				_lobby_squad_card_badges[s_idx].text = "예정"
			if s_idx < _lobby_squad_card_roles.size():
				_lobby_squad_card_roles[s_idx].text = "PVE 파밍 스킬 조합"
			if s_idx < _lobby_squad_card_bars.size():
				_lobby_squad_card_bars[s_idx].color = COL_PURPLE.darkened(0.15)
			_style_clean_hero_card(sb, false, COL_PURPLE)
			continue
		var w_id := BODY_MORPH.get_weapon_id_by_slot(s_idx)
		var wm := BODY_MORPH.get_weapon_meta(w_id)
		var w_col: Color = wm.get("color", COL_GOLD_SOFT) as Color
		var is_sel := (w_id == cur_wid)
		sb.tooltip_text = "%s — %s" % [str(wm.get("name", "")), _sanitize_ip_text(BODY_MORPH.get_weapon_morph_summary(cur_bid, w_id))]
		if s_idx < _lobby_squad_card_names.size():
			_lobby_squad_card_names[s_idx].text = str(wm.get("name", "맨손 타격"))
		if s_idx < _lobby_squad_card_badges.size():
			_lobby_squad_card_badges[s_idx].text = "장착" if is_sel else ""
		if s_idx < _lobby_squad_card_roles.size():
			_lobby_squad_card_roles[s_idx].text = _sanitize_ip_text(BODY_MORPH.get_weapon_morph_role_tag(cur_bid, w_id))
		if s_idx < _lobby_squad_card_bars.size():
			_lobby_squad_card_bars[s_idx].color = w_col if is_sel else w_col.darkened(0.35)
		_style_clean_hero_card(sb, is_sel, w_col)

	for a_id in _lobby_acc_btns.keys():
		var hmeta := _get_elite_hero_meta(int(a_id))
		var h_col: Color = hmeta.get("color", COL_GOLD_SOFT) as Color
		var h_bid := str(hmeta.get("body_id", BODY_MORPH.BODY_AGILE))
		var is_active: bool = (a_id == _player.accessory_id)
		var role_txt := _sanitize_ip_text(BODY_MORPH.get_weapon_morph_role_tag(h_bid, cur_wid))
		if _lobby_acc_badge_lbls.has(a_id):
			var b_lbl: Label = _lobby_acc_badge_lbls[a_id]
			b_lbl.text = ("출전 중 · %s" % str(hmeta.get("role", ""))) if is_active else str(hmeta.get("role", ""))
			b_lbl.add_theme_color_override("font_color", COL_GOLD_SOFT if is_active else Color(0.68, 0.75, 0.88))
		if _lobby_acc_card_sub_lbls.has(a_id):
			(_lobby_acc_card_sub_lbls[a_id] as Label).text = role_txt
		if _lobby_acc_card_bars.has(a_id):
			(_lobby_acc_card_bars[a_id] as ColorRect).color = h_col if is_active else h_col.darkened(0.35)
		_style_clean_hero_card(_lobby_acc_btns[a_id], is_active, h_col)

	_sync_preview_rig(_lobby_preview)

func _refresh_lobby_overlay() -> void:
	if _lobby_overlay == null:
		return
	refresh_challenge_lab_gate()
	if not _lobby_overlay.visible:
		_lobby_dirty = true
		return
	ensure_lobby_preview_ready()
	_lobby_dirty = false
	_refresh_lobby_loadout_display()


func refresh_challenge_lab_gate() -> void:
	var unlocked := CHALLENGE_LAB_GATE.is_challenge_unlocked()
	if _lobby_tab_challenge_btn != null:
		_lobby_tab_challenge_btn.visible = unlocked
	if not unlocked and _challenge_campaign_overlay != null and _challenge_campaign_overlay.visible:
		_challenge_campaign_overlay.visible = false


func toggle_challenge_campaigns() -> void:
	if _challenge_campaign_overlay == null:
		return
	if not CHALLENGE_LAB_GATE.is_challenge_unlocked():
		refresh_challenge_lab_gate()
		return
	if _challenge_campaign_overlay.visible:
		show_lobby()
		return
	open_challenge_campaigns(_challenge_campaign_selected_id)


func open_challenge_campaigns(campaign_id: String = "") -> bool:
	if _challenge_campaign_overlay == null or not CHALLENGE_LAB_GATE.is_challenge_unlocked():
		refresh_challenge_lab_gate()
		return false
	if campaign_id != "" and not CHALLENGE_DATA.get_campaign(campaign_id).is_empty():
		_challenge_campaign_selected_id = campaign_id
	_hide_all_overlay_screens(false)
	_challenge_campaign_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	_sync_touch_pad_visibility()
	if _main:
		_main.set_menu_open(true)
	_select_challenge_campaign(_challenge_campaign_selected_id)
	_sync_preview_viewports()
	call_deferred("_apply_responsive_layout")
	_focus_control(_challenge_campaign_start_btn)
	return true


func _build_challenge_campaign_modal(parent: Control) -> void:
	_challenge_campaign_overlay = ColorRect.new()
	_challenge_campaign_overlay.name = "ChallengeCampaignScreen"
	_challenge_campaign_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_challenge_campaign_overlay.color = COL_SLATE_BG
	_challenge_campaign_overlay.visible = false
	parent.add_child(_challenge_campaign_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_challenge_campaign_margin = margin
	_challenge_campaign_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# Top Bar
	var top_bar := _make_clean_slate_panel(Color(0.95, 0.52, 0.16, 0.80), Color(0.048, 0.068, 0.122, 0.96), 14, 6, 10)
	top_bar.custom_minimum_size = Vector2(0, 46)
	root_v.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_h)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "챌린지 캠페인 — 오리지널 3체형 도전자 · 거대 보스 레이드 (LAB)"
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(hdr_lbl, 17, Color(0.98, 0.88, 0.58), 0)
	top_h.add_child(hdr_lbl)

	var rule_lbl := Label.new()
	rule_lbl.text = "사기 스킬 0개 · 예고 -> 회피/가드 -> 반격 틈"
	rule_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(rule_lbl, 12, COL_CYAN, 0)
	top_h.add_child(rule_lbl)

	var back_btn := Button.new()
	back_btn.text = "로비로 (Esc)"
	back_btn.focus_mode = Control.FOCUS_ALL
	back_btn.custom_minimum_size = Vector2(104, 30)
	UIShonenTheme.style_button_font(back_btn, 12, false, 0)
	_style_clean_slate_pill(back_btn, false, COL_BLUE)
	back_btn.pressed.connect(show_lobby)
	top_h.add_child(back_btn)

	# 3 Theme Campaign Selector Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	root_v.add_child(tab_row)
	_challenge_campaign_tab_btns.clear()

	for camp in CHALLENGE_DATA.get_all_campaigns():
		var cid := str(camp["id"])
		var accent: Color = camp.get("accent", COL_ORANGE) as Color
		var btn := Button.new()
		btn.text = "[%s] %s (%d스테이지)" % [str(camp.get("universe", "")), str(camp.get("title", cid)), int(camp.get("stage_count", 6))]
		btn.focus_mode = Control.FOCUS_ALL
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		UIShonenTheme.style_button_font(btn, 14, true, 0)
		_style_clean_hero_card(btn, cid == _challenge_campaign_selected_id, accent)
		var cap_id := cid
		btn.pressed.connect(func() -> void: _select_challenge_campaign(cap_id))
		tab_row.add_child(btn)
		_challenge_campaign_tab_btns[cid] = btn

	# Selected Campaign Summary Strip
	var info_panel := _make_clean_slate_panel(COL_SLATE_RIM, COL_SLATE_PANEL, 14, 10, 10)
	root_v.add_child(info_panel)
	var info_v := VBoxContainer.new()
	info_v.add_theme_constant_override("separation", 4)
	info_panel.add_child(info_v)

	var info_r1 := HBoxContainer.new()
	info_r1.add_theme_constant_override("separation", 10)
	info_v.add_child(info_r1)

	_challenge_campaign_title_lbl = Label.new()
	_challenge_campaign_title_lbl.text = "챌린지 스테이지"
	_challenge_campaign_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_title_label(_challenge_campaign_title_lbl, 20, Color.WHITE, 0)
	info_r1.add_child(_challenge_campaign_title_lbl)

	_challenge_campaign_boss_lbl = Label.new()
	_challenge_campaign_boss_lbl.text = "최종 거대 보스"
	UIShonenTheme.style_bold_label(_challenge_campaign_boss_lbl, 13, COL_GOLD_SOFT, 0)
	info_r1.add_child(_challenge_campaign_boss_lbl)

	_challenge_campaign_sub_lbl = Label.new()
	_challenge_campaign_sub_lbl.text = ""
	UIShonenTheme.style_regular_label(_challenge_campaign_sub_lbl, 12, Color(0.76, 0.84, 0.94))
	info_v.add_child(_challenge_campaign_sub_lbl)

	# 6-Stage Grid (2x3)
	var grid_panel := _make_clean_slate_panel(Color(0.20, 0.28, 0.42, 0.80), Color(0.032, 0.046, 0.088, 0.96), 12, 10, 10)
	grid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(grid_panel)

	_challenge_campaign_stage_grid = GridContainer.new()
	_challenge_campaign_stage_grid.columns = 3
	_challenge_campaign_stage_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_challenge_campaign_stage_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_challenge_campaign_stage_grid.add_theme_constant_override("h_separation", 10)
	_challenge_campaign_stage_grid.add_theme_constant_override("v_separation", 10)
	grid_panel.add_child(_challenge_campaign_stage_grid)

	# Bottom Launch Row
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	root_v.add_child(bot_row)

	_challenge_campaign_start_btn = Button.new()
	_challenge_campaign_start_btn.text = "▶ 1스테이지부터 캠페인 출격"
	_challenge_campaign_start_btn.focus_mode = Control.FOCUS_ALL
	_challenge_campaign_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_challenge_campaign_start_btn.custom_minimum_size = Vector2(0, 44)
	UIShonenTheme.style_button_font(_challenge_campaign_start_btn, 15, true, 0)
	_style_clean_action_btn(_challenge_campaign_start_btn, Color(0.90, 0.34, 0.14), true)
	_challenge_campaign_start_btn.pressed.connect(func() -> void:
		if _main:
			_main.clear_custom_lab_mode()
			close_all_modals()
			_main.start_challenge_campaign(_challenge_campaign_selected_id, 1)
	)
	bot_row.add_child(_challenge_campaign_start_btn)

	_challenge_campaign_boss_btn = Button.new()
	_challenge_campaign_boss_btn.text = "▶ 최종 거대 보스전 바로 도전 (Stage 6)"
	_challenge_campaign_boss_btn.focus_mode = Control.FOCUS_ALL
	_challenge_campaign_boss_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_challenge_campaign_boss_btn.custom_minimum_size = Vector2(0, 44)
	UIShonenTheme.style_button_font(_challenge_campaign_boss_btn, 14, true, 0)
	_style_clean_action_btn(_challenge_campaign_boss_btn, COL_BLUE, false)
	_challenge_campaign_boss_btn.pressed.connect(func() -> void:
		if _main:
			var camp := CHALLENGE_DATA.get_campaign(_challenge_campaign_selected_id)
			var last_s := maxi(1, int(camp.get("stage_count", 6)))
			_main.clear_custom_lab_mode()
			close_all_modals()
			_main.start_challenge_campaign(_challenge_campaign_selected_id, last_s)
	)
	bot_row.add_child(_challenge_campaign_boss_btn)

	_select_challenge_campaign(_challenge_campaign_selected_id)


func _select_challenge_campaign(campaign_id: String) -> void:
	var camp := CHALLENGE_DATA.get_campaign(campaign_id)
	if camp.is_empty():
		return
	_challenge_campaign_selected_id = campaign_id
	for cid in _challenge_campaign_tab_btns.keys():
		var c_d := CHALLENGE_DATA.get_campaign(str(cid))
		var accent: Color = c_d.get("accent", COL_ORANGE) as Color
		_style_clean_hero_card(_challenge_campaign_tab_btns[cid] as Button, str(cid) == campaign_id, accent)
	if _challenge_campaign_title_lbl:
		_challenge_campaign_title_lbl.text = "[%s] %s" % [str(camp.get("universe", "")), str(camp.get("title", ""))]
	if _challenge_campaign_boss_lbl:
		_challenge_campaign_boss_lbl.text = str(camp.get("boss_preview_name", ""))
	if _challenge_campaign_sub_lbl:
		_challenge_campaign_sub_lbl.text = "%s  |  스테이지당 1~3분 페이싱  |  현재 선택한 파이터로 출전" % str(camp.get("subtitle", ""))
	_rebuild_challenge_campaign_stages(camp)


func _rebuild_challenge_campaign_stages(camp: Dictionary) -> void:
	if _challenge_campaign_stage_grid == null:
		return
	for ch in _challenge_campaign_stage_grid.get_children():
		_challenge_campaign_stage_grid.remove_child(ch)
		ch.queue_free()
	var camp_id := str(camp.get("id", "grand_line"))
	var camp_accent: Color = camp.get("accent", COL_ORANGE) as Color
	var stages: Array = camp.get("stages", [])
	for st_raw in stages:
		var st: Dictionary = st_raw
		var st_num := int(st.get("stage_num", 1))
		var is_final := bool(st.get("is_final_boss", false))
		var is_mid := bool(st.get("is_mid_boss", false))
		var border_col := COL_GOLD_SOFT if is_final else (camp_accent if is_mid else Color(0.28, 0.38, 0.54, 0.85))
		var card := _make_clean_slate_panel(border_col, Color(0.055, 0.078, 0.138, 0.96), 10, 8, 8)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_challenge_campaign_stage_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var hdr_r := HBoxContainer.new()
		hdr_r.add_theme_constant_override("separation", 6)
		cv.add_child(hdr_r)

		var tag_lbl := Label.new()
		tag_lbl.text = "STAGE %d %s" % [st_num, "[FINAL BOSS]" if is_final else ("[구간 보스]" if is_mid else "")]
		tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_lbl.clip_text = true
		UIShonenTheme.style_bold_label(tag_lbl, 12, COL_GOLD_SOFT if is_final else camp_accent, 0)
		hdr_r.add_child(tag_lbl)

		var par_lbl := Label.new()
		par_lbl.text = "목표 %.0f초" % float(st.get("par_time_sec", 90.0))
		UIShonenTheme.style_regular_label(par_lbl, 10, Color(0.68, 0.76, 0.88))
		hdr_r.add_child(par_lbl)

		var isl_lbl := Label.new()
		isl_lbl.text = str(st.get("island", "스테이지"))
		isl_lbl.clip_text = true
		UIShonenTheme.style_bold_label(isl_lbl, 14, Color.WHITE, 0)
		cv.add_child(isl_lbl)

		var e_names: Array[String] = []
		for e in st.get("enemies", []):
			e_names.append(str((e as Dictionary).get("name", "")))
		var enemy_lbl := Label.new()
		enemy_lbl.text = "출현: %s" % ", ".join(e_names)
		enemy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		enemy_lbl.max_lines_visible = 2
		enemy_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UIShonenTheme.style_regular_label(enemy_lbl, 11, Color(0.84, 0.90, 0.96))
		cv.add_child(enemy_lbl)

		var gim_lbl := Label.new()
		gim_lbl.text = str(st.get("gimmick", ""))
		gim_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gim_lbl.max_lines_visible = 2
		gim_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UIShonenTheme.style_regular_label(gim_lbl, 10, Color(0.64, 0.74, 0.86))
		cv.add_child(gim_lbl)

		var go_btn := Button.new()
		go_btn.text = "Stage %d 출격" % st_num
		go_btn.focus_mode = Control.FOCUS_ALL
		go_btn.custom_minimum_size = Vector2(0, 28)
		UIShonenTheme.style_button_font(go_btn, 12, false, 0)
		_style_clean_action_btn(go_btn, COL_ORANGE if is_final else COL_BLUE, is_final)
		var cap_cid := camp_id
		var cap_st := st_num
		go_btn.pressed.connect(func() -> void:
			if _main:
				_main.clear_custom_lab_mode()
				close_all_modals()
				_main.start_challenge_campaign(cap_cid, cap_st)
		)
		cv.add_child(go_btn)

# ==============================================================================
# SCREEN 2: FULL-SCREEN GETAMPED RED/BLUE WAITING ROOM (_room_overlay)
# ==============================================================================

func _build_waiting_room_screen(parent: Control) -> void:
	_room_overlay = ColorRect.new()
	_room_overlay.name = "WaitingRoomScreen"
	_room_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIShonenTheme.apply_shonen_backdrop(_room_overlay, UIShonenTheme.COL_CRIMSON)
	_room_overlay.visible = false
	parent.add_child(_room_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_room_margin = margin
	_room_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	margin.add_child(root_v)

	# --- TOP BAR: Back-to-Lobby + Room Title + Online 4-Char Code Banner & Copy ---
	var top_bar := _make_header_bar_panel(COL_CRIMSON)
	root_v.add_child(top_bar)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	top_bar.add_child(hdr_h)

	var back_btn := _make_pill_btn("◀ 로비로", Color(0.26, 0.21, 0.24), true)
	back_btn.pressed.connect(show_lobby)
	hdr_h.add_child(back_btn)

	_room_title_lbl = Label.new()
	_room_title_lbl.text = _room_selected_title
	_room_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_title_lbl.clip_text = true
	_room_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(_room_title_lbl, 17, COL_GOLD, 3)
	hdr_h.add_child(_room_title_lbl)

	# Online 4-Char Room Code Banner
	_net_code_box = PanelContainer.new()
	_net_code_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	var cb_st := StyleBoxFlat.new()
	cb_st.bg_color = Color(0.16, 0.11, 0.05, 0.96)
	cb_st.border_color = COL_GOLD
	cb_st.border_width_left = 4
	cb_st.border_width_top = 2
	cb_st.border_width_right = 2
	cb_st.border_width_bottom = 3
	cb_st.skew = Vector2(-0.12, 0.0)
	cb_st.set_corner_radius_all(2)
	cb_st.content_margin_left = 10
	cb_st.content_margin_right = 10
	cb_st.content_margin_top = 4
	cb_st.content_margin_bottom = 4
	_net_code_box.add_theme_stylebox_override("panel", cb_st)
	hdr_h.add_child(_net_code_box)

	var cb_h := HBoxContainer.new()
	cb_h.add_theme_constant_override("separation", 6)
	_net_code_box.add_child(cb_h)

	_net_code_display = Label.new()
	_net_code_display.text = "방 코드: OFFLINE"
	UIShonenTheme.style_bold_label(_net_code_display, 12, COL_GOLD, 2)
	cb_h.add_child(_net_code_display)

	_net_ping_lbl = Label.new()
	_net_ping_lbl.text = "PING --ms"
	_net_ping_lbl.visible = false
	UIShonenTheme.style_bold_label(_net_ping_lbl, 11, COL_GREEN, 1)
	cb_h.add_child(_net_ping_lbl)

	_net_copy_btn = _make_compact_pill_btn("초대 링크 복사", COL_ORANGE)
	_net_copy_btn.visible = false
	_net_copy_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.room_code != "":
			var share_url := NetManager.build_share_url(_main.net.room_code, _net_url_edit.text)
			DisplayServer.clipboard_set(share_url)
			_net_status_lbl.text = "초대 링크 복사 완료! 친구에게 붙여넣기 하세요."
	)
	cb_h.add_child(_net_copy_btn)

	var close_btn := _make_pill_btn("닫기", Color(0.32, 0.24, 0.28), true)
	close_btn.pressed.connect(close_all_modals)
	hdr_h.add_child(close_btn)

	# --- MAIN GETAMPED 2-COLUMN BODY (Left = 3D Podiums + Gear + Chat | Right = Map Card + Rules + Start) ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	root_v.add_child(cols)

	# === LEFT / CENTER COLUMN: SUBTITLE STRIP + PER-SLOT CLIPPED 3D PODIUMS + QUICK GEAR + ROOM CHAT ===
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.size_flags_stretch_ratio = 0.67
	center_col.add_theme_constant_override("separation", 6)
	cols.add_child(center_col)

	_room_summary_panel = PanelContainer.new()
	_room_summary_panel.clip_contents = true
	_room_summary_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_IRON_BORDER, 10, 4))
	center_col.add_child(_room_summary_panel)

	_room_summary_lbl = Label.new()
	_room_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_room_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_room_summary_lbl.clip_text = true
	_room_summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_room_summary_lbl, 12, COL_GOLD, 2)
	_room_summary_panel.add_child(_room_summary_lbl)

	# 1) LIVE 3D PODIUM STAGE WITH 4 INDEPENDENT CLIPPED SLOT SUBVIEWPORTS
	_room_3d_stage = _create_waiting_room_3d_stage()
	var stage_frame: PanelContainer = _room_3d_stage["frame"]
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_frame.size_flags_stretch_ratio = 0.61
	center_col.add_child(stage_frame)

	var stage_overlay_box: Control = _room_3d_stage["overlay_box"]
	var stage_hud_margin := MarginContainer.new()
	stage_hud_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_hud_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	stage_hud_margin.add_theme_constant_override("margin_left", 6)
	stage_hud_margin.add_theme_constant_override("margin_right", 6)
	stage_hud_margin.add_theme_constant_override("margin_top", 5)
	stage_hud_margin.add_theme_constant_override("margin_bottom", 5)
	stage_overlay_box.add_child(stage_hud_margin)

	var stage_hud_v := VBoxContainer.new()
	stage_hud_v.mouse_filter = Control.MOUSE_FILTER_PASS
	stage_hud_v.add_theme_constant_override("separation", 4)
	stage_hud_margin.add_child(stage_hud_v)

	# Top Team / Side Strip with VS badge
	var vs_strip := HBoxContainer.new()
	vs_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_strip.add_theme_constant_override("separation", 8)
	stage_hud_v.add_child(vs_strip)

	_room_left_team_hdr = _make_team_banner_label("BLUE TEAM", COL_BLUE)
	_room_left_team_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_left_team_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_strip.add_child(_room_left_team_hdr)

	var vs_chip := PanelContainer.new()
	vs_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs_st := StyleBoxFlat.new()
	vs_st.bg_color = COL_CRIMSON
	vs_st.border_color = UIShonenTheme.COL_INK_PURE
	vs_st.set_border_width_all(2)
	vs_st.set_corner_radius_all(2)
	vs_st.skew = Vector2(-0.20, 0.0)
	vs_st.content_margin_left = 10
	vs_st.content_margin_right = 10
	vs_st.content_margin_top = 1
	vs_st.content_margin_bottom = 1
	vs_chip.add_theme_stylebox_override("panel", vs_st)
	vs_strip.add_child(vs_chip)

	var vs_lbl := Label.new()
	vs_lbl.text = "VS"
	vs_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(vs_lbl, 13, COL_GOLD, 3)
	vs_chip.add_child(vs_lbl)

	_room_right_team_hdr = _make_team_banner_label("RED TEAM", COL_CRIMSON)
	_room_right_team_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_right_team_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_strip.add_child(_room_right_team_hdr)

	# 4-Column Isolated Clipped Podium Cards
	var slots_row := HBoxContainer.new()
	slots_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slots_row.mouse_filter = Control.MOUSE_FILTER_PASS
	slots_row.add_theme_constant_override("separation", 6)
	stage_hud_v.add_child(slots_row)

	_room_slot_cards.clear()
	var room_slots_arr: Array = []
	for idx in 4:
		var slot_card := _make_player_slot_card(idx)
		slots_row.add_child(slot_card["panel"])
		_room_slot_cards.append(slot_card)
		room_slots_arr.append(slot_card["slot_3d"])
	_room_3d_stage["slots"] = room_slots_arr

	# 2) IN-ROOM QUICK 3-BODY & WEAPON BAR (Live Swap on Pedestal #1)
	var gear_bar := _make_sub_panel(COL_GOLD)
	center_col.add_child(gear_bar)

	var gear_h := HBoxContainer.new()
	gear_h.add_theme_constant_override("separation", 4)
	gear_bar.add_child(gear_h)

	var gear_hdr := Label.new()
	gear_hdr.text = "3체형 · 무기"
	UIShonenTheme.style_bold_label(gear_hdr, 12, COL_GOLD, 2)
	gear_h.add_child(gear_hdr)

	_room_squad_btns.clear()
	for slot_i in 4:
		var is_tome := (slot_i >= BODY_MORPH.BODY_ORDER.size())
		var b_lbl := "기술서" if is_tome else str(BODY_MORPH.get_body_meta(BODY_MORPH.get_body_id_by_slot(slot_i)).get("name", "체형"))
		var sq_btn := _make_card_btn(b_lbl, true)
		sq_btn.custom_minimum_size = Vector2(44, 24)
		sq_btn.add_theme_font_size_override("font_size", 10)
		var cap_slot := slot_i
		sq_btn.pressed.connect(func() -> void:
			if cap_slot >= BODY_MORPH.BODY_ORDER.size():
				show_lobby_toast("기술서(Skill Tome): 향후 PVE 파밍 스킬 조합 슬롯 예정!", 2.8)
				return
			if is_instance_valid(_player):
				_equip_player_body(BODY_MORPH.get_body_id_by_slot(cap_slot))
				_sync_net_loadout()
				_refresh_room_overlay()
		)
		gear_h.add_child(sq_btn)
		_room_squad_btns.append(sq_btn)

	_room_quick_role_lbl = Label.new()
	_room_quick_role_lbl.text = "[날렵이]"
	_room_quick_role_lbl.custom_minimum_size = Vector2(50, 0)
	_room_quick_role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_quick_role_lbl.clip_text = true
	_room_quick_role_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_room_quick_role_lbl, 11, COL_GOLD, 1)
	gear_h.add_child(_room_quick_role_lbl)

	var acc_prev := _make_compact_pill_btn("◀", Color(0.26, 0.21, 0.24))
	acc_prev.pressed.connect(func() -> void: _cycle_player_weapon(-1))
	gear_h.add_child(acc_prev)

	_room_quick_acc_lbl = Label.new()
	_room_quick_acc_lbl.text = "맨손 타격"
	_room_quick_acc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_quick_acc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_quick_acc_lbl.clip_text = true
	_room_quick_acc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_room_quick_acc_lbl, 12, COL_TEXT, 1)
	gear_h.add_child(_room_quick_acc_lbl)

	var acc_next := _make_compact_pill_btn("▶", Color(0.26, 0.21, 0.24))
	acc_next.pressed.connect(func() -> void: _cycle_player_weapon(1))
	gear_h.add_child(acc_next)

	var lobby_gear_btn := _make_compact_pill_btn("체형 · 상점", COL_BLUE)
	lobby_gear_btn.pressed.connect(show_lobby)
	gear_h.add_child(lobby_gear_btn)

	# 3) ROOM CHAT + GETAMPED QUICK MACROS (Guaranteed visible height + pinned input bar!)
	var rchat_panel := _make_screen_panel(UIShonenTheme.COL_WARM_RIM)
	rchat_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rchat_panel.size_flags_stretch_ratio = 0.39
	rchat_panel.custom_minimum_size = Vector2(0, 136)
	rchat_panel.clip_contents = true
	_room_rchat_panel = rchat_panel
	center_col.add_child(rchat_panel)

	var rcv := VBoxContainer.new()
	rcv.add_theme_constant_override("separation", 4)
	rchat_panel.add_child(rcv)

	var rch_top := HBoxContainer.new()
	rch_top.add_theme_constant_override("separation", 5)
	rcv.add_child(rch_top)

	var rch_lbl := Label.new()
	rch_lbl.text = "대기방 채팅"
	rch_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_bold_label(rch_lbl, 11, COL_GOLD, 1)
	rch_top.add_child(rch_lbl)

	for macro in ["레디!", "고고!", "팀전ㄱㄱ", "한판더!"]:
		var m_btn := _make_compact_pill_btn(macro, Color(0.24, 0.19, 0.22))
		m_btn.pressed.connect(func() -> void: _on_room_chat_submitted(macro))
		rch_top.add_child(m_btn)

	var rchat_well := PanelContainer.new()
	rchat_well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rchat_well.custom_minimum_size = Vector2(0, 44)
	rchat_well.add_theme_stylebox_override("panel", UIShonenTheme.make_well_box(UIShonenTheme.COL_INK_PURE, 8, 4))
	rcv.add_child(rchat_well)

	_room_chat_scroll = ScrollContainer.new()
	_room_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rchat_well.add_child(_room_chat_scroll)

	_room_chat_vbox = VBoxContainer.new()
	_room_chat_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_chat_vbox.add_theme_constant_override("separation", 2)
	_room_chat_scroll.add_child(_room_chat_vbox)

	var rc_in := HBoxContainer.new()
	rc_in.add_theme_constant_override("separation", 6)
	rcv.add_child(rc_in)

	_room_chat_edit = LineEdit.new()
	_room_chat_edit.placeholder_text = "대기방 채팅 입력..."
	_room_chat_edit.keep_editing_on_text_submit = true
	_room_chat_edit.custom_minimum_size = Vector2(100, 28)
	_room_chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_chat_edit.text_submitted.connect(_on_room_chat_submitted)
	rc_in.add_child(_room_chat_edit)

	var rc_send := _make_compact_pill_btn("전송", COL_BLUE)
	rc_send.custom_minimum_size = Vector2(54, 28)
	rc_send.pressed.connect(func() -> void: _on_room_chat_submitted(_room_chat_edit.text))
	rc_in.add_child(rc_send)

	_append_chat_line(_room_chat_vbox, _room_chat_scroll, "[안내]", "캐릭터를 드래그해 회전하고 GAME START! 를 누르세요.", COL_SUBTEXT)

	# === RIGHT SIDEBAR: SCROLL-SAFE MAP/MODE/RULES/MULTI + ALWAYS-PINNED GAME START CTA ===
	var right_panel := _make_screen_panel(COL_GOLD)
	right_panel.custom_minimum_size = Vector2(310, 0)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.33
	right_panel.clip_contents = true
	_room_right_panel = right_panel
	cols.add_child(right_panel)

	var rv_outer := VBoxContainer.new()
	rv_outer.add_theme_constant_override("separation", 6)
	right_panel.add_child(rv_outer)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_room_right_scroll = right_scroll
	rv_outer.add_child(right_scroll)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 5)
	right_scroll.add_child(rv)

	rv.add_child(_make_section_label("STAGE · 맵 선택"))
	_room_stage_preview_panel = _make_sub_panel(COL_GOLD)
	rv.add_child(_room_stage_preview_panel)

	var thumb_wrap := Control.new()
	thumb_wrap.custom_minimum_size = Vector2(0, 80)
	thumb_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb_wrap.clip_contents = true
	_room_stage_preview_panel.add_child(thumb_wrap)

	_room_stage_thumb_rect = TextureRect.new()
	_room_stage_thumb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_stage_thumb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_room_stage_thumb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_wrap.add_child(_room_stage_thumb_rect)

	var thumb_cap := PanelContainer.new()
	thumb_cap.anchor_left = 0.0
	thumb_cap.anchor_right = 1.0
	thumb_cap.anchor_top = 1.0
	thumb_cap.anchor_bottom = 1.0
	thumb_cap.offset_top = -36
	thumb_cap.offset_bottom = 0
	var tc_st := StyleBoxFlat.new()
	tc_st.bg_color = Color(0.04, 0.06, 0.12, 0.88)
	tc_st.content_margin_left = 8
	tc_st.content_margin_right = 8
	tc_st.content_margin_top = 2
	tc_st.content_margin_bottom = 2
	thumb_cap.add_theme_stylebox_override("panel", tc_st)
	thumb_wrap.add_child(thumb_cap)

	var cap_v := VBoxContainer.new()
	cap_v.add_theme_constant_override("separation", 0)
	cap_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_cap.add_child(cap_v)

	_room_stage_preview_lbl = Label.new()
	_room_stage_preview_lbl.text = "천공 콜로세움 — 구름 위 결투장"
	_room_stage_preview_lbl.clip_text = true
	_room_stage_preview_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_stage_preview_lbl.add_theme_font_size_override("font_size", 11)
	_room_stage_preview_lbl.add_theme_color_override("font_color", COL_GOLD)
	cap_v.add_child(_room_stage_preview_lbl)

	_room_stage_sub_lbl = Label.new()
	_room_stage_sub_lbl.text = "중앙 광장 + 좌우 부유섬 · 장외 링아웃 활성"
	_room_stage_sub_lbl.clip_text = true
	_room_stage_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_stage_sub_lbl.add_theme_font_size_override("font_size", 9)
	_room_stage_sub_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	cap_v.add_child(_room_stage_sub_lbl)

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 3)
	rv.add_child(st_row)
	var st_defs := [
		[ArenaBuilder.StageId.SKY_ARENA, 0.86],
		[ArenaBuilder.StageId.ROOFTOP_RING, 0.90],
		[ArenaBuilder.StageId.CLOSED_ARENA, 1.24],
	]
	for st_def in st_defs:
		var st_id: ArenaBuilder.StageId = st_def[0]
		var btn := _make_card_btn(_short_stage_name(st_id), true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_stretch_ratio = float(st_def[1])
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_size_override("font_size", 10)
		for sb_name in ["normal", "hover", "pressed", "focus"]:
			var sb := btn.get_theme_stylebox(sb_name)
			if sb is StyleBoxFlat:
				var sbf := sb as StyleBoxFlat
				sbf.content_margin_left = 4
				sbf.content_margin_right = 4
		btn.pressed.connect(func() -> void:
			if _main:
				if _main.net and _main.net.is_online() and not _main.net.is_host():
					return
				_room_draft_ensure()
				_room_draft_stage = st_id
				if _main.net and _main.net.is_host():
					_main.net.update_room_settings("", "", 0, int(st_id), -1)
				_refresh_room_overlay()
		)
		st_row.add_child(btn)
		_room_stage_btns[st_id] = btn

	rv.add_child(_make_section_label("MODE · 게임 모드"))
	var mode_grid := GridContainer.new()
	mode_grid.columns = 3
	mode_grid.add_theme_constant_override("h_separation", 4)
	mode_grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(mode_grid)
	var mode_defs := [
		[MainGame.GameMode.DUEL_1V1, "1:1 듀얼"],
		[MainGame.GameMode.FFA_4P, "4인 난투"],
		[MainGame.GameMode.TEAM_2V2, "2:2 팀전"],
		[MainGame.GameMode.CHALLENGE, "챌린지"],
		[MainGame.GameMode.HQ_TRAINING, "연습장"],
	]
	for md in mode_defs:
		var m_id: MainGame.GameMode = md[0]
		var btn := _make_card_btn(md[1], true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func() -> void:
			if _main:
				if _main.net and _main.net.is_online() and not _main.net.is_host():
					return
				_room_draft_ensure()
				_room_draft_mode = m_id
				if _main.net and _main.net.is_host():
					var net_m := _mode_to_net_str(m_id)
					_main.net.update_room_settings("", net_m, 2 if net_m == "1v1" else 4, int(_room_draft_stage), -1)
				_refresh_room_overlay()
		)
		mode_grid.add_child(btn)
		_room_mode_btns[m_id] = btn

	rv.add_child(_make_section_label("규칙 · 스톡 · 아이템"))
	var rule_row := HBoxContainer.new()
	rule_row.add_theme_constant_override("separation", 4)
	rv.add_child(rule_row)
	for s_val in [1, 3, 5]:
		var btn := _make_card_btn("%d스톡" % s_val, true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func() -> void:
			if _main:
				_room_draft_ensure()
				_room_draft_stocks = s_val
				_refresh_room_overlay()
		)
		rule_row.add_child(btn)
		_room_stock_btns[s_val] = btn
	_room_item_btn = _make_card_btn("아이템 ON", true)
	_room_item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_item_btn.add_theme_font_size_override("font_size", 12)
	_room_item_btn.pressed.connect(func() -> void:
		if _main:
			_room_draft_ensure()
			_room_draft_items = not _room_draft_items
			_refresh_room_overlay()
	)
	rule_row.add_child(_room_item_btn)

	rv.add_child(_make_section_label("AI 난이도 선택"))
	var ai_row := HBoxContainer.new()
	ai_row.add_theme_constant_override("separation", 4)
	rv.add_child(ai_row)
	_room_ai_diff_btns.clear()
	for d_pair in [
		[EnemyAIFighter.Difficulty.EASY, "입문 (추천)"],
		[EnemyAIFighter.Difficulty.NORMAL, "보통"],
		[EnemyAIFighter.Difficulty.HARD, "고수"],
	]:
		var d_val: EnemyAIFighter.Difficulty = d_pair[0]
		var d_btn := _make_card_btn(str(d_pair[1]), true)
		d_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_btn.add_theme_font_size_override("font_size", 12)
		d_btn.pressed.connect(func() -> void:
			if _main:
				_main.set_ai_difficulty(d_val)
				_refresh_room_overlay()
		)
		ai_row.add_child(d_btn)
		_room_ai_diff_btns[d_val] = d_btn

	# Compact Online Multiplay Box (collapsible URL settings)
	var net_box := _make_sub_panel(UIShonenTheme.COL_WARM_RIM)
	rv.add_child(net_box)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 4)
	net_box.add_child(nv)

	nv.add_child(_make_section_label("친구 초대 · 4자리 방 코드"))

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 4)
	nv.add_child(name_row)

	_net_name_edit = LineEdit.new()
	_net_name_edit.text = "플레이어"
	_net_name_edit.placeholder_text = "닉네임"
	_net_name_edit.custom_minimum_size = Vector2(54, 28)
	_net_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_name_edit.text_changed.connect(func(_t: String) -> void:
		_refresh_hud()
		_refresh_lobby_loadout_display()
		_refresh_room_overlay()
	)
	name_row.add_child(_net_name_edit)

	var host_btn := _make_compact_pill_btn("방 만들고 링크 복사", Color(0.16, 0.54, 0.94))
	host_btn.pressed.connect(func() -> void:
		_sync_net_loadout()
		_pending_auto_copy_share = true
		if _main and _main.net:
			_room_draft_ensure()
			var net_mode := _mode_to_net_str(_room_draft_mode)
			var max_p := 2 if net_mode == "1v1" else 4
			var nick := _get_player_nickname()
			_main.net.create_room(_net_url_edit.text, nick, "%s의 대전방" % nick, net_mode, max_p, true)
	)
	name_row.add_child(host_btn)

	_room_adv_btn = _make_compact_pill_btn("고급 서버 설정", Color(0.28, 0.22, 0.26))
	_room_adv_btn.pressed.connect(func() -> void:
		if _room_net_adv_box:
			_room_net_adv_box.visible = not _room_net_adv_box.visible
	)
	name_row.add_child(_room_adv_btn)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 4)
	nv.add_child(act_row)

	_net_code_edit = LineEdit.new()
	_net_code_edit.placeholder_text = "4자리코드"
	_net_code_edit.max_length = 6
	_net_code_edit.custom_minimum_size = Vector2(54, 28)
	_net_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var q_room := NetManager.get_web_query_param("room").to_upper()
	if q_room != "":
		_net_code_edit.text = q_room
	act_row.add_child(_net_code_edit)

	var join_btn := _make_compact_pill_btn("참가", Color(0.20, 0.70, 0.42))
	join_btn.pressed.connect(func() -> void:
		_sync_net_loadout()
		if _main and _main.net:
			_main.net.join_room(_net_url_edit.text, _net_code_edit.text, _get_player_nickname())
	)
	act_row.add_child(join_btn)

	var disc_btn := _make_compact_pill_btn("끊기", Color(0.60, 0.24, 0.28))
	disc_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.disconnect_room()
	)
	act_row.add_child(disc_btn)

	_net_lobby_actions_row = HBoxContainer.new()
	_net_lobby_actions_row.visible = false
	_net_lobby_actions_row.add_theme_constant_override("separation", 4)
	nv.add_child(_net_lobby_actions_row)

	_net_ready_btn = _make_compact_pill_btn("준비 READY", COL_GREEN)
	_net_ready_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_ready_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.is_online():
			_main.net.toggle_ready()
			_refresh_room_overlay()
	)
	_net_lobby_actions_row.add_child(_net_ready_btn)

	_net_team_blue_btn = _make_compact_pill_btn("BLUE", COL_BLUE)
	_net_team_blue_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.is_online():
			_main.net.set_team("BLUE")
			_refresh_room_overlay()
	)
	_net_lobby_actions_row.add_child(_net_team_blue_btn)

	_net_team_red_btn = _make_compact_pill_btn("RED", COL_CRIMSON)
	_net_team_red_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.is_online():
			_main.net.set_team("RED")
			_refresh_room_overlay()
	)
	_net_lobby_actions_row.add_child(_net_team_red_btn)

	_room_net_adv_box = VBoxContainer.new()
	_room_net_adv_box.visible = false
	_room_net_adv_box.add_theme_constant_override("separation", 4)
	nv.add_child(_room_net_adv_box)

	var adv_row := HBoxContainer.new()
	adv_row.add_theme_constant_override("separation", 4)
	_room_net_adv_box.add_child(adv_row)

	_net_url_edit = LineEdit.new()
	var q_relay := NetManager.get_web_query_param("relay")
	_net_url_edit.text = q_relay if q_relay != "" else NetManager.DEFAULT_RELAY_URL
	_net_url_edit.placeholder_text = NetManager.PUBLIC_RELAY_URL
	_net_url_edit.custom_minimum_size = Vector2(54, 28)
	_net_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adv_row.add_child(_net_url_edit)

	var pub_btn := _make_compact_pill_btn("온라인", Color(0.18, 0.48, 0.84))
	pub_btn.pressed.connect(func() -> void: _net_url_edit.text = NetManager.PUBLIC_RELAY_URL)
	adv_row.add_child(pub_btn)

	var loc_btn := _make_compact_pill_btn("로컬", Color(0.28, 0.34, 0.46))
	loc_btn.pressed.connect(func() -> void: _net_url_edit.text = NetManager.LOCAL_RELAY_URL)
	adv_row.add_child(loc_btn)

	_net_status_lbl = Label.new()
	_net_status_lbl.text = "오프라인 (솔로 / AI 대전)"
	_net_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(_net_status_lbl, 12, COL_SUBTEXT)
	nv.add_child(_net_status_lbl)

	# GIANT GAME START CTA (always pinned at bottom-right OUTSIDE scroll!)
	_net_start_btn = _make_pill_btn("전투 시작! (GAME START)", COL_ORANGE, true)
	_net_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_start_btn.custom_minimum_size = Vector2(0, 46)
	UIShonenTheme.style_button_font(_net_start_btn, 17, true, 1)
	_net_start_btn.pressed.connect(func() -> void:
		if _main:
			if _main.net and _main.net.is_online():
				if not _main.net.is_host():
					show_lobby_toast("방장이 전투 시작을 누르면 미준비 상태라도 강제 동기화로 자동 입장합니다!", 2.8)
					return
				_sync_net_loadout()
				_room_draft_ensure()
				var target_m := _room_draft_mode
				if _main.net.peers.size() >= 2:
					# Prevent Challenge/PVE solo fallback from stranding online guests in the waiting room!
					if target_m in [MainGame.GameMode.CHALLENGE, MainGame.GameMode.TOWER, MainGame.GameMode.RAID]:
						target_m = MainGame.GameMode.TEAM_2V2 if _main.net.peers.size() >= 3 else MainGame.GameMode.DUEL_1V1
						_room_draft_mode = target_m
						var net_m := _mode_to_net_str(target_m)
						_main.net.update_room_settings("", net_m, 2 if net_m == "1v1" else 4, int(_room_draft_stage), 1)
						show_lobby_toast("멀티 방 인원(%d명) 전원 동시 입장을 위해 온라인 대전(%s)으로 시작합니다!" % [_main.net.peers.size(), _mode_tag_from_net(net_m)], 2.8)
					_commit_room_draft_to_main()  # 시작 패킷이 _main 의 스테이지·스톡·아이템을 읽는다
					close_all_modals()
					_main.start_online_match(target_m)
					return
			# '전투 시작'에서만 대기방에서 고른 값이 실제 경기 규칙이 된다
			_commit_room_draft_to_main()
			var solo_m := _main.current_mode
			close_all_modals()
			if solo_m == MainGame.GameMode.CHALLENGE:
				# 대기방 '챌린지' = 스토리 챕터. 지난 캠페인 플래그를 끊고, 방에서 고른 스테이지로 연다.
				_main.start_story_chapter("", int(_main.selected_stage))
			else:
				_main.start_mode(solo_m)
	)
	rv_outer.add_child(_net_start_btn)

func _on_room_chat_submitted(raw_text: String) -> void:
	var txt := raw_text.strip_edges()
	if txt != "":
		_room_chat_edit.text = ""
		if _main and _main.net and _main.net.is_online():
			_main.net.send_chat(txt)
		else:
			_append_chat_line(_room_chat_vbox, _room_chat_scroll, "[%s]" % _get_player_nickname(), txt, COL_TEXT)
	if _room_chat_edit:
		_room_chat_edit.call_deferred("grab_focus")
		_room_chat_edit.call_deferred("set_caret_column", _room_chat_edit.text.length())

func _make_team_banner_label(title: String, accent: Color) -> Label:
	var l := Label.new()
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(l, 12, accent.lightened(0.24), 2)
	return l

func _make_player_slot_card(idx: int) -> Dictionary:
	var base_yaws := [0.22, 0.14, -0.14, -0.22]
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.02, 0.04, 1.0)
	st.border_color = COL_BLUE if idx < 2 else COL_CRIMSON
	st.border_width_left = 2
	st.border_width_top = 3
	st.border_width_right = 2
	st.border_width_bottom = 3
	st.set_corner_radius_all(2)
	st.set_content_margin_all(3)
	p.add_theme_stylebox_override("panel", st)

	var clip_host := Control.new()
	clip_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_host.clip_contents = true
	clip_host.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(clip_host)

	var slot_3d := {
		"ready": false,
		"idx": idx,
		"base_yaw": base_yaws[idx],
		"active": false,
		"form_id": "",
		"rig_scale": 1.0,
		"is_slot": true,
	}

	var hud_pad := MarginContainer.new()
	hud_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_pad.add_theme_constant_override("margin_left", 5)
	hud_pad.add_theme_constant_override("margin_right", 5)
	hud_pad.add_theme_constant_override("margin_top", 5)
	hud_pad.add_theme_constant_override("margin_bottom", 5)
	clip_host.add_child(hud_pad)

	var outer_v := VBoxContainer.new()
	outer_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_theme_constant_override("separation", 4)
	hud_pad.add_child(outer_v)

	# Top row: Slanted Shonen Slot Ribbon + READY/HOST stamp
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 4)
	outer_v.add_child(top)

	var badge_panel := PanelContainer.new()
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bst := StyleBoxFlat.new()
	bst.bg_color = COL_BLUE if idx < 2 else COL_CRIMSON
	bst.border_color = UIShonenTheme.COL_INK_PURE
	bst.set_border_width_all(2)
	bst.set_corner_radius_all(2)
	bst.skew = Vector2(-0.18, 0.0)
	bst.content_margin_left = 6
	bst.content_margin_right = 6
	bst.content_margin_top = 1
	bst.content_margin_bottom = 1
	badge_panel.add_theme_stylebox_override("panel", bst)
	top.add_child(badge_panel)

	var badge_lbl := Label.new()
	badge_lbl.text = "%dP" % (idx + 1)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(badge_lbl, 10, Color.WHITE, 2)
	badge_panel.add_child(badge_lbl)

	var team_lbl := Label.new()
	team_lbl.text = ""
	team_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	team_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	team_lbl.clip_text = true
	UIShonenTheme.style_bold_label(team_lbl, 10, COL_GOLD if idx < 2 else COL_CRIMSON, 1)
	top.add_child(team_lbl)

	var ready_pill := PanelContainer.new()
	ready_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.08, 0.28, 0.16, 0.94)
	rst.border_color = UIShonenTheme.COL_INK_PURE
	rst.set_border_width_all(2)
	rst.set_corner_radius_all(2)
	rst.skew = Vector2(-0.14, 0.0)
	rst.content_margin_left = 5
	rst.content_margin_right = 5
	rst.content_margin_top = 1
	rst.content_margin_bottom = 1
	ready_pill.add_theme_stylebox_override("panel", rst)
	top.add_child(ready_pill)

	var ready_lbl := Label.new()
	ready_lbl.text = "READY"
	ready_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(ready_lbl, 9, COL_GREEN, 1)
	ready_pill.add_child(ready_lbl)

	# Middle clear window over 3D fighter podium
	var open_mid := CenterContainer.new()
	open_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	open_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(open_mid)

	var open_hint_lbl := Label.new()
	open_hint_lbl.text = "+ 빈 슬롯"
	open_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	open_hint_lbl.visible = false
	open_hint_lbl.add_theme_font_size_override("font_size", 11)
	open_hint_lbl.add_theme_color_override("font_color", Color(0.62, 0.56, 0.54, 0.72))
	open_mid.add_child(open_hint_lbl)

	# Bottom bold Shonen lacquer nameplate
	var nameplate := PanelContainer.new()
	nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nst := StyleBoxFlat.new()
	nst.bg_color = Color(0.075, 0.055, 0.072, 0.94)
	nst.border_color = COL_BLUE if idx < 2 else COL_CRIMSON
	nst.border_width_top = 3
	nst.border_width_left = 2
	nst.border_width_right = 2
	nst.border_width_bottom = 2
	nst.set_corner_radius_all(2)
	nst.content_margin_left = 6
	nst.content_margin_right = 6
	nst.content_margin_top = 3
	nst.content_margin_bottom = 3
	nameplate.add_theme_stylebox_override("panel", nst)
	outer_v.add_child(nameplate)

	var np_v := VBoxContainer.new()
	np_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np_v.add_theme_constant_override("separation", 1)
	nameplate.add_child(np_v)

	var name_lbl := Label.new()
	name_lbl.text = "대기 슬롯"
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(name_lbl, 12, COL_TEXT, 2)
	np_v.add_child(name_lbl)

	var loadout_lbl := Label.new()
	loadout_lbl.text = "날렵이 · 맨손 타격"
	loadout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_lbl.clip_text = true
	loadout_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	loadout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loadout_lbl.add_theme_font_size_override("font_size", 10)
	loadout_lbl.add_theme_color_override("font_color", COL_TEXT)
	np_v.add_child(loadout_lbl)

	var squad_lbl := Label.new()
	squad_lbl.text = "3체형 · 공용 무기 · 기술서(예정)"
	squad_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	squad_lbl.clip_text = true
	squad_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	squad_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_lbl.add_theme_font_size_override("font_size", 9)
	squad_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	np_v.add_child(squad_lbl)

	return {
		"panel": p,
		"clip_host": clip_host,
		"slot_3d": slot_3d,
		"style": st,
		"badge_style": bst,
		"badge_lbl": badge_lbl,
		"ready_style": rst,
		"team_lbl": team_lbl,
		"name_lbl": name_lbl,
		"ready_lbl": ready_lbl,
		"loadout_lbl": loadout_lbl,
		"squad_lbl": squad_lbl,
		"open_hint_lbl": open_hint_lbl,
		"nameplate_style": nst,
	}

func _format_single_fighter_weapon_line() -> String:
	var cur_bw := _player.body_weapon_id if (is_instance_valid(_player) and "body_weapon_id" in _player and _player.body_weapon_id != "") else BODY_MORPH.WEAPON_BARE
	var w_name := str(BODY_MORPH.get_weapon_meta(cur_bw).get("name", "맨손 타격"))
	return "공용 무기: %s · 기술서(예정)" % w_name

func _refresh_room_overlay() -> void:
	if _main == null or _room_overlay == null:
		return
	if not _room_overlay.visible:
		_room_dirty = true
		return
	_room_draft_ensure()  # 대기방은 진행 중 경기 규칙이 아니라 대기방 초안을 보여 준다
	ensure_room_podiums_ready()
	_room_dirty = false
	for m_id in _room_mode_btns.keys():
		_set_card_btn_active(_room_mode_btns[m_id], m_id == _room_draft_mode, COL_CYAN)
	for st_id in _room_stage_btns.keys():
		var s_btn: Button = _room_stage_btns[st_id]
		var st_col := COL_CYAN if st_id == ArenaBuilder.StageId.CLOSED_ARENA else COL_GOLD
		_set_card_btn_active(s_btn, st_id == _room_draft_stage, st_col)
		for sb_name in ["normal", "hover", "pressed", "focus"]:
			var sb := s_btn.get_theme_stylebox(sb_name)
			if sb is StyleBoxFlat:
				var sbf := sb as StyleBoxFlat
				sbf.content_margin_left = 4
				sbf.content_margin_right = 4
	for s_val in _room_stock_btns.keys():
		_set_card_btn_active(_room_stock_btns[s_val], s_val == _room_draft_stocks, COL_GREEN)
	for d_val in _room_ai_diff_btns.keys():
		var d_col := COL_GREEN if d_val == EnemyAIFighter.Difficulty.EASY else (COL_CRIMSON if d_val == EnemyAIFighter.Difficulty.HARD else COL_CYAN)
		_set_card_btn_active(_room_ai_diff_btns[d_val], d_val == _main.selected_ai_difficulty, d_col)
	_room_item_btn.text = "아이템 ON" if _room_draft_items else "아이템 OFF"
	_set_card_btn_active(_room_item_btn, _room_draft_items, COL_GREEN)

	if _room_title_lbl:
		_room_title_lbl.text = _room_selected_title

	if _room_stage_thumb_rect:
		_room_stage_thumb_rect.texture = _make_stage_thumb_texture(_room_draft_stage)

	if _room_stage_preview_lbl:
		if _room_draft_stage == ArenaBuilder.StageId.SKY_ARENA:
			_room_stage_preview_lbl.text = "천공 콜로세움 — 구름 위 2.4배 결투장"
			_room_stage_preview_lbl.add_theme_color_override("font_color", COL_GOLD)
			if _room_stage_sub_lbl:
				_room_stage_sub_lbl.text = "중앙 광장 + 좌우 부유섬 · 장외 링아웃 활성"
		elif _room_draft_stage == ArenaBuilder.StageId.CLOSED_ARENA:
			_room_stage_preview_lbl.text = "결계 격투장 (번지 없음 · 벽꽝)"
			_room_stage_preview_lbl.add_theme_color_override("font_color", COL_CYAN)
			if _room_stage_sub_lbl:
				_room_stage_sub_lbl.text = "4면 결계벽 · 낙사 0% · 순수 벽콤보 진검승부"
		else:
			_room_stage_preview_lbl.text = "네온 타워 옥상 — 초고속 링아웃 아레나"
			_room_stage_preview_lbl.add_theme_color_override("font_color", COL_ORANGE)
			if _room_stage_sub_lbl:
				_room_stage_sub_lbl.text = "사방 난간 번지 주의 · 쾌속 추격 난투장"

	var is_team := (_room_draft_mode == MainGame.GameMode.TEAM_2V2)
	if _room_left_team_hdr and _room_right_team_hdr:
		if is_team:
			_room_left_team_hdr.text = "◆ BLUE TEAM"
			_room_right_team_hdr.text = "◆ RED TEAM"
		elif _room_draft_mode == MainGame.GameMode.CHALLENGE:
			_room_left_team_hdr.text = "◆ 도전자"
			_room_right_team_hdr.text = "◆ 3-WAVE 보스"
		else:
			_room_left_team_hdr.text = "◆ 1P · 2P 포디움"
			_room_right_team_hdr.text = "◆ 3P · 4P 포디움"

	var roster_desc := ""
	match _room_draft_mode:
		MainGame.GameMode.DUEL_1V1:
			roster_desc = "1:1 듀얼 — 오리지널 3체형 진검승부!"
		MainGame.GameMode.FFA_4P:
			roster_desc = "4인 개인 난투 — 최후의 1인이 남을 때까지!"
		MainGame.GameMode.TEAM_2V2:
			roster_desc = "2:2 팀전 — BLUE vs RED 협동전!"
		MainGame.GameMode.CHALLENGE:
			roster_desc = "3-WAVE 챌린지 — 거대 보스 레이드 도전!"
		MainGame.GameMode.HQ_TRAINING:
			roster_desc = "연습장 — 무한 MP & 3체형 콤보 연습!"
	_room_summary_lbl.text = "%s  |  %s  |  %d스톡  |  아이템 %s" % [roster_desc, _short_stage_name(_room_draft_stage), _room_draft_stocks, "ON" if _room_draft_items else "OFF"]

	var my_style_id := _player.style_id if is_instance_valid(_player) else CharacterStyleData.StyleId.BRAWLER
	var my_acc_id := _player.accessory_id if is_instance_valid(_player) else CharacterStyleData.AccessoryId.RUBBER_FIST
	var my_awakened := _player.is_awakened if is_instance_valid(_player) else false
	var my_bid := _player.body_morph_id if (is_instance_valid(_player) and "body_morph_id" in _player and _player.body_morph_id != "") else BODY_MORPH.get_body_id_for_accessory(int(my_acc_id))
	if my_bid == "":
		my_bid = BODY_MORPH.BODY_BALANCED
	var my_bmeta := BODY_MORPH.get_body_meta(my_bid)
	var my_bw := _player.body_weapon_id if (is_instance_valid(_player) and "body_weapon_id" in _player and _player.body_weapon_id != "") else BODY_MORPH.WEAPON_BARE
	var my_wmeta := BODY_MORPH.get_weapon_meta(my_bw)
	var my_body_name := str(my_bmeta.get("name", "평범이"))
	var my_w_name := str(my_wmeta.get("name", "맨손 타격"))
	var my_acc := "%s · %s" % [my_body_name, my_w_name]
	var my_nick := _get_player_nickname()

	for s_idx in mini(_room_squad_btns.size(), 4):
		var sq_btn := _room_squad_btns[s_idx]
		if s_idx < BODY_MORPH.BODY_ORDER.size():
			var s_bid := BODY_MORPH.get_body_id_by_slot(s_idx)
			var bm := BODY_MORPH.get_body_meta(s_bid)
			sq_btn.text = str(bm.get("name", "체형"))
			sq_btn.tooltip_text = "%s — %s" % [str(bm.get("name", "")), _sanitize_ip_text(str(bm.get("gimmick", "")))]
			_set_card_btn_active(sq_btn, s_bid == my_bid, bm.get("color", COL_GOLD) as Color)
		else:
			sq_btn.text = "기술서"
			sq_btn.tooltip_text = "기술서 (Skill Tome) — 향후 PVE 파밍 스킬 조합 슬롯 예정"
			_set_card_btn_active(sq_btn, false, COL_PURPLE)
	if _room_quick_role_lbl:
		_room_quick_role_lbl.text = "[%s]" % my_body_name
	if _room_quick_acc_lbl:
		_room_quick_acc_lbl.text = my_w_name

	var is_online := (_main.net != null and _main.net.is_online())
	if _net_lobby_actions_row:
		_net_lobby_actions_row.visible = is_online
	if _net_ping_lbl:
		_net_ping_lbl.visible = is_online
		if is_online and _main.net.current_ping_ms >= 0:
			var p_ms := _main.net.current_ping_ms
			_net_ping_lbl.text = "PING %dms" % p_ms
			_net_ping_lbl.add_theme_color_override("font_color", COL_GREEN if p_ms < 80 else (COL_GOLD if p_ms < 160 else COL_CRIMSON))
		elif is_online:
			_net_ping_lbl.text = "PING --ms"
	if is_online:
		_net_code_display.text = "ROOM CODE: %s" % _main.net.room_code
		_net_copy_btn.visible = true
		if _net_ready_btn:
			_net_ready_btn.text = "준비 완료 ★" if _main.net.my_ready else "준비 READY (선택)"
		if _net_team_blue_btn:
			_net_team_blue_btn.visible = is_team
			_net_team_blue_btn.text = "★ BLUE" if _main.net.my_team == "BLUE" else "BLUE"
		if _net_team_red_btn:
			_net_team_red_btn.visible = is_team
			_net_team_red_btn.text = "★ RED" if _main.net.my_team == "RED" else "RED"
		for idx in 4:
			var sc: Dictionary = _room_slot_cards[idx]
			var is_connected := idx < _main.net.peers.size()
			var p: Dictionary = _main.net.peers[idx] if is_connected else {}
			var p_team := str(p.get("team", "NONE")).to_upper()
			if is_team and not (p_team in ["BLUE", "RED"]):
				p_team = "BLUE" if idx < 2 else "RED"
			var team_tag := p_team if (is_team and p_team in ["BLUE", "RED"]) else ""
			var accent := (COL_BLUE if p_team == "BLUE" else COL_CRIMSON) if is_team else (COL_CYAN if idx == 0 else COL_GOLD)
			sc["style"].border_color = accent if is_connected else Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, 0.55)
			sc["nameplate_style"].border_color = accent if is_connected else COL_BORDER
			sc["badge_style"].bg_color = accent.darkened(0.18) if is_connected else Color(0.10, 0.12, 0.18)
			sc["badge_style"].border_color = accent.lightened(0.35) if is_connected else COL_BORDER
			sc["badge_lbl"].text = "%dP" % (idx + 1)
			sc["team_lbl"].text = team_tag
			sc["team_lbl"].add_theme_color_override("font_color", accent.lightened(0.2))
			sc["open_hint_lbl"].visible = not is_connected
			if is_connected:
				var pid := int(p.get("peer_id", -1))
				var is_self := (pid == _main.net.my_peer_id)
				var is_h := bool(p.get("is_host", false))
				var is_ready := bool(p.get("ready", false))
				var ac_raw := int(p.get("acc", int(my_acc_id)))
				var p_ac_id: CharacterStyleData.AccessoryId = my_acc_id if is_self else ((ac_raw as CharacterStyleData.AccessoryId) if (ac_raw in ELITE_SIX_ORDER) else CharacterStyleData.AccessoryId.RUBBER_FIST)
				var p_st_id: CharacterStyleData.StyleId = my_style_id if is_self else (CharacterStyleData.get_mercenary_native_style(p_ac_id) as CharacterStyleData.StyleId)
				var p_meta := _get_elite_hero_meta(int(p_ac_id))
				var p_ac_name := my_acc if is_self else ("%s · %s" % [str(p_meta.get("name", "평범이")), str(p_meta.get("role", "3체형"))])
				sc["name_lbl"].text = "%s %s" % ["★" if is_h else "●", str(p.get("name", "Player"))]
				sc["name_lbl"].add_theme_color_override("font_color", COL_GOLD if is_h else COL_TEXT)
				sc["ready_lbl"].text = "HOST ★" if is_h else ("READY ★" if is_ready else "미준비")
				var rcol := COL_GOLD if is_h else (COL_GREEN if is_ready else COL_ORANGE)
				sc["ready_lbl"].add_theme_color_override("font_color", rcol)
				sc["ready_style"].border_color = rcol
				sc["ready_style"].bg_color = Color(rcol.r * 0.24, rcol.g * 0.22, rcol.b * 0.16, 0.92)
				sc["loadout_lbl"].text = p_ac_name
				sc["loadout_lbl"].add_theme_color_override("font_color", accent.lightened(0.28))
				if sc.has("squad_lbl") and sc["squad_lbl"] != null:
					sc["squad_lbl"].text = _format_single_fighter_weapon_line() if is_self else ("준비 완료" if (is_h or is_ready) else "미준비 (시작 시 자동 합류)")
				_sync_waiting_room_3d_slot(idx, true, p_st_id, p_ac_id, accent, is_self and my_awakened)
			else:
				sc["name_lbl"].text = "빈 슬롯"
				sc["name_lbl"].add_theme_color_override("font_color", COL_SUBTEXT)
				sc["ready_lbl"].text = "EMPTY"
				sc["ready_lbl"].add_theme_color_override("font_color", COL_SUBTEXT)
				sc["ready_style"].border_color = COL_BORDER
				sc["ready_style"].bg_color = Color(0.08, 0.10, 0.16, 0.85)
				sc["loadout_lbl"].text = "4자리 코드로 친구 초대"
				if sc.has("squad_lbl") and sc["squad_lbl"] != null:
					sc["squad_lbl"].text = "3체형 참가 대기"
				_sync_waiting_room_3d_slot(idx, false, my_style_id, my_acc_id, accent, false)
		var r_sum: Dictionary = _main.net.get_ready_summary()
		var unready_cnt := int(r_sum.get("unready_guests", 0))
		var guest_cnt := int(r_sum.get("guests", 0))
		var unready_names: Array = r_sum.get("unready_names", [])
		if _main.net.is_host():
			_net_start_btn.disabled = false
			if unready_cnt > 0:
				_net_start_btn.text = "전원 강제 시작! (미준비 %d명 포함 · %d명)" % [unready_cnt, _main.net.peers.size()]
				if _net_status_lbl:
					_net_status_lbl.text = "미준비 게스트(%s)가 있습니다. 지금 시작해도 강제 동기화로 전원 입장됩니다." % ", ".join(unready_names)
					_net_status_lbl.add_theme_color_override("font_color", COL_ORANGE.lightened(0.2))
			elif guest_cnt > 0:
				_net_start_btn.text = "전원 준비 완료! GAME START (%d명)" % _main.net.peers.size()
				if _net_status_lbl:
					_net_status_lbl.text = "전원 준비 완료! 지금 바로 온라인 대전을 시작하세요."
					_net_status_lbl.add_theme_color_override("font_color", COL_GREEN)
			else:
				_net_start_btn.text = "GAME START!  (솔로/AI 시작 · 친구 대기)"
				if _net_status_lbl:
					_net_status_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
		else:
			_net_start_btn.disabled = true
			if _main.net.my_ready:
				_net_start_btn.text = "준비 완료 ★ — 방장 시작 대기 중..."
				if _net_status_lbl:
					_net_status_lbl.text = "준비 완료! 방장이 전투 시작을 누르면 즉시 동시 입장합니다."
					_net_status_lbl.add_theme_color_override("font_color", COL_GREEN)
			else:
				_net_start_btn.text = "미준비 상태 · [준비 READY] 권장 (시작 시 자동 입장)"
				if _net_status_lbl:
					_net_status_lbl.text = "현재 미준비 상태입니다. [준비 READY]를 누르거나 방장이 시작하면 강제 동기화로 자동 입장됩니다."
					_net_status_lbl.add_theme_color_override("font_color", COL_ORANGE.lightened(0.2))
		call_deferred("_apply_responsive_layout")
	else:
		_net_code_display.text = "로컬 / AI 대기방"
		_net_copy_btn.visible = false
		var presets := _get_local_slot_preview(_room_draft_mode, my_nick, my_acc, my_style_id, my_acc_id)
		for idx in 4:
			var sc: Dictionary = _room_slot_cards[idx]
			var info: Dictionary = presets[idx]
			var accent: Color = info["accent"]
			var is_act := bool(info["active"])
			sc["style"].border_color = accent if is_act else Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, 0.45)
			sc["nameplate_style"].border_color = accent if is_act else COL_BORDER
			sc["badge_style"].bg_color = accent.darkened(0.18) if is_act else Color(0.10, 0.12, 0.18)
			sc["badge_style"].border_color = accent.lightened(0.32) if is_act else COL_BORDER
			sc["badge_lbl"].text = str(info["tag"])
			sc["team_lbl"].text = ""
			sc["open_hint_lbl"].visible = not is_act
			sc["name_lbl"].text = str(info["name"])
			sc["name_lbl"].add_theme_color_override("font_color", COL_GOLD if idx == 0 else (COL_TEXT if is_act else COL_SUBTEXT))
			sc["ready_lbl"].text = str(info["status"])
			var rcol := COL_GREEN if is_act else COL_SUBTEXT
			sc["ready_lbl"].add_theme_color_override("font_color", rcol)
			sc["ready_style"].border_color = rcol if is_act else COL_BORDER
			sc["ready_style"].bg_color = Color(0.08, 0.30, 0.18, 0.90) if is_act else Color(0.08, 0.10, 0.16, 0.85)
			sc["loadout_lbl"].text = str(info["loadout"])
			sc["loadout_lbl"].add_theme_color_override("font_color", accent.lightened(0.28) if is_act else COL_SUBTEXT)
			if sc.has("squad_lbl") and sc["squad_lbl"] != null:
				sc["squad_lbl"].text = str(info.get("squad", ""))
			var s_style_id: CharacterStyleData.StyleId = info.get("style_id", my_style_id)
			var s_acc_id: CharacterStyleData.AccessoryId = info.get("acc_id", my_acc_id)
			_sync_waiting_room_3d_slot(idx, is_act, s_style_id, s_acc_id, accent, my_awakened and idx == 0)
		if _net_start_btn:
			_net_start_btn.disabled = false
			_net_start_btn.text = "전투 시작! (GAME START)"
		call_deferred("_apply_responsive_layout")

func _get_local_slot_preview(
	mode: MainGame.GameMode,
	nick: String,
	acc: String,
	p_style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER,
	p_acc_id: CharacterStyleData.AccessoryId = CharacterStyleData.AccessoryId.RUBBER_FIST
) -> Array[Dictionary]:
	var p1 := {
		"tag": "1P BLUE" if mode == MainGame.GameMode.TEAM_2V2 else "1P HOST",
		"name": "나 (%s)" % nick,
		"loadout": acc,
		"squad": _format_single_fighter_weapon_line(),
		"status": "READY",
		"active": true,
		"accent": COL_BLUE if mode == MainGame.GameMode.TEAM_2V2 else COL_GOLD,
		"style_id": p_style_id,
		"acc_id": p_acc_id,
	}
	match mode:
		MainGame.GameMode.TEAM_2V2:
			return [
				p1,
				{"tag": "2P BLUE", "name": "[BLUE] AI 평범이", "loadout": "평범이 · 지상 바운딩", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_BLUE, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.RUBBER_FIST},
				{"tag": "3P RED", "name": "[RED] AI 뚱이", "loadout": "뚱이 · 땅찍 고딜", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.OP_KAIDO},
				{"tag": "4P RED", "name": "[RED] AI 날렵이", "loadout": "날렵이 · 공중 연타", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.SPY, "acc_id": CharacterStyleData.AccessoryId.LOL_LEESIN},
			]
		MainGame.GameMode.FFA_4P:
			return [
				p1,
				{"tag": "2P AI", "name": "AI 평범이", "loadout": "평범이 · 지상 바운딩", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_ORANGE, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.RUBBER_FIST},
				{"tag": "3P AI", "name": "AI 뚱이", "loadout": "뚱이 · 땅찍 고딜", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.OP_KAIDO},
				{"tag": "4P AI", "name": "AI 날렵이", "loadout": "날렵이 · 공중 연타", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_CYAN, "style_id": CharacterStyleData.StyleId.SPY, "acc_id": CharacterStyleData.AccessoryId.LOL_LEESIN},
			]
		MainGame.GameMode.CHALLENGE:
			return [
				p1,
				{"tag": "WAVE 1", "name": "선봉 날렵이", "loadout": "날렵이 · 공중 연타", "squad": "1웨이브 선봉", "status": "WAVE 1", "active": true, "accent": COL_GOLD, "style_id": CharacterStyleData.StyleId.SPY, "acc_id": CharacterStyleData.AccessoryId.LOL_LEESIN},
				{"tag": "WAVE 2", "name": "돌격 평범이", "loadout": "평범이 · 지상 바운딩", "squad": "2웨이브 정예", "status": "WAVE 2", "active": true, "accent": COL_ORANGE, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.RUBBER_FIST},
				{"tag": "BOSS", "name": "BOSS // 거대 뚱이", "loadout": "뚱이 · 땅찍 고딜", "squad": "거대 보스 레이드", "status": "FINAL", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.OP_KAIDO},
			]
		MainGame.GameMode.HQ_TRAINING:
			return [
				p1,
				{"tag": "DUMMY", "name": "연습 샌드백 · 평범이", "loadout": "대기/가드/반격 테스트", "squad": "무한 MP · 3체형 콤보 훈련", "status": "TRAINING", "active": true, "accent": COL_GREEN, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.RUBBER_FIST},
				{"tag": "3P", "name": "(미사용)", "loadout": "무한 MP 콤보 테스트", "squad": "3체형 × 공용 무기 훈련", "status": "LOCKED", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
				{"tag": "4P", "name": "(미사용)", "loadout": "날렵이 · 평범이 · 뚱이", "squad": "1스킬 3변형 테스트", "status": "LOCKED", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
			]
		_:
			return [
				p1,
				{"tag": "2P", "name": "(빈 슬롯)", "loadout": "2:2·난투 시 활성화", "squad": "3체형 대기", "status": "EMPTY", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
				{"tag": "2P RIVAL", "name": "AI 평범이", "loadout": "평범이 · 지상 바운딩", "squad": "3체형: 날렵이·평범이·뚱이", "status": "READY", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.RUBBER_FIST},
				{"tag": "4P", "name": "(빈 슬롯)", "loadout": "4자리 코드 친구 초대", "squad": "3체형 대기", "status": "EMPTY", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
			]

# ==============================================================================
# SCREEN 3: FULL-SCREEN 3D MY ROOM & ALL-STAR ARMORY (_myroom_overlay)
# ==============================================================================

func _build_myroom_screen(parent: Control) -> void:
	_myroom_overlay = ColorRect.new()
	_myroom_overlay.name = "MyRoomScreen"
	_myroom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIShonenTheme.apply_shonen_backdrop(_myroom_overlay, UIShonenTheme.COL_GOLD)
	_myroom_overlay.visible = false
	parent.add_child(_myroom_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_myroom_margin = margin
	_myroom_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# --- TOP BAR ---
	var top_bar := _make_header_bar_panel(COL_GOLD)
	root_v.add_child(top_bar)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 10)
	top_bar.add_child(hdr_h)

	var back_lobby := _make_pill_btn("◀ 로비로", Color(0.26, 0.21, 0.24), true)
	back_lobby.pressed.connect(show_lobby)
	hdr_h.add_child(back_lobby)

	var title := Label.new()
	title.text = "3체형 도감 · 공용 무기 & 기술서"
	title.custom_minimum_size = Vector2(180, 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(title, 18, COL_GOLD_SOFT, 2)
	_myroom_title_lbl = title
	hdr_h.add_child(title)
	_myroom_currency_lbl = null

	var to_room := _make_pill_btn("게임 대기방", COL_BLUE, true)
	to_room.pressed.connect(toggle_waiting_room)
	hdr_h.add_child(to_room)

	var close_btn := _make_pill_btn("닫기", Color(0.32, 0.24, 0.28), true)
	close_btn.pressed.connect(close_all_modals)
	hdr_h.add_child(close_btn)

	# --- MAIN 2-COLUMN BODY ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	root_v.add_child(cols)

	# LEFT COLUMN: Interactive 3D Turnaround Pedestal + Live 5-Stat Bars + Move Command Card
	var left_panel := _make_screen_panel(COL_PURPLE)
	left_panel.custom_minimum_size = Vector2(340, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.38
	_myroom_left_panel = left_panel
	cols.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	lv.add_child(head_row)

	_myroom_preview_lbl = Label.new()
	_myroom_preview_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_myroom_preview_lbl.clip_text = true
	_myroom_preview_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_myroom_preview_lbl.add_theme_font_size_override("font_size", 15)
	_myroom_preview_lbl.add_theme_color_override("font_color", COL_GOLD)
	head_row.add_child(_myroom_preview_lbl)

	_myroom_univ_chip = Label.new()
	_myroom_univ_chip.text = "[3체형]"
	_myroom_univ_chip.add_theme_font_size_override("font_size", 12)
	_myroom_univ_chip.add_theme_color_override("font_color", COL_GOLD_SOFT)
	head_row.add_child(_myroom_univ_chip)

	_myroom_preview = _create_3d_preview_stage(true, Vector2(270, 210))
	lv.add_child(_myroom_preview["frame"])

	var stat_box := _make_sub_panel(COL_BORDER)
	lv.add_child(stat_box)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	stat_box.add_child(sv)

	var stat_defs := [
		["str", "STR 힘", Color(0.96, 0.34, 0.28)],
		["tec", "TEC 기술", Color(0.28, 0.80, 1.0)],
		["spd", "SPD 속도", Color(0.26, 0.90, 0.50)],
		["jmp", "JMP 점프", Color(1.0, 0.80, 0.22)],
		["def", "DEF 방어", Color(0.72, 0.48, 1.0)],
	]
	for sd in stat_defs:
		var key: String = sd[0]
		var row := _make_slim_bar_row(sd[1], sd[2], 10, true, 66, true)
		var bar: ProgressBar = row["bar"]
		bar.max_value = 10
		sv.add_child(row["container"])
		_myroom_stat_bars[key] = bar
		_myroom_stat_vals[key] = row["val"]

	var desc_box := _make_sub_panel(COL_SLATE_RIM)
	desc_box.custom_minimum_size = Vector2(0, 72)
	desc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(desc_box)
	_myroom_desc_lbl = Label.new()
	_myroom_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_myroom_desc_lbl.add_theme_font_size_override("font_size", 12)
	_myroom_desc_lbl.add_theme_color_override("font_color", COL_TEXT)
	desc_box.add_child(_myroom_desc_lbl)

	_myroom_enh_title_lbl = null
	_myroom_enh_aura_lbl = null
	_myroom_enh_bonus_lbl = null
	_myroom_enh_pity_bar = null
	_myroom_enh_pity_lbl = null
	_myroom_enh_cost_lbl = null
	_myroom_enh_feedback_lbl = null
	_myroom_enh_btn = null

	# RIGHT COLUMN: Shared Weapon & Skill Tome Slots + 3-Body Grid
	var right_panel := _make_clean_slate_panel(COL_SLATE_RIM, COL_SLATE_PANEL, 16, 14, 12)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.62
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	rv.add_child(_make_section_label("1. 공용 무기 & 기술서 슬롯 (체형별 완전 변형)"))
	var sq_row := HBoxContainer.new()
	sq_row.add_theme_constant_override("separation", 8)
	rv.add_child(sq_row)
	_myroom_squad_btns.clear()
	for slot_i in 4:
		var is_tome := (slot_i >= BODY_MORPH.WEAPON_ORDER.size())
		var lbl_w := "기술서 (예정)" if is_tome else ("W%d %s" % [slot_i + 1, str(BODY_MORPH.get_weapon_meta(BODY_MORPH.get_weapon_id_by_slot(slot_i)).get("name", "맨손 타격"))])
		var btn := _make_card_btn(lbl_w, true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var cap_slot := slot_i
		btn.pressed.connect(func() -> void:
			if cap_slot >= BODY_MORPH.WEAPON_ORDER.size():
				show_lobby_toast("기술서(Skill Tome): 향후 PVE 파밍으로 스킬을 조합할 수 있습니다!", 2.8)
				return
			_myroom_selected_squad_slot = cap_slot
			if is_instance_valid(_player):
				_equip_player_weapon(BODY_MORPH.get_weapon_id_by_slot(cap_slot))
				_sync_net_loadout()
				_refresh_myroom_overlay()
		)
		sq_row.add_child(btn)
		_myroom_squad_btns.append(btn)

	rv.add_child(_make_section_label("2. 오리지널 3체형 선택 (날렵이 · 평범이 · 뚱이)"))
	_myroom_univ_btns.clear()

	var acc_scroll := ScrollContainer.new()
	acc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	acc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(acc_scroll)

	_myroom_acc_grid = GridContainer.new()
	_myroom_acc_grid.columns = 2
	_myroom_acc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_myroom_acc_grid.add_theme_constant_override("h_separation", 10)
	_myroom_acc_grid.add_theme_constant_override("v_separation", 10)
	acc_scroll.add_child(_myroom_acc_grid)
	_rebuild_myroom_accessory_grid()

	# --- BOTTOM CTA BAR ---
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 12)
	root_v.add_child(bot_row)

	_myroom_done_btn = _make_pill_btn("장착 완료 · 로비로", Color(0.24, 0.44, 0.86), true)
	_myroom_done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_myroom_done_btn.custom_minimum_size = Vector2(0, 44)
	_myroom_done_btn.add_theme_font_size_override("font_size", 15)
	_myroom_done_btn.pressed.connect(show_lobby)
	bot_row.add_child(_myroom_done_btn)

	var test_hq_btn := _make_pill_btn("연습장에서 써보기", Color(0.18, 0.70, 0.44), true)
	test_hq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_hq_btn.custom_minimum_size = Vector2(0, 44)
	test_hq_btn.add_theme_font_size_override("font_size", 15)
	test_hq_btn.pressed.connect(func() -> void:
		close_all_modals()
		if _main:
			_main.clear_custom_lab_mode()
			if _main.current_mode != MainGame.GameMode.HQ_TRAINING:
				_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	bot_row.add_child(test_hq_btn)

func _rebuild_myroom_accessory_grid() -> void:
	if _myroom_acc_grid == null:
		return
	for c in _myroom_acc_grid.get_children():
		_myroom_acc_grid.remove_child(c)
		c.queue_free()
	_myroom_acc_btns.clear()

	for a_id in ELITE_SIX_ORDER:
		var meta := _get_elite_hero_meta(int(a_id))
		var h_name := str(meta.get("name", ""))
		var h_role := str(meta.get("role", ""))
		var h_gimmick := str(meta.get("gimmick", ""))
		var bid := str(meta.get("body_id", ""))
		var btn := _make_card_btn("[%s] %s · %s" % [h_role, h_name, h_gimmick], true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				if bid != "":
					_equip_player_body(bid)
					_sync_net_loadout()
				_refresh_myroom_overlay()
		)
		_myroom_acc_grid.add_child(btn)
		_myroom_acc_btns[a_id] = btn

func _refresh_myroom_overlay() -> void:
	if _myroom_overlay == null:
		return
	if not _myroom_overlay.visible:
		_myroom_dirty = true
		return
	ensure_myroom_preview_ready()
	_myroom_dirty = false
	if not is_instance_valid(_player):
		return
	var cur_bid := _player.body_morph_id if ("body_morph_id" in _player and _player.body_morph_id != "") else BODY_MORPH.get_body_id_for_accessory(int(_player.accessory_id))
	if cur_bid == "":
		cur_bid = BODY_MORPH.BODY_BALANCED
	var cur_wid := _player.body_weapon_id if ("body_weapon_id" in _player and _player.body_weapon_id != "") else BODY_MORPH.WEAPON_BARE
	var cur_wmeta := BODY_MORPH.get_weapon_meta(cur_wid)
	_myroom_selected_squad_slot = maxi(0, BODY_MORPH.WEAPON_ORDER.find(cur_wid))

	for s_idx in mini(_myroom_squad_btns.size(), 4):
		var sb := _myroom_squad_btns[s_idx]
		if s_idx < BODY_MORPH.WEAPON_ORDER.size():
			var w_id := BODY_MORPH.get_weapon_id_by_slot(s_idx)
			var wm := BODY_MORPH.get_weapon_meta(w_id)
			sb.text = "W%d %s" % [s_idx + 1, str(wm.get("name", "맨손 타격"))]
			_set_card_btn_active(sb, w_id == cur_wid, wm.get("color", COL_CYAN) as Color)
		else:
			sb.text = "기술서 (예정)"
			_set_card_btn_active(sb, false, COL_PURPLE)
	for a_id in _myroom_acc_btns.keys():
		var hmeta := _get_elite_hero_meta(int(a_id))
		_set_card_btn_active(_myroom_acc_btns[a_id], a_id == _player.accessory_id, hmeta.get("color", COL_GOLD_SOFT) as Color, true)

	var meta := _get_elite_hero_meta(int(_player.accessory_id))
	var role_tag := str(meta.get("role", "3체형"))
	_myroom_preview_lbl.text = "%s · %s" % [str(meta.get("name", "평범이")), str(cur_wmeta.get("name", "맨손 타격"))]
	_myroom_univ_chip.text = "[%s]" % role_tag
	_myroom_univ_chip.add_theme_color_override("font_color", COL_GOLD_SOFT)

	var eff := _player.get_effective_stats()
	for key in _myroom_stat_bars.keys():
		var v: int = int(eff[key])
		_myroom_stat_bars[key].value = v
		_myroom_stat_vals[key].text = "%d / 10" % v

	var morph_sum := _sanitize_ip_text(BODY_MORPH.get_weapon_morph_summary(cur_bid, cur_wid))
	_myroom_desc_lbl.text = "▶ 체형 특성: %s\n▶ 무기 변형: %s\n▶ 기술서: 향후 PVE 파밍 스킬 조합 슬롯 예정" % [str(meta.get("gimmick", "")), morph_sum]
	_sync_preview_rig(_myroom_preview)

# ==============================================================================
# SCREEN 4: MODULAR CUSTOM FIGHTER LAB (DEV PROTOTYPE STUDIO)
# ==============================================================================

func _build_custom_lab_screen(parent: Control) -> void:
	_custom_lab_cfg = CUSTOM_LAB.get_barebones_config()

	_custom_lab_overlay = ColorRect.new()
	_custom_lab_overlay.name = "CustomLabScreen"
	_custom_lab_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIShonenTheme.apply_shonen_backdrop(_custom_lab_overlay, COL_PURPLE)
	_custom_lab_overlay.visible = false
	parent.add_child(_custom_lab_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_custom_lab_margin = margin
	_custom_lab_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	margin.add_child(root_v)

	# --- TOP BAR ---
	var top_bar := _make_header_bar_panel(COL_PURPLE)
	root_v.add_child(top_bar)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	top_bar.add_child(hdr_h)

	var back_lobby := _make_pill_btn("◀ 로비로", Color(0.26, 0.21, 0.24), true)
	back_lobby.pressed.connect(show_lobby)
	hdr_h.add_child(back_lobby)

	var title := Label.new()
	title.text = "커스텀 연구실 · 노장비 모듈 프로토타입"
	title.custom_minimum_size = Vector2(180, 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(title, 18, COL_PURPLE.lightened(0.28), 3)
	_custom_lab_title_lbl = title
	hdr_h.add_child(title)

	var pill_box := _make_sub_panel(COL_CYAN)
	pill_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	hdr_h.add_child(pill_box)
	_custom_lab_mode_pill = Label.new()
	_custom_lab_mode_pill.text = "완전 맨몸 (노장비)"
	UIShonenTheme.style_bold_label(_custom_lab_mode_pill, 11, COL_CYAN.lightened(0.22), 1)
	pill_box.add_child(_custom_lab_mode_pill)

	var to_myroom := _make_pill_btn("3체형 도감", COL_GOLD, true)
	to_myroom.pressed.connect(toggle_myroom)
	hdr_h.add_child(to_myroom)

	var close_btn := _make_pill_btn("닫기", Color(0.32, 0.24, 0.28), true)
	close_btn.pressed.connect(close_all_modals)
	hdr_h.add_child(close_btn)

	# --- MAIN 2-COLUMN BODY ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	root_v.add_child(cols)

	# LEFT COLUMN: Demo Presets + 3D Turnaround Pedestal + 5-Stat Readout + Skill Loadout + Deploy CTAs
	var left_panel := _make_screen_panel(COL_PURPLE)
	left_panel.custom_minimum_size = Vector2(336, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.34
	_custom_lab_left_panel = left_panel
	cols.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)

	var preset_hdr := _make_panel_header_strip("원클릭 데모 프리셋", "DEV 3종", COL_GOLD)
	lv.add_child(preset_hdr)

	var demo_row := HBoxContainer.new()
	demo_row.add_theme_constant_override("separation", 5)
	lv.add_child(demo_row)
	_custom_lab_demo_btns.clear()
	var demo_map := CUSTOM_LAB.get_demo_presets()
	for pid in CUSTOM_LAB.DEMO_PRESET_ORDER:
		var pd: Dictionary = demo_map.get(pid, {})
		var pbtn := _make_card_btn(str(pd.get("label", pid)), true)
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0, 30)
		pbtn.clip_text = true
		pbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pbtn.add_theme_font_size_override("font_size", 11)
		var cap_pid: String = pid
		pbtn.pressed.connect(func() -> void: apply_custom_lab_demo_preset(cap_pid))
		demo_row.add_child(pbtn)
		_custom_lab_demo_btns[pid] = pbtn

	_custom_lab_preview = _create_3d_preview_stage(true, Vector2(250, 150))
	lv.add_child(_custom_lab_preview["frame"])

	var stat_box := _make_sub_panel(COL_BORDER)
	lv.add_child(stat_box)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	stat_box.add_child(sv)
	_custom_lab_stat_bars.clear()
	_custom_lab_stat_vals.clear()
	var custom_stat_defs := [
		["str", "STR 화력", Color(0.96, 0.34, 0.28)],
		["tec", "TEC 기술", Color(0.28, 0.80, 1.0)],
		["spd", "SPD 민첩", Color(0.26, 0.90, 0.50)],
		["jmp", "JMP 도약", Color(1.0, 0.78, 0.22)],
		["def", "DEF 저항", Color(0.72, 0.48, 1.0)],
	]
	for sd in custom_stat_defs:
		var skey: String = sd[0]
		var srow := _make_slim_bar_row(sd[1], sd[2], 9, true, 64, true, 42)
		var sbar: ProgressBar = srow["bar"]
		sbar.max_value = 10
		sv.add_child(srow["container"])
		_custom_lab_stat_bars[skey] = sbar
		_custom_lab_stat_vals[skey] = srow["val"]

	var sum_box := _make_sub_panel(COL_PURPLE)
	sum_box.custom_minimum_size = Vector2(0, 62)
	lv.add_child(sum_box)
	_custom_lab_skills_summary_lbl = Label.new()
	_custom_lab_skills_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(_custom_lab_skills_summary_lbl, 11, COL_TEXT, 1)
	sum_box.add_child(_custom_lab_skills_summary_lbl)

	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 6)
	lv.add_child(cta_row)

	_custom_lab_deploy_hq_btn = _make_pill_btn("연습장 테스트 출격", Color(0.18, 0.72, 0.44), true)
	_custom_lab_deploy_hq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom_lab_deploy_hq_btn.custom_minimum_size = Vector2(0, 40)
	_custom_lab_deploy_hq_btn.clip_text = true
	_custom_lab_deploy_hq_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_custom_lab_deploy_hq_btn.add_theme_font_size_override("font_size", 13)
	_custom_lab_deploy_hq_btn.pressed.connect(func() -> void: deploy_custom_lab(MainGame.GameMode.HQ_TRAINING))
	cta_row.add_child(_custom_lab_deploy_hq_btn)

	_custom_lab_deploy_duel_btn = _make_pill_btn("1:1 테스트 대전", COL_ORANGE, true)
	_custom_lab_deploy_duel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom_lab_deploy_duel_btn.custom_minimum_size = Vector2(0, 40)
	_custom_lab_deploy_duel_btn.clip_text = true
	_custom_lab_deploy_duel_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_custom_lab_deploy_duel_btn.add_theme_font_size_override("font_size", 13)
	_custom_lab_deploy_duel_btn.pressed.connect(func() -> void: deploy_custom_lab(MainGame.GameMode.DUEL_1V1))
	cta_row.add_child(_custom_lab_deploy_duel_btn)

	# RIGHT COLUMN: Two clean sub-panels side by side (Body & Parts | Tiered Skills)
	var right_cols := HBoxContainer.new()
	right_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_cols.size_flags_stretch_ratio = 0.66
	right_cols.add_theme_constant_override("separation", 10)
	cols.add_child(right_cols)

	# SUB-COL A: Body Presets (4) + Modular Face/Head/Top/Bottom/Weapon Parts
	var parts_panel := _make_screen_panel(COL_GOLD)
	parts_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts_panel.size_flags_stretch_ratio = 0.49
	right_cols.add_child(parts_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	parts_panel.add_child(pv)

	pv.add_child(_make_panel_header_strip("1. 체형 프리셋 (실시간 체형·스탯 반영)", "4종", COL_GOLD))

	var body_grid := GridContainer.new()
	body_grid.columns = 2
	body_grid.add_theme_constant_override("h_separation", 6)
	body_grid.add_theme_constant_override("v_separation", 5)
	pv.add_child(body_grid)
	_custom_lab_body_btns.clear()
	var body_map := CUSTOM_LAB.get_body_presets()
	for bid in CUSTOM_LAB.BODY_PRESET_ORDER:
		var bd: Dictionary = body_map.get(bid, {})
		var bbtn := _make_card_btn("%s (HP %d)" % [str(bd.get("label", bid)), int(bd.get("hp", 100))], true)
		bbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bbtn.custom_minimum_size = Vector2(0, 32)
		bbtn.clip_text = true
		bbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bbtn.add_theme_font_size_override("font_size", 11)
		var cap_bid: String = bid
		bbtn.pressed.connect(func() -> void:
			_custom_lab_cfg["body_type"] = cap_bid
			_refresh_custom_lab_overlay()
		)
		body_grid.add_child(bbtn)
		_custom_lab_body_btns[bid] = bbtn

	_custom_lab_body_info_lbl = Label.new()
	_custom_lab_body_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(_custom_lab_body_info_lbl, 10, COL_GOLD.lightened(0.22), 1)
	pv.add_child(_custom_lab_body_info_lbl)

	pv.add_child(_make_panel_header_strip("2. 외형 & 장비 파츠 탈부착", "저작권 안전 공용 소품", COL_CYAN))

	var parts_scroll := ScrollContainer.new()
	parts_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(parts_scroll)

	var p_list := VBoxContainer.new()
	p_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_list.add_theme_constant_override("separation", 6)
	parts_scroll.add_child(p_list)

	_custom_lab_face_btns.clear()
	_custom_lab_head_btns.clear()
	_custom_lab_top_btns.clear()
	_custom_lab_bottom_btns.clear()
	_custom_lab_weapon_btns.clear()

	_add_custom_lab_part_group(p_list, "얼굴 프리셋 (4종)", "face_id", CUSTOM_LAB.FACE_PRESET_ORDER, CUSTOM_LAB.get_face_presets(), _custom_lab_face_btns, 2)
	_add_custom_lab_part_group(p_list, "머리 / 모자 (5종)", "head_id", CUSTOM_LAB.HEAD_PRESET_ORDER, CUSTOM_LAB.get_head_presets(), _custom_lab_head_btns, 3)
	_add_custom_lab_part_group(p_list, "상의 코스튬 (4종)", "top_id", CUSTOM_LAB.TOP_PRESET_ORDER, CUSTOM_LAB.get_top_presets(), _custom_lab_top_btns, 2)
	_add_custom_lab_part_group(p_list, "하의 / 신발 (4종)", "bottom_id", CUSTOM_LAB.BOTTOM_PRESET_ORDER, CUSTOM_LAB.get_bottom_presets(), _custom_lab_bottom_btns, 2)
	_add_custom_lab_part_group(p_list, "무기 파츠 (4종)", "weapon_id", CUSTOM_LAB.WEAPON_PRESET_ORDER, CUSTOM_LAB.get_weapon_presets(), _custom_lab_weapon_btns, 2)

	# SUB-COL B: Tiered Skill Combinator (Z+C / Z+X / Z+XC, Zero Buff Skills, Strict Tier Lock)
	var skills_panel := _make_screen_panel(COL_CYAN)
	skills_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_panel.size_flags_stretch_ratio = 0.51
	right_cols.add_child(skills_panel)

	var skv := VBoxContainer.new()
	skv.add_theme_constant_override("separation", 6)
	skills_panel.add_child(skv)

	skv.add_child(_make_panel_header_strip("3. 슬롯 등급제 범용 스킬 조합", "티어 잠금 · 버프 0종", COL_CYAN))

	var tier_rule_lbl := Label.new()
	tier_rule_lbl.text = "규칙: 각 티어는 해당 슬롯 전용 (Z+C에 Z+X/초필살 혼용 금지 · 버프 스킬 0개)"
	tier_rule_lbl.clip_text = true
	tier_rule_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(tier_rule_lbl, 10, COL_SUBTEXT, 1)
	skv.add_child(tier_rule_lbl)

	var sk_scroll := ScrollContainer.new()
	sk_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sk_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	skv.add_child(sk_scroll)

	var sk_list := VBoxContainer.new()
	sk_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sk_list.add_theme_constant_override("separation", 7)
	sk_scroll.add_child(sk_list)

	_custom_lab_skill_btns.clear()
	_add_custom_lab_skill_group(sk_list, "Z+C · 견제 티어 (약기술 · 10~13 MP)", "zc", COL_CYAN)
	_add_custom_lab_skill_group(sk_list, "Z+X · 주력기 티어 (중/강기술 · 20~22 MP)", "zx", COL_ORANGE)
	_add_custom_lab_skill_group(sk_list, "Z+XC · 초필살기 티어 (필살 · 32~36 MP)", "zxc", COL_CRIMSON)

	var sk_detail_box := _make_sub_panel(COL_CYAN)
	sk_detail_box.custom_minimum_size = Vector2(0, 56)
	skv.add_child(sk_detail_box)
	_custom_lab_skill_detail_lbl = Label.new()
	_custom_lab_skill_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(_custom_lab_skill_detail_lbl, 11, COL_TEXT, 1)
	sk_detail_box.add_child(_custom_lab_skill_detail_lbl)

func _add_custom_lab_part_group(parent: Control, title_txt: String, field_key: String, order: Array, table: Dictionary, store: Dictionary, cols: int) -> void:
	var sec_v := VBoxContainer.new()
	sec_v.add_theme_constant_override("separation", 3)
	parent.add_child(sec_v)

	var lbl := Label.new()
	lbl.text = title_txt
	UIShonenTheme.style_bold_label(lbl, 11, COL_SUBTEXT, 1)
	sec_v.add_child(lbl)

	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 4)
	sec_v.add_child(grid)

	for pid in order:
		var pd: Dictionary = table.get(pid, {})
		var btn := _make_card_btn(str(pd.get("label", pid)), true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 29)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_size_override("font_size", 11)
		var cap_field: String = field_key
		var cap_pid: String = pid
		btn.pressed.connect(func() -> void:
			_custom_lab_cfg[cap_field] = cap_pid
			_refresh_custom_lab_overlay()
		)
		grid.add_child(btn)
		store[pid] = btn

func _add_custom_lab_skill_group(parent: Control, title_txt: String, slot_tier: String, accent: Color) -> void:
	var sec_v := VBoxContainer.new()
	sec_v.add_theme_constant_override("separation", 4)
	parent.add_child(sec_v)

	var hdr := _make_panel_header_strip(title_txt, "5종", accent)
	sec_v.add_child(hdr)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 4)
	sec_v.add_child(grid)

	var btn_map: Dictionary = {}
	var pool: Array[Dictionary] = CUSTOM_LAB.get_tier_skills(slot_tier)
	for sd in pool:
		var sid := str(sd.get("id", ""))
		var sk_label := str(sd.get("label", sd.get("short", sid)))
		var sbtn := _make_card_btn(sk_label, true)
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.custom_minimum_size = Vector2(0, 30)
		sbtn.clip_text = true
		sbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sbtn.add_theme_font_size_override("font_size", 11)
		var cap_tier: String = slot_tier
		var cap_sid: String = sid
		sbtn.pressed.connect(func() -> void:
			CUSTOM_LAB.set_slot_skill(_custom_lab_cfg, cap_tier, cap_sid)
			var chosen := CUSTOM_LAB.get_skill_entry(cap_tier, cap_sid)
			if _custom_lab_skill_detail_lbl != null:
				_custom_lab_skill_detail_lbl.text = _format_custom_skill_detail(cap_tier, chosen)
			_refresh_custom_lab_overlay()
		)
		grid.add_child(sbtn)
		btn_map[sid] = sbtn
	_custom_lab_skill_btns[slot_tier] = btn_map

func _format_custom_skill_detail(slot_tier: String, sk: Dictionary) -> String:
	var tier_tag := "Z+C 견제" if slot_tier == "zc" else ("Z+X 주력" if slot_tier == "zx" else "Z+XC 초필살")
	var mv: Dictionary = sk.get("move", {})
	var gb_txt := " · 가드브레이크" if bool(mv.get("breaks_guard", false)) else ""
	return "[%s] %s (%d MP) · 피해 %.1f · 넉백 %.1f%s" % [
		tier_tag,
		str(sk.get("label", sk.get("short", ""))),
		int(sk.get("mp_cost", 10)),
		float(mv.get("damage", 4.0)),
		float(mv.get("kb_horiz", 10.0)),
		gb_txt
	]

func get_custom_lab_config() -> Dictionary:
	return CUSTOM_LAB.validate_and_sanitize_config(_custom_lab_cfg)

func apply_custom_lab_demo_preset(preset_id: String) -> void:
	_custom_lab_cfg = CUSTOM_LAB.get_demo_preset_config(preset_id)
	if _custom_lab_skill_detail_lbl:
		_custom_lab_skill_detail_lbl.text = ""
	_refresh_custom_lab_overlay()

func deploy_custom_lab(mode: MainGame.GameMode) -> void:
	_custom_lab_cfg = CUSTOM_LAB.validate_and_sanitize_config(_custom_lab_cfg)
	close_all_modals()
	if _main:
		_main.start_custom_lab_test(_custom_lab_cfg, mode)

func _refresh_custom_lab_overlay() -> void:
	_custom_lab_cfg = CUSTOM_LAB.validate_and_sanitize_config(_custom_lab_cfg)
	var is_bare := CUSTOM_LAB.is_barebones(_custom_lab_cfg)
	var accent := CUSTOM_LAB.get_accent_color(_custom_lab_cfg)

	if _custom_lab_mode_pill:
		_custom_lab_mode_pill.text = "완전 맨몸 (노장비)" if is_bare else "커스텀 모듈 조합 활성"
		_custom_lab_mode_pill.add_theme_color_override("font_color", COL_CYAN.lightened(0.22) if is_bare else COL_GOLD)

	var b_id := str(_custom_lab_cfg.get("body_type", "standard"))
	var b_map := CUSTOM_LAB.get_body_presets()
	var b_cfg: Dictionary = b_map.get(b_id, b_map["standard"])
	if _custom_lab_body_info_lbl:
		_custom_lab_body_info_lbl.text = "%s — %s" % [str(b_cfg.get("label", "표준")), str(b_cfg.get("desc", ""))]

	var preset_match := "barebones" if is_bare else ""
	if not is_bare:
		for pid in CUSTOM_LAB.DEMO_PRESET_ORDER:
			if pid == "barebones":
				continue
			var pd := CUSTOM_LAB.get_demo_preset_config(pid)
			if (
				str(pd.get("body_type", "")) == b_id
				and str(pd.get("face_id", "")) == str(_custom_lab_cfg.get("face_id", ""))
				and str(pd.get("head_id", "")) == str(_custom_lab_cfg.get("head_id", ""))
				and str(pd.get("top_id", "")) == str(_custom_lab_cfg.get("top_id", ""))
				and str(pd.get("bottom_id", "")) == str(_custom_lab_cfg.get("bottom_id", ""))
				and str(pd.get("weapon_id", "")) == str(_custom_lab_cfg.get("weapon_id", ""))
				and str(pd.get("skill_zc", "")) == str(_custom_lab_cfg.get("skill_zc", ""))
				and str(pd.get("skill_zx", "")) == str(_custom_lab_cfg.get("skill_zx", ""))
				and str(pd.get("skill_zxc", "")) == str(_custom_lab_cfg.get("skill_zxc", ""))
			):
				preset_match = pid
				break

	for pid in _custom_lab_demo_btns.keys():
		_set_card_btn_active(_custom_lab_demo_btns[pid], pid == preset_match, COL_GOLD, true)
	for bid in _custom_lab_body_btns.keys():
		_set_card_btn_active(_custom_lab_body_btns[bid], bid == b_id, COL_GOLD, false)
	for fid in _custom_lab_face_btns.keys():
		_set_card_btn_active(_custom_lab_face_btns[fid], fid == str(_custom_lab_cfg.get("face_id", "basic")), COL_CYAN, false)
	for hid in _custom_lab_head_btns.keys():
		_set_card_btn_active(_custom_lab_head_btns[hid], hid == str(_custom_lab_cfg.get("head_id", "none")), COL_CYAN, false)
	for tid in _custom_lab_top_btns.keys():
		_set_card_btn_active(_custom_lab_top_btns[tid], tid == str(_custom_lab_cfg.get("top_id", "none")), COL_ORANGE, false)
	for bmid in _custom_lab_bottom_btns.keys():
		_set_card_btn_active(_custom_lab_bottom_btns[bmid], bmid == str(_custom_lab_cfg.get("bottom_id", "none")), COL_ORANGE, false)
	for wid in _custom_lab_weapon_btns.keys():
		_set_card_btn_active(_custom_lab_weapon_btns[wid], wid == str(_custom_lab_cfg.get("weapon_id", "none")), COL_CRIMSON, false)

	var tier_field_map := {"zc": "skill_zc", "zx": "skill_zx", "zxc": "skill_zxc"}
	var tier_colors := {"zc": COL_CYAN, "zx": COL_ORANGE, "zxc": COL_CRIMSON}
	for tier_key in _custom_lab_skill_btns.keys():
		var active_sid := str(_custom_lab_cfg.get(tier_field_map[tier_key], ""))
		var bdict: Dictionary = _custom_lab_skill_btns[tier_key]
		for sid in bdict.keys():
			_set_card_btn_active(bdict[sid], sid == active_sid, tier_colors.get(tier_key, COL_GOLD), true)

	var stats := CUSTOM_LAB.get_custom_5stats(_custom_lab_cfg)
	for skey in ["str", "tec", "spd", "jmp", "def"]:
		var val_i := int(stats.get(skey, 5))
		if _custom_lab_stat_bars.has(skey):
			(_custom_lab_stat_bars[skey] as ProgressBar).value = val_i
		if _custom_lab_stat_vals.has(skey):
			(_custom_lab_stat_vals[skey] as Label).text = "%d/10" % val_i

	var zc_e := CUSTOM_LAB.get_skill_entry("zc", str(_custom_lab_cfg.get("skill_zc", "zc_none")))
	var zx_e := CUSTOM_LAB.get_skill_entry("zx", str(_custom_lab_cfg.get("skill_zx", "zx_none")))
	var zxc_e := CUSTOM_LAB.get_skill_entry("zxc", str(_custom_lab_cfg.get("skill_zxc", "zxc_none")))
	if _custom_lab_skills_summary_lbl:
		_custom_lab_skills_summary_lbl.text = "Z+C: %s (%dMP) | Z+X: %s (%dMP)\nZ+XC: %s (%dMP)\n무기: %s · %s" % [
			str(zc_e.get("short", zc_e.get("label", ""))), int(zc_e.get("mp_cost", 10)),
			str(zx_e.get("short", zx_e.get("label", ""))), int(zx_e.get("mp_cost", 20)),
			str(zxc_e.get("short", zxc_e.get("label", ""))), int(zxc_e.get("mp_cost", 32)),
			str(CUSTOM_LAB.get_weapon_presets().get(str(_custom_lab_cfg.get("weapon_id", "none")), {}).get("label", "노장비(맨손)")),
			str(b_cfg.get("badge", ""))
		]
	if _custom_lab_skill_detail_lbl:
		_custom_lab_skill_detail_lbl.text = _format_custom_skill_detail("zx", zx_e) if _custom_lab_skill_detail_lbl.text.strip_edges() == "" else _custom_lab_skill_detail_lbl.text

	_sync_custom_lab_preview(accent)

func _sync_custom_lab_preview(accent: Color = COL_PURPLE) -> void:
	if _custom_lab_preview.is_empty() or not bool(_custom_lab_preview.get("ready", false)):
		return
	var rig: SDCharacterRig = _custom_lab_preview.get("rig", null)
	if rig == null:
		return
	rig.apply_modular_custom_config(_custom_lab_cfg)
	var rmat: StandardMaterial3D = _custom_lab_preview.get("ring_mat", null)
	if rmat:
		rmat.albedo_color = accent
		rmat.emission = accent
	_custom_lab_preview["form_id"] = ""
	_custom_lab_preview["rig_scale"] = 1.0
	_update_preview_camera_framing(_custom_lab_preview, "", 1.0, false)

# ==============================================================================
# PROGRESSION · ENHANCEMENT · PVE ROGUELITE UI CONTROLLERS
# ==============================================================================

func _on_progression_currencies_changed(_cur: Dictionary) -> void:
	_lobby_dirty = true
	_myroom_dirty = true
	if (_lobby_overlay != null and _lobby_overlay.visible) or (_myroom_overlay != null and _myroom_overlay.visible):
		_refresh_currency_bar()
		_refresh_enhancement_panels()

func _on_progression_leveled_up(_old_lv: int, _new_lv: int) -> void:
	_lobby_dirty = true
	_myroom_dirty = true
	if (_lobby_overlay != null and _lobby_overlay.visible) or (_myroom_overlay != null and _myroom_overlay.visible):
		_refresh_currency_bar()

func _on_progression_accessory_enhanced(_acc_id: int, _res: Dictionary) -> void:
	_lobby_dirty = true
	_myroom_dirty = true
	if (_lobby_overlay != null and _lobby_overlay.visible) or (_myroom_overlay != null and _myroom_overlay.visible):
		_refresh_currency_bar()
		_refresh_enhancement_panels()

func _on_progression_mission_event(_mission_id: String, _prog: int, _target: int) -> void:
	_challenge_list_dirty = true
	_lobby_dirty = true
	if _lobby_overlay != null and _lobby_overlay.visible and _lobby_main_tab == "challenge":
		_rebuild_challenge_pve_list()

func _on_progression_mission_claimed(_mission_id: String, _rw: Dictionary) -> void:
	_challenge_list_dirty = true
	_lobby_dirty = true
	_myroom_dirty = true
	if (_lobby_overlay != null and _lobby_overlay.visible) or (_myroom_overlay != null and _myroom_overlay.visible):
		_refresh_currency_bar()
	if _lobby_overlay != null and _lobby_overlay.visible and _lobby_main_tab == "challenge":
		_rebuild_challenge_pve_list()

func _on_progression_profile_loaded() -> void:
	_challenge_list_dirty = true
	_lobby_dirty = true
	_myroom_dirty = true
	if (_lobby_overlay != null and _lobby_overlay.visible) or (_myroom_overlay != null and _myroom_overlay.visible):
		_refresh_currency_bar()
		_refresh_enhancement_panels()
	if _lobby_overlay != null and _lobby_overlay.visible and _lobby_main_tab == "challenge":
		_rebuild_challenge_pve_list()

func _on_pve_buff_applied_refresh(_buff_id: String, _stacks: int, _modifiers: Dictionary = {}) -> void:
	_refresh_hud()

func _refresh_currency_bar() -> void:
	if not ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI:
		return
	if _main == null or _main.progression == null:
		return
	var prog := _main.progression
	var cur := prog.get_currencies()
	var lv := int(cur.get("level", 1))
	var xp := int(cur.get("xp", 0))
	var xp_need := int(cur.get("xp_needed", 100))
	var title := prog.get_player_rank_title(lv)
	var gold := int(cur.get("gold", 0))
	var stones := int(cur.get("enhance_stones", 0))
	var cores := int(cur.get("boss_cores", 0))
	var crystals := int(cur.get("crystals", 0))

	if _lobby_rank_lbl:
		_lobby_rank_lbl.text = "LV.%d %s  (XP %d / %d)" % [lv, title, xp, xp_need]
	if _lobby_currency_lbl:
		_lobby_currency_lbl.text = "%d GM · 강화석 %d · 보스코어 %d · 크리스탈 %d" % [gold, stones, cores, crystals]
	if _myroom_currency_lbl:
		_myroom_currency_lbl.text = "LV.%d | %d GM · 강화석 %d · 코어 %d · 크리스탈 %d" % [lv, gold, stones, cores, crystals]

func _aura_tier_label(tier: int) -> String:
	match tier:
		1:
			return "불꽃 오라 (+5)"
		2:
			return "패기 오라 (+8)"
		3:
			return "초월 왕관 (+10)"
		_:
			return "기본"

func _refresh_enhancement_panels() -> void:
	if not ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI:
		return
	if _main == null or _main.progression == null or not is_instance_valid(_player):
		return
	var prog := _main.progression
	var acc_id := int(_player.accessory_id)
	var info := prog.get_next_enhance_info(acc_id)
	var bonus := prog.get_pve_stat_bonus(acc_id)
	var cur_lv := int(info.get("current_level", 0))
	var is_max := bool(info.get("is_max", false))
	var aura := _aura_tier_label(int(bonus.get("aura_tier", 0)))
	var atk_pct := int(round((float(bonus.get("atk_mult", 1.0)) - 1.0) * 100.0))
	var def_pct := int(round((1.0 - float(bonus.get("incoming_damage_mult", 1.0))) * 100.0))
	var hp_add := int(bonus.get("hp_bonus", 0))
	var mp_add := int(bonus.get("mp_bonus", 0))
	var pity := float(info.get("pity", 0.0))
	var raw_rate := float(info.get("effective_rate", 100.0))
	var eff_rate := int(round(clampf(raw_rate * 100.0 if (raw_rate > 0.0 and raw_rate < 1.0) else raw_rate, 0.0, 100.0)))
	var guar := bool(info.get("pity_guaranteed", false))
	var cost: Dictionary = info.get("cost", {})
	var can_aff := bool(info.get("can_afford", false))

	var cost_txt := "최대 강화 달성 (+10 초월)"
	if not is_max:
		var cp: Array[String] = [
			"%d GM" % int(cost.get("gold", 0)),
			"강화석 %d" % int(cost.get("enhance_stones", 0)),
		]
		var c_core := int(cost.get("boss_cores", 0))
		if c_core > 0:
			cp.append("코어 %d" % c_core)
		cost_txt = "비용: " + " · ".join(cp)

	if _lobby_enh_title_lbl:
		_lobby_enh_title_lbl.text = "파이터 +%d (%s)" % [cur_lv, aura]
	if _lobby_enh_bonus_lbl:
		_lobby_enh_bonus_lbl.text = "PVE ATK+%d%% DEF+%d%%" % [atk_pct, def_pct]
	if _lobby_enh_pity_bar:
		_lobby_enh_pity_bar.value = 100.0 if is_max else clampf(pity, 0.0, 100.0)
	if _lobby_enh_rate_lbl:
		_lobby_enh_rate_lbl.text = "MAX" if is_max else ("기운 %d%% · %s" % [int(round(pity)), "100% 확정!" if guar else ("성공 %d%%" % eff_rate)])
	if _lobby_enh_cost_lbl:
		_lobby_enh_cost_lbl.text = cost_txt
	if _lobby_enh_btn:
		_lobby_enh_btn.disabled = is_max or not can_aff
		_lobby_enh_btn.text = "MAX" if is_max else "★ 강화"

	if _myroom_enh_title_lbl:
		_myroom_enh_title_lbl.text = "파이터 단련 +%d / +10 (%s)" % [cur_lv, aura]
	if _myroom_enh_aura_lbl:
		_myroom_enh_aura_lbl.text = "PVP 공정 평준화"
	if _myroom_enh_bonus_lbl:
		_myroom_enh_bonus_lbl.text = "PVE ATK+%d%% · 피해감소 %d%% · HP+%d · MP+%d" % [atk_pct, def_pct, hp_add, mp_add]
	if _myroom_enh_pity_bar:
		_myroom_enh_pity_bar.value = 100.0 if is_max else clampf(pity, 0.0, 100.0)
	if _myroom_enh_pity_lbl:
		_myroom_enh_pity_lbl.text = "MAX" if is_max else ("기운 %d%% | %s" % [int(round(pity)), "100% 확정" if guar else ("성공 %d%%" % eff_rate)])
	if _myroom_enh_cost_lbl:
		_myroom_enh_cost_lbl.text = cost_txt
	if _myroom_enh_btn:
		_myroom_enh_btn.disabled = is_max or not can_aff
		_myroom_enh_btn.text = "MAX +10" if is_max else "★ 강화"

func _on_enhance_pressed(from_myroom: bool) -> void:
	if not ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI:
		return
	if _main == null or _main.progression == null or not is_instance_valid(_player):
		return
	var acc_id := int(_player.accessory_id)
	var res := _main.progression.try_enhance_accessory(acc_id)
	var msg := ""
	var col := COL_GREEN
	if not bool(res.get("ok", false)):
		msg = "재화 부족 / 강화 불가 (%s)" % str(res.get("reason", ""))
		col = COL_CRIMSON
	elif bool(res.get("success", false)):
		var nl := int(res.get("new_level", 0))
		msg = "강화 성공! +%d%s" % [nl, " (마일스톤!)" if bool(res.get("milestone_unlocked", false)) else ""]
		col = COL_GOLD if nl >= 5 else COL_GREEN
	else:
		var np := int(round(float(res.get("new_pity", 0.0))))
		msg = "강화 실패 (기운 %d%% 축적)" % np
		col = COL_ORANGE
	if _lobby_enh_feedback_lbl:
		_lobby_enh_feedback_lbl.text = msg
		_lobby_enh_feedback_lbl.add_theme_color_override("font_color", col)
	if _myroom_enh_feedback_lbl:
		_myroom_enh_feedback_lbl.text = msg
		_myroom_enh_feedback_lbl.add_theme_color_override("font_color", col)
	_refresh_currency_bar()
	_refresh_enhancement_panels()
	if _main != null and (_main.current_mode in [MainGame.GameMode.CHALLENGE, MainGame.GameMode.TOWER, MainGame.GameMode.RAID]):
		_refresh_hud()
	if from_myroom:
		_sync_preview_rig(_myroom_preview)
	else:
		_sync_preview_rig(_lobby_preview)

func _rebuild_challenge_pve_list() -> void:
	if _chal_dynamic_vbox == null:
		return
	_challenge_list_dirty = false
	for c in _chal_dynamic_vbox.get_children():
		_chal_dynamic_vbox.remove_child(c)
		c.queue_free()

	var prog := _main.progression if _main else null
	var best_floor := prog.best_tower_floor if prog else 0

	# 1) Practice Arena Card (No "3D 연습장" wording)
	_chal_dynamic_vbox.add_child(_make_challenge_card(
		"연습장  (자유 훈련 모드)",
		"[연습모드 · 무한 MP]",
		"무한 MP · 연습 샌드백(대기/가드/반격 전환) · 3체형 × 공용 무기 × 모듈러 아바타 콤보 자유 테스트!",
		COL_GREEN,
		"연습장 입장",
		func() -> void:
			if _main:
				_main.selected_stage = _lobby_challenge_stage
				close_all_modals()
				_main.start_mode(MainGame.GameMode.HQ_TRAINING),
		"대기방 설정",
		func() -> void:
			if _main:
				_room_draft_ensure()
				_room_draft_mode = MainGame.GameMode.HQ_TRAINING
				_room_draft_stage = _lobby_challenge_stage
			_room_selected_title = "[연습장] 자유 훈련 모드"
			toggle_waiting_room()
	))

	# 2) Endless Tower Card
	_chal_dynamic_vbox.add_child(_make_challenge_card(
		"무한의 탑 · 로그라이트 무한 챌린지",
		"[최고 기록 %d층]" % best_floor,
		"매 층 돌파 후 3택1 로그라이트 버프 선택! 3층마다 보스 격파 + 크리스탈/보스코어 마일스톤 보상!",
		COL_PURPLE,
		"무한의 탑 도전",
		func() -> void:
			if _main:
				_main.selected_stage = _lobby_challenge_stage
				close_all_modals()
				_main.start_endless_tower(1),
		"",
		Callable()
	))

	# 3) 4 Story Chapters
	_chal_dynamic_vbox.add_child(_make_panel_header_strip("스토리 챌린지 4대 챕터 (4-WAVE 보스전)", "최초 클리어 보너스", COL_GOLD))
	var ch_colors: Array[Color] = [COL_ORANGE, COL_CRIMSON, COL_CYAN, COL_PURPLE]
	var chapters := PveManager.get_all_chapters()
	for idx in chapters.size():
		var ch: Dictionary = chapters[idx]
		var ch_id := str(ch.get("id", ""))
		var ch_num := int(ch.get("chapter_num", idx + 1))
		var ch_title := str(ch.get("title", ""))
		var ch_sub := str(ch.get("subtitle", ""))
		var rec_pw := int(ch.get("recommended_power", 100))
		var par_s := int(ch.get("par_time_sec", 90))
		var accent: Color = ch_colors[idx % ch_colors.size()]

		var rec_badge := "[미클리어 · 권장 %d]" % rec_pw
		if prog and prog.chapter_clears.has(ch_id):
			var rec: Dictionary = prog.chapter_clears[ch_id]
			var clears := int(rec.get("clears", 0))
			var brank := str(rec.get("best_rank", "-"))
			if clears > 0:
				rec_badge = "[클리어 %d회 · 최고 %s]" % [clears, brank]

		var clean_title := ch_title.strip_edges()
		var ch_prefix := "ch.%d" % ch_num
		if clean_title.to_lower().begins_with(ch_prefix):
			clean_title = clean_title.substr(ch_prefix.length()).strip_edges()
		var desc_line := "%s (권장 전투력 %d · 기준 %d초 · 4-WAVE 보스 토벌 + 3택1 버프)" % [ch_sub, rec_pw, par_s]
		var captured_id := ch_id
		_chal_dynamic_vbox.add_child(_make_challenge_card(
			"CH.%d  %s" % [ch_num, clean_title],
			rec_badge,
			desc_line,
			accent,
			"챕터 도전",
			func() -> void:
				if _main:
					_main.selected_stage = _lobby_challenge_stage
					close_all_modals()
					_main.start_story_chapter(captured_id, int(_lobby_challenge_stage)),
			"대기방 설정",
			func() -> void:
				if _main:
					_room_draft_ensure()
					_room_draft_mode = MainGame.GameMode.CHALLENGE
					_room_draft_stage = _lobby_challenge_stage
					_room_draft_chapter_id = captured_id
				_room_selected_title = "[스토리] CH.%d %s" % [ch_num, ch_title]
				toggle_waiting_room()
		))

	# 4) Daily Missions 4종
	_chal_dynamic_vbox.add_child(_make_panel_header_strip("일일 미션 4종 (보상 획득)", "일일 보상", COL_CYAN))
	var missions: Array = prog.get_daily_missions() if prog != null else []
	for m in missions:
		var m_id := str(m.get("id", ""))
		var m_title := str(m.get("title", ""))
		var m_desc := str(m.get("desc", ""))
		var cur_p := int(m.get("progress", 0))
		var tgt_p := maxi(1, int(m.get("target", 1)))
		var claimed := bool(m.get("claimed", false))
		var claimable := bool(m.get("claimable", false))
		var rw: Dictionary = m.get("rewards", {})
		var rw_parts: Array[String] = []
		if int(rw.get("gold", 0)) > 0:
			rw_parts.append("%d GM" % int(rw.get("gold", 0)))
		if int(rw.get("enhance_stones", 0)) > 0:
			rw_parts.append("강화석 %d" % int(rw.get("enhance_stones", 0)))
		if int(rw.get("boss_cores", 0)) > 0:
			rw_parts.append("코어 %d" % int(rw.get("boss_cores", 0)))
		if int(rw.get("crystals", 0)) > 0:
			rw_parts.append("크리스탈 %d" % int(rw.get("crystals", 0)))
		if int(rw.get("xp", 0)) > 0:
			rw_parts.append("%d XP" % int(rw.get("xp", 0)))

		var m_card := _make_sub_panel(COL_GREEN if claimable else (COL_BORDER if claimed else COL_CYAN))
		var m_row := HBoxContainer.new()
		m_row.add_theme_constant_override("separation", 8)
		m_card.add_child(m_row)

		var m_info_v := VBoxContainer.new()
		m_info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_info_v.add_theme_constant_override("separation", 2)
		m_row.add_child(m_info_v)

		var m_head_h := HBoxContainer.new()
		m_head_h.add_theme_constant_override("separation", 6)
		m_info_v.add_child(m_head_h)
		var mt_lbl := Label.new()
		mt_lbl.text = "%s (%d / %d)" % [m_title, mini(cur_p, tgt_p), tgt_p]
		mt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mt_lbl.clip_text = true
		UIShonenTheme.style_bold_label(mt_lbl, 12, COL_GOLD if claimable else COL_TEXT, 1)
		m_head_h.add_child(mt_lbl)

		var md_lbl := Label.new()
		md_lbl.text = "%s  |  보상: %s" % [m_desc, ", ".join(rw_parts)]
		md_lbl.clip_text = true
		md_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UIShonenTheme.style_bold_label(md_lbl, 10, COL_SUBTEXT, 1)
		m_info_v.add_child(md_lbl)

		var btn_txt := "수령 완료" if claimed else ("보상 수령!" if claimable else "진행 중")
		var btn_col := Color(0.24, 0.22, 0.24) if not claimable else COL_GREEN
		var claim_btn := _make_compact_pill_btn(btn_txt, btn_col)
		claim_btn.custom_minimum_size = Vector2(96, 30)
		claim_btn.disabled = not claimable
		var cap_mid := m_id
		claim_btn.pressed.connect(func() -> void:
			if _main and _main.progression:
				_main.progression.claim_mission(cap_mid)
				_refresh_currency_bar()
				_refresh_enhancement_panels()
				_rebuild_challenge_pve_list()
		)
		m_row.add_child(claim_btn)
		_chal_dynamic_vbox.add_child(m_card)

# ==============================================================================
# SCREEN 4: PVE 3-CHOICE ROGUELITE BUFF MODAL (_pve_buff_overlay)
# ==============================================================================

func _build_pve_buff_modal(parent: Control) -> void:
	_pve_buff_overlay = ColorRect.new()
	_pve_buff_overlay.name = "PveBuffChoiceModal"
	_pve_buff_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pve_buff_overlay.color = Color(0.04, 0.03, 0.06, 0.86)
	_pve_buff_overlay.visible = false
	parent.add_child(_pve_buff_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pve_buff_overlay.add_child(center)

	var frame := _make_screen_panel(COL_GOLD)
	frame.custom_minimum_size = Vector2(860, 0)
	_pve_buff_frame = frame
	center.add_child(frame)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	frame.add_child(root_v)

	var hdr := _make_header_bar_panel(COL_GOLD)
	root_v.add_child(hdr)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	hdr.add_child(hv)

	_pve_buff_title_lbl = Label.new()
	_pve_buff_title_lbl.text = "웨이브 클리어! 로그라이트 버프 선택 (3택1)"
	_pve_buff_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(_pve_buff_title_lbl, 20, COL_GOLD, 2)
	hv.add_child(_pve_buff_title_lbl)

	_pve_buff_sub_lbl = Label.new()
	_pve_buff_sub_lbl.text = "카드 클릭 또는 키보드 [1] [2] [3] 으로 즉시 버프를 선택하세요"
	_pve_buff_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(_pve_buff_sub_lbl, 12, UIShonenTheme.COL_IVORY, 1)
	hv.add_child(_pve_buff_sub_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 14)
	root_v.add_child(cards_row)

	_pve_buff_card_btns.clear()
	_pve_buff_card_titles.clear()
	_pve_buff_card_rarities.clear()
	_pve_buff_card_descs.clear()
	_pve_buff_card_stacks.clear()
	_pve_buff_card_stripes.clear()

	for i in 3:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(268, 272)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		var st := UIShonenTheme.make_panel_box(COL_GOLD, 6, 12, 12)
		var hov := UIShonenTheme.make_panel_box(COL_GOLD, 6, 12, 12, Color(0.24, 0.17, 0.12, 0.99), Color(0.16, 0.11, 0.08, 0.99))
		var prs := UIShonenTheme.make_panel_box(COL_ORANGE, 6, 12, 12, Color(0.30, 0.21, 0.14, 0.99), Color(0.20, 0.13, 0.09, 0.99))
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", prs)
		btn.add_theme_stylebox_override("focus", hov)
		var cap_i := i
		btn.pressed.connect(func() -> void: _on_pve_buff_card_pressed(cap_i))
		cards_row.add_child(btn)

		var stripe := ColorRect.new()
		stripe.anchor_left = 0.0
		stripe.anchor_right = 1.0
		stripe.anchor_top = 0.0
		stripe.offset_left = 4
		stripe.offset_right = -4
		stripe.offset_top = 4
		stripe.offset_bottom = 10
		stripe.color = COL_GOLD
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(stripe)

		var cv := VBoxContainer.new()
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 14
		cv.offset_right = -14
		cv.offset_top = 18
		cv.offset_bottom = -14
		cv.add_theme_constant_override("separation", 8)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cv)

		var c_top := HBoxContainer.new()
		c_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(c_top)
		var key_lbl := Label.new()
		key_lbl.text = "[%d]" % (i + 1)
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_title_label(key_lbl, 16, COL_GOLD, 2)
		c_top.add_child(key_lbl)

		var r_lbl := Label.new()
		r_lbl.text = "RARE"
		r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(r_lbl, 11, COL_CYAN, 1)
		c_top.add_child(r_lbl)

		var t_lbl := Label.new()
		t_lbl.text = "버프 카드"
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_title_label(t_lbl, 16, UIShonenTheme.COL_IVORY, 2)
		cv.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = ""
		d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(d_lbl, 12, COL_TEXT, 1)
		cv.add_child(d_lbl)

		var s_lbl := Label.new()
		s_lbl.text = "보유 0 / 3"
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(s_lbl, 11, COL_SUBTEXT, 1)
		cv.add_child(s_lbl)

		_pve_buff_card_btns.append(btn)
		_pve_buff_card_stripes.append(stripe)
		_pve_buff_card_rarities.append(r_lbl)
		_pve_buff_card_titles.append(t_lbl)
		_pve_buff_card_descs.append(d_lbl)
		_pve_buff_card_stacks.append(s_lbl)

	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root_v.add_child(bot_row)

	_pve_buff_cashout_btn = _make_pill_btn("현재 층 보상 정산 후 귀환", COL_CRIMSON, true)
	_pve_buff_cashout_btn.visible = false
	_pve_buff_cashout_btn.pressed.connect(func() -> void:
		if _pve_buff_overlay:
			_pve_buff_overlay.visible = false
		if _main:
			_main.finish_endless_tower_early()
	)
	bot_row.add_child(_pve_buff_cashout_btn)

func show_pve_buff_modal(choices: Array, is_tower: bool, floor_num: int, wave_num: int) -> void:
	if _pve_buff_overlay == null:
		return
	_pve_buff_choices_cache.clear()
	for c in choices:
		if c is Dictionary:
			_pve_buff_choices_cache.append(c)

	if is_tower:
		_pve_buff_title_lbl.text = "%d층 돌파! 로그라이트 버프 선택 (3택1)" % floor_num
	else:
		_pve_buff_title_lbl.text = "웨이브 %d 클리어! 로그라이트 버프 선택 (3택1)" % wave_num

	for i in _pve_buff_card_btns.size():
		var btn := _pve_buff_card_btns[i]
		if i >= _pve_buff_choices_cache.size():
			btn.visible = false
			continue
		btn.visible = true
		var card: Dictionary = _pve_buff_choices_cache[i]
		var col: Color = card.get("color", COL_GOLD) if card.get("color", COL_GOLD) is Color else COL_GOLD
		var rarity := str(card.get("rarity", "common")).to_upper()
		var cat := str(card.get("category", "")).to_upper()
		var cur_st := int(card.get("current_stacks", 0))
		var max_st := int(card.get("max_stacks", 3))
		_pve_buff_card_stripes[i].color = col
		_pve_buff_card_rarities[i].text = "%s · %s" % [rarity, cat]
		_pve_buff_card_rarities[i].add_theme_color_override("font_color", col.lightened(0.25))
		_pve_buff_card_titles[i].text = str(card.get("name", "강화 버프"))
		_pve_buff_card_descs[i].text = str(card.get("desc", ""))
		_pve_buff_card_stacks[i].text = "현재 중첩 %d / %d  →  클릭/[%d]" % [cur_st, max_st, i + 1]

	if _pve_buff_cashout_btn:
		_pve_buff_cashout_btn.visible = is_tower and floor_num >= 1
	_hide_all_overlay_screens(false)
	_pve_buff_overlay.visible = true
	_sync_touch_pad_visibility()
	_sync_preview_viewports()
	if _pve_buff_card_btns.size() > 0 and _pve_buff_card_btns[0].visible:
		_focus_control(_pve_buff_card_btns[0])

func _on_pve_buff_card_pressed(idx: int) -> void:
	if _pve_buff_overlay == null or not _pve_buff_overlay.visible:
		return
	if idx < 0 or idx >= _pve_buff_choices_cache.size():
		return
	var buff_id := str(_pve_buff_choices_cache[idx].get("id", ""))
	_pve_buff_overlay.visible = false
	_sync_preview_viewports()
	if _main:
		_main.select_pve_buff(buff_id)

# ==============================================================================
# SCREEN 5: PVE S/A/B/C RANK & REWARD SETTLEMENT MODAL (_pve_result_overlay)
# ==============================================================================

func _build_pve_result_modal(parent: Control) -> void:
	_pve_result_overlay = ColorRect.new()
	_pve_result_overlay.name = "PveResultModal"
	_pve_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pve_result_overlay.color = Color(0.035, 0.025, 0.055, 0.90)
	_pve_result_overlay.visible = false
	parent.add_child(_pve_result_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pve_result_overlay.add_child(center)

	var panel := _make_screen_panel(COL_GOLD)
	panel.custom_minimum_size = Vector2(840, 0)
	_pve_res_panel = panel
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	panel.add_child(root_v)

	# 1) Top Clear Banner + Mode Title + Milestone Badges
	var hdr := _make_header_bar_panel(COL_GOLD)
	root_v.add_child(hdr)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	hdr.add_child(hv)

	_pve_res_banner_lbl = Label.new()
	_pve_res_banner_lbl.text = "BOSS CONQUERED!!"
	_pve_res_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(_pve_res_banner_lbl, 24, COL_GOLD, 3)
	hv.add_child(_pve_res_banner_lbl)

	var sub_hdr := HBoxContainer.new()
	sub_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_hdr.add_theme_constant_override("separation", 8)
	hv.add_child(sub_hdr)

	_pve_res_mode_lbl = Label.new()
	_pve_res_mode_lbl.text = "스토리 챌린지 정산"
	_pve_res_mode_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(_pve_res_mode_lbl, 12, UIShonenTheme.COL_IVORY, 1)
	sub_hdr.add_child(_pve_res_mode_lbl)

	_pve_res_badges.clear()
	for _bi in 3:
		var bp := PanelContainer.new()
		bp.visible = false
		var bst := StyleBoxFlat.new()
		bst.bg_color = Color(0.26, 0.16, 0.04, 0.96)
		bst.border_color = COL_GOLD
		bst.set_border_width_all(1)
		bst.set_corner_radius_all(2)
		bst.content_margin_left = 7
		bst.content_margin_right = 7
		bst.content_margin_top = 1
		bst.content_margin_bottom = 1
		bp.add_theme_stylebox_override("panel", bst)
		var bl := Label.new()
		bl.text = "NEW RECORD"
		UIShonenTheme.style_bold_label(bl, 10, COL_GOLD, 1)
		bp.add_child(bl)
		sub_hdr.add_child(bp)
		_pve_res_badges.append({"panel": bp, "style": bst, "lbl": bl})

	# 2) Two-Column Body: Left (Rank Stamp + Combat Breakdown) | Right (Dedicated Boss Loot Cards)
	var mid_h := HBoxContainer.new()
	mid_h.add_theme_constant_override("separation", 12)
	root_v.add_child(mid_h)

	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(268, 0)
	left_col.add_theme_constant_override("separation", 8)
	mid_h.add_child(left_col)

	_pve_res_rank_stage = PanelContainer.new()
	_pve_res_rank_stage.clip_contents = true
	_pve_res_rank_stage.add_theme_stylebox_override("panel", UIShonenTheme.make_rank_stage_style(COL_GOLD))
	left_col.add_child(_pve_res_rank_stage)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 2)
	_pve_res_rank_stage.add_child(rv)

	var r_cap := Label.new()
	r_cap.text = "CLEAR RANK"
	r_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(r_cap, 10, COL_SUBTEXT, 1)
	rv.add_child(r_cap)

	_pve_res_rank_lbl = Label.new()
	_pve_res_rank_lbl.text = "S"
	_pve_res_rank_lbl.custom_minimum_size = Vector2(120, 66)
	_pve_res_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pve_res_rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIShonenTheme.style_title_label(_pve_res_rank_lbl, 56, COL_GOLD, 5)
	rv.add_child(_pve_res_rank_lbl)

	_pve_res_rank_title_lbl = Label.new()
	_pve_res_rank_title_lbl.text = "압도적 제패!!"
	_pve_res_rank_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(_pve_res_rank_title_lbl, 13, COL_GOLD, 2)
	rv.add_child(_pve_res_rank_title_lbl)

	# Combat Report Score Breakdown Card
	var report_box := _make_sub_panel(COL_BORDER)
	left_col.add_child(report_box)
	var rep_v := VBoxContainer.new()
	rep_v.add_theme_constant_override("separation", 4)
	report_box.add_child(rep_v)

	_pve_res_score_lbl = Label.new()
	_pve_res_score_lbl.text = "종합 스코어  960 PTS"
	_pve_res_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(_pve_res_score_lbl, 13, COL_GOLD, 2)
	rep_v.add_child(_pve_res_score_lbl)

	var s_bar_row := _make_slim_bar_row("", COL_GOLD, 9, false, 0, false, 0)
	_pve_res_score_bar = s_bar_row["bar"]
	_pve_res_score_bar.max_value = 1100.0
	_pve_res_score_fill = s_bar_row["fill"]
	rep_v.add_child(s_bar_row["container"])

	_pve_res_breakdown_vals.clear()
	var metric_defs := [
		["time", "클리어 타임", COL_CYAN],
		["survival", "생존 · 피격", COL_GREEN],
		["combo", "최대 콤보", COL_ORANGE],
		["ko", "격파 · KO", COL_GOLD],
		["stagger", "브레이크 · 카운터", COL_PURPLE],
	]
	for md_def in metric_defs:
		var m_row := HBoxContainer.new()
		m_row.add_theme_constant_override("separation", 4)
		rep_v.add_child(m_row)
		var m_k := Label.new()
		m_k.text = str(md_def[1])
		m_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIShonenTheme.style_bold_label(m_k, 10, COL_SUBTEXT, 1)
		m_row.add_child(m_k)
		var m_v := Label.new()
		m_v.text = "-"
		m_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIShonenTheme.style_bold_label(m_v, 11, md_def[2] as Color, 1)
		m_row.add_child(m_v)
		_pve_res_breakdown_vals[str(md_def[0])] = m_v

	# Right Column: Record Strip + Dedicated Boss Loot Cards Grid + Buffs
	var reward_box := _make_sub_panel(COL_CYAN)
	reward_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_h.add_child(reward_box)
	var rw_v := VBoxContainer.new()
	rw_v.add_theme_constant_override("separation", 7)
	reward_box.add_child(rw_v)

	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 8)
	rw_v.add_child(rec_row)

	_pve_res_record_lbl = Label.new()
	_pve_res_record_lbl.text = "도달 기록"
	_pve_res_record_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pve_res_record_lbl.clip_text = true
	_pve_res_record_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_pve_res_record_lbl, 12, COL_CYAN, 2)
	rec_row.add_child(_pve_res_record_lbl)

	_pve_res_level_lbl = Label.new()
	_pve_res_level_lbl.text = ""
	_pve_res_level_lbl.visible = false
	_pve_res_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIShonenTheme.style_bold_label(_pve_res_level_lbl, 11, COL_GREEN, 2)
	rec_row.add_child(_pve_res_level_lbl)

	var loot_hdr := Label.new()
	loot_hdr.text = "BOSS BOUNTY & REWARD LOOT"
	UIShonenTheme.style_bold_label(loot_hdr, 11, COL_GOLD, 1)
	rw_v.add_child(loot_hdr)

	var loot_grid := GridContainer.new()
	loot_grid.columns = 3
	loot_grid.add_theme_constant_override("h_separation", 8)
	loot_grid.add_theme_constant_override("v_separation", 8)
	rw_v.add_child(loot_grid)

	_pve_res_loot_cards.clear()
	for _ci in 6:
		var cp := PanelContainer.new()
		cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cp.custom_minimum_size = Vector2(142, 70)
		var c_st := UIShonenTheme.make_reward_card_style(COL_GOLD)
		cp.add_theme_stylebox_override("panel", c_st)
		loot_grid.add_child(cp)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		cp.add_child(cv)

		var tag_l := Label.new()
		tag_l.text = "GOLD"
		tag_l.clip_text = true
		tag_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UIShonenTheme.style_bold_label(tag_l, 10, COL_SUBTEXT, 1)
		cv.add_child(tag_l)

		var val_l := Label.new()
		val_l.text = "+0"
		val_l.clip_text = true
		val_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UIShonenTheme.style_title_label(val_l, 17, COL_GOLD, 2)
		cv.add_child(val_l)

		var sub_l := Label.new()
		sub_l.text = ""
		sub_l.clip_text = true
		sub_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UIShonenTheme.style_bold_label(sub_l, 9, UIShonenTheme.COL_IVORY, 1)
		cv.add_child(sub_l)

		_pve_res_loot_cards.append({"panel": cp, "style": c_st, "tag": tag_l, "val": val_l, "sub": sub_l})

	_pve_res_rewards_lbl = Label.new()
	_pve_res_rewards_lbl.text = "보상: +0 GM"
	_pve_res_rewards_lbl.clip_text = true
	_pve_res_rewards_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_pve_res_rewards_lbl, 11, COL_GOLD, 1)
	rw_v.add_child(_pve_res_rewards_lbl)

	_pve_res_buffs_lbl = Label.new()
	_pve_res_buffs_lbl.text = "선택 버프: 없음"
	_pve_res_buffs_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pve_res_buffs_lbl.max_lines_visible = 2
	UIShonenTheme.style_bold_label(_pve_res_buffs_lbl, 10, COL_SUBTEXT, 1)
	rw_v.add_child(_pve_res_buffs_lbl)

	# 3) Bottom Arcade Action Row (Next Challenge / Retry / Lobby / Training)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	root_v.add_child(btn_row)

	_pve_res_next_btn = _make_pill_btn("다음 도전 [Enter]", COL_GREEN, true)
	_pve_res_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pve_res_next_btn.pressed.connect(_on_pve_next_challenge_pressed)
	btn_row.add_child(_pve_res_next_btn)

	_pve_res_retry_btn = _make_pill_btn("재도전", COL_ORANGE, true)
	_pve_res_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pve_res_retry_btn.pressed.connect(func() -> void:
		close_all_modals()
		if _main:
			var md := int(_last_pve_summary.get("mode", PveManager.PveMode.STORY_CHALLENGE))
			var rid := str(_last_pve_summary.get("run_id", "ch1_pirate_raid"))
			if md == PveManager.PveMode.ENDLESS_TOWER:
				_main.start_endless_tower(1)
			elif md == PveManager.PveMode.BOSS_RAID:
				_main.start_boss_raid(rid)
			elif md == PveManager.PveMode.CHALLENGE_CAMPAIGN:
				# 재도전 = 방금 시작했던 스테이지부터 (최종 보스·스테이지 바로가기로 들어온 경우 포함)
				var retry_stage: int = _main.selected_challenge_stage_num if rid == _main.selected_challenge_campaign_id else 1
				_main.start_challenge_campaign(rid, retry_stage)
			else:
				_main.start_story_chapter(rid)
	)
	btn_row.add_child(_pve_res_retry_btn)

	_pve_res_lobby_btn = _make_pill_btn("로비로 (Esc)", COL_BLUE, true)
	_pve_res_lobby_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pve_res_lobby_btn.pressed.connect(show_lobby)
	btn_row.add_child(_pve_res_lobby_btn)

	_pve_res_train_btn = _make_pill_btn("연습장", Color(0.24, 0.30, 0.36), true)
	_pve_res_train_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pve_res_train_btn.pressed.connect(func() -> void:
		close_all_modals()
		if _main:
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	btn_row.add_child(_pve_res_train_btn)

func _on_pve_next_challenge_pressed() -> void:
	close_all_modals()
	if _main == null:
		return
	var md := int(_last_pve_summary.get("mode", PveManager.PveMode.STORY_CHALLENGE))
	var rid := str(_last_pve_summary.get("run_id", "ch1_pirate_raid"))
	if md == PveManager.PveMode.CHALLENGE_CAMPAIGN:
		var c_ids := PveManager.get_challenge_campaign_ids()
		var c_idx := c_ids.find(rid)
		var next_cid := c_ids[(c_idx + 1) % c_ids.size()] if (c_idx >= 0 and not c_ids.is_empty()) else "grand_line"
		_main.start_challenge_campaign(next_cid, 1)
	elif md == PveManager.PveMode.STORY_CHALLENGE:
		var ids := PveManager.get_chapter_ids()
		var idx := ids.find(rid)
		if idx >= 0 and idx + 1 < ids.size():
			_main.start_story_chapter(ids[idx + 1])
		else:
			_main.start_boss_raid("raid_" + rid)
	elif md == PveManager.PveMode.BOSS_RAID:
		var presets := PveManager.get_boss_raid_presets()
		var r_idx := 0
		for pi in presets.size():
			if str(presets[pi].get("id", "")) == rid:
				r_idx = (pi + 1) % presets.size()
				break
		_main.start_boss_raid(str(presets[r_idx].get("id", "raid_ch1_pirate_raid")))
	elif md == PveManager.PveMode.ENDLESS_TOWER:
		_main.start_endless_tower(1)
	else:
		_main.start_story_chapter(rid)

func _set_pve_loot_card(idx: int, tag_txt: String, val_txt: String, sub_txt: String, accent: Color) -> void:
	if idx < 0 or idx >= _pve_res_loot_cards.size():
		return
	var c: Dictionary = _pve_res_loot_cards[idx]
	var st: StyleBoxFlat = c["style"]
	st.border_color = accent
	st.bg_color = Color(accent.r * 0.14 + 0.075, accent.g * 0.12 + 0.062, accent.b * 0.14 + 0.078, 0.98)
	(c["tag"] as Label).text = tag_txt
	var vl := c["val"] as Label
	vl.text = val_txt
	vl.add_theme_color_override("font_color", accent.lightened(0.18))
	(c["sub"] as Label).text = sub_txt

func show_pve_result_modal(summary: Dictionary, reward_res: Dictionary) -> void:
	if _pve_result_overlay == null:
		return
	_last_pve_summary = summary.duplicate(true)
	_hide_all_overlay_screens(false)
	if _banner_panel:
		_banner_panel.visible = false

	var cleared := bool(summary.get("cleared", false))
	var md := int(summary.get("mode", PveManager.PveMode.STORY_CHALLENGE))
	var rid := str(summary.get("run_id", ""))
	var wave := int(summary.get("reached_wave", 1))
	var floor_num := int(summary.get("reached_floor", 0))
	var rk: Dictionary = summary.get("rank_result", {})
	var rank_char := str(rk.get("rank", "C"))
	var score := int(rk.get("score", 0))
	var grade_title := str(rk.get("grade_title", "임무 완수"))
	var bd: Dictionary = rk.get("breakdown", {})
	var inp: Dictionary = rk.get("inputs", {})
	var rw: Dictionary = reward_res.get("rewards", {})
	var lvup: Dictionary = reward_res.get("level_up", {})
	var boss_killed := bool(summary.get("boss_defeated", inp.get("boss_defeated", false)))

	var rank_col := COL_GOLD if rank_char == "S" else (COL_CYAN if rank_char == "A" else (COL_GREEN if rank_char == "B" else Color(0.78, 0.82, 0.90)))
	if not cleared:
		rank_col = COL_CRIMSON

	if cleared:
		_pve_res_banner_lbl.text = "BOSS CONQUERED!!" if boss_killed else "CHALLENGE CLEAR!!"
		_pve_res_banner_lbl.add_theme_color_override("font_color", COL_GOLD)
	else:
		_pve_res_banner_lbl.text = "DEFEAT  //  도전 종료"
		_pve_res_banner_lbl.add_theme_color_override("font_color", COL_CRIMSON)

	var ch_cfg := PveManager.get_chapter(rid)
	var mode_title := str(ch_cfg.get("title", "스토리 챌린지"))
	if md == PveManager.PveMode.CHALLENGE_CAMPAIGN:
		var camp_cfg := PveManager.get_challenge_campaign(rid)
		mode_title = "챌린지 캠페인 · %s" % str(camp_cfg.get("title", rid))
	elif md == PveManager.PveMode.ENDLESS_TOWER:
		mode_title = "무한의 탑 (%d층 도달)" % floor_num
	elif md == PveManager.PveMode.BOSS_RAID:
		var bname := str(summary.get("boss_name", ""))
		mode_title = "보스 레이드 · %s" % (bname if bname != "" else rid)
	_pve_res_mode_lbl.text = mode_title

	# Badges (NEW RECORD / FIRST CLEAR / PHASE 2 CLEAR)
	var badge_specs: Array[Dictionary] = []
	if bool(reward_res.get("new_record", false)):
		badge_specs.append({"txt": "★ NEW RECORD", "col": COL_GOLD})
	if int(rw.get("first_clear_crystals", 0)) > 0:
		badge_specs.append({"txt": "FIRST CLEAR!", "col": COL_CYAN})
	if cleared and int(summary.get("boss_phase_reached", 1)) >= 2:
		badge_specs.append({"txt": "PHASE 2 BREAK", "col": COL_ORANGE})
	for bi in _pve_res_badges.size():
		var b_entry: Dictionary = _pve_res_badges[bi]
		var bp: PanelContainer = b_entry["panel"]
		if bi < badge_specs.size():
			var bspec: Dictionary = badge_specs[bi]
			var bc: Color = bspec["col"]
			var bst: StyleBoxFlat = b_entry["style"]
			bst.border_color = bc
			bst.bg_color = Color(bc.r * 0.25 + 0.05, bc.g * 0.22 + 0.04, bc.b * 0.20 + 0.05, 0.96)
			var bl: Label = b_entry["lbl"]
			bl.text = str(bspec["txt"])
			bl.add_theme_color_override("font_color", bc.lightened(0.20))
			bp.visible = true
		else:
			bp.visible = false

	# Left Column: Animated Rank Stamp + Breakdown
	if _pve_res_rank_stage:
		_pve_res_rank_stage.add_theme_stylebox_override("panel", UIShonenTheme.make_rank_stage_style(rank_col))
	_pve_res_rank_lbl.text = rank_char
	_pve_res_rank_lbl.add_theme_color_override("font_color", rank_col)
	_pve_res_rank_title_lbl.text = grade_title
	_pve_res_rank_title_lbl.add_theme_color_override("font_color", rank_col.lightened(0.14))

	_pve_res_score_lbl.text = "종합 스코어  %d PTS" % score
	if _pve_res_score_bar:
		_pve_res_score_bar.value = clampf(float(score), 0.0, 1100.0)
	if _pve_res_score_fill:
		_pve_res_score_fill.bg_color = rank_col

	var elapsed_s := float(summary.get("elapsed_sec", inp.get("elapsed_sec", 0.0)))
	var dmg_taken := float(summary.get("damage_taken", inp.get("damage_taken", 0.0)))
	var max_combo := int(summary.get("max_combo", inp.get("max_combo", 0)))
	var ko_cnt := int(summary.get("ko_count", inp.get("ko_count", 0)))
	var staggers := int(summary.get("boss_stagger_count", inp.get("boss_stagger_count", 0)))
	var interrupts := int(summary.get("telegraph_interrupt_count", inp.get("telegraph_interrupt_count", 0)))

	(_pve_res_breakdown_vals["time"] as Label).text = "%.1fs (+%d)" % [elapsed_s, int(bd.get("time_score", 0))]
	(_pve_res_breakdown_vals["survival"] as Label).text = "피격 %.0f (+%d)" % [dmg_taken, int(bd.get("survival_score", 0))]
	(_pve_res_breakdown_vals["combo"] as Label).text = "%d HIT (+%d)" % [max_combo, int(bd.get("combo_score", 0))]
	(_pve_res_breakdown_vals["ko"] as Label).text = "%d KO (+%d)" % [ko_cnt, int(bd.get("ko_score", 0))]
	(_pve_res_breakdown_vals["stagger"] as Label).text = "%d회 / %d회 (+%d)" % [staggers, interrupts, int(bd.get("technique_score", 0))]

	var rec_txt := "도달: 무한의 탑 %d층" % floor_num
	if md == PveManager.PveMode.BOSS_RAID:
		rec_txt = "도달: 보스 레이드 토벌" if cleared else "도달: 보스 레이드 도전 종료"
	elif md == PveManager.PveMode.CHALLENGE_CAMPAIGN:
		var c_tot := maxi(1, int(PveManager.get_challenge_campaign(rid).get("stage_count", 6)))
		rec_txt = "도달: STAGE %d / %d" % [wave, c_tot]
	elif md != PveManager.PveMode.ENDLESS_TOWER:
		rec_txt = "도달: WAVE %d / %d" % [wave, MainGame.MAX_CHALLENGE_WAVES]
	if bool(reward_res.get("new_record", false)):
		rec_txt += "  [NEW RECORD!]"
	_pve_res_record_lbl.text = rec_txt

	var gold_amt := int(rw.get("gold", 0))
	var stone_amt := int(rw.get("enhance_stones", 0))
	var core_amt := int(rw.get("boss_cores", 0))
	var crys_amt := int(rw.get("crystals", 0))
	var fc_crys := int(rw.get("first_clear_crystals", 0))
	var emote_coin_amt := int(rw.get("emote_coins", 250 if cleared else 100))
	var xp_amt := int(rw.get("xp", 0))
	var leveled := bool(lvup.get("leveled_up", false))
	var r_mult := float(rk.get("reward_mult", 1.0))

	if ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI:
		_set_pve_loot_card(0, "골드 (GM)", "+%d GM" % gold_amt, "랭크 ×%.2f 보너스" % r_mult, COL_GOLD)
		_set_pve_loot_card(1, "강화석", "+%d 개" % stone_amt, "장비 +10 강화 재료", COL_CYAN)
		_set_pve_loot_card(2, "보스 코어", "+%d CORE" % core_amt, "보스 현상금 전리품" if core_amt > 0 else "보스/레이드 드롭", COL_PURPLE)
		_set_pve_loot_card(3, "크리스탈", "+%d" % crys_amt, ("첫 클리어 +%d 포함!" % fc_crys) if fc_crys > 0 else "코스메틱/해금 재화", Color(0.42, 0.90, 1.0))
		_set_pve_loot_card(4, "경험치 (XP)", "+%d XP" % xp_amt, ("★ LV.%d 달성!" % int(lvup.get("new_level", 1))) if leveled else "계정 성장 경험치", COL_GREEN)

		var mission_sub := "보스 토벌 성과 반영"
		var mission_val := "PHASE %d 돌파" % int(summary.get("boss_phase_reached", 1))
		if _main and _main.progression:
			var dms := _main.progression.get_daily_missions()
			var done_cnt := 0
			var m_parts: Array[String] = []
			for dm in dms:
				if bool(dm.get("completed", false)):
					done_cnt += 1
				var ek := str(dm.get("event_key", ""))
				if ek in ["pve_clear", "boss_or_tower"]:
					var short_t := "돌파" if ek == "pve_clear" else "토벌"
					m_parts.append("%s %d/%d" % [short_t, int(dm.get("progress", 0)), int(dm.get("target", 1))])
			mission_val = "미션 %d / %d" % [done_cnt, dms.size()]
			if not m_parts.is_empty():
				mission_sub = " · ".join(m_parts)
		_set_pve_loot_card(5, "일일 미션 · 현상금", mission_val, mission_sub, COL_ORANGE)

		var rw_lines: Array[String] = [
			"+%d GM" % gold_amt,
			"+%d 강화석" % stone_amt,
		]
		if core_amt > 0:
			rw_lines.append("+%d 보스코어" % core_amt)
		if crys_amt > 0:
			rw_lines.append("+%d 크리스탈" % crys_amt)
		rw_lines.append("+%d XP" % xp_amt)
		_pve_res_rewards_lbl.text = "정산 합계: " + "  ·  ".join(rw_lines)
	else:
		_set_pve_loot_card(0, "비틱 코인", "+%d 코인" % emote_coin_amt, "비틱 이모션 상점 재화", COL_GOLD)
		_set_pve_loot_card(1, "기술서 파밍", "업데이트 예정", "Skill Tome 드롭 슬롯", COL_PURPLE)
		_set_pve_loot_card(2, "보스 토벌", "PHASE %d" % int(summary.get("boss_phase_reached", 1)), "보스 레이드 기록", COL_ORANGE)
		_set_pve_loot_card(3, "랭크 배율", "×%.2f" % r_mult, "RANK %s 평가 보상" % rank_char, COL_CYAN)
		_set_pve_loot_card(4, "경험치 (XP)", "+%d XP" % xp_amt, ("★ LV.%d 달성!" % int(lvup.get("new_level", 1))) if leveled else "계정 성장 경험치", COL_GREEN)
		_set_pve_loot_card(5, "최대 콤보", "%d HIT" % max_combo, "격파 %d KO 달성" % ko_cnt, Color(0.42, 0.90, 1.0))
		_pve_res_rewards_lbl.text = "정산 합계: +%d 비틱 코인  ·  +%d XP" % [emote_coin_amt, xp_amt]

	_pve_res_level_lbl.visible = leveled
	if leveled:
		_pve_res_level_lbl.text = "LEVEL UP!! LV.%d→%d" % [
			int(lvup.get("old_level", 1)),
			int(lvup.get("new_level", 1)),
		]

	var buffs: Array = summary.get("active_buffs", [])
	if buffs.is_empty():
		_pve_res_buffs_lbl.text = "선택 로그라이트 버프: 없음"
	else:
		var b_names: Array[String] = []
		for b in buffs:
			if b is Dictionary:
				b_names.append("%s ×%d" % [str(b.get("name", "")), int(b.get("stacks", 1))])
			elif b is String and str(b) != "":
				b_names.append(str(b))
		_pve_res_buffs_lbl.text = "획득 버프 (%d): %s" % [b_names.size(), ", ".join(b_names)]

	if _pve_res_next_btn:
		_pve_res_next_btn.visible = cleared and (md != PveManager.PveMode.ENDLESS_TOWER)
		if md == PveManager.PveMode.CHALLENGE_CAMPAIGN:
			_pve_res_next_btn.text = "다음 캠페인 [Enter]"
		elif md == PveManager.PveMode.STORY_CHALLENGE:
			var ids := PveManager.get_chapter_ids()
			var idx := ids.find(rid)
			_pve_res_next_btn.text = "다음 챕터 [Enter]" if (idx >= 0 and idx + 1 < ids.size()) else "보스 레이드 [Enter]"
		else:
			_pve_res_next_btn.text = "다음 도전 [Enter]"

	_pve_result_overlay.visible = true
	_sync_touch_pad_visibility()
	_sync_preview_viewports()
	_challenge_list_dirty = true
	_lobby_dirty = true
	_myroom_dirty = true
	_refresh_currency_bar()
	_refresh_enhancement_panels()
	call_deferred("_apply_responsive_layout")

	# Rank Slam & Staggered Card Pop-in Animation (skipped cleanly in headless for deterministic layout checks)
	if DisplayServer.get_name() != "headless":
		_pve_res_rank_lbl.pivot_offset = _pve_res_rank_lbl.size * 0.5
		_pve_res_rank_lbl.scale = Vector2(1.75, 1.75)
		_pve_res_rank_lbl.rotation_degrees = -10.0
		_pve_res_rank_lbl.modulate.a = 0.0

		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_pve_res_rank_lbl, "modulate:a", 1.0, 0.14)
		tw.tween_property(_pve_res_rank_lbl, "rotation_degrees", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_pve_res_rank_lbl, "scale", Vector2(0.90, 0.90), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.chain().tween_property(_pve_res_rank_lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		for ci in _pve_res_loot_cards.size():
			var card_p: PanelContainer = _pve_res_loot_cards[ci]["panel"]
			card_p.pivot_offset = card_p.size * 0.5
			card_p.scale = Vector2(0.88, 0.88)
			card_p.modulate.a = 0.0
			var dly := 0.08 + float(ci) * 0.055
			tw.parallel().tween_property(card_p, "modulate:a", 1.0, 0.16).set_delay(dly)
			tw.parallel().tween_property(card_p, "scale", Vector2.ONE, 0.22).set_delay(dly).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		_pve_res_anim_tween = tw
		SfxHelper.play(self, "rank_stamp", -3.0)
	else:
		_pve_res_rank_lbl.scale = Vector2.ONE
		_pve_res_rank_lbl.rotation_degrees = 0.0
		_pve_res_rank_lbl.modulate.a = 1.0
		for c_h in _pve_res_loot_cards:
			var cp_h: PanelContainer = c_h["panel"]
			cp_h.scale = Vector2.ONE
			cp_h.modulate.a = 1.0

	if _pve_res_next_btn != null and _pve_res_next_btn.visible:
		_focus_control(_pve_res_next_btn)
	else:
		_focus_control(_pve_res_retry_btn)

# ==============================================================================
# NARUTO STORM SHONEN FIGHTING ARCADE STYLE BUILDERS (powered by UIShonenTheme)
# ==============================================================================

func _make_header_bar_panel(accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIShonenTheme.make_header_bar_box(accent))
	return p

func _make_screen_panel(accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(accent, 10, 10, 8))
	return p

func _make_hud_panel(accent: Color, right_accent: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_DARK
	s.border_color = UIShonenTheme.COL_INK_PURE
	s.border_width_left = 2 if right_accent else 6
	s.border_width_right = 6 if right_accent else 2
	s.border_width_top = 2
	s.border_width_bottom = 4
	s.set_corner_radius_all(2)
	s.skew = Vector2(-0.10, 0.0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_size = 4
	s.shadow_offset = Vector2(3, 3)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.80)
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_sub_panel(accent: Color = COL_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(accent, 9, 6))
	return p

func _make_section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	UIShonenTheme.style_bold_label(l, 13, COL_GOLD, 1)
	return l

func _make_nav_tab_btn(label_txt: String, active: bool, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL
	UIShonenTheme.style_button_font(btn, 13, true, 2)
	_style_nav_tab_btn(btn, active, accent)
	return btn

func _style_nav_tab_btn(btn: Button, active: bool, accent: Color) -> void:
	var c_flags := 1 if active else 0
	var c_col := accent.to_rgba32()
	if btn.has_meta("_nt_flags") and int(btn.get_meta("_nt_flags")) == c_flags and int(btn.get_meta("_nt_col")) == c_col:
		return
	btn.set_meta("_nt_flags", c_flags)
	btn.set_meta("_nt_col", c_col)
	btn.add_theme_color_override("font_color", UIShonenTheme.COL_IVORY if active else COL_SUBTEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var hov_col := accent.lightened(0.08) if active else Color(0.24, 0.19, 0.21, 0.98)
	var bg_col := accent.darkened(0.06) if active else Color(0.16, 0.13, 0.15, 0.96)
	if btn.has_meta("_nt_st"):
		var st: StyleBoxFlat = btn.get_meta("_nt_st")
		var hov: StyleBoxFlat = btn.get_meta("_nt_hov")
		var prs: StyleBoxFlat = btn.get_meta("_nt_prs")
		var foc: StyleBoxFlat = btn.get_meta("_nt_foc")
		st.bg_color = bg_col
		st.border_width_bottom = 4 if active else 3
		hov.bg_color = hov_col
		hov.border_width_bottom = 4 if active else 3
		prs.bg_color = bg_col.darkened(0.14)
		prs.border_width_bottom = 4 if active else 3
		foc.bg_color = hov_col
		foc.border_width_bottom = 4 if active else 3
		return
	var st := UIShonenTheme.make_shonen_tab_style(active, accent, false)
	var hov := UIShonenTheme.make_shonen_tab_style(active, accent, true)
	var prs := st.duplicate() as StyleBoxFlat
	prs.bg_color = st.bg_color.darkened(0.14)
	var foc := hov.duplicate() as StyleBoxFlat
	foc.border_color = COL_GOLD
	btn.set_meta("_nt_st", st)
	btn.set_meta("_nt_hov", hov)
	btn.set_meta("_nt_prs", prs)
	btn.set_meta("_nt_foc", foc)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", foc)

func _make_pill_btn(label_txt: String, bg_col: Color, focusable: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	UIShonenTheme.style_button_font(btn, 14, true, 1)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", UIShonenTheme.COL_GOLD_PALE)
	btn.add_theme_stylebox_override("normal", UIShonenTheme.make_arcade_btn_box(bg_col, "normal", 8, 12, 6, 4))
	btn.add_theme_stylebox_override("hover", UIShonenTheme.make_arcade_btn_box(bg_col, "hover", 8, 12, 6, 4))
	btn.add_theme_stylebox_override("pressed", UIShonenTheme.make_arcade_btn_box(bg_col, "pressed", 8, 12, 6, 4))
	btn.add_theme_stylebox_override("focus", UIShonenTheme.make_arcade_btn_box(bg_col, "focus", 8, 12, 6, 4))
	return btn

func _make_compact_pill_btn(label_txt: String, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	UIShonenTheme.style_button_font(btn, 12, false, 0)
	btn.add_theme_color_override("font_color", UIShonenTheme.COL_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_set_compact_pill_color(btn, bg_col)
	return btn

func _set_compact_pill_color(btn: Button, bg_col: Color) -> void:
	var c_col := bg_col.to_rgba32()
	if btn.has_meta("_pill_col") and int(btn.get_meta("_pill_col")) == c_col:
		return
	btn.set_meta("_pill_col", c_col)
	for st in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(st, UIShonenTheme.make_arcade_btn_box(bg_col, st, 5, 8, 4, 3))

func _make_card_btn(label_txt: String, focusable: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	UIShonenTheme.style_button_font(btn, 13, false, 0)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_set_card_btn_active(btn, false, COL_ORANGE)
	return btn

func _set_card_btn_active(btn: Button, active: bool, accent: Color, show_idle_stripe: bool = false) -> void:
	var c_flags := ((1 if active else 0) << 1) | (1 if show_idle_stripe else 0)
	var c_col := accent.to_rgba32()
	if btn.has_meta("_c_flags") and int(btn.get_meta("_c_flags")) == c_flags and int(btn.get_meta("_c_col")) == c_col:
		return
	btn.set_meta("_c_flags", c_flags)
	btn.set_meta("_c_col", c_col)
	var bg_col := Color(accent.r * 0.44 + 0.14, accent.g * 0.36 + 0.08, accent.b * 0.28 + 0.06, 0.98) if active else UIShonenTheme.COL_IRON_IDLE
	var bd_col := (COL_GOLD if accent.get_luminance() < 0.35 else accent.lightened(0.28)) if active else UIShonenTheme.COL_INK_PURE
	var bw_left := 5 if active else 2
	btn.add_theme_color_override("font_color", Color.WHITE if active else COL_TEXT)
	if show_idle_stripe:
		var pip: ColorRect = btn.get_meta("_shonen_pip") if btn.has_meta("_shonen_pip") else null
		if pip == null:
			pip = ColorRect.new()
			pip.anchor_left = 0.0
			pip.anchor_right = 0.0
			pip.anchor_top = 0.0
			pip.anchor_bottom = 1.0
			pip.offset_left = 2
			pip.offset_right = 6
			pip.offset_top = 2
			pip.offset_bottom = -3
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(pip)
			btn.set_meta("_shonen_pip", pip)
		pip.color = COL_GOLD if active else accent
	if btn.has_meta("_cached_card_st"):
		var st: StyleBoxFlat = btn.get_meta("_cached_card_st")
		var hov: StyleBoxFlat = btn.get_meta("_cached_card_hov")
		st.bg_color = bg_col
		st.border_color = bd_col
		st.border_width_left = bw_left
		st.border_width_top = 2 if active else 1
		st.content_margin_left = 12 if show_idle_stripe else 8
		hov.bg_color = bg_col.lightened(0.10)
		hov.border_color = COL_GOLD if active else UIShonenTheme.COL_WARM_RIM
		hov.border_width_left = bw_left
		hov.content_margin_left = 12 if show_idle_stripe else 8
		return
	var st := UIShonenTheme.make_shonen_card_style(active, accent, show_idle_stripe, false)
	var hov := UIShonenTheme.make_shonen_card_style(active, accent, show_idle_stripe, true)
	var foc := hov.duplicate() as StyleBoxFlat
	foc.border_color = COL_GOLD
	btn.set_meta("_cached_card_st", st)
	btn.set_meta("_cached_card_hov", hov)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", foc)

func _make_dock_btn(label_txt: String) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	UIShonenTheme.style_button_font(btn, 11, false, 1)
	btn.add_theme_color_override("font_color", COL_TEXT)
	_style_dock_btn(btn, false, COL_GOLD)
	return btn

func _style_dock_btn(btn: Button, active: bool, accent: Color) -> void:
	var bg_col := Color(accent.r * 0.46 + 0.10, accent.g * 0.36 + 0.06, accent.b * 0.28 + 0.06, 0.96) if active else Color(0.09, 0.072, 0.09, 0.90)
	var bd_col := COL_GOLD if active else UIShonenTheme.COL_INK_PURE
	var bw := 2
	if btn.has_meta("_cached_dock_st"):
		var st: StyleBoxFlat = btn.get_meta("_cached_dock_st")
		var hov: StyleBoxFlat = btn.get_meta("_cached_dock_hov")
		st.bg_color = bg_col
		st.border_color = bd_col
		st.set_border_width_all(bw)
		hov.bg_color = bg_col.lightened(0.14)
		hov.border_color = COL_GOLD
		hov.set_border_width_all(bw)
		return
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = bd_col
	st.set_border_width_all(bw)
	st.set_corner_radius_all(2)
	st.skew = Vector2(-0.10, 0.0)
	st.content_margin_left = 5
	st.content_margin_right = 5
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	var hov := st.duplicate()
	hov.bg_color = bg_col.lightened(0.14)
	hov.border_color = COL_GOLD
	btn.set_meta("_cached_dock_st", st)
	btn.set_meta("_cached_dock_hov", hov)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)

func _make_arcade_hp_row(fill_col: Color, bar_h: int = 16, show_val: bool = true, skewed: bool = true) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.custom_minimum_size = Vector2(0, bar_h)
	hbox.add_child(stack)

	var skew_vec := Vector2(-0.22, 0.0) if skewed else Vector2.ZERO

	# Trailing delayed damage bar (fiery amber glow behind main HP bar)
	var trail := ProgressBar.new()
	trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = UIShonenTheme.COL_BG_WELL
	bg.border_color = UIShonenTheme.COL_INK_PURE
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(1)
	bg.skew = skew_vec
	var tr_fg := StyleBoxFlat.new()
	tr_fg.bg_color = Color(1.0, 0.68, 0.14, 0.96)
	tr_fg.set_corner_radius_all(1)
	tr_fg.skew = skew_vec
	trail.add_theme_stylebox_override("background", bg)
	trail.add_theme_stylebox_override("fill", tr_fg)
	stack.add_child(trail)

	# Foreground real HP bar
	var bar := ProgressBar.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	var clear_bg := StyleBoxEmpty.new()
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.border_color = fill_col.lightened(0.35)
	fg.border_width_top = 2
	fg.set_corner_radius_all(1)
	fg.skew = skew_vec
	bar.add_theme_stylebox_override("background", clear_bg)
	bar.add_theme_stylebox_override("fill", fg)
	stack.add_child(bar)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(58, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIShonenTheme.style_bold_label(val_lbl, 11, COL_TEXT, 2)
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "trail": trail, "val": val_lbl}

func _make_slim_bar_row(tag: String, fill_col: Color, bar_h: int = 10, show_val: bool = false, tag_w: int = 24, skewed: bool = true, val_w: int = 48) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)

	if tag != "" or tag_w > 0:
		var tag_lbl := Label.new()
		tag_lbl.text = tag
		tag_lbl.custom_minimum_size = Vector2(tag_w, 0)
		UIShonenTheme.style_bold_label(tag_lbl, 11, COL_SUBTEXT, 1)
		hbox.add_child(tag_lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size = Vector2(0, bar_h)
	bar.show_percentage = false

	var skew_vec := Vector2(-0.22, 0.0) if skewed else Vector2.ZERO
	var bg := StyleBoxFlat.new()
	bg.bg_color = UIShonenTheme.COL_BG_WELL
	bg.border_color = UIShonenTheme.COL_INK_PURE if skewed else UIShonenTheme.COL_IRON_BORDER
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(1)
	bg.skew = skew_vec
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.border_color = fill_col.lightened(0.30)
	fg.border_width_top = 1
	fg.set_corner_radius_all(1)
	fg.skew = skew_vec
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	hbox.add_child(bar)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(val_w, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIShonenTheme.style_bold_label(val_lbl, 11, COL_TEXT, 1)
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "val": val_lbl, "fill": fg}

func _make_panel_header_strip(title_txt: String, badge_txt: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIShonenTheme.make_header_strip_box(accent))

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_title_label(t_lbl, 15, UIShonenTheme.COL_IVORY, 1)
	h.add_child(t_lbl)

	if badge_txt != "":
		var b_lbl := Label.new()
		b_lbl.text = badge_txt
		UIShonenTheme.style_bold_label(b_lbl, 12, COL_GOLD, 1)
		h.add_child(b_lbl)

	return p

# ==============================================================================
# SCREEN 7: AUDIO / MAPLE-STYLE 4-BGM SELECTOR / DYNAMIC CAMERA MODAL (_settings_overlay)
# ==============================================================================

func _is_dynamic_camera_tracking_enabled() -> bool:
	if ProjectSettings.has_setting("herocraft/camera_dynamic_tracking"):
		return bool(ProjectSettings.get_setting("herocraft/camera_dynamic_tracking"))
	return CameraRig.load_dynamic_tracking_setting()

func set_dynamic_camera_tracking(enabled: bool) -> void:
	CameraRig.set_dynamic_tracking_enabled(enabled, true)
	if _main != null and _main.camera_rig != null and _main.camera_rig.has_method("apply_dynamic_tracking_mode"):
		_main.camera_rig.call("apply_dynamic_tracking_mode", enabled)
	_refresh_settings_modal()

func _build_settings_modal(parent: Control) -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.name = "SettingsModalOverlay"
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.02, 0.03, 0.06, 0.84)
	_settings_overlay.visible = false
	parent.add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	_settings_card = _make_screen_panel(COL_CYAN)
	_settings_card.custom_minimum_size = Vector2(640, 0)
	center.add_child(_settings_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	_settings_card.add_child(sv)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	sv.add_child(top_h)

	var hdr := _make_panel_header_strip("♪ 설정 · BGM & 다이내믹 카메라", "HeroCraft · BioForge", COL_CYAN)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(hdr)

	var close_x := _make_compact_pill_btn("닫기 (Esc)", Color(0.32, 0.22, 0.26))
	close_x.custom_minimum_size = Vector2(88, 30)
	close_x.pressed.connect(toggle_settings_modal)
	top_h.add_child(close_x)

	# 1) BGM Theme Selector (Auto + 4 Maple-inspired BGM tracks)
	var bgm_box := _make_sub_panel(COL_GOLD)
	sv.add_child(bgm_box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	bgm_box.add_child(bv)

	var bgm_hdr_row := HBoxContainer.new()
	bgm_hdr_row.add_theme_constant_override("separation", 8)
	bv.add_child(bgm_hdr_row)

	var bgm_sec_lbl := _make_section_label("1. 배경음악 (BGM) 실시간 테마 선택")
	bgm_hdr_row.add_child(bgm_sec_lbl)

	_settings_active_bgm_lbl = Label.new()
	_settings_active_bgm_lbl.text = "■ BGM 꺼짐"
	_settings_active_bgm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_active_bgm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_settings_active_bgm_lbl.clip_text = true
	_settings_active_bgm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_settings_active_bgm_lbl, 12, COL_GOLD, 1)
	bgm_hdr_row.add_child(_settings_active_bgm_lbl)

	# BGM is off by default (8644464): the on/off switch sits right next to the status
	_settings_bgm_power_btn = _make_compact_pill_btn("▶ BGM 켜기", COL_GREEN)
	_settings_bgm_power_btn.custom_minimum_size = Vector2(96, 26)
	_settings_bgm_power_btn.pressed.connect(_toggle_settings_bgm_muted)
	bgm_hdr_row.add_child(_settings_bgm_power_btn)

	_settings_bgm_btns.clear()
	var auto_btn := _make_card_btn("★ 자동 (상황별 테마 전환 — 로비·대전·결전 자동 매칭)", true)
	auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_btn.custom_minimum_size = Vector2(0, 32)
	auto_btn.clip_text = true
	auto_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	auto_btn.add_theme_font_size_override("font_size", 12)
	auto_btn.pressed.connect(func() -> void:
		if _main and _main.bgm:
			_main.bgm.select_bgm_by_id("auto", 0.40, true)
		_refresh_settings_modal()
	)
	bv.add_child(auto_btn)
	_settings_bgm_btns["auto"] = auto_btn

	var bgm_grid := GridContainer.new()
	bgm_grid.columns = 2
	bgm_grid.add_theme_constant_override("h_separation", 6)
	bgm_grid.add_theme_constant_override("v_separation", 6)
	bv.add_child(bgm_grid)

	for entry in BgmManager.BGM_CATALOG:
		var bid := str(entry.get("id", ""))
		var b_title := str(entry.get("title", bid))
		var b_ctx := str(entry.get("recommended_context", ""))
		var b_mood := str(entry.get("mood", ""))
		var b_bpm := int(entry.get("bpm", 120))
		var btn := _make_card_btn("♪ %s  (%s · %s · %dBPM)" % [b_title, b_ctx, b_mood, b_bpm], true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_size_override("font_size", 11)
		var cap_id := bid
		btn.pressed.connect(func() -> void:
			if _main and _main.bgm:
				_main.bgm.select_bgm_by_id(cap_id, 0.40, true)
			_refresh_settings_modal()
		)
		bgm_grid.add_child(btn)
		_settings_bgm_btns[bid] = btn

	# 2) BGM & SFX Volume Sliders + Mute Toggles
	var vol_box := _make_sub_panel(COL_BORDER)
	sv.add_child(vol_box)
	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 6)
	vol_box.add_child(vv)
	vv.add_child(_make_section_label("2. 오디오 볼륨 & 음소거"))

	var bgm_vol_row := HBoxContainer.new()
	bgm_vol_row.add_theme_constant_override("separation", 8)
	vv.add_child(bgm_vol_row)
	var bgm_v_lbl := Label.new()
	bgm_v_lbl.text = "BGM 볼륨"
	bgm_v_lbl.custom_minimum_size = Vector2(78, 0)
	UIShonenTheme.style_bold_label(bgm_v_lbl, 12, COL_TEXT, 1)
	bgm_vol_row.add_child(bgm_v_lbl)

	_settings_bgm_slider = HSlider.new()
	_settings_bgm_slider.min_value = 0.0
	_settings_bgm_slider.max_value = 100.0
	_settings_bgm_slider.step = 1.0
	_settings_bgm_slider.value = 85.0
	_settings_bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_bgm_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_settings_bgm_slider.value_changed.connect(func(v: float) -> void:
		if _settings_syncing:
			return
		if _main and _main.bgm:
			_main.bgm.set_bgm_volume_linear(v / 100.0, true)
		if _settings_bgm_val_lbl:
			_settings_bgm_val_lbl.text = _settings_vol_text(int(round(v)), _main != null and _main.bgm != null and _main.bgm.is_muted())
	)
	bgm_vol_row.add_child(_settings_bgm_slider)

	_settings_bgm_val_lbl = Label.new()
	_settings_bgm_val_lbl.text = "85%"
	_settings_bgm_val_lbl.custom_minimum_size = Vector2(42, 0)
	_settings_bgm_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIShonenTheme.style_bold_label(_settings_bgm_val_lbl, 12, COL_CYAN, 1)
	bgm_vol_row.add_child(_settings_bgm_val_lbl)

	_settings_bgm_mute_btn = _make_compact_pill_btn("▶ 켜기", COL_GREEN)
	_settings_bgm_mute_btn.custom_minimum_size = Vector2(74, 26)
	_settings_bgm_mute_btn.pressed.connect(_toggle_settings_bgm_muted)
	bgm_vol_row.add_child(_settings_bgm_mute_btn)

	var sfx_vol_row := HBoxContainer.new()
	sfx_vol_row.add_theme_constant_override("separation", 8)
	vv.add_child(sfx_vol_row)
	var sfx_v_lbl := Label.new()
	sfx_v_lbl.text = "효과음 SFX"
	sfx_v_lbl.custom_minimum_size = Vector2(78, 0)
	UIShonenTheme.style_bold_label(sfx_v_lbl, 12, COL_TEXT, 1)
	sfx_vol_row.add_child(sfx_v_lbl)

	_settings_sfx_slider = HSlider.new()
	_settings_sfx_slider.min_value = 0.0
	_settings_sfx_slider.max_value = 100.0
	_settings_sfx_slider.step = 1.0
	_settings_sfx_slider.value = 100.0
	_settings_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_sfx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_settings_sfx_slider.value_changed.connect(func(v: float) -> void:
		if _settings_syncing:
			return
		if _main and _main.bgm:
			_main.bgm.set_sfx_volume_linear(v / 100.0, true)
		if _settings_sfx_val_lbl:
			_settings_sfx_val_lbl.text = _settings_vol_text(int(round(v)), _main != null and _main.bgm != null and _main.bgm.is_sfx_muted())
	)
	sfx_vol_row.add_child(_settings_sfx_slider)

	_settings_sfx_val_lbl = Label.new()
	_settings_sfx_val_lbl.text = "100%"
	_settings_sfx_val_lbl.custom_minimum_size = Vector2(42, 0)
	_settings_sfx_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIShonenTheme.style_bold_label(_settings_sfx_val_lbl, 12, COL_GOLD, 1)
	sfx_vol_row.add_child(_settings_sfx_val_lbl)

	_settings_sfx_mute_btn = _make_compact_pill_btn("■ 끄기", COL_GREEN)
	_settings_sfx_mute_btn.custom_minimum_size = Vector2(74, 26)
	_settings_sfx_mute_btn.pressed.connect(func() -> void:
		if _main and _main.bgm:
			_main.bgm.set_sfx_muted(not _main.bgm.is_sfx_muted(), true)
		_refresh_settings_modal()
	)
	sfx_vol_row.add_child(_settings_sfx_mute_btn)

	# 3) Dynamic Telephoto Camera Tracking Toggle (40 deg Telephoto ON <-> 52 deg Classic Fixed)
	var cam_box := _make_sub_panel(COL_CYAN)
	sv.add_child(cam_box)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	cam_box.add_child(cv)
	cv.add_child(_make_section_label("3. 전투 카메라 트래킹 모드 (실시간 즉시 반영)"))

	var cam_btn_row := HBoxContainer.new()
	cam_btn_row.add_theme_constant_override("separation", 8)
	cv.add_child(cam_btn_row)

	_settings_cam_dyn_btn = _make_card_btn("★ 40° 망원 박진감 ON (기본)", true)
	_settings_cam_dyn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_cam_dyn_btn.custom_minimum_size = Vector2(0, 34)
	_settings_cam_dyn_btn.add_theme_font_size_override("font_size", 12)
	_settings_cam_dyn_btn.pressed.connect(func() -> void: set_dynamic_camera_tracking(true))
	cam_btn_row.add_child(_settings_cam_dyn_btn)

	_settings_cam_classic_btn = _make_card_btn("52° 클래식 고정 뷰", true)
	_settings_cam_classic_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_cam_classic_btn.custom_minimum_size = Vector2(0, 34)
	_settings_cam_classic_btn.add_theme_font_size_override("font_size", 12)
	_settings_cam_classic_btn.pressed.connect(func() -> void: set_dynamic_camera_tracking(false))
	cam_btn_row.add_child(_settings_cam_classic_btn)

	_settings_cam_desc_lbl = Label.new()
	_settings_cam_desc_lbl.text = "40° 망원 압축 시야 + 대시 속도감 팔로우 · 타격/공중 콤보 박진감 극대화"
	_settings_cam_desc_lbl.clip_text = true
	_settings_cam_desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_regular_label(_settings_cam_desc_lbl, 11, COL_SUBTEXT)
	cv.add_child(_settings_cam_desc_lbl)

	var done_btn := _make_pill_btn("설정 완료 · 돌아가기", COL_BLUE, true)
	done_btn.custom_minimum_size = Vector2(0, 38)
	done_btn.pressed.connect(toggle_settings_modal)
	sv.add_child(done_btn)

func _refresh_settings_modal() -> void:
	if _settings_overlay == null:
		return
	_settings_syncing = true
	var sel_id := "auto"
	var act_id := "dawn_plaza"
	var bgm_vol := 85
	var sfx_vol := 100
	var bgm_muted := false
	var sfx_muted := false
	if _main != null and _main.bgm != null:
		sel_id = _main.bgm.get_selected_bgm_id()
		act_id = _main.bgm.get_active_bgm_id()
		bgm_vol = int(round(_main.bgm.get_bgm_volume_linear() * 100.0))
		sfx_vol = int(round(_main.bgm.get_sfx_volume_linear() * 100.0))
		bgm_muted = _main.bgm.is_muted()
		sfx_muted = _main.bgm.is_sfx_muted()

	var act_entry: Dictionary = {}
	if _main != null and _main.bgm != null:
		act_entry = _main.bgm.get_bgm_entry(act_id)
	else:
		for ce in BgmManager.BGM_CATALOG:
			if str(ce.get("id", "")) == act_id:
				act_entry = ce
				break
	var act_title := str(act_entry.get("title", "여명의 정원"))
	var act_mood := str(act_entry.get("mood", "서정"))
	var mode_tag := " [자동]" if sel_id == "auto" else " [고정]"
	if _settings_active_bgm_lbl:
		# Muted (the default since 8644464): never claim playback; name what plays once turned on
		if bgm_muted:
			_settings_active_bgm_lbl.text = "■ BGM 꺼짐 · 켜면: %s%s" % [act_title, mode_tag]
		else:
			_settings_active_bgm_lbl.text = "▶ 재생 중: %s (%s)%s" % [act_title, act_mood, mode_tag]
		_settings_active_bgm_lbl.add_theme_color_override("font_color", COL_SUBTEXT if bgm_muted else COL_GOLD)
	var off_col := Color(0.32, 0.22, 0.26)
	if _settings_bgm_power_btn:
		_settings_bgm_power_btn.text = "▶ BGM 켜기" if bgm_muted else "■ BGM 끄기"
		_set_compact_pill_color(_settings_bgm_power_btn, COL_GREEN if bgm_muted else off_col)

	for bid in _settings_bgm_btns.keys():
		var bid_str: String = str(bid)
		var btn: Button = _settings_bgm_btns[bid]
		var is_sel: bool = (bid_str == sel_id)
		var is_playing: bool = (not bgm_muted and bid_str != "auto" and bid_str == act_id)
		var col := COL_GOLD if bid_str == "auto" else (COL_CYAN if is_playing else COL_ORANGE)
		_set_card_btn_active(btn, is_sel, col, is_playing)

	if _settings_bgm_slider:
		_settings_bgm_slider.value = float(bgm_vol)
	if _settings_bgm_val_lbl:
		_settings_bgm_val_lbl.text = _settings_vol_text(bgm_vol, bgm_muted)
	if _settings_bgm_mute_btn:
		_settings_bgm_mute_btn.text = "▶ 켜기" if bgm_muted else "■ 끄기"
		_set_compact_pill_color(_settings_bgm_mute_btn, COL_GREEN if bgm_muted else off_col)
	if _settings_sfx_slider:
		_settings_sfx_slider.value = float(sfx_vol)
	if _settings_sfx_val_lbl:
		_settings_sfx_val_lbl.text = _settings_vol_text(sfx_vol, sfx_muted)
	if _settings_sfx_mute_btn:
		_settings_sfx_mute_btn.text = "▶ 켜기" if sfx_muted else "■ 끄기"
		_set_compact_pill_color(_settings_sfx_mute_btn, COL_GREEN if sfx_muted else off_col)

	var dyn_cam := _is_dynamic_camera_tracking_enabled()
	if _settings_cam_dyn_btn:
		_set_card_btn_active(_settings_cam_dyn_btn, dyn_cam, COL_CYAN)
	if _settings_cam_classic_btn:
		_set_card_btn_active(_settings_cam_classic_btn, not dyn_cam, COL_GOLD)
	if _settings_cam_desc_lbl:
		_settings_cam_desc_lbl.text = (
			"40° 망원 압축 시야 + 대시 속도감 팔로우 · 타격/공중 콤보 박진감 극대화"
			if dyn_cam else
			"52° 클래식 쿼터뷰 고정 시야 · 전통 아케이드 거리감 유지"
		)
	_settings_syncing = false

func _settings_vol_text(vol_pct: int, muted: bool) -> String:
	return "꺼짐" if muted else ("%d%%" % vol_pct)

func _toggle_settings_bgm_muted() -> void:
	if _main and _main.bgm:
		_main.bgm.set_muted(not _main.bgm.is_muted(), true)
	_refresh_settings_modal()

func _on_bgm_selection_changed(_selected_bgm_id: String, _active_bgm_id: String) -> void:
	if _settings_overlay != null and _settings_overlay.visible:
		_refresh_settings_modal()

func _on_bgm_track_changed(_track: int, _is_external: bool) -> void:
	if _settings_overlay != null and _settings_overlay.visible:
		_refresh_settings_modal()

# ==============================================================================
# SCREEN 8: PVP VICTORY / TAUNT EMOTE RANDOM BOX SHOP & LOCKER (_emote_shop_overlay)
# ==============================================================================

func _build_emote_shop_screen(parent: Control) -> void:
	_emote_shop_overlay = ColorRect.new()
	_emote_shop_overlay.name = "EmoteShopOverlay"
	_emote_shop_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIShonenTheme.apply_shonen_backdrop(_emote_shop_overlay, COL_GOLD)
	_emote_shop_overlay.visible = false
	parent.add_child(_emote_shop_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_emote_shop_margin = margin
	_emote_shop_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	margin.add_child(root_v)

	# --- TOP BAR: Back + Title + Emote Coins & Duplicate Tokens + Close ---
	var top_bar := _make_header_bar_panel(COL_GOLD)
	root_v.add_child(top_bar)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	top_bar.add_child(hdr_h)

	var back_btn := _make_pill_btn("◀ 돌아가기", Color(0.26, 0.21, 0.24), true)
	back_btn.pressed.connect(toggle_emote_shop)
	hdr_h.add_child(back_btn)

	var title := Label.new()
	title.text = "★ 비틱 이모션 랜덤박스 상점 & 보관함 — 스탯 0% · 순수 비틱 세리머니"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(title, 16, COL_GOLD_SOFT, 2)
	hdr_h.add_child(title)

	var coin_chip := _make_sub_panel(COL_GOLD)
	hdr_h.add_child(coin_chip)
	_emote_coins_lbl = Label.new()
	_emote_coins_lbl.text = "◆ 비틱 코인 1,500"
	UIShonenTheme.style_bold_label(_emote_coins_lbl, 12, COL_GOLD, 1)
	coin_chip.add_child(_emote_coins_lbl)

	var tok_chip := _make_sub_panel(COL_CYAN)
	hdr_h.add_child(tok_chip)
	_emote_tokens_lbl = Label.new()
	_emote_tokens_lbl.text = "★ 중복 토큰 0"
	UIShonenTheme.style_bold_label(_emote_tokens_lbl, 12, COL_CYAN, 1)
	tok_chip.add_child(_emote_tokens_lbl)

	var close_btn := _make_pill_btn("닫기 (Esc)", Color(0.32, 0.24, 0.28), true)
	close_btn.pressed.connect(toggle_emote_shop)
	hdr_h.add_child(close_btn)

	# --- MAIN 2-COLUMN BODY ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	root_v.add_child(cols)

	# LEFT COLUMN: Pity & Odds + 3D Podium Live Preview + 1x / 5x Random Box Pull Buttons
	var left_panel := _make_screen_panel(COL_GOLD)
	left_panel.custom_minimum_size = Vector2(380, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.40
	_emote_shop_left_panel = left_panel
	cols.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)

	var pity_box := _make_sub_panel(COL_PURPLE)
	lv.add_child(pity_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	pity_box.add_child(pv)

	_emote_pity_lbl = Label.new()
	_emote_pity_lbl.text = "확정 천장: 에픽+ 0/15회 · 전설 0/30회"
	_emote_pity_lbl.clip_text = true
	_emote_pity_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_emote_pity_lbl, 11, COL_TEXT, 1)
	pv.add_child(_emote_pity_lbl)

	var ep_row := _make_slim_bar_row("에픽+", COL_PURPLE, 7, false, 38, true)
	_emote_pity_epic_bar = ep_row["bar"]
	_emote_pity_epic_bar.max_value = 15
	pv.add_child(ep_row["container"])

	var lg_row := _make_slim_bar_row("전설", COL_GOLD, 7, false, 38, true)
	_emote_pity_leg_bar = lg_row["bar"]
	_emote_pity_leg_bar.max_value = 30
	pv.add_child(lg_row["container"])

	_emote_prob_lbl = Label.new()
	_emote_prob_lbl.text = "확률 공개: 일반 50% · 레어 30% · 에픽 15% · 전설 5%"
	_emote_prob_lbl.clip_text = true
	_emote_prob_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_regular_label(_emote_prob_lbl, 10, COL_SUBTEXT)
	pv.add_child(_emote_prob_lbl)

	# 3D Podium Stage + Dopamine Beam Flash (unobstructed full-body preview — reveal banner lives in right column!)
	_emote_shop_preview = _create_3d_preview_stage(true, Vector2(260, 210))
	lv.add_child(_emote_shop_preview["frame"])
	var stage_ov: Control = _emote_shop_preview["overlay_box"]

	_emote_flash_rect = ColorRect.new()
	_emote_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emote_flash_rect.color = Color(1.0, 0.85, 0.25, 0.0)
	_emote_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emote_flash_rect.visible = false
	stage_ov.add_child(_emote_flash_rect)

	# 3-Body Preview Switcher + Active Emote Quote
	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 5)
	lv.add_child(body_row)
	_emote_body_btns.clear()
	for b_pair in [
		[BODY_MORPH.BODY_AGILE, "날렵이"],
		[BODY_MORPH.BODY_BALANCED, "평범이"],
		[BODY_MORPH.BODY_HEAVY, "뚱이"],
	]:
		var bid: String = b_pair[0]
		var bb := _make_card_btn("체형: %s" % str(b_pair[1]), true)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.custom_minimum_size = Vector2(0, 26)
		bb.add_theme_font_size_override("font_size", 11)
		var cap_bid := bid
		bb.pressed.connect(func() -> void:
			_emote_preview_body_id = cap_bid
			_sync_emote_shop_preview_rig(true)
			preview_emote_in_shop(_emote_preview_emote_id, false)
			_refresh_emote_shop_overlay()
		)
		body_row.add_child(bb)
		_emote_body_btns[bid] = bb

	var info_strip := _make_sub_panel(COL_SLATE_RIM)
	lv.add_child(info_strip)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 2)
	info_strip.add_child(iv)

	_emote_preview_name_lbl = Label.new()
	_emote_preview_name_lbl.text = "[일반] 먼지 툭툭 털기"
	_emote_preview_name_lbl.clip_text = true
	_emote_preview_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_emote_preview_name_lbl, 13, COL_GOLD, 1)
	iv.add_child(_emote_preview_name_lbl)

	_emote_preview_quote_lbl = Label.new()
	_emote_preview_quote_lbl.text = "\"방금 워밍업이었음~\""
	_emote_preview_quote_lbl.clip_text = true
	_emote_preview_quote_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_regular_label(_emote_preview_quote_lbl, 11, COL_TEXT)
	iv.add_child(_emote_preview_quote_lbl)

	# 1x & 5x Gacha Pull Buttons
	var pull_row := HBoxContainer.new()
	pull_row.add_theme_constant_override("separation", 6)
	lv.add_child(pull_row)

	_emote_pull_1_btn = _make_pill_btn("1회 뽑기 (150 코인)", COL_CYAN, true)
	_emote_pull_1_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_emote_pull_1_btn.custom_minimum_size = Vector2(0, 42)
	UIShonenTheme.style_button_font(_emote_pull_1_btn, 12, true, 1)
	_emote_pull_1_btn.pressed.connect(func() -> void: perform_emote_gacha_pull(1))
	pull_row.add_child(_emote_pull_1_btn)

	_emote_pull_5_btn = _make_pill_btn("★ 5회 연속 (700 · 레어+)", COL_ORANGE, true)
	_emote_pull_5_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_emote_pull_5_btn.custom_minimum_size = Vector2(0, 42)
	UIShonenTheme.style_button_font(_emote_pull_5_btn, 12, true, 1)
	_emote_pull_5_btn.pressed.connect(func() -> void: perform_emote_gacha_pull(5))
	pull_row.add_child(_emote_pull_5_btn)

	# RIGHT COLUMN: Equipped Slots Summary + Recent Pull Strip + 13-Emote Locker
	var right_panel := _make_clean_slate_panel(COL_SLATE_RIM, COL_SLATE_PANEL, 14, 10, 12)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.60
	right_panel.clip_contents = true
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right_panel.add_child(rv)

	var eq_box := _make_sub_panel(COL_GOLD)
	rv.add_child(eq_box)
	_emote_equipped_summary_lbl = Label.new()
	_emote_equipped_summary_lbl.text = "[승리] 먼지 툭툭 털기  |  [도발 G] 먼지 툭툭 털기  |  [도발 T] 하품 기지개"
	_emote_equipped_summary_lbl.clip_text = true
	_emote_equipped_summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_emote_equipped_summary_lbl, 12, COL_TEXT, 1)
	eq_box.add_child(_emote_equipped_summary_lbl)

	# Pull Reveal Banner sits cleanly in the right column above pull result chips (NEVER overlaps 3D character head!)
	_emote_reveal_banner = PanelContainer.new()
	_emote_reveal_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_emote_reveal_banner.visible = false
	_emote_reveal_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emote_reveal_banner_style = StyleBoxFlat.new()
	_emote_reveal_banner_style.bg_color = Color(0.06, 0.08, 0.15, 0.96)
	_emote_reveal_banner_style.border_color = COL_GOLD
	_emote_reveal_banner_style.set_border_width_all(2)
	_emote_reveal_banner_style.set_corner_radius_all(6)
	_emote_reveal_banner_style.content_margin_left = 10
	_emote_reveal_banner_style.content_margin_right = 10
	_emote_reveal_banner_style.content_margin_top = 4
	_emote_reveal_banner_style.content_margin_bottom = 4
	_emote_reveal_banner.add_theme_stylebox_override("panel", _emote_reveal_banner_style)
	rv.add_child(_emote_reveal_banner)

	var rb_v := VBoxContainer.new()
	rb_v.add_theme_constant_override("separation", 1)
	rb_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emote_reveal_banner.add_child(rb_v)

	_emote_reveal_lbl = Label.new()
	_emote_reveal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emote_reveal_lbl.clip_text = true
	_emote_reveal_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(_emote_reveal_lbl, 13, COL_GOLD, 2)
	rb_v.add_child(_emote_reveal_lbl)

	_emote_reveal_sub_lbl = Label.new()
	_emote_reveal_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emote_reveal_sub_lbl.clip_text = true
	_emote_reveal_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_bold_label(_emote_reveal_sub_lbl, 10, COL_TEXT, 1)
	rb_v.add_child(_emote_reveal_sub_lbl)

	_emote_pull_results_hbox = HBoxContainer.new()
	_emote_pull_results_hbox.add_theme_constant_override("separation", 4)
	_emote_pull_results_hbox.visible = false
	rv.add_child(_emote_pull_results_hbox)

	rv.add_child(_make_section_label("보관함 · 전체 13종 비틱 이모션 (보유 시 1클릭 장착 / 미보유 시 토큰 확정 교환)"))

	var locker_scroll := ScrollContainer.new()
	locker_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locker_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	locker_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(locker_scroll)

	_emote_locker_vbox = VBoxContainer.new()
	_emote_locker_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_emote_locker_vbox.add_theme_constant_override("separation", 5)
	locker_scroll.add_child(_emote_locker_vbox)

func _sync_emote_shop_preview_rig(force_rebuild: bool = false) -> void:
	if _emote_shop_preview.is_empty() or not bool(_emote_shop_preview.get("ready", false)):
		return
	var cur_sig := "%s" % _emote_preview_body_id
	if not force_rebuild and str(_emote_shop_preview.get("emote_body_sig", "")) == cur_sig:
		return
	_emote_shop_preview["emote_body_sig"] = cur_sig
	var rig: SDCharacterRig = _emote_shop_preview["rig"]
	var bw_now: String = _player.body_weapon_id if (is_instance_valid(_player) and "body_weapon_id" in _player) else BODY_MORPH.WEAPON_BARE
	rig.apply_body_morph_visuals(_emote_preview_body_id, null, bw_now)
	rig.set_awakening_form("", COL_GOLD)
	rig._disable_shadows_recursive(rig)
	_apply_emote_shop_camera_framing()

func preview_emote_in_shop(emote_id: String, play_sfx: bool = true) -> void:
	var info := EMOTE_CATALOG.get_emote(emote_id)
	if info.is_empty():
		return
	_emote_preview_emote_id = emote_id
	_emote_preview_elapsed = 0.0
	var tier := str(info.get("tier", "common"))
	var tmeta := EMOTE_CATALOG.get_tier_meta(tier)
	var tcol: Color = tmeta.get("color", COL_GOLD) as Color
	if _emote_preview_name_lbl:
		_emote_preview_name_lbl.text = "[%s] %s" % [str(tmeta.get("label", "일반")), str(info.get("name", emote_id))]
		_emote_preview_name_lbl.add_theme_color_override("font_color", tcol.lightened(0.15))
	if _emote_preview_quote_lbl:
		_emote_preview_quote_lbl.text = "\"%s\"  — %s" % [str(info.get("tagline", "")), str(info.get("desc", ""))]
	if not _emote_shop_preview.is_empty() and bool(_emote_shop_preview.get("ready", false)):
		_sync_emote_shop_preview_rig(false)
		var rig: SDCharacterRig = _emote_shop_preview["rig"]
		var rmat: StandardMaterial3D = _emote_shop_preview.get("ring_mat", null)
		if rmat:
			rmat.albedo_color = tcol
			rmat.emission = tcol
		var piv: Node3D = _emote_shop_preview.get("pivot", null)
		if piv:
			piv.rotation.y = 0.08
		EMOTE_ANIMATOR.clear_emote_vfx(rig)
		_emote_preview_vfx = EMOTE_ANIMATOR.spawn_emote_vfx(rig, emote_id)
		rig.apply_active_emote(emote_id, 0.0, 0.016)
		_apply_emote_shop_camera_framing()
	if play_sfx and is_instance_valid(_player):
		var sfx_id := str(info.get("sfx", ""))
		if sfx_id != "":
			SfxHelper.play(_player, sfx_id, -2.0)

func perform_emote_gacha_pull(count: int, forced_tier: String = "") -> Dictionary:
	if _main == null or _main.progression == null:
		return {"ok": false}
	var prog := _main.progression
	var res := prog.pull_emote_gacha(count, true, forced_tier) if forced_tier != "" else (prog.pull_emote_5x(true) if count >= 5 else prog.pull_emote_1x(true))
	if not bool(res.get("ok", false)):
		show_lobby_toast("비틱 코인이 부족합니다! (PVP/PVE 대전 보상으로 즉시 획득 가능)", 2.8)
		return res

	if is_instance_valid(_player):
		SfxHelper.play(_player, "gacha_shake", -3.0)

	var results: Array = res.get("results", [])
	_emote_last_pull_results = results.duplicate(true)
	var best_rank := -1
	var best_item: Dictionary = {}
	for r_v in results:
		var r: Dictionary = r_v
		var rk := EMOTE_CATALOG.get_tier_rank(str(r.get("tier", "common")))
		var bonus_new := 10 if bool(r.get("is_new", false)) else 0
		if rk * 100 + bonus_new > best_rank:
			best_rank = rk * 100 + bonus_new
			best_item = r

	var best_tier := str(best_item.get("tier", "common"))
	var tmeta := EMOTE_CATALOG.get_tier_meta(best_tier)
	var beam_col: Color = tmeta.get("color", COL_GOLD) as Color
	_emote_box_shake_timer = 0.36
	_emote_flash_timer = 0.65 if best_tier == "legendary" else 0.42
	_emote_flash_color = beam_col
	if _emote_flash_rect:
		_emote_flash_rect.visible = true
		_emote_flash_rect.color = Color(beam_col.r, beam_col.g, beam_col.b, 0.55)

	if is_instance_valid(_player):
		SfxHelper.play(_player, "gacha_open_%s" % best_tier, -1.0)

	var best_id := str(best_item.get("id", "emote_dust_shoulder"))
	preview_emote_in_shop(best_id, true)

	if _emote_reveal_banner:
		_emote_reveal_banner.visible = true
		if _emote_reveal_banner_style:
			_emote_reveal_banner_style.border_color = beam_col
			_emote_reveal_banner_style.bg_color = Color(0.14, 0.08, 0.02, 0.96) if best_tier == "legendary" else Color(0.06, 0.08, 0.15, 0.94)
		if _emote_reveal_lbl:
			var prefix := "★ LEGENDARY 비틱 당첨!! ★ " if best_tier == "legendary" else ("◆ %s 획득! " % str(tmeta.get("label", "")))
			_emote_reveal_lbl.text = "%s%s" % [prefix, str(best_item.get("name", ""))]
			_emote_reveal_lbl.add_theme_color_override("font_color", beam_col.lightened(0.18))
		if _emote_reveal_sub_lbl:
			var ref_tok := int(res.get("total_refund_tokens", 0))
			var ref_coin := int(res.get("total_refund_coins", 0))
			_emote_reveal_sub_lbl.text = (
				"중복 환급: +%d 토큰 · +%d 코인 적립!" % [ref_tok, ref_coin]
				if ref_tok > 0 else
				"신규 이모션 해금 완료! 보관함에서 승리/도발 슬롯에 바로 장착하세요!"
			)

	_refresh_emote_shop_overlay()
	return res

func _tick_emote_shop_preview(delta: float) -> void:
	if _emote_shop_preview.is_empty() or not bool(_emote_shop_preview.get("ready", false)):
		return
	var cam: Camera3D = _emote_shop_preview.get("camera", null)
	if cam != null and (cam.position.z < 5.80 or absf(cam.fov - 36.0) > 0.2):
		_apply_emote_shop_camera_framing()
	var rig: SDCharacterRig = _emote_shop_preview["rig"]
	var piv: Node3D = _emote_shop_preview["pivot"]
	if _emote_box_shake_timer > 0.0:
		_emote_box_shake_timer = maxf(0.0, _emote_box_shake_timer - delta)
		piv.position.x = sin(_emote_box_shake_timer * 58.0) * 0.05 * (_emote_box_shake_timer / 0.36)
	else:
		piv.position.x = 0.0
	if _emote_flash_timer > 0.0 and _emote_flash_rect != null:
		_emote_flash_timer = maxf(0.0, _emote_flash_timer - delta)
		var a := clampf(_emote_flash_timer * 0.85, 0.0, 0.58)
		_emote_flash_rect.color = Color(_emote_flash_color.r, _emote_flash_color.g, _emote_flash_color.b, a)
		if _emote_flash_timer <= 0.0:
			_emote_flash_rect.visible = false

	var info := EMOTE_CATALOG.get_emote(_emote_preview_emote_id)
	var dur := maxf(0.8, float(info.get("duration", 2.4)))
	_emote_preview_elapsed += delta
	if _emote_preview_elapsed >= dur:
		_emote_preview_elapsed = fmod(_emote_preview_elapsed, dur)
	rig.apply_active_emote(_emote_preview_emote_id, _emote_preview_elapsed, delta)
	if is_instance_valid(_emote_preview_vfx):
		EMOTE_ANIMATOR.update_emote_vfx(_emote_preview_vfx, _emote_preview_elapsed, delta)

func _refresh_emote_shop_overlay() -> void:
	if _emote_shop_overlay == null or _main == null or _main.progression == null:
		return
	var prog := _main.progression
	if _emote_coins_lbl:
		_emote_coins_lbl.text = "◆ 비틱 코인 %d" % prog.emote_coins
	if _emote_tokens_lbl:
		_emote_tokens_lbl.text = "★ 중복 토큰 %d" % prog.emote_tokens
	if _emote_pity_lbl:
		_emote_pity_lbl.text = "확정 천장: 에픽+ %d/15회 · 전설 %d/30회" % [prog.emote_pity_epic, prog.emote_pity_legendary]
	if _emote_pity_epic_bar:
		_emote_pity_epic_bar.value = prog.emote_pity_epic
	if _emote_pity_leg_bar:
		_emote_pity_leg_bar.value = prog.emote_pity_legendary
	if _emote_pull_1_btn:
		_emote_pull_1_btn.disabled = prog.emote_coins < ProgressionManager.EMOTE_PULL_1_COST
	if _emote_pull_5_btn:
		_emote_pull_5_btn.disabled = prog.emote_coins < ProgressionManager.EMOTE_PULL_5_COST

	for bid in _emote_body_btns.keys():
		var bb: Button = _emote_body_btns[bid]
		var bcol: Color = BODY_MORPH.get_body_meta(bid).get("color", COL_CYAN) as Color
		_set_card_btn_active(bb, bid == _emote_preview_body_id, bcol)

	var active_info := EMOTE_CATALOG.get_emote(_emote_preview_emote_id)
	if not active_info.is_empty():
		var a_tier := str(active_info.get("tier", "common"))
		var a_tmeta := EMOTE_CATALOG.get_tier_meta(a_tier)
		var a_tcol: Color = a_tmeta.get("color", COL_GOLD) as Color
		if _emote_preview_name_lbl:
			_emote_preview_name_lbl.text = "[%s] %s" % [str(a_tmeta.get("label", "일반")), str(active_info.get("name", _emote_preview_emote_id))]
			_emote_preview_name_lbl.add_theme_color_override("font_color", a_tcol.lightened(0.15))
		if _emote_preview_quote_lbl:
			_emote_preview_quote_lbl.text = "\"%s\"  — %s" % [str(active_info.get("tagline", "")), str(active_info.get("desc", ""))]

	var vic_e := EMOTE_CATALOG.get_emote(prog.get_equipped_victory_emote())
	var t0_e := EMOTE_CATALOG.get_emote(prog.get_equipped_taunt_emote(0))
	var t1_e := EMOTE_CATALOG.get_emote(prog.get_equipped_taunt_emote(1))
	if _emote_equipped_summary_lbl:
		_emote_equipped_summary_lbl.text = "[승리] %s   |   [도발 G] %s   |   [도발 T] %s" % [
			str(vic_e.get("name", "-")),
			str(t0_e.get("name", "-")),
			str(t1_e.get("name", "-")),
		]

	if _emote_pull_results_hbox:
		for c in _emote_pull_results_hbox.get_children():
			_emote_pull_results_hbox.remove_child(c)
			c.queue_free()
		_emote_pull_results_hbox.visible = not _emote_last_pull_results.is_empty()
		for r_v in _emote_last_pull_results:
			var r: Dictionary = r_v
			var rid := str(r.get("id", ""))
			var rtier := str(r.get("tier", "common"))
			var rcol: Color = EMOTE_CATALOG.get_tier_meta(rtier).get("color", COL_GOLD) as Color
			var tag := "NEW!" if bool(r.get("is_new", false)) else ("+%dT" % int(r.get("refund_tokens", 0)))
			var chip_btn := _make_card_btn("[%s] %s" % [tag, str(r.get("name", rid))], false)
			chip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chip_btn.custom_minimum_size = Vector2(0, 28)
			chip_btn.clip_text = true
			chip_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			chip_btn.add_theme_font_size_override("font_size", 10)
			_set_card_btn_active(chip_btn, rid == _emote_preview_emote_id, rcol, true)
			var cap_rid := rid
			chip_btn.pressed.connect(func() -> void:
				preview_emote_in_shop(cap_rid, true)
				_refresh_emote_shop_overlay()
			)
			_emote_pull_results_hbox.add_child(chip_btn)

	if _emote_locker_vbox:
		for c in _emote_locker_vbox.get_children():
			_emote_locker_vbox.remove_child(c)
			c.queue_free()
		var all_emotes := EMOTE_CATALOG.get_all_emotes()
		# Display Legendary -> Epic -> Rare -> Common so high-dopamine emotes shine immediately!
		all_emotes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ra := EMOTE_CATALOG.get_tier_rank(str(a.get("tier", "common")))
			var rb := EMOTE_CATALOG.get_tier_rank(str(b.get("tier", "common")))
			if ra != rb:
				return ra > rb
			return str(a.get("id", "")) < str(b.get("id", ""))
		)
		var cur_vic := prog.get_equipped_victory_emote()
		var cur_g := prog.get_equipped_taunt_emote(0)
		var cur_t := prog.get_equipped_taunt_emote(1)

		for e in all_emotes:
			var eid := str(e.get("id", ""))
			var tier := str(e.get("tier", "common"))
			var tmeta := EMOTE_CATALOG.get_tier_meta(tier)
			var tcol: Color = tmeta.get("color", COL_BORDER) as Color
			var owned := prog.is_emote_owned(eid)

			var row_panel := _make_clean_slate_panel(
				tcol if (owned and (eid == cur_vic or eid == cur_g or eid == cur_t)) else Color(tcol.r, tcol.g, tcol.b, 0.55 if owned else 0.25),
				Color(0.08, 0.11, 0.18, 0.96) if owned else Color(0.045, 0.06, 0.10, 0.88),
				10,
				6,
				8
			)
			_emote_locker_vbox.add_child(row_panel)

			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 6)
			row_panel.add_child(rh)

			var prev_btn := _make_card_btn(
				"[%s] %s  — \"%s\"" % [str(tmeta.get("label", "일반")), str(e.get("name", eid)), str(e.get("tagline", ""))],
				false
			)
			prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prev_btn.custom_minimum_size = Vector2(120, 30)
			prev_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			prev_btn.clip_text = true
			prev_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			prev_btn.add_theme_font_size_override("font_size", 11)
			_set_card_btn_active(prev_btn, eid == _emote_preview_emote_id, tcol, true)
			var cap_eid := eid
			prev_btn.pressed.connect(func() -> void:
				preview_emote_in_shop(cap_eid, true)
				_refresh_emote_shop_overlay()
			)
			rh.add_child(prev_btn)

			if owned:
				var is_v := (eid == cur_vic)
				var v_btn := _make_compact_pill_btn("★ 승리됨" if is_v else "승리 장착", COL_GOLD if is_v else Color(0.24, 0.28, 0.38))
				v_btn.pressed.connect(func() -> void:
					prog.equip_victory_emote(cap_eid, true)
					preview_emote_in_shop(cap_eid, false)
				)
				rh.add_child(v_btn)

				var is_g := (eid == cur_g)
				var g_btn := _make_compact_pill_btn("★ 도발 G" if is_g else "도발 G", COL_CYAN if is_g else Color(0.20, 0.26, 0.36))
				g_btn.pressed.connect(func() -> void:
					prog.equip_taunt_emote(0, cap_eid, true)
					preview_emote_in_shop(cap_eid, false)
				)
				rh.add_child(g_btn)

				var is_t := (eid == cur_t)
				var t_btn := _make_compact_pill_btn("★ 도발 T" if is_t else "도발 T", COL_PURPLE if is_t else Color(0.24, 0.22, 0.36))
				t_btn.pressed.connect(func() -> void:
					prog.equip_taunt_emote(1, cap_eid, true)
					preview_emote_in_shop(cap_eid, false)
				)
				rh.add_child(t_btn)
			else:
				var cost_tok := EMOTE_CATALOG.get_exchange_token_cost(tier)
				var can_ex := cost_tok > 0 and prog.emote_tokens >= cost_tok
				var ex_btn := _make_compact_pill_btn(
					"토큰 교환 (%d)" % cost_tok if cost_tok > 0 else "기본 지급",
					COL_ORANGE if can_ex else Color(0.20, 0.20, 0.26)
				)
				ex_btn.disabled = not can_ex
				ex_btn.pressed.connect(func() -> void:
					var ex_res := prog.exchange_emote_with_tokens(cap_eid, true)
					if bool(ex_res.get("ok", false)):
						preview_emote_in_shop(cap_eid, true)
						show_lobby_toast("'%s' 확정 교환 완료!" % str(e.get("name", cap_eid)), 2.5)
						_refresh_emote_shop_overlay()
				)
				rh.add_child(ex_btn)

func _on_emote_state_changed(_results: Array, _state: Dictionary) -> void:
	if _emote_shop_overlay != null and _emote_shop_overlay.visible:
		_refresh_emote_shop_overlay()

func _on_emote_unlocked_changed(_emote_id: String, _source: String) -> void:
	if _emote_shop_overlay != null and _emote_shop_overlay.visible:
		_refresh_emote_shop_overlay()

func _on_emote_equipped_changed(_victory_emote: String, _taunt_emotes: Array) -> void:
	if _emote_shop_overlay != null and _emote_shop_overlay.visible:
		_refresh_emote_shop_overlay()
