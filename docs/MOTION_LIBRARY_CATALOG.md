# BioForge × HeroCraft 3D Motion Library Catalog (`581` Clips · 100% Commercial-Legal)

> **담당:** BioForge 스튜디오 `#4/#7 3D 아바타·모션·리깅팀` + `#1/#6 전투·VFX팀` + `[AX-SCOUT]` (`Wave 3.3C` `0824_P0` + `0837` 본선 통합 완료)  
> **상위 정본 마스터:** [`docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md`](art/ULTRA_SYNC_CHARACTER_PIPELINE.md) · [`docs/ax/AX_SKILL_SCOUT_CATALOG.md`](ax/AX_SKILL_SCOUT_CATALOG.md)  
> **생성 파이프라인:** [`tools/import_mixamo_mocap.py`](../tools/import_mixamo_mocap.py) (Blender 5.3 CLI **292클립**) · [`tools/retarget_cc0_motions.py`](../tools/retarget_cc0_motions.py) (KayKit 90 + CMU 65 + External CC0/ACCAD 45 = **200클립**)  
> **리타겟 라이브러리:** [`emped_kaykit_cc0.tres`](../assets/models/animations/emped_kaykit_cc0.tres) · [`emped_cmu_martial.tres`](../assets/models/animations/emped_cmu_martial.tres) · [`emped_external_cc0_combat.tres`](../assets/models/animations/emped_external_cc0_combat.tres)  
> **기계식 매니페스트 & 본맵:** [`assets/models/animations/mixamo/mixamo_manifest.json`](../assets/models/animations/mixamo/mixamo_manifest.json) · [`bonemap_def_humanoid.tres`](../assets/models/animations/mixamo/bonemap_def_humanoid.tres) · [`bonemap_jbip_humanoid.tres`](../assets/models/animations/mixamo/bonemap_jbip_humanoid.tres)  
> **런타임 로더 / 조립기:** [`scripts/rig/motion_library_loader.gd`](../scripts/rig/motion_library_loader.gd) · [`scripts/rig/modular_avatar_assembler.gd`](../scripts/rig/modular_avatar_assembler.gd) · [`scripts/rig/combat_motion_choreographer.gd`](../scripts/rig/combat_motion_choreographer.gd) · [`scripts/sd_character_rig.gd`](../scripts/sd_character_rig.gd)  
> **자동 QA 스위트:** [`tests/verify_motion_library.gd`](../tests/verify_motion_library.gd) · [`tests/verify_modular_avatar.gd`](../tests/verify_modular_avatar.gd) · [`tests/verify_host_guest_visual_motion.gd`](../tests/verify_host_guest_visual_motion.gd)

---

## 1. 상업화 라이선스 감사 및 전체 모션 자산 총괄 (`581`종 = `292 Mixamo + 65 CMU + 45 External CC0/ACCAD + 90 KayKit + 89 UAL`)

| 라이브러리 네임스페이스 | 소스 / 팩 구성 | 리소스 경로 | 클립 수 | 라이선스 (상업적 이용) | 용량 |
| :--- | :--- | :--- | :---: | :--- | :---: |
| **`mixamo/*`** | Mixamo 공식 핵심 격투·피격·대기·회피 단품 **33종** (`1차 15 + 2차 18`) | `assets/models/animations/mixamo/mixamo_core_combat.glb` | **33** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.69 MB` |
| **`mixamo_capoeira/*`** | Mixamo `Capoeira Pack` (발차기·회전·아크로바틱) | `assets/models/animations/mixamo/mixamo_capoeira.glb` | **39** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `4.24 MB` |
| **`mixamo_pro_melee_axe/*`** | Mixamo `Pro Melee Axe Pack` (맨손·중무기 난투) | `assets/models/animations/mixamo/mixamo_pro_melee_axe.glb` | **47** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `3.86 MB` |
| **`mixamo_action_adventure/*`** | Mixamo `Action Adventure Pack` *(원본 ZIP 23파일 중 `X Bot.fbx` 제거 22모션)* | `assets/models/animations/mixamo/mixamo_action_adventure.glb` | **22** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `1.56 MB` |
| **`mixamo_great_sword/*`** | Mixamo `Great Sword Pack` (대검·양손 베기) | `assets/models/animations/mixamo/mixamo_great_sword.glb` | **51** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.97 MB` |
| **`mixamo_pro_sword_shield/*`** | Mixamo `Pro Sword and Shield Pack` (검방·발도) | `assets/models/animations/mixamo/mixamo_pro_sword_shield.glb` | **51** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.82 MB` |
| **`mixamo_sword_shield/*`** | Mixamo `Sword and Shield Pack` (표준 한손검) | `assets/models/animations/mixamo/mixamo_sword_shield.glb` | **49** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.73 MB` |
| **`(base)`** | Quaternius Universal Animation Library (`UAL1`) | `assets/models/base_fighter.glb` | **46** | **CC0-1.0** (Public Domain · 상업 OK) | 내장 |
| **`ual2/*`** | Quaternius Universal Animation Library 2 (`UAL2`) | `assets/models/animations/combat_ual2.glb` | **43** | **CC0-1.0** (Public Domain · 상업 OK) | `7.64 MB` |
| **`kk/*`** | KayKit Character Animations (`sketchpunklabs/kaykit_char`) | `assets/models/animations/emped_kaykit_cc0.tres` | **90** | **CC0-1.0** (Public Domain · 상업 OK) | `2.64 MB` |
| **`cmu/*`** | CMU Graphics Lab Mocap BVH (`una-dinosauria/cmu-mocap` · **30→65 확충**) | `assets/models/animations/emped_cmu_martial.tres` | **65** | **CMU Public Free License** (Tier B 상업 무제한 허용) | `2.45 MB` |
| **`ext/*`** | **Mesh2Motion Human (`27`종) + OSU ACCAD Vicon (`18`종)** | `assets/models/animations/emped_external_cc0_combat.tres` | **45** | **`CC0-1.0` (`m2m_*`) + `CC BY 3.0` (`accad_*`)** | `1.80 MB` |
| **총계** | **메쉬 0% 제거 경량 번들 + In-Place `max_xz_drift == 0.0000m` 정규화** | — | **581** | **비상업(`NC`) · 립 에셋 · 외부 IP 잔재 `0`건** | — |

> **저작자 크레딧 고지 (`CC BY 3.0` 준수):** `emped_external_cc0_combat.tres` 내 `accad_*` 18종 클립은 **Motion data courtesy of Open Motion Project by ACCAD, The Ohio State University (`CC BY 3.0`)** 출처입니다.

---

## 2. `W33C-MELEE-SYNC` 본선 런타임 직결 테이블 (`0824_P0` + `0837` 2차 18종 100% 연결 완료)

### 2.1 양대 스켈레톤 (`DEF-*` & 모듈형 아바타 v3 남성/여성) 자동 마운트 규격
- **`SDCharacterRig._configure_animation_player()` (`DEF-*` 기본 리그) & `ModularAvatarAssembler._mount_fighter_rig_animation_libraries()` (`남성 v3 평범이/뚱이` · `여성 v3.1 날렵이`) 양쪽 모두 동시 마운트 완료:**
  - `"mixamo/<clip>"` ← `mixamo_core_combat.glb` (**33종 전수**, `Fighting_Idle` · `Bouncing_Fight_Idle` `LOOP_LINEAR`)
  - `"mixamo_action_adventure/<clip>"` ← `mixamo_action_adventure.glb` (**22종 전수**)
  - `"mixamo_capoeira/<clip>"` ← `mixamo_capoeira.glb` (**39종 전수**)
  - `"cmu/<clip>"` ← `emped_cmu_martial.tres` (**65종 전수**)
  - `"ext/<clip>"` ← `emped_external_cc0_combat.tres` (**45종 전수**)
  - `"kk/<clip>"` ← `emped_kaykit_cc0.tres` (**90종**) · `"ual2/<clip>"` + `(base)` (**89종**)

### 2.2 전투 대기 · 기동 · 회피 · 기상 1:1 실모캡 바인딩 (`0824_P0` §2-③ + `0837` §2)

| 인게임 상태 | 본선 직결 1순위 클립 키 | 프레임 / 길이 / 루프 | 체형별 분기 및 보조 클립 키 |
| :--- | :--- | :---: | :--- |
| **`Idle` (`평범이` / `뚱이` 전투 대기)** | **`mixamo/Fighting_Idle`** | `100f` / `3.300s` / `LOOP` | `mixamo_action_adventure/idle_2` (`9.900s`), `ext/m2m_fighting_stance` (`1.625s`) |
| **`Idle` (`날렵이` 리듬 전투 대기)** | **`mixamo/Bouncing_Fight_Idle`** | `90f` / `2.967s` / `LOOP` | `mixamo/Fighting_Idle` (`3.300s` `LOOP`) |
| **`Walk` (걷기)** | **`mixamo_action_adventure/walking`** | `32f` / `1.033s` / `LOOP` | `mixamo_action_adventure/running` (`0.700s` `LOOP`) |
| **`Run / Forward Dash` (달리기·전진대시)** | **`mixamo_action_adventure/running`** | `22f` / `0.700s` / `LOOP` | 대시 급정지 브레이크(`BRAKE`): **`mixamo_action_adventure/run_to_stop`** (`27f` / `0.867s`) |
| **`Backdash / Evade` (백대시·회피)** | **`mixamo/Dodging_Back`** | `81f` / `2.667s` / `NONE` | `mixamo_action_adventure/falling_to_roll` (`1.467s`) |
| **`Jump` / `Fall` / `Land`** | **`jumping_up`** → **`falling_idle`** → **`hard_landing`** | `8f` / `22f` / `61f` | 모두 `mixamo_action_adventure/*` 실모캡 체인 |
| **`Wakeup Roll / Kip-Up` (기상·낙법)** | `날렵이`: **`mixamo/Kip_Up`** (`2.033s`) | `62f` / `2.033s` / `NONE` | `평범이`/`뚱이`: **`mixamo_action_adventure/falling_to_roll`** (`1.467s`) / **`mixamo/Getting_Up`** (`8.333s`) |

### 2.3 종이인형 피격 완전 대체 — `hit_kind` 전수 1:1 실모캡 바인딩 (`0824_P0` §2-② + `0837` §1)
> 구형 `body_pivot` 통짜 90° 회전(`0.00 rad`) 및 `#FFFFFF` 백색 종이인형 플래시를 영구 차단하고(`trigger_hit_flash <= 0.055s`, `flash_amount <= 0.25`), 아래 `0837` 신규 실모캡 클립으로 1:1 직결했습니다.

| `hit_kind` 분류 | 본선 직결 1순위 실모캡 클립 키 | 2순위 / 폴백 실모캡 클립 키 | 핵심 포즈 및 인과관계 검증 (`max_xz_drift == 0.0`) |
| :--- | :--- | :--- | :--- |
| **`light` (상단/안면 약피격)** | **`mixamo/Head_Hit`** (`1.433s`) | `Hit_Head`, `Hit_Chest` | 안면 잽/크로스 적중 시 고개·상체 자연스러운 젖혀짐 (`0%` `body_pivot` 기울임) |
| **`body_crumple` (복부/니킥 접힘)** | **`mixamo/Kidney_Hit`** (`1.133s`) | **`mixamo/Stomach_Hit`** (`1.200s`), `mixamo/Hit_To_Body` | 바디잽·니킥 적중 시 옆구리/복부를 감싸며 무릎 굴곡(`maxKnee = 1.10 rad`)과 함께 상체 접힘 |
| **`low_stagger` (하단 경직)** | **`mixamo/Stomach_Hit`** (`1.200s`) | `mixamo/Kidney_Hit` (`1.133s`) | 하단 킥 적중 시 즉각 하체·복부 움츠림 |
| **`heavy` (몸통 강경직)** | **`mixamo/Standing_React_Large_From_Front`** (`1.367s`) | **`mixamo/Hit_To_Body`** (`1.333s`) | 무무기 정면 대형 피격 반동 실모캡 |
| **`kneel` (무릎 꿇기 그로기)** | **`mixamo/Standing_React_Large_From_Front`** (`1.367s`) + `LEG_KNEEL` 접지 | **`mixamo/Hit_To_Body`** (`1.333s`) | 무무기 상체 실모캡 반동 + 오른무릎 실바닥 접지(`rk_y <= 0.12m`, `dHips >= 0.26m`) 및 공중 오발동 `0%` |
| **`launch` & `air_hit` (띄우기·공중 피격)** | **`mixamo/Receive_Uppercut_To_The_Face`** (`1.233s`) | `mixamo_action_adventure/falling_idle` (`0.700s`) | 어퍼컷/런처 및 공중 추가타 적중 시 턱·상체가 들리는 실모캡 공중 피격 |
| **`ground_bounce` (바운드/하단 넘어짐)** | **`mixamo/Sweep_Fall`** (`2.500s`) | `mixamo_action_adventure/hard_landing` (`2.000s`) | 샤파 지라토리아·바운드기 적중 시 실모캡 하단 넘어짐·바운드 (`hips_y: 0.959 → 0.140m`) |
| **`knockback` (강넉백 날아가기)** | **`mixamo/Flying_Back_Death`** (`3.033s`) | `mixamo/Knocked_Down` (`2.800s`) | 훅 피니시·드롭킥 적중 시 공중 후방 비행 후 착지 (`hips_y: 1.151 → 0.140m`) |
| **`downed` (다운 누움 & 변주)** | **`mixamo/Knocked_Down`** (`2.800s`) / **`mixamo/Falling_Back_Death`** (`2.600s`) | `mixamo/Getting_Up` (`8.333s`) / `mixamo/Kip_Up` (`2.033s`) | 홀짝 피격 시퀀스 교차 다운 변주 + 기상 프레임 정합 완료 |

### 2.4 `0837` 2차 신규 육탄 공격·잡기 8종 + CMU/ACCAD 3체형 실전 무브셋 매핑

| 신규 모캡 클립 | 스타일 키 (`CombatMotionChoreographer`) | 본선 탑재 체형 · 무기 · 슬롯 (`body_morph_data.gd`) | 임팩트 정점 (`impact_progress` / `u_peak`) |
| :--- | :--- | :--- | :---: |
| **`mixamo/Elbow_Punch`** (`1.733s`) | `mixamo_elbow_punch` | `날렵이` × `복싱 글러브` **`C2` (스피드 엘보 스매시)** | `0.36` (`u = 0.44`, 오른팔꿈치 `1.19m`) |
| **`mixamo/Body_Jab_Cross`** (`2.100s`) | `mixamo_body_jab_cross` | `평범이` × `복싱 글러브` **`C2` (바디 잽 라이트 크로스 -> `body_crumple`)** | `0.38` (`u = 0.28~0.32`, 복부 크로스) |
| **`mixamo/Side_Kick`** (`2.000s`) | `mixamo_side_kick` | `날렵이`·`평범이` × `복싱 글러브` **`X1` (사이드 킥 그로기 -> `kneel`)** | `0.36` (`u = 0.35`, 오른발 `1.26m`) |
| **`mixamo/Kicking`** (`3.400s`) | `mixamo_spinning_back_kick` | `날렵이` × `복싱 글러브` **`C3` (질풍 스피닝 백킥 다운 피니시)** | `0.36` (`u = 0.55`, 전진 뒤돌려차기 `1.24m`) |
| **`mixamo/Drop_Kick`** (`2.900s`) | `mixamo_drop_kick` | `평범이` × `맨손/글러브` **`D+X` (대시 드롭 킥 가드브레이크)** | `0.36` (`u = 0.48`, 도약 양발 드롭킥 `1.46m`) |
| **`mixamo/Hurricane_Kick`** (`1.833s`) | `mixamo_hurricane_kick` | `날렵이` × `맨손/글러브` **`V+C` (`air_c` / `air_c1` 공중 허리케인 킥)** | `0.24` (`u = 0.75`, 회전 공중 발차기) |
| **`mixamo/Knee_Jabs_To_Uppercut`** (`5.667s`) | `mixamo_knee_jabs_uppercut` | `평범이` **`Z+XC` (`morph_bal_slam` 니잽 투 어퍼컷 피니시)** | 멀티히트 (`u = 0.19~0.29`, 니킥→어퍼컷 `1.46m`) |
| **`mixamo/Shoulder_Throw_Aggressor`** (`6.667s`) | `mixamo_shoulder_throw` | `뚱이` **`XC` 커맨드 잡기(`jw_heavy_cmd_grab`) · `C→X`(`cx_branch`) · `THROW`** | `0.36` (`u = 0.46~0.63`, 업어치기 패대기) |
| **`cmu/tkd_jump_spin_kick`** | `mocap_tkd_jump_spin_kick` | `날렵이` **`V+XC` (`morph_agile_air_fin` 에어 태권 스크류 스핀)** | CMU 태권도 실모캡 공중 회전킥 |
| **`ext/accad_axe_kick`** | `mocap_accad_axe_kick` | `평범이` **`Z+C` (`morph_bal_kick` 크림슨 도끼차기)** | OSU ACCAD Vicon 도끼발 내려찍기 |
| **`ext/accad_body_hook_left`** | `mocap_accad_body_hook` | `뚱이` × `복싱 글러브` **`C2` (헤비 무꿇 보디 훅)** | OSU ACCAD Vicon 왼손 리버 바디훅 |

---

## 3. 핵심 33종 개별 전투·피격·대기·회피 모캡 정밀 프레임 명세 (`mixamo_core_combat.glb`)

> 전 클립 `30 fps` · `52/52` 본 매핑(`53` 트랙: `DEF-hips` 위치 1 + 전신·5손가락 회전 52) · Godot 4.7.2 헤드리스 재생 및 `XZ` 드리프트 `0.0000m` 검증 완료.

| 애니메이션 이름 (`clip_name`) | 원본 FBX | 프레임 (`@30fps`) | 길이 (`초`) | 주 타격/동작 부위 | 피크 프레임 (`0-idx`) | 피크 시각 (`초`) | 전방 도달 `+Z` (`m`) | 타격 높이 `Y` (`m`) | `Hips Y` 범위 (`m`) | 제거된 드리프트 | 검증 |
| :--- | :--- | :---: | :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Lead_Jab`** | `Lead Jab.fbx` | `55f` | **`1.800s`** | `left_hand` (`DEF-hand.L`) | **Frame `15`** | **`0.500s`** | `0.826m` | `0.873m` | `0.658 ~ 0.833` | `0.500m → 0` | `PASS` |
| **`Cross_Punch`** | `Cross Punch.fbx` | `61f` | **`2.000s`** | `right_hand` (`DEF-hand.R`) | **Frame `34`** | **`1.133s`** | `0.839m` | `1.384m` | `0.754 ~ 0.859` | `0.142m → 0` | `PASS` |
| **`Hook_Punch`** | `Hook Punch.fbx` | `66f` | **`2.167s`** | `right_hand` (`DEF-hand.R`) | **Frame `34`** | **`1.133s`** | `0.754m` | `1.290m` | `0.729 ~ 0.870` | `0.188m → 0` | `PASS` |
| **`Uppercut`** | `Uppercut.fbx` | `41f` | **`1.333s`** | `left_hand` (`DEF-hand.L`) | **Frame `14`** | **`0.467s`** | `0.637m` | `1.247m` | `0.733 ~ 0.894` | `0.102m → 0` | `PASS` |
| **`Roundhouse_Kick`** | `Roundhouse Kick.fbx` | `76f` | **`2.500s`** | `right_foot` (`DEF-foot.R`) | **Frame `32`** | **`1.067s`** | `0.841m` | `1.296m` | `0.773 ~ 1.003` | `0.645m → 0` | `PASS` |
| **`Mma_Kick`** | `Mma Kick.fbx` | `49f` | **`1.600s`** | `right_foot` (`DEF-foot.R`) | **Frame `20`** | **`0.667s`** | `0.896m` | `1.119m` | `0.811 ~ 0.982` | `0.426m → 0` | `PASS` |
| **`Flying_Kick`** | `Flying Kick.fbx` | `46f` | **`1.500s`** | `left_foot` (`DEF-foot.L`) | **Frame `11`** | **`0.367s`** | `0.896m` | `1.429m` | `0.700 ~ 1.375` | `2.197m → 0` | `PASS` |
| **`Chapa_Giratoria_2`** | `Chapa Giratoria 2.fbx` | `72f` | **`2.367s`** | `right_foot` (`DEF-foot.R`) | **Frame `54`** | **`1.800s`** | `0.827m` | `1.185m` | `0.673 ~ 0.960` | `1.486m → 0` | `PASS` |
| **`Mutant_Swiping`** | `Mutant Swiping.fbx` | `81f` | **`2.667s`** | `left_hand` (`DEF-hand.L`) | **Frame `39`** | **`1.300s`** | `0.794m` | `1.209m` | `0.627 ~ 0.852` | `0.727m → 0` | `PASS` |
| **`Center_Block`** | `Center Block.fbx` | `49f` | **`1.600s`** | 양팔 전면 가드 (`L/R Forearm`) | **Frame `35`** | **`1.167s`** | `0.561m` | `1.211m` | `0.755 ~ 0.822` | `0.105m → 0` | `PASS` |
| **`Hit_To_Body`** | `Hit To Body.fbx` | `41f` | **`1.333s`** | 몸통 피격 경직 | **Frame `15`** | **`0.500s`** | `0.612m` | `0.852m` | `0.743 ~ 0.866` | `0.183m → 0` | `PASS` |
| **`Head_Hit`** | `Head Hit.fbx` | `44f` | **`1.433s`** | 안면/상단 피격 젖혀짐 | **Frame `22`** | **`0.733s`** | `0.499m` | `1.118m` | `0.746 ~ 0.850` | `0.133m → 0` | `PASS` |
| **`Stomach_Hit`** | `Stomach Hit.fbx` | `37f` | **`1.200s`** | 복부 가격 숙여짐 경직 | **Frame `5`** | **`0.167s`** | `0.498m` | `1.160m` | `0.765 ~ 0.805` | `0.112m → 0` | `PASS` |
| **`Knocked_Down`** | `Knocked Down.fbx` | `85f` | **`2.800s`** | 후방 피격 다운 착지 | **Frame `31`** | **`1.033s`** | `0.804m` | `0.469m` | `0.140 ~ 0.882` | `1.857m → 0` | `PASS` |
| **`Getting_Up`** | `Getting Up.fbx` | `251f` | **`8.333s`** | 바닥 기상 복귀 | **Frame `158`** | **`5.267s`** | `0.802m` | `0.182m` | `0.140 ~ 0.804` | `0.752m → 0` | `PASS` |
| **`Fighting_Idle`** *(2차)* | `Fighting Idle.fbx` | `100f` | **`3.300s`** | `평범이`·`뚱이` 격투 대기 (`LOOP`) | — | — | `0.440m` | `1.460m` | `0.840 ~ 0.937` | `0.000m` | `PASS` |
| **`Bouncing_Fight_Idle`** *(2차)* | `Bouncing Fight Idle.fbx` | `90f` | **`2.967s`** | `날렵이` 리듬 격투 대기 (`LOOP`) | — | — | `0.360m` | `1.270m` | `0.806 ~ 0.833` | `0.000m` | `PASS` |
| **`Dodging_Back`** *(2차)* | `Dodging Back.fbx` | `81f` | **`2.667s`** | 백대시 / 후방 회피 | **Frame `28`** | **`0.933s`** | `0.700m` | `1.420m` | `0.702 ~ 0.943` | `1.320m → 0` | `PASS` |
| **`Kip_Up`** *(2차)* | `Kip Up.fbx` | `62f` | **`2.033s`** | `날렵이` 탄성 기상 (`WAKEUP_ROLL`) | **Frame `51`** | **`1.700s`** | `0.600m` | `0.910m` | `0.140 ~ 0.756` | `0.420m → 0` | `PASS` |
| **`Sweep_Fall`** *(2차)* | `Sweep Fall.fbx` | `76f` | **`2.500s`** | `ground_bounce` 하단 넘어짐 | **Frame `33`** | **`1.100s`** | `0.805m` | `1.002m` | `0.140 ~ 0.959` | `0.759m → 0` | `PASS` |
| **`Flying_Back_Death`** *(2차)* | `Flying Back Death.fbx` | `92f` | **`3.033s`** | `knockback` 강넉백 비행 착지 | **Frame `16`** | **`0.533s`** | `0.790m` | `1.250m` | `0.140 ~ 1.151` | `2.450m → 0` | `PASS` |
| **`Falling_Back_Death`** *(2차)* | `Falling Back Death.fbx` | `79f` | **`2.600s`** | `downed` 후방 쓰러짐 변주 | **Frame `28`** | **`0.933s`** | `0.650m` | `1.130m` | `0.140 ~ 0.780` | `1.180m → 0` | `PASS` |
| **`Receive_Uppercut_To_The_Face`** *(2차)* | `Receive Uppercut To The Face.fbx` | `38f` | **`1.233s`** | `launch` / `air_hit` 띄우기 피격 | **Frame `21`** | **`0.700s`** | `0.405m` | `1.136m` | `0.799 ~ 0.821` | `0.090m → 0` | `PASS` |
| **`Kidney_Hit`** *(2차)* | `Kidney Hit.fbx` | `35f` | **`1.133s`** | `body_crumple` 복부·옆구리 꺾임 | **Frame `25`** | **`0.833s`** | `0.400m` | `1.250m` | `0.761 ~ 0.831` | `0.110m → 0` | `PASS` |
| **`Standing_React_Large_From_Front`** *(2차)* | `Standing React Large From Front.fbx` | `42f` | **`1.367s`** | `heavy` / `kneel` 무무기 강경직 | **Frame `21`** | **`0.700s`** | `0.704m` | `0.996m` | `0.770 ~ 0.848` | `1.133m → 0` | `PASS` |
| **`Elbow_Punch`** *(2차)* | `Elbow Punch.fbx` | `53f` | **`1.733s`** | `right_hand` 엘보 스매시 | **Frame `12`** | **`0.400s`** | `0.440m` | `1.190m` | `0.691 ~ 0.874` | `0.380m → 0` | `PASS` |
| **`Body_Jab_Cross`** *(2차)* | `Body Jab Cross.fbx` | `64f` | **`2.100s`** | `left/right_hand` 복부 잽-크로스 | **Frame `13`** | **`0.433s`** | `0.690m` | `1.120m` | `0.686 ~ 0.801` | `0.340m → 0` | `PASS` |
| **`Side_Kick`** *(2차)* | `Side Kick.fbx` | `61f` | **`2.000s`** | `right_foot` 정통 옆차기 | **Frame `21`** | **`0.700s`** | `0.769m` | `1.258m` | `0.701 ~ 0.981` | `0.508m → 0` | `PASS` |
| **`Kicking`** *(2차)* | `Kicking.fbx` | `103f` | **`3.400s`** | `right_foot` 전진 스피닝 백킥 | **Frame `56`** | **`1.867s`** | `0.742m` | `1.244m` | `0.577 ~ 1.234` | `1.420m → 0` | `PASS` |
| **`Drop_Kick`** *(2차)* | `Drop Kick.fbx` | `88f` | **`2.900s`** | `right_foot` 도약 드롭킥 | **Frame `42`** | **`1.400s`** | `0.510m` | `1.120m` | `0.481 ~ 1.465` | `1.950m → 0` | `PASS` |
| **`Hurricane_Kick`** *(2차)* | `Hurricane Kick.fbx` | `56f` | **`1.833s`** | `left_foot` 공중 회전 허리케인 킥 | **Frame `41`** | **`1.367s`** | `0.910m` | `0.960m` | `0.957 ~ 0.957` | `0.640m → 0` | `PASS` |
| **`Knee_Jabs_To_Uppercut`** *(2차)* | `Knee Jabs To Uppercut.fbx` | `171f` | **`5.667s`** | `left_hand` 니킥 연타 → 어퍼컷 | **Frame `32`** | **`1.067s`** | `0.700m` | `1.456m` | `0.663 ~ 0.918` | `0.780m → 0` | `PASS` |
| **`Shoulder_Throw_Aggressor`** *(2차)* | `Shoulder Throw, Aggressor.fbx` | `201f` | **`6.667s`** | `right_hand` 뚱이 커맨드 업어치기 | **Frame `91`** | **`3.033s`** | `0.861m` | `1.354m` | `0.550 ~ 1.036` | `4.760m → 0` | `PASS` |

---

## 4. `Capoeira Pack` 39종 격투·발차기·회피 전수 명세 (`mixamo_capoeira.glb`)

| 애니메이션 이름 (`clip_name`) | 프레임 | 길이 (`초`) | 루프 | 피크 프레임 (`시각`) | 도달 `+Z` / 높이 `Y` | 분류 및 추천 전투 용도 |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`armada`** | `50f` | `1.633s` | `NONE` | `f19` (`0.633s`) | `0.790m` / `1.353m` | 스탠딩 회전 뒤돌려차기 (`X1` / `X2` 발차기) |
| **`armada_to_esquiva`** | `123f` | `4.067s` | `NONE` | `f118` (`3.933s`) | `0.865m` / `1.181m` | 회전 발차기 후 낮은 회피 자세 연계 |
| **`bencao`** | `42f` | `1.367s` | `NONE` | `f8` (`0.267s`) | `0.851m` / `1.385m` | 빠른 정면 밀어차기 프론트 킥 (`0.27s` 고속 발동) |
| **`chapa_2`** | `38f` | `1.233s` | `NONE` | `f20` (`0.667s`) | `0.827m` / `1.293m` | 묵직한 옆차기/발바닥 찍어차기 (`X2` 바운드 후보) |
| **`chapa_giratoria`** | `91f` | `3.000s` | `NONE` | `f9` (`0.300s`) | `0.795m` / `0.901m` | 롱 스핀 백킥 변형 |
| **`chapa_giratoria_2`** | `72f` | `2.367s` | `NONE` | `f54` (`1.800s`) | `0.827m` / `1.185m` | 회전 옆차기 스매시 (`Core` 동명 클립과 동일 규격) |
| **`chapaeu_de_couro`** | `104f` | `3.433s` | `NONE` | `f4` (`0.133s`) | `0.924m` / `1.017m` | 땅 짚고 크게 휘두르는 아크로바틱 내려차기 (`BOUNCE!` 특화) |
| **`martelo_2`** | `40f` | `1.300s` | `NONE` | `f14` (`0.467s`) | `0.748m` / `1.508m` | `1.51m` 상단 고속 돌려차기 (날렵이·평범이 주력 하이킥) |
| **`martelo_3`** | `60f` | `1.967s` | `NONE` | `f6` (`0.200s`) | `0.953m` / `0.984m` | 스텝인 중단 돌려차기 |
| **`martelo_do_chau`** | `92f` | `3.033s` | `NONE` | `f7` (`0.233s`) | `1.001m` / `1.089m` | 바닥 짚고 솟구치는 그라운드 돌려차기 (기상 반격/다운기) |
| **`martelo_do_chau_sem_mao`** | `93f` | `3.067s` | `NONE` | `f21` (`0.700s`) | `0.947m` / `1.014m` | 노핸드 로우-하이 스핀 킥 |
| **`meia_lua_de_frente`** | `75f` | `2.467s` | `NONE` | `f5` (`0.167s`) | `1.031m` / `0.990m` | 정면 반달차기 (초승달 궤적 가드 압박) |
| **`meia_lua_de_compasso`** | `52f` | `1.700s` | `NONE` | `f45` (`1.500s`) | `0.969m` / `0.737m` | 양손 짚고 360° 컴퍼스 회전 발차기 (`1.70s` 실전 압축형) |
| **`meia_lua_de_compasso_back`** | `67f` | `2.200s` | `NONE` | `f16` (`0.533s`) | `1.016m` / `0.846m` | 후방 스텝 컴퍼스 회전차기 |
| **`pontera`** | `40f` | `1.300s` | `NONE` | `f5` (`0.167s`) | `0.960m` / `1.284m` | 앞발 끝 스냅 찌르기 킥 (`1.30s` 견제기) |
| **`queshada_1`** / **`queshada_2`** | `78f` / `61f` | `2.567s` / `2.000s` | `NONE` | `f18` / `f13` | `0.831m` / `0.834m` | 바깥쪽 대각선 초승달 스핀 킥 1·2 |
| **`rasteira_1`** / **`rasteira_2`** | `55f` / `75f` | `1.800s` / `2.467s` | `NONE` | `f51` / `f60` | `0.777m` / `0.871m` | 하단 다리 걸기 스윕 (`OTG` 땅긁기 / 하단 털기) |
| **`au`** / **`au_to_role`** | `88f` / `121f` | `2.900s` / `4.000s` | `NONE` | `f73` / `f26` | `0.953m` / `0.890m` | 측전 카트휠 회피 및 구르기 연계 |
| **`macaco_side`** / **`troca_1`** | `100f` / `156f` | `3.300s` / `5.167s` | `NONE` | `f84` / `f46` | `1.040m` / `0.989m` | 측면 백핸드스프링 곡예 기동 / 스탠스 전환 |
| **`esquiva_1` ~ `esquiva_5`** | `66~139f` | `2.167~4.600s` | `NONE` | `f5~f48` | `0.837~0.929m` | 상단 공격 흘리기 더킹·회피 5종 (`hips_y` `0.26~0.47m`) |
| **`ginga_forward` / `backward` / `sideways_1..2` / `variation_1..3`** | `35~115f` | `1.133~3.800s` | `LOOP` | — | — | 리듬 스텝 대기·전후좌우 풋워크 루프 7종 (+ `ginga_sideways_to_au`) |
| **`capoeira` / `capoeira_2` / `capoeira_3`** | `104~532f` | `3.433~17.700s` | `NONE` | `f7~f97` | `0.801~0.900m` | 승리 이모션·로비 쇼케이스용 연속 카포에라 시범 3종 |

---

## 5. 나머지 5대 Mixamo 장르별 팩 클립 전수 명세 (`220`종 · GLB 바이너리 검증 완료)

### 5.1 `mixamo_action_adventure.glb` — 기본 기동·점프·체공·착지·낙법 전수 명세 (`22`종 · `1.56 MB`)
> 원본 `Action Adventure Pack.zip`의 23개 파일 중 캐릭터 메쉬(`X Bot.fbx`) 1개를 제외한 **22개 모션 클립 전수 바이너리 파싱 결과**입니다.

| 정확한 애니메이션 키 (`clip_name`) | 원본 FBX | 프레임 (`@30fps`) | 길이 (`초`) | 루프 | `Hips Y` 범위 (`m`) | 제거된 드리프트 | 권장 바인딩 역할 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`idle`** | `idle.fbx` | `117f` | **`3.867s`** | `LOOP` | `0.825 ~ 0.856` | `0.028m → 0` | **기본 스탠딩 대기 1순위 (`Idle`)** |
| **`idle_2`** | `idle (2).fbx` | `298f` | `9.900s` | `LOOP` | `0.846 ~ 0.851` | `0.012m → 0` | 로비/연습장 자연스러운 대기 변주 A |
| **`idle_3`** | `idle (3).fbx` | `98f` | `3.233s` | `LOOP` | `0.847 ~ 0.901` | `0.265m → 0` | 스탠딩 긴장 대기 변주 B |
| **`idle_4`** | `idle (4).fbx` | `78f` | `2.567s` | `LOOP` | `0.507 ~ 0.509` | `0.002m → 0` | 웅크린 대기 (`Crouch Idle`) |
| **`idle_5`** | `idle (5).fbx` | `69f` | `2.267s` | `LOOP` | `0.826 ~ 0.828` | `0.003m → 0` | 절제된 스탠딩 대기 변주 C |
| **`walking`** | `walking.fbx` | `32f` | **`1.033s`** | `LOOP` | `0.835 ~ 0.906` | `1.845m → 0` | **표준 걷기 1순위 (`Walk`)** |
| **`running`** | `running.fbx` | `22f` | **`0.700s`** | `LOOP` | `0.819 ~ 0.923` | `3.324m → 0` | **표준 달리기 / 대시 질주 1순위 (`Run / Sprint`)** |
| **`run_to_stop`** | `run to stop.fbx` | `27f` | **`0.867s`** | `NONE` | `0.655 ~ 0.880` | `0.849m → 0` | **대시 급정지 브레이크 (`Dash Stop`)** |
| **`jumping_up`** | `jumping up.fbx` | `8f` | **`0.233s`** | `NONE` | `0.818 ~ 0.849` | `0.087m → 0` | **점프 도약 시작 1순위 (`Jump Start`)** |
| **`falling_idle`** | `falling idle.fbx` | `22f` | **`0.700s`** | `LOOP` | `0.819 ~ 0.820` | `0.001m → 0` | **공중 체공 / 낙하 루프 1순위 (`Fall / Air Idle`)** |
| **`hard_landing`** | `hard landing.fbx` | `61f` | **`2.000s`** | `NONE` | `0.470 ~ 0.943` | `0.398m → 0` | **착지 충격 흡수 1순위 (`Land`)** *(일반 착지는 앞 `0.40s` 구간 사용)* |
| **`falling_to_roll`** | `falling to roll.fbx` | `45f` | **`1.467s`** | `NONE` | `0.140 ~ 0.882` | `3.017m → 0` | **착지 구르기 무적 낙법 1순위 (`Roll / Ukemi`)** |
| **`left_turn`** | `left turn.fbx` | `32f` | `1.033s` | `NONE` | `0.851 ~ 0.870` | `0.141m → 0` | 제자리 좌회전 |
| **`right_turn`** | `right turn.fbx` | `32f` | `1.033s` | `NONE` | `0.852 ~ 0.869` | `0.192m → 0` | 제자리 우회전 |
| **`stand_to_cover`** | `stand to cover.fbx` | `35f` | `1.133s` | `NONE` | `0.718 ~ 0.857` | `1.178m → 0` | 자세 낮추기 진입 A |
| **`stand_to_cover_2`** | `stand to cover (2).fbx` | `39f` | `1.267s` | `NONE` | `0.493 ~ 0.872` | `1.217m → 0` | 급격히 무릎 굽혀 낮추기 진입 B (`kneel` 보조) |
| **`cover_to_stand`** | `cover to stand.fbx` | `46f` | `1.500s` | `NONE` | `0.519 ~ 0.883` | `1.030m → 0` | 낮은 자세에서 일어서기 복귀 A |
| **`cover_to_stand_2`** | `cover to stand (2).fbx` | `35f` | `1.133s` | `NONE` | `0.742 ~ 0.859` | `0.973m → 0` | 일어서기 복귀 B |
| **`crouched_sneaking_left`** | `crouched sneaking left.fbx` | `39f` | `1.267s` | `LOOP` | `0.631 ~ 0.671` | `1.343m → 0` | 웅크려 좌측 이동 |
| **`crouched_sneaking_right`** | `crouched sneaking right.fbx` | `33f` | `1.067s` | `LOOP` | `0.637 ~ 0.670` | `1.207m → 0` | 웅크려 우측 이동 |
| **`left_cover_sneak`** | `left cover sneak.fbx` | `35f` | `1.133s` | `LOOP` | `0.789 ~ 0.843` | `1.342m → 0` | 엄폐 좌측 이동 |
| **`right_cover_sneak`** | `right cover sneak.fbx` | `35f` | `1.133s` | `LOOP` | `0.788 ~ 0.845` | `1.342m → 0` | 엄폐 우측 이동 |

### 5.2 `mixamo_pro_melee_axe.glb` — 맨손·중무기 브롤러 난투 (`47`종 · GLB 바이너리 정밀 교정 완료)
- **강공격·회전·점프어택·콤보 (11종):** `standing_melee_attack_downward`, `standing_melee_attack_horizontal`, `standing_melee_attack_backhand`, `standing_melee_attack_360_high`, `standing_melee_attack_360_low`, `standing_melee_attack_kick_ver_1`, `standing_melee_attack_kick_ver_2`, `standing_melee_combo_attack_ver_1`, `standing_melee_combo_attack_ver_2`, `standing_melee_combo_attack_ver_3`, `standing_melee_run_jump_attack`
- **방어·피격 리액션·무장해제·도발 (9종):** `standing_block_idle` (`LOOP`), `standing_block_react_large`, `standing_react_large_from_left`, `standing_react_large_from_right`, `standing_react_large_gut` *(복부 강피격 `1.467s`)*, `standing_disarm_over_shoulder`, `standing_disarm_underarm`, `standing_taunt_battlecry`, `standing_taunt_chest_thump`
- **맨손(`unarmed_*`) & 무장(`standing_*`) 기동/점프/장착 (27종):** `unarmed_idle` (`LOOP`), `unarmed_idle_looking_ver_1`, `unarmed_idle_looking_ver_2`, `unarmed_walk_forward` (`LOOP`), `unarmed_walk_back` (`LOOP`), `unarmed_run_forward` (`LOOP`), `unarmed_run_back` (`LOOP`), `unarmed_jump`, `unarmed_jump_running`, `unarmed_turn_left_90`, `unarmed_turn_right_90`, `unarmed_equip_over_shoulder`, `unarmed_equip_underarm`, `standing_idle` (`LOOP`), `standing_idle_looking_ver_1`, `standing_idle_looking_ver_2`, `standing_walk_forward` (`LOOP`), `standing_walk_back` (`LOOP`), `standing_walk_left` (`LOOP`), `standing_walk_right` (`LOOP`), `standing_run_forward` (`LOOP`), `standing_run_back` (`LOOP`), `standing_jump`, `standing_turn_left_90`, `standing_turn_right_90`, `crouch_idle` (`LOOP`), `crouch_to_standing_idle`

### 5.3 `mixamo_great_sword.glb` (`51`종) · `mixamo_pro_sword_shield.glb` (`51`종) · `mixamo_sword_shield.glb` (`49`종)
- **양손 대검 (`mixamo_great_sword.glb`):** `great_sword_attack`, `great_sword_slash` / `2..5`, `great_sword_high_spin_attack`, `great_sword_jump_attack`, `great_sword_slide_attack`, `great_sword_kick` / `2`, `great_sword_blocking` / `2..3`, `great_sword_impact` / `2..5`, `great_sword_casting`, `great_sword_power_up`, `draw_a_great_sword_1..2`, `two_handed_sword_death` / `2`, `spell_cast`, `great_sword_idle` / `2..5` (`LOOP`), `great_sword_walk` / `2` (`LOOP`), `great_sword_run` / `2` (`LOOP`), `great_sword_strafe` / `2..4` (`LOOP`), `great_sword_crouching` / `2..6` (`LOOP`), `great_sword_jump` / `2`, `great_sword_turn` / `2`, `great_sword_180_turn` / `2`
- **검방·한손검 (`mixamo_pro_sword_shield.glb` & `mixamo_sword_shield.glb`):** `draw_sword_1..2` (`Pro` 전용), `sheath_sword_1..2`, `sword_and_shield_attack` / `2..4`, `sword_and_shield_slash` / `2..5`, `sword_and_shield_kick`, `sword_and_shield_block` / `2`, `sword_and_shield_block_idle` (`LOOP`), `sword_and_shield_crouch_block` / `2`, `sword_and_shield_crouch_block_idle` (`LOOP`), `sword_and_shield_impact` / `2..3`, `sword_and_shield_casting` / `2`, `sword_and_shield_power_up`, `sword_and_shield_death` / `2`, `sword_and_shield_idle` / `2..4` (`LOOP`), `sword_and_shield_walk` / `2` (`LOOP`), `sword_and_shield_run` / `2` (`LOOP`), `sword_and_shield_strafe` / `2..4` (`LOOP`), `sword_and_shield_crouch`, `sword_and_shield_crouch_idle` (`LOOP`), `sword_and_shield_crouching` / `2..3` (`LOOP`), `sword_and_shield_jump` / `2`, `sword_and_shield_turn` / `2`, `sword_and_shield_180_turn` / `2`

---

## 6. `kk/*` KayKit CC0 (`90`종) & `cmu/*` CMU 상업 무제한 실모캡 (`65`종 · `Wave 3.3B` 대폭 확충)

### 6.1 `kk/*` — KayKit CC0 (`90`종 · `assets/models/animations/emped_kaykit_cc0.tres`)
- **근접 전투 (21종):** `Melee_1H_Attack_Chop`, `Melee_1H_Attack_Jump_Chop`, `Melee_1H_Attack_Slice_Diagonal`, `Melee_1H_Attack_Slice_Horizontal`, `Melee_1H_Attack_Stab`, `Melee_2H_Attack_Chop`, `Melee_2H_Attack_Slice`, `Melee_2H_Attack_Spin`, `Melee_2H_Attack_Spinning`, `Melee_2H_Attack_Stab`, `Melee_2H_Idle`, `Melee_Block`, `Melee_Block_Attack`, `Melee_Block_Hit`, `Melee_Blocking`, `Melee_Dualwield_Attack_Chop`, `Melee_Dualwield_Attack_Slice`, `Melee_Dualwield_Attack_Stab`, `Melee_Unarmed_Attack_Kick`, `Melee_Unarmed_Attack_Punch_A`, `Melee_Unarmed_Idle`
- **마법·원거리 (19종):** `Ranged_1H_Aiming/Reload/Shoot/Shooting`, `Ranged_2H_Aiming/Reload/Shoot/Shooting`, `Ranged_Bow_Aiming_Idle/Draw/Draw_Up/Idle/Release/Release_Up`, `Ranged_Magic_Raise/Shoot/Spellcasting/Spellcasting_Long/Summon`
- **기동·회피·소셜·각성 (50종):** `Dodge_Forward/Backward/Left/Right`, `Jump_Start/Idle/Land/Full_Short/Full_Long`, `Running_A/B/Strafe_Left/Strafe_Right`, `Walking_A/B/C/Backwards`, `Hit_A/B`, `Death_A/B`, `Throw`, `PickUp`, `Use_Item`, `Skeletons_Awaken_Standing/Floor`, `Skeletons_Taunt/Taunt_Longer` 등

### 6.2 `cmu/*` — CMU Graphics Lab Mocap BVH (`65`종 · `emped_cmu_martial.tres` · `MotionLibraryLoader` 자동 로드)
> **라이선스:** CMU Public Free License (`Tier B` 상업적 이용·변형·배포 무제한 허용)  
> **리타겟 보증:** `base_fighter.glb` `DEF-*` 22본 + 전 프레임 **`max_xz_drift == 0.0000m`** + 접지 보정 완료 (`verify_motion_library.gd` `65/65 PASS`).

#### A. 기존 `30`종 클립 (이름 100% 보존 · 무회귀)
- **가라테·발차기 (`13`종):** `karate_front_kick` (`1.25s`), `karate_roundhouse_kick` (`1.30s`), `karate_side_kick` (`1.30s`), `karate_lunge_punch` (`1.35s`), `karate_knifehand_strike` (`1.35s`), `karate_low_block` (`1.35s`), `karate_elbow_combo` (`1.45s`), `karate_kata_finisher` (`1.50s`), `karate_heian_combo` (`1.45s`), `kick_front_right` (`1.25s`), `kick_front_left` (`1.25s`), `brawler_heavy_kick` (`1.25s`), `combo_punch_and_kick` (`1.40s`)
- **복싱·난투·검술·곡예 (`17`종):** `martial_punch_strike` (`1.25s`), `swordplay_slash_a/b/c` (`1.40s`), `boxing_combo_a/b` (`1.40s`), `boxing_sparring_a/b/c` (`1.45s`), `boxing_jab_cross` (`1.40s`), `boxing_hook_upper` (`1.40s`), `punch_left_combo` (`1.35s`), `punch_heavy_combo` (`1.35s`), `brawler_punching` (`1.35s`), `acro_cartwheel` (`1.55s`), `acro_pirouette_spin` (`1.55s`), `acro_dive_roll` (`1.50s`)

#### B. `Wave 3.3B` 신규 증설 `35`종 전수 명세 (`Subject 088/089/135/143/144` + `075~090`)

| 애니메이션 키 (`cmu/<clip_name>`) | 원본 CMU BVH | 길이 (`초`) | 도달 `+Z` (`m`) | 분류 및 전투·피격 활용처 |
| :--- | :--- | :---: | :---: | :--- |
| **`tkd_backflip_escape`** | `088/88_01.bvh` | `1.450s` | `0.502m` | 태권도 후방 백플립 공중 낙법 (`escape_backflip`) |
| **`tkd_high_backflip`** | `088/88_02.bvh` | `1.500s` | `0.741m` | 고각도 점프 백플립 회피기 |
| **`tkd_spin_kick_combo`** | `088/88_04.bvh` | `1.350s` | `0.667m` | 태권도 스탠딩 회전 스핀킥 (`X1` / `X2`) |
| **`tkd_sweep_knockdown_fall`** | `088/88_04.bvh` | `1.650s` | `0.754m` | 회전 중 하단 실족 바닥 다운 리액션 (`ground_bounce` / `downed`) |
| **`tkd_cartwheel_backflip`** | `088/88_05.bvh` | `1.100s` | `0.598m` | 측전→백플립 초고속 회피 연계 |
| **`tkd_jump_spin_kick`** | `088/88_06.bvh` | `1.500s` | `0.894m` | 태권도 도약 360° 점프 스핀킥 (`V+X` / `D+X`) |
| **`tkd_crouch_back_handspring`** | `088/88_08.bvh` | `1.225s` | `0.525m` | 웅크려 피한 뒤 후방 핸드스프링 이탈 |
| **`tkd_tornado_feint_spin`** | `088/88_10.bvh` | `1.400s` | `0.659m` | 태권도 토네이도 회전 스텝 페인트 |
| **`tkd_onehand_flip_kick`** | `089/89_03.bvh` | `1.550s` | `1.028m` | 외손 짚고 플립 내려차기 (아크로바틱 바운드기) |
| **`tkd_whirlwind_flip_combo`** | `089/89_04.bvh` | `1.475s` | `0.761m` | 상단 가드 유지 공중 회오리 스핀킥 |
| **`tkd_inverted_whip_kick`** | `089/89_05.bvh` | `1.367s` | `0.846m` | 역회전 공중 채찍차기 연계 |
| **`karate_bassai_side_kick`** | `135/135_01.bvh` | `1.400s` | `0.778m` | 가라테 발사이(Bassai) 중반부 옆차기 제압 |
| **`karate_bassai_double_block`** | `135/135_01.bvh` | `1.400s` | `0.705m` | 발사이 양손 교차 강막기 & 정권 카운터 |
| **`karate_empi_low_drop_strike`** | `135/135_02.bvh` | `1.450s` | `0.700m` | 연비(Empi) 급강하 하단 정권/흘리기 |
| **`karate_empi_flying_jump_strike`** | `135/135_02.bvh` | `1.500s` | `0.518m` | 연비 하이라이트 도약 회전 타격 (`Tobi-komi`) |
| **`karate_empi_rising_knee_punch`** | `135/135_03.bvh` | `1.450s` | `0.623m` | 미추출 `135_03` 상승 무릎차기 & 정권 연타 |
| **`karate_heian_age_uke_counter`** | `135/135_06.bvh` | `1.400s` | `0.561m` | 헤이안 상단 막기(`Age-uke`) & 반격 정권 |
| **`brawler_sidestep_evade`** | `143/143_07.bvh` | `1.058s` | `0.487m` | 난투 측면 점프 회피 스텝 |
| **`brawler_air_hit_twist`** | `143/143_08.bvh` | `1.350s` | `0.538m` | **공중 피격 몸통 비틀림 리액션 (`air_hit`)** |
| **`brawler_knockback_backstep`** | `143/143_39.bvh` | `1.300s` | `0.233m` | **강타 피격 후방 밀림 백스텝 (`heavy` / 가드백)** |
| **`brawler_high_front_kick`** | `144/144_06.bvh` | `1.300s` | `0.749m` | 가드 올린 정통 상단 앞차기 (`1.49x` 고각도) |
| **`brawler_guard_block_left`** | `144/144_07.bvh` | `1.250s` | `0.445m` | 좌측 가드 패리 막기 리액션 |
| **`brawler_guard_recoil_left`** | `144/144_08.bvh` | `1.250s` | `0.466m` | 좌측 강타 가드 경직 리액션 |
| **`brawler_high_left_kick`** | `144/144_10.bvh` | `1.300s` | `0.704m` | 왼발 상단 스냅 하이킥 (`1.55x` 고각도) |
| **`brawler_left_jab_flurry`** | `144/144_14.bvh` | `1.350s` | `0.764m` | 왼주먹 속사 잽 연타 |
| **`brawler_spin_backfist_left`** | `144/144_15.bvh` | `1.400s` | `0.362m` | 좌회전 백스핀 회피 스윙 |
| **`brawler_heavy_overhand_combo`** | `144/144_21.bvh` | `1.400s` | `0.867m` | 묵직한 오버핸드 라이트 강타 콤보 |
| **`brawler_guard_block_right`** | `144/144_26.bvh` | `1.250s` | `0.459m` | 우측 가드 패리 막기 리액션 |
| **`brawler_spin_strike_right`** | `144/144_28.bvh` | `1.400s` | `0.664m` | 우회전 스핀 어택 |
| **`martial_flying_jump_kick`** | `075/75_16.bvh` | `1.275s` | `0.868m` | 체공 도약 날아차기 (`V+X`) |
| **`evade_retreat_counter_punch`** | `076/76_01.bvh` | `1.450s` | `0.731m` | 백스텝 회피 후 전진 카운터 스트레이트 |
| **`react_duck_crouch_evade`** | `077/77_09.bvh` | `1.400s` | `0.647m` | 급격한 상단 회피 움츠림 (`low_stagger` / 더킹) |
| **`martial_knee_strike_combo`** | `086/86_06.bvh` | `1.350s` | `0.898m` | **실모캡 니킥(무릎차기) & 펀치 연계** |
| **`tkd_jump_spin_hook_kick`** | `087/87_01.bvh` | `1.450s` | `0.817m` | 점프 스핀 훅킥 피니시 |
| **`react_air_spiral_knockdown`** | `090/90_12.bvh` | `1.642s` | `0.805m` | **공중 회전 격추 → 바닥 다운 리액션 (`launch` / `knockback`)** |

---

## 7. `ext/*` 외부 상업허용 격투·피격 실모캡 (`45`종 · `emped_external_cc0_combat.tres`)

> **리소스 경로:** `res://assets/models/animations/emped_external_cc0_combat.tres` (`1.80 MB`)  
> **리타겟 보증:** 전 클립 `base_fighter.glb` `DEF-*` 22본 직결 + **`max_xz_drift == 0.0000m`** + 접지 보정 + Godot 4.7.2 Forward+ 실GPU 육안 검수 통과.

### 7.1 `Mesh2Motion Human CC0 Library` (`27`종 · `CC0-1.0` Public Domain)

| 애니메이션 키 (`ext/<clip_name>`) | 원본 CC0 파일 | 길이 (`초`) | 루프 | 도달 `+Z` | 분류 및 추천 전투·피격 용도 |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`m2m_hit_kneel`** | `kneel.glb` | `2.917s` | `NONE` | `0.519m` | **`kneel` 1순위: 한쪽 무릎 바닥 접지 강경직** |
| **`m2m_hit_kneel_groggy`** | `tired-kneeling.glb` | `0.750s` | `LOOP` | `0.398m` | 무릎 꿇은 그로기 유지 루프 |
| **`m2m_hit_body_crumple`** | `tired-hunched.glb` | `0.958s` | `NONE` | `0.452m` | **복부 강타 후 무릎 꿇고 배 움켜쥐기 (`body_crumple` 중증)** |
| **`m2m_hit_hurt_stagger`** | `idle-hurt.glb` | `1.625s` | `NONE` | `0.248m` | 스탠딩 부상 비틀거림 경직 (`heavy` / `body_crumple`) |
| **`m2m_hit_dizzy_stun`** | `dizzy.glb` | `2.375s` | `LOOP` | `0.315m` | 가드 브레이크 어지럼 스턴 루프 |
| **`m2m_hit_air_tumble`** | `tumbling.glb` | `1.500s` | `NONE` | `0.980m` | **`launch` / `air_hit` 1순위: 공중 회전 텀블링 피격** |
| **`m2m_hit_air_freefall`** | `freefall.glb` | `1.458s` | `LOOP` | `0.371m` | 공중 체공 허우적거림 피격 루프 |
| **`m2m_hit_spin_knockdown`** | `death-spin-rm.glb` | `4.917s` | `NONE` | `0.819m` | `screw_spin` 회전 피격 후 바닥 다운 (`XZ=0` 고정) |
| **`m2m_hit_fall_heavy_b`** | `death-b.glb` | `2.000s` | `NONE` | `0.797m` | 후방 강타 다운 착지 변주 |
| **`m2m_hit_fall_crumple_c`** | `death-c.glb` | `2.500s` | `NONE` | `0.797m` | 전방 무너짐 다운 착지 변주 |
| **`m2m_hit_fall_flat_d`** | `death-d.glb` | `2.167s` | `NONE` | `0.823m` | **`ground_bounce` 바닥 충돌 착지 변주** |
| **`m2m_escape_backflip`** | `backflip.glb` | `2.500s` | `NONE` | `0.668m` | 후방 백플립 공중 낙법 복귀 |
| **`m2m_fighting_stance`** | `fighting-idle.glb` | `1.625s` | `LOOP` | `0.335m` | 격투가 가드 스탠스 대기 루프 |
| **`m2m_fighting_jab_left`** | `fighting-left-jab.glb` | `0.875s` | `NONE` | `0.836m` | 빠른 왼손 스트레이트 잽 (`0.88s` 경쾌 단타) |
| **`m2m_fighting_jab_right`** | `fighting-right-jab.glb` | `0.833s` | `NONE` | `0.931m` | 빠른 오른손 크로스 스트레이트 (`0.93m` 리치) |
| **`m2m_kick_front`** | `kick-front.glb` | `1.333s` | `NONE` | `0.796m` | 정면 프론트 스냅킥 |
| **`m2m_kick_roundhouse`** | `kick-roundhouse.glb` | `1.333s` | `NONE` | `0.818m` | 중단 돌려차기 |
| **`m2m_kick_side`** | `kick-side.glb` | `1.333s` | `NONE` | `0.870m` | 옆차기 밀어내기 |
| **`m2m_kick_spin`** | `kick-spin.glb` | `1.875s` | `NONE` | `0.842m` | 360° 회전 발차기 |
| **`m2m_kick_breach`** | `kick-breach.glb` | `1.958s` | `NONE` | `0.790m` | 묵직한 문 부수기 푸시 킥 (가드 브레이크용) |
| **`m2m_attack_ground_pound`** | `attack-ground-pound.glb` | `2.958s` | `NONE` | `0.567m` | **뚱이(`Heavy`) 전용 지형 파쇄 그라운드 파운드** |
| **`m2m_jump_attack_slam`** | `jump-attack.glb` | `2.417s` | `NONE` | `0.916m` | 도약 내려찍기 강공격 |
| **`m2m_land_three_point`** | `land-three-point.glb` | `1.458s` | `NONE` | `0.557m` | 3점 지면 강타 슈퍼히어로 착지 |
| **`m2m_defend_guard`** | `defend.glb` | `0.917s` | `NONE` | `0.705m` | 맨손 가드 굳히기 |
| **`m2m_two_hand_overhead_slam`** | `two-handed-overhead-slam.glb` | `1.792s` | `NONE` | `0.551m` | 양손 오버헤드 내려찍기 (`BOUNCE!`) |
| **`m2m_two_hand_horiz_swing`** | `two-handed-horizontal-swing.glb` | `1.625s` | `NONE` | `0.421m` | 양손 수평 풀스윙 |
| **`m2m_power_burst_awaken`** | `power-burst.glb` | `4.208s` | `NONE` | `0.464m` | 각성 기 폭발 연출 |

### 7.2 `ACCAD Open Motion Project` Vicon 광학 실모캡 (`18`종 · `CC BY 3.0`)
> **출처 크레딧:** *Motion data courtesy of Open Motion Project by ACCAD, The Ohio State University (`CC BY 3.0`).*

| 애니메이션 키 (`ext/<clip_name>`) | 원본 ACCAD Vicon BVH | 길이 (`초`) | 도달 `+Z` (`m`) | 분류 및 육탄 타격 활용처 (`0824_P0` §2-① 직결) |
| :--- | :--- | :---: | :---: | :--- |
| **`accad_jab_left`** | `Male2_E1_JabLeft.bvh` | `1.200s` | `0.772m` | 정통 복싱 왼손 리드 잽 |
| **`accad_cross_right`** | `Male2_E4_CrossRight.bvh` | `1.267s` | `0.838m` | 정통 복싱 오른손 스트레이트 크로스 |
| **`accad_hook_left`** | `Male2_E5_HookLeft.bvh` | `1.267s` | `0.661m` | 정통 왼손 안면 훅 |
| **`accad_hook_right`** | `Male2_E6_HookRight.bvh` | `1.267s` | `0.568m` | 정통 오른손 안면 훅 |
| **`accad_uppercut_left`** | `Male2_E7_UppercutLeft.bvh` | `1.300s` | `0.461m` | 왼손 정통 어퍼컷 런처 |
| **`accad_uppercut_right`** | `Male2_E8_UppercutRight.bvh` | `1.300s` | `0.485m` | 오른손 정통 어퍼컷 런처 |
| **`accad_body_hook_left`** | `Male2_E9_BodyHookLeft.bvh` | `1.300s` | `0.657m` | **Vicon 실모캡 왼손 리버 바디훅 (`body_crumple` 유발기)** |
| **`accad_body_hook_right`** | `Male2_E10_BodyHookRight.bvh` | `1.300s` | `0.510m` | **Vicon 실모캡 오른손 바디훅 (`body_crumple` 유발기)** |
| **`accad_body_jab_left`** | `Male2_E16_BodyJabLeft.bvh` | `1.200s` | `0.866m` | **Vicon 실모캡 복부 스텝인 바디잽 (`0.87m` 긴 리치)** |
| **`accad_backfist_right`** | `Male2_E12_BackfistRight.bvh` | `1.267s` | `0.517m` | 오른손 백피스트 뒤돌려치기 |
| **`accad_front_kick`** | `Male2_G2_FrontKick.bvh` | `1.300s` | `0.874m` | 정통 무술 앞차기 |
| **`accad_spinning_back_kick`** | `Male2_G4_SpinningBackKick.bvh` | `1.500s` | `0.840m` | **Vicon 실모캡 뒤돌려차기 (`Spinning Back Kick`)** |
| **`accad_axe_kick`** | `Male2_G6_AxeKick.bvh` | `1.467s` | `0.860m` | **Vicon 실모캡 상단 내려찍기 도끼발 (`BOUNCE!` 특화)** |
| **`accad_roundhouse_right`** | `Male2_G9_RoundhouseRight.bvh` | `1.367s` | `0.804m` | 오른발 정통 돌려차기 |
| **`accad_double_kick`** | `Male2_G16_DoubleKick.bvh` | `1.667s` | `0.871m` | 2연속 빠른 발차기 콤보 (날렵이 `Agile` 특화) |
| **`accad_push_kick_right`** | `Male2_G18_PushKickRight.bvh` | `1.367s` | `0.901m` | 오른발 강한 밀어차기 (`0.90m` 최장 리치 넉백기) |
| **`accad_duck_evade_left`** | `Male2_E21_DuckLeft.bvh` | `1.300s` | `0.531m` | 좌측 위빙 더킹 상단 회피 |
| **`accad_dodge_sidestep_right`** | `Male2_E20_DodgeRight.bvh` | `1.267s` | `0.326m` | 우측 사이드스텝 회피 |
