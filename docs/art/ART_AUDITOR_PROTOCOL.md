# BioForge 스튜디오 독립 비주얼 아트 검수관 헌법 (`[ART-AUDITOR]` Protocol)

- **적용 프로젝트:** HeroCraft (`emped` 본편 · 커스텀 파이터 파츠 · 챌린지 보스 · `Ultra-Sync` R&D 전 영역)
- **전담 검수 모델 등급:** **`gemini-4-carbon-high` 고정** *(모델 하향 `pro` / `hydrogen` / `neon` 절대 금지)*
- **상위 근거:** `2026-12-03` 대표님 긴급 P0 반려 및 독립 아트 검수관 신설 지시
- **연계 문서·도구:** [ULTRA_SYNC_CHARACTER_PIPELINE.md](ULTRA_SYNC_CHARACTER_PIPELINE.md) · [ULTRA_SYNC_REPORT.md](../subprojects/ULTRA_SYNC_REPORT.md) · [char_pipeline_scaffold.py](../../tools/char_pipeline_scaffold.py)

---

## 1. 헌법 제정 목적 및 삼권분립 대원칙

기존 파이프라인에서는 3D 에셋이나 셰이더를 작성한 제작 워커가 스스로 스크린샷을 찍고 `PASS`를 선언하는 **자가 승인(Self-Certification) 함정**이 존재했습니다. 그 결과 헤드리스 테스트(`EXIT=0`)와 폴리곤 수치만 충족한 채 기형적인 목, 소시지 머리카락, 그림판 2D 얼굴, 손가락 없는 볼링공 손이 그대로 통과되는 참사(`b4182f02`)가 발생했습니다.

이를 영구히 근절하기 위해 BioForge 스튜디오는 **제작(Producer)과 검수(`[ART-AUDITOR]`)를 완전히 분리**합니다.

> [!IMPORTANT]
> **3대 불가침 원칙 (Zero Self-PASS Rule)**
> 1. **제작 워커 자가 `PASS` 영구 금지:** 3D 모델·텍스처·리그·프롭·VFX를 제작하거나 수정한 워커는 자체 디버깅용 렌더링만 수행할 수 있으며, 품질 승인(`PASS` / `APPROVE`)을 선언할 권한이 **`0%`** 입니다. 제작 워커의 최대 완료 상태는 오직 **`AWAITING_ART_AUDIT`** 뿐입니다.
> 2. **완전 독립 `gemini-4-carbon-high` 세션 검수:** 해당 에셋의 제작 코드나 스크립트를 단 1줄도 작성하지 않은 별도의 신규 세션 **`[ART-AUDITOR]` (`gemini-4-carbon-high`)** 만이 최종 시각 판정권을 가집니다.
> 3. **실GPU 5앵글 픽셀 육안 검수 의무:** 로그 텍스트나 파일 크기 확인만으로 승인하는 행위를 엄금합니다. `[ART-AUDITOR]`는 반드시 `read_file` 도구로 **Forward+ 실GPU 5앵글 렌더링 PNG 5장 전수**를 직접 눈으로 열어 확인해야 합니다.

```mermaid
flowchart LR
    A["제작 워커 (#4/#6/#7)<br/>경로 A/B 정통 제작"] --> B["사전 기계 관문<br/>char_pipeline_scaffold.py<br/>validate-glb (EXIT=0)"]
    B --> C["Forward+ 실GPU 캡처<br/>5앵글 PNG 생성<br/>(front/side/back/face/pose)"]
    C --> D["독립 [ART-AUDITOR]<br/>(gemini-4-carbon-high)<br/>read_file 5장 육안 감사"]
    D -->|"APPROVE (0 Hits)"| E["#0 총괄디렉터<br/>메인 빌드 / 보고서 편입"]
    D -->|"REJECT (>=1 Hit)"| F["즉시 격리 (Quarantine)<br/>노출 0% 차단 & 재작업 지시"]
```

---

## 2. 영구 금지 제작 공법 (Pre-Audit Instant Disqualification)

아래 공법이 코드·히스토리·GLB 노드 구조에서 단 1건이라도 적발될 경우, 시각 검수 단계로 넘어가기 전에 **자동 실격(`REJECT`)** 처리합니다.

1. **`bpy` 원시 도형 인체 조형 영구 금지:**
   - Blender Python(`bpy.ops.mesh.primitive_uv_sphere_add`, `primitive_cylinder_add`, `primitive_cone_add`, 메타볼/튜브 + Voxel Remesh 등)으로 사람의 얼굴, 두상, 머리카락, 손가락, 근육을 0부터 코드로 조립하는 행위.
2. **`PIL.ImageDraw` 그림판 얼굴 합성 영구 금지:**
   - Python `Pillow`(`ImageDraw.line`, `ellipse`, `polygon` 등)나 2D 프로시저럴 수식으로 눈·코·입·수염·흉터 얼굴 텍스처를 그리는 행위.
3. **기계적 사전 차단 관문 의무 (`tools/char_pipeline_scaffold.py` · `2026-12-04 1100_P0` PC 네이티브 예산 동기화):**
   - 모든 신규/수정 캐릭터 `.glb`는 `[ART-AUDITOR]` 상정 전 반드시 `py tools/char_pipeline_scaffold.py validate-glb <path.glb>`를 통과(`EXIT=0`)해야 합니다.
   - 최소 버텍스 수(`>= 3,500 verts`), `TEXCOORD_0` UV 좌표 존재, 좌·우 손가락 관절 본(`>= 3` 체인 / 손당 `>= 5` 관절) 존재, 원시 도형 잔재 이름(`Sphere.001`, `Cylinder`, `pil_face` 등) 부재를 통과하지 못하면 자동 거부됩니다.
   - **PC 네이티브 (`Forward+` LOD0) 폴리곤 · 용량 판정 기준 (`1100_P0` 확정 — 구 WebGL2 `14,500` 상한 영구 폐기):**
     - **권장 완성 캐릭터 폴리곤:** **`15,000 ~ 45,000 tris`** (`LOD0`, 얼굴·헤어·의상 디테일 우선)
     - **하드 상한 (`MAX_ASSEMBLED_TRIS`):** **`65,000 tris`** *(절대 구형 WebGL2 `14,500` 기준으로 PC 하이퀄리티 에셋을 반려하지 말 것!)*
     - **저폴리 차단 하한:** **`< 1,500 tris`** 자동 거부 *(기존 `v3.1` 여성/남성 마네킹 `~10,500 tris`는 100% 하위 호환 허용)*
     - **단일 GLB 용량 / 텍스처:** 최대 **`15 MB`** / **`2K (2048px)` PBR 텍스처** 허용.

---

## 3. 필수 제출 시각 증거 — 표준 5앵글 실GPU 렌더 규격

제작 워커는 저장소 외부 스크래치/검수 폴더(예: `C:\dev\emped_videos\art_audit_staging\<asset_id>\`)에 Godot `4.7.2` **Forward+ 실GPU (`--rendering-method forward_plus`, 4× MSAA, 각 장 최소 `1024×1024` 이상)** 로 렌더링한 아래 **5종 표준 PNG**를 준비해 `[ART-AUDITOR]`에게 경로를 전달해야 합니다. *(저장소 `C:\dev\emped\` 내부에 임시 PNG 저장 절대 금지!)*

| # | 앵글 키 (`checked_images`) | 파일명 규칙 | 카메라 규격 및 `[ART-AUDITOR]` 집중 검수 포인트 |
| :-: | :--- | :--- | :--- |
| **1** | `front` | `<asset_id>_front.png` | **정면 전신 (`0°`, FOV `35°~40°`):** 등신대 인체 비례, 어깨~승모근~목 두께, 좌우 실루엣 균형, 펼쳐진/자연스러운 **5손가락 노출**, 60-30-10 색감 |
| **2** | `side` | `<asset_id>_side.png` | **측면 전신 (`90°` 또는 `65°`, FOV `35°~40°`):** 이마~콧대~코끝~입술~턱선으로 이어지는 **입체 애니 옆모습 라인**, 목 각도(거북목/부종 여부), 가슴·등·망토 두께와 드레이프 곡률 |
| **3** | `back` | `<asset_id>_back.png` | **후면 전신 (`180°`, FOV `35°~40°`):** 뒷머리 레이어드 볼륨·끝단 테이퍼링(원뿔/문어발 여부), 망토/코트 뒷자락 주름, 등 부착 소켓 떠있음·파묻힘 여부 |
| **4** | `face_closeup` | `<asset_id>_face_closeup.png` | **얼굴·목 초근접 (`0°~15°`, FOV `26°~32°`, 얼굴+목+쇄골 상단 꽉 채움):** **가장 엄격한 관문.** 3D 안와·콧날 조형, 안구 홍채/하이라이트 생동감, 속눈썹 알파 컷아웃 깔끔함(검은 아웃라인 번짐 `0%`), 앞머리 가닥 흐름, 그림판 직선 텍스처 유무 |
| **5** | `in_game_pose` | `<asset_id>_in_game_pose.png` | **인게임 전투 포즈 & 무기 파지 (`쿼터뷰 또는 3/4 액션 앵글`):** 실제 공격/대기 포즈에서 팔꿈치·어깨·골반 스키닝 찌그러짐 여부, **5손가락이 무기 손잡이를 정확히 감싸 쥐었는지(관통 `0%`)**, 4슬롯 셀 셰이딩 명암 단차 |

> [!NOTE]
> **단독 무기 · 프롭 · 비휴머노이드 보스 검수 시 5앵글 매핑:**
> 휴머노이드 캐릭터가 아닌 단독 무기나 3D 프롭도 동일하게 5장(`front`, `side`, `back`, `face_closeup` 대신 핵심 디테일 초근접 클로즈업, `in_game_pose` 실제 장착/연출 샷)을 `read_file`로 전수 검수합니다.

---

## 4. 6대 즉시 반려 체크리스트 (Mandatory Auto-REJECT Triggers)

`[ART-AUDITOR]`는 5장의 이미지를 `read_file`로 열람하며 아래 **6개 항목**을 대조합니다. **단 1개 항목이라도 적발되면 총점과 무관하게 무조건 `verdict: "REJECT"`를 선고**해야 합니다. "대체로 괜찮으나 약간 아쉽다" 식의 온정주의 조건부 승인은 절대 금지합니다.

| 코드 | 즉시 반려 사유 | 세부 판정 기준 (해당 시 즉시 `REJECT`) |
| :--- | :--- | :--- |
| **`AUTO_REJECT_01_FINGERLESS_HANDS`** | **① 손가락 없는 구체 / 벙어리장갑 손** | 엄지·검지·중지·약지·새끼 5손가락 형태와 관절 흐름이 식별되지 않는 볼링공·구체·통주먹·벙어리장갑 손이거나, 무기를 쥘 때 손가락이 자루를 뚫고 나가거나 공중에 떠 있는 경우 |
| **`AUTO_REJECT_02_SAUSAGE_HAIR`** | **② 소시지 / 문어발 / 원뿔 머리카락·수염** | 끝단이 날카롭게 모이는 헤어 카드/스트랜드 레이어링 없이 굵은 소시지·문어발·바나나·원뿔 덩어리를 붙였거나, 전선/고드름 같은 원시 수염, 정수리 탈모/도넛 광택이 보이는 경우 |
| **`AUTO_REJECT_03_FLAT_PAINT_FACE`** | **③ 그림판(`PIL`)식 납작 2D 얼굴 / 어색한 이목구비** | 입체 안와·콧대·턱선 없이 밋밋한 구체/평면에 직선·원형으로 그린 납작한 눈·코·입·흉터, 사시/초점 붕괴 안구, 속눈썹/아이라인 주위 시커먼 외곽선 사각 번짐이 발생한 경우 |
| **`AUTO_REJECT_04_DEFORMED_ANATOMY`** | **④ 부푼 목 · 꺾인 어깨 · 기형 인체 비율** | 갑상선종처럼 부푼 목, 승모근·쇄골·삼각근이 울퉁불퉁하게 뭉개지거나 꺾인 어깨, 비정상적인 팔다리 길이/두상 비율, 포즈 취할 때 관절이 사탕봉지처럼 비틀리는 스키닝 파탄 |
| **`AUTO_REJECT_05_CARDBOARD_CLOTH`** | **⑤ 뻣뻣한 원통 / 골판지 의상·망토** | 몸통 원기둥에 색만 칠하거나 원통을 잘라 끼운 듯한 셔츠/바지, 원단 두께와 자연스러운 중력 주름 없이 골판지·합판처럼 뻣뻣하게 각져 떠 있는 망토·코트·어깨걸이 |
| **`AUTO_REJECT_06_SUB_COMMERCIAL_QUALITY`** | **⑥ 상용 애니 3D 격투게임 퀄리티 미달** | 상용 셀 애니메이션 격투/액션 게임(길티기어 스트라이브·그랑블루 버서스·젠레스 존 제로 레퍼런스) 대비 셀 명암 경계가 지저분하거나, 눈 아픈 원색 RGB(`1,0,0`), 저해상도 깨짐, 재질 미분리(피부에 금속 광택 등)가 보이는 모든 경우 |

---

## 5. 표준 판정 JSON 스키마 (`C:\dev\emped_ceo_relay\art_audit\<asset_id>.json`)

`[ART-AUDITOR]`는 검수 종료 즉시 저장소 외부 감사 원장 경로인 **`C:\dev\emped_ceo_relay\art_audit\<asset_id>.json`** 에 아래 표준 JSON 스키마로 판정서를 기록합니다.

### 5.1 필수 필드 규격
- `schema_version`: `"1.0"` 고정
- `asset_id`: 고유 에셋/배치 식별자 (예: `"hero_crimson_saber_v1"`, `"2026-12-03-1930-art"`)
- `audited_at_kst`: `"YYYY-MM-DDTHH:MM:SS+09:00"`
- `auditor_role`: `"[ART-AUDITOR]"`
- `auditor_model`: `"gemini-4-carbon-high"` (타 모델 기재 시 무효)
- `producer_session_id`: 제작 워커 세션 ID (검수자 본인의 세션 ID와 동일할 경우 **무효 처리**)
- `verdict`: **`"APPROVE"`** 또는 **`"REJECT"`** (이외 값 금지)
- `checked_images`: `front`, `side`, `back`, `face_closeup`, `in_game_pose` 5개 키 전수 포함 및 `read_file` 실열람 확인 경로 기록
- `glb_gate_passed`: `true | false` (`char_pipeline_scaffold.py validate-glb` 통과 여부)
- `auto_reject_hits`: 적발된 `AUTO_REJECT_01..06` 코드 배열 (`APPROVE` 시 반드시 빈 배열 `[]`)
- `scores`: `anatomy_proportion`, `face_sculpt_expression`, `hair_strands_silhouette`, `five_finger_hands_grip`, `cloth_drape_thickness`, `cel_shader_lookdev` 6개 부문 각 `1~10`점 정수 평가 (**전 부문 `>= 8`점 & `auto_reject_hits == []` 일 때만 `"APPROVE"` 허용**)
- `fix_instructions`: 반려 시 다음 제작 워커가 즉시 수정할 구체적 조형·리깅·셰이더 지시 사항 배열 (`APPROVE` 시 `[]` 또는 미세 폴리싱 권고)

### 5.2 판정 JSON 예시 (`REJECT` 사례)
```json
{
  "schema_version": "1.0",
  "asset_id": "rejected_sample_shanks_b4182f02",
  "audited_at_kst": "2026-12-03T16:13:00+09:00",
  "auditor_role": "[ART-AUDITOR]",
  "auditor_model": "gemini-4-carbon-high",
  "producer_session_id": "b4182f02",
  "verdict": "REJECT",
  "glb_gate_passed": false,
  "checked_images": {
    "front": "C:/dev/emped_videos/_rejected_quarantine_20261203_b4182f02/shanks_turntable_4way.png",
    "side": "C:/dev/emped_videos/_rejected_quarantine_20261203_b4182f02/shanks_turntable_4way.png",
    "back": "C:/dev/emped_videos/_rejected_quarantine_20261203_b4182f02/shanks_turntable_4way.png",
    "face_closeup": "C:/dev/emped_videos/_rejected_quarantine_20261203_b4182f02/ultra_sync_vs_legacy_board.png",
    "in_game_pose": "C:/dev/emped_videos/_rejected_quarantine_20261203_b4182f02/ultra_sync_signatures_strip.png"
  },
  "auto_reject_hits": [
    "AUTO_REJECT_01_FINGERLESS_HANDS",
    "AUTO_REJECT_02_SAUSAGE_HAIR",
    "AUTO_REJECT_03_FLAT_PAINT_FACE",
    "AUTO_REJECT_04_DEFORMED_ANATOMY",
    "AUTO_REJECT_05_CARDBOARD_CLOTH",
    "AUTO_REJECT_06_SUB_COMMERCIAL_QUALITY"
  ],
  "scores": {
    "anatomy_proportion": 2,
    "face_sculpt_expression": 1,
    "hair_strands_silhouette": 2,
    "five_finger_hands_grip": 1,
    "cloth_drape_thickness": 2,
    "cel_shader_lookdev": 4
  },
  "summary": "bpy 원시 도형 리메시로 인해 목이 갑상선종처럼 부풀고 머리카락이 6가닥 소시지 형태이며, PIL 2D 그림판 얼굴과 무손가락 볼링공 손이 확인되어 전량 즉시 폐기 판정함.",
  "fix_instructions": [
    "원시 bpy 인체 생성 스크립트를 영구 폐기하고 ULTRA_SYNC_CHARACTER_PIPELINE.md의 경로 A(프로 조각 애니 휴머노이드 베이스) 또는 경로 B(클라우드 AI Image-to-3D + Blender 리토포)로 원형부터 재구축할 것.",
    "오른손 5손가락 관절 본과 명검 그립 포즈를 정식 스키닝하고 validate-glb 관문을 먼저 통과시킬 것.",
    "입체 안와·콧날·3D 안구·속눈썹 메쉬 및 다층 테이퍼드 헤어 카드로 두상을 교체할 것."
  ]
}
```

---

## 6. 반려(`REJECT`) 시 즉각 격리 및 납품 차단 프로토콜

1. **노출 0% 즉시 격리:** `verdict: "REJECT"`가 기록된 에셋은 메인 게임 빌드(`build/web/`), 공식 홈페이지(`/studio/`), 정기 납품 보고서 및 텔레그램 브리핑에 **단 1장의 스크린샷도 노출할 수 없습니다**.
2. **격리 폴더 이동:** 반려된 외부 렌더링 파일은 즉시 `C:\dev\emped_videos\_rejected_quarantine_<YYYYMMDD>_<tag>\` 아래로 이동하며, 저장소 내 미승인 에셋 파일은 커밋 전 삭제합니다.
3. **재검수 절차:** 수정 워커가 `fix_instructions`를 모두 반영해 새 5앵글 PNG를 렌더링한 뒤, 다시 독립 `[ART-AUDITOR]` (`gemini-4-carbon-high`)의 전수 재검수를 거쳐 `"APPROVE"` JSON이 발급되어야만 납품 관문이 열립니다.
