# HeroCraft (BioForge 스튜디오) 차세대 상용 3D 캐릭터 표준 파이프라인 & R&D 제안서

- **작성:** `#4 3D 파이프라인 수석 아키텍트` (`gemini-4-carbon-high`)
- **대상:** 공동대표 **임정혁 · 우정원** 및 BioForge 전 개발·검수 세션
- **기준 하드웨어 (스튜디오 실측):** `NVIDIA GeForce GTX 1060 6GB` (Pascal `sm_61`) · `Blender 5.3` / `Blender 4.3.2 LTS` · `Godot 4.7.2-stable` (`Forward+` & WebGL2 `gl_compatibility`)
- **연계 헌법·도구:** [ART_AUDITOR_PROTOCOL.md](ART_AUDITOR_PROTOCOL.md) · [ULTRA_SYNC_REPORT.md](../subprojects/ULTRA_SYNC_REPORT.md) · [VROID_EXTERNAL_3D_PILOT_DESIGN.md](../VROID_EXTERNAL_3D_PILOT_DESIGN.md) · [char_pipeline_scaffold.py](../../tools/char_pipeline_scaffold.py) · [modular_avatar_assembler.gd](../../scripts/rig/modular_avatar_assembler.gd) · [verify_modular_avatar.gd](../../tests/verify_modular_avatar.gd)

> [!IMPORTANT]
> **2026-12-03 `1812` P0 최상위 아키텍처 확정 & `2026-12-04 1100_P0` PC 네이티브 예산 해방 (임정혁 대표님 · 우정원 공동창업자):** HeroCraft의 전 영웅·커스터마이징·상점·UGC는 본 문서 **§8 [모듈형 3D 아바타 마네킹 최종 아키텍처](#8-2026-12-03-1812-최종-확정-p0-최상위-표준--모듈형-3d-아바타-마네킹-아키텍처)** (`① 공용 남/여 마네킹` + `② 레고 헤드 & Head_Wig_Socket 2단 조립` + `③ Skeleton3D 본 공유 의상 레이어링 & Body Sub-Mesh Mask 클리핑 0%` + `④ PC 네이티브 Forward+ 권장 15,000~45,000 tris · 하드 상한 MAX_ASSEMBLED_TRIS = 65,000 · 단일 GLB 15 MB / 2K PBR`)를 최상위 정본 표준으로 따른다.

---

## 0. 공동대표님용 1페이지 핵심 요약 (Executive Summary)

### 왜 이전 방식이 실패했고, 상용 스튜디오는 어떻게 만드는가?
파이썬 코드로 구슬·원기둥을 이어 붙여 사람 얼굴과 손을 만드는 방식은 백 번 고쳐도 소시지 머리카락과 볼링공 손밖에 나오지 않습니다(전면 영구 폐기 완료). 실제 상용 서브컬처·격투게임 스튜디오가 소수 정예로 최상위 3D 캐릭터를 빠르게 뽑는 정통 방식은 딱 **두 가지**입니다.

1. **경로 A (프로 조각 애니 인체 원형 활용 · 무료 `$0`):** 이미 전문 3D 조형사가 깎아 놓은 **진짜 애니 얼굴 + 입체 눈/속눈썹 + 5손가락 관절 인체 원형**(VRoid Studio 상업 허용 베이스 / Blender·MPFB2 CC0 베이스)을 가져와, 그 위에 Blender에서 제대로 된 옷 주름·갑주·머리카락 다발을 입히는 방식입니다. **얼굴·손 기형 확률이 0%** 입니다.
2. **경로 B (클라우드 AI 2D→3D 하이폴리 스컬프팅 · 월 `$20~$30` 또는 건당 `$0.15~$0.40`):** 잘 그린 2D 앞·옆·뒤 원화를 최신 클라우드 AI(**Tripo3D v3.0 / Hyper3D Rodin Gen-2 / Hunyuan3D-2**)에 넣어 **5만~10만 폴리곤 조각상과 UV 텍스처**를 2분 만에 뽑은 뒤, Blender에서 관절(53본)만 심는 방식입니다. **복잡한 망토·갑주·용·명검 조형 속도가 5배 이상 빠릅니다.**
   - *로컬 PC 사양 팩트 체크:* 현재 스튜디오 PC의 **`GTX 1060 6GB`** 는 Blender 작업과 Godot 구동에는 충분하지만, 로컬 무료 AI(`Hunyuan3D-2`)의 **고해상도 텍스처 생성(`12~16GB VRAM` 필수)** 에서는 메모리가 터집니다. 따라서 PC를 새로 살 필요 없이 **클라우드 API(월 $20 내외)** 를 쓰는 것이 압도적으로 유리합니다.

> [!IMPORTANT]
> ### 대표님 즉시 결정 요청 박스 (아래 2가지 중 1개를 선택해 승인해 주세요!)
> - **[안 1 · 수석 아키텍트 강력 추천 (`월 $20~$30` 하이브리드 표준)]**
>   - **얼굴·눈·5손가락 인체 코어**는 기형 리스크가 `0%`인 **경로 A(무료 프로 애니 베이스)** 로 잡고, 손이 많이 가는 **전용 의상·망토·갑주·크리처(청룡 등)·시그니처 무기**는 **경로 B 클라우드 AI**로 뽑아 결합합니다.
>   - **승인 요청 내역:** ① **`Tripo3D Pro` (`$20/월`, 월 3,000 크레딧·상업 라이선스·REST API 자동화 포함)** 구독 + ② 플래그십 영웅 초고디테일 스컬프트용 **`fal.ai` 서버리스 크레딧 `$10~$20` 충전** (`Hyper3D Rodin Gen-2` 건당 `$0.40` / `Hunyuan3D-2` 건당 `$0.16` 종량제 호출, 월 고정비 없음).
> - **[안 2 · 외부 결제 `$0` 즉시 착수 (경로 A 단독)]**
>   - 유료 클라우드 AI 결제 없이 **경로 A(VRoid Studio 상업 허용 베이스 + MPFB2/Blender CC0 5손가락 베이스 + Blender 4.3/5.3 수동 의상/헤어 조형)** 만으로 먼저 1호 플래그십 헤드·전신 PoC를 제작해 `[ART-AUDITOR]` 검수에 상정합니다.
> - **보안 전달 방식:** 승인 시 발급된 API 키는 Git 저장소에 절대 적지 않고, 비공개 릴레이 메모 또는 워크스테이션 환경변수(`TRIPO_API_KEY`, `FAL_KEY`)로만 주입합니다.

---

## 1. 로컬 워크스테이션 하드웨어 실측 진단 (`GTX 1060 6GB`)

실제 워크스테이션 환경(`NVIDIA GeForce GTX 1060 6GB`, Pascal `GP106` / CUDA Compute Capability `sm_61`, `Blender 5.3` & `Blender 4.3.2 LTS`) 기준 작업별 가용성 실측표입니다.

| 공정 단계 | 로컬 `GTX 1060 6GB` 처리 가능 여부 | 기술적 근거 및 병목 지점 |
| :--- | :---: | :--- |
| **Blender 4.3.2 / 5.3 스컬프팅·리토포·53본 리깅** | **완벽 가능 (`🟢`)** | `50K~200K tris` 편집, Multires 스컬프팅, `2048px` 노멀/AO 베이킹 모두 6GB VRAM 내 쾌적 구동 |
| **Godot 4.7.2 Forward+ 5앵글 검수 캡처 & 60fps** | **완벽 가능 (`🟢`)** | D3D12/Vulkan `4× MSAA` + 4슬롯 셀 셰이딩 + 시그니처 VFX 실GPU 렌더링 검증 완료 |
| **로컬 `Hunyuan3D-2mini (0.6B)` 형상(Shape)만 생성** | **제한적 가능 (`🟡`)** | `fp16` + CPU 오프로딩 적용 시 `5~6GB VRAM` 턱걸이로 **무텍스처 백색 메쉬**까지만 생성 가능 (`sm_61`은 네이티브 `bfloat16`/TensorCore 미지원으로 건당 수 분 소요) |
| **로컬 `Hunyuan3D-2` 풀 파이프라인 (Shape + 고해상도 텍스처)** | **불가 (`🔴 OOM`)** | 멀티뷰 디퓨전 + `Hunyuan3D-Paint` PBR 베이킹 단계는 최소 **`12GB~16GB VRAM`** 을 요구하므로 로컬 6GB에서 Out-Of-Memory 발생 → **클라우드 API(`$0.15/건`)로 우회 필수** |

---

## 2. 경로 A 상세 설계 — 프로 조각 애니 휴머노이드 베이스 + Blender 본격 조형

### 2.1 어떻게 진짜 애니 얼굴·5손가락·3D 눈·헤어를 확보하는가?
경로 A는 바닥부터 도형을 코딩하는 대신, 전문 캐릭터 모델러가 조각해 둔 검증된 인체 토폴로지 위에서 출발합니다.

1. **진짜 애니 얼굴 토폴로지 & 3D 안구 (`Face & Eye Rig`):**
   - 눈 둘레(안륜근)와 입 둘레(구륜근)에 동심원 쿼드 엣지 루프가 흘러 측면에서 봐도 이마·콧날·코끝·윗입술·턱선의 입체 실루엣이 자연스럽습니다.
   - 눈은 2D 그림판 스티커가 아니라 **오목한 3D 홍채 메쉬 + 볼록 각막 하이라이트 + 알파 컷아웃 입체 속눈썹/눈썹** 구조이며, `Angry` / `Joy` / `Sorrow` / `Blink` / `Mouth_A` 표정 BlendShape가 기본 내장됩니다.
2. **진짜 5손가락 관절 손 (`30-Bone 5-Finger Hands`):**
   - 양손 각각 `Thumb`·`Index`·`Middle`·`Ring`·`Little` 각 3마디(`좌 15본 + 우 15본 = 총 30본`)와 손바닥 너클 볼륨이 온전히 살아 있어, 검이나 금쇄봉 자루를 실제로 감싸 쥐는 반주먹(Combat Grip)과 편 손 포즈를 완벽히 소화합니다.
3. **레이어드 애니 헤어 카드/스트랜드 (`Tapered Hair Bundles`):**
   - VRoid Studio의 프로시저럴 헤어 브러시 또는 Blender Bezier Curve(`Bevel Object` + `Taper Profile`)로 **뿌리 볼륨 → 주력 가닥 → 잔머리 끝단(날카로운 팁 수렴)** 3계층을 쌓고 UV를 수직 정렬하여, `shaders/toon_character.gdshader`의 `material_surface_type = 2.0` 커브드 엔젤링 하이라이트가 정수리 도넛 현상 없이 매끄럽게 흐릅니다.
4. **패턴 기반 의상·망토 조형 (`Pattern Extrude + Cloth Sculpt`):**
   - 원기둥에 색만 칠하지 않고, 바디 토폴로지에서 의상 패턴을 분리(`Duplicate → Solidify 두께 부여`)한 뒤 Blender `Cloth Brush` 및 `Multiresolution` 스컬프팅으로 겨드랑이·팔꿈치·허리띠 접힘 주름과 망토 자락 플레어를 조형합니다.

### 2.2 즉시 사용 가능한 오픈/상업 허용 베이스 메쉬 소스 검증표 (`2025–2026` 라이선스 실조사)

| 베이스 소스 | 핵심 강점 (적합 체형) | 5손가락 / 얼굴 | 공식 라이선스 및 상업용 게임 탑재 조건 (실조사 확인) |
| :--- | :--- | :---: | :--- |
| **VRoid Studio 정식 에디터 & 프리셋** (`vroid.com`, pixiv Inc.) | 최상급 정통 일본 애니 남/여 두상·3D 눈·표정 52종·헤어 브러시 내장 | **5손가락 완비** (`J_Bip_*`) + 3D 안구 | 기본 프리셋은 CC0가 아닌 pixiv 저작권이나, **VRoid Studio 가이드라인에 의거 상업용 게임(Steam/모바일/웹) 내 캐릭터 탑재·배포 무료 허용**. *(단, 유저가 VRoid 파츠를 재조합해 내보내는 '경쟁 아바타 제작 툴'에 쓰는 행위 및 타사 IP 침해만 금지)* |
| **VRoid 구 베타 공식 CC0 샘플** (예: *Sendagaya Shino* 등 CC0 명시본) | 저작권 완전 포기 상태의 검증된 애니 `.vrm` 샘플 | **5손가락 완비** + 애니 헤드 | **`CC0 1.0 Public Domain`** — 출처 표기 의무 없이 수정·재배포·상업 게임 탑재 100% 자유 *(개별 다운로드 페이지 CC0 표기본 한정)* |
| **MPFB2 (MakeHuman Plugin for Blender v2)** (Blender Extensions 공식) | 슬라이더로 **초거대 근육질 브루저(2.4m급)** 부터 장신/슬림 체형까지 즉시 생성 | **5손가락·발가락 완비** + Rigify 호환 | 플러그인 코드는 `GPLv3`이나, **생성되는 코어 인체 베이스 메쉬·스킨·기본 리그는 전량 `CC0 1.0 Public Domain`** (상업 게임 무제한 자유) |
| **Blender Foundation *Human Base Meshes*** (`blender.org` 공식 번들) | Blender Studio 수석 스컬프터가 깎은 클린 쿼드(Stylized/Realistic) 인체·두상 | **5손가락 완비** + 정석 쿼드 루프 | **`CC0 1.0 Public Domain`** — 커스텀 스컬프팅 출발점으로 최적 |
| **Quaternius *Universal Base Characters*** (`quaternius.com` / `itch.io`) | 게임 엔진 즉시 투입용 Superhero / Regular / Teen 남녀 경량 쿼드 메쉬 | **5손가락 완비** + 휴머노이드 리그 | **`CC0 1.0 Public Domain`** — 로우~미드폴리 실루엣 및 손 토폴로지 이식용으로 우수 |
| **VRM Add-on for Blender** (`Saturday06/VRM-Addon-for-Blender`) | Blender 4.3/5.3에서 `.vrm` 임포트·머티리얼/본 정규화 필수 오픈소스 도구 | `.vrm` ↔ `.glb` 무손실 변환 | **`MIT License`** — 상업 파이프라인 자유 통합 |

---

## 3. 경로 B 상세 설계 — 클라우드 AI Image-to-3D 4대 서비스 실측 비교표 (`2025–2026`)

고해상도 컨셉 원화(정면 단일 또는 정면·측면·후면 멀티뷰)를 입력해 하이폴리 3D 메쉬와 PBR UV 텍스처를 생성하는 4대 플랫폼의 **실조사 비교 결과**입니다.

| 비교 항목 | **Tripo3D (`v2.5` / `v3.0`~`H3.5`)** | **Meshy (`Meshy-4` / `5` / `6`)** | **Hyper3D Rodin (`Gen-1.5` / `Gen-2`)** | **Tencent `Hunyuan3D-2` (`2mv` / `2mini`)** |
| :--- | :--- | :--- | :--- | :--- |
| **메시 토폴로지** | `v3.0+` **Smart Low-Poly & 깔끔한 Quad 리토포** + 파츠 분할(Segmentation) + 오토리깅 내장 (`v2.5` 무료판은 기본 Tri) | `Smart Topology`로 3K~300K 폴리곤 제어 및 **Quad-dominant** 리메시·이족 오토리깅 지원 | **업계 최고 수준 Clean Quad 옵션** + `BANG` 파츠별 분리 메쉬 슬라이싱 (`GLB/FBX` 직출력) | 고밀도 Marching-Cubes Triangle 메쉬 (실루엣 탄탄하나 **Blender QuadriFlow 리토포 필수**) |
| **얼굴·손가락 정밀도** | `v3.0+` 의상·갑주·무기 매우 우수; A-포즈 손 벌림 원화 시 5손가락 분리 양호(미세 눈매는 경로 A 헤드 결합 권장) | 무기·갑주·소품·몬스터에 강점; 섬세한 일본풍 애니 얼굴 이목구비는 다소 둥글게 뭉개짐 | **4종 중 최상위 조각 디테일** — 최대 5장 멀티뷰 입력 시 옷주름·근육·얼굴 윤곽·손가락 분리도가 ZBrush 초벌에 가장 근접 | `2mv`(멀티뷰) 입력 시 비례·실루엣 정확도 최상급; `2mini(0.6B)`는 손끝·장신구 디테일 소폭 저하 |
| **PBR UV 품질** | 자동 UV 언랩 + Texture v3.5 샤프 PBR (`Albedo/Normal/Roughness`, 상위 최대 4K~8K) | 깔끔한 멀티채널 PBR 맵 분리(최대 4K~8K) 및 AI 재텍스처링 우수 | 고밀도 클린 PBR ~ HighPack 최대 12K 텍스처 지원 | `Hunyuan3D-Paint` 고품질 디퓨즈/PBR 생성 (**단 로컬 6GB 구동 불가, 클라우드 API 필수**) |
| **API 자동화** | **`developers.tripo3d.ai` 완비** (`1 cr = $0.01` 정찰제; HD 생성 `~$0.15~$0.30`, 리토포/리깅 `~$0.20~$0.40`) | **Pro(`$20/mo`) 이상**에서 REST API 제공 (계정 월 크레딧 풀 공유 차감) | 공식 네이티브 API는 Business(`$120/mo`) 전용이나, **`fal.ai` 경유 시 월 구독 없이 건당 `~$0.40` API 호출 가능** | 오픈소스 파이썬 또는 **`fal.ai`(`~$0.16/건`) · `Replicate`(`~$0.13~$0.15/건`)** REST API 완비 |
| **무료 크레딧** | **월 `200 cr` 무료** (약 10~13회, `v2.5` 제한, **Public 공개·비상업 한정**) | **월 `100 cr` 무료** (다운로드 횟수·경량 모델 제한, Public 공개) | 정기 무료 크레딧 없음 (웹 프리뷰 후 확정 시 차감 체험 제한; 단건 충전 `$1.50/cr`) | 오픈소스 가중치 무료 (`github.com/Tencent/Hunyuan3D-2`) |
| **유료 월 요금 (`$/mo`)** | Starter `$5~$13/mo` (`750 cr`)<br>**Pro `$20/mo` (`3,000 cr`)**<br>Max `$90/mo` (`25,000 cr`) | **Pro `$20/mo` (`1,000 cr`)**<br>Premium `$40/mo`<br>Ultra `$100/mo` | **Creator `$30/mo`** (~60모델, 웹 전용)<br>Business `$120/mo` (공식 API)<br>*또는 `fal.ai` `$0/mo` 종량제* | 로컬 `$0/mo` (형상 한정)<br>**클라우드 API `$0/mo` + 건당 `$0.13~$0.16` 종량제** |
| **상업 라이선스** | 무료 플랜 **상업 불가** / **Pro(`$20/mo`) 이상 Private 생성물 100% 상업 소유권 허용** | 무료 플랜 `CC BY 4.0`(출처 표기 의무) / **Pro(`$20/mo`) 이상 무표기 완전 상업 소유권** | **Creator/Business 유료 티어 및 정식 유료 API 출력물 상업 이용 허용** | **Tencent Hunyuan Community License** — 인디·중소 게임 스튜디오 상업 게임 배포 무료 허용 |

---

### 🏆 수석 아키텍트 최적 `#1` 조합 추천: `경로 A (코어 인체/헤드/5손가락) + 경로 B (Tripo v3.0 Pro + fal.ai Rodin Gen-2)` 하이브리드

단일 툴 하나만 고집하면 약점이 생깁니다. 상용 퀄리티와 양산 속도를 동시에 잡는 **최적 `#1` 정답 조합**은 다음과 같습니다:

1. **얼굴·3D 안구·표정 BlendShape·5손가락 손 = `경로 A` 고정 (`$0`):**
   - AI 생성 모델의 최대 약점인 *"입안/안구가 한 덩어리로 붙어 표정을 못 짓는 문제"* 와 *"손가락 사이 물갈퀴 유착"* 을 원천 제거합니다. 캐릭터의 생명인 얼굴과 다섯 손가락은 검증된 **VRoid 상업 허용 베이스 / MPFB2·Blender CC0 베이스**를 씁니다.
2. **일반 신캐 의상·갑주·시그니처 무기·프롭 양산 = `Tripo3D Pro ($20/월, 3,000 크레딧)` 주력:**
   - 같은 `$20/월` 대비 크레딧 제공량(`3,000 cr` vs Meshy `1,000 cr`)이 3배 많고, `v3.0+` Quad 리토폴로지·파츠 세그멘테이션·REST API(`$0.01/cr`)가 가장 매끄러워 파이썬 자동화 스크립트 연동에 최적입니다.
3. **플래그십 영웅·거대 레이드 보스·크리처(청룡 등) 초정밀 조각 = `fal.ai` 경유 `Hyper3D Rodin Gen-2 (~$0.40/건)` 핀포인트 투입:**
   - `$120/월` Business 구독을 끊지 않고도 `fal.ai` 종량제 API로 꼭 필요한 핵심 플래그십 원형만 건당 약 550원(`$0.40`)에 **Rodin Gen-2 최고급 Clean Quad 멀티뷰 메쉬**로 뽑아낼 수 있습니다.

---

## 4. HeroCraft 오리지널 신캐 고속 양산 표준 6단계 공정 (Reusable SOP)

앞으로 모든 HeroCraft 오리지널 영웅·커스텀 파츠·보스는 아래 **6단계 표준 컨베이어 벨트**를 따라 동일한 최상위 품질로 고속 생산합니다.

```mermaid
flowchart TD
    S1["1단계: 컨셉 3면도 & 컬러 스크립트<br/>A-Pose(5손가락 펼침) 정·측·후면 + 60-30-10 배색"] --> S2["2단계: 경로 A/B 하이폴리 원형 확보<br/>인체/얼굴/손(경로 A) + 의상/갑주/무기(경로 B AI)"]
    S2 --> S3["3단계: Blender 리토포 & 53본 리깅<br/>4슬롯 분리 · +Z 정규화 · DEF-*/J_Bip_* + 손가락 30본<br/>validate-glb 기계 관문 통과"]
    S3 --> S4["4단계: 4슬롯 회화적 셀 셰이더 룩뎁<br/>0=Cloth(원단AO) · 1=Skin(코랄SSS) · 2=Hair(엔젤링) · 3=Metal"]
    S4 --> S5["5단계: 애니 작화급 VFX & 전투 정합<br/>3D 검기 리본 · 알파시저 먹선 스미어 · 89+ 클립/히트박스 1:1"]
    S5 --> S6["6단계: 5앵글 GPU 캡처 & 독립 [ART-AUDITOR]<br/>gemini-4-carbon-high 전수 육안 감사 APPROVE"]
```

### 단계별 실행 규격 및 자동화 도구 연결

1. **Stage 1 — 컨셉 3면도 & `HeroColorScript` 60-30-10 설계:**
   - 팔 각도 `40°` A-Pose, **다섯 손가락을 완전히 펼친 손등 뷰**, 망토/무기 탈착 레이어가 분리된 정면·측면·후면 시트를 준비합니다.
   - 원색 프로그래머 RGB(`1,0,0` 등)와 순백(`>0.92`)/순흑(`<0.10`)을 배제한 60-30-10 팔레트와 색상 연동 잉크 외곽선 톤을 확정합니다.
2. **Stage 2 — 경로 A/B 하이폴리 원형 확보 (원시 도형 코딩 `0%`):**
   - 인체·두상·3D 안구·5손가락은 경로 A 표준 베이스에서 로드하고, 전용 의상·견갑·망토·무기는 경로 B 멀티뷰 AI 생성(또는 Blender 스컬프팅)으로 확보해 결합합니다.
3. **Stage 3 — Blender 리토폴로지 · 4슬롯 아틀라스 · 53본(+손가락) 스키닝:**
   - Blender `4.3.2 LTS` / `5.3`에서 정면 `+Z`, 스케일 `1.0` 정규화 후 재질 서피스를 최대 **4슬롯(`Mat_Cloth`, `Mat_Skin`, `Mat_Hair`, `Mat_Metal` + 선택적 `Mat_EyeCutout`)** 으로 병합하고 `1024~2048px` UV 텍스처를 베이킹합니다.
   - 기존 89+ 전투 클립과 즉시 호환되도록 `DEF-*` 53본(또는 Godot `SkeletonProfileHumanoid` `BoneMap` 매핑 `J_Bip_*`) + 좌·우 5손가락 본을 스키닝해 `.glb`로 익스포트합니다.
   - **필수 기계 게이트:** `py tools/char_pipeline_scaffold.py validate-glb <exported.glb>` 실행 → 버텍스 수·UV·양손 손가락 본·원시 노드 잔재 검사 `EXIT=0` 통과 필수!
4. **Stage 4 — 4슬롯 셀 셰이더 룩뎁 스캐폴딩:**
   - `py tools/char_pipeline_scaffold.py scaffold --id <char_id> --glb res://assets/models/heroes/<char_id>.glb --out <staging_dir>` 실행으로 매니페스트·4슬롯 셀 룩뎁 스텁·본맵 검증기·5앵글 캡처 하네스·검수서 템플릿 5개 파일을 1초 만에 생성합니다.
   - `shaders/toon_character.gdshader`의 `material_surface_type` (`0.0=Matte Cloth + cloth_painterly_ao.png`, `1.0=Skin 코랄 SSS`, `2.0=Hair 커브드 엔젤링`, `3.0=Metal 2단 스페큘러`) 및 `toon_outline.gdshader`(속눈썹 알파 컷아웃은 `next_pass` 자동 제외)를 적용합니다.
5. **Stage 5 — 애니 작화급 시그니처 VFX & 전투 인과관계 정합:**
   - 뿌연 반투명 구체 글로우를 배제하고 월드공간 3D 검기 리본(`vfx_blade_trail.gd`), 알파 시저 먹선 참격, 히트스톱·방향성 카메라 펀치를 결합하며, 공격 부위·접촉 프레임·피격 반응 계약을 검증합니다.
6. **Stage 6 — 5앵글 Forward+ 캡처 & 독립 `[ART-AUDITOR]` (`gemini-4-carbon-high`) 승인:**
   - 스캐폴드의 `<char_id>_capture_5angles.gd`로 저장소 외부 스테이징 폴더에 `front`, `side`, `back`, `face_closeup`, `in_game_pose` 5장을 Forward+ 실GPU로 캡처합니다.
   - 독립 `[ART-AUDITOR]` 세션이 [ART_AUDITOR_PROTOCOL.md](ART_AUDITOR_PROTOCOL.md)에 따라 5장을 `read_file`로 직접 검수하고 `C:\dev\emped_ceo_relay\art_audit\<char_id>.json`에 `"APPROVE"`를 기록한 에셋만 정식 게임 로스터와 `/studio/`에 출시합니다.

---

## 5. 루트 C(경로 A + 경로 B 하이브리드) Phase 1 실행 인프라 & 키 보안 규격

본 마스터의 6단계 공정을 즉시 실행하기 위한 자동화 도구와 보안 규격은 다음과 같이 정본화되어 있습니다 (세부 실행 로그 및 현황: [ROUTE_C_PHASE1_STATUS.md](ROUTE_C_PHASE1_STATUS.md)).

1. **클라우드 3D 자동 호출 CLI (`tools/cloud_3d_fetch.py`):**
   - Python 3 표준 라이브러리 전용으로 `fal-rodin`(`Hyper3D Rodin Gen-2`, Clean Quad), `fal-hunyuan`(`Hunyuan3D-2`), `tripo-v3`(`Tripo3D v3.0 / v2.5`) 3대 엔진을 단일 명령으로 호출합니다.
   - 다운로드 직후 [char_pipeline_scaffold.py](../../tools/char_pipeline_scaffold.py)의 `validate-glb` 기계 게이트를 자동 실행하여 저폴리곤·무UV·손가락 본 누락·원시 도형 잔재를 차단합니다.
2. **비밀 키 격리 및 저장소 무오염 원칙:**
   - API 키(`TRIPO_API_KEY`, `FAL_KEY`)는 Git 저장소 밖에 위치한 사용자 홈 전용 파일(`~/.emped_3d_keys.env`) 또는 프로세스 환경변수로만 로드하며, 저장소 내 코드·문서·로그에 리터럴 키 값이나 로컬 사용자 홈 절대경로를 절대 기록하지 않습니다.
   - 원시 클라우드 `.glb` 및 5앵글 검수 렌더 원본은 저장소 외부 격리 경로(`C:/dev/emped_videos/cloud_3d_raw/`)에 보관하고, `[ART-AUDITOR]`가 `APPROVE`한 최종 정규화 에셋만 `assets/models/`로 승격합니다.

---

## 6. 1차 검증 파일럿(샹크스 · 카이도우 PoC) → 본편 확산 게이트

루트 C 파이프라인의 실전 퀄리티와 리깅 안정성을 비용 리스크 없이 확인한 뒤 오리지널 로스터 전체로 확장하기 위해, 아래 2단계 검증 게이트를 적용합니다.

| 단계 | 대상 에셋 | 투입 엔진 / 라이선스 용도 | 통과 관문 (Exit Criteria) |
| :---: | :--- | :--- | :--- |
| **Gate 1 (내부 PoC 검증)** | **샹크스 · 카이도우** 1차 `.glb` PoC | `Tripo3D` 무료 200크레딧 (`내부 비주얼 PoC · Blender 리깅 테스트 전용`, **공개/상업 배포 절대 금지**) | `validate-glb` `EXIT=0` + Blender 53+30본 리깅 정합 + Forward+ 5앵글 육안 확인 |
| **Gate 2 (본편 상업 확산)** | **오리지널 맨손 3체형 (`날렵이 · 평범이 · 뚱이`)** 및 HeroCraft 정규 영웅 | **상업 소유권 100% 보장** 경로 A(상업 허용 VRoid/CC0 베이스) + 유료 경로 B(`Tripo3D Pro` 또는 `fal.ai Rodin Gen-2 / Hunyuan3D-2`) | 6단계 SOP 완주 + 기존 전투/89+모션/히트박스 100% 호환 + 독립 **`[ART-AUDITOR]` 5앵글 `APPROVE`** |

---

## 7. 오리지널 맨손 3체형 (날렵이 · 평범이 · 뚱이) 루트 C 하이엔드 업그레이드 로드맵 (2026-12-03 대표님 확정)

> [!IMPORTANT]
> **2026-12-03 대표님 지시 반영 (`1709` 확정):** 1차 PoC 검증 직후, HeroCraft의 **공개 IP 안전 100% 대표 영웅 3체형(`날렵이 Agile` · `평범이 Balanced` · `뚱이 Heavy`)** 역시 동일한 **루트 C 6단계 하이엔드 파이프라인**으로 업그레이드하여 스팀·블로그·인스타·웹 정식 빌드 전체의 대표 비주얼 퀄리티를 수직 상승시킵니다. *(※ 신규 파편 문서를 만들지 않고 본 정본 마스터에 누적 등재함)*

### 7.1 실행 및 검증 순서 (Zero-Waste 2-Step Rollout)
1. **1단계 — 선행 PoC 검증 (`샹크스 · 카이도우`):**
   - 먼저 `Tripo3D` 무료 200크레딧으로 생성하는 샹크스·카이도우 1차 `.glb` 산출물로 **`validate-glb` 기계 검증 + Blender 53+30본 리깅 PoC + Forward+ 5앵글 실GPU 렌더링**을 완료하여, 루트 C 파이프라인의 실전 조형 품질과 스키닝 변형 안정성을 눈으로 확정합니다.
2. **2단계 — 오리지널 맨손 3체형 즉시 리메이크 착수:**
   - 1차 PoC 품질이 확인되는 즉시, 대외 공개·마케팅·상용 출시의 핵심 얼굴인 **오리지널 맨손 3체형(`날렵이 Agile`, `평범이 Balanced`, `뚱이 Heavy`)** 을 동일한 **루트 C 6단계 공정(Stage 1~6)** 으로 순차 하이엔드 리메이크합니다.
   - 제작 우선순위: **`평범이 (Balanced)` (표준 리깅/콤보 기준점) → `날렵이 (Agile)` (역동적 헤어·슬림 실루엣) → `뚱이 (Heavy)` (거구 상체·대형 5손가락 핸드)** 순으로 진행해 본 리타겟 오차를 최소화합니다.

### 7.2 오리지널 맨손 3체형 비주얼 타깃 스펙 (3-Body Visual Target Spec)

3체형 모두 원시 기하 도형(`bpy` 구/원기둥) 코딩 `0%` 및 `PIL` 그림판 얼굴 `0%` 원칙을 엄수하며, **경로 A(3D 안구·입체 얼굴·5손가락 인체 코어) + 경로 B(의상·주름·헤어 볼륨 하이폴리 스컬프트)** 하이브리드로 제작합니다.

| 체형 ID | 핵심 실루엣 & 아키타입 | 얼굴 · 헤어 타깃 | 5손가락 맨손 & 디테일 | 4슬롯 셀 셰이더 (`toon_character.gdshader`) 배정 |
| :--- | :--- | :--- | :--- | :--- |
| **`날렵이 (Agile)`** | 날렵한 스트리트·무술가 실루엣 (긴 사지·가벼운 스탠스·경쾌한 허리/어깨 비율) | 날카롭고 생동감 있는 애니 눈매 + **역동적 다층 헤어 스트랜드** (방향성 끝단 테이퍼링) | **5손가락 맨손 + 손목/너클 테이핑·오픈핑거 글러브** 디테일 (`좌15 + 우15 = 30본`) | `0=Matte Cloth`(트레이닝복·주름 AO), `1=Skin`(코랄 SSS), `2=Hair`(커브드 엔젤링), `3=Metal`(버클/지퍼 포인트) |
| **`평범이 (Balanced)`** | 균형 잡힌 정통 격투가·히어로 실루엣 (안정적 V-테이퍼 상체·선명한 격투 도복/재킷 라인) | **선명한 애니 정통 주인공 얼굴**(3D 안구 + 입체 속눈썹 + 표정 BlendShape) & 정돈된 스파이크 헤어 | **5손가락 정통 맨손** (정권 쥐기·장저 펴기 변형 0% 클린 토폴로지) | `0=Matte Cloth`(선명한 복장 주름·원단 AO), `1=Skin`(코랄 SSS), `2=Hair`(엔젤링), `3=Metal`(벨트·장식 2단 스페큘러) |
| **`뚱이 (Heavy)`** | 압도적 덩치·묵직한 상체 근육과 넓은 어깨 실루엣 (강렬한 흉곽·전완근·단단한 하체 중심) | **개성 있는 호쾌한 애니 얼굴**(강한 눈썹·굵은 턱선·입체 표정) & 묵직한 헤어 볼륨 | **5손가락 큰 손**(두꺼운 손가락 마디·넓은 손바닥·강력한 잡기/바닥찍기 실루엣) | `0=Matte Cloth`(두꺼운 원단 드레이프), `1=Skin`(넓은 상체 근육 코랄 SSS), `2=Hair`(엔젤링), `3=Metal`(헤비 완갑/벨트 링) |

### 7.3 상업 라이선스 안전 규칙 (Commercial IP & Licensing Firewall)
1. **무료 크레딧 산출물 = 내부 PoC 전용 엄격 격리:**
   - `Tripo3D` 무료 200크레딧 플랜 산출물은 **Public 공개·비상업 한정**이므로, 오직 **내부 비주얼 PoC 및 Blender 리깅 파이프라인 테스트** 용도로만 사용합니다.
   - 무료 크레딧 산출물은 절대로 Git 저장소(`assets/models/`), 공개 웹 빌드, `/studio/`, 네이버 블로그, 인스타그램 릴스, 스팀 상점 페이지에 포함하지 않습니다.
2. **공개·상업 정식 배포용 3체형 = 상업 소유권 100% 보장 소스만 최종 베이크:**
   - 블로그·인스타·스팀·공개 웹 정식 빌드에 투입되는 최종 `날렵이 · 평범이 · 뚱이` `.glb` 에셋은 반드시 상업 소유권이 100% 보장되는 아래 조합으로만 최종 베이크합니다:
     - **인체·얼굴·3D 안구·5손가락 코어:** **경로 A** (상업 게임 탑재 무료 허용 **VRoid Studio 정식 프리셋** 또는 **CC0 1.0 Public Domain** — `MPFB2` 코어 메쉬 / `Blender Human Base Meshes` / `Quaternius`)
     - **전용 의상·글러브/테이핑·헤어·프롭 하이폴리:** **유료 경로 B** (**`Tripo3D Pro`** 유료 Private 상업 소유권 티어, 또는 **`fal.ai` 경유 `Hyper3D Rodin Gen-2` / `Hunyuan3D-2`** 상업 허용 유료 API 출력물) + Blender 수동 리토포·리깅 마무리
3. **에셋 출처 증빙 기록:**
   - 각 체형별 최종 `.glb` 승격 시 메타데이터에 `license_tier`(`COMMERCIAL_CLEARED`)와 사용 베이스/유료 API 티어를 명시하고, 무료 PoC 파일과 물리 폴더를 분리 관리합니다.

### 7.4 기존 전투 시스템 100% 호환 유지 & 독립 검수 관문
1. **전투 프레임 · 히트박스 · 콤보 생태계 0% 파손 원칙:**
   - 업그레이드 대상은 오직 **시각 메쉬·5손가락 스키닝·3D 안구/얼굴·4슬롯 셀 셰이더 껍데기**에 한정합니다.
   - 기존 3체형(`body_morph_data.gd`, `fighter_base.gd`, `jungwon_combo_profile.gd`)의 **프레임 데이터 · 히트박스/허트박스 치수 · 바운드/스크류/벽꽝 · `VV` 능동 탈출기 · `정원 모델(jungwon_mp)` · 89+~209 모션 클립**은 단 1프레임도 변경하지 않고 100% 호환 유지합니다.
   - 이를 위해 Blender 익스포트 단계에서 기존 `DEF-*` 53본(+ 좌·우 손가락 30본 = 53+30본) 본 계층·피벗·정면 `+Z` 방향·체형별 콜리전 높이를 정확히 일치시킵니다.
2. **필수 기계·전투·시각 3중 관문:**
   - **기계 관문:** `py tools/char_pipeline_scaffold.py validate-glb <body_glb>` (`EXIT=0`, 버텍스/UV/양손 5손가락 본/원시 도형 0건).
   - **전투 회귀 관문:** 기존 3체형 핵심 QA 스위트(`tests/verify_3body_real_input_qa.gd`, `tests/verify_signature_combo_trials.gd`, `tests/verify_combo_extension.gd`, `tests/verify_jungwon_combo_profile.gd`, `tests/verify_motion_library.gd`) 전부 `EXIT=0` + [COMBAT_MOTION_HIT_REACTION_REVIEW.md](../COMBAT_MOTION_HIT_REACTION_REVIEW.md) 접촉·부위·회수 계약 준수 확인.
   - **독립 비주얼 관문:** 제작 워커의 자가 `PASS`를 영구 금지하며, 독립 **`[ART-AUDITOR]` (`gemini-4-carbon-high`)** 세션이 Forward+ 실GPU **5앵글(`front`, `side`, `back`, `face_closeup`, `in_game_pose`)** 을 직접 육안 검수해 **`APPROVE`** 판정을 기록한 3체형 에셋만 정식 게임 로스터 및 대외 공개 채널에 승격합니다.


---

## 8. 2026-12-03 `1812` 최종 확정 P0 최상위 표준 — 모듈형 3D 아바타 마네킹 아키텍처

공동대표단(`동료를 위한 모듈형 3D 아바타 시스템 설명서` 최종안, `2026-12-03 18:12 KST`)이 확정한 **HeroCraft 캐릭터·커스터마이징·상점·UGC 관통 최상위 3D 아키텍처**입니다. 런타임 구현 정본은 [`scripts/rig/modular_avatar_assembler.gd`](../../scripts/rig/modular_avatar_assembler.gd), 자동 회귀 검증은 [`tests/verify_modular_avatar.gd`](../../tests/verify_modular_avatar.gd), Godot 임포트·리타겟 보조 명세는 [`docs/VROID_EXTERNAL_3D_PILOT_DESIGN.md`](../VROID_EXTERNAL_3D_PILOT_DESIGN.md)에 동기화됩니다.

```mermaid
flowchart LR
    M["① 공용 마네킹 (남/여 2종)<br/>목 아래 몸통 + 반팔/반바지<br/>53+30본 공용 Skeleton3D"] --> H["② 2단 헤드 & 가발 조립<br/>1단: Neck Seam Ring 두상 통교체<br/>2단: Head_Wig_Socket 자석 가발"]
    H --> G["③ 본 공유 의상 6슬롯<br/>mesh.skeleton = NodePath('..')<br/>Body Sub-Mesh Mask 클리핑 0%"]
    G --> W["④ PC 네이티브 Forward+ 예산 게이트<br/>권장 15,000 ~ 45,000 tris (상한 65,000)<br/>단일 GLB ≤15 MB · 2K PBR · 60fps"]
```

### 8.1 ① 공용 마네킹 (`Base Body` — 남/여 기본 2종 · 로스트사가 맨몸 감성)
1. **최상위 Quad 토폴로지 마네킹 딱 2종(`Male Base` / `Female Base`):**
   - 목 아래 몸통 + 기본 반팔/반바지 구성의 남/여 마네킹 **각 1종(총 2종)** 만 초고밀도 검증을 거쳐 제작합니다.
   - **AI 원시 메쉬 금지 (`1613` 아트 헌법):** 기초 마네킹 2종과 인간 기본 헤드는 `Tripo3D`/`Meshy` 원시 메쉬나 파이썬 기하 도형(`bpy` 구·원기둥, `PIL.ImageDraw`)으로 절대 만들지 않으며, 오직 **`VRoid Studio` 상업 허용 베이스 / `MPFB2` CC0 베이스 + Blender 정규화**로 관절 웨이트와 5손가락(`좌15 + 우15 = 30본`) 토폴로지를 100% 무결점으로 구축합니다.
2. **단일 스켈레톤 구동 원칙:**
   - 모든 공격·이동·콤보·피격·승리 비틱 이모션(`89+`~`209` 클립) 애니메이션은 **오직 이 공용 마네킹 `Skeleton3D`(`53+30본` / `J_Bip_*` 표준 휴머노이드 매핑) 단 1규격**만 구동합니다.
3. **`날렵이 · 평범이 · 뚱이` 3체형 100% 공용 호환:**
   - 동일 공용 마네킹 스켈레톤 위에서 `BodyPreset` (`AGILE` 날렵이 · `BALANCED` 평범이 · `HEAVY` 뚱이) 본 비율 스케일 + Shape Key(`body_slim` / `body_bulk`) 프리셋으로 체형을 분화하여, **모든 헤드·가발·의상·모션이 3체형 간 100% 공용 호환**됩니다.

### 8.2 ② 헤드 & 가발 2단 조립 (레고 머리 통교체 + `Head_Wig_Socket`)
1. **1단 — 헤드 파츠 통교체 (레고 머리):**
   - 2D 얼굴 스티커 교체가 아니라 **목 절단면 윗부분(두상·귀·후두부 전체)** 을 통째로 교체합니다 (`인간 애니 얼굴`, `사이버 바이저 투구`, `로봇 머리`, `동물 탈`, `해골` 등 이종 실루엣 무제한 장착).
   - 스키닝 표정 헤드는 마네킹 `Skeleton3D`에 직접 바인딩(`mesh.skeleton = NodePath("..")`)하고, 강체 투구/로봇 헤드는 `Head` 본 마운트에 결합합니다.
2. **2단 — 정수리 자석 가발 소켓 (`Head_Wig_Socket`):**
   - 교체된 모든 헤드 위 정수리 기준점에 고정 규격 `BoneAttachment3D` (`Head_Wig_Socket`) + 직립 보정 피벗(`HEAD_WIG_SOCKET_LOCAL_OFFSET = Vector3(0.0, 0.165, 0.0)`)을 두어, 다양한 3D 가발(`.glb`)을 들뜸이나 두피 관통 없이 딸깍 탈부착합니다.
3. **1mm 오차 차단 필수 정합 규격:**

| 정합 지점 | 표준 수치 / 계약 | Blender & Godot 강제 검증 규칙 |
| :--- | :--- | :--- |
| **`Neck Seam Ring` (목 절단면)** | 기준 높이 `NECK_SEAM_STANDARD_Y = 1.38m` (실측 스켈레톤 목/두상 본 높이 자동 보정 지원) | 절단 경계 루프 버텍스를 `PIN_PRESERVE`로 고정해 **Decimate 병합 금지(`0.000mm` 일치)** + 노말·피부톤(`Mat_Skin` 코랄 SSS) 통일 |
| **`Head_Wig_Socket` (정수리 소켓)** | `Head` 본 기준 로컬 오프셋 `Vector3(0.0, 0.165, 0.0)`, 회전 `(0, 0, 0)`, 스케일 `(1, 1, 1)` | 모든 가발 `.glb` 익스포트 시 원점 `(0, 0, 0)`을 동일 정수리 소켓 좌표에 맞춰 정규화 |

### 8.3 ③ 본 공유 의상 레이어링 + `Body Sub-Mesh Mask` (클리핑 `0%`)
1. **의상 6슬롯 & `Skeleton3D` 실시간 본 공유:**
   - 표준 의상 슬롯 6종: `TOP` (상의), `BOTTOM` (하의), `COAT` (외투/후디/갑주), `GLOVES` (장갑/건틀릿), `SHOES` (신발/부츠), `BACK_PROP` (등 망토/날개/장식).
   - 모든 스키닝 의상 `.glb`는 마네킹과 100% 동일한 본 이름·바인드포즈 웨이트를 내장하며, 런타임에 [`ModularAvatarAssembler`](../../scripts/rig/modular_avatar_assembler.gd)가 마네킹 `Skeleton3D` 직속 자식으로 편입해 **`mesh_inst.skeleton = NodePath("..")`** 로 관절 회전을 실시간 동기화합니다.
2. **`Body Sub-Mesh Mask` 자동 은폐 (팔꿈치 `115°` · 무릎 `95°` 굽힘 클리핑 원천 차단):**
   - 마네킹 바디는 목 칼라(`mannequin_neck`)와 5손가락 손(`mannequin_hands`)을 상시 노출로 유지하되, 의상 피복 영역 6곳을 독립 서브메쉬로 분리합니다:
     - `UPPER_ARMS (1)` · `FOREARMS (2)` · `TORSO_INNER (4)` · `THIGHS (8)` · `CALVES (16)` · `FEET (32)`
   - 장착된 모든 의상 슬롯의 `occluded_regions` 비트마스크 OR 합산을 즉시 계산해, 가려진 마네킹 서브메쉬의 `visible = false`를 자동 적용합니다 (팔꿈치 `115°`·무릎 `95°` 극한 굽힘에서도 살 뚫림 **클리핑 `0%`** 보장).

### 8.4 ④ PC 네이티브 (`Forward+`) 성능 예산 (`1100_P0` 해방) & 외부 3D 툴 역할 분담
1. **조립 완성본 PC 네이티브(`Forward+` LOD0) 예산 (`2026-12-04 1100_P0` 기준 · 구 WebGL2 `14,500 tris` 족쇄 영구 폐기):**

| 항목 | 구형 (WebGL2 족쇄 — 영구 폐기) | 현행 표준 (PC 네이티브 `Forward+` LOD0) |
| :--- | :--- | :--- |
| **조립 완성 캐릭터 권장 폴리곤** | `8,500 ~ 14,500 tris` *(폐기)* | **`15,000 ~ 45,000 tris`** (얼굴·헤어·의상 실루엣 디테일 대폭 상향) |
| **하드 상한 (`MAX_ASSEMBLED_TRIS`)** | `14,500` *(폐기)* | **`65,000 tris`** (`ModularAvatarAssembler.MAX_ASSEMBLED_TRIS = 65000` · `tools/char_pipeline_scaffold.py` 동기화) |
| **저폴리 차단 하한** | `< 1,500 tris` | **`< 1,500 tris` 거부 유지** *(기존 `v3.1` 여성/남성 마네킹 `~10,500 tris` 100% 하위 호환 보장)* |
| **단일 GLB 용량 / 텍스처** | `1.5 ~ 3.0 MB` 제한 *(폐기)* | **단일 GLB 최대 `15 MB` / `2K (2048px)` PBR 텍스처 허용** |

   - 권장 부위 배분 가이드: `공용 마네킹(5,000~12,000 tris) + 헤드(3,000~8,000 tris) + 가발(3,000~10,000 tris) + 상/하의·외투·신발(4,000~15,000 tris)` = **권장 `15,000 ~ 45,000` 트라이앵글 (하드 상한 `65,000`)**.
2. **외부 3D 제작 툴 역할 분담:**
   - **공용 남/여 마네킹 & 기본 인간 헤드:** **`VRoid Studio` 상업 허용 베이스 / `MPFB2` CC0 베이스 + Blender** (관절 웨이트·5손가락·`Neck Seam Ring` 무결점 보장).
   - **특수 헤드(로봇·동물탈·투구) · 가발 · 코트/갑주 · 무기 파츠 고속 양산:** **`Meshy` 또는 `Tripo3D` 유료 상업 티어** 생성 후 Blender **`Data Transfer`(마네킹 스켈레톤 웨이트 전사)** + 실루엣 보존 리토포/데시메이트(PC `Forward+` `15K~45K` 기준).

### 8.5 ⑤ `nalyeobi_agile_tripo_H2.5.glb` 격리 보관 정책
- 저장소 외부(`C:/dev/emped_videos/cloud_3d_raw/nalyeobi_agile_tripo_H2.5.glb`)에 확보된 통메쉬 AI 샘플은 **내부 토폴로지·실루엣 비교 참고 샘플로만 무수정 격리 보관**하며, 본편 아바타는 전량 본 **§8 모듈형 마네킹 표준**으로 구축합니다.

### 8.6 2026-12-04 Wave 3.3 — 여성 모듈형 마네킹 v3.1 4대 결함(`F1~F4`) 완치 & 남성 모듈형 격투가 마네킹 v3 구축 (`[W33-ART-V3]`)
1. **여성 모듈형 마네킹 v3.1 (`assets/models/modular/*female*`, `wig_02_twist_bob.glb`) — `[ART-AUDITOR]` 반려 사유 `F1~F4` 전수 완치:**
   - **F1 (`wig_02_twist_bob.glb`):** `UNSUBDIV` 및 헤어 `DataTransfer` 노말 전사로 발생했던 비다양체(Non-manifold) 반전 노말을 원천 제거하고, `BVHTree` 레이캐스트 기반 서브레이어 `>= 4.6mm` 방사형 이격(`toon_outline` `2.76mm` 초과 보장) + 좌측(`+X`) 귀 상단 아치 가닥 브릿지 보강 + glTF `baseColorFactor=[0.92, 0.85, 0.64, 1.0]`(`CLOTH_UMBER_INK` 웜 엄버 잉크 연동)으로 뒷머리·정수리 검푸른 아웃라인 파편 `0건` 및 좌측 귀 상단 두피 빈틈 `0%` 달성.
   - **F2 (`mannequin_female_base.glb`):** 상의 원형 크루넥·암홀·밑단 경계를 핀 고정(`pin_boundaries=True`)하여 앞목 계단식 톱니·미세 틈·쇄골 얼룩(`+5.5mm` `BVHTree` 클리어런스 & `chest_core` 3D 외향 노말 보증)을 제거하고, `mannequin_upper_arms` 내측 어깨 소켓 캡 마감 + `mannequin_torso` 암홀 수밀(`0.000mm`) 겨드랑이/늑골 피부 패치 봉합으로 겨드랑이 갈색 내피 돌출 및 측면 암홀 내부 암청색 공동 현상 `0%` 해소.
   - **F3 (`mannequin_female_base.glb`):** 원본 `Body_00` 소매 그림자 베이크 대역을 `Face_00` 피부 중앙값으로 균질화하고, `bpy.ops.object.join()` 사후에 용접 피부 도너(`_fem_skin_welded_norm_donor`)로부터 `DataTransfer`(`CUSTOM_NORMAL`, `POLYINTERP_NEAREST`, `SKIN_ONLY_LOOPS` 마스크)를 전사해 상완·전완 서브메쉬 경계 명암 단절 링 `0.0%` 달성.
   - **F4 (`outfit_female_01_athletic_set.glb`):** `mannequin_feet` 분할 기준을 `z < 0.132m`로 상향하고 스니커즈 발목 내피 폴리곤(`z >= 0.062m`) UV를 다크 네이비 타일로 정합해 `Mixamo Roundhouse_Kick` 지지발 발목 테두리 흰색 삼각형 관통 클리핑 `0.0%` 달성.
2. **남성 모듈형 격투가 마네킹 v3 (`assets/models/modular/*male*`) 신규 구축 (`평범이` · `뚱이` 본선 즉시 교체 규격):**
   - 상업 게임 탑재 무료 허용 CC0 1.0 휴머노이드 토폴로지(`HairSample_Male` CC0 1.0, `bpy` 원시 도형 `0%` · `PIL.ImageDraw` `0%`)를 `+Z` 정면 정렬 및 여성 v3.1과 **100% 동일한 `52`본 `J_Bip_*` 표준 스켈레톤(`좌15 + 우15 = 30` 손가락 관절)** 으로 정규화.
   - `Neck Seam Ring` `0.000mm` 무봉제 정합 + 용접 피부 도너 `DataTransfer` 심리스 노말 + `STRIPE_SEAM_PIN` 평면 분할 기반 60-30-10 옵시디언·크림슨·골드 MMA 파이트 쇼츠 & 스트라이커 풋가드(`outfit_male_01_mma_shorts.glb`, `occluded_regions = THIGHS | FEET = 40`) 구축.
3. **2026-12-04 듀얼 성별 프로덕션 모듈형 에셋 실측 명세 (`GLB_GATE_PASS` & `verify_modular_avatar.gd` `100/100 PASS`):**

| 구분 | 에셋 경로 (`res://assets/models/modular/`) | 트라이앵글 (`tris`) | 버텍스 (`Blender` / `Godot`) | 용량 (`KB`) | 비고 / 마스크 계약 |
| :--- | :--- | ---: | ---: | ---: | :--- |
| **여성 마네킹 v3.1** | `mannequin_female_base.glb` | `4,830` | `3,514` / `3,687` | `299.5 KB` | `52` `J_Bip_*` (`15L+15R` 손가락), 6대 서브메쉬, 맨몸 조립 `9,849 tris` |
| **여성 애니 헤드 v3.1** | `head_female_01_anime.glb` | `3,116` | `2,009` | `211.7 KB` | 3D 안구·홍채·하이라이트·속눈썹, `Neck Seam Ring` `0.0mm` |
| **여성 트위스트 보브 가발 v3.1** | `wig_02_twist_bob.glb` | `1,903` | `1,167` | `81.4 KB` | `Head_Wig_Socket` 장착, `>=4.6mm` 레이어 이격, 아웃라인 파편 `0건` |
| **여성 애슬레틱 세트 v3.1** | `outfit_female_01_athletic_set.glb` | `2,538` | `1,815` | `167.7 KB` | `mask = 45` (`UPPER_ARMS \| TORSO_INNER \| THIGHS \| FEET`), 조립 `9,913 tris` |
| **남성 격투가 마네킹 v3** | `mannequin_male_base.glb` | `4,756` | `3,405` / `3,526` | `362.2 KB` | `52` `J_Bip_*` (`15L+15R` 손가락, `+Z` 정면), 맨몸 조립 `9,277 tris` |
| **남성 격투가 헤드 v3** | `head_male_01_fighter.glb` | `2,544` | `1,811` | `280.0 KB` | 3D 안구·눈썹·속눈썹·입체 코, `Neck Seam Ring` `0.0mm` |
| **남성 무투가 가발 v3** | `wig_male_01_martial.glb` | `1,977` | `1,868` | `112.1 KB` | `Head_Wig_Socket` 장착, 인디고 차콜 셀 음영(`luma >= 0.18`), 파편 `0건` |
| **남성 MMA 파이트 쇼츠 v3** | `outfit_male_01_mma_shorts.glb` | `2,124` | `1,194` | `174.4 KB` | `mask = 40` (`THIGHS \| FEET`), 크림슨/골드 패널 + 풋가드, 조립 `10,511 tris` |

4. **검증 및 독립 감사 상태:**
   - 기계 관문: `py tools/char_pipeline_scaffold.py validate-glb` 남/여 마네킹 전원 `GLB_GATE_PASS` (`EXIT=0`), `tests/verify_modular_avatar.gd` **`100/100 PASS`** (`EXIT=0`).
   - 시각 검수 상태: Forward+ D3D12(`1280×1280`, `MSAA_4X`) **여성 v3.1 6앵글 + 남성 v3 6앵글(총 12컷)** 실GPU 렌더링 및 육안 대조 완료 → 독립 `[ART-AUDITOR]` 본심사 대기(**`AWAITING_ART_AUDIT`**, 제작 세션 자가 `APPROVE` 금지 원칙 준수).
