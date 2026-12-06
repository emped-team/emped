# BioForge × HeroCraft 단일 진실 문서 원장 (`DOCS_REGISTRY.md` v1.0)

- **원장 버전:** `v1.0` (`2026-12-03` 대표님 P0 구조 혁신 지시 확정)
- **관리 주체:** `[DOC-GUARDIAN]` (`gemini-4-carbon-high` 감사관 게이트 편입) · `[AX Team]` · `#0 총괄디렉터`
- **자동 검증 게이트:** `py tools/doc_guardian.py` (`EXIT=0` 필수 · 하루 3회 납품 관문 및 Wave 마감 전 자동 실행 · 구현: [doc_guardian.py](../tools/doc_guardian.py))
- **적용 범위:** 저장소 `docs/` 하위 모든 `.md` 문서 전수 (`CANONICAL_MASTER` · `SUPPORTING_SPEC` · `DEPRECATED` · `BANNED`)

---

> [!IMPORTANT]
> ## 문서 거버넌스 강제 3원칙 (전 부서·전 워커 영구 준수)
> 1. **무단 신규 `.md` 생성 금지 · 기존 마스터 날짜별 누적:** 기존 도메인에 새 지시·인사이트·설계 변경이 발생하면 새 파편 문서를 만들지 말고, 본 원장에 `CANONICAL_MASTER`로 등재된 **기존 정본 마스터 문서에 날짜별(`YYYY-MM-DD`) 챕터/항목으로 누적 업데이트**한다.
> 2. **신규 문서 불가피 시 `DOCS_REGISTRY.md` 동시 등록 의무:** 독립 스펙/런북 등 신규 `.md` 파일 생성이 정말 불가피한 경우, 파일 생성과 동시에 본 원장에 **`경로` · `상태` · `소유 부서` · `상위 정본 / 비고`** 를 반드시 함께 등록한다. 미등록 고아 `.md` 파일은 `tools/doc_guardian.py`에서 즉시 `EXIT=1` 차단된다.
> 3. **폐기·대체 문서 `DEPRECATED` 명시 및 격리(또는 `BANNED` 삭제):** 정책·브랜드·구조 전환으로 효력이 상실된 구 문서는 상단 25줄 이내에 `> [!WARNING] DEPRECATED / SUPERSEDED → <현행 정본 경로>` 배너를 반드시 명시하고(필요 시 `docs/archive/` 격리 또는 파편 파일 삭제 후 `BANNED` 등재), 본 원장의 상태를 즉시 갱신한다.

---

## 상태 코드 정의 (Machine-Readable Status Enum)

| 상태 코드 | 의미 및 운영 규칙 | `tools/doc_guardian.py` 검증 기준 |
| :--- | :--- | :--- |
| `CANONICAL_MASTER` | 도메인별 유일 정본 마스터(도메인당 1~2권 핵심 진실 원천) | 존재 확인 + 문서 내 상대 경로 링크 무결성 전수 검사 |
| `SUPPORTING_SPEC` | 정본 마스터에 귀속되는 세부 스펙·핸드오프·참고 위키·런북 | 본 원장 등재 확인 (정본과 모순 시 `CANONICAL_MASTER` 우선) |
| `DEPRECATED` | 현행 정책에 의해 대체·보류된 구버전/사후 부검 문서 | 파일 상단 25줄 이내 `DEPRECATED` / `SUPERSEDED` / `영구 폐기` 배너 필수 |
| `BANNED` | 파편화·충돌로 영구 폐지되어 **존재 자체가 금지된 경로** | 파일이 디스크에 존재하면 즉시 `EXIT=1` 차단 (`BANNED_FILE_EXISTS`) |

---

## 0. 스튜디오 거버넌스 · 원장 · 인박스 · 인수인계

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/DOCS_REGISTRY.md` | `CANONICAL_MASTER` | `[DOC-GUARDIAN]` · `[AX Team]` · `#0 총괄디렉터` | 본 문서 — 전 도메인 문서 단일 진실 원장(SSOT) v1.0 (`tools/doc_guardian.py` 검증 기준) |
| `docs/IDEA_INBOX_AND_BRAINSTORM.md` | `CANONICAL_MASTER` | `#13 브레인스토밍·아이디어 인큐베이터` | 대표님·공동창업자 아이디어 수집·분류·승격 정본 (`INBOX -> BRAINSTORM -> PROMOTED`) |
| `docs/STUDIO_HANDOFF.md` | `SUPPORTING_SPEC` | `#0 총괄디렉터` | 상위: `docs/DOCS_REGISTRY.md` (세션 1→39 누적 아키텍처 히스토리 및 초기 인수인계 기록) |
| `docs/jungwon/MODULE_OWNERSHIP_GUIDE.md` | `SUPPORTING_SPEC` | `#0 총괄디렉터` · `공동창업자(정원)` · `Track A~D` | 상위: `docs/DOCS_REGISTRY.md` (`2026-12-06` `main` v4 통합 후 Phase C Thin-Router 모듈화 구조·충돌 제로 파일 소유권·Godot 4 스킬 7종·ACI 검사기·에이전트 시작 프롬프트 협업 가이드) |

---

## 1. 홍보 · 커뮤니티 · 블로그 · 인스타 · 영상 마케팅 (`docs/marketing/`)

- 핵심 정본 바로가기: [COMMUNITY_PR_PLAYBOOK.md](marketing/COMMUNITY_PR_PLAYBOOK.md) · [BLOG_DEVLOG_DRAFTS.md](marketing/BLOG_DEVLOG_DRAFTS.md) · [INSTA_REELS_AND_CARDS_BANK.md](marketing/INSTA_REELS_AND_CARDS_BANK.md) · [MEME_EMOTE_TREND_PIPELINE.md](marketing/MEME_EMOTE_TREND_PIPELINE.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` | `CANONICAL_MASTER` | `#12 홍보·커뮤니티·바이럴 마케팅팀` | 커뮤니티 홍보·말투·약관·Stage 0 오가닉 운영 정본 (구 `CAFE_ORGANIC_DRAFTS.md` 흡수 통합) |
| `docs/marketing/BLOG_DEVLOG_DRAFTS.md` | `CANONICAL_MASTER` | `#12 블로그·마케팅` · `#17 인스타·밈팀` | BioForge Lab Dispatch 공개 개발기(네이버 블로그·티스토리·자사 블로그) 정본 원고 뱅크 |
| `docs/marketing/INSTA_REELS_AND_CARDS_BANK.md` | `CANONICAL_MASTER` | `#17 인스타·밈 트렌드팀` · `#12 블로그·마케팅` | BioForge 인스타그램 릴스·카드뉴스 정본 원고 뱅크 |
| `docs/marketing/MEME_EMOTE_TREND_PIPELINE.md` | `CANONICAL_MASTER` | `#17 인스타·밈 트렌드팀` · `#12 블로그·마케팅` | 바이럴 밈·비틱 이모션 상시 공급 파이프라인 정본 (`VICTORY_EMOTE_GACHA_DESIGN.md` 직결) |
| `docs/marketing/DEVLOG_EPISODES_DRAFT.md` | `SUPPORTING_SPEC` | `#12 홍보·커뮤니티·바이럴 마케팅팀` | 상위: `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` (초기 커뮤니티 개발일지 에피소드 초안 패키지) |
| `docs/marketing/VIDEO_CAPTURE_PIPELINE.md` | `SUPPORTING_SPEC` | `#15 플레이 영상 녹화·트레일러 캡처팀` | 상위: `docs/marketing/INSTA_REELS_AND_CARDS_BANK.md` (Godot `--write-movie` 60fps & `ffmpeg` 녹화 파이프라인) |
| `docs/marketing/EMPED_PROMO_NOTEBOOKLM_SOURCE.md` | `SUPPORTING_SPEC` | `#12 홍보·커뮤니티·바이럴 마케팅팀` | 상위: `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` (초기 Sprint 40 NotebookLM 영상용 레거시 브리핑 소스) |
| `docs/marketing/NOTEBOOKLM_VIDEO_GUIDE.md` | `SUPPORTING_SPEC` | `#12 홍보·커뮤니티·바이럴 마케팅팀` | 상위: `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` (NotebookLM 동영상 개요 제작·활용 가이드) |
| `docs/marketing/CAFE_ORGANIC_DRAFTS.md` | `BANNED` | `[DOC-GUARDIAN]` (생성 금지) | 파편화 폐지 파일 — 존재 시 즉시 에러! `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` Stage 0으로 영구 통합 |

---

## 2. 3D 캐릭터 아트 · 파이프라인 · 비주얼 검수 (`docs/art/`)

- 핵심 정본 바로가기: [ULTRA_SYNC_CHARACTER_PIPELINE.md](art/ULTRA_SYNC_CHARACTER_PIPELINE.md) · [ART_AUDITOR_PROTOCOL.md](art/ART_AUDITOR_PROTOCOL.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` | `CANONICAL_MASTER` | `#4 3D 모델·파이프라인` · `#7 리깅·모션` · `#16 색감·룩뎁` | HeroCraft 차세대 상용 3D 캐릭터(루트 C 6단계 + 오리지널 맨손 3체형 하이엔드 로드맵) 정본 마스터 |
| `docs/art/ART_AUDITOR_PROTOCOL.md` | `CANONICAL_MASTER` | `[ART-AUDITOR]` (`gemini-4-carbon-high`) | 독립 비주얼 아트 5앵글 실GPU 육안 검수 헌법 & Auto-REJECT 규칙 정본 |
| `docs/art/ROUTE_C_PHASE1_STATUS.md` | `SUPPORTING_SPEC` | `#4 3D 파이프라인 수석 아키텍트` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (루트 C Phase 1 인프라·경로 A 검증·실행 런북) |
| `docs/jungwon/PATCH_INTEGRATION_GUIDE.md` | `SUPPORTING_SPEC` | `#4 3D 모델·파이프라인` · `#7 리깅·모션` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (공동창업자 정원 v2~v3 모델·눈·모션·VFX 통합 패치 레퍼런스 가이드) |
| `docs/BASE_MODEL_SPEC.md` | `SUPPORTING_SPEC` | `#4 3D 모델·텍스처·모션 아티스트` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (53본 `base_fighter.glb` 스켈레톤 및 기본 체형 명세) |
| `docs/MOTION_LIBRARY_CATALOG.md` | `SUPPORTING_SPEC` | `#4 3D 모델·모션` · `#7 리깅·모션` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (상업 허용 209클립 3D 모션 라이브러리 카탈로그) |
| `docs/VROID_EXTERNAL_3D_PILOT_DESIGN.md` | `SUPPORTING_SPEC` | `#4 3D 모델·파이프라인` · `#7 리깅·모션` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (VRoid `.vrm`/`.glb` & CC0 외부 3D 경로 A 파일럿 설계) |
| `docs/COMMERCIAL_CUSTOM_FIGHTER_DESIGN.md` | `SUPPORTING_SPEC` | `#13 브레인스토밍` · `#4 3D 모델` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (상업화 노장비·맨손 3~4체형·모듈형 파츠 청사진) |
| `docs/ANIME_BRAWLER_POSE_AND_MODEL_STUDY.md` | `SUPPORTING_SPEC` | `#4 3D 모델` · `#7 리깅·모션` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (원피스·나루토·LoL 애니 격투 포즈/비례 스터디) |
| `docs/FULL_19_ROSTER_ASSET_SPEC.md` | `SUPPORTING_SPEC` | `#4 3D 모델` · `#7 리깅·모션` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (19종 크로스오버 로스터 에셋 및 탈-마네킹 리스컬핑 명세) |
| `docs/VISUAL_ASSET_PACK_SPEC.md` | `SUPPORTING_SPEC` | `#4 3D 모델·텍스처` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (3D·모션·텍스처 스튜디오 비주얼 에셋 팩 명세) |
| `docs/refs/VISUAL_SPEC.md` | `SUPPORTING_SPEC` | `#4 3D 모델` · `#5 그래픽스·셰이더` | 상위: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (각성 비주얼 레퍼런스 및 3D/셰이더 해부서) |
| `docs/subprojects/ULTRA_SYNC_REPORT.md` | `DEPRECATED` | `#4 3D 파이프라인` · `[ART-AUDITOR]` | 대체 정본: `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` (`b4182f02` v1 원시 모델 P0 전면 반려·영구 폐기 사후 부검 기록) |

---

## 3. 전투 시스템 · 모션 인과관계 · 밸런스 · 콤보 · 기술서

- 핵심 정본 바로가기: [COMBAT_MOTION_HIT_REACTION_REVIEW.md](COMBAT_MOTION_HIT_REACTION_REVIEW.md) · [COMBAT_BALANCE_AND_STABILITY_SPEC.md](COMBAT_BALANCE_AND_STABILITY_SPEC.md) · [SKILL_TOME_SYSTEM_DESIGN.md](design/SKILL_TOME_SYSTEM_DESIGN.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md` | `CANONICAL_MASTER` | `#1 전투·프레임` · `#7 리깅·모션` · `#17 예시콤보·실전검수` | 공격 모션·접촉 부위·피격 반응 인과관계 계약 및 총괄/에이전트 대리 전수 검수 정본 |
| `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` | `CANONICAL_MASTER` | `#10 전투 밸런스팀` · `#11 버그수정·안정성팀` | TTK·IPS·Z 락온·각성·키난타 안정성 전투 밸런스 정본 마스터 |
| `docs/design/SKILL_TOME_SYSTEM_DESIGN.md` | `CANONICAL_MASTER` | `#13 기획` · `#1 전투·프레임` · `#2 PVE` | HeroCraft 기술서(Skill Tome) 3슬롯 장착 & PVE→PVP 파밍 루프 정본 마스터 |
| `docs/combat/COMBO_EXTENSION_DESIGN.md` | `SUPPORTING_SPEC` | `#17 예시콤보·실전검수` · `#10 전투 밸런스` · `#1 전투` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (3체형 바운드·스크류·벽꽝 콤보 연장 상세 설계) |
| `docs/combat/DEFENDER_AGENCY_AND_SCALING_SPEC.md` | `SUPPORTING_SPEC` | `#10 전투 밸런스` · `#17 예시콤보·실전검수` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (피격자 주도권 `VV` 능동 탈출 및 3종 콤보 보정 명세) |
| `docs/combat/VERIFY_COMBO_EXTENSION_SPEC.md` | `SUPPORTING_SPEC` | `#17 예시콤보·실전검수` · `#10 전투 밸런스` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (`tests/verify_combo_extension.gd` 관문 테스트 명세) |
| `docs/combat/HANDOFF.md` | `SUPPORTING_SPEC` | `#17 예시콤보·실전검수` · `#10 전투 밸런스` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (전투·콤보 부서 통합 인계서) |
| `docs/combat/REFERENCE_NOTES_LOSTSAGA.md` | `SUPPORTING_SPEC` | `#17 예시콤보·실전검수` · `#1 전투` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (로스트사가 콤보·모션·이펙트 레퍼런스 분석) |
| `docs/combat/REFERENCE_NOTES_TEKKEN.md` | `SUPPORTING_SPEC` | `#17 예시콤보·실전검수` · `#1 전투` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (철권 6 바운드·철권 7 스크류 레퍼런스 분석) |
| `docs/GETAMPED_COMBAT_AUDIT.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#10 전투 밸런스` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (정통 겟앰프드 조작·밸런스 라인 단위 감사 리포트) |
| `docs/CROSSOVER_ROSTER_BIBLE.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#7 리깅·모션` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (19종 크로스오버 로스터 리깅·각성 요약 바이블) |
| `docs/character_bible/00_MASTER_MOVESET_MATRIX.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#7 리깅·모션` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (19종 전 캐릭터 통합 무브셋 매트릭스) |
| `docs/character_bible/01_onepiece_bible.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#7 리깅·모션` | 상위: `docs/character_bible/00_MASTER_MOVESET_MATRIX.md` (원피스 10종 세부 전투 바이블) |
| `docs/character_bible/02_naruto_bible.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#7 리깅·모션` | 상위: `docs/character_bible/00_MASTER_MOVESET_MATRIX.md` (나루토 4종 세부 전투 바이블) |
| `docs/character_bible/03_lol_classic_bible.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#7 리깅·모션` | 상위: `docs/character_bible/00_MASTER_MOVESET_MATRIX.md` (LoL 4종 & 오리지널 1종 세부 전투 바이블) |
| `docs/character_bible/04_FUN_IDEAS_BACKLOG.md` | `SUPPORTING_SPEC` | `#13 브레인스토밍` · `#1 전투` | 상위: `docs/IDEA_INBOX_AND_BRAINSTORM.md` (친구 대전 재미 아이디어 Top 10 백로그) |

---

## 4. 상점 · 이모션 · 경제 · BM (`docs/economy/`)

- 핵심 정본 바로가기: [VICTORY_EMOTE_GACHA_DESIGN.md](economy/VICTORY_EMOTE_GACHA_DESIGN.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/economy/VICTORY_EMOTE_GACHA_DESIGN.md` | `CANONICAL_MASTER` | `#3 보상·상점·BM팀` | 현행 상점·BM 정본 마스터 (Zero P2W · PVP 승리/도발 '비틱질' 이모션 랜덤박스 올인, 장비 강화 UI 보류) |
| `docs/economy/REWARD_UPGRADE_BM_DESIGN.md` | `DEPRECATED` | `#3 보상·상점·BM팀` | 대체 정본: `docs/economy/VICTORY_EMOTE_GACHA_DESIGN.md` (상점 장비 강화 제외·UI 숨김 처리 완료, 하위 호환 기록만 보존) |

---

## 5. PVE · 챌린지 · 보스 레이드 (`docs/pve/`)

- 핵심 정본 바로가기: [PVE_MASTER_DESIGN.md](pve/PVE_MASTER_DESIGN.md) · [CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md](pve/CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/pve/PVE_MASTER_DESIGN.md` | `CANONICAL_MASTER` | `#2 PVE 사업부` | 4챕터 스토리·무한의 탑·로그라이트 버프·거대 레이드 보스 중장기 정본 마스터 |
| `docs/pve/CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md` | `CANONICAL_MASTER` | `#2 PVE/챌린지 기획·리서치 리드` | 챌린지 모드 심층 벤치마킹 & 재미 고도화(기술서 파밍 연계) 정본 설계서 |
| `docs/pve/CHALLENGE_VISUAL_HANDOFF.md` | `SUPPORTING_SPEC` | `#2 PVE 사업부` | 상위: `docs/pve/CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md` (챌린지 보스/아레나 비주얼·리깅·VFX 핸드오프) |

---

## 6. VFX · 음향/BGM · 넷코드 · 디자인 시스템

- 핵심 정본 바로가기: [VFX_ANIME_GRADE.md](vfx/VFX_ANIME_GRADE.md) · [BGM_AND_SOUND_DESIGN.md](audio/BGM_AND_SOUND_DESIGN.md) · [LATENCY_REPORT.md](netcode/LATENCY_REPORT.md) · [ANTI_AI_SLOP_DESIGN_SYSTEM.md](design/ANTI_AI_SLOP_DESIGN_SYSTEM.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/vfx/VFX_ANIME_GRADE.md` | `CANONICAL_MASTER` | `#6 전투 VFX·타격감·카메라팀` | 전투 VFX 전수 애니메이션 작화 등급표 & 저품질 이펙트 제거 정본 마스터 |
| `docs/VFX_HITBOX_SYNC_SPEC.md` | `SUPPORTING_SPEC` | `#6 전투 VFX·타격감·카메라팀` | 상위: `docs/vfx/VFX_ANIME_GRADE.md` (히트박스-VFX 1:1 정합 및 6대 속성 배틀 VFX 명세) |
| `docs/vfx/HANDOFF.md` | `SUPPORTING_SPEC` | `#6 전투 VFX·타격감·카메라팀` | 상위: `docs/vfx/VFX_ANIME_GRADE.md` (`#6` 전투 VFX 타 부서 연동 제안 핸드오프) |
| `docs/audio/BGM_AND_SOUND_DESIGN.md` | `CANONICAL_MASTER` | `#10 사운드·BGM·음향팀` | BioForge × HeroCraft BGM·SFX 음향 아키텍처 & 검증 정본 마스터 |
| `docs/AUDIO_ASSET_SPEC.md` | `SUPPORTING_SPEC` | `#10 사운드·BGM·음향팀` | 상위: `docs/audio/BGM_AND_SOUND_DESIGN.md` (초기 오디오 에셋 경로 및 포맷 명세서) |
| `docs/netcode/LATENCY_REPORT.md` | `CANONICAL_MASTER` | `#11 버그수정·안정성/넷코드` | 멀티플레이 지연·패킷손실 실측(서울 릴레이 8.9ms) 및 넷코드 최적화 정본 보고서 |
| `docs/netcode/HANDOFF.md` | `SUPPORTING_SPEC` | `#11 버그수정·안정성/넷코드` | 상위: `docs/netcode/LATENCY_REPORT.md` (넷코드 관문 QA 및 배포 핸드오프) |
| `docs/design/ANTI_AI_SLOP_DESIGN_SYSTEM.md` | `CANONICAL_MASTER` | `#14 홈페이지·브랜드·디자인팀` | BioForge × HeroCraft 전 웹·UI·발표자료 Anti-AI-Slop 디자인 시스템 정본 헌법 |

---

## 7. CEO 교육개발 본부 · AX 자문 · 논문 랩 (`docs/knowledge/` · `docs/ax/`)

- 핵심 정본 바로가기: [CEO_GAMEDEV_HANJUM_SERIES.md](knowledge/CEO_GAMEDEV_HANJUM_SERIES.md) · [AX_TO_CEO_BRIEFING_BRIDGE.md](ax/AX_TO_CEO_BRIEFING_BRIDGE.md) · [AX_SKILL_SCOUT_CATALOG.md](ax/AX_SKILL_SCOUT_CATALOG.md) · [AX_PREFLIGHT_HOOK.md](ax/AX_PREFLIGHT_HOOK.md)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md` | `CANONICAL_MASTER` | `#13 CEO 지식 도우미` · `[EDU-1]` | 비전공 공동대표 2인용 「오늘의 한줌」 게임개발 상식 연재 정본 원장 |
| `docs/ax/AX_TO_CEO_BRIEFING_BRIDGE.md` | `CANONICAL_MASTER` | `[AX Team]` · `[EDU-3]` · `#13 CEO 지식 도우미` | 외부 자문 `[AX Team]` ↔ `#13 CEO 지식 도우미` 4자 공식 브리핑 브릿지 정본 |
| `docs/ax/AX_SKILL_SCOUT_CATALOG.md` | `CANONICAL_MASTER` | `[AX-SCOUT]` · `[AX Team]` · `#0 총괄디렉터` | GitHub 오픈소스 스킬·CC0 모캡 상시 탐방·보안/라이선스 검수·17개 부서 핀포인트 배치 정본 카탈로그 (`2026-12-03` 신설 · `2026-12-04` 모캡/리타게팅 누적) |
| `docs/ax/AX_PREFLIGHT_HOOK.md` | `CANONICAL_MASTER` | `[AX Team]` · `#0 총괄디렉터` | 매일 `05:30`/`18:00 KST` 개발 선행 자동 AX Pre-Flight Hook · 4대 대참사 재발 방지 영구 가드레일 및 워커 브리프 주입 표준 정본 (`2026-12-04` P0 신설) |
| `docs/knowledge/gamedev/CURRICULUM_6STEP_ROADMAP.md` | `SUPPORTING_SPEC` | `[EDU-1] 게임개발 커리큘럼팀` | 상위: `docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md` (Step 1→6 게임개발 스토리 커리큘럼 가이드) |
| `docs/knowledge/ai-harness/AGENT_HARNESS_TRENDS_2026_AND_EMPED_PROPOSAL.md` | `SUPPORTING_SPEC` | `[EDU-2] AI 실무·에이전트 하네스팀` | 상위: `docs/ax/AX_TO_CEO_BRIEFING_BRIDGE.md` (2026 에이전트 하네싱 최신 트렌드 리서치 & 도입 제안) |
| `docs/ax/papers/FOUNDATIONAL_PAPERS_CURRICULUM.md` | `SUPPORTING_SPEC` | `[EDU-3] AX Paper Lab` | 상위: `docs/ax/AX_TO_CEO_BRIEFING_BRIDGE.md` (AI·게임공학 2대 거물급 논문 계보 & 실제 Figure 주석 카탈로그) |
| `docs/ax/HANDOFF.md` | `SUPPORTING_SPEC` | `#13 CEO 지식 도우미` · `[AX Team]` | 상위: `docs/ax/AX_TO_CEO_BRIEFING_BRIDGE.md` (교육 자료실 배포 및 정기 운영 핸드오프) |

---

## 8. 전투 · 장르 레퍼런스 위키 아카이브 (`docs/wiki/`)

| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |
| :--- | :--- | :--- | :--- |
| `docs/wiki/INDEX.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` · `#13 기획` | 상위: `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` (겟앰프드·로스트사가·원피스·나루토·LoL 레퍼런스 위키 홈) |
| `docs/wiki/01_GETAMPED_COMBAT_AND_HELLKITE.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (겟앰프드 전투 문법 & 에픽 헬카이트 분석) |
| `docs/wiki/02_ONEPIECE_KAIDO_AND_ROSTER.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (원피스 카이도우 청룡 용폼 & 10종 로스터 분석) |
| `docs/wiki/03_NARUTO_STORM_AWAKENING.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (나루토 얼티밋 스톰 각성·인술 연출 분석) |
| `docs/wiki/04_LOL_CHAMPION_MECHANICS.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (LoL 챔피언 스킬셋 3D 액션 변환 분석) |
| `docs/wiki/05_GETAMPED_EPIC_ACCESSORIES_MOVESET_WIKI.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (겟앰프드 에픽 액세서리 전수 목록 2015~2026) |
| `docs/wiki/06_LOSTSAGA_MOVESET_AND_GEAR_WIKI.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (로스트사가 기본 기술표 & 4부위 기어 스킬 위키) |
| `docs/wiki/07_GETAMPED_EPIC_DEEP_MOVESET_BLUEPRINTS.md` | `SUPPORTING_SPEC` | `#1 전투·프레임` | 상위: `docs/wiki/INDEX.md` (겟앰프드 대표 에픽 9종 초정밀 기술표 & 모듈 발주서) |

---

## 9. 변경 이력 (Changelog)

- **`2026-12-06` (`v1.5` 갱신 — 공동창업자 Phase C 모듈 소유권 협업 가이드 등록):** `origin/main` 정원 `v4` (`13cc38a`) + 스튜디오 개선안(`RFC-001/002/003`, 조준 보정각 75°, Godot 4 스킬 7종) 통합 완료에 따라 Phase C Thin-Router 리프 모듈 구조·충돌 제로 파일 소유권·`gd_aci_inspector.py`·정원님 에이전트 복붙용 시작 프롬프트를 정리한 `docs/jungwon/MODULE_OWNERSHIP_GUIDE.md`를 `§0`에 `SUPPORTING_SPEC`으로 신규 등재.
- **`2026-12-04` (`v1.4` 갱신 — `1100_P0` 레거시 태그매치 영구 추방 & PC `15K~45K / 65K` 폴리곤 예산 해방):** 공동대표 P0 지시(`2026-12-04_1100_P0_purge_f1_f4_mercenary_swap_and_unlock_pc_poly_budget.md`)에 따라 ① 코드·UI·`site/`·`README.md`·규칙·전 문서에서 레거시 경기 중 캐릭터 전환(키보드 `F1~F4` 태그매치·다인 덱 전환) 잔재를 영구 삭제하고 단일 커스텀 파이터(`3-체형 × 모듈러 아바타 v3 × 공용 무기` + `Z·X·C·V` 순수 액션) 정체성으로 통일, ② `docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md` §8.4 및 `docs/art/ART_AUDITOR_PROTOCOL.md`의 캐릭터 폴리곤 예산을 PC 네이티브 `Forward+` **권장 `15,000 ~ 45,000 tris` · 하드 상한 `MAX_ASSEMBLED_TRIS = 65,000` · 저폴리 하한 `< 1,500 tris`(기존 v3.1 `~10,500 tris` 호환) · 단일 GLB `15 MB` / `2K (2048px)` PBR 텍스처** 기준으로 해방, ③ `tools/doc_guardian.py` 및 `docs/ax/AX_PREFLIGHT_HOOK.md`에 영구 회귀 차단 게이트(`FORBIDDEN_TAG_SWAP_PATTERNS` + 구 `14500` 하드캡 적발) 탑재 완료.
- **`2026-12-04` (`v1.3` 갱신 — `1055_P0` 플랫폼 헌법 전환):** 대표님 P0 전략 지시(`2026-12-04_1055_P0_pc_native_primary_drop_web_shackles.md`)에 따라 전 문서·전 부서 단일 마스터 기준을 **`Primary Target = Windows PC Native (Godot 4.7.2 Forward+ / Direct3D12 · HeroCraft.exe · Steam 지향)`** 으로 확정하고, **Web (`preview/`)은 선택적 비차단(Optional Best-Effort / Non-Blocking Quick-Check Only)** 으로 격하. WebGL2 호환성/용량을 이유로 PC 본편 셰이더·에셋·모션을 반려하거나 다운그레이드하는 행위를 영구 금지. (`tools/build_windows.ps1` + GitHub Releases `preview-win64` + `docs/ax/AX_PREFLIGHT_HOOK.md` + `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` + `docs/marketing/BLOG_DEVLOG_DRAFTS.md` 동시 동기화 완료.)
- **`2026-12-04` (`v1.2` 갱신):** 공동대표 P0 총지시서(`2026-12-03_2346_P0_overnight_clean_slate_mixamo_ax_hook_and_full_team_0730.md` §1, §5.3)에 따라 매일 `05:30`/`18:00 KST` 개발 선행 AX Pre-Flight Hook 및 4대 대참사 재발 방지 영구 프로토콜 정본 `docs/ax/AX_PREFLIGHT_HOOK.md`를 `§7`에 `CANONICAL_MASTER`로 신규 등재(총 69건). 기존 정본 `docs/ax/AX_SKILL_SCOUT_CATALOG.md`(무료 상업 허용 모캡 자산 및 Mixamo→Godot 4.7 리타게팅·실증 QA 체크리스트) 및 `docs/netcode/LATENCY_REPORT.md`(AWS 서울 Server-Authoritative Phase 2 전환 설계 요약) 날짜별 누적 갱신 완료.
- **`2026-12-03` (`v1.1` 갱신):** 대표님 `2136` 지시(`2026-12-03_2136_ax_scout_github_skill_team_and_youtube_winners.md`)에 따라 `[AX-SCOUT]` 상설 GitHub 스킬 탐방·보안/텔레메트리 검수·17개 부서 핀포인트 배치 단일 정본 `docs/ax/AX_SKILL_SCOUT_CATALOG.md`를 `§7`에 `CANONICAL_MASTER`로 신규 등재(총 68건). `.agents/skills/` 순수 Markdown 4종(`blender-skills`, `frontend-design`, `logo-design-skill`, `ponytail`) 신규 탑재 및 기탑재 7종 통합 완료.
- **`2026-12-03` (`v1.0` 신설):** 대표님 P0 구조 혁신 지시(`2026-12-03_1709_doc_guardian_registry_anti_fragmentation.md`)에 따라 `docs/` 전수 65개 기존 문서 + 본 원장(`docs/DOCS_REGISTRY.md`) + 폐지 금지 경로 1개(`docs/marketing/CAFE_ORGANIC_DRAFTS.md`) 총 67건 등재. `REWARD_UPGRADE_BM_DESIGN.md` 및 `ULTRA_SYNC_REPORT.md`를 `DEPRECATED`로 공식 격리하고 `tools/doc_guardian.py` 자동 감시 게이트와 연동 완료.
