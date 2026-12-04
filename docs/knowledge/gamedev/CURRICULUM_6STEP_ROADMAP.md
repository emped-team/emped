# 📚 BioForge × HeroCraft 게임개발 6단계 스토리 커리큘럼 마스터 가이드 (`Step 1 → Step 6`)

> **담당 부서:** `[EDU-1] 게임개발 커리큘럼팀` + `[EDU-4] 편집국`  
> **수신 대상:** 비전공 공동대표 2인 (**임정혁 · 우정원**)  
> **슬라이드 덱 데이터:** [`site/learning/gamedev/decks.json`](../../../site/learning/gamedev/decks.json) (총 9개 덱 · 54장 슬라이드 · 3분 컷 × 9편 · `2026-12-04 19:30 KST` `1055_P0` + `1100_P0` 재편집)  
> **연계 시리즈 원고:** [`docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md`](../CEO_GAMEDEV_HANJUM_SERIES.md) (`#01` ~ `#10` 텔레그램·블로그·인스타 완본 수록)  
> **연계 그림 용어사전:** [`site/data/glossary.json`](../../../site/data/glossary.json) (총 85개 용어 — `Forward+ vs WebGL2` · `Direct3D12` · `SSAO` · `LOD0` · `4096px 소프트 그림자` · `단일 파이터 순수 액션` 반영)

---

## 1. 책 넘기듯 완독하는 6단계 커리큘럼 전체 흐름 (`9개 덱 · 끊김 없는 연결`)

| 순서 (`order`) | 단계 (`Step`) | 덱 ID (`id`) | 핵심 학습 개념 (비유 → HeroCraft 실전) | 다음 단계 (`next_id`) |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **Step 1 · 게임의 뼈대** | `gamedev-step1-skeleton` | 씬(레고 무대) · 60fps 프레임(플립북) · 3D 모델(삼각형 7,480장) · 리깅(53개 본) · 무기 소켓(USB-C 포트) · 애니메이션 클립(89개 춤 악보) | `gamedev-step2-hitfeel` |
| **2** | **Step 2-A · 격투 손맛의 비밀** | `gamedev-step2-hitfeel` | 히트박스(투명 판정 상자 1:1 정합) · 선딜/판정/후딜 3박자 · 히트스톱(0.05초 정지) · 카메라 펀치 · 부위별 인과관계 피격(잽·복부 니킥·로우 스윕 1무릎 접지·어퍼컷 런처) | `gamedev-step2-fsm` |
| **3** | **Step 2-B · 키난타 0건 비결** | `gamedev-step2-fsm` | 상태머신(16칸 신호등) · 입력 버퍼(주방 주문표) · 7종 시바견 워치독 & 히트스톱 0.24초 상한 · 1,425프레임 폭주 연타 굳음 0건 | `gamedev-step3-combo` |
| **4** | **Step 3 · 콤보 연장과 피격자 VV 탈출** | `gamedev-step3-combo` | **단일 파이터 순수 액션(`1100_P0`)** · 연장기 1회 절제(날렵이 `V` 재점프 / 평범이 `C4` 바운드 / 뚱이 `X1` 바운드·`X2` 벽꽝 / 전용 `V+XC` 스크류) · 피격 `+3.5 MP` & `VV` 탈출 2종 · 3종 보정(솜방망이·무거운 추·자석) · 기본 모델 vs 정원 모델 | `gamedev-step4-graphics` |
| **5** | **Step 4-A · PC 네이티브 Forward+ vs 웹 WebGL2** | `gamedev-step4-graphics` | **`1055_P0` 주력 전환 (한줌 #05·#10)** · 3단 셀셰이딩 · 먹선 잉크 외곽선 · 피부 코랄 SSS · VFX 애니 등급제(C등급 21종 OFF) · 드로우콜 · Windows PC `Forward+` (`Direct3D12` · `4× MSAA` · `SSAO` · `4096px` 소프트 그림자 면적 16배 · `HeroCraft.exe`) vs 선택적 `/preview/` `WebGL2` | `gamedev-step4b-modular-avatar` |
| **6** | **Step 4-B · 레고형 모듈러 3D 아바타 · 65K LOD0** | `gamedev-step4b-modular-avatar` | 공용 마네킹 남/여 2종 + `Neck Seam Ring`(`1.38m`) + `Head_Wig_Socket` · 6슬롯 본 공유 · `BodyRegionMask` 클리핑 0% · Blender `DataTransfer` 노말 전사 · **PC `LOD0` 권장 `15K~45K` (하드 상한 `65,000 tris` · `2K PBR`)** | `gamedev-step5-network` |
| **7** | **Step 5 · 온라인 멀티와 서울 8.9ms 실서버** | `gamedev-step5-network` | 핑(왕복 우편 시간) · 패킷 · 지터 · 싱가포르 `91.3ms` → AWS 서울 `8.90ms`(10.3배 가속) · 클라이언트 1프레임 예측(`17.3ms`) · 방장 리와인드(`20/20`) · 80% 델타 압축 · 러버밴딩 0회 · `HeroCraft.exe` 방코드 4글자 즉시 매칭 | `gamedev-step6-studio-qa` |
| **8** | **Step 6-A · AI 게임 스튜디오 운영법** | `gamedev-step6-studio-qa` | 헤드리스 자동 QA 병렬 관문 · 연속 프레임 육안 검수 · 독립 `Carbon` 감사관 반려/승인 · Git 안전 체크포인트 커밋·브랜치 · 하루 3회 정기 납품(`HeroCraft-win64.zip` + `/studio/` 포털) | `gamedev-step6b-overnight-ops` |
| **9** | **Step 6-B · 실전 대공사 3대 방패** | `gamedev-step6b-overnight-ops` | 브라우저 `.pck` 캐시 버스팅(`?v=해시`) · Mixamo 274+ 실모캡 리타게팅(`SkeletonProfileHumanoid` → 평범이 `C-C-C`/`X-X`) · `AX Pre-Flight Hook`(매일 `05:30/18:00` 재발방지 사전 주입 & 3대 실증 관문) | `harness-h1-llm-context` *(트랙 2 연결!)* |

---

## 2. 교육 자료실 에셋 인벤토리 (`site/learning/gamedev/assets/`)

### ① 실전 HeroCraft Forward+ GPU 스크린샷 (`.webp`, 개당 ≤ 75KB 최적화)
- `emped_agile_knee.webp` — 날렵이 니킥 적중 & 복부 접힘 피격 실사
- `emped_sweep_kneel.webp` — 로우 스윕 적중 & 지상 1무릎 접지(`kneel`) 실사
- `emped_launcher_air.webp` — 상향 올려차기 런처(`띄웠다! [V] 추격!`) 실사
- `emped_heavy_bounce.webp` — 뚱이 바닥 강타 & `BOUNCE!` 바운드 실사
- `emped_vfx_anime_after.webp` — C등급 21종 제거 후 먹선 시안 검기 + 용암 균열 데칼 실사

### ② 전용 제작 에디토리얼 비유·구조 SVG 도식 (24종, `/studio/` 컬러 톤 준수)
- **Step 1:** `fig_step1_flipbook_scene.svg`, `fig_step1_rig_socket_clip.svg`
- **Step 2-A:** `fig_step2a_hitfeel_analogy.svg`, `fig_step2a_bodypart_reactions.svg`
- **Step 3:** `fig_step3_combo_ext_cover.svg`, `fig_step3_vv_escape_flow.svg`, `fig_step3_three_scalings.svg`, `fig_step3_jungwon_vs_default.svg`
- **Step 4-A (`1055_P0` 개정):** `fig_step4_shader_chef_cel.svg`, `fig_step4_vfx_grade_filter.svg`, `fig_step4_forward_vs_webgl2.svg`
- **Step 4-B (`1055_P0` 개정):** `fig_step4b_lego_avatar_analogy.svg`, `fig_step4b_bone_sharing_6slots.svg`, `fig_step4b_body_region_mask.svg`, `fig_step4b_normal_transfer.svg`, `fig_step4b_summary_budget.svg`
- **Step 5:** `fig_step5_seoul_vs_singapore.svg`, `fig_step5_netcode_4pillars.svg`
- **Step 6-A:** `fig_step6_studio_pipeline.svg`, `fig_step6_git_and_3deploy.svg`
- **Step 6-B:** `fig_step6b_overnight_trio.svg`, `fig_step6b_cache_busting.svg`, `fig_step6b_retargeting.svg`, `fig_step6b_preflight_hook.svg`

---

## 3. 비전공 스타일 가이드 & 헌법 정합 자체 점검 결과 (`2026-12-04 19:30 KST`)

- **글만 있는 슬라이드:** `0건` (54장 전 슬라이드 이미지/비교 도식 포함)
- **`1055_P0` PC 네이티브 정합:** `Forward+` (`Direct3D12` · `4× MSAA` · `SSAO` · `4096px` 그림자 · `LOD0` `15K~45K / 상한 65K`) 주력 명시 + 웹 `/preview/` 선택적 비차단 구분 100% 완료
- **`1100_P0` 단일 파이터 순수 액션 정합:** 금지된 과거 다인 전환 문구 `0건`, 단일 파이터 `Z·X·C·V` 순수 액션 헌법 100% 통일
- **슬라이드당 한 줄 요약 말풍선(`speech`) + 끝 장 미니 사전(`glossary` 3개):** 전 9개 덱 완비
- **보안·PII·브랜드 가드:** 이메일·AWS 계정 ID·토큰·대화 ID·로컬 사용자 경로·퇴출 단독 브랜드명 `0건`
