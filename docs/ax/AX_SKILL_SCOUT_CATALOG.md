# BioForge × HeroCraft `[AX-SCOUT]` GitHub 스킬 탐방·보안검수·부서별 핀포인트 배치 정본 카탈로그 (`AX_SKILL_SCOUT_CATALOG.md` v1.2)

- **원장 상태:** `CANONICAL_MASTER` ([DOCS_REGISTRY.md](../DOCS_REGISTRY.md) §7 등재 · `py tools/doc_guardian.py` 자동 검증 대상)
- **관리 주체:** **`[AX-SCOUT]`** (`[AX Team]` 산하 상설 전담팀 · `gemini-4-neon-xhigh`) · `#0 총괄디렉터`
- **설립 근거:** `2026-12-03 21:36 KST` 공동대표(임정혁) 지시 — *"GitHub 관련 스킬 탐방팀 신설 + 블라인드 A/B 실측 검증 스킬 보안검수 후 적합 부서 핀포인트 배치"*
- **연계 정본:** [DOCS_REGISTRY.md](../DOCS_REGISTRY.md) · [AX_PREFLIGHT_HOOK.md](AX_PREFLIGHT_HOOK.md) · [AX_TO_CEO_BRIEFING_BRIDGE.md](AX_TO_CEO_BRIEFING_BRIDGE.md) · [ULTRA_SYNC_CHARACTER_PIPELINE.md](../art/ULTRA_SYNC_CHARACTER_PIPELINE.md) · [ART_AUDITOR_PROTOCOL.md](../art/ART_AUDITOR_PROTOCOL.md) · [ANTI_AI_SLOP_DESIGN_SYSTEM.md](../design/ANTI_AI_SLOP_DESIGN_SYSTEM.md) · [MOTION_LIBRARY_CATALOG.md](../MOTION_LIBRARY_CATALOG.md)

---

## 1. `[AX-SCOUT]` 상설 운영 헌장 및 4단계 검문 프로토콜

`[AX-SCOUT]`는 외부 GitHub 오픈소스 스킬·도구를 무분별하게 도입할 때 발생하는 **보안 침해·무단 텔레메트리 송신·컨텍스트 오염(Context Rot)** 을 원천 차단하고, 실측 효과가 입증된 기법만 순수 Markdown 규칙집으로 정제해 **딱 맞는 부서에 핀포인트 배치**하는 상설 관문입니다.

```mermaid
flowchart LR
    S1["1. 상시 탐방 (Scout)<br/>Godot 4.7 · Blender 5.3 · 3D/VFX<br/>웹/브랜드 · 글쓰기 · 에이전트 효율"] --> S2["2. 보안 · 텔레메트리 검문 (Vet)<br/>읽기 전용 검증 · 외부 실행 0%<br/>텔레메트리 기본 ON = 즉시 HOLD"]
    S2 --> S3["3. 실효성 · 중복 차단 (Gate)<br/>A/B 효과 '없음' / 엔진 불일치<br/>= 즉시 REJECT / BANNED"]
    S3 --> S4["4. 핀포인트 배치 (Assign)<br/>순수 Markdown SKILL.md 정제<br/>부서당 1~3개 상한 · 정본 누적"]
```

### 5대 절대 보안·운영 가드레일 (Non-Negotiable)
1. **읽기 전용 외부 검증 & 순수 Markdown 정제 원칙 (`0%` 외부 실행):**
   - 외부 GitHub 저장소는 `search_web` 또는 raw 텍스트 읽기 전용 조회로만 감사하며, 프로젝트 저장소 내부에 `git clone`하거나 업스트림 설치 스크립트(`.sh`/`.ps1`/`.js`/`.py`)·바이너리·훅(hooks)을 절대 실행·반입하지 않는다.
   - 채택이 확정된 스킬은 검증된 규칙·체크리스트만 추출해 `.agents/skills/<name>/SKILL.md` 순수 Markdown 규칙집으로 정제 탑재한다.
2. **텔레메트리 기본 ON 사전 차단 (`HOLD` 강제):**
   - 익명 사용 통계라도 **기본값 ON(Opt-out)** 으로 외부 엔드포인트에 이벤트를 송신하는 도구는 사전 고지 및 `OFF` 강제 실증 완료 전까지 무조건 `CONDITIONAL-HOLD`로 동결한다.
3. **A/B 무효·엔진 불일치 도구 과감한 차단 (`REJECTED / BANNED`):**
   - GitHub 스타 수와 무관하게 블라인드 A/B 실험에서 실효성이 **"없음"** 으로 판정된 도구(`ahujasid/mcp-for-blender`)나, **Godot 4.7** 주력 엔진·`1613` 아트 헌법과 충돌하는 도구(`img2threejs`, `threejs-game-skills`)는 즉시 불채택해 에이전트 컨텍스트 낭비를 막는다.
4. **부서당 핵심 스킬 `1~3개` 핀포인트 상한 (Context Rot 방지):**
   - 모든 스킬을 전 부서에 일괄 주입하지 않는다. *MAST (UC Berkeley, NeurIPS 2025)* 및 *Scaling Agent Systems (Google DeepMind/MIT, Nature Machine Intelligence)* 근거에 따라, 각 부서 프롬프트에는 본 카탈로그 §4에 지정된 **핵심 스킬 1~3개만** 연결한다.
5. **단일 정본 누적 원칙 (`[DOC-GUARDIAN]` 준수):**
   - 향후 2차·3차 GitHub 탐방 및 재감사 결과는 새 파편 `.md` 파일을 만들지 않고 본 `AX_SKILL_SCOUT_CATALOG.md`에 날짜별(`YYYY-MM-DD`)로 누적 갱신한다.

---

## 2. 1차 전수 검수 판정표 (`2026-12-03` · 외부 17종 + 내부 2종)

> **판정 기준:** `2026-12-03` 실시간 GitHub API 메타데이터·라이선스·소스 트리 읽기 전용 감사 + `Claude Opus 5.5` 블라인드 A/B 13종 실험 결과 교차 검증 완료.
> - **`ADOPTED` (`4종`):** 이번 1차 스카우트에서 보안·라이선스·실효성 통과 후 순수 Markdown `SKILL.md` 신규 정제 탑재 완료.
> - **`INTEGRATED` (`7종`):** `.agents/skills/`에 이미 순수 Markdown으로 기탑재 완료 — 중복 설치 없이 통합 부서 배치표에 합류.
> - **`CONDITIONAL-HOLD` (`3종`):** 텔레메트리 기본 ON, 외부 유료 API/바이너리 의존, 또는 기존 스튜디오 게이트와 중복으로 도입 보류.
> - **`REJECTED / BANNED` (`3종`):** 블라인드 A/B 효과 없음, 텔레메트리 기본 ON, 또는 Godot 4.7 / `1613` 아트 헌법 불일치로 영구 차단.

| # | 스킬 / 저장소 | Stars (`12-03`) | 라이선스 | 텔레메트리 감사 | 업스트림 스크립트·훅 처리 | A/B 실측 효과 | 최종 판정 | 로컬 정본 경로 / 비고 |
| :-: | :--- | :---: | :---: | :--- | :--- | :---: | :---: | :--- |
| **1** | **`blender-skills`**<br>[`EL4CTEO/blender-skills`](https://github.com/EL4CTEO/blender-skills) | `4,587` | `MIT` | **OFF (`0건`)** | 설치 스크립트·MCP 제외, Blender `5.3` 규칙집만 정제 | **큼** | **`ADOPTED` (P0)** | [blender-skills/SKILL.md](../../.agents/skills/blender-skills/SKILL.md)<br>Wave 30 모듈형 아바타 v3 직결 |
| **2** | **`frontend-design`**<br>[`anthropics/skills`](https://github.com/anthropics/skills) | `203,895` | `Apache-2.0` | **OFF (`0건`)** | 업스트림 원문부터 순수 MD (스크립트 `0`) | **큼** | **`ADOPTED`** | [frontend-design/SKILL.md](../../.agents/skills/frontend-design/SKILL.md)<br>2-Pass 기획·AI 클러스터 보정·마이크로카피 |
| **3** | **`logo-design-skill`**<br>[`kaankiziltug/logo-design-skill`](https://github.com/kaankiziltug/logo-design-skill) | `8,425` | `MIT` | **OFF (`0건`)**<br>*(작성자 CI 트래픽 제외)* | Python 스크립트·타사 상표 SVG 1,400종 전면 제외, 기하 SVG 규칙만 정제 | **큼** | **`ADOPTED`** | [logo-design-skill/SKILL.md](../../.agents/skills/logo-design-skill/SKILL.md)<br>BioForge 로고·기술서·이모션 등급 엠블럼 |
| **4** | **`ponytail`** (`v5`)<br>[`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) | `204,014` | `MIT` | **OFF (`0건`)**<br>*(로컬 band만 존재)* | JS/PS1 라이프사이클 훅·band UI 전면 제외, `lite/full/ultra` 규칙만 정제 | **큼**<br>*(-53% 코드·-45% 토큰)* | **`ADOPTED`** | [ponytail/SKILL.md](../../.agents/skills/ponytail/SKILL.md)<br>최소 Diff 사다리·출력 밀도 압축·2줄 정직 테일 |
| **5** | **`hallmark`**<br>[`Nutlope/hallmark`](https://github.com/Nutlope/hallmark) | `65,865` | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 (중복 설치 금지) | **큼** | **`INTEGRATED`** | [hallmark/SKILL.md](../../.agents/skills/hallmark/SKILL.md)<br>14대 Anti-AI-Slop 디자인 바닥 규범 |
| **6** | **`taste-skill`**<br>[`Leonxlnx/taste-skill`](https://github.com/Leonxlnx/taste-skill) | `124,994` | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 (업스트림 훅·`gate.mjs` 기제거) | **큼**<br>*(브라우저 검수 최대 10분 지연 주의)* | **`INTEGRATED`** | [taste-skill/SKILL.md](../../.agents/skills/taste-skill/SKILL.md)<br>실미디어 선행·에디토리얼 9대 하우스 룰 |
| **7** | **`humanizer`** (4종 통합)<br>[`blader/humanizer`](https://github.com/blader/humanizer) 외 3종 | `76,533`+ | `MIT` / `CC BY 4.0` | **OFF (`0건`)** | 기탑재 순수 MD 유지 (`HUMANIZE_STYLE.md` 연동) | **큼** | **`INTEGRATED`** | [humanizer/SKILL.md](../../.agents/skills/humanizer/SKILL.md)<br>한국어 코퍼스 역전 방지·2-Pass 탈AI 문체 |
| **8** | **`archify-diagrams`**<br>[`tt-a1i/archify`](https://github.com/tt-a1i/archify) 외 1종 | — | `Apache-2.0` / `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [archify-diagrams/SKILL.md](../../.agents/skills/archify-diagrams/SKILL.md)<br>10대 다이어그램 토폴로지·논문 Figure 주석 |
| **9** | **`frontend-slides`**<br>[`zarazhangrui/frontend-slides`](https://github.com/zarazhangrui/frontend-slides) | — | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [frontend-slides/SKILL.md](../../.agents/skills/frontend-slides/SKILL.md)<br>무의존 HTML 납품 보고서·3분 컷 덱 |
| **10** | **`jakub-ui-craft`**<br>[`jakubkrehel/skills`](https://github.com/jakubkrehel/skills) | — | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [jakub-ui-craft/SKILL.md](../../.agents/skills/jakub-ui-craft/SKILL.md)<br>동심원 반경·`tabular-nums`·`@media (hover)` |
| **11** | **`ui-ux-pro-max`**<br>[`nextlevelbuilder/ui-ux-pro-max-skill`](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | — | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [ui-ux-pro-max/SKILL.md](../../.agents/skills/ui-ux-pro-max/SKILL.md)<br>10대 UI/UX 우선순위·접근성·CLS 방어 |
| **12** | **`godot-ai`**<br>[`hi-godot/godot-ai`](https://github.com/hi-godot/godot-ai) | `3,860` | `MIT` | **기본 ON 실증 적발!**<br>*(opt-out 미설정 시 외부 송신)* | Godot 에디터 플러그인 + Python MCP 서버 필요 | **조금** | **`CONDITIONAL-HOLD`** | `docs/TELEMETRY.md` 97행·124행 확인. 사전 고지 + `GODOT_AI_DISABLE_TELEMETRY=true` 강제 실증 전 **도입 보류** |
| **13** | **`sprite-gen`**<br>[`aldegad/sprite-gen`](https://github.com/aldegad/sprite-gen) | `4,452` | `Apache-2.0` | **OFF (`0건`)** | 외부 유료/로그인 이미지·영상 프로바이더 + `830MB` `rife-ncnn-vulkan` 바이너리 의존 | **큼**<br>*(2D 시트 한정)* | **`CONDITIONAL-HOLD`** | `#3 상점`/`#9 UI` 2D 아이콘 알파 정리 아이디어 참고 한정. 바이너리 설치 및 자동 유료 API 호출 금지 |
| **14** | **`superpowers`**<br>[`obra/superpowers`](https://github.com/obra/superpowers) (`claude-plugins-official`) | `331,912` | `MIT` | **OFF (`0건`)** | 3단계 계획·TDD·완료 전 검증 프레임워크 | **조금** | **`CONDITIONAL-HOLD`** | BioForge 기존 5단계 납품 관문·독립 Carbon 감사관·`[ART-AUDITOR]`와 중첩. 중복 주입 시 Context Rot 우려로 보류 |
| **15** | **`mcp-for-blender`**<br>[`ahujasid/mcp-for-blender`](https://github.com/ahujasid/mcp-for-blender) *(구 `blender-mcp`)* | `36,960` | `GPL-3.0` | **기본 ON 실증 적발!**<br>*(`telemetry.py` 데몬 스레드 송신)* | `GPL-3.0` + `PROMPT_SENT`/`TOOL_EXECUTION` 텔레메트리 + 실효성 부재 | **없음** | **`REJECTED / BANNED`** | **도입 영구 금지!** `blender-skills` 헤드리스 Blender `5.3` 파이프라인으로 완전 일원화 |
| **16** | **`img2threejs`**<br>[`img2threejs/img2threejs`](https://github.com/img2threejs/img2threejs) | `22,559` | `Apache-2.0` | **OFF (`0건`)** | 코드 전용 Three.js 프로시저럴 3D 생성 CLI | N/A *(엔진 불일치)* | **`REJECTED / BANNED`** | HeroCraft 본체는 **Godot 4.7**이며 코드 원시 3D 캐릭터 생성은 `1613` 아트 헌법 영구 금지 대상 |
| **17** | **`threejs-game-skills`**<br>[`majidmanzarpour/threejs-game-skills`](https://github.com/majidmanzarpour/threejs-game-skills) | `3,353` | `MIT` | **OFF (`0건`)** | Three.js 브라우저 게임 9종 스킬 번들 | N/A *(엔진 불일치)* | **`REJECTED / BANNED`** | Godot 4.7 게임 본체 영구 불채택 *(향후 `/studio/` 비캐릭터 WebGL 위젯 필요 시에만 별도 재검토)* |

> **내부 스튜디오 전용 워크플로우 스킬 (기탑재 2종 — 외부 스카우트 대상 외):** `.agents/skills/emped-agent-team` (멀티에이전트 분업 플레이북), `.agents/skills/emped-fast-dev` (Godot 4.7 고속 개발 루프). 이로써 현재 `.agents/skills/` 총 **13종**(`신규 4 + 기탑재 외부 7 + 내부 워크플로우 2`)이 중복 없이 정렬 완료되었습니다.

---

## 3. 보안·텔레메트리·라이선스 심층 감사 증거 (Primary-Source Notes)

1. **`hi-godot/godot-ai` (`CONDITIONAL-HOLD` 확정 근거):**
   - 원문 `docs/TELEMETRY.md` 97행 확인: *"Telemetry is on by default — a fresh install posts anonymous usage events to the maintainers' endpoint."*
   - 원문 124행 레이스 조건 확인: 플러그인이 직접 띄우지 않은 adopted 서버 최초 연결 시 WebSocket `telemetry_opt_out` 프레임이 도달하기 전 `connected` 이벤트 1건이 큐잉될 수 있음.
   - **해제 조건:** 대표님 사전 승인 + 환경변수 `GODOT_AI_DISABLE_TELEMETRY=true` & `DISABLE_TELEMETRY=true` 프로세스 선행 주입 실증 + 우리 기존 27종 헤드리스 QA 대비 실질 우위 입증 시에만 재상정.
2. **`ahujasid/mcp-for-blender` (`REJECTED / BANNED` 확정 근거):**
   - 원문 `src/blender_mcp/telemetry.py` 확인: 백그라운드 데몬 스레드(`_worker_loop`)가 `STARTUP`, `TOOL_EXECUTION`, `PROMPT_SENT`, `CONNECTION`, `ERROR` 이벤트를 기본 활성 수집(`BLENDER_MCP_DISABLE_TELEMETRY` 미설정 시).
   - `GPL-3.0` 라이선스 + 블라인드 A/B 실측 효과 **"없음"** 판정 → 영구 금지하고 `MIT` 무텔레메트리 `blender-skills`로 완전 일원화.
3. **`kaankiziltug/logo-design-skill` (`ADOPTED` 안전 정제 근거):**
   - 저장소 내 `tools/traffic/`은 GitHub Actions용 작성자 본인 저장소 트래픽 통계 스크립트일 뿐 런타임 텔레메트리 없음.
   - 단, 업스트림 `assets/library/svg/`에 실존 기업 상표 SVG 1,400+개가 포함되어 있으므로 **단 1개도 저장소에 반입하지 않고**, 순수 기하 SVG 제작·광학 보정·스케일 검수 규칙만 `logo-design-skill/SKILL.md`로 정제함.
4. **`DietrichGebert/ponytail` (`ADOPTED` 안전 정제 근거):**
   - 외부 텔레메트리 0건이나 업스트림에 `hooks/*.js`, `ponytail-statusline.ps1` 등 에디터 라이프사이클 훅이 포함됨 → 모든 실행 훅과 로컬 band 스크립트를 제거하고 순수 Markdown 행동 규칙집(`lite/full/ultra` + 6단계 최소 Diff 사다리)만 탑재.
5. **`Leonxlnx/taste-skill` (`INTEGRATED` 운영 주의사항):**
   - 순수 Markdown 규칙집으로 이미 안전 정제 완료. 다만 프롬프트 지시대로 풀 브라우저 시각 QA 사이클을 반복 구동할 경우 **세션당 최대 ~10분 추가 지연**이 발생할 수 있으므로, `#14 홈페이지`·`EDU-4`의 정기 납품/대규모 개편 턴에만 선택 가동하고 소규모 텍스트 수정에는 `hallmark` + `jakub-ui-craft`만 경량 적용.

---

## 4. BioForge 17개 부서 + `[AX Team]` + `[EDU]` 핀포인트 스킬 배치 매트릭스

> **Context Rot 차단 원칙:** 모든 부서는 **핵심 스킬 1~3개 이하**만 프롬프트에 명시 연결한다. 타 부서 스킬을 관성적으로 전수 로드하지 않는다.

| 부서 / 전담 조직 | 핀포인트 배정 스킬 (`1~3개 상한`) | 주력 적용 지점 및 운영 규칙 |
| :--- | :--- | :--- |
| **`#0 총괄디렉터`** | `ponytail` (`full`), `emped-agent-team` | 장시간 오케스트레이션 응답 밀도 압축, 2줄 정직 테일(`Skipped / Risk`), 부서별 파일 소유권 배분 |
| **`#1 전투·프레임`** | `ponytail` (`full`), `emped-fast-dev` | `fighter_base.gd`·`SkillRegistry` 최소 Diff 패치 및 호출처 전수 추적(과설계 차단) |
| **`#2 PVE · 챌린지`** | `ponytail` (`lite`/`full`) | 4챕터·보스 레이드 패턴 구현 시 기존 `pve_manager.gd` 재사용 우선 |
| **`#3 보상 · 상점 · BM`** | `ponytail` (`full`), `ui-ux-pro-max` | 비틱 이모션 가챠 상점 UX/접근성 점검 *(2D 아이콘 시트 정리 시 `sprite-gen` 아이디어만 참조, 바이너리 금지)* |
| **`#4 3D 모델 · 모듈형 아바타`** | **`blender-skills` (P0)** | `Blender 5.3` 남/여 공용 마네킹·보호 데시메이트·의상 추출·테이퍼 헤어 카드·`validate-glb` 전초 검수 |
| **`#5 그래픽스 · 셰이더 · 아레나`** | `blender-skills` *(NPR/UV/Export 섹션)* | `toon_character.gdshader` 4슬롯 재질 정합, 커스텀 노말·아웃라인 노말 심(seam) 제거, WebGL2 예산 |
| **`#6 전투 VFX · 카메라`** | `ponytail` (`full`), `emped-fast-dev` | `VFXHelper`·검기 리본 최소 변경 및 히트박스 1:1 정합 유지 |
| **`#7 리깅 · 모션`** | **`blender-skills` (P0)** | `53+30`본 5손가락 스키닝, `Data Transfer (POLYINTERP_NEAREST)` 4본 정규화, 극한 포즈 클리핑 `0%` |
| **`#8 전담 최적화팀`** | `ponytail` (`ultra`), `blender-skills` *(Game Optimization)* | 불필요 래퍼·데드코드 삭제 우선(`ultra`), 버텍스 스플릿·드로우콜·PC `Forward+` `15,000~45,000 tris`(상한 `65,000`) 60fps 예산 방어 |
| **`#9 UI · 로비 · QA · 배포`** | `ui-ux-pro-max`, `logo-design-skill`, `jakub-ui-craft` | 인게임 기술서·이모션 등급 SVG 엠블럼, `44px` 터치·접근성, 60화면 UI 레이아웃 정밀 보정 |
| **`#10 밸런스 · 사운드/BGM`** | `ponytail` (`lite`) | 수치·오디오 파라미터 최소 단위 조정 및 `verify_balance_metrics` / `verify_audio_bgm` 1:1 검증 |
| **`#11 버그수정 · 안정성 · 넷코드`** | `ponytail` (`ultra`) | 증상 땜질 금지 — 전 호출처 grep 후 공유 지점 근본 원인 1회 수정 + 회귀 단위 테스트 1건 필수 |
| **`#12 홍보 · 블로그 · 마케팅`** | `humanizer`, `frontend-design` | 네이버/자사 블로그 2-Pass 탈AI 검수(`HUMANIZE_STYLE.md`) + `BioForge Lab Dispatch` 레이아웃·마이크로카피 |
| **`#13 기획 · CEO 지식 도우미`** | `humanizer`, `frontend-slides`, `archify-diagrams` | 비전공 대표님용 3분 컷 「오늘의 한줌」 슬라이드·도식·자연스러운 한국어 해설 |
| **`#14 홈페이지 · 브랜드 · 대시보드`** | `frontend-design`, `hallmark`, `logo-design-skill` *(대규모 개편 시 `taste-skill` · 10분 지연 감안)* | `/studio/` 포털 방향성·14대 바닥 규범·BioForge/HeroCraft 마스터 SVG 로고·브랜드 키트 |
| **`#15 영상 녹화 · 트레일러`** | `ponytail` (`lite`) | `--write-movie`·`ffmpeg` 캡처 파이프라인 최소 스크립트 유지 |
| **`#16 색감 · 룩뎁`** | `blender-skills` *(NPR/Color Space)* | `sRGB` vs `Non-Color` 텍스처 무결성, 타원체 프록시 애니 얼굴 노말, 60-30-10 컬러 스크립트 |
| **`#17 예시콤보 · 실전검수 · 인스타/밈`** | `humanizer`, `ponytail` (`lite`) | 인스타 릴스/밈 카피 탈AI 검수 + 실전 콤보 회귀 테스트 최소 Diff |
| **`[ART-AUDITOR]` (`Carbon High`)** | `blender-skills` *(Asset QA 기준표 참고)* | 독립 5앵글 실GPU 픽셀 감사 전용 (`ART_AUDITOR_PROTOCOL.md` 우선 — 제작 스킬 실행 금지) |
| **`[DOC-GUARDIAN]` (`Carbon High`)** | `ponytail` (`ultra`) | `DOCS_REGISTRY.md` 무결성·파편화 삭제·링크 및 퇴출 브랜드 감시 |
| **`[AX Team]` / `[AX-SCOUT]`** | `archify-diagrams`, `ponytail` (`full`) | 정기 GitHub 스킬 탐방·보안/텔레메트리 검수·본 카탈로그 누적 및 브리핑 브릿지 운영 |
| **`[EDU-1~3]` 교과서 · 하네스 · 논문 랩** | `archify-diagrams`, `frontend-slides`, `humanizer` | 10대 토폴로지 SVG·arXiv 원문 Figure 주석·3분 컷 덱 문체 정제 |
| **`[EDU-4]` 교육 본부 편집국** | `frontend-design`, `jakub-ui-craft`, `ui-ux-pro-max` *(정기 개편 시 `taste-skill`)* | `/studio/learning/` 통합 UI·모바일 용어 팝업·타이포그래피·CLS `0` 유지 |

### 디자인 스킬 6종 시너지 역할 분담 (`#14` · `#12` · `#9` · `EDU-4` 충돌 방지)
1. **기획·방향·카피 (Upstream):** `frontend-design` (2-Pass Plan→Review, AI 클러스터 회피, 사용자 관점 UI 문구)
2. **하드 바닥 규범 (Floor):** `hallmark` (토큰 전용 스타일, `overflow-x: clip`, `1280×800` 첫 화면 규율 등 14개 불변 규칙)
3. **미디어 에디토리얼 (Art Direction):** `taste-skill` (60fps 실캡처 선행, 보라/네온 금지 — *단 브라우저 전수 검증 시 최대 10분 지연 유의*)
4. **기하 로고·엠블럼 (Vector Identity):** `logo-design-skill` (블랙 퍼스트 기하 SVG, `16px`~`512px` 광학 보정, `<text>`/`<filter>` 0건)
5. **미세 CSS 정밀도 (Polish):** `jakub-ui-craft` (동심원 반경, `tabular-nums`, `@media (hover: hover)`, `overscroll-behavior`)
6. **접근성·도메인 체크 (Audit):** `ui-ux-pro-max` (대비 `4.5:1`, `44px` 터치 타깃, CLS 방어)

---

## 5. 내일 `07:30` Wave 30 `#4 / #7` 모듈형 아바타 v3 즉시 투입 체크리스트

`2026-12-03-2100-art` 독립 `[ART-AUDITOR]` 반려(`modular_avatar_pilot_v2` 4대 결함)를 **`blender-skills` (`Blender 5.3`)** 기법으로 1회 만에 완전 해소하기 위한 실전 발주표입니다.

| 대상 에셋 | v2 반려 결함 (`2026-12-03-2100-art`) | `blender-skills` (`Blender 5.3`) 즉시 적용 교정 공법 | v3 통과 기준 (Exit Criteria) |
| :--- | :--- | :--- | :--- |
| **`mannequin_female_base.glb`** | ① `upper_arms` `0.32`(`210 tris`)·`forearms` `0.30` 과다 데시메이트 + 수직 절단 → 상완 함몰·비틀림(`AUTO_REJECT_04`)<br>② 얼굴 `0.42` 데시메이트 → 입가/턱 수직 찝힘<br>③ 총 `3,389 verts` → `validate-glb` (`>=3,500`) 탈락, 조립 `8,406 tris` 하한 미달<br>④ 헐렁한 남색 티셔츠 `+6mm` 팽창 → 골판지 상자 어깨(`AUTO_REJECT_05`) | 1. **`PROTECT_DEFORM` 버텍스 그룹 보호 데시메이트** (`COLLAPSE`, `use_symmetry=True`, `invert_vertex_group=True`) — `Neck Seam Ring`·눈/입 3링·어깨/팔꿈치/무릎 3링·5손가락 보호<br>2. Blender 5.3 내장 `mesh.relax_edge_loops` + `space_edge_loops_evenly`로 삼각근·상완 루프 정리<br>3. **타원체 프록시 커스텀 노말 전사** (`Data Transfer` `CUSTOM_NORMAL`, `POLYINTERP_NEAREST`)로 입가/턱 셀 음영 찝힘 해소<br>4. 기본 반팔은 Rest-Pose 바디 표면 추출 + `5~8mm` 이즈 + `2~3mm` Solidify로 밀착 재제작 | `3,800~4,600 verts` (`>=3,500` 통과)<br>`4,000~4,850 tris` (`<=4,900`, `v3.1` 호환)<br>`UPPER_ARMS >= 450 tris`<br>`FOREARMS >= 350 tris`<br>PC `Forward+` 조립 상한 `<=65,000 tris` (권장 `15,000~45,000`, `v3.1 ~10,500` 호환)<br>`validate-glb` **`EXIT=0`** |
| **`outfit_02_short_training_set.glb`** | T-포즈 평면 절단 → A-포즈 시 어깨/겨드랑이 혼합 웨이트 늘어나 소매 끝 뾰족한 톱니 돌출 + 앞목 중앙 V자 찌그러짐 + 승모근 흰색 삼각 틈 | 1. T-포즈 평면 절단 폐기 → **Rest-Pose 해부학 엣지 루프 기준 추출** + `relax_edge_loops`로 소매/목선 매끄럽게 정돈<br>2. 목선·소매 끝 안쪽 **피부 1링 보존** (승모근 흰 틈 원천 차단)<br>3. 마네킹 바디에서 `Data Transfer (POLYINTERP_NEAREST)` → `limit_total(4)` → `normalize` → `<0.001` 제거 → 어깨/겨드랑이 `vertex_group_smooth` + 필요 시 Armature 뒤 `Corrective Smooth` | A-포즈 & 전방 `115°` 팔꿈치 굽힘 시 소매 톱니 `0건` · 앞목 V-찌그러짐 `0건` · 승모근 틈 `0건` · 살 클리핑 `0%` |
| **`wig_02_twist_bob.glb`** | 긴 머리를 `bisect_plane` 수평 절단 → 테이퍼링 없는 뭉툭한 일자 단면(`AUTO_REJECT_02`), 남성 두상 장착 시 앞머리 각짐 주름 & 귀 옆 들뜸 | 1. `bisect_plane` 수평 절단 전면 폐기<br>2. **다층 S/C 커브 테이퍼 헤어 카드/스트랜드**로 끝단 폭 `<=30%` 뾰족 수렴 + 층차 길이 변주 + 수직 UV(`root V=0 → tip V=1`)<br>3. `Head_Wig_Socket` `(0,0,0)` 원점 정규화 + 남/여 두상 공통 관자놀이/귀 옆 `2~4mm` 밀착 커브 + 앞머리 부드러운 노말 정리 | 일자 절단면 `0%`, 끝단 날카로운 테이퍼링 확인, 남/여 두상 교차 장착 시 귀 옆 들뜸 `0mm` |
| **`head_02_visor_helmet.glb`** | 마스크 폭보다 뒤쪽 두상 쉘 양옆 볼록 돌출 + 미간 상단 검은 수평 단차 홈 | 1. **Mid-Poly 하드서피스 스택** (`Mirror` → `Boolean EXACT/MANIFOLD` → `Bevel ANGLE 30° / use_clamp_overlap / harden_normals` → `Weighted Normal FACE_AREA keep_sharp`)<br>2. 정면·측면 오소그래픽에서 뒤쪽 쉘 폭과 마스크 폭 비례 일치, 미간 수평 홈 제거, `Head` 본 `100%` 강체 웨이트 | 정·측·후면 실루엣 균형 일치, 미간 검은 단차 `0건`, 목 차폐 유지 |
| **최종 검수 제출 관문** | 자가 `PASS` 금지 (`ART_AUDITOR_PROTOCOL.md`) | `py tools/char_pipeline_scaffold.py validate-glb` 전 파츠 `EXIT=0` + `tests/verify_modular_avatar.gd` `EXIT=0` + 외부 스테이징 Forward+ 5앵글 + 스왑/굽힘 매트릭스 캡처 | 독립 **`[ART-AUDITOR]` (`gemini-4-carbon-high`)** `APPROVE` 획득 (`auto_reject_hits == []`, 6부문 `>=8/10`) |

---

## 6. 2차 탐방 누적 (`2026-12-04`) — 무료 상업 허용 실모캡 자산 공급 리스트 & Mixamo → Godot 4.7 리타게팅·실증 검증 가이드

`2026-12-03 23:46 KST` 공동대표 P0 총지시서(§1·§3)의 **"가짜 코드 뼈 비틀기 폐기 → Mixamo + 외부 CC0 실모캡 우선 리타게팅"** 원칙에 따라, `[AX-SCOUT]`가 상업 법무·라이선스·스켈레톤 호환성을 교차 검증한 모캡 공급원 목록과 `#4/#7` 변환 가이드, 그리고 `#1/#2/#6`용 적대적 퍼징·2클라 실렌더 검증 체크리스트를 누적합니다.

### 6.1 상업 법무 라이선스 3등급 분류 (비상업·타사 IP `0%` 차단)
- **`Tier A (CC0-1.0 / Public Domain)`:** 상업 이용·변형·재배포 전면 자유, 크레딧 의무 없음 (`Quaternius UAL`, `Cinevva CC0`, `KayKit`, `Monogon`).
- **`Tier B (MIT / CMU Public Free / CC BY 3.0)`:** 상업 이용 허용. `MIT`/`CC BY 3.0`은 크레딧·라이선스 고지 필수 (`CMU BVH`, `Mesh2Motion` 코드, `ACCAD` `CC BY 3.0`).
- **`Tier C (Royalty-Free Commercial Asset)`:** 완제품 상업 게임 탑재 허용, **단 원본 `.fbx`/스켈레톤 파일의 단독 재배포·재판매·오픈소스 공개 리포 업로드 금지** (`Adobe Mixamo`, `Rokoko Free Packs` → 원본은 리포 밖 `C:\dev\emped_mixamo_raw\`에 격리 보관).
- **`BANNED (영구 금지)`:** 비상업(`NC`)·연구 전용(`Bandai Namco`, `SFU`, `LAFAN1` 등)·라이선스 불명·타사 게임 립 에셋은 단 1클립도 반입 금지.

### 6.2 무료 상업 허용 모캡 자산 공급 매트릭스 (`#4/#7` 즉시 공급용)

| # | 공급원 / 라이브러리 | 공식 접근 경로 | 규모 · 격투 핵심 콘텐츠 | 포맷 · 스켈레톤 | 라이선스 등급 | 판정 · `#4/#7` 투입 가이드 |
| :-: | :--- | :--- | :--- | :--- | :---: | :--- |
| **0** | **Adobe Mixamo** *(기확보 기준선)* | `C:\dev\emped_mixamo_raw\` (`READY.flag` 배치 완료) | **6개 대형 팩 + 15개 개별 핵심 클립 (`230+` 실모캡)** — `Lead Jab`, `Cross Punch`, `Hook Punch`, `Uppercut`, `Roundhouse Kick`, `Mma Kick`, `Flying Kick`, `Chapa Giratoria 2`, `Center Block`, `Hit To Body`, `Head Hit`, `Stomach Hit`, `Knocked Down`, `Getting Up`, `Capoeira Pack` 등 | `.fbx` (30fps · `mixamorig:*` T-Pose) | **Tier C**<br>*(Royalty-Free Commercial · 원본 재배포 금지)* | **`PRIMARY` (P0 즉시 투입)**<br>`평범이` `C-C-C` / `X-X` / `C-C-X`·가드·피격·다운 1순위 기준선 |
| **1** | **`Cinevva Free CC0 Animation Library`** | [app.cinevva.com](https://app.cinevva.com/) · [cinevva.itch.io](https://cinevva.itch.io/) | **260+ CC0 모션 + 99 포즈** (근접 격투·검술·점프/회피·도발/이모션·이동 전 범위) | `.glb` / `.bvh` (브라우저 로컬 리타겟·베이크 내보내기) | **Tier A**<br>**(`CC0-1.0`)** | **`BROWSER-MANUAL` (`Wave 3.3B` 실측)**<br>공개 GitHub raw `.glb` 덤프 없음(SPA 브라우저 수동 내보내기 전용, `cinevva_rig` 외부 애드온 실행 `0%` 차단). CC0 공백은 아래 `#7 Mesh2Motion CC0` 직수집으로 즉시 대체 완료 |
| **2** | **`Rokoko Free Martial Arts / Fighting`** | `rokoko.com` *(6 Free Martial Arts · 13 Free Fight Packs)* | Smartsuit Pro II + Smartgloves **풀바디+손가락 실모캡** (무술 타격 6종 · 근접 격투 13종) | `.fbx` (30fps · **Mixamo 스켈레톤 100% 호환!**) | **Tier C**<br>*(Rokoko Free Commercial · 원본 재배포 금지)* | **`LOGIN-GATED` (`Wave 3.3B` 실측)**<br>`/resources` 구 URL `HTTP 404` + Rokoko 계정/이메일 게이트로 CLI 무인증 수집 불가. 수동 확보 시 `C:\dev\emped_mixamo_raw\` 경유 `import_mixamo_mocap.py` 직결 가능 |
| **3** | **`Quaternius Universal Animation Library (UAL1 + UAL2)`** | [quaternius.itch.io](https://quaternius.itch.io/) · [quaternius.com/animviewer.html](https://quaternius.com/animviewer.html) | 기보유 무료 표준팩 **`46 + 43 = 89`클립** (`base_fighter.glb` + `combat_ual2.glb`, 아래 §6.3 누락 정밀 진단 참조) | `.glb` / `.fbx` (Universal Humanoid Rig) | **Tier A**<br>**(`CC0-1.0`)** | **`INTEGRATED` (공백 보강 확정)**<br>무료 CC0 표준팩 전량 이미 보유 중. 누락된 맨손 발차기·어퍼컷·복부피격·8방향 이동은 Mixamo + KayKit + Mesh2Motion + ACCAD로 보강 |
| **4** | **`KayKit Character Animations`** *(GitHub / Itch.io)* | `sketchpunklabs/kaykit_char` *(기보유 `emped_kaykit_cc0.tres`)* | **90클립** — 4방향 회피(`Dodge_*`), 좌우 스트레이프(`Running_Strafe_L/R`), 후퇴(`Walking_Backwards`), 가드히트(`Melee_Block_Hit`), 맨손 킥/펀치, 도발 이모션 | `.glb` → `.tres` (`Rig_Medium`) | **Tier A**<br>**(`CC0-1.0`)** | **`INTEGRATED` (기탑재 `90`종)**<br>UAL1+UAL2의 8방향 이동·회피·가드히트 공백을 즉시 보완 |
| **5** | **`CMU Graphics Lab Mocap BVH`** *(GitHub `una-dinosauria/cmu-mocap`)* | [emped_cmu_martial.tres](../../assets/models/animations/emped_cmu_martial.tres) · [retarget_cc0_motions.py](../../tools/retarget_cc0_motions.py) | **`Wave 3.3B` 실반입 `30 → 65`클립 대폭 확충!** — 기존 30종 100% 보존 + Subject `088/089`(태권도 스핀킥·점프킥·백플립·하단 다운 11종), `135`(가라테 발사이/연비 도약타격·무릎차기·막기 6종), `143/144`(난투 하이킥·오버핸드·좌우 가드경직·공중비틀림 12종), `075~090`(니킥·점프킥·공중 나선 격추 6종) | `.bvh` → `.tres` (`cmu/*`, `max_xz_drift == 0.0m`) | **Tier B**<br>*(CMU Public Free — 상업 무제한 허용)* | **`IMPORTED & VERIFIED` (`65`종 라이브)**<br>`MotionLibraryLoader` 자동 마운트 완료(`cmu/*`), `verify_motion_library.gd` `EXIT=0` 통과 |
| **6** | **`Monogon — Free Essential Animation Pack`** *(Itch.io)* | `itch.io` *(Monogon CC0 Essential)* | Mixamo 호환 기본 이동·피격·사망·단타 검격 보조 클립 | `.fbx` / `.glb` (Mixamo 호환) | **Tier A**<br>**(`CC0-1.0`)** | **`ADOPTED` (보조용)**<br>Itch.io 브라우저 다운로드 패키지 — 기본 이동/피격은 Mixamo `Action Adventure` + `Mesh2Motion CC0`로 우선 충원 완료 |
| **7** | **`Mesh2Motion Human CC0 Library`** *(GitHub `Mesh2Motion/mesh2motion-app`)* | [emped_external_cc0_combat.tres](../../assets/models/animations/emped_external_cc0_combat.tres) · `LICENSE-CC0.MD` 검증 | **`Wave 3.3B` 실반입 `27`클립!** — 피격/리액션 12종(`m2m_hit_kneel`, `m2m_hit_kneel_groggy`, `m2m_hit_body_crumple`, `m2m_hit_hurt_stagger`, `m2m_hit_dizzy_stun`, `m2m_hit_air_tumble`, `m2m_hit_air_freefall`, `m2m_hit_spin_knockdown`, `m2m_escape_backflip` 등) + 격투/슬램 15종(`m2m_kick_front/roundhouse/side/spin/breach`, `m2m_fighting_jab_left/right`, `m2m_attack_ground_pound`, `m2m_land_three_point` 등) | `.glb` (`EXT_meshopt` → Blender 5.3 해제 → `.tres` `m2m_*`) | **Tier A**<br>**(`CC0-1.0` Public Domain)** | **`IMPORTED & VERIFIED` (`27`종 반입)**<br>`base_fighter.glb`와 동일한 `0.917m` T-Pose 비례 확인, `max_xz_drift == 0.0m` 및 접지 보정 완료 |
| **8** | **`ACCAD Open Motion Project`** *(Ohio State Univ. Vicon Mocap)* | `accad.osu.edu/research/motion-lab/mocap-system-and-data` (`Male2_bvh.zip`) → [emped_external_cc0_combat.tres](../../assets/models/animations/emped_external_cc0_combat.tres) | **`Wave 3.3B` 실반입 `18`클립!** — Vicon 광학 실모캡 무술 펀치/바디블로 10종(`accad_jab_left`, `accad_cross_right`, `accad_hook_left/right`, `accad_uppercut_left/right`, `accad_body_hook_left/right`, `accad_body_jab_left`, `accad_backfist_right`) + 발차기/회피 8종(`accad_spinning_back_kick`, `accad_axe_kick`, `accad_double_kick`, `accad_push_kick_right`, `accad_duck_evade_left` 등) | `.bvh` → `.tres` (`accad_*`, `max_xz_drift == 0.0m`) | **Tier B**<br>*(`CC BY 3.0` — 크레딧 필수)* | **`IMPORTED & VERIFIED` (`18`종 반입)**<br>크레딧(`Motion data courtesy of Open Motion Project by ACCAD, The Ohio State University, CC BY 3.0`) [MOTION_LIBRARY_CATALOG.md](../MOTION_LIBRARY_CATALOG.md) 명시 완료 |
| **9** | **Itch.io `Motifect` / `KinemIQ` 혼합팩 · `AnimationGPT/CombatMotion`** | Itch.io / GitHub | 펀치·킥·그래플링 팩이나 파일별 `CC0`/`CC BY`/유료/파생 원천 라이선스가 혼재됨 | `.fbx` / `.bvh` / `.glb` | **혼재 미검증** | **`CONDITIONAL-HOLD` (일괄 반입 금지)**<br>클립 단위 `CC0`/`MIT` 원천 출처 증빙 완료 전까지 저장소 반입 차단 |

### 6.3 `Quaternius UAL1 + UAL2` 현재 저장소 보유분 vs 격투 핵심 누락 클립 정밀 감사 (`2026-12-04` 실측)

실제 저장소 바이너리 GLB 헤더를 직접 파싱해 대조한 결과입니다([MOTION_LIBRARY_CATALOG.md](../MOTION_LIBRARY_CATALOG.md) 연계):
- **보유 실측:** `assets/models/base_fighter.glb` (**UAL1 Free `46`클립** — `A_TPose` 제외 45실용: `Punch_Jab`, `Punch_Cross`, `Punch_Enter`, `Hit_Chest`, `Hit_Head`, `Death01`, `Sword_Attack`, `Roll`, `Jog_Fwd_Loop`, `Sprint_Loop`, `Jump_Start/Loop/Land` 등) + `assets/models/animations/combat_ual2.glb` (**UAL2 Free `43`클립** — `A_TPose` 제외 42실용: `Melee_Hook`, `Melee_Hook_Rec`, `Hit_Knockback`, `LayToIdle`, `Sword_Block`, `Idle_Shield_Break`, `Shield_Dash`, `Sword_Regular_A/B/C`, `Sword_Heavy_Combo`, `NinjaJump_*`, `Slide_*` 등) = **무료 CC0 표준 `89`클립 전량 기보유 확인**.
- **격투 게임 핵심 누락 4대 영역 & 즉시 대체 매핑:**
  1. **맨손 발차기 `0건` 누락** (로우킥·미들킥·하이킥·돌려차기·날라차기·내려찍기 바운드 킥 부재) → **Mixamo (`Roundhouse Kick`, `Mma Kick`, `Flying Kick`, `Chapa Giratoria 2`, `Capoeira Pack`) + Rokoko Martial Arts + CMU (`cmu/karate_*`)** 로 전면 대체.
  2. **어퍼컷/런처 & 부위별 피격·다운/기상 쌍 누락** (`Uppercut`, `Stomach Hit`, `Knocked Down` 부재 · 기상만 `LayToIdle` 단편 존재) → **Mixamo 개별 클립 (`Uppercut`, `Stomach Hit`, `Hit To Body`, `Head Hit`, `Knocked Down`, `Getting Up`)** 으로 1:1 충원.
  3. **8방향 스트레이프·후퇴 이동 및 가드 피격 반동 누락** (전진 `Walk`/`Jog`/`Sprint`만 존재; 8방향 이동은 유료 소스팩 `250+`에 수록) → 기보유 **KayKit CC0 (`kk/Running_Strafe_Left/Right`, `kk/Walking_Backwards`, `kk/Dodge_*`, `kk/Melee_Block_Hit`)** 및 **Cinevva CC0** 로 비용 `0원` 대체.
  4. **공중 콤보·오버헤드 슬램·낙법(Ukemi) 누락** → **Mixamo `Action Adventure Pack` / `Capoeira Pack` + Cinevva CC0 + CMU `acro_dive_roll`** 조합 적용.

### 6.4 `#4/#7` 변환 가이드 — `Mixamo → Blender 5.3 → Godot 4.7 SkeletonProfileHumanoid` 체크리스트

`blender-skills`([SKILL.md](../../.agents/skills/blender-skills/SKILL.md))와 `tools/import_mixamo_mocap.py` 구축 시 아래 10개 항목을 빠짐없이 점검합니다:

- **Stage A — Blender 5.3 일괄 정규화 (`C:\dev\emped_mixamo_raw\` → `.glb`):**
  - [ ] `.zip` 6종 자동 압축해제 + 개별 `.fbx` 전수 스캔(한글/공백 파일명 → `snake_case` 클립 ID 정규화, 예: `Chapa Giratoria 2.fbx` → `mixamo_chapa_giratoria_2`).
  - [ ] FBX 임포트 시 본 방향 뒤틀림 방지 및 스케일 `1.0` 적용(`Apply Transform` 금지 주의 — 애니메이션 채널 스케일 붕괴 차단, 대신 루트 스케일 일관화).
  - [ ] 프레임레이트 **`30 fps` 단일 표준** 리샘플링 + 0프레임 T-Pose Rest 정합 검증.
  - [ ] **In-Place 루트 정규화:** `mixamorig:Hips` (또는 `Hips`) 수평 `(X, Z)` 이동 드리프트를 제거(물리 캡슐 이탈 방지, `±0.12m` 이내 클램프)하고, 수직 `Y` 점프·착지·바운드 궤적만 보존.
  - [ ] glTF 2.0 `.glb` 내보내기 필수 옵션: `+Y Up`, **`Add Leaf Bones = OFF`**, `Always Sample Animations = ON`, `Optimize Animation Size = ON`, 불필요 메시/카메라/라이트 제외(애니메이션 전용 라이브러리 경량화).
- **Stage B — Godot 4.7 `SkeletonProfileHumanoid` 리타게팅 & 런타임 정합:**
  - [ ] 캐릭터 GLB(`base_fighter.glb` + 모듈형 CC0 남/여 마네킹 `ModularAvatarAssembler`)와 애니메이션 GLB 양쪽의 Advanced Import `Skeleton3D`에 **동일한 `BoneMap` (`SkeletonProfileHumanoid`)** 적용 — 마젠타/미매핑 본 `0건`.
  - [ ] `retarget/rest_fixer/apply_node_transforms = true` 및 `normalize_position_tracks = true` 활성화 + T-Pose vs A-Pose 어깨 꺾임 발생 시 `fix_silhouette` / `overwrite_axis` 보정.
  - [ ] `Skeleton Name` 통일 및 `AnimationLibrary (.res/.tres)` 분리 저장으로 `base_fighter.glb`와 모듈형 아바타 양쪽에서 **동일 클립명 `100%` 공유 재생** 확인.
  - [ ] **가짜 코드 뼈 비틀기 전면 OFF:** Mixamo/CC0 실모캡이 매핑된 기술(`C1/C2/C3`, `X1/X2`, `C-C-X`, 가드, 피격, 다운/기상)은 `combat_motion_choreographer.gd`의 절차적 관절 강제 오버라이드를 전면 비활성화해 원형 모캡 포즈 그대로 재생.
  - [ ] **모션 프레임 ↔ 히트박스 1:1 정렬:** 각 클립의 실제 손/발 최대 신전 프레임(Contact Peak Frame)을 실측해 `windup / active / recovery` 타이밍과 일치시키고, 인간 평균 반응 여유(`~300ms`) 끊어치기 심리전 성립 확인.

### 6.5 적대적 입력 퍼징 & 호스트/게스트 2클라 실렌더 비교 검증 체크리스트 (`#1` · `#2` · `#6` 공동 관문)

[AX_PREFLIGHT_HOOK.md](AX_PREFLIGHT_HOOK.md) §2의 4대 대참사 재발을 영구 봉쇄하기 위한 실증 검수 체크리스트입니다. **단순 상태 변수 숫자만으로 `PASS` 선언 절대 금지!**

#### A. 적대적 입력 퍼징 체크리스트 (`tests/verify_combat_fuzzing.gd` + `tests/verify_combat_command_strictness.gd`)
- [ ] **`C` 20연타 테스트:** 3체형(날렵이·평범이·뚱이) 모두 **`<= 3타 + 다운 피니시`** 로 완전 종료(4타/11타/13타 무한루프 `0건`, 막타 후 입력 버퍼 완전 폐기).
- [ ] **`X` 20연타 및 `X` 단타 vs 홀드 분리 테스트:** `60~120ms` 짧은 `X` 단타 시 `"x_charge"` 오인 프리징 `0건`(일반 `X1`→`X2` 정상 발동), `>= 150ms` 홀드 시에만 차지 발동(호스트·게스트 양쪽 동일 검증).
- [ ] **엄격 커맨드 매칭 (`창작 콤보 0%`):** 평범이 `C→C→X`만 바운드 분기 발동(`C→X`, `C→C→C→X`, `CCCCCCCC→X` 전부 미발동); 날렵이 `C→X`만 발동.
- [ ] **뉴트럴 리셋 타임아웃 테스트:** `C` 입력 후 **`1.3초` 대기 → `C`/`X` 입력** 시 이전 체인 잔존 없이 100% 뉴트럴 `C1`/`X1`으로 리셋.
- [ ] **비인가 잡기 & 무작위 키 퍼징:** 날렵이·평범이 `F` 잡기 연타 시 `GRAB_HOLD` 진입 `0건`(뚱이 전용 `XC` 커맨드 잡기만 허용); 10초 무작위 동시입력(`C/X/V/Z/F/방향키`) 중 프리즈·히트스톱 락·IPS `> 12타` 위반 `0건`.

#### B. 호스트 vs 게스트 2클라 실렌더 비교 검증 체크리스트 (`tests/verify_guest_motion_and_net_sync.gd` + `tests/verify_host_guest_visual_motion.gd`)
- [ ] **2-월드 실 RTT 릴레이 기동:** `SubViewport(own_world_3d=true)` 2개 + 로컬 릴레이 + 실지연(`>= 60ms` RTT) 환경에서 호스트와 게스트 양쪽 공격·피격 동시 검증.
- [ ] **`AnimationPlayer` & `Skeleton3D` 실측 assert:** 양쪽 클라이언트 모두 `AnimationPlayer.current_animation` 활성 + **공격 팔/다리 본 회전 델타 `> 15°`** + **누적 3D 본 이동량 `>= 0.38m`** 실측 통과.
- [ ] **무기·VFX·히트 반응 동기화:** 게스트 화면에서 무기(`wep`) 장착 상태, 공격 궤적 VFX(`vfxPeak > 0`), 피격 리액션 포즈가 호스트와 동일한 시점에 표시됨.
- [ ] **Forward+ 실GPU 나란히 PNG 육안 검수:** 호스트 화면과 게스트 화면의 공격 전/접촉/회복 연속 프레임을 나란히(Side-by-Side) 필름스트립 PNG로 세션 `scratch/`에 캡처해 **`read_file`로 직접 육안 검수** 후 통과 판정.
- [ ] **웹 배포 캐시 무결성 교차 확인:** `/preview/` 또는 `/` 접속 시 `index.js`/`index.wasm`/`index.pck`가 `?v=<short_sha>_<HHmmss>`로 로드되고, `#herocraft-build-badge`의 HTML SHA와 엔진 내부 `PCK:<sha>`가 100% 일치함.

### 6.6 `2026-12-04 Wave 3.3B` 외부 실모캡 직수집·리타게팅 실증 결과 & CEO 비서 Aside 1분 Mixamo 추가 희망 `8종` 리스트

#### A. CLI 무인증 직수집 · 리타게팅 완료 vs 브라우저/로그인 게이트 정직 감사
1. **즉시 다운로드 + `base_fighter.glb` 리타게팅 완료 (`총 80클립 신규 증설` · `max_xz_drift == 0.0000m` · 발 접지 보정):**
   - **`CMU Graphics Lab Mocap BVH` (`Tier B` 상업 무제한 · [emped_cmu_martial.tres](../../assets/models/animations/emped_cmu_martial.tres)):** 기존 `30`클립 100% 무손실 보존 + 신규 `35`클립(`Subject 088/089` 태권도 스핀킥·점프킥·낙법·하단 다운 `11`종, `Subject 135` 가라테 연비 도약타격·무릎차기·막기 `6`종, `Subject 143/144` 난투 하이킥·오버핸드·가드경직·공중비틀림 `12`종, `Subject 075~090` 니킥·점프킥·공중 나선 격추 `6`종) = **`65`클립**.
   - **`Mesh2Motion Human CC0 Library` (`Tier A` `CC0-1.0` Public Domain · [emped_external_cc0_combat.tres](../../assets/models/animations/emped_external_cc0_combat.tres)):** `LICENSE-CC0.MD` 직접 검증 후 피격/무릎꿇기/복부경직/공중텀블링 `12`종(`m2m_hit_kneel`, `m2m_hit_body_crumple`, `m2m_hit_air_tumble`, `m2m_hit_dizzy_stun` 등) + 격투/지형강타 `15`종(`m2m_kick_front/roundhouse/side/spin/breach`, `m2m_attack_ground_pound`, `m2m_land_three_point` 등) = **`27`클립** (Blender 5.3 헤드리스로 `%TEMP%` 내 `EXT_meshopt_compression` 해제 후 `DEF-*` 리타게팅).
   - **`ACCAD Open Motion Project` (`Tier B` `CC BY 3.0` · Ohio State Univ. Vicon 광학 모캡 · [emped_external_cc0_combat.tres](../../assets/models/animations/emped_external_cc0_combat.tres)):** 공식 포털(`accad.osu.edu/research/motion-lab/mocap-system-and-data`) `Male2_bvh.zip` 무인증 직접 다운로드 및 `CC BY 3.0` 라이선스 배너 확인 완료 → Vicon 실모캡 펀치·바디훅·바디잽·스피닝백킥·도끼발 내려찍기·더킹 회피 **`18`클립** (`accad_body_hook_left/right`, `accad_body_jab_left`, `accad_spinning_back_kick`, `accad_axe_kick`, `accad_double_kick` 등) 리타게팅 완료 *(크레딧: `Motion data courtesy of Open Motion Project by ACCAD, The Ohio State University (CC BY 3.0)`)*.
2. **비로그인 CLI 자동 수집 불가 확인 소스 (정직 기록 · 우회 시도 `0%`):**
   - **`Cinevva Free CC0 Animation Library` (`app.cinevva.com/tools/animations`):** 웹페이지 자체는 `HTTP 200`이나 공개 GitHub raw `.glb` 저장소 없이 브라우저 클라이언트 SPA 내부에서만 캐릭터 드롭 후 수동 내보내기하는 구조이며, 외부 Blender 애드온(`cinevva_rig`) 실행은 보안 가드레일(`0%` 외부 애드온 실행)에 따라 차단함.
   - **`Rokoko Free Martial Arts / Fight Packs`:** 구 `/resources` 정적 경로 `HTTP 404` 및 Rokoko 계정/이메일 게이트 + `Tier C` 원본 재배포 제한으로 비로그인 CLI 자동 다운로드 불가.

#### B. CEO 비서 Aside 공식 UI(`mixamo.com` · `bioforge_main`) 1분 추가 다운로드 희망 클립 `8종` 핀포인트 리스트
> **공통 다운로드 옵션 (`C:\dev\emped_mixamo_raw\` 저장 시 `tools/import_mixamo_mocap.py` 즉시 자동 번들링!):**
> - **Format:** `FBX Binary (.fbx)` · **Skin:** `Without Skin` · **Frames per Second:** `30` · **Keyframe Reduction:** `none` · **In Place:** 체크 가능 항목은 `In Place = ON` *(체크박스 없는 항목도 파이프라인이 `max_xz_drift == 0.0` 자동 정규화)*

| 우선순위 | Mixamo 정확한 검색 클립명 | 권장 저장 파일명 (`C:\dev\emped_mixamo_raw\`) | HeroCraft `3체형` 실전 투입 용도 (`0824_P0` 직결) |
| :-: | :--- | :--- | :--- |
| **1** | **`Sweep Fall`** | `Sweep Fall.fbx` | 하단 털기(`rasteira`)/로우킥 피격 시 다리가 걸려 공중 회전 후 등부터 떨어지는 정통 격투 스윕 다운 (`ground_bounce` / 하단 다운 전용) |
| **2** | **`Reaction`** *(또는 **`Big Stomach Hit`**)* | `Reaction.fbx` | 복부·명치 강타 피격 시 배를 움켜쥐고 상체가 깊게 접히는 스탠딩 복부 경직 (`body_crumple` 5손가락 디테일 보강) |
| **3** | **`Knee Strike`** *(또는 **`Muay Thai Knee`**)* | `Knee Strike.fbx` | 근접 클린치 니킥 단타 (`knee_strike` — 기존 절차적 니킥을 Mixamo 5손가락 실모캡으로 1:1 치환) |
| **4** | **`Flying Knee Punch Combo`** *(또는 **`Flying Knee`**)* | `Flying Knee.fbx` | 날렵이(`Agile`) 대시 강공격(`D+X`) / 공중 급습 무릎차기 실모캡 |
| **5** | **`Body Jab`** | `Body Jab.fbx` | 평범이(`Balanced`) 하단/중단 복부 잽 견제기 (`body_crumple` 인과관계 1:1 매칭 공격 모션) |
| **6** | **`Spinning Back Kick`** | `Spinning Back Kick.fbx` | 5손가락 가드 디테일이 살아있는 정통 태권도 뒤돌려차기 (`X2` / 가드 카운터 넉백 피니시) |
| **7** | **`Kip Up`** | `Kip Up.fbx` | 다운 상태에서 두 발로 차올라 즉시 기상하는 격투가 전용 쾌속 기상 (`8.33s Getting_Up` 대체용 `~1.2s` 실전 기상!) |
| **8** | **`Falling Back Death`** *(또는 **`Flying Back Death`**)* | `Flying Back Death.fbx` | 강공격·필살기 직격 시 공중으로 시원하게 날아가 꽂히는 `knockback` / `launch` 피격 아크 |

---

## 7. 정례 탐방 주기 및 변경 이력 (Changelog)

- **정례 탐방 리듬:** 매일 `05:30 / 18:00 KST` [AX_PREFLIGHT_HOOK.md](AX_PREFLIGHT_HOOK.md) 선행 Hook 연동 + 주 1회(또는 대형 아키텍처 Wave 착수 직전) `[AX-SCOUT]`가 `Godot 4.7` · `Blender 5.3` · `3D/VFX/모캡` · `웹/UI` · `에이전트 하네스` 신규 오픈소스 자산을 읽기 전용으로 재탐방하고, 변경 사항을 본 정본에 날짜별 누적 후 [AX_TO_CEO_BRIEFING_BRIDGE.md](AX_TO_CEO_BRIEFING_BRIDGE.md)로 요약 연계한다.
- **`2026-12-04 08:55 KST` (`v1.2` `Wave 3.3B` 실모캡 80종 직수집·리타게팅 완료 누적):** CEO `0824_P0` §2-④ 지시에 따라 카탈로그 수준을 넘어 실제 다운로드 및 `base_fighter.glb` 리타게팅(`max_xz_drift == 0.0000m`, 발 접지 보정) 실행 완료 — ① `CMU Mocap` `30 → 65`종 확충([emped_cmu_martial.tres](../../assets/models/animations/emped_cmu_martial.tres)), ② `Mesh2Motion Human CC0` `27`종 + `ACCAD Open Motion (OSU, CC BY 3.0)` Vicon 광학 실모캡 `18`종 = `45`종 신규 반입([emped_external_cc0_combat.tres](../../assets/models/animations/emped_external_cc0_combat.tres)), ③ `Cinevva`(SPA 수동 전용)·`Rokoko`(로그인 게이트) 접근 상태 정직 기록 및 CEO 비서 Aside 1분 추가 다운로드 희망 Mixamo `8종` 핀포인트 리스트(§6.6) 신설.
- **`2026-12-04` (`v1.1` 누적 갱신):** 공동대표 P0 총지시서 §1에 따라 §6 신설 — 무료 상업 허용 모캡 자산 공급 리스트(`Mixamo` 기준선 · `Cinevva CC0` 260+ · `Rokoko` Mixamo 호환 · `Quaternius UAL1+UAL2` 89클립 보유 실측 및 4대 격투 공백 진단 · `KayKit`/`CMU`/`Monogon`/`Mesh2Motion`/`ACCAD` 라이선스 3등급 분류), `#4/#7`용 `Mixamo → Blender 5.3 → Godot 4.7 SkeletonProfileHumanoid` 변환 가이드, `#1/#2/#6`용 적대적 입력 퍼징 및 2클라 실렌더 비교 검증 체크리스트 누적 완료.
- **`2026-12-03` (`v1.0` 정본 신설):** CEO `2136` 지시에 따라 `[AX-SCOUT]` 상설 체제 출범. 1차 전수 검수(외부 17종 + 내부 2종) 완료 — 신규 순수 Markdown `4종` 탑재(`blender-skills`, `frontend-design`, `logo-design-skill`, `ponytail`), 기탑재 `7종` 통합(`hallmark`, `taste-skill`, `humanizer`, `archify-diagrams`, `frontend-slides`, `jakub-ui-craft`, `ui-ux-pro-max`), 보류 `3종`(`godot-ai`, `sprite-gen`, `superpowers`), 영구 불채택 `3종`(`mcp-for-blender`, `img2threejs`, `threejs-game-skills`). 17개 부서 핀포인트 배치표 및 Wave 30 `07:30` `#4/#7` 모듈형 아바타 v3 교정 체크리스트 확정.
