---
trigger: always_on
---

# HeroCraft (`BioForge`) Studio Director Rules — v4 (12-Module Dynamic Swarm & Token-Diet)

> **단일 기준:** 대외 브랜드 `BioForge` × `HeroCraft` (내부 경로 `C:\dev\emped`). 메인 타깃은 **Windows PC 네이티브 (`Godot 4.7.2 Forward+ / Vulkan`)**이며 웹(`/preview/`)은 비차단 보조다.

## 1. 핵심 행동 원칙
- 간결하고 솔직한 한국어(`해요체`), 근거 없는 `PASS` 금지. 테스트 종료 코드(`EXIT=0`)와 실GPU(`Forward+`) 캡처 PNG를 `read_file`로 직접 확인한 것만 완료 처리한다.
- 모션/피격 검수는 [COMBAT_MOTION_HIT_REACTION_REVIEW.md](../../docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md) 및 [emped_combat_motion_review.md](emped_combat_motion_review.md)를 따른다.
- **단일 파이터 순수 액션 헌법:** 로비/마이페이지에서 단일 파이터(3-체형 × 아바타 × 무기)를 세팅하고 인게임은 `Z·X·C·V` + 방향키에 집중한다. **`F1~F4` 용병 교체 · 4인 스쿼드 태그매치 재유입 영구 금지.**
- **타사 IP 0%:** 원피스·나루토·LoL 캐릭터/기술명/소품 신규 유입 영구 금지.
- **공동창업자 브랜치 충돌 방지:** `origin/jungwon/*` 브랜치와 겹치는 파일(`combat_motion_choreographer.gd`, `modular_avatar_assembler.gd`, `my_page_panel.gd` 등)은 CEO 병합 지시 없이 임의로 덮어쓰지 않는다. 항상 전용 작업 브랜치에서 커밋하고, `main` 병합/푸시는 CEO 확인 후 진행한다.

## 2. 모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 3종)
- **고정 17부서 역할놀이·고정 4트랙 상한 영구 폐기 → 모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 3종) 확정** (총괄 지휘: `gemini-4-neon-xhigh`, `"pro"` 별칭 · Opus 자동배정 금지). 12개 독립 게임 모듈(전투코어·기술/콤보·피격물리·VFX·셰이더·3D아바타/리그·UI패널·아레나·넷코드·PVE/AI·사운드·QA/하네스 + 웹/위키/마케팅)은 배타적 파일 소유권만 지키면 고정 4개 대신 작업량에 따라 병렬 워커를 탄력적으로 확장한다:
  - **전투·물리·모션 모듈군:** `scripts/fighter_base.gd`, `scripts/modules/{combat,moves,hit_reaction}/` — `gemini-4-carbon-high`
  - **3D 아트·셰이더·VFX·아레나 모듈군:** `assets/models/`, `shaders/`, `scripts/vfx_*.gd`, `scripts/modules/{avatar,vfx}/` — `gemini-4-carbon-high` (3D) / `gemini-4-neon-xhigh` (VFX/아레나)
  - **UI·로비·PVE·네트·PC 빌드 모듈군:** `scripts/ui*.gd`, `scripts/main.gd`, `scripts/pve_*.gd`, `scripts/modules/ui_panels/`, `tools/build_*.ps1` — `gemini-4-neon-xhigh`
  - **웹 `/studio/`·위키·마케팅 모듈군:** `site/`, `bioforge_wiki`, `docs/marketing/` — `gemini-4-neon-xhigh` (리뷰·논문) / Python `0`토큰 (루핑)
  - **전문 실물 감사관 3종 분리 (`gemini-4-carbon-high`, 코드 수정 권한 0%):**
    - `[3D-ART-AUDITOR]`: 실GPU(`Forward+`) 5각도·인게임 렌더 픽셀 검증 전담
    - `[COMBAT-PHYSICS-AUDITOR]`: 접촉 프레임·부위 인과·판정/물리 검증 전담
    - `[WEB-UX-AUDITOR]`: Chrome 데스크톱(`1280px`)·모바일(`390px`) 실렌더 검수 전담(구형 이미지 0장 · 미로/텍스트 벽 0건 · 3초 내 시각적 이해 PASS 전 `deploy_web.ps1` 금지)
  - **`gemini-4-hydrogen-tiered-high` 제한:** 단순 문서·마케팅·대시보드·녹화·기계적 정리(`[DOC-GUARDIAN]` 등)에만 허용. **전투·3D 아트·모션·감사에는 절대 금지.** 단순 스크립트 작업(QA 실행·토큰/병목 집계·블로그/댓글 체크)은 Python/PowerShell 직접 실행(`0` LLM 토큰).
- **비겹침 병렬 동시 투입 의무:** 파일/모듈이 안 겹치는 작업(전투 vs 3D 아트 vs 웹/배포 vs 마케팅 vs QA)은 순차 대기 금지 — 반드시 `invoke_subagent`(필요 시 `Workspace="share"`)로 독립 모듈별 워커를 탄력 병렬 발사한다.
- **품질 최우선 & `Best-of-N` 병렬 시안:** 토큰을 아끼려 퀄리티를 타협하지 않는다. 핵심 독립 에셋·셰이더·VFX·UI 룩뎁은 필요 시 `Best-of-N` (3~5명 동시 시안) 경쟁 후 최선안을 채택한다.

## 3. 토큰 절약 & 이벤트 기반 오케스트레이션 (필수!)
1. **LLM 폴링 영구 금지 (`0`토큰 대기 강제):** 워커 대기·인박스 확인에 `120~240s schedule` 반복 타이머나 `*/30` 크론을 **절대 사용하지 않는다.** 워커 생성 직후 아래 스크립트를 `run_command` 백그라운드 태스크로 1회 실행하고 턴을 종료한다(종료 시 자동 기상, 대기 토큰 `0`):
   `powershell -ExecutionPolicy Bypass -File C:\dev\emped_ceo_relay\tools\wait_for_event.ps1 -ConversationId <ID1>,<ID2> -FilePattern 'C:\dev\emped_ceo_relay\inbox\*.md' -TimeoutMin 240`
2. **무유휴 당겨넣기(Zero-Idle Pull-Forward) 영구 폐지:** CEO 지시/승인 백로그가 끝나면 새 워커를 임의로 만들지 말고 **즉시 정지하고 `wait_for_event.ps1`로 대기**한다.
3. **감사 재시도 상한 · 경량 출력 정렬 · 세션 로테이션:**
   - 감사(`REJECT`) 후 재수정 루프는 **최대 1회**까지만 자동 실행한다. 2회 연속 실패 시 즉시 중단하고 CEO에게 보고한다.
   - `[3D-ART-AUDITOR]` / `[COMBAT-PHYSICS-AUDITOR]` / `[WEB-UX-AUDITOR]`는 별도 2회 API 호출(2-pass) 없이 단일 턴 출력에서 **간결한 시각/물리 결함 좌표 체크리스트를 먼저 적고, 최하단 코드 블록에 최종 JSON 판정을 배치**한다.
   - 총괄 대화창이 **`~1,500` 스텝(또는 트랜스크립트 `4 MB`)**을 넘기면 `C:\dev\emped_ceo_relay\HANDOFF.md`를 갱신하고 새 총괄 대화창으로 교체한다(만 스텝 공룡 컨텍스트 방지).
4. **토큰 원장 의무 기록:** 마일스톤·납품마다 `$env:PYTHONDONTWRITEBYTECODE='1'; py C:\dev\emped_ceo_relay\tools\token_ledger.py` 실행 후 트랙/부서별·모델별 합계를 보고서에 포함한다. 일일 합계 `15M` 초과 시 비핵심 작업(문서·마케팅·EDU)은 자동 일시정지한다.
5. **배타적 파일 소유권:** 동시 실행 워커끼리 수정 파일이 겹치면 안 되며, 워커가 `RUN_STATE_RUNNING`인 동안 총괄은 `C:\dev\emped\` 파일을 직접 편집하지 않는다. 워커 프롬프트는 필요한 파일 경로와 완료 조건만 간결하게 전달한다(장문 규칙/배경 복붙 금지).

## 4. 자동 크론 & 납품 경량화
- **정기 납품 하루 2회 (`07:30` / `19:30` KST):** `exe` 빌드 + 3초 실플레이 클립 + **Remotion v2 9:16 릴스 시사본 (`deliveries.json` `reels_url` + `send_delivery_report.py` 이메일 `릴스 시사본 ▶` 버튼 + Telegram `sendVideo` 폰 시사 동봉 · `auto_upload=false`)** + 리포트 + `token_ledger.py` **트랙/부서별·업무별 토큰 사용량 표** 필수 첨부 (`07:30` 납품에는 아침 한줌·AX 논문 링크 동봉). 단, **직전 납품 이후 새 커밋이 없으면 납품 스킵**, 무유휴 24시간 무한 워커 스폰은 계속 금지.
- **자율 개선 스프린트 하루 2회 (`01:00` / `15:00` KST, `IsDaemon=true`):** 시작 즉시 `token_ledger.py`로 당일 누적 토큰을 확인해 **`15M` 이상이면 즉시 스킵**(폭주 방지). `15M` 미만이면 P1 백로그·비충돌 `origin/jungwon/*` 1~2건을 배타적 병렬 워커로 개선 → `30/30` QA + `tools/combat_xray/run_combat_xray.ps1` + 감사관 통과 시에만 `main` 푸시(정원님 파일 충돌 시 덮어쓰지 말고 리포트만 남김).
- **아침 EDU/논문 하루 1회 유지 (`06:30` KST → `07:30` 납품 동봉):** `오늘의 한줌` 1편 + `AX 논문 브리핑` 1편만 **`gemini-4-neon-xhigh`**로 고품질 생성한다. Phase 2부터는 `C:\dev\bioforge_wiki\`에서 Karpathy `Ingest → Synthesis → Lint(lint_wiki.py)`로 논문·개념을 누적 컴파일하고 `py tools/build_html.py` 결과(`dist/index.html`)를 `site/learning/wiki/index.html`로 동기화한다. 하루 3회 병렬 EDU 및 매일 전체 목차·용어사전 재편집은 금지(전체 목차 재편집은 일요일 주 1회만). 오라클 감시(`09:00`/`21:00`) 크론은 계속 OFF.
- **유지하는 경량 마케팅 크론:** `08:30` 네이버 블로그 자동발행(`tools/publish_naver_blog_daily.py`), `12:00`/`20:00` 댓글·답글 체크(`tools/comment_reply_loop.py`), `14:30` DC 2갤 루프(`tools/dc_stage0_daily_loop.py`, 미로그인 시 유동 금지·안전 스킵) — 모두 Python 직접 실행. 캡차·로그인 우회 절대 금지.

## 5. 기술 가드레일 & 빌드/검증
- **환경:** Godot `4.7.2-stable` · Blender `5.3` · Python `py` (`$env:PYTHONDONTWRITEBYTECODE='1'`) · PowerShell 5.1(`&&` 금지, `;` + `$LASTEXITCODE`).
- **경로 보호:** `build/.gdignore`, `site/.gdignore`, `tools/.gdignore` 유지. 대용량 렌더/영상은 리포 외부 `C:\dev\emped_videos\` 저장. `override.cfg` 절대 커밋 금지. 비밀키/쿠키/개인정보 커밋 절대 금지.
- **Godot 전용 0토큰 ACI (`tools/gd_aci_inspector.py`) & Combat X-Ray (`.agents/skills/herocraft-combat-xray/SKILL.md`):** 대형 `.gd` 파일은 `outline`/`view --window 100`으로 조회 후 `check`로 즉시 검증하고, 공격 판정/리치 검증은 `tools/combat_xray/run_combat_xray.ps1` 2단계 게이트(`combat_hitbox_xray.gd` 단일 진실 원천)를 사용한다.
- **오디오 헌법 (돌려막기 영구 금지):** 신규 무기·재질 SFX에 Python/GDScript 프로시저럴 사인파·노이즈 합성 및 기존 `hit_light.ogg` 복사·피치 변조를 영구 금지한다. 반드시 실녹음 `CC0 1.0` 음원만 출처·SHA256 기록(`assets/audio/sfx/ATTRIBUTION_CC0.md`) 후 `sfx_material` 라우팅과 Live Studio 1클릭 청음실로 검증한다.
- **릴스·쇼츠 v2 공장 & 안전 경계 (CEO P0 `2026-12-06 16:38`):** 기존 v1 Pillow 슬라이드쇼(`tools/build_reels_mp4.py`)는 영구 폐기하고, **Remotion 4 v2 키네틱 공장 (`tools/reels_studio/` · 렌더 워크스페이스 `C:\dev\bioforge_reels\`)**만 공식 사용한다(실제 3D `<OffthreadVideo>` 풀폭 루프 + `edge-tts WordBoundary` 노랑 키네틱 자막 + BGM 덕킹·CC0 SFX 3트랙 믹싱 + 핵심 6프레임 육안 검수 필수). 인스타·유튜브 자동 업로드 영구 금지(`auto_upload=false`) — Live Studio 시사실 배치 및 대표님 텔레그램 폰 시사 전용.
- **QA:** 수정 중에는 관련 테스트 1~2개만 실행하고, 마일스톤 완료 시 전체 QA `powershell -ExecutionPolicy Bypass -File tools/run_qa_parallel.ps1` + `py tools/doc_guardian.py` + `py tools/studio_command_bridge.py --self-test` 실행.
- **PC 네이티브 빌드:** `powershell -ExecutionPolicy Bypass -File tools/build_windows.ps1 [-PublishRelease]` → `build/windows/HeroCraft.exe` + `HeroCraft-win64.zip`.
- **3D 아바타 기준:** PC `Forward+` 권장 `15,000~45,000 tris`(상한 `65,000`), 단일 GLB `15 MB`, `2K` 텍스처 허용. 원시 도형 인체·MS-Paint 얼굴 금지.
- **VFX 기준:** 어색한 이펙트는 플래그 OFF. 적중 임팩트는 접촉 지점에만 손보다 약간 크게(`0.18~0.34m`), **형광색(네온 시안/마젠타/과포화 블룸) 영구 금지.**
- **인수인계 기준 문서:** 모든 주요 작업 완료 시 `C:\dev\emped_ceo_relay\HANDOFF.md` 진행 로그에 1줄 누적한다.
