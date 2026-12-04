# 신규 관문 스위트 `tests/verify_combo_extension.gd` 및 밸런스 확장 테스트 명세서 (`VERIFY_COMBO_EXTENSION_SPEC.md`)

> **작성 부서:** `#17 예시콤보·실전검수` + `#10 전투 밸런스` (Gemini 4 Carbon High 통합 확정본)  
> **최종 갱신:** 2026-12-03 KST (대표단 추가 지시 `1323` **피격 MP 재생 · `VV` 능동 탈출 2종 · 모바일 터치 `VV` · 3종 보정 · 연장기 절제 감사 · 양면 균형 검증** 통합 완료)  
> **기준 지시 및 연계 문서:**  
> - **`2026-12-03_1323_defender_agency_combo_escape_balance.md` [최상위 제약]**  
> - `2026-12-03_1110_combo_extension_system.md` · `2026-12-03_1117_combo_extension_addendum_v_jumpcancel.md` · `2026-12-03_1258_reference_videos_tekken_bound_screw.md`  
> - [피격자 주도권 & 3종 보정 확정 명세서](DEFENDER_AGENCY_AND_SCALING_SPEC.md) · [3체형 콤보 연장 시스템 설계서](COMBO_EXTENSION_DESIGN.md) · [철권 레퍼런스 분석서](REFERENCE_NOTES_TEKKEN.md)  
> - `.agents/rules/emped_studio_director.md` §4 (파일 생성 즉시 납품 관문 자동 편입 · `EXIT=0` 필수)  
> - `docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md` (최종 스켈레톤 월드 좌표 검증 `QA-01` 및 수치 통과와 시각 연속 프레임 검수의 엄격 분리)

---

## 1. 테스트 스위트 실행 규격 및 아키텍처

- **대상 스크립트 경로 (밤샘 구현 웨이브 생성·확장 대상):**
  1. **신규 관문 스위트 (#19+):** `res://tests/verify_combo_extension.gd` (`extends SceneTree`)
  2. **밸런스 스위트 확장 (#10):** `res://tests/verify_balance_metrics.gd` (`Pillar 10` 양면 밸런스·스케일링·피격 MP 경제 검증 추가)
  3. **기존 스위트 동기화 (#15):** `res://tests/verify_wave10_combat_depth.gd` (`193~196줄` `HIT_TAKEN_MP_GAIN == 3.5` 확정치 반영)
- **실행 명령 (Headless QA Gate):**
  ```powershell
  & "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --rendering-method gl_compatibility --path "C:\dev\emped" -s res://tests/verify_combo_extension.gd
  & "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --rendering-method gl_compatibility --path "C:\dev\emped" -s res://tests/verify_balance_metrics.gd
  ```
- **입력 주입 대원칙 (No Private Bypass):**
  - 모든 실전 콤보, `VV` 능동 탈출, 모바일 패드 터치 테스트는 내부 함수 직접 호출이 아니라 **`Input.parse_input_event(InputEventKey / InputEventScreenTouch)` → `PlayerFighter` / `MobileTouchPad` → `FighterBase` 물리·판정 루프** 종단간(End-to-End) 경로로 검증한다.
  - 피격자(`e`)의 키보드 `VV` 탈출 검증 시에는 피격 역할로 배치한 `PlayerFighter` 인스턴스(또는 테스트용 `PlayerFighter` vs `EnemyAIFighter` 교대 배치)에 실제 `KEY_V` / `InputEventScreenTouch` 이벤트를 주입하여 실제 플레이어 입력 경로를 100% 그대로 탄다.
  - 포즈 검증은 unbound 목표 변수가 아니라 **실제 씬 트리에서 갱신된 `sd_rig._skeleton` 본의 글로벌 3D 월드 좌표**로 판정한다(`QA-01` 준수).
- **완료 마커 및 종료 코드:**
  - 모든 케이스 통과 시 마지막 줄에 반드시 아래 마커를 출력하고 `quit(0)`으로 종료한다(`tools/run_qa_parallel.ps1` 연동):
    ```text
    === VERIFY_COMBO_EXTENSION_PASS: <passed> passed, 0 failed ===
    ```

---

## 2. `tests/verify_combo_extension.gd` 필수 테스트 케이스 전수 명세 (`TC-01` ~ `TC-14`)

### `TC-01` [최우선] 우정원 대표 예시 콤보 실키 입력 전 타 적중 (`→C, X, V, C, C, X, C, V, C, C`)
- **목적:** 날렵이(`body_agile`) × 3무기(`bare_fist`, `boxing_gloves`, `blade_sword`) 전 조합에서 우정원 대표 지시 10단 입력열이 조기 다운·헛침 없이 전 타 적중하는지 검증한다.
- **초기 배치:** `SKY_ARENA` 평지(`p.pos = (-0.80, 0.05, 0.0)`, `e.pos = (+0.80, 0.05, 0.0)`, 거리 `1.60m`, `e` = `body_balanced` `DUMMY_IDLE`, `hp = 100.0`, `mp = 0.0`).
- **실제 키 입력 시퀀스 (변형 1A `→ + C` 시작 & 변형 1B `→→ + C` 대시 시작 모두 검증):**
  1. `KEY_RIGHT` hold(2f) → `KEY_C` tap(`c1` / `d_c`) → `KEY_RIGHT` release
  2. `KEY_X` tap (`cx_branch` 런처 적중 & `e.global_position.y >= 1.1` 상승)
  3. `KEY_V` tap *(1차 지상 추격 점프 — `e._victim_combo_ext_used == false` 유지!)*
  4. `KEY_C` tap (`air_c` 1타) → 5. `KEY_C` tap (`air_c2` 2타) → 6. `KEY_X` tap (`air_x_bridge` 브릿지 — `V+XC` 오발동 `0회`, `e.y >= 1.4m` 유지) → 7. `KEY_C` tap (`air_c3` 픽업타)
  8. **`KEY_V` tap *(2차 공중 재점프 캔슬 = 날렵이 유일 기본 연장기 발동! `p._air_rejump_used == true`, `e._victim_combo_ext_used == true`, `e._victim_combo_ext_kind == "air_jump_cancel"` 확인!)***
  9. `KEY_C` tap (`air_c_ext1`) → 10. `KEY_C` tap (`air_c_ext2` 대각선 슬램 피니시 → 착지 후 `e.state == State.DOWNED` 확인!)
- **합격 조건:**
  1. 8개 공격 스윙 전원 적중(`hit_swing_count == 8`), 콤보 중 `e._victim_combo_hits` 리셋 `0회`.
  2. 고공 교전 구간 중 `e.hit_reaction_kind != "kneel"` (`HIT-01` 준수), 공격자 최대 연속 비피격 체공 프레임 `<= 98f` (`verify_3body_real_input_qa` `max_air <= 105` 안전 마진 확보).
  3. 콤보 종료 시 총 데미지 `16.0 <= total_dmg <= 28.0` (`COMBO_MAX_DAMAGE_NO_MP` 준수) 및 피격자 재생 MP `is_equal_approx(e.mp, 28.0)` (`8 스윙 × 3.5 MP = 28.0 MP`, 정확히 탈출 1회분 충전 확인!).

---

### `TC-02` 날렵이 헛친 상태(Whiff) 및 가드 상태(Guarded) 공중 재점프 불가 검증
- **서브 케이스:** `TC-02A`(원거리 `9.0m` 허공 `V → C` 헛침 후 `V` 연타), `TC-02B`(허공 `V → X` 헛침 후 `V` 연타), `TC-02C`(`DUMMY_GUARD` 가드 위 `V → C` 타격 후 `V` 입력).
- **합격 조건:** 세 서브 케이스 모두 `p._air_rejump_used == false`, `e._victim_combo_ext_used == false`, 허공 점프 정점 `peak_py <= 5.4m`, 착지 전 `air_c` 시전 정확히 `1회`.

---

### `TC-03` 콤보당 2회째 연장기 무효화 및 **연장기 남발 금지 정적 테이블 감사 (`TC-03A` ~ `TC-03F`)**
- **`TC-03A` (날렵이 `V` 재점프 2회 시도):** `air_c_ext1` 적중 직후 `KEY_V` 재입력 → 2차 재점프 불발(`rejump_count == 1`).
- **`TC-03B` (날렵이 `V` 재점프 후 전용기 `V+XC` 스크류 교차 시도):** `p.mp = 100.0` 상태에서 `→C → X → V → C → [V 재점프 연장(1/1)]` 발동 직후 `V+XC`(`morph_agile_air_fin`, `causes_screw = true`) 적중 → 이미 연장 1회를 썼으므로 **`screw_slide` 불발(`ext_count == 1`) 및 착지 즉시 `State.DOWNED` 전환** 확인.
- **`TC-03C` (평범이 대표 바운드기 `c4` 2회 시도):** `C1→C2→C3→C4`로 1회째 `BOUNCE!`(`1/1`) 발동 후 튀어 오른 상대에게 다시 `C1→C2→C3→C4` (또는 강제 `c4` 타격) 적중 → **2회째 바운드 불발(`bounce_count == 1`) 및 즉시 `State.DOWNED` 전환** 확인.
- **`TC-03D` (뚱이 `x1` 바운드 ↔ `x2` 벽꽝 교차 2회 시도):**
  1. 벽 앞에서 `x1` 바운드(`1/1`) 후 `x2`로 벽 강타 → **벽꽝(`wall_splat`) 불발** & 일반 다운 확인.
  2. 역순으로 벽 앞에서 `C1→C2→X2` 벽꽝(`1/1`) 후 튕겨 나온 적에게 `x1` 적중 → **추가 바닥 바운드 불발** & 즉시 `State.DOWNED` 전환 확인.
- **`TC-03E` (`V+XC` 에어 스크류 발동 후 2회째 스크류 / 벽꽝 교차 시도):** 에어 스크류(`1/1`) 슬라이드 중인 적에게 대시 접근 후 다시 `V+XC` 적중 또는 벽면 충돌 시 2차 연장 불발 확인.
- **`TC-03F` [신규 최상위 제약 감사] 3체형 × 3무기 전 기술 테이블 연장기 절제(남발 금지) 정적 전수 검사:**
  - `BodyMorphData.get_body_weapon_config(bm, w)` 및 `get_charge_move(bm, w)`의 모든 기본기·특수기 딕셔너리를 순회 스캔하여 아래 **4대 절제 불변식**을 assert한다:
    1. **날렵이 (`body_agile` × 3무기):** 모든 기본기(`c1~c4, cx_branch, x1~x2, d_c, d_x, air_c, air_x, charge`) 및 비지정 특수기(`a_s, d_x, a_b, a_x`)에서 `causes_bounce == false` **AND** `extra_air_bound == false` **AND** `causes_screw == false` **AND** `air_causes_screw == false` (`0개` 덕지덕지 보장!).
    2. **평범이 (`body_balanced` × 3무기):** 전 기술 중 `causes_bounce == true`인 기술은 **오직 `c4` 단 `1개`**뿐이며(`cx_branch, x2, x3, d_x, air_x, charge, specials 5종` 전부 `causes_bounce == false`!), `causes_screw == true`인 기술은 `0개`.
    3. **뚱이 (`body_heavy` × 3무기):** 전 기술 중 `causes_bounce == true`인 기술은 **오직 `x1` 단 `1개`**뿐이고(`c3, air_x, charge, specials 4종` 전부 `causes_bounce == false`!), 명시적 `can_wall_splat == true` 지정 기술은 **오직 `x2` 단 `1개`**뿐임.
    4. **`screw` 전용 지정기 절제:** 3체형 전체 기술 중 `causes_screw == true`인 기술은 **오직 `morph_agile_air_fin` (`j_x`) 단 `1개`**뿐임!

---

### `TC-04` 공중 `C` 횟수 상한 엄수 검증 ("점프 C 무제한" 재발 영구 차단)
- **`TC-04A`:** 3체형 × 3무기 허공 `V → C × 12` 초고속 연타 → 9개 조합 전원 `air_c` 시전 횟수 `== 1`, `<= 55f` 내 정상 착지.
- **`TC-04B`:** 날렵이 적중 상태에서 `X`·`V` 없이 `KEY_C`만 12회 연타 → `air_c1 → air_c2` 최대 `2회`까지만 발동 후 잠금.
- **`TC-04C`:** 단일 이륙~착지 내 `_air_c_total_since_takeoff <= AIR_C_ABSOLUTE_HARD_CAP (5)` 불변 확인.

---

### `TC-05` 평범이(`body_balanced`) 대표 바운드기 `c4` 철권 6식 발앞 저공 바운드 실키 검증 (× 3무기)
- **검증 루트:**
  - **루트 5A (지상 4타 대표 바운드 → 제자리/반 보 추격):** `C1 → C2 → C3 → C4`(`BOUNCE!` 연장 `1/1`) → 제자리 4f 대기(또는 반 보 전진) → `C1 → C2 → X` 마무리 적중 → 추가 바운드 없이 `State.DOWNED` 종료.
  - **루트 5B (공중 시동 → 착지 `c4` 대공 수직 꽂기 바운드):** `Z+V`(`aqua_v_launch`) → 공중 `C`(`air_c`) → 착지 후 `C1 → C2 → C3 → C4`(공중 상대 바닥 접촉 압축 후 `BOUNCE!` 연장 `1/1`) → 반 보 전진 `C1 → C2` 마무리.
- **합격 조건:**
  1. 바운드 접지~정점 구간 동안 공격자-피격자 수평 거리 **`<= 1.60m`** 하드 게이트 충족.
  2. 실제 바닥 접촉(`e.is_on_floor()`) 이후 반동 상승 발생, 루트 정점 **`0.75m <= bounce_root_peak_y <= 1.45m` (`<= 1.48m` 지상 캡슐 한계 이내)**, 체공 프레임 `20f ~ 38f`.
  3. 후속 `C1 → C2 → X` 연속 적중 후 `State.DOWNED` 종료 (`cx_branch`가 더 이상 2차 바운드를 유발하지 않음 확인).

---

### `TC-06` 뚱이(`body_heavy`) 대표 바운드 `x1`(`<= 1.60m`) + 대표 벽꽝 `x2` + `OTG` 실키 검증 (× 3무기)
- **검증 루트:**
  - **루트 6A (벽 근처 대표 벽꽝 `x2`):** `SKY_ARENA` 단상 서쪽 수직벽(`x = +7.40`) 앞 배치 → `C1 → C2(무릎꿇기) → X2`(홈런 크래시 → **`WALL SPLAT!` 연장 `1/1`**) → 정면 `0.9 ~ 2.2m` 사거리 안으로 무너진 적에게 `C1 → C3`(대지 땅찍 → 추가 바운드 없이 `State.DOWNED`) → `X1`(땅긁 `OTG` 1회 적중!).
  - **루트 6B (필드 중앙 대표 바운드 `x1`):** 원점 중앙 배치 → `KEY_X`(`x1` 세비지 땅찍 → **`BOUNCE!` 연장 `1/1`**) → 대시 없이 제자리/반 보 `C1 → X2`(홈런 피니시 → `State.DOWNED`).
- **합격 조건:** 루트 6A `t_wall < t_down < t_otg` 순서 일치 및 총 데미지 `<= 28.0`(`COMBO_MAX_DAMAGE_NO_MP` 캡 작동 확인); 루트 6B 바운드 정점 수평 거리 `<= 1.60m`, 루트 정점 `0.85m <= y <= 1.46m`.

---

### `TC-07` 전용 지정기 `morph_agile_air_fin`(`V+XC`) 철권 7식 `screw` 스핀 · 두 다리 거상 슬라이드 · 대시 추격 실키 검증
- **검증 루트 (날렵이 × 3무기 + 3체형 피해자 `agile`/`balanced`/`heavy` 교차 검증):**
  1. `p.mp = 50.0` 세팅 → 근접 `D+X`(런처 적중) → `KEY_V`(1차 추격 점프) → `KEY_C`(`air_c` 1타) → `KEY_X + KEY_C` 동시 홀드(`morph_agile_air_fin` 전용 에어 스크류 적중 → **`SCREW!` 연장 `1/1` 발동!**).
  2. 피격자가 `"screw_spin"` 회전 비행 후 `"screw_slide"`로 착지 정지하면, 공격자 착지 후 **`KEY_RIGHT` 더블탭 전방 대시(`→→`)** 추격 → 지상 `C1 → C2 → X` 마무리 적중 → `State.DOWNED`.
- **합격 조건 (물리 · 스핀 · 실제 3D 본 월드 좌표 `QA-01`):**
  1. **전방 `2.0 ~ 3.0m` 수평 거리 게이트:** 3체형 피해자 모두 착지 슬라이드 정지 거리가 `1.95m <= screw_stop_dist <= 3.10m` 안에 안착(제자리 `C1`은 헛침, 대시 추격 필수 입증).
  2. **공중 코크스크류 회전(`"screw_spin"`):** 비행 중 몸통 롤 회전 누적량 `abs(roll_accum_rad) >= 4.5 rad`.
  3. **착지 직후 두 다리 하늘 거상 실제 본 좌표(`"screw_slide"`, `QA-01`):** `e.sd_rig._skeleton` 월드 좌표 기준 `left_foot_world_y >= 0.95m` **AND** `right_foot_world_y >= 0.95m` **AND** `head_world_y <= 0.45m` **AND** `minf(left_foot_world_y, right_foot_world_y) >= head_world_y + 0.55m` 만족!
  4. 대시 추격 `C1 → C2 → X` 무중단 연결 후 `State.DOWNED` 종료 및 미추격 대기(`45f`) 시 자동 `State.DOWNED` 전환 확인.

---

### `TC-08` 콤보 보정 3종 세트 (데미지 스케일링+상한 · 중력 스케일링 · 수평/구석 넉백 스케일링) 수치 검증
- **검증 항목:**
  1. **12단 데미지 스케일링 & 1콤보 데미지 하드캡:** 1~10타 적용 데미지 비율이 `COMBO_DAMAGE_PRORATION`(`1.00, 0.88, 0.76, 0.65, 0.55, 0.46, 0.38, 0.32, 0.27, 0.23`)과 `±0.03` 내 일치하며, 고화력 강타를 연속 주입해도 단일 무자원 콤보 총합이 **`<= 28.0` (`COMBO_MAX_DAMAGE_NO_MP`)**, 일반 MP 스킬 포함 시 **`<= 35.0` (`COMBO_MAX_DAMAGE_WITH_MP`)**에 도달하는 즉시 강제 피니시 다운(`_victim_ips_kd_forced == true`)됨을 assert.
  2. **중력 가속도 스케일링 단조 감소:** 동일 상향 속도(`kb_vert = 6.0`) 타격 시 체공 프레임이 **`air_frames(pre_ext_hit2) > air_frames(post_ext_hit1) > air_frames(post_ext_hit3)`** 순으로 엄격 단조 감소함을 assert.
  3. **수평 넉백 스케일링 & 구석 반작용 공격자 밀림:**
     - 필드 중앙에서 연장 후 1타(`p=0`) 대비 연장 후 3타(`p=2`)·4타(`p=3`)의 수평 이탈 변위가 엄격 단조 증가(`dx_p3 > dx_p2 > dx_p0`)하여 사거리(`2.4m`) 밖으로 밀려남을 assert.
     - 벽 구석(`x = +7.35`)에 밀착된 피해자에게 `h >= 5` 또는 `p >= 2` 근접 타격을 가했을 때 **공격자 자신의 `global_position.x`가 뒤쪽(`-X`)으로 `>= 0.45m` 역반동 밀림(`Corner Attacker Recoil`)**되어 후속 약손이 헛침을 assert!
  4. **콤보 시간 상한(`4.60s`):** 누적 피격 시간 `>= 4.60s` 도달 즉시 `_victim_ips_kd_forced == true` 강제 다운 및 기상 무적 `>= 0.65s` 부여 확인.

---

### `TC-09` 결정론적 코너 트랩 퍼즈 테스트 (2,400프레임 무한 콤보 `0건` 증명)
- **조건:** 고정 시드 `seed = 20261204`, `SKY_ARENA` 코너 벽 밀착, 피해자 `hp = 9999.0` *(PVE 보스가 아닌 PVP 파이터로 설정하되 데미지 상한과는 별도로 무제한 타수 시도를 보기 위해 매 기상 시 체력 복원 또는 높은 HP 유지)*, 공격자 `training_infinite_mp = true`, 4개 프로필(날렵이 검 / 평범이 글러브 / 뚱이 맨손 / 평범이 검 + MP 풀차지) × 각 `600f` (총 `2,400f`) 고속 키 퍼즈 주입.
- **합격 조건:** 단일 연속 비자유 구간(`STUNNED` + `DOWNED`) **`<= 390f (6.5s)`** 절대 불변, 콤보당 연장 횟수 `<= 1`, `NaN/Inf` `0건`, 모션 고착 `0건`.

---

### `TC-10` [신규 필수] 피격 MP 재생(`HIT_TAKEN_MP_GAIN = 3.5`) & 가드레일 미충족 시 `VV` 탈출 불가 검증
- **목적:** 피격 MP 재생 수치의 정확성과 공격자 손맛 보호 가드레일(MP 부족 · 1~2타 시동 구간 · `8.0s` 쿨다운 · 가드 시 `0 MP`)을 전수 검증한다.
- **서브 케이스:**
  1. **피격 MP 재생 & 가드 `0 MP` 검증:** `mp = 0.0` 피해자가 비가드 단타 8회 피격 시 매 타격 정확히 `+3.5 MP`씩 누적되어 8타 후 `mp == 28.0` 도달 확인; 반면 가드(`State.GUARD`) 상태에서 피격 시에는 `mp` 변화 `0.0` 유지 확인; 3연타 다단히트 1스윙 피격 시 서브틱 감쇠(`0.35×`) 및 단일 기술 상한(`<= 5.5 MP`) 준수 확인.
  2. **MP 부족(`mp = 27.5 < 28.0`) 시 `VV` 불가:** 공중 4히트 피격 중(`_victim_combo_hits == 4`) `mp = 27.5` 상태에서 `KEY_V` 2연타(`3f` 간격) 주입 → **탈출 불발(`state == State.STUNNED`, `mp == 27.5` 유지, `invincible_timer == 0.0`)** 확인!
  3. **최소 피격 가드레일(`_victim_combo_hits <= 2`, 미연장) 시 공중 `VV` 불가:** 피해자에게 미리 `mp = 80.0`을 주고 공격자가 뉴트럴 런처 `D+X`(`1타`) 및 `C1 → X`(`2타`)로 띄운 직후 피해자가 공중에서 `KEY_V` 2연타 입력 → **1~2타 시동 구간에서는 탈출 불발(`combo_escapes_used == 0`, 공격자 시동 100% 보호!)** 확인!
  4. **쿨다운(`8.0s`) 중 연속 `VV` 불가:** 피해자 `mp = 100.0` 상태에서 1회 공중 `VV` 탈출 성공(`mp == 72.0`, `_combo_escape_cd > 7.5`) 직후, `3.0초` 뒤 다시 공중 4타 피격 중 `VV` 입력 → **쿨다운 중이므로 2차 탈출 불발(`combo_escapes_used == 1`, `mp` 유지)** 확인!

---

### `TC-11` [신규 필수] 공중 피격 중 `VV` 백 덤블링 탈출 (`"air_escape"`) 실키 · 무적 · 본 포즈 · 낭떠러지 보호 검증
- **목적:** 대표단 지시 *"공중 피격 중 `VV`: 일정량 MP 소모 → 뒤로 백 덤블링 탈출 모션 + 짧은 무적 + 애니 기준 VFX"*를 실제 키 입력과 3D 본 월드 좌표로 검증한다.
- **실행 시나리오 (피격자 = `PlayerFighter` `p`, 공격자 = `EnemyAIFighter` 또는 스크립트 시퀀서 `atk`):**
  1. `p.mp = 40.0`, `_combo_escape_cd = 0.0`. 공격자가 `p`를 띄워 **3타째 공중 타격(`_victim_combo_hits == 3`, 히트스톱 `_hitstop_timer > 0.0` 진행 중인 프레임 포함!)**을 적중시킨 직후, `p`에게 실제 `InputEventKey(KEY_V)` 2연타(`3f` 간격)를 주입한다.
  2. 탈출 직후 `5f` 뒤에 공격자가 `p`의 위치로 추격 타격을 시도한다.
  3. 별도 서브 케이스로 스테이지 우측 낭떠러지 끝(`x = ArenaBuilder.ARENA_HALF_X - 0.9m`)을 등진 공중 피격 상태에서 `VV`를 발동한다.
- **합격 조건 (Assertions):**
  1. **자원 차감 & 히트스톱 즉시 해제:** 발동 즉시 `is_equal_approx(p.mp, 12.0)` (`40.0 - 28.0`), `p._hitstop_timer == 0.0`, `p.state == State.IDLE`, `p._combo_escape_cd >= 7.8`, `p._victim_combo_hits == 0`.
  2. **무적 프레임(`i-frames`) 작동:** 발동 직후 `p.invincible_timer >= 0.44` 이며, `5f` 뒤 공격자의 추격 타격이 **무적 판정으로 100% 무효화(`receive_hit() == false`, HP 감소 `0`)**됨!
  3. **후방 백 덤블링 물리 궤적:** 공격자 반대 방향으로 초기 수평 속도 `Vector2(p.velocity.x, p.velocity.z).length() >= 5.0` 및 상향 속도 `p.velocity.y >= 5.5`가 부여되어, 착지 시점 수평 이탈 거리가 **`2.0m <= escape_land_dist <= 3.3m`**에 안착함.
  4. **실제 3D 본 백 덤블링 역전 포즈 (`"escape_backflip"`, `QA-01`):** 탈출 후 `7~11f`(`progress ≈ 0.40~0.60` 공중 뒤집힘 구간)에서 `p.sd_rig._skeleton` 실제 월드 좌표를 읽어 **두 발이 머리보다 위로 뒤집히는 백 덤블링 회전(`minf(left_foot_world_y, right_foot_world_y) > head_world_y + 0.10m`)**이 발생하고, 착지 프레임에서는 정상 직립(`head_world_y > left_foot_world_y + 0.85m`)으로 복귀함을 assert!
  5. **낭떠러지 자살 방지 클램프:** 우측 끝(`ARENA_HALF_X - 0.9m`) 등진 상태 탈출 시 장외(`abs(x) > ARENA_HALF_X`)로 떨어지지 않고 내측 안전 지면 위에 100% 착지!

---

### `TC-12` [신규 필수] 지상 바운딩 중 `VV` 즉시 기상 (`"bound_escape"`) 및 무료 `UKEMI (+5 MP)` 완전 분리 검증
- **목적:** 대표단 지시 *"지상 바운딩 중 `VV`: MP 소모 → 즉시 기상 + 짧은 무적 (기존 `State.DOWNED` 무료 `UKEMI +5 MP`와 명확히 분리)"*를 검증한다.
- **실행 시나리오:**
  - **`TC-12A` (바운드 중 단타 `V` 입력 시 무료 낙법 불발 확인):** `p.mp = 40.0` 상태에서 공격자(평범이)가 `C1→C2→C3→C4`로 `p`에게 바닥 바운드(`"ground_bounce"`)를 발동시킨 직후 `KEY_V`를 **단 1회만** 탭한다 → `WAKEUP_ROLL`도 무료 `+5 MP`도 발동하지 않고(`p.state == State.STUNNED` 유지, `p.mp >= 40.0` — 피격 MP 재생분 외 `+5` 낙법 보너스 없음!) 바운드 상태가 유지됨을 확인!
  - **`TC-12B` (바운드 중 `VV` 2연타 입력 시 유료 즉시 기상 + 무적 + 즉각 역습):** 동일하게 평범이 `c4` 바닥 바운드가 터진 직후(`_bound_escape_window_timer > 0.0`), `p`(`mp = 40.0` 출발 + 4타 피격 재생 `+14.0 = 54.0 MP`)가 `KEY_V` 2연타(`3f` 간격)를 입력하고, 기상 직후 곧바로 `KEY_C`(`c1`) 반격을 내민다(동시에 공격자도 바운드 후속타 시도).
  - **`TC-12C` (`State.DOWNED` 무료 `UKEMI +5 MP` 보존 대조):** 바운드가 아닌 일반 하드 다운(`State.DOWNED`, `_ukemi_timer > 0.0`, `p.mp = 10.0 < 28.0`!) 상태에서 단타 `KEY_V` 1회 입력 시에는 MP가 28 미만이어도 기존대로 **무료 `State.WAKEUP_ROLL` + `invincible_timer >= 0.60s` + `+5.0 MP`(`p.mp == 15.0`)**가 정상 발동함을 대조 확인!
- **합격 조건 (Assertions):**
  1. `TC-12A`: 단타 `V`로는 바운드 탈출도 무료 낙법도 발동하지 않음.
  2. `TC-12B`: `VV` 입력 후 `<= 2프레임` 내 `p.state == State.IDLE` **AND** `p.is_on_floor() == true` (진짜 지상 즉시 기상!) **AND** `is_equal_approx(p.mp, pre_escape_mp - 28.0)` **AND** `p.invincible_timer >= 0.40` 확인; 공격자의 바운드 후속타는 무적으로 빗나가고 **기상한 `p`의 즉각 `c1` 반격이 공격자에게 실제 적중(`atk.hp < atk_hp0`)**함을 assert!
  3. `TC-12C`: `State.DOWNED` 무료 `UKEMI (+5 MP)` 완벽 보존.

---

### `TC-13` [신규 필수] 모바일 가상 패드(`MobileTouchPad`) `"v"` 버튼 2연타 `VV` 탈출 종단간 검증
- **목적:** 모바일 환경(`InputEventScreenTouch`)에서 가상 패드 점프(`"v"`) 버튼 2연타가 키보드 `VV`와 100% 동일하게 공중 백 덤블링 탈출 및 지상 바운딩 즉시 기상을 발동시키는지 검증한다.
- **실행 시나리오:**
  1. `main.hud.touch_pad.visible = true`, `main.hud.touch_pad._relayout()` 실행 후 `get_button_rects()["v"].get_center()`로 실제 `"v"` 버튼 중심 화면 좌표를 취득한다.
  2. **모바일 공중 `VV` 탈출 (`TC-13A`):** `p.mp = 40.0`, 공중 3타 피격 직후 `can_combo_escape_now() == true` 및 `"v"` 버튼 드로우 상태 정상 확인 → `InputEventScreenTouch(index=0, pressed=true, pos=v_center)` → `2f` → `pressed=false` → `2f` → `pressed=true` → `2f` → `pressed=false` 주입!
  3. **모바일 바운딩 `VV` 즉시 기상 (`TC-13B`):** `p.mp = 40.0`, 평범이 `c4` 바닥 바운드 직후 동일하게 `"v"` 버튼 `InputEventScreenTouch` 2연타 주입!
- **합격 조건:** `TC-13A`(공중 백 덤블링 탈출 `-28 MP` + 무적 `>= 0.44s` + 후방 `2.0~3.3m` 착지) 및 `TC-13B`(바운드 즉시 기상 `-28 MP` + `is_on_floor()` + 무적 `>= 0.40s`) 모두 키보드와 동일하게 `100% PASS`!

---

### `TC-14` [신규 필수] 양면 균형(Two-Sided Balance) 종합 실전 시나리오 검증
- **목적:** 대표단 지시 §4 *"① 공격자가 정석 연장 콤보를 방해 없이 완주할 때 쾌감·리턴이 충분한지 ② 피격자가 MP를 모아 1회 탈출한 뒤 반격/전투 지속이 가능한지"*를 한 라운드 연속 흐름(`HP 100`, `MP 0` 동일 출발)으로 증명한다.
- **연속 실전 시뮬레이션 (`Round Flow Simulation`):**
  1. **Phase 1 (공격자 무방해 1콤보 완주 쾌감 검증):** 양측 `HP = 100.0, MP = 0.0` 출발 → 공격자(날렵이 또는 평범이)가 정석 연장 콤보 1회를 완주하고 피격자는 다운 순간 무료 단타 `V` `UKEMI (+5 MP)`로 기상한다.
     - 검증: 공격자 1콤보 데미지가 비연장 4타 콤보(`base_4hit_dmg`) 대비 **`>= base_4hit_dmg * 1.32`** (최소 `+32%` 이상 확실한 연장 리턴!) 이면서 **`<= 28.0`** 상한 이내이고, 피격자는 **`HP >= 72.0`** 생존 및 **`MP >= 28.0`**(탈출 1회분 완충!)을 확보함!
  2. **Phase 2 (피격자 전략적 `VV` 탈출 → 역습 성공 검증):** 기상 무적 종료 후 공격자가 2번째 콤보를 시동해 3타째 공중 연계(또는 `c4` 바운드)에 진입한 순간, 모아 둔 `>= 28.0 MP`를 보유한 피격자가 **`VV` 능동 탈출**을 발동해 공격자의 후속타를 무적으로 흘리고 대시/평타(`C1 → C2 → X`) **역습 콤보를 공격자에게 적중**시킨다!
     - 검증: 2번째 콤보 피해량이 `<= 9.5 dmg` 선에서 조기 차단되고, 피격자의 남은 체력이 **`HP >= 62.0`**(충분한 전투 지속 체력!)으로 유지되며, **피격자의 역습 타격이 공격자에게 실제 데미지(`attacker_hp_loss >= 8.0`)를 입혀 공방 턴이 역전됨**을 assert!

---

## 3. `tests/verify_balance_metrics.gd` (`Pillar 10`) 확장 명세

기존 9개 Pillar(`pillar1` ~ `pillar9`)는 100% 그대로 보존하고, 파일 말미(`pillar9` 직후)에 **`pillar10_defender_agency_mp_escape_and_3way_scaling`** 블록을 추가하여 밸런스 관문에서도 상시 교차 검증한다:
1. `FighterBase.HIT_TAKEN_MP_GAIN == 3.5`, `GUARD_TAKEN_MP_GAIN == 0.0`, `COMBO_ESCAPE_MP_COST == 28.0`, `COMBO_ESCAPE_COOLDOWN == 8.0`, `COMBO_ESCAPE_MIN_HITS == 3`, `COMBO_MAX_DAMAGE_NO_MP == 28.0` 상수 계약 검증.
2. 3체형 정석 연장 콤보 완주 데미지가 전원 `16.0 ~ 28.0` 목표 대역 내에 수렴하며, 1콤보 피격(+낙법) 시 피격자 MP가 `>= 22.5 ~ 29.5 MP` 대역으로 재생되는지 검증.
3. 데미지(12단 감쇠) · 중력(연장 후 체공 단조 감소) · 넉백(연장 후 수평 밀림 증가 + 구석 역반동) 3종 스케일링 및 `VV` 탈출 후 잔여 HP `>= 60%` 유지 검증.

---

## 4. 시각 검수 게이트 연동 규격 (`Forward+` 연속 프레임 5종 & 납품 보고서용 비교 영상)

> 헤드리스 `EXIT=0` 통과는 수치·논리 검증 완료일 뿐 시각 검수 완료를 대체하지 않는다(`COMBAT_MOTION_HIT_REACTION_REVIEW.md` §6-C). 밤샘 구현(`#1`·`#7`) 및 실전검수·녹화(`#17`·`#15`) 워커는 저장소 외부(`C:\dev\emped_videos\combo_extension\`)에 아래 산출물을 생성하고 `read_file`로 직접 육안 판정한다.

1. **`Forward+` 60fps 연속 프레임 필름스트립 5종 (측면 + 실제 쿼터뷰 카메라):**
   - **시트 1:** 날렵이 `V` 공중 재점프 캔슬 (`air_c3` 접촉 → `V` 캔슬 ±3f → `air_c_ext2` 슬램 착지).
   - **시트 2:** 평범이 대표 바운드기 `c4` 발앞(`1.0~1.5m`) 저공 바운드 (`3f` 바닥 압축 → 두 다리 들린 무릎~허리 리바운드 → 반 보 `C1`).
   - **시트 3:** 뚱이 대표 벽꽝기 `x2` (`0.18s` 벽 접착 → 정면 무너짐 → `C3` 다운 → `X1` OTG) & 필드 `x1` 바운드.
   - **시트 4:** 전용 지정기 `V+XC` 철권 7식 `screw` (`"screw_spin"` 수평 코크스크류 → `"screw_slide"` 두 다리 `80°~88°` 하늘 거상 슬라이드 → 대시 추격).
   - **시트 5 [신규 필수]: 피격자 `VV` 능동 탈출 2종 연속 프레임:**
     - 상단 행: **공중 피격 중 `VV` 백 덤블링 탈출 (`"escape_backflip"`)** — 피격 히트스톱 순간 → `VV` 발동 1~2f 임팩트 프레임 & 2중 먹선 스미어 아크(뿌연 글로우 0건!) → 공중 후방 `360°` 백 덤블링 역전 포즈 → `2.5m` 후방 안전 착지.
     - 하단 행: **지상 바운딩 중 `VV` 즉시 기상 (`"escape_tech_stand"`)** — `c4` 바운드 접지 순간 → `VV` 탄력 킵업 즉시 기상 & 셀 흙먼지 → 무적 프레임으로 공격자 후속타 흘리며 즉시 `C1` 역습 적중!
2. **`07:30` 메인 납품 보고서 필수 수록 비교 영상 3종 (`C:\dev\emped_videos\combo_extension\`, 각 `720p 60fps`, `≤ 3MB`):**
   - **`compare_attacker_combo_vs_defender_vv_counter.mp4` [대표단 지시 `1323` §5 최우선 필수!]:**
     - 좌측(또는 전반부): **공격자 무방해 정석 연장 콤보 완주** (시원한 연장 타격감 + 적정 데미지 `~22 dmg` 후 깔끔한 다운)
     - 우측(또는 후반부): **피격자 MP 축적 후 `VV` 능동 탈출(공중 백 덤블링 & 바운드 즉시 기상) → 즉시 역습 콤보 반격!**
   - `compare_agile_v_cancel_vs_ragna.mp4`: 로사 라그나 레퍼런스 vs EMPED 날렵이 10단 입력 실플레이.
   - `compare_bound_screw_vs_tekken.mp4`: 철권 6 바운드(`c4`/`x1`) · 철권 7 스크류(`V+XC` 두 다리 거상 슬라이드) 대조 실플레이.
