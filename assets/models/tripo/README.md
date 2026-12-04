# Tripo3D 모듈형 3D 아바타 26종 (`assets/models/tripo/`)

> **브랜치:** `jungwon/tripo-models` (기존 `modular/`, `scripts/`, `main` 브랜치 무수정)  
> **검증 엔진:** Godot 4.7.2-stable (26/26 임포트 · Mixamo 본 · UV0 · PBR 알베도 텍스처 · 소켓 조립 검증 완료)

---

## 1. 폴더 구성 및 파일 매핑 (총 26종 `.glb`)

### A. `01_bodies/` — 공용 베이스 바디 6종 (목 아래 마네킹 · T-포즈 · Mixamo 리깅 완료)
- **의상 규격:** 남자 = 흰색 트렁크 반바지 단독(맨발) / 여자 = 흰색 브라탑 + 흰색 숏 레깅스 단독(맨발)
- **폴리곤 수:** `23,408 ~ 24,822` Triangle 면 (단독 바디 기준, 조합 합계 `30K~34K`로 `20,000 ~ 40,000` 제한 준수)

| 파일명 | 체형 / 성별 | 면 수 | 리깅 상태 |
| :--- | :--- | :---: | :--- |
| `body_male_agile.glb` | 남자 · **날렵이** (슬림·민첩형) | `24,822` Tri | Mixamo 완료 (`54`본, `mixamorig_Neck`, 양손 5손가락) |
| `body_male_balanced.glb` | 남자 · **보통이** (표준·균형형) | `23,736` Tri | Mixamo 완료 (`54`본, `mixamorig_Neck`, 양손 5손가락) |
| `body_male_heavy.glb` | 남자 · **뚱이** (거구·파워형) | `23,696` Tri | Mixamo 완료 (`55`본, `mixamorig_Neck` / `mixamorig_Head`) |
| `body_female_agile.glb` | 여자 · **날렵이** (슬림·민첩형) | `24,306` Tri | Mixamo 완료 (`54`본, `mixamorig_Neck`, 양손 5손가락) |
| `body_female_balanced.glb` | 여자 · **보통이** (표준·균형형) | `23,408` Tri | Mixamo 완료 (`54`본, `mixamorig_Neck`, 양손 5손가락) |
| `body_female_heavy.glb` | 여자 · **뚱이** (거구·파워형) | `24,280` Tri | Mixamo 완료 (`55`본, `mixamorig_Neck` / `mixamorig_Head`) |

---

### B. `02_heads/` — 대머리 · 무안구 교체용 헤드 10종 (남 5 + 여 5 · UV0 + 피부 PBR 텍스처)
- **규격:** 100% 대머리 · **눈/눈썹 미구현**(향후 눈 데칼 프린팅 커스터마이징용 매끈한 Quad UV 피부) · 수평 목 절단면
- **폴리곤 수:** `4,219 ~ 4,565` Quad 면

| 파일명 | 성별 / 얼굴형 | 면 수 | 비고 |
| :--- | :--- | :---: | :--- |
| `head_male_01_standard.glb` | 남자 01 · 표준형 | `4,316` Quad | UV0 + PBR 피부 포함 |
| `head_male_02_sharp.glb` | 남자 02 · 샤프 V라인 | `4,322` Quad | UV0 + PBR 피부 포함 |
| `head_male_03_broad.glb` | 남자 03 · 강인 사각턱 | `4,565` Quad | UV0 + PBR 피부 포함 |
| `head_male_04_mature.glb` | 남자 04 · 성숙 광대/각진 턱 | `4,302` Quad | UV0 + PBR 피부 포함 |
| `head_male_05_youth.glb` | 남자 05 · 미소년/부드러운 턱선 | `4,282` Quad | UV0 + PBR 피부 포함 |
| `head_female_01_standard.glb` | 여자 01 · 표준 타원형 | `4,410` Quad | UV0 + PBR 피부 포함 |
| `head_female_02_soft.glb` | 여자 02 · 소프트 둥근형 | `4,395` Quad | UV0 + PBR 피부 포함 |
| `head_female_03_sharp.glb` | 여자 03 · 시크 V라인 | `4,545` Quad | UV0 + PBR 피부 포함 |
| `head_female_04_mature.glb` | 여자 04 · 성숙 우아형 | `4,219` Quad | UV0 + PBR 피부 포함 |
| `head_female_05_cute.glb` | 여자 05 · 귀여운 하트형 | `4,443` Quad | UV0 + PBR 피부 포함 |

---

### C. `03_wigs/` — 남/녀 공용 단독 가발 10종 (속 빈 공중 가발 · UV0 + 헤어 PBR 텍스처)
- **폴리곤 수:** `2,732 ~ 4,392` Quad 면

| 파일명 | 스타일 | 면 수 | 비고 |
| :--- | :--- | :---: | :--- |
| `wig_01_spiky_short.glb` | 스파이키 숏 | `4,135` Quad | 깨끗한 속 빈 셸 |
| `wig_02_bob_cut.glb` | 단발 보브컷 | `4,148` Quad | 깨끗한 속 빈 셸 |
| `wig_03_high_ponytail.glb` | 하이 포니테일 | `3,907` Quad | 내부 두피 캡 소량 정리 선택 |
| `wig_04_long_straight.glb` | 롱 스트레이트 | `3,509` Quad | 깨끗한 속 빈 셸 |
| `wig_05_wavy_medium.glb` | 미디엄 웨이브 | `3,473` Quad | 깨끗한 속 빈 셸 |
| `wig_06_wolf_cut.glb` | 울프컷 레이어드 | `4,122` Quad | 내부 뒷면판 소량 정리 선택 |
| `wig_07_undercut_slick.glb` | 언더컷 슬릭백 | `2,732` Quad | 초경량 깨끗한 셸 |
| `wig_08_curly_afro.glb` | 컬리 펌 | `4,392` Quad | 깨끗한 속 빈 셸 |
| `wig_09_twin_tails.glb` | 트윈테일 | `4,009` Quad | 깨끗한 속 빈 셸 |
| `wig_10_messy_bun.glb` | 메시 번 / 올림머리 | `3,918` Quad | 하단 미세 잔여 삼각형 1개 삭제 선택 |

---

## 2. 목 소켓 구조 & Godot 4 통합 가이드
- **공통 소켓 본:** 6종 바디 모두에 존재하는 **`mixamorig_Neck`**에 `BoneAttachment3D` (`HeadSocket`)를 부착하는 것을 권장합니다.
- **전방 축 보정:** 바디는 `+Z` 정면이며, 스마트 메시 헤드·가발은 기본 `-X` 방향이므로 소켓 하위에서 **`rotation_degrees.y = +90.0`** 회전이 필요합니다.
- **기울기 보정:** `mixamorig_Neck` 레스트 본에 미세 기울기가 있으므로 `HeadSocket` 바로 아래에 `bone_rest_basis.inverse()` 래퍼 노드를 두면 헤드가 수직 정면(`+Z`)으로 똑바로 섭니다.
- **기준 스케일 비율 (Godot 4.7.2 실렌더 검증치):**
  - 헤드 높이 ≈ 목 없는 바디 높이 × `0.215`
  - 가발 너비 ≈ 장착된 헤드 너비 × `1.24` (정수리 `WigSocket` 기준)

---

## 3. 알려진 문제 (Known Issues / 추후 조정 필요)
1. **키 · 뼈 길이 · 목 접합 미세조정 필요:** Tripo3D 원본 바디 높이는 약 `0.95 ~ 1.02m` 기준이므로, `emped` 인게임 기준 신장 및 체형별(날렵이/보통이/뚱이) 키·뼈 길이 리타겟과 목 칼라 겹침 오프셋 미세조정이 필요합니다.
2. **바디 54본 vs 55본 차이:** `male_heavy`, `female_heavy` 2종은 `mixamorig_Head`까지 `55`본이며, 나머지 4종은 Godot 임포트 시 0-웨이트 말단 본 정리로 `mixamorig_Neck`이 최상단(`54`본)입니다. 공통 소켓은 `mixamorig_Neck`으로 통일하세요.
3. **헤드/가발 축 회전 (`+90° Y`):** 위 가이드대로 장착 시 `+90° Y` 적용 또는 추후 Blender 배치에서 축 베이크 권장.
4. **가발 3종 미세 잔여 메시 (선택 정리):** `wig_03_high_ponytail`(내부 두피 캡), `wig_06_wolf_cut`(내부 뒷면판), `wig_10_messy_bun`(하단 잔여 삼각형 1개).
5. **눈 프린팅 미적용:** 의도된 사양대로 눈·눈썹이 없는 UV0 피부 상태이며, 추후 `Decal` 또는 눈 텍스처 오버레이 셰이더를 연동합니다.
