# BioForge × HeroCraft 협업 · 모듈 소유권 가이드 (`MODULE_OWNERSHIP_GUIDE.md`)

- **문서 상태:** `SUPPORTING_SPEC` (상위 정본: [DOCS_REGISTRY.md](../DOCS_REGISTRY.md))
- **기준 일자 / 브랜치:** `2026-12-06` · `origin/main` 통합 기준 (`8410264` / 병합 커밋 `127a455`)
- **대상 독자:** 공동창업자(정원) 및 로컬 AI 개발 에이전트 · **모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종)** 워커
- **연관 참고:** [PATCH_INTEGRATION_GUIDE.md](./PATCH_INTEGRATION_GUIDE.md) · [ULTRA_SYNC_CHARACTER_PIPELINE.md](../art/ULTRA_SYNC_CHARACTER_PIPELINE.md) · [COMBAT_MOTION_HIT_REACTION_REVIEW.md](../COMBAT_MOTION_HIT_REACTION_REVIEW.md)

> [!IMPORTANT]
> **핵심 목표:** 정원님과 **모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종)**가 같은 날 동시에 작업해도 **Git 병합 충돌 0건(0-Conflict)**을 유지하고(고정 4트랙 상한 대신 독립 모듈 단위로 병렬 워커를 탄력 확장), `git pull origin main` 한 번으로 최신 Godot 4 스킬 7종과 0토큰 ACI 검사기를 함께 활용하기 위한 실전 협업 규칙서입니다.

---

## 1. 배경 및 `main` 통합 완료 현황 (`2026-12-06`)

`2026-12-06` 기준으로 정원님의 최신 `v4` 작업과 스튜디오 인프라·품질 개선안이 모두 **`origin/main`**에 100% 통합 완료되었습니다 (`QA 30/30 PASS`).

| 통합 축 | 기준 커밋 / 브랜치 | `main` 반영 핵심 내역 |
| :--- | :--- | :--- |
| **정원님 `v4` 아트·모션·VFX** | `origin/jungwon/cartoon-cel-specials-motion-v4` (`13cc38a`) | 카툰 셀 셰이딩·거리보정 전신 외곽선(`toon_character.gdshader`, `toon_outline.gdshader`), 신규 여성 헤드 5종·가발 8종·눈 5종(`assets/models/tripo_cartoon_v3/`, `assets/textures/jungwon_eyes/`), 모션 16종 세분화·3체형 필살기 복구·본 추적 VFX 개편 |
| **스튜디오 전투·클린업 개선** | `169e2c5` · `127a455` | 조준 보정각 **75°** 통일(무패시브 오토에임 + 명시적 `Z` 락온), 타사 IP 잔재 및 `CustomFighterLab` 완전 제거 |
| **스튜디오 하네스 & `/studio/` 보드** | `c87f9e5` · `17d918c` · `8410264` | `/studio/` 실시간 12-도메인 모듈 맵 배포, **모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종)** 배타적 소유권 체계, `RFC-002` (0토큰 Godot ACI 검사기), `RFC-003` (검증된 Godot 4 스킬 7종) 탑재 |

### 반드시 유지해야 하는 프로젝트 불변 원칙 (`origin/main` 기준)

1. **실험 브랜치 미병합 격리:** `test-unified-strinova-rebuild` 브랜치는 의도적으로 **미병합 상태로 유지**합니다. 향후 어떤 신규 작업·리베이스·병합에서도 해당 브랜치를 기준선으로 삼거나 `main`에 합치지 않습니다.
2. **단일 파이터 순수 액션 헌법 (`1100_P0`):** 로비·마이페이지에서 **단일 파이터**(3-체형 `날렵이/평범이/뚱이` × 모듈러 3D 아바타 v3 × 공용 무기 × 기술서)를 조립하고, 인게임 전투는 `Z·X·C·V` + 방향키 순수 액션에 100% 집중합니다. 경기 중 다중 캐릭터 전환 기능이나 UI는 일절 도입하지 않습니다.
3. **타사 IP 0%:** 외부 작품의 캐릭터명·기술명·소품명·고유명사를 코드·에셋·문서에 신규 유입하지 않습니다.
4. **Windows PC 네이티브 우선 (`Godot 4.7.2 Forward+ / D3D12`):** 아바타 폴리곤 예산은 권장 `15,000~45,000 tris` · 상한 `65,000 tris`, 단일 GLB `15 MB`, `2K (2048px)` 텍스처를 기준으로 작업합니다.

---

## 2. Phase C 모듈화 구조 (`scripts/modules/`) 및 Thin-Router 규칙

기존 3대 대형 스크립트는 라인 수가 매우 커져(`scripts/fighter_base.gd` ~13,500줄 · `scripts/ui.gd` ~10,000줄 · `scripts/sd_character_rig.gd` ~4,900줄) 두 작업자가 동시에 편집하면 잦은 병합 충돌과 에이전트 컨텍스트 비대화가 발생했습니다.

### Thin-Router (얇은 라우터 / Thin Forwarder) 원칙

- **3대 모놀리스(`scripts/fighter_base.gd`, `scripts/sd_character_rig.gd`, `scripts/ui.gd`)는 얇은 라우터(Thin Forwarder)로 유지합니다.**
  - 모놀리스 본체에는 상태 필드 선언, 시그널 연결, 리프 모듈로의 단순 위임 호출(forwarding)만 남깁니다.
  - 신규 기능, 전투·모션 튜닝, 버그 수정, UI 패널 추가는 모놀리스 본체에 직접 덧대지 말고 **반드시 `scripts/modules/` 하위 리프 모듈에 작성**합니다.
- 라우터에서 새 리프 함수를 연결해야 하는 불가피한 경우에만 최소한의 위임 코드(1~5줄)만 추가하고, 실제 구현 로직은 100% 리프 모듈 내부에 격리합니다.

### Phase C 리프 모듈 맵 (`scripts/modules/`)

| 디렉터리 | 리프 모듈 파일 | 전담 책임 | 연관 라우터 |
| :--- | :--- | :--- | :--- |
| `scripts/modules/combat/` | `combat_aim_targeting.gd` | 수동 조준 방향 계산, 명시적 `Z` 락온, 조준 보정각 75° 타깃팅 | `scripts/fighter_base.gd` |
| `scripts/modules/combat/` | `combat_hitbox_xray.gd` | 전투 히트박스 단일 정본(실측 판정 4종 `capsule`/`sphere`/`line`/`disk` 기록 및 X-Ray 스펙 계산) | `scripts/fighter_base.gd` |
| `scripts/modules/combat/` | `fighter_emote_controller.gd` | 승리·도발 이모션 재생 및 상태 전이 제어 | `scripts/fighter_base.gd` |
| `scripts/modules/moves/` | `mypage_skill_executor.gd` | 마이페이지 기술 미리보기 및 스킬 실행 시퀀스 | `scripts/fighter_base.gd` |
| `scripts/modules/hit_reaction/` | `combat_projectile_spawner.gd` | 투사체 생성·궤적·피격 판정 연동 | `scripts/fighter_base.gd` |
| `scripts/modules/vfx/` | `combat_reach_vfx.gd` | 리치·타격 궤적 및 본 추적 전투 VFX 스폰/동기화 | `scripts/fighter_base.gd` |
| `scripts/modules/avatar/` | `shared_weapon_mesh_builder.gd` | 공용 무기 3D 메시 생성 및 손 소켓 부착 빌더 | `scripts/sd_character_rig.gd` |
| `scripts/modules/avatar/` | `rig_leg_ik_solver.gd` | 3D 캐릭터 하체 지면 접지 및 다리 IK 솔버 | `scripts/sd_character_rig.gd` |
| `scripts/modules/ui_panels/` | `command_guide_builder.gd` | 기술표·조작 가이드 UI 패널 생성 및 갱신 | `scripts/ui.gd` |
| `scripts/modules/ui_panels/` | `combo_lab_hud_panel.gd` | 콤보 연구실·연습장 전용 HUD 패널 및 지표 표시 | `scripts/ui.gd` |
| `scripts/modules/ui_panels/` | `combat_hud_polish.gd` | 전투 HUD 1P/2P 대칭 3D 초상화 베이킹·피격 플래시·사선 베벨 게이지·Esc 일시정지 메뉴 | `scripts/ui.gd` |

---

## 3. 충돌 제로(0-Conflict) 파일 소유권 매트릭스

**모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종)** 배타적 소유권 체계에 맞춰 **정원님 우선 작업 영역**과 **스튜디오 독립 모듈군**을 아래와 같이 명확히 분리합니다. 고정된 워커 수 대신 파일이 겹치지 않는 독립 모듈 단위로 병렬 워커를 탄력 확장하며, 스튜디오 워커는 대표님 병합 지시 없이 정원님 우선 소유 영역을 임의로 덮어쓰지 않습니다.

| 소유 주체 | 우선 소유 경로 (배타적 편집 구역) | 주요 담당 범위 |
| :--- | :--- | :--- |
| **공동창업자 (정원)** | `assets/models/tripo_cartoon_v3/`, `assets/models/tripo_v2/`, `assets/textures/jungwon_eyes/`, `assets/textures/jungwon_vfx/`, `shaders/toon_character.gdshader`, `shaders/toon_outline.gdshader`, `shaders/jungwon_vfx/`, `scripts/body_morph_data.gd`, `scripts/jungwon_combo_profile.gd`, `scripts/rig/combat_motion_choreographer.gd`, `scripts/rig/modular_avatar_assembler.gd`, `scripts/modules/moves/`, `scripts/modules/avatar/`, `scripts/ui/my_page_panel.gd`, `scripts/ui/eye_sticker_projector.gd`, `scripts/ui/avatar_preview_viewport.gd`, `scripts/ui/mypage_loadout_store.gd` | 카툰 3D 헤드·바디·가발·눈 에셋, 카툰 셀·아웃라인 셰이더, 체형·모션·콤보 연출, 마이페이지 커스터마이징 UI 및 관련 리프 모듈 |
| **전투·물리 모듈군 (Dynamic Swarm)** | `scripts/fighter_base.gd` (Thin Router 유지), `scripts/modules/combat/`, `scripts/modules/hit_reaction/`, `scripts/projectile.gd`, `tests/` | 전투 코어 프레임·판정·히트리액션·75° 조준/락온·회귀 QA 테스트 |
| **공용 3D·VFX·아레나 모듈군 (Dynamic Swarm)** | `assets/models/weapons/`, `shaders/vfx_*.gdshader`, `shaders/arena_*.gdshader`, `scripts/vfx_*.gd`, `scripts/modules/vfx/`, `scripts/arena_builder.gd` | 공용 무기·아레나 환경·공용 VFX 셰이더 및 전투 이펙트 품질 플래그 |
| **UI·로비·PVE·네트·빌드 모듈군 (Dynamic Swarm)** | `scripts/ui.gd` (Thin Router 유지), `scripts/modules/ui_panels/`, `scripts/main.gd`, `scripts/pve_manager.gd`, `scripts/net_manager.gd`, `tools/build_windows.ps1`, `tools/run_qa_parallel.ps1` | 메인 로비·대기방·HUD 패널·챌린지 PVE·멀티플레이 넷코드·Windows PC 빌드 |
| **웹 `/studio/`·위키·마케팅 모듈군 (Dynamic Swarm)** | `site/`, `docs/marketing/`, `docs/knowledge/`, `docs/ax/`, `docs/DOCS_REGISTRY.md` | `/studio/` 대시보드·모듈 맵·시간 프로파일러, 학습 위키, 마케팅 파이프라인, 문서 원장 |
| **전문 실물 감사관 2종 (독립 검증)** | *(코드 수정 권한 `0%` — 읽기·검증 전용)* | `[3D-ART-AUDITOR]` 실GPU 5각도 픽셀 검증 · `[COMBAT-PHYSICS-AUDITOR]` 접촉 프레임·부위 인과 검증 |

### 공용 진입 파일 수정 시 브랜치 · 커밋 규칙

1. **항상 최신 `origin/main`에서 전용 브랜치 분기:** 새 작업을 시작하기 전에 `git fetch origin` 후 `git checkout -b jungwon/<작업명> origin/main`으로 분기합니다. (`main` 직접 커밋 및 강제 푸시 금지.)
2. **Thin Router 수정 최소화:** `scripts/fighter_base.gd`, `scripts/sd_character_rig.gd`, `scripts/ui.gd` 등 공용 진입 파일을 건드려야 할 때는 리프 모듈 위임 호출만 최소 줄 수로 수정하고, 커밋 메시지에 `[router-touch]` 표기와 변경 이유를 남겨 스튜디오 측이 즉시 인지할 수 있게 합니다.
3. **커밋 전 2단계 로컬 셀프체크:**
   - 수정한 모든 `.gd` 파일에 `py tools/gd_aci_inspector.py check <파일경로>` 실행 (`ACI_CHECK_PASS`, `EXIT=0` 필수).
   - `docs/` 아래 문서를 수정하거나 불가피하게 신규 추가한 경우 `docs/DOCS_REGISTRY.md`에 동시 등록 후 `py tools/doc_guardian.py` 실행 (`DOC_GUARDIAN_PASS`, `EXIT=0` 필수).
4. **작은 단위 푸시 & 빠른 통합:** 브랜치가 오래 갈라지면 충돌 비용이 커지므로, 기능 단위가 완료될 때마다 `origin/jungwon/<작업명>`으로 푸시하고 스튜디오와 `main` 통합 시점을 맞춥니다.

---

## 4. `git pull origin main`으로 자동 공유되는 에이전트 도구 3종

정원님 PC에서 `git pull origin main`을 실행하면 아래 세 가지 에이전트 생산성 도구가 저장소와 함께 자동으로 동기화됩니다. 별도 외부 설치 없이 로컬 AI 에이전트가 즉시 활용할 수 있습니다.

### 도구 1. 검증된 Godot 4 스킬 7종 + Combat X-Ray 스킬 1호 (`.agents/skills/`)

저장소 `.agents/skills/` 폴더에 순수 Markdown 규칙서 형태로 탑재되어 있어, 에이전트가 작업 주제에 맞는 `SKILL.md`를 온디맨드로 읽어 Godot 4.7 최신 API 기준 실수와 히트박스·리치 불일치를 예방합니다.

| 스킬 폴더명 (`.agents/skills/`) | 핵심 활용 상황 |
| :--- | :--- |
| `herocraft-combat-xray` | **Skill #1:** 2단 3D 전투 히트박스·리치 투시(`tools/combat_xray/run_combat_xray.ps1` — 1단계 헤드리스 전수 계측 → 임계 초과 기술만 2단계 Vulkan Forward+ 2-Cut 정사영 X-Ray PNG 촬영, `combat_hitbox_xray.gd` 단일 정본 직결) |
| `godot-gdscript` | GDScript 2.0 정적 타이핑, `@export`/`@onready`, `await` 코루틴, 파싱·타입 추론 오류 해결 |
| `godot-gdscript-patterns` | 시그널 설계, 씬/모듈 분리(Thin-Router), 상태 머신, 성능 최적화 베스트 프랙티스 |
| `godot-3d-essentials` | `Camera3D`, 조명, `WorldEnvironment`, `StandardMaterial3D`, 로컬/글로벌 트랜스폼, 3D 씬 헤드리스 체크 |
| `godot-shaders` | Godot 4.7 `spatial`·`canvas_item`·`particle` 셰이더 문법, `ShaderMaterial` 파라미터 연동, 컴파일 오류 차단 |
| `godot-animation` | `AnimationPlayer`, `AnimationTree` 상태 머신, `create_tween()`, 애니메이션 트랙·전이 헤드리스 테스트 |
| `godot-physics` | 3D 충돌 레이어·마스크, `Area3D` 히트/허트박스 시그널, `RayCast3D`/공간 쿼리, Jolt 3D 물리 |
| `godot-gdscript-headless-testing` | `godot --headless` 기반 SceneTree 자동화 테스트 작성 및 실패 시 non-zero 종료 검증 |

### 도구 2. 0토큰 Godot ACI 검사기 ([tools/gd_aci_inspector.py](../../tools/gd_aci_inspector.py))

대형 `.gd` 파일을 통째로 열어 토큰을 낭비하거나 전체 QA를 돌린 뒤에야 오타를 발견하는 문제를 막기 위한 Python CLI 도구입니다 (`RFC-002`).

```powershell
$env:PYTHONDONTWRITEBYTECODE='1'

# 1. 심볼·함수 시그니처와 정확한 줄 번호만 압축 조회 (--filter로 키워드 필터 가능)
py tools/gd_aci_inspector.py outline scripts/fighter_base.gd --filter lock_on

# 2. 필요한 줄 번호 중심으로 제한 구간(기본 100줄, 최대 200줄)만 열람
py tools/gd_aci_inspector.py view scripts/fighter_base.gd 1200 --window 100

# 3. 수정 직후 Godot 4.7 헤드리스 구문·타입 즉시 검사 (오류 발생 시 5줄 이내 좌표로 압축 출력)
py tools/gd_aci_inspector.py check scripts/modules/moves/mypage_skill_executor.gd

# 4. 최초 1회 정상 동작 확인
py tools/gd_aci_inspector.py --self-test
```

> [!TIP]
> Godot 실행 파일이 기본 경로(`%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe`)와 다르면 `--godot "<실행파일경로>"` 옵션을 붙이거나 세션에서 `$env:GODOT_BIN = "<실행파일경로>"`를 한 번 지정하면 됩니다.

### 도구 3. 2단 Combat X-Ray 하네스 ([run_combat_xray.ps1](../../tools/combat_xray/run_combat_xray.ps1) · [SKILL.md](../../.agents/skills/herocraft-combat-xray/SKILL.md))

전투 모듈(`scripts/modules/combat/combat_hitbox_xray.gd`)에서 실제 실행된 판정 형상(`capsule`/`sphere`/`line`/`disk`)을 직접 읽어 유령 타격(`phantom_m`)과 타이밍 오차(`dt_ms`)를 자동 계측하고, 임계 초과 기술만 Vulkan Forward+ 2-Cut 정사영 X-Ray로 촬영합니다(`override.cfg`로 `user://` 격리 후 `finally` 자동 정리).

```powershell
# 1체형 x 1무기 빠른 2단 X-Ray 검증
powershell -ExecutionPolicy Bypass -File tools/combat_xray/run_combat_xray.ps1 `
  -FilterBody body_balanced -FilterWeapon bare_fist
```

---

## 정원님 에이전트 복붙용 시작 프롬프트

아래 코드 블록을 그대로 복사해 정원님 IDE/AI 에이전트 새 대화의 첫 메시지로 붙여넣으시면, 최신 `origin/main` 기준선과 충돌 제로 규칙·도구 사용법이 즉시 세팅됩니다.

```text
너는 BioForge × HeroCraft (Godot 4.7.2 Windows PC Native Forward+ / D3D12) 공동창업자(정원) 전담 개발 에이전트다.
작업을 시작하기 전에 먼저 `docs/jungwon/MODULE_OWNERSHIP_GUIDE.md`를 읽고 아래 규칙을 예외 없이 지켜라.

1. 브랜치 & 동기화 규칙 (절대 준수)
   - 작업 시작 전 `git fetch origin`을 실행하고, 반드시 최신 `origin/main`에서 전용 작업 브랜치(`jungwon/<작업명>`)를 분기해 작업하라. `main` 직접 커밋·강제 푸시는 금지한다.
   - 실험 브랜치 `test-unified-strinova-rebuild`는 미병합 격리 대상이므로 절대 기준선으로 삼거나 병합하지 마라.

2. Phase C Thin-Router & 충돌 제로 파일 소유권
   - 3대 모놀리스(`scripts/fighter_base.gd`, `scripts/sd_character_rig.gd`, `scripts/ui.gd`)는 얇은 라우터(Thin Forwarder)로 유지하라. 신규 로직·튜닝·UI 추가는 본체에 직접 늘리지 말고 `scripts/modules/` 리프 모듈에 작성하라.
   - 정원님 우선 소유 영역: `assets/models/tripo_cartoon_v3/`, `assets/models/tripo_v2/`, `assets/textures/jungwon_eyes/`, `assets/textures/jungwon_vfx/`, `shaders/toon_character.gdshader`, `shaders/toon_outline.gdshader`, `shaders/jungwon_vfx/`, `scripts/body_morph_data.gd`, `scripts/jungwon_combo_profile.gd`, `scripts/rig/combat_motion_choreographer.gd`, `scripts/rig/modular_avatar_assembler.gd`, `scripts/modules/moves/`, `scripts/modules/avatar/`, `scripts/ui/my_page_panel.gd`, `scripts/ui/eye_sticker_projector.gd`, `scripts/ui/avatar_preview_viewport.gd`, `scripts/ui/mypage_loadout_store.gd`.
   - 스튜디오 트랙 소유 영역(`scripts/modules/combat/`, `scripts/modules/hit_reaction/`, `scripts/modules/vfx/`, `scripts/modules/ui_panels/`, `site/`, `tools/` 등)과 공용 라우터 3종 수정이 불가피하면 최소 위임 줄만 변경하고 커밋 메시지에 `[router-touch]`를 표기하라.

3. 0토큰 Godot ACI 검사기 & Godot 4 스킬 7종 필수 활용
   - 대형 `.gd` 파일은 통째로 읽지 말고 `$env:PYTHONDONTWRITEBYTECODE='1'; py tools/gd_aci_inspector.py outline <file>` 및 `view <file> <line> --window 100`으로 필요한 구간만 조회하라.
   - `.gd` 파일을 수정할 때마다 즉시 `py tools/gd_aci_inspector.py check <file>`로 `EXIT=0`을 확인하라.
   - 작업 도메인에 맞춰 `.agents/skills/`에 탑재된 Godot 4 스킬 7종(`godot-gdscript`, `godot-gdscript-patterns`, `godot-3d-essentials`, `godot-shaders`, `godot-animation`, `godot-physics`, `godot-gdscript-headless-testing`)의 `SKILL.md`를 먼저 읽고 따르라.

4. 프로젝트 불변 헌법 (절대 위반 금지)
   - 단일 파이터 순수 액션 헌법: 3-체형 × 모듈러 3D 아바타 v3 × 공용 무기 × 기술서 기반 단일 파이터와 `Z·X·C·V` + 방향키 조작만 유지한다. 경기 중 다중 캐릭터 전환 기능/UI는 일절 도입하지 마라.
   - 타사 IP 0%: 외부 작품의 캐릭터·기술·소품명 신규 유입을 영구 금지한다.
   - 조준 보정각 75° & 명시적 `Z` 락온 규칙을 보존하라(일반 공격 패시브 오토에임 금지).
   - `docs/` 아래 신규 `.md`를 무단 생성하지 말고, 불가피 시 `docs/DOCS_REGISTRY.md`에 동시 등록 후 `py tools/doc_guardian.py` 통과(`DOC_GUARDIAN_PASS`)를 확인하라.

5. 착수 보고
   - 위 가이드 확인이 끝나면 ① 현재 브랜치·`origin/main` 동기화 상태, ② 수정 예정 파일 목록(소유 구역 일치 여부 포함), ③ 검증 계획을 5줄 이내로 요약 보고한 뒤 내 지시에 따라 작업을 시작하라.
```
