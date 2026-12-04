# EMPED 3체형 콤보 연장 시스템 상세 설계서 (`COMBO_EXTENSION_DESIGN.md`)

> **작성 부서:** `#17 예시콤보·실전검수` + `#10 전투 밸런스` + `#1 전투 설계` (Gemini 4 Carbon High 통합 확정본)  
> **최종 갱신:** 2026-12-03 KST (대표단 추가 지시 `1323` **피격자 주도권 · 3종 스케일링 · 연장기 남발 금지 절제 원칙** 최상위 통합 완료)  
> **최상위 기준 지시 및 연계 문서:**  
> - **`2026-12-03_1323_defender_agency_combo_escape_balance.md` [최상위 제약]** (피격 MP 재생 · `VV` 탈출 2종 · 데미지/중력/넉백 보정 · **체형별 대표 연장기 단 1종 절제, 남발 금지**)  
> - `2026-12-03_1110_combo_extension_system.md` (철권식 콤보당 1회 연장 시스템 + 무한 방지 개편)  
> - `2026-12-03_1117_combo_extension_addendum_v_jumpcancel.md` (날렵이 주력 연장기 = `V` 공중 재점프 캔슬, 우정원 대표 예시 콤보)  
> - `2026-12-03_1258_reference_videos_tekken_bound_screw.md` (철권 6 바운드 `baz930CO65s` · 철권 7 스크류 `qYkIVkg2VwY` 3fps 시트 검증 반영)  
> - **[피격자 주도권 & 3종 콤보 보정 확정 명세서](DEFENDER_AGENCY_AND_SCALING_SPEC.md)** · [철권 레퍼런스 정밀 분석서](REFERENCE_NOTES_TEKKEN.md) · [로스트사가 레퍼런스 정밀 분석서](REFERENCE_NOTES_LOSTSAGA.md)  
> - `docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md` (공격·피격 인과관계, 실제 접지 후 반동, 공중 무릎꿇기 금지 계약)  
> - `docs/vfx/VFX_ANIME_GRADE.md` (애니 작화 A등급 이펙트 전용 사용 규칙)  
> **적용 대상 코드 (밤샘 구현 웨이브 인계용 — 본 설계 단계에서는 코드 미수정):**  
> - `scripts/fighter_base.gd`, `scripts/player.gd`, `scripts/mobile_touch_pad.gd`, `scripts/body_morph_data.gd`, `scripts/rig/combat_motion_choreographer.gd`

---

## 1. 설계 개요 및 최상위 절제 원칙 (체형별 대표 연장기 단 1종 · 남발 금지)

기존 EMPED 전투 엔진은 두 가지 반대 극단의 문제를 동시에 안고 있었다:
1. 한편으로는 `IPS_MAX_HITS = 5` 및 `_total_stun_elapsed > 2.25s` 하드컷 때문에 정석 공중 추격이나 바운드 후속타가 중도 강제 기상되는 한계가 있었고,
2. 다른 한편으로는 `body_morph_data.gd`의 거의 모든 강공격·특수기(평범이 12개, 뚱이 8개, 날렵이 4개 기술)에 `causes_bounce: true`가 덕지덕지 붙어 있어 체형 정체성이 흐려지고 피격자가 끝없이 바닥에 튕기는 피로감을 유발했다.

본 확정 설계는 대표단 최상위 지시(`1323`)에 따라 **"콤보당 연장기는 엄격히 1회 이하(`MAX_COMBO_EXTENSIONS = 1`)로 제한하며, 모든 기술에 바운드·스크류·재점프를 덕지덕지 붙이지 않고 체형별 대표 연장 수단 단 1가지만 선명하게 부여한다"**는 절제 원칙으로 재정립한다.

### 1-1. 체형별 대표 연장 수단 1종 절제 배정표 (최종 확정)

| 체형 (`body_morph_id`) | **대표 연장 수단 (단 1계열 집중!)** | 일괄 제거(정리)되는 중복 연장 플래그 | 연장 직후 거리 · 높이 · 후속 조작 | 목표 레퍼런스 |
| :--- | :--- | :--- | :--- | :--- |
| **날렵이**<br>(`body_agile`) | **적중 시 `V` 공중 재점프 캔슬 1회**<br>(`"air_jump_cancel"`) | `air_x`, `a_s`, `a_x`의 `causes_bounce`·`extra_air_bound` **전면 제거(`false`)** · 기본기 `c4` 스크류 미부여 | 공중 타격 비가드 적중 직후 `V` 재도약(`0.7~1.0m` 근접, `vy = 7.8~9.6 m/s`) → 공중 `C, C` 하방 슬램 마무리 | 로사 라그나(`NKwEZ2K8LoM` sheet_01~02) |
| **평범이**<br>(`body_balanced`) | **대표 바운드기 단 1종 = `c4`**<br>(`"ground_bound"` · 도끼찍기/오버핸드 해머/투구깨기) | `cx_branch`, `x2`, `x3`, `d_x`, `air_x`, `D꾹`, 특수기 5종(`a_s/d_x/a_b/a_x/j_x`) 총 **11개 `causes_bounce` 전면 제거(`false`)!** | **공격자 발앞 `1.00~1.50m` (`<= 1.60m`)** 수직 꽂기 → 무릎~허리 높이(`root y ≈ 1.16m`) 저공 체공 → **제자리/반 보 전진** `C1→C2→X` | 철권 6 바운드(`baz930CO65s` sheet_01~04) + 로사 쿄(`EfLdNNkjAPk` sheet_02) |
| **뚱이**<br>(`body_heavy`) | **대표 바운드 `x1` 1종 / 대표 벽꽝 `x2` 1종**<br>(`"ground_bound"` / `"wall_splat"`, 동일 1회 예산 공유) | `c3`, `air_x`, `D꾹`, 특수기 4종(`a_s/a_b/a_x/j_x`) 총 **7개 `causes_bounce` 전면 제거(`false`)!** | • **필드 `x1` 바운드:** 발앞 `1.10~1.50m` (`<= 1.60m`), `root y ≈ 1.36m` 체공 → 제자리 `C1→X2`<br>• **벽 앞 `x2` 벽꽝:** `0.18s` 접착 후 정면 `1.1~1.7m` 무너짐 → `C1→C3(DOWNED)→X1(OTG)` | 철권 6 머덕·스티브 vs 잭-6 벽 콤보(`baz930CO65s` sheet_01, 04~05) |
| **`screw` 전용 지정기**<br>*(절제 배정)* | **전용 지정 특수기 단 1종 = `morph_agile_air_fin`**<br>(`V+XC` 공중 특수기 `20 MP`, `"screw"`) | 일반 평타(`c1~c4`, `x1~x3`, `d_c`, `d_x`, `air_c`, `air_x`)에는 **`screw` 부착 엄격 금지!** *(향후 신규 용병도 캐릭터당 최대 1개 전용 지정 기술에만 허용)* | 전방 **`2.15~2.90m`** `360°` 수평 코크스크류 스핀(`"screw_spin"`) → **두 다리 하늘 거상 착지 슬라이드(`"screw_slide"`)** → **전방 대시(`→→`) 추격** `C1→C2→X` | 철권 7 진(`qYkIVkg2VwY` sheet_01~04) |

> **[공통 대원칙 — 콤보당 연장기 엄격히 1회 이하 (`MAX_COMBO_EXTENSIONS = 1`)]**  
> 한 번의 콤보 시퀀스에서 피해자(`victim`)에게 허용되는 연장기는 `"air_jump_cancel"`, `"ground_bound"`, `"wall_splat"`, `"screw"` **4종을 통틀어 단 1회(`_victim_combo_ext_used: bool`)**뿐이다.  
> 이미 연장기 1회가 사용된 상태(`_victim_combo_ext_used == true`)에서 두 번째 연장기 조건(예: 날렵이가 `V` 재점프 연장 사용 후 `V+XC` 스크류 특수기 적중, 평범이가 `c4` 바운드 후 다시 `c4` 적중, 뚱이가 `x1` 바운드 후 `x2`로 벽에 밀어 박음 등)이 발생하면 **연장 효과는 즉시 무효화되며 일반 피격 또는 일반 하드 다운(`State.DOWNED`)**으로 귀결된다.

---

## 2. 피격자 주도권 & 무한 콤보 차단 8중 안전망 (`#10 밸런스` 확정치 통합)

상세 수식과 방어자 탈출 규격은 **[DEFENDER_AGENCY_AND_SCALING_SPEC.md](DEFENDER_AGENCY_AND_SCALING_SPEC.md)** 에 확정되어 있으며, 전투 엔진 전체에서 작동하는 **8중 안전망 요약표**는 다음과 같다:

| # | 방어·균형 계층 | 확정 상수 / 상태변수 | 확정 동작 규칙 |
| :-: | :--- | :--- | :--- |
| **①** | **피격 MP 재생 & `VV` 능동 탈출 2종** | `HIT_TAKEN_MP_GAIN := 3.5`<br>`COMBO_ESCAPE_MP_COST := 28.0`<br>`COMBO_ESCAPE_COOLDOWN := 8.0` | 비가드 피격 스윙당 **`+3.5 MP`** 재생(1~1.5콤보 피격 시 `28 MP` 확보). 점프 2연타(`VV` · 모바일 터치 동일) 시 **① 공중(`hits>=3` 또는 연장 후): 후방 백 덤블링(`vx=5.8, vy=6.2`) + 무적 `0.46s`**, **② 지상 바운딩 중: 즉시 기상 + 무적 `0.42s`** 발동! |
| **②** | **연장기 1회 하드캡 & 기술 절제** | `MAX_COMBO_EXTENSIONS := 1`<br>`_victim_combo_ext_used: bool` | 피해자 기준 4종 연장기 합산 콤보당 딱 1회만 허용. 다인 협공(2:2/FFA)으로도 초기화 불가. 체형별 대표 연장기 단 1계열만 보유. |
| **③** | **12단 데미지 보정 & 1콤보 데미지 상한** | `COMBO_DAMAGE_PRORATION` (12단)<br>`COMBO_MAX_DAMAGE_NO_MP := 28.0` | `[1.00, 0.88, 0.76, 0.65, 0.55, 0.46, 0.38, 0.32, 0.27, 0.23, 0.20, 0.18]` 감쇠 + **1콤보 하드캡(무자원 `28.0` / MP스킬 `35.0` / 궁극기 `42.0`)** 도달 시 잔여분만 적용 후 즉시 피니시 강제 다운. |
| **④** | **중력 가속도 스케일링 (`Gravity`)** | `_get_juggle_gravity_mult()`<br>`_victim_post_ext_hits: int` | 연장 전 `1.00× → 2.30×`, 연장 후 픽업(`1.05×`) 뒤 **`1.28× → 1.62× → 2.05×~2.50×`** 급상승 + 상향 부양 `lift_mult`(`0.90× → 0.72× → 0.48× → 0.22×`) 감쇠. |
| **⑤** | **수평 넉백 스케일링 & 구석 역반동 (`Pushback`)** | `_get_combo_pushback_params()`<br>Corner Attacker Recoil | 연장 후 `p >= 1`부터 `1.18×(+0.22) → 1.45×(+1.15) → 1.85×+(+2.40+)` 수평 밀림 증가. **구석 벽 밀착 상태에서 `h>=5` 또는 `p>=2` 타격 시 반작용 속도가 공격자를 뒤로 밀어내어** 구석 무한 루프 원천 차단! |
| **⑥** | **콤보 시간 상한 & 순수 지상 루프 컷** | `COMBO_MAX_DURATION_SEC := 4.60`<br>`GROUND_CHAIN_MAX_HITS := 5` | 첫 피격 후 **`4.60s`** 초과 시 즉시 강제 다운(`_victim_ips_kd_forced = true`). 비부양 순수 지상 스탠딩 연쇄는 5히트/`2.1s` 강제 다운 유지. |
| **⑦** | **땅긁(OTG) 엄격 1회 & 무료 낙법 분리** | `_down_otg_used: bool`<br>`UKEMI_MP_BONUS := 5.0` | `State.DOWNED` 중 단 1회만 OTG 허용 후 기상 무적(`0.75s`). 무료 낙법(`V` 단타 `+5 MP`)은 오직 `State.DOWNED`에서만 발동(`STUNNED` 바운드 `VV` `-28 MP`와 완전 분리). |
| **⑧** | **공중 `C` 횟수 상한 엄수** | `_air_c_chain_step: int`<br>`AIR_C_ABSOLUTE_HARD_CAP := 5` | 헛침 시 전 체형 공중 `C` **최대 1회**. 평범이·뚱이 적중 시에도 공중 `C` **최대 1회**. 날렵이 적중 시에만 `2회 + X 브릿지 후 1회 + V 재점프 후 2회`(`<= 5회`) 유한 허용. |

### 2-1. 기존 `State.STUNNED` 워치독(`fighter_base.gd:2807`)과의 충돌 해소 (필수!)

- **현행 코드의 숨은 함정:** `fighter_base.gd:2807`에 `_total_stun_elapsed > 2.25` 하드컷이 있어, `3.2 ~ 3.8초`가 소요되는 정상 연장 콤보 도중 `2.25초` 시점에 피해자가 공중이나 슬라이드 도중 강제로 `State.IDLE` 기상(`watchdog_stun`)해 버린다.
- **확정 해법:**
  1. 단일 타격 후 후속타 없이 상태가 멈춘 프리즈만 잡는 `_state_stuck_timer > 2.35` (매 피격·바운드·벽꽝·스크류 착지 시 `0.0` 리셋)는 그대로 유지한다.
  2. `_total_stun_elapsed` 워치독 백스톱은 `COMBO_MAX_DURATION_SEC + 0.60` (**`5.20s`**)으로 상향하고, 실제 콤보 시간 상한(`_victim_combo_elapsed >= 4.60s`) 도달 시 `_victim_ips_kd_forced = true; _pending_knockdown = true; _pending_screw_slide = false; _screw_slide_timer = 0.0; velocity.y = minf(velocity.y, -6.0)`으로 처리해 **자연스러운 강제 추락 다운 → `0.75s` 기상 무적**으로 연결한다.

---

## 3. 체형별 대표 연장 메커니즘 및 정석 루트 상세 설계

### 3-1. 날렵이 (`body_agile`) — 대표 연장기 단 1종 = `V` 공중 재점프 캔슬 (`air_jump_cancel`)

#### A. 우정원 대표 10단 입력 시퀀스 (`→C, X, V, C, C, X, C, V, C, C`)

| 순서 | 실제 키 입력 | 내부 발동 기술 (`move_id` / 동작) | 연장기 소모 | 공격자·피격자 물리 및 판정 계약 |
| :-: | :---: | :--- | :---: | :--- |
| **1** | **`→ + C`** | `c1` (방향키 전진 약공) *또는* `d_c` (대시 약공) | 미소모 (`0/1`) | 전방 밀착 진입. 적중 시 지상 경직(`kb_horiz ≤ 0.25`, `kb_vert = 0.0`), `_combo_kind = "c"`, `_combo_step = 1`. |
| **2** | **`X`** | `cx_branch` (상디식 수직 올려차기 런처) | 미소모 (`0/1`) | `c1`/`d_c` 히트 체인 캔슬 발동. `opens_chase = true`, 초기 상승 `final_kbv ≈ 11.9 m/s`, `_victim_juggle_active = true`. |
| **3** | **`V`** *(1차)* | 지상 점프 캔슬 추격 (`try_jump` → 아쿠아 1차 추격) | **미소모 (`0/1`)** | **시동 추격 점프(연장기 아님).** 상대 정점 궤적 옆(`수평 0.80~0.95m`, 고도 차 `±0.25m`)으로 동반 상승. 1차 체공 카운터 초기화. |
| **4** | **`C`** | `air_c` (1차 체공 1타 `air_c1`) | 미소모 (`0/1`) | `_air_c_chain_step = 1`. 적중 시에만 공격자 체공 쿠션(`vy = max(vy, 2.8)`) + 피격자 히트 부양(`kb_vert = 4.8`, `kb_horiz = 0.28`) 및 다음 `air_c2` 해금. *(헛치면 공중 `C` 즉시 종료!)* |
| **5** | **`C`** | `air_c2` (1차 체공 2타 — 파생 ID) | 미소모 (`0/1`) | `_air_c_chain_step = 2` (연속 `C` 상한 도달). 적중 시 공격자 쿠션(`vy = max(vy, 2.6)`) + 피격자 부양(`kb_vert = 4.8`, `kb_horiz = 0.28`). 이 시점에서 `C`만 더 눌러도 불발. |
| **6** | **`X`** | `air_x_bridge` (1차 체공 공중 강타 브릿지) | 미소모 (`0/1`) | `_air_c_chain_step == 2`이고 공중 적과 교전 중일 때 급강하 대신 **공중 회전 강타** 발동! 적중 시 `kb_vert = 5.4`, `kb_horiz = 0.34`, `_air_x_bridge_landed = true` 설정으로 후속 픽업 `C` 1회 해금. *(단, 1타 뒤 곧장 `V→C→X` 입력 시에는 기존 `Trial 1·2` 호환 하방 강타 `causes_knockdown = true, causes_bounce = false` 발동!)* |
| **7** | **`C`** | `air_c3` (브릿지 직후 공중 픽업타) | 미소모 (`0/1`) | `_air_x_bridge_landed == true and not _air_post_x_c_used`일 때만 딱 1회 발동(`_air_post_x_c_used = true`). 적중 시 `kb_vert = 5.2`, `hitstun = 0.76s`로 재점프 연결 고도 확보. *(참고: 피격자 MP가 이미 `>= 28`이면 이 구간 전후에서 피격자가 `VV` 백 덤블링으로 탈출 심리전 가능!)* |
| **8** | **`V`** *(2차)* | **공중 재점프 캔슬 (`try_air_jump_cancel_ext`)** | **소모! (`1/1`)** | **[날렵이 유일 기본 대표 연장기]** 공중 공격 비가드 실적중 상태에서만 발동! `_air_rejump_used = true`, 피해자 `_victim_combo_ext_used = true` (`"air_jump_cancel"`). 공격 후딜 즉시 캔슬 + 상대 위치로 대각선 재도약(**`vy = clampf(..., 7.8, 9.6) m/s`**, `chase_vx ≤ 10.5 m/s` — 연속 체공 프레임 `<= 96f < 105f` 안전 보장!). 2차 체공 탄창(`_air_ext_phase = true`, `_air_c_chain_step = 0`) 개방. |
| **9** | **`C`** | `air_c_ext1` (연장 후 공중 추격 1타) | 소진됨 (`1/1`) | `_air_c_chain_step = 1`. 중력 스케일링이 켜진 상대를 고공에서 낚아채는 쾌속 타격(`kb_horiz = 0.35`, `kb_vert = 3.2`). |
| **10** | **`C`** | `air_c_ext2` (연장 후 공중 대각선 슬램 피니시!) | 소진됨 (`1/1`) | `_air_c_chain_step = 2` (체공 종료, 공격자 `self_lift_vy = -5.5` 빠른 동반 착지). **위→아래 대각선 강타(`kb_horiz = 6.8`, `kb_vert = -8.5`, `causes_knockdown = true`, `causes_bounce = false`)**로 상대를 지면에 꽂아 완전 다운(`State.DOWNED`)시키고 종료! |

#### B. 날렵이 공중 재점프 캔슬 엄격 판정식 (`_can_air_jump_cancel_ext_now()`)
다음 **6개 조건이 모두 `true`**일 때만 발동한다:
1. `body_morph_id == BODY_MORPH.BODY_AGILE`
2. `_is_airborne_now()` (`not is_on_floor()`)
3. `not _air_rejump_used` (현재 체공에서 재점프 미사용)
4. `(state == State.ATTACK and _attack_landed_this_move and not _last_hit_was_guarded) or (_air_rejump_window_timer > 0.0)`
   - 허공 `V → C(헛침) → V` 또는 가드 상대 `V → C(가드됨) → V`에서는 **절대 재점프 불가!**
   - 적중 모션 종료 직후 `0.18s` 동안만 `_air_rejump_window_timer` 유예 창 허용(착지 시 즉시 `0.0` 소거).
5. `is_instance_valid(_last_attack_target) and not _last_attack_target.is_dead_or_respawning`
6. `not _last_attack_target._victim_combo_ext_used` (**콤보당 연장기 1회 미사용 검증**)

---

### 3-2. 평범이 (`body_balanced`) — 대표 바운드기 단 1종 = `c4` 발앞 저공 바운드 (`ground_bound`)

#### A. 연장기 절제 정리 (12개 남발 → **`c4` 단 1종 집중!**)
- **유일한 바운드 유발기 (`causes_bounce: true`):** **`c4`** (맨손=`UFC 도끼 내려찍기` / 글러브=`오버핸드 해머 바운딩` / 검=`투구깨기 수직 바운딩`) **단 1종만 유지**한다!
- **일괄 정리 (`causes_bounce: false` 전환 대상 11종):**
  - `cx_branch`, `x2` → 깔끔한 중단 강타 / 런치 없는 강한 경직·다운 브레이커(`causes_bounce: false`).
  - `x3` → 순수 수평 붕권/스트레이트/횡참 홈런 피니시(`causes_bounce: false, causes_knockdown: true`).
  - `d_x`, `air_x` → 대시/공중 강타(`causes_bounce: false, causes_knockdown: true`).
  - `morph_bal_charge_bounce` (`D꾹`) → 정통 가드파괴(`breaks_guard: true, causes_bounce: false` — 가드 중인 상대에게는 `GUARD CRUSH 1.5s` 그로기를 유발하므로 `Trial 4` `X꾹 가드파괴 → C1→C2→X`가 바운드 중복 없이도 100% 그대로 연결됨!).
  - `specials` 5종(`a_s`, `d_x`, `a_b`, `a_x`, `j_x`) → 모두 `causes_bounce: false`로 정리하여 스킬마다 바운드가 남발되던 현상 완전 근절!

#### B. 철권 6 시트(`baz930CO65s_sheet_01~04`) 기반 `c4` 바운드 물리·높이·거리 수치
1. **공격자 발앞 `1.00 ~ 1.50m` (`<= 1.60m` 하드 게이트) 수평 고정:**
   - 평범이 `c4`의 원본 `kb_horiz`를 **`0.65`**로 통일하고, 바닥 바운드 발동 순간 수평 반동 속도를 `knockback_vel = flat_dir * clampf(knockback_vel.length() * 0.35, 0.15, 0.60)`(공격자와의 수평 거리가 이미 `1.35m` 초과 시 `0.15 m/s`)로 억제한다.
2. **지면 압축 `3f (0.050s)` → 무릎~허리 저공 리바운드 (`bounce_vy = 6.0 m/s`, `root y_peak ≈ 1.16m`):**
   - 실제 지면 접촉(`is_on_floor()`) → `0.050s (3f)` 지면 납작 압축(`_bound_compress_timer`) → 반동 상승(`bounce_vy = 6.0`, `_airborne_chase_grace_timer = 0.15s`, `_bound_escape_window_timer = 0.48s` 동시 개방!).
   - 루트 정점 **`global_position.y ≈ 1.16m <= 1.48m`** (`fighter_base.gd:8314` 지상 캡슐 상하 한계 내 100% 안착), 유효 건지기 체공 **`25프레임 (0.42s)`**.
3. **평범이 정석 연장 루트 (지상 & 대공 겸용 `c4` 단 1종):**
   - **정석 루트 A (지상 4타 대표 바운드):** `C1 → C2 → C3 → C4` (**발앞 `1.0~1.5m` `BOUNCE!` [연장 1/1 소모]**) → 제자리 또는 반 보 전진(`→`) → `C1 → C2 → X` (`cx_branch` 적중 시 깔끔한 `State.DOWNED` 마무리!). *(이때 피격자가 `>= 28 MP` 보유 시 바운드 순간 `VV`를 눌러 즉시 기상 + 무적 역습 가능!)*
   - **정석 루트 B (공중 시동 → 착지 `c4` 바운드):** `Z+V`(`aqua_v_launch` 공중 시동) → 공중 `C`(`air_c` 1타) → 착지 후 떨어지는 상대에게 `C1 → C2 → C3 → C4` (**공중 적 수직 바닥 꽂기 `BOUNCE!` [연장 1/1 소모]**) → 반 보 전진 `C1 → C2 → X` 마무리!

---

### 3-3. 뚱이 (`body_heavy`) — 대표 바운드 `x1` 1종 + 대표 벽꽝 `x2` 1종 (`ground_bound` / `wall_splat`)

#### A. 연장기 절제 정리 (8개 남발 → **필드 `x1` 바운드 1종 / 벽 `x2` 벽꽝 1종 집중!**)
- **일괄 정리 (`causes_bounce: false` 전환 대상 7종):** `c3`, `air_x`, `morph_heavy_charge_slam`(`D꾹`), `a_s`, `a_b`, `a_x`, `j_x` 모두 `causes_bounce: false`로 정리한다!
  - 특히 `c3`(세비지 대지 땅찍)는 `causes_bounce: false, causes_knockdown: true, hits_downed: true`로 고정되어 기존 `Trial 5`(`C1 → C2 kneel → C3 State.DOWNED → 대시 X1 OTG 1회`)의 인과 순서가 100% 완벽히 보존된다.
- **필드 대표 바운드기 단 1종 = `x1` (`슈퍼아머 세비지 땅찍`):**
  - 스탠딩/공중 적(`state != State.DOWNED`) 타격 시: `kb_horiz = 0.90`, `bounce_vy = 6.5 m/s`, `_airborne_chase_grace_timer = 0.18s`, `causes_knockdown = false`, `opens_chase = true`, `"combo_ext_type": "ground_bound"` → **발앞 `1.10 ~ 1.50m`(`<= 1.60m`), `root y_peak ≈ 1.36m <= 1.48m`**, 유효 체공 `29f (0.48s)`로 제자리 `C1 → X2` 확정 연결!
  - 다운된 적(`state == State.DOWNED`) 타격 시: 기존과 동일하게 `hits_downed: true` 땅긁(`OTG` 1회) 마무리로 작동!
- **벽 근처 대표 벽꽝기 단 1종 = `x2` (`홈런 넉백 크래시`):**
  - 오직 `x2`에만 `"can_wall_splat": true` (`WALL_SPLAT_ELIGIBLE_MIN_SPEED = 7.2` 보정 적용)를 지정하여 뚱이 상대(`kb_taken_mult = 0.70`)에게도 벽 앞 `3.8m` 내 100% 벽꽝을 보장한다(그 외 일반 강타는 기본 물리 임계속도 `WALL_BOUNCE_MIN_SPEED = 11.5` 이상일 때만 자연 벽 충돌하며, 어느 쪽이든 단일 `_victim_combo_ext_used` 1회 예산을 소모한다).
  - 벽꽝 물리: **`_wall_splat_stick_timer = 0.18s (11f)`** 벽 접착 후 **`rebound_h = 2.6 m/s`, `velocity.y = 5.4 m/s`, `_hitstun_timer = max(_hitstun_timer, 1.05s)`**로 공격자 정면 `1.1 ~ 1.7m` 사거리 안으로 무너져 내림.

#### B. 뚱이 정석 연장 콤보 2대 루트
1. **필드 중앙 정석 루트:** `X1(세비지 땅찍 → 발앞 1.1~1.5m BOUNCE! [연장 1/1 소모]) → C1 → X2(홈런 넉백 피니시 — 뒤에 벽이 있어도 이미 연장 1/1 소진 상태이므로 2회째 벽꽝 없이 일반 다운!)`
2. **벽 근처 정석 루트:** `C1 → C2(무릎꿇기) → X2(홈런 크래시 벽 강타 → WALL SPLAT! [연장 1/1 소모]) → C1 → C3(대지 땅찍 → State.DOWNED) → X1(땅긁 OTG 1회 마무리, 총 데미지는 무자원 상한 <= 28.0 캡 준수!)`

---

### 3-4. 전용 지정 기술 단 1종 `screw` — 철권 7식 수평 스핀 & 두 다리 하늘 거상 슬라이드

대표단 절제 지시에 따라 `screw`는 일반 기본기에 난사하지 않고, **전용 지정 공중 특수기 단 1종(`morph_agile_air_fin`, `V+XC` / `Air+Z`, `20 MP`)**에만 배정한다(향후 신규 회전계 용병 출시 시에도 용병당 최대 1개 지정 기술에만 허용).

#### A. 발동 조건 및 예산 공유
- `morph_agile_air_fin` (`j_x` 슬롯, 라벨 `"[날렵·공중] 에어 스크류 스핀!"`): `"causes_screw": true`, `"causes_bounce": false`, `"extra_air_bound": false`, `"combo_ext_type": "screw"`.
- 날렵이가 무자원 루트에서 `V` 공중 재점프(`"air_jump_cancel"`)를 이미 썼다면 `_victim_combo_ext_used == true`이므로 그 뒤에 `V+XC`를 맞춰도 스크류는 발동하지 않고 일반 다운된다. 반대로 1차 점프에서 재점프 대신 `20 MP`를 투자해 `D+X(런처) → V(1차 추격) → C(air_c) → V+XC(에어 스크류)`를 맞추면 **`SCREW!` 연장(`1/1`)**이 발동하여 대시 추격 루트가 열린다!

#### B. `screw` 2단계 물리 및 본 포즈 (`fighter_base.gd` · `combat_motion_choreographer.gd`)
1. **1단계 — 공중 수평 코크스크류 비행 (`hit_reaction_kind = "screw_spin"`):**
   - `weight_k := lerpf(1.0, custom_kb_m, 0.25)` (`0.925 ~ 1.035`)
   - 초기 속도: `knockback_vel = flat_dir * (3.85 * weight_k)`, `velocity.y = 2.4 if not victim_grounded_now else 4.6`, `_hitstun_timer = maxf(_hitstun_timer, 0.95)`, `_airborne_chase_grace_timer = 0.0`.
   - 약 `0.34 ~ 0.38s` 비행 동안 전방 수평 축 기준 **`18.5 rad/s` (`360°` 1회전)** 코크스크류 스핀 수행.
2. **2단계 — 두 다리 하늘 거상 착지 슬라이드 (`hit_reaction_kind = "screw_slide"`):**
   - 착지 순간 `_screw_slide_timer = 0.58s`, `knockback_vel = flat_dir * (2.80 * weight_k)`, 전용 감속도 **`SCREW_SLIDE_DECEL := 11.5 m/s²`** 적용 → **공격자 전방 `2.15 ~ 2.90m` (`2.0 ~ 3.0m` 목표 구간 정중앙)**에 두 다리를 하늘로 `80°~88°` 치켜든 채 정지(`out_leg_ik_l/r = LEG_NONE`, `out_leg_ik_w = 0.0` 필수!).
   - 제자리 기본기는 헛치며, **전방 대시(`→→`)**로 접근해 타격 시 소폭 픽업 부양(`min_pickup_vy = 3.6 m/s`)과 함께 지상 `C1 → C2 → X` 마무리 연결 후 `State.DOWNED` 종료(`0.58s` 미추격 시 자동 `State.DOWNED` 전환).

---

## 4. 파일별 상세 구현 명세 (최신 코드 라인 기준 가이드)

### 4-1. `scripts/fighter_base.gd`
1. **상수 갱신 및 추가 (`34~98줄`):**
   - `HIT_TAKEN_MP_GAIN := 3.5`, `HIT_TAKEN_SUBHIT_MP_MULT := 0.35`, `POST_EXT_ATTACK_MP_MULT := 0.50`
   - `GROUND_CHAIN_MAX_HITS := 5` (순수 지상 비부양 루프 전용; 기존 `IPS_MAX_HITS` 대체)
   - `MAX_COMBO_EXTENSIONS := 1`, `COMBO_MAX_DURATION_SEC := 4.60`, `AIR_C_ABSOLUTE_HARD_CAP := 5`
   - `COMBO_DAMAGE_PRORATION := [1.00, 0.88, 0.76, 0.65, 0.55, 0.46, 0.38, 0.32, 0.27, 0.23, 0.20, 0.18]`
   - `COMBO_MAX_DAMAGE_NO_MP := 28.0`, `COMBO_MAX_DAMAGE_WITH_MP := 35.0`, `COMBO_MAX_DAMAGE_WITH_ULT := 42.0`
   - `VV_ESCAPE_TAP_WINDOW := 0.30`, `COMBO_ESCAPE_MP_COST := 28.0`, `COMBO_ESCAPE_COOLDOWN := 8.0`, `COMBO_ESCAPE_MIN_HITS := 3`, `COMBO_ESCAPE_AIR_IFRAMES := 0.46`, `COMBO_ESCAPE_BOUND_IFRAMES := 0.42`, `COMBO_ESCAPE_AIR_BACK_VX := 5.8`, `COMBO_ESCAPE_AIR_VY := 6.2`, `COMBO_ESCAPE_BOUND_PUSH_VX := 3.2`, `BOUND_ESCAPE_WINDOW_SEC := 0.48`
   - `BOUND_COMPRESS_HOLD_SEC := 0.050`, `WALL_SPLAT_ELIGIBLE_MIN_SPEED := 7.2`, `SCREW_SPIN_HORIZ_SPEED := 3.85`, `SCREW_SLIDE_INIT_SPEED := 2.80`, `SCREW_SLIDE_DECEL := 11.5`, `SCREW_SLIDE_WINDOW_SEC := 0.58`
2. **핵심 메서드 연동:**
   - [DEFENDER_AGENCY_AND_SCALING_SPEC.md](DEFENDER_AGENCY_AND_SCALING_SPEC.md) §3~§5의 `try_jump()`(`VV` 탈출 vs `DOWNED` 무료 낙법 분리), `_physics_process()`(히트스톱 전 `_vv_tap_timer` 차감, 중력 스케일링, `5.20s` 워치독 백스톱), `receive_hit()`(피격 `+3.5 MP`, 12단 보정 + 데미지 상한 `28/35/42`, 부양 감쇠, 수평 넉백 스케일링 + 구석 공격자 역반동, 단일 연장 예산 검사)을 그대로 구현한다.

### 4-2. `scripts/player.gd` & `scripts/mobile_touch_pad.gd`
- `player.gd`: 공중 `State.ATTACK` 중 단일 `C`/`X` 교차 연타 시 `V+XC` 오발동 차단(물리 동시 홀드 `_is_xc_chord_held()`일 때만 `_trigger_xc_chord()`); `event.is_action_pressed("jump", false)` 에코 차단 및 `STUNNED`/`DOWNED` 중 `Z` 홀드 무관 `try_jump()` 직행.
- `mobile_touch_pad.gd`: `"v"` 단발 버튼 고속 2연타 누락 방지 및 `can_combo_escape_now()` 활성 시 `"VV탈출!"` 보조 라벨/시안-골드 림 하이라이트 표시.

### 4-3. `scripts/body_morph_data.gd` (연장기 절제 원칙 100% 반영!)
1. **날렵이 (`BODY_AGILE` × 3무기):**
   - 공중 체인 파생(`air_c`, `air_c2`, `air_c3`, `air_x_bridge`, `air_c_ext1`, `air_c_ext2`) 구성 (`air_x` 단독 사용 시 `causes_bounce = false, extra_air_bound = false, causes_knockdown = true`).
   - `a_s`(`morph_agile_kick`), `a_x`(`morph_agile_slam`): `causes_bounce = false, extra_air_bound = false`.
   - `c4`: 지상/공중 모두 `causes_screw = false, air_causes_screw = false` (순수 고속 연타 피니시 유지).
   - **전용 지정기 1종 `specials["j_x"]` (`morph_agile_air_fin`):** 라벨 `"[날렵·공중] 에어 스크류 스핀!"`, `"causes_screw": true`, `"causes_bounce": false`, `"extra_air_bound": false`, `"combo_ext_type": "screw"`.
2. **평범이 (`BODY_BALANCED` × 3무기):**
   - **유일 바운드기 `c4`:** `"causes_bounce": true`, `"combo_ext_type": "ground_bound"`, `kb_horiz = 0.65`, `bounce_vy = 6.0`.
   - **나머지 11개 기술(`cx_branch`, `x2`, `x3`, `d_x`, `air_x`, `morph_bal_charge_bounce`, `a_s`, `d_x(special)`, `a_b`, `a_x`, `j_x`):** 전부 **`"causes_bounce": false`**로 일괄 정리!
3. **뚱이 (`BODY_HEAVY` × 3무기):**
   - **유일 바운드기 `x1`:** `"causes_bounce": true`, `"combo_ext_type": "ground_bound"`, `kb_horiz = 0.90`, `bounce_vy = 6.5`, `causes_knockdown = false`, `opens_chase = true`, `hits_downed = true`.
   - **유일 지정 벽꽝기 `x2`:** `"causes_bounce": false`, `"can_wall_splat": true`, `causes_knockdown = true`.
   - **나머지 7개 구 바운드 기술(`c3`, `air_x`, `morph_heavy_charge_slam`, `a_s`, `a_b`, `a_x`, `j_x`):** 전부 **`"causes_bounce": false`**로 일괄 정리(`c3`는 `causes_knockdown = true, hits_downed = true` 유지하여 `Trial 5` 100% 보존!).

### 4-4. `scripts/rig/combat_motion_choreographer.gd` & §7 애니 VFX 연동
- `"ground_bounce"`(저공 두 다리 들림, `out_leg_ik_w = 0.0`), `"screw_spin"`(`360°` 수평 축 회전), `"screw_slide"`(두 다리 하늘 거상 `80°~88°`, `out_leg_ik_w = 0.0`), **`"escape_backflip"`**(공중 `VV` 후방 `360°` 백 덤블링, `out_leg_ik_w = 0.0`), **`"escape_tech_stand"`**(바운드 `VV` 탄력 즉시 기상) 5종 포즈 완비.
- 이펙트는 `docs/vfx/VFX_ANIME_GRADE.md` A등급 활성 함수(`CameraRig.trigger_impact_frame`, `spawn_slash_arc_exact`, `spawn_hit_sparks`, `spawn_dust`, `spawn_foot_dust`, `spawn_ground_slam_impact`, `spawn_floating_text`)만 사용하며 C등급 뿌연 글로우/바퀴살 링/캡슐 잔상은 일절 호출하지 않는다.

---

## 5. 핵심 엣지케이스(Edge Cases) 및 방어 대책

| # | 엣지케이스 시나리오 | 잠재적 문제 | 확정된 방어 로직 |
| :-: | :--- | :--- | :--- |
| **EC-1** | 날렵이가 허공에서 `V → C(헛침) → V → C`로 맵 외곽 도주 또는 무한 체공 시도 | 공중 기동 밸런스 붕괴 | `_attack_landed_this_move == false`이면 2타째 `C`도, 공중 `V` 재점프도 모두 `false`. 허공 점프 시 정확히 `C` 1회만 나가고 착지. |
| **EC-2** | 피격자가 `50 MP`를 보유한 채 상대의 뉴트럴 시동 1~2타(`D+X` 또는 `C1→X`)를 맞자마자 `VV` 연타 | 공격자가 콤보를 시작할 때마다 1~2타에 끊겨 손맛 상실 | 공중 `VV` 탈출에 `COMBO_ESCAPE_MIN_HITS = 3` (또는 `_victim_combo_ext_used == true`) 가드레일이 작동하여 1~2타 시동 구간은 100% 보호되고 3타 이후부터 탈출 가능! |
| **EC-3** | 피격자가 `100 MP`를 모아 둔 상태에서 3초 간격으로 두 번 연속 `VV` 탈출 시도 | 연속 탈출로 공격권 영구 무력화 | `COMBO_ESCAPE_COOLDOWN = 8.0s` 쿨다운이 작동하여 1회 탈출 후 8초 안에 다시 뉴트럴 피격당하면 공격자의 정석 콤보 리턴이 100% 보장됨. |
| **EC-4** | 스테이지 외곽 낭떠러지 등진 상태에서 공중 `VV` 백 덤블링 발동 | 탈출하려다 스스로 장외 추락사(자살) 위험 | `_find_safe_roll_dir(away_dir)` 안전 각도 탐색으로 낭떠러지 방향 대신 스테이지 내측 대각선으로 `away_dir`을 자동 회전 클램프! |
| **EC-5** | 지상 바운드(`_pending_knockdown == true`) 도중 단타 `V` 1회 입력 | 무료 `UKEMI (+5 MP)`가 바운드 도중 오발동할 위험 | 무료 `UKEMI` 조건을 `state == State.DOWNED` 전용으로 격리하여 바운드(`State.STUNNED`) 중 단타 `V`는 1차 탭 장전만 수행하고 `VV` 2연타(`-28 MP`) 시에만 즉시 기상 발동! |
| **EC-6** | 날렵이가 `V` 재점프(`1/1`) 후 `V+XC` 에어 스크류 적중, 또는 뚱이가 `x1` 바운드(`1/1`) 후 `x2`로 벽 강타 | 이종 연장기 간 **2중 연장** 위험 | 4종 연장기가 단일 `_victim_combo_ext_used` 플래그를 공유하므로 2번째 연장기는 100% 무효화되고 일반 `State.DOWNED` 직행. |
| **EC-7** | 구석(벽)에 상대를 몰아넣고 연장 후에도 계속 평타/태그 압박 반복 | 피해자가 벽에 막혀 뒤로 안 밀리는 구석 무한 루프 | `h >= 5` 또는 `p >= 2` 구석 벽 접촉 타격 시 **구석 반작용 공격자 밀림(`Corner Attacker Recoil`)**이 발동해 공격자 자신이 사거리 밖으로 밀려남 + `COMBO_MAX_DAMAGE_*` 상한 및 `4.60s` 시간 상한 작동. |
| **EC-8** | 히트스톱(`_hitstop_timer > 0.0`) 프리즈 프레임 도중 피격자가 급하게 `VV` 입력 | 히트스톱 때문에 탭 타이머나 탈출 실행이 씹힐 위험 | `_vv_tap_timer`를 히트스톱 `return` 이전에 갱신하고, `try_combo_escape()` 진입 즉시 `_hitstop_timer = 0.0`을 해제해 히트스톱 한복판에서도 0ms 즉각 탈출! |
