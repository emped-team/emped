class_name MyPageLoadoutStore
extends RefCounted

## EMPED Modular v2 My Page Loadout Catalog & Persistence Store.
## Persists player's modular 3D avatar (6 bodies, 10 bald heads + eye printing,
## 10 unisex wigs + color tint, no-cost weapon, and 3 MP-costed skill tomes)
## to user://emped_mypage_loadout.json.

const SAVE_PATH := "user://emped_mypage_loadout.json"
## Headless runs (QA suites) save here instead: the exe and headless tests share one user:// folder,
## so tests must never read or overwrite the player's real My Page save (like main.gd's headless profile).
const SAVE_PATH_HEADLESS := "user://emped_mypage_loadout_headless_tmp.json"
const SCHEMA_VERSION := 3
const LOOK_KEYS := ["head_id", "face_preset_idx", "outfit_id", "eye_style", "eye_spacing", "eye_offset_y", "eye_scale", "hair_id", "wig_id", "hair_tint", "skin_tint"]

const OUTFIT_CATALOG: Array[Dictionary] = [
	{
		"id": "base",
		"label": "기본 베이스",
		"badge": "기본 장착",
		"accent": Color(0.56, 0.62, 0.72),
		"desc": "검정색 트레이닝 베이스 (남: 블랙 트렁크 / 여: 블랙 브라탑·숏레깅스)",
	},
	{
		"id": "techwear",
		"label": "스트릿 테크웨어 전투복",
		"badge": "테스트 의상",
		"accent": Color(0.24, 0.82, 0.98),
		"desc": "스트리노바/ZZZ 스타일 스트릿 테크웨어 전투복 (남/녀 전용 모델 자동 전환)",
	},
]

const FACE_PRESET_CATALOG := {
	"female": [
		{"idx": 0, "id": "face_female_01", "label": "얼굴 01 · 밝은 미소", "tex_path": "res://assets/textures/strinova_faces/face_female_01.png", "accent": Color(0.96, 0.72, 0.30)},
		{"idx": 1, "id": "face_female_02", "label": "얼굴 02 · 청순 소프트", "tex_path": "res://assets/textures/strinova_faces/face_female_02.png", "accent": Color(0.42, 0.78, 0.98)},
		{"idx": 2, "id": "face_female_03", "label": "얼굴 03 · 쿨 시크", "tex_path": "res://assets/textures/strinova_faces/face_female_03.png", "accent": Color(0.76, 0.44, 0.98)},
		{"idx": 3, "id": "face_female_04", "label": "얼굴 04 · 카리스마", "tex_path": "res://assets/textures/strinova_faces/face_female_04.png", "accent": Color(0.96, 0.34, 0.48)},
		{"idx": 4, "id": "face_female_05", "label": "얼굴 05 · 생기발랄", "tex_path": "res://assets/textures/strinova_faces/face_female_05.png", "accent": Color(0.24, 0.88, 0.64)},
	],
	"male": [
		{"idx": 0, "id": "face_male_01", "label": "얼굴 01 · 냉철 결의", "tex_path": "res://assets/textures/strinova_faces/face_male_01.png", "accent": Color(0.24, 0.84, 0.68)},
		{"idx": 1, "id": "face_male_02", "label": "얼굴 02 · 샤프 파이터", "tex_path": "res://assets/textures/strinova_faces/face_male_02.png", "accent": Color(0.32, 0.76, 0.98)},
		{"idx": 2, "id": "face_male_03", "label": "얼굴 03 · 맹수 투지", "tex_path": "res://assets/textures/strinova_faces/face_male_03.png", "accent": Color(0.95, 0.34, 0.22)},
		{"idx": 3, "id": "face_male_04", "label": "얼굴 04 · 여유 미소", "tex_path": "res://assets/textures/strinova_faces/face_male_04.png", "accent": Color(0.98, 0.74, 0.22)},
		{"idx": 4, "id": "face_male_05", "label": "얼굴 05 · 소년 영웅", "tex_path": "res://assets/textures/strinova_faces/face_male_05.png", "accent": Color(0.46, 0.66, 0.98)},
	],
}

const UNIFIED_HAIR_CATALOG: Array[Dictionary] = [
	{"id": "hair_01_spiky_short", "wig_id": "wig_01_spiky_short", "label": "01 · 뾰족 숏", "tag": "입체 숏컷"},
	{"id": "hair_02_bob_cut", "wig_id": "wig_02_bob_cut", "label": "02 · 볼륨 보브", "tag": "풍성한 단발"},
	{"id": "hair_03_high_ponytail", "wig_id": "wig_03_high_ponytail", "label": "03 · 하이 포니테일", "tag": "액션 포니테일"},
	{"id": "hair_04_long_straight", "wig_id": "wig_04_long_straight", "label": "04 · 롱 스트레이트", "tag": "긴 생머리"},
	{"id": "hair_05_wolf_cut", "wig_id": "wig_06_wolf_cut", "label": "05 · 울프 레이어드", "tag": "입체 레이어드"},
	{"id": "hair_06_twin_tails", "wig_id": "wig_09_twin_tails", "label": "06 · 트윈 테일", "tag": "양갈래 볼륨"},
]

static var _face_tex_cache: Dictionary = {}

const BODY_CATALOG: Array[Dictionary] = [
	{
		"id": "body_male_agile",
		"label": "남성 · 날렵이",
		"short": "남 · 날렵이",
		"gender": "male",
		"gender_label": "남성",
		"archetype": "agile",
		"body_morph_id": "body_agile",
		"role": "에어리얼 콤보",
		"tagline": "지상전 최소화 · 공중 체공 연타 특화",
		"combo_skeleton": "C→X 띄우기 → [V] 공중연타 → 공중XC 2차 도약",
		"stats": {"hp": 92, "spd": 95, "atk": 74, "kb": 62},
		"accent": Color(0.24, 0.82, 0.98),
	},
	{
		"id": "body_male_balanced",
		"label": "남성 · 평범이",
		"short": "남 · 평범이",
		"gender": "male",
		"gender_label": "남성",
		"archetype": "balanced",
		"body_morph_id": "body_balanced",
		"role": "지상 바운딩",
		"tagline": "직관적 조작 · 지상 바운딩 & 대시 추격",
		"combo_skeleton": "C→C→X(1차 바운드) → 대시C→X → Z+X 2차 추격",
		"stats": {"hp": 100, "spd": 78, "atk": 82, "kb": 78},
		"accent": Color(0.95, 0.42, 0.16),
	},
	{
		"id": "body_male_heavy",
		"label": "남성 · 뚱이",
		"short": "남 · 뚱이",
		"gender": "male",
		"gender_label": "남성",
		"archetype": "heavy",
		"body_morph_id": "body_heavy",
		"role": "풀차지 장외",
		"tagline": "묵직한 한 방 · 강직도 & 장외 홈런 특화",
		"combo_skeleton": "X→X 땅찍(바운드→대지 분쇄) → 누운 상대 X·C3·Z+X OTG 추가타",
		"stats": {"hp": 116, "spd": 60, "atk": 96, "kb": 98},
		"accent": Color(0.98, 0.74, 0.14),
	},
	{
		"id": "body_female_agile",
		"label": "여성 · 날렵이",
		"short": "여 · 날렵이",
		"gender": "female",
		"gender_label": "여성",
		"archetype": "agile",
		"body_morph_id": "body_agile",
		"role": "에어리얼 콤보",
		"tagline": "초고속 공중 체공 · 고난도 에어리얼 특화",
		"combo_skeleton": "C→X 띄우기 → [V] 공중연타 → 공중XC 2차 도약",
		"stats": {"hp": 92, "spd": 95, "atk": 74, "kb": 62},
		"accent": Color(0.32, 0.88, 1.00),
	},
	{
		"id": "body_female_balanced",
		"label": "여성 · 평범이",
		"short": "여 · 평범이",
		"gender": "female",
		"gender_label": "여성",
		"archetype": "balanced",
		"body_morph_id": "body_balanced",
		"role": "지상 바운딩",
		"tagline": "밸런스 인파이팅 · 지상 바운딩 연계 특화",
		"combo_skeleton": "C→C→X(1차 바운드) → 대시C→X → Z+X 2차 추격",
		"stats": {"hp": 100, "spd": 78, "atk": 82, "kb": 78},
		"accent": Color(0.96, 0.46, 0.24),
	},
	{
		"id": "body_female_heavy",
		"label": "여성 · 뚱이",
		"short": "여 · 뚱이",
		"gender": "female",
		"gender_label": "여성",
		"archetype": "heavy",
		"body_morph_id": "body_heavy",
		"role": "풀차지 장외",
		"tagline": "파워 슬러거 · 슈퍼아머 & 장외 홈런 특화",
		"combo_skeleton": "X→X 땅찍(바운드→대지 분쇄) → 누운 상대 X·C3·Z+X OTG 추가타",
		"stats": {"hp": 116, "spd": 60, "atk": 96, "kb": 98},
		"accent": Color(0.98, 0.78, 0.22),
	},
]

const HEAD_CATALOG: Array[Dictionary] = [
	{"id": "head_male_01_standard", "label": "남성 01 · 표준형", "gender": "male", "tag": "균형 두상"},
	{"id": "head_male_02_sharp", "label": "남성 02 · 샤프형", "gender": "male", "tag": "날렵한 턱선"},
	{"id": "head_male_03_broad", "label": "남성 03 · 강인형", "gender": "male", "tag": "굵직한 골격"},
	{"id": "head_male_04_mature", "label": "남성 04 · 성숙형", "gender": "male", "tag": "중후한 인상"},
	{"id": "head_male_05_youth", "label": "남성 05 · 소년형", "gender": "male", "tag": "경쾌한 윤곽"},
	{"id": "head_female_01_standard", "label": "여성 01 · 계란형 (표준)", "gender": "female", "tag": "카툰 계란형"},
	{"id": "head_female_02_soft", "label": "여성 02 · 통통 볼살 (뚱이)", "gender": "female", "tag": "통통한 볼살"},
	{"id": "head_female_03_sharp", "label": "여성 03 · 날렵 V라인", "gender": "female", "tag": "얄쌍한 턱선"},
	{"id": "head_female_04_mature", "label": "여성 04 · 시크 도도형", "gender": "female", "tag": "세련된 윤곽"},
	{"id": "head_female_05_cute", "label": "여성 05 · 큐트 베이비페이스", "gender": "female", "tag": "발랄 베이비"},
]

const EYE_STYLE_CATALOG: Array[Dictionary] = [
	{
		"id": "eye_male_01_hero",
		"label": "남성 01 · 결의",
		"gender": "male",
		"desc": "앰버 브라운 · 강인한 직선 아이라인",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_male_01_hero.png",
		"accent": Color(0.86, 0.56, 0.22),
	},
	{
		"id": "eye_male_02_sharp",
		"label": "남성 02 · 냉철",
		"gender": "male",
		"desc": "아이스 블루 · 날카로운 눈매",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_male_02_sharp.png",
		"accent": Color(0.32, 0.78, 0.98),
	},
	{
		"id": "eye_male_03_fierce",
		"label": "남성 03 · 맹수",
		"gender": "male",
		"desc": "크림슨 골드 · 야성적 투지 눈빛",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_male_03_fierce.png",
		"accent": Color(0.94, 0.26, 0.22),
	},
	{
		"id": "eye_male_04_calm",
		"label": "남성 04 · 여유",
		"gender": "male",
		"desc": "쿨 에메랄드 · 침착한 시선",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_male_04_calm.png",
		"accent": Color(0.20, 0.80, 0.54),
	},
	{
		"id": "eye_male_05_bright",
		"label": "남성 05 · 소년",
		"gender": "male",
		"desc": "코발트 블루 · 생기있는 소년 눈매",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_male_05_bright.png",
		"accent": Color(0.24, 0.58, 0.98),
	},
	{
		"id": "eye_female_01_anime",
		"label": "여성 01 · 히로인",
		"gender": "female",
		"desc": "사파이어 블루 · 풍성한 속눈썹 & 윙",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_female_01_anime.png",
		"accent": Color(0.26, 0.64, 0.98),
	},
	{
		"id": "eye_female_02_soft",
		"label": "여성 02 · 청순",
		"gender": "female",
		"desc": "허니 앰버 · 부드러운 곡선 속눈썹",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_female_02_soft.png",
		"accent": Color(0.96, 0.72, 0.28),
	},
	{
		"id": "eye_female_03_cat",
		"label": "여성 03 · 캣아이",
		"gender": "female",
		"desc": "바이올렛 자수정 · 매혹적 윙 아이라인",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_female_03_cat.png",
		"accent": Color(0.72, 0.38, 0.96),
	},
	{
		"id": "eye_female_04_chic",
		"label": "여성 04 · 쿨뷰티",
		"gender": "female",
		"desc": "루비 로즈 · 시크한 붉은 홍채",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_female_04_chic.png",
		"accent": Color(0.94, 0.28, 0.44),
	},
	{
		"id": "eye_female_05_sparkle",
		"label": "여성 05 · 큐트",
		"gender": "female",
		"desc": "에메랄드 민트 · 반짝이는 큐트 눈매",
		"tex_path": "res://assets/textures/jungwon_eyes/eye_female_05_sparkle.png",
		"accent": Color(0.24, 0.88, 0.68),
	},
	{
		"id": "none",
		"label": "민얼굴 · 눈 미장착",
		"gender": "unisex",
		"desc": "눈 스티커 미적용 (대머리 원본 두상)",
		"tex_path": "",
		"accent": Color(0.66, 0.64, 0.68),
	},
]

const EYE_PRESETS := EYE_STYLE_CATALOG

const WIG_CATALOG: Array[Dictionary] = [
	{"id": "wig_01_spiky_short", "label": "01 · 뾰족 숏", "tag": "공용 · 역동적 숏컷"},
	{"id": "wig_02_bob_cut", "label": "02 · 보브 컷", "tag": "공용 · 깔끔한 단발"},
	{"id": "wig_03_high_ponytail", "label": "03 · 하이 포니테일", "tag": "공용 · 액션 포니테일"},
	{"id": "wig_04_long_straight", "label": "04 · 롱 스트레이트", "tag": "공용 · 긴 생머리"},
	{"id": "wig_05_wavy_medium", "label": "05 · 웨이브 미디엄", "tag": "공용 · 자연 웨이브"},
	{"id": "wig_06_wolf_cut", "label": "06 · 울프 컷", "tag": "공용 · 거친 레이어드"},
	{"id": "wig_07_undercut_slick", "label": "07 · 언더컷 슬릭", "tag": "공용 · 올백 언더컷"},
	{"id": "wig_08_curly_afro", "label": "08 · 컬리 아프로", "tag": "공용 · 풍성한 볼륨"},
	{"id": "wig_09_twin_tails", "label": "09 · 트윈 테일", "tag": "공용 · 양갈래 액션"},
	{"id": "wig_10_messy_bun", "label": "10 · 메시 번", "tag": "공용 · 묶음 올림머리"},
	{"id": "", "label": "민머리 (가발 해제)", "tag": "대머리 두상 그대로"},
]

const HAIR_TINT_CATALOG: Array[Dictionary] = [
	{"id": "natural", "label": "내추럴", "color": Color(1.00, 1.00, 1.00), "swatch": Color(0.42, 0.30, 0.22)},
	{"id": "obsidian", "label": "흑요", "color": Color(0.32, 0.30, 0.36), "swatch": Color(0.14, 0.13, 0.17)},
	{"id": "silver", "label": "은백", "color": Color(1.38, 1.40, 1.48), "swatch": Color(0.84, 0.86, 0.92)},
	{"id": "vermilion", "label": "화염", "color": Color(1.35, 0.56, 0.38), "swatch": Color(0.92, 0.30, 0.14)},
	{"id": "cobalt", "label": "창공", "color": Color(0.46, 0.84, 1.38), "swatch": Color(0.18, 0.54, 0.96)},
	{"id": "gold", "label": "황금", "color": Color(1.38, 1.12, 0.48), "swatch": Color(0.98, 0.76, 0.18)},
	{"id": "emerald", "label": "비취", "color": Color(0.44, 1.24, 0.78), "swatch": Color(0.18, 0.78, 0.46)},
	{"id": "violet", "label": "자수정", "color": Color(1.06, 0.58, 1.38), "swatch": Color(0.64, 0.32, 0.94)},
]

# Skin colours. "color" is the multiplier applied on top of the model's own skin texture (about 0.93 / 0.76 / 0.66
# on average), so it is the swatch divided by that average. Joke colours (green, blue...) are on purpose.
const SKIN_TINT_CATALOG: Array[Dictionary] = [
	{"id": "natural", "label": "원본", "color": Color(1.00, 1.00, 1.00), "swatch": Color(0.93, 0.76, 0.66)},
	{"id": "fair", "label": "밝은 살색", "color": Color(1.06, 1.12, 1.16), "swatch": Color(0.98, 0.86, 0.76)},
	{"id": "tan", "label": "구릿빛", "color": Color(0.90, 0.80, 0.68), "swatch": Color(0.84, 0.61, 0.45)},
	{"id": "brown", "label": "갈색", "color": Color(0.66, 0.56, 0.46), "swatch": Color(0.61, 0.43, 0.30)},
	{"id": "deep", "label": "짙은 갈색", "color": Color(0.42, 0.36, 0.32), "swatch": Color(0.39, 0.27, 0.21)},
	{"id": "green", "label": "초록", "color": Color(0.42, 0.92, 0.48), "swatch": Color(0.39, 0.70, 0.32)},
	{"id": "blue", "label": "파랑", "color": Color(0.38, 0.78, 1.30), "swatch": Color(0.35, 0.59, 0.86)},
	{"id": "purple", "label": "보라", "color": Color(0.72, 0.62, 1.22), "swatch": Color(0.67, 0.47, 0.81)},
	{"id": "gray", "label": "회색", "color": Color(0.80, 1.00, 1.18), "swatch": Color(0.74, 0.76, 0.78)},
	{"id": "red", "label": "빨강", "color": Color(1.20, 0.58, 0.52), "swatch": Color(0.82, 0.30, 0.26)},
]

const WEAPON_CATALOG: Array[Dictionary] = [
	{
		"id": "bare_fist",
		"label": "맨손 타격",
		"badge": "MP 0 · 기본 체술",
		"mp_cost": 0,
		"color": Color(0.98, 0.78, 0.28),
		"desc": "마나 소모 0. 체형 고유의 순수 격투 피지컬과 심리전(C/X) 중심.",
	},
	{
		"id": "boxing_gloves",
		"label": "복싱 글러브",
		"badge": "MP 0 · 근접 러시",
		"mp_cost": 0,
		"color": Color(0.96, 0.30, 0.24),
		"desc": "마나 소모 0. 날렵=어퍼 띄우기 · 평범=오버핸드 바운드 · 뚱이=양손 분쇄.",
	},
	{
		"id": "blade_sword",
		"label": "한 자루의 검",
		"badge": "MP 0 · 중거리 참격",
		"mp_cost": 0,
		"color": Color(0.32, 0.86, 1.00),
		"desc": "마나 소모 0. 날렵=발도 올려베기 · 평범=투구깨기 바운드 · 뚱이=대검 땅찍.",
	},
]

const SKILL_ZX_CATALOG: Array[Dictionary] = [
	{
		"id": "zx_base",
		"slot": "skill_zx",
		"input": "Z+X / D+XC",
		"label": "체형 기본 시동기",
		"mp_cost": 0,
		"role": "노장비 Base 체술",
		"desc": "기술서 미장착 시 발동하는 체형 고유 기본 시동 기술.",
		"accent": Color(0.66, 0.70, 0.78),
	},
	{
		"id": "zx_rising_drive",
		"slot": "skill_zx",
		"input": "Z+X / D+XC",
		"label": "상승 돌파격",
		"mp_cost": 25,
		"role": "타점 상승 · 콤보 시동",
		"desc": "상대를 높게 띄워 공중/지상 후속 콤보 연결 난이도를 낮춥니다.",
		"accent": Color(0.24, 0.80, 0.98),
	},
	{
		"id": "zx_chase_rush",
		"slot": "skill_zx",
		"input": "Z+X / D+XC",
		"label": "추격 섬광연타",
		"mp_cost": 30,
		"role": "자동 추격 · 콤보 연장",
		"desc": "밀려난 상대에게 고속 추격해 콤보를 매끄럽게 연장합니다.",
		"accent": Color(0.96, 0.44, 0.16),
	},
	{
		"id": "zx_bound_crush",
		"slot": "skill_zx",
		"input": "Z+X / D+XC",
		"label": "바운드 강타",
		"mp_cost": 28,
		"role": "확정 지상 바운딩",
		"desc": "상대를 지면에 강하게 내려찍어 안정적인 바운드 추격을 엽니다.",
		"accent": Color(0.98, 0.74, 0.16),
	},
]

const SKILL_ZC_CATALOG: Array[Dictionary] = [
	{
		"id": "zc_base",
		"slot": "skill_zc",
		"input": "Z+C / V+XC",
		"label": "체형 기본 견제기",
		"mp_cost": 0,
		"role": "노장비 Base 체술",
		"desc": "기술서 미장착 시 발동하는 체형 고유 기본 견제 기술.",
		"accent": Color(0.66, 0.70, 0.78),
	},
	{
		"id": "zc_shock_pulse",
		"slot": "skill_zc",
		"input": "Z+C / V+XC",
		"label": "충격 파동탄",
		"mp_cost": 20,
		"role": "대시 차단 · 중거리 견제",
		"desc": "직선 파동을 발사해 돌진하는 상대의 대시를 끊어냅니다.",
		"accent": Color(0.24, 0.80, 0.98),
	},
	{
		"id": "zc_gravity_field",
		"slot": "skill_zc",
		"input": "Z+C / V+XC",
		"label": "중력 둔화 장판",
		"mp_cost": 30,
		"role": "둔화 장판 · 공간 장악",
		"desc": "전방에 둔화 지대를 전개해 적의 기동과 진입을 억제합니다.",
		"accent": Color(0.66, 0.38, 0.96),
	},
	{
		"id": "zc_counter_step",
		"slot": "skill_zc",
		"input": "Z+C / V+XC",
		"label": "기습 반격 스텝",
		"mp_cost": 25,
		"role": "변수 창출 · 역습",
		"desc": "짧은 회피 스텝 후 빈틈을 파고드는 역습 일격을 날립니다.",
		"accent": Color(0.18, 0.80, 0.48),
	},
]

const SKILL_ZXC_CATALOG: Array[Dictionary] = [
	{
		"id": "zxc_base",
		"slot": "skill_zxc",
		"input": "Z+XC",
		"label": "체형 기본 필살기",
		"mp_cost": 0,
		"role": "노장비 Base 체술",
		"desc": "기술서 미장착 시 발동하는 체형 고유 기본 마무리 기술.",
		"accent": Color(0.66, 0.70, 0.78),
	},
	{
		"id": "zxc_quake_homerun",
		"slot": "skill_zxc",
		"input": "Z+XC",
		"label": "대지 분쇄 홈런",
		"mp_cost": 45,
		"role": "광역 넉백 · 장외 특화",
		"desc": "강력한 지상 충격파로 상대를 아레나 외곽까지 날려버립니다.",
		"accent": Color(0.98, 0.74, 0.14),
	},
	{
		"id": "zxc_tempest_burst",
		"slot": "skill_zxc",
		"input": "Z+XC",
		"label": "폭풍 연쇄 폭발",
		"mp_cost": 50,
		"role": "다단 피니시 · 광역 제압",
		"desc": "연속 폭발 충격으로 다수의 적을 동시에 몰아냅니다.",
		"accent": Color(0.92, 0.24, 0.20),
	},
	{
		"id": "zxc_aegis_breaker",
		"slot": "skill_zxc",
		"input": "Z+XC",
		"label": "파성 강철 일격",
		"mp_cost": 40,
		"role": "가드 붕괴 · 고화력 단타",
		"desc": "상대의 가드를 크게 깎아내며 묵직한 단타 피해를 입힙니다.",
		"accent": Color(0.95, 0.42, 0.16),
	},
]


static func get_default_eye_for_gender(gender: String) -> String:
	return "eye_female_01_anime" if gender.strip_edges().to_lower() == "female" else "eye_male_01_hero"


static func get_default_loadout() -> Dictionary:
	return {
		"version": SCHEMA_VERSION,
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"face_preset_idx": 0,
		"outfit_id": "base",
		"eye_style": "eye_male_01_hero",
		"eye_spacing": 0.0,
		"eye_offset_y": 0.0,
		"eye_scale": 1.0,
		"hair_id": "hair_01_spiky_short",
		"wig_id": "wig_01_spiky_short",
		"hair_tint": "natural",
		"skin_tint": "natural",
		"weapon_id": "bare_fist",
		"skill_zx": "zx_base",
		"skill_zc": "zc_base",
		"skill_zxc": "zxc_base",
	}


static func get_outfit_meta(outfit_id: String) -> Dictionary:
	return find_entry(OUTFIT_CATALOG, outfit_id)


static func get_face_presets_for_gender(gender: String) -> Array:
	var g := "female" if gender.strip_edges().to_lower() == "female" else "male"
	return FACE_PRESET_CATALOG.get(g, []) as Array


static func get_face_preset_meta(gender: String, idx: int) -> Dictionary:
	var arr := get_face_presets_for_gender(gender)
	if arr.is_empty():
		return {}
	return arr[clampi(idx, 0, arr.size() - 1)] as Dictionary


static func get_face_preset_texture(gender: String, idx: int) -> Texture2D:
	var meta := get_face_preset_meta(gender, idx)
	var key := String(meta.get("id", ""))
	var res_path := String(meta.get("tex_path", ""))
	if key.is_empty() or res_path.is_empty():
		return null
	if _face_tex_cache.has(key):
		return _face_tex_cache[key] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_face_tex_cache[key] = tex
	return tex


static func get_unified_hair_meta(hair_id: String) -> Dictionary:
	for h in UNIFIED_HAIR_CATALOG:
		if String(h.get("id", "")) == hair_id or String(h.get("wig_id", "")) == hair_id:
			return h
	return UNIFIED_HAIR_CATALOG[0]


static func wig_id_for_hair_id(hair_id: String) -> String:
	return String(get_unified_hair_meta(hair_id).get("wig_id", "wig_01_spiky_short"))


static func get_eye_transform(loadout: Dictionary) -> Dictionary:
	return {
		"spacing": snappedf(clampf(float(loadout.get("eye_spacing", 0.0)), -0.35, 0.35), 0.01),
		"offset_y": snappedf(clampf(float(loadout.get("eye_offset_y", 0.0)), -0.20, 0.20), 0.01),
		"scale": snappedf(clampf(float(loadout.get("eye_scale", 1.0)), 0.75, 1.30), 0.01),
	}


static func get_modular_v2_catalog() -> Dictionary:
	return ModularAvatarAssembler.get_modular_v2_catalog()


static func find_entry(catalog: Array[Dictionary], entry_id: String) -> Dictionary:
	for item in catalog:
		if String(item.get("id", "")) == entry_id:
			return item
	return catalog[0] if not catalog.is_empty() else {}


static func get_body_meta(body_id: String) -> Dictionary:
	return find_entry(BODY_CATALOG, body_id)


static func get_head_meta(head_id: String) -> Dictionary:
	return find_entry(HEAD_CATALOG, head_id)


static func get_eye_meta(eye_id: String) -> Dictionary:
	return find_entry(EYE_STYLE_CATALOG, eye_id)


static func get_wig_meta(wig_id: String) -> Dictionary:
	return find_entry(WIG_CATALOG, wig_id)


static func get_hair_tint_meta(tint_id: String) -> Dictionary:
	return find_entry(HAIR_TINT_CATALOG, tint_id)


static func get_skin_tint_meta(tint_id: String) -> Dictionary:
	return find_entry(SKIN_TINT_CATALOG, tint_id)


static func get_weapon_meta(weapon_id: String) -> Dictionary:
	return find_entry(WEAPON_CATALOG, weapon_id)


static func get_skill_meta(slot_key: String, skill_id: String) -> Dictionary:
	match slot_key:
		"skill_zx":
			return find_entry(SKILL_ZX_CATALOG, skill_id)
		"skill_zc":
			return find_entry(SKILL_ZC_CATALOG, skill_id)
		"skill_zxc":
			return find_entry(SKILL_ZXC_CATALOG, skill_id)
	return {}


static func get_body_base_skill_display(body_id: String, slot_key: String, weapon_id: String = "bare_fist") -> Dictionary:
	var fallback := get_skill_meta(slot_key, "zx_base" if slot_key == "skill_zx" else ("zc_base" if slot_key == "skill_zc" else "zxc_base"))
	var bmeta := get_body_meta(body_id)
	var morph_id := String(bmeta.get("body_morph_id", BodyMorphData.BODY_BALANCED))
	var cfg := BodyMorphData.get_body_weapon_config(morph_id, weapon_id)
	var specials: Dictionary = cfg.get("specials", {}) as Dictionary
	var sp_key := "a_b" if slot_key == "skill_zx" else ("a_s" if slot_key == "skill_zc" else "a_x")
	var mv: Dictionary = specials.get(sp_key, {}) as Dictionary
	if mv.is_empty():
		return fallback
	var body_short := String(bmeta.get("short", "체형"))
	return {
		"id": String(fallback.get("id", "")),
		"slot": slot_key,
		"label": String(mv.get("label", fallback.get("label", "체형 고유 스킬"))),
		"mp_cost": int(round(float(mv.get("mp_cost", 0.0)))),
		"role": "%s 고유 체술" % body_short,
		"desc": String(fallback.get("desc", "체형 고유 기본 스킬이 발동합니다.")),
		"accent": bmeta.get("accent", fallback.get("accent", Color(0.66, 0.70, 0.78))),
	}


static func _has_id(catalog: Array[Dictionary], entry_id: String) -> bool:
	for item in catalog:
		if String(item.get("id", "")) == entry_id:
			return true
	return false


static func sanitize_loadout(raw: Dictionary) -> Dictionary:
	var out := get_default_loadout()
	if raw.is_empty():
		return out

	var v2_cat := get_modular_v2_catalog()
	var valid_bodies: Array = v2_cat.get("bodies", [])
	var valid_heads: Array = v2_cat.get("heads", [])
	var valid_wigs: Array = v2_cat.get("wigs", [])

	var body_id := String(raw.get("body_id", out["body_id"])).strip_edges()
	if body_id in valid_bodies and _has_id(BODY_CATALOG, body_id):
		out["body_id"] = body_id

	var head_id := String(raw.get("head_id", out["head_id"])).strip_edges()
	if head_id in valid_heads and _has_id(HEAD_CATALOG, head_id):
		out["head_id"] = head_id

	out["face_preset_idx"] = clampi(int(raw.get("face_preset_idx", 0)), 0, 4)
	var outfit_id := String(raw.get("outfit_id", "base")).strip_edges().to_lower()
	if _has_id(OUTFIT_CATALOG, outfit_id):
		out["outfit_id"] = outfit_id
	else:
		out["outfit_id"] = "base"

	var eye_style := String(raw.get("eye_style", out["eye_style"])).strip_edges()
	if _has_id(EYE_STYLE_CATALOG, eye_style):
		out["eye_style"] = eye_style
	else:
		var b_gender := "female" if String(out["body_id"]).contains("_female_") else "male"
		out["eye_style"] = get_default_eye_for_gender(b_gender)

	out["eye_spacing"] = snappedf(clampf(float(raw.get("eye_spacing", 0.0)), -0.35, 0.35), 0.01)
	out["eye_offset_y"] = snappedf(clampf(float(raw.get("eye_offset_y", 0.0)), -0.20, 0.20), 0.01)
	out["eye_scale"] = snappedf(clampf(float(raw.get("eye_scale", 1.0)), 0.75, 1.30), 0.01)

	var hair_id := String(raw.get("hair_id", "")).strip_edges()
	var wig_id := String(raw.get("wig_id", out["wig_id"])).strip_edges()
	if not hair_id.is_empty() and _has_id(UNIFIED_HAIR_CATALOG, hair_id):
		out["hair_id"] = hair_id
		out["wig_id"] = wig_id_for_hair_id(hair_id)
	else:
		if wig_id == "" or (wig_id in valid_wigs and _has_id(WIG_CATALOG, wig_id)):
			out["wig_id"] = wig_id
		out["hair_id"] = String(get_unified_hair_meta(String(out["wig_id"])).get("id", "hair_01_spiky_short"))

	var hair_tint := String(raw.get("hair_tint", out["hair_tint"])).strip_edges()
	if _has_id(HAIR_TINT_CATALOG, hair_tint):
		out["hair_tint"] = hair_tint

	var skin_tint := String(raw.get("skin_tint", out["skin_tint"])).strip_edges()
	if _has_id(SKIN_TINT_CATALOG, skin_tint):
		out["skin_tint"] = skin_tint

	var weapon_id := String(raw.get("weapon_id", out["weapon_id"])).strip_edges()
	if _has_id(WEAPON_CATALOG, weapon_id):
		out["weapon_id"] = weapon_id

	# Migrate pre-v3 saves whose legacy non-base defaults overrode per-body signature skills/ultimates
	var raw_ver: int = int(raw.get("version", SCHEMA_VERSION)) if raw.has("version") else SCHEMA_VERSION
	var migrate_legacy_skills: bool = raw_ver < 3

	if not migrate_legacy_skills:
		var skill_zx := String(raw.get("skill_zx", out["skill_zx"])).strip_edges()
		if _has_id(SKILL_ZX_CATALOG, skill_zx):
			out["skill_zx"] = skill_zx

		var skill_zc := String(raw.get("skill_zc", out["skill_zc"])).strip_edges()
		if _has_id(SKILL_ZC_CATALOG, skill_zc):
			out["skill_zc"] = skill_zc

		var skill_zxc := String(raw.get("skill_zxc", out["skill_zxc"])).strip_edges()
		if _has_id(SKILL_ZXC_CATALOG, skill_zxc):
			out["skill_zxc"] = skill_zxc

	var looks_out := {}
	var raw_looks: Variant = raw.get("looks", {})
	if raw_looks is Dictionary:
		for b in raw_looks:
			if raw_looks[b] is Dictionary and _has_id(BODY_CATALOG, String(b)):
				var l := sanitize_loadout((raw_looks[b] as Dictionary).merged({"body_id": String(b)}, true))
				var keep := {}
				for k in LOOK_KEYS:
					keep[k] = l[k]
				looks_out[String(b)] = keep
	out["looks"] = looks_out

	out["version"] = SCHEMA_VERSION
	return out


# Face/hair/eyes of a body nobody has styled yet (same as that build's in-game default avatar)
static func default_look_for_body(body_id: String) -> Dictionary:
	var female := body_id.contains("_female_")
	var male_heavy := body_id == "body_male_heavy"
	var def_hair := "hair_02_bob_cut" if female else "hair_01_spiky_short"
	return {
		"head_id": "head_female_01_standard" if female else ("head_male_03_broad" if male_heavy else "head_male_01_standard"),
		"face_preset_idx": 0,
		"outfit_id": "base",
		"eye_style": get_default_eye_for_gender("female" if female else "male"),
		"eye_spacing": 0.0,
		"eye_offset_y": 0.0,
		"eye_scale": 1.0,
		"hair_id": def_hair,
		"wig_id": "wig_02_bob_cut" if female else ("wig_07_undercut_slick" if male_heavy else "wig_01_spiky_short"),
		"hair_tint": "natural",
		"skin_tint": "natural",
	}


# Each body keeps its own face/hair/eyes: park the current look under the old body, bring back the new body's own.
static func switch_body(loadout: Dictionary, new_body_id: String) -> Dictionary:
	var out := sanitize_loadout(loadout)
	var old_body := String(out["body_id"])
	if new_body_id == old_body or not _has_id(BODY_CATALOG, new_body_id):
		return out
	var looks: Dictionary = out["looks"]
	var cur := {}
	for k in LOOK_KEYS:
		cur[k] = out[k]
	looks[old_body] = cur
	var nxt: Dictionary = looks.get(new_body_id, default_look_for_body(new_body_id))
	for k in LOOK_KEYS:
		out[k] = nxt[k]
	out["body_id"] = new_body_id
	return sanitize_loadout(out)


# Lobby build buttons (날렵/평범/뚱): the current gender's body of that build, unless only the other one was styled
static func body_for_morph(loadout: Dictionary, morph_id: String) -> String:
	var cur := String(loadout.get("body_id", ""))
	if String(get_body_meta(cur).get("body_morph_id", "")) == morph_id:
		return cur
	var build := morph_id.trim_prefix("body_")
	var mine := "body_%s_%s" % ["female" if cur.contains("_female_") else "male", build]
	var other := "body_%s_%s" % ["male" if cur.contains("_female_") else "female", build]
	var looks: Dictionary = loadout.get("looks", {}) as Dictionary
	return other if (looks.has(other) and not looks.has(mine)) else mine


static func to_assembler_config(loadout: Dictionary) -> Dictionary:
	var clean := sanitize_loadout(loadout)
	var bmeta := get_body_meta(String(clean["body_id"]))
	var tmeta := get_hair_tint_meta(String(clean["hair_tint"]))
	var morph_id := String(bmeta.get("body_morph_id", "body_balanced"))
	var pal := BodyMorphData.get_body_palette(morph_id).duplicate(true)
	pal["hair_tint_color"] = tmeta.get("color", Color.WHITE)
	pal["skin_tint_color"] = get_skin_tint_meta(String(clean["skin_tint"])).get("color", Color.WHITE)
	return {
		"body_id": String(clean["body_id"]),
		"head_id": String(clean["head_id"]),
		"face_preset_idx": int(clean["face_preset_idx"]),
		"outfit_id": String(clean["outfit_id"]),
		"hair_id": String(clean["hair_id"]),
		"wig_id": String(clean["wig_id"]),
		"gender": String(bmeta.get("gender", "male")),
		"archetype": String(bmeta.get("archetype", "balanced")),
		"eye_style": String(clean["eye_style"]),
		"eye_spacing": float(clean["eye_spacing"]),
		"eye_offset_y": float(clean["eye_offset_y"]),
		"eye_scale": float(clean["eye_scale"]),
		"hair_tint": String(clean["hair_tint"]),
		"skin_tint": String(clean["skin_tint"]),
		"weapon_id": String(clean["weapon_id"]),
		"apply_toon": true,
		"remap_to_def": true,
		"mount_animations": true,
		"palette": pal,
	}


static func get_loadout_signature(loadout: Dictionary) -> String:
	var c := sanitize_loadout(loadout)
	return "%s|%s|%d|%s|%s|%.3f|%.3f|%.3f|%s|%s|%s|%s|%s|%s|%s|%s" % [
		c["body_id"], c["head_id"], int(c["face_preset_idx"]), c["outfit_id"], c["eye_style"],
		float(c["eye_spacing"]), float(c["eye_offset_y"]), float(c["eye_scale"]),
		c["hair_id"], c["wig_id"], c["hair_tint"], c["skin_tint"], c["weapon_id"],
		c["skill_zx"], c["skill_zc"], c["skill_zxc"],
	]


static func get_save_path() -> String:
	return SAVE_PATH_HEADLESS if DisplayServer.get_name() == "headless" else SAVE_PATH


static func save_mypage_loadout(loadout: Dictionary, path: String = "") -> bool:
	var clean := sanitize_loadout(loadout)
	var target_path := path if not path.is_empty() else get_save_path()
	var f := FileAccess.open(target_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(clean, "\t"))
	f.flush()
	f.close()
	return true


static func load_mypage_loadout(path: String = "") -> Dictionary:
	var target_path := path if not path.is_empty() else get_save_path()
	if not FileAccess.file_exists(target_path):
		return get_default_loadout()
	var f := FileAccess.open(target_path, FileAccess.READ)
	if f == null:
		return get_default_loadout()
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return sanitize_loadout(parsed as Dictionary)
	return get_default_loadout()
