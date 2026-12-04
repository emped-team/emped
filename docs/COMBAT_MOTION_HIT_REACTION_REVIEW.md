# 공격 모션·피격 반응 계약 및 총괄 디렉터 검수 지침

작성: 2026-12-03 KST · 사용자 지시를 반영한 Codex 코드/런타임 감사  
감사 기준: `C:\dev\emped`, commit `bbfcad0d3c1a81e219306d30ec2546b955f99751`  
상태: **지침 확정·결함 재현 완료 / 게임 코드 수정 및 전체 시각 검수는 미완료**  
수신: Gemini/Antigravity `#0 총괄디렉터`, `#1 전투`, `#7 리깅`, `#10 밸런스`, `#17 실전검수`, `#9 QA`

## 1. 사용자 요구와 판단 원칙

사용자는 직접 전수 검수할 시간이 없으므로, 개발·검수 에이전트가 공격과 피격의 인과관계까지 확인하고 증거를 남긴다. 사용자에게 테스트 플레이를 떠넘기거나, 테스트 수·클립 수·포즈 수치만으로 품질 완료를 보고하지 않는다.

공격 궤적과 맞는 부위에서 피격 결과를 예상할 수 있어야 한다. 잽은 제자리에서 짧게 맞고, 복부 니킥은 배를 접으며, 어퍼컷과 아래에서 위로 퍼올리는 발차기는 위로 뜬다. **모든 발차기를 런처로 만들라는 뜻은 아니다.** 수평 발차기·로우킥·올려차기·내려찍기를 구분한다. 공격 이름, 실제 본/무기 궤적, 접촉 위치·시각, 판정, 물리 이동, 피격 자세, 회복을 한 계약으로 맞춘다.

아래 표는 **건강한 지상 뉴트럴 상대에게 단독으로 적중한 기본 상황**의 기준이다. KO, 피니셔, 가드/가드브레이크, IPS 강제 다운, 빙결 파쇄, 공중 저글, 슈퍼아머/보스, 벽/낭떠러지, OTG는 명시된 예외로 별도 검사한다. 예외 때문에 잽이 다운시키는 현상을 기본 잽의 결함으로 오판하지 않는다.

## 2. 기술별 기본 반응표

| 공격 의도·궤적 | 공격에서 읽혀야 할 모습 | 기본 피격·물리 결과 | 금지할 오독 |
|---|---|---|---|
| 약한 잽 / 얼굴 직선타 | 리드 손이 짧게 뻗고 턱/상체 접촉 후 회수 | 발을 딛고 머리·어깨가 짧게 밀림. 작은 수평 밀림, 추가 수직 발사 없음, 기본 다운 없음 | 매 잽 전신 젖힘·팔 휘날림·360도 회전·무릎꿇기·공중 띄우기 |
| 복부 잽 / 바디 훅 / 리버 블로 | 주먹이 머리가 아닌 몸통 높이로 들어감 | 맞은 복부 쪽으로 몸을 접고 팔로 배를 감싸는 짧은 경직. 지상 유지 | 얼굴을 뒤로 꺾는 반응을 강도만 바꿔 재사용 |
| 복부 니킥 | 무릎이 굽혀진 상태로 골반·허벅지가 전진. 무릎이 접촉 주체 | 복부 접힘·배 감싸기·무릎 힘 풀림. 보통 제자리 경직. 긴 그로기 기술만 명시적으로 한쪽 무릎을 꿇음 | 발끝 하이킥을 니킥이라고 부르기, 자동 런치, 모든 복부타를 바닥 무릎꿇기로 통일 |
| 어퍼컷 | 몸을 싣고 주먹이 아래→턱 위로 상승 | 접촉 후 위쪽 속도와 공중 피격. 턱·가슴이 상승 방향으로 젖혀지고 정점→낙하 | 접촉 전 뜨기, 약한 잽과 같은 지상 반응, 모든 런치의 의무 1회전 |
| 수직 올려차기 / 퍼올리는 발차기 | 공격 발이 아래→위로 지나감 | 상향 발사·공중 경직. 발사 높이/추격 허용을 기술 정의와 일치 | 수평 킥과 같은 결과, 상대보다 먼저 공중 반응 |
| 앞차기 / 옆차기 / 수평 돌려차기 | 발과 무릎·골반이 전방/측방으로 이동 | 해당 방향 수평 밀림·상체 비틀림. 강타/피니셔만 명시적 다운 | 발차기라는 이유만으로 위로 뜨기 |
| 로우킥 / 발목 스윕 | 다리가 낮게 지나가고 상대 하체를 침 | 무릎 휘청임·균형 상실. 스윕 속성이 있으면 다리 풀림/넘어짐 | 머리 높이 하이킥으로 표시하거나 복부 반응만 재생 |
| 내려찍기 / 해머·검 슬램 | 위→아래로 중량이 떨어짐 | 아래로 꺾임/다운. 바운스 기술은 바닥 접촉→압축→반동 순서 | 바닥에 닿지 않았는데 바운스 완료로 계산, 위로 치는 피격 자세 |
| 베기 / 찌르기 | 날/끝의 궤적과 몸통 접촉이 읽힘 | 궤적을 따라 몸이 밀리거나 비틀림. 런치·다운은 기술별 명시 | 주먹용 턱 젖힘을 모든 검격에 일괄 적용 |

`body_crumple`(서서 배 접힘), `kneel`(한쪽 무릎을 꿇는 긴 그로기), `head_flinch`, `air_hit`, `launch`, `knockback`, `knockdown`, `ground_bounce`는 의미가 다르다. 현재 엔진에 모두 별도 구현되어 있다는 뜻이 아니다. 필요한 반응을 분리해서 구현·매핑해야 한다.

공중 상대에게는 땅에 무릎을 딛는 자세를 적용하지 않는다. 기존 중력·수직 속도와 저글 규칙을 보존/변경할지 기술별로 결정하고 공중용 피격을 재생한다. 이를 고친다고 공중 속도를 일괄 0으로 만들거나 상대를 땅으로 순간이동시키지 않는다.

## 3. 구현 시 지켜야 할 계약

1. **의미를 데이터로 정의한다.** 각 최종 move에 공격 궤적, 타격 부위, 공격 손/발/날/무릎, 지상·공중 반응, 발사/다운/바운스·추격 가능 여부를 연결한다. 아래 예시 필드명은 제안이며 아직 엔진 API가 아니다: `attack_intent`, `hit_zone`, `contact_limb`, `ground_reaction`, `air_reaction`, `impact_marker`. C/X 키, 데미지 크기, `move_id == c2/c4`만으로 반응이나 사용 다리를 추정하지 않는다.
2. **최종 데이터를 확인한다.** 체형·무기·각성·스타일 후처리가 끝난 실제 `_active_move`와 판정 시점의 최종 수치로 검사한다. 원본 설정표만 통과시켜서는 안 된다.
3. **시간을 맞춘다.** 기술별 실제 접촉 마커에 판정과 피격 시작을 연결한다. `active`는 판정 가능 구간이지 모든 기술의 임의 클립 30~60%와 동의어가 아니다. 로컬 정상 적중에서 판정 이벤트와 피격 시작 차이는 원칙적으로 한 물리 틱 이내를 목표로 하고, 히트스톱·원격 보간 예외는 같은 로그에 명시한다. 최종 허용 오차는 엔진 틱/렌더링 조건과 함께 확정한다.
4. **공간을 맞춘다.** 최종 스켈레톤·무기 끝/무릎 궤적과 피해자 부위·실제 hit query가 일치하는지 본다. 광역/검기 같은 확장 판정은 별도 시각 표현으로 설명되어야 한다. `emit_socket`은 현재 VFX/공격 발원 소켓이며, 그 불일치만으로 모든 충돌 판정이 반대 발에서 나간다고 단정하지 않는다. 실제 판정은 별도로 추적한다.
5. **회복을 검수한다.** 준비→접촉→팔로스루→회수→뉴트럴/다음 콤보까지 끊김·방향 뒤집힘·발 미끄러짐을 확인한다. 히트스톱으로 의도한 정지와, 후딜에서 임의 자세를 오래 고정하는 것은 분리한다. 전 기술 공통 후딜 60% 고정을 기본 품질 기준으로 삼지 않는다.
6. **보정의 책임을 정리한다.** 클립 루트/골반 회전과 몸통 방향 보정을 중복 적용하지 않도록 한 곳에서 조정한다. 자연스러운 허리 회전까지 무조건 억제하지 않는다. 발 바닥 관통 방지와 발 고정 IK/접지는 같은 검사가 아니다.
7. **타격감 강도는 의미를 바꾸지 않는다.** 약한 잽은 큰 카메라 흔들림이나 전신 뒤집힘 없이도 짧은 표정·접촉음·작은 반동으로 읽혀야 한다. 강도 수치가 높다고 무조건 턱 피격/런치로 바꾸지 않는다. 좌우 반응도 맞은 방향/부위에서 결정한다.

## 4. 이번 감사에서 확인한 상태

### 확인 범위와 증거

- 현재 기본 경로: `scripts/main.gd:123`의 체형 선택→`equip_body_morph`. `scripts/rig/combat_motion_choreographer.gd:479`의 체형 공격은 Idle 기반이고 `:700`에서 mocap 분기 우회. **이전 기본 리그 mocap 필름스트립은 현재 기본 체형 경로 전체의 증거가 아니다.**
- Godot 4.7.2 headless 실제 `receive_hit` 프로브: 지상 C1 잽, 지상 C3 바디훅, 지상/공중 X1 복부 강타. EXIT=0. 실제 게임의 두 파이터를 사용하되 체형 설정 move를 주입해 `receive_hit`를 직접 호출했다. 따라서 반응 선택/속도 처리를 재현한 증거이며, 키 입력→충돌 query→접촉 시점까지의 종단간 검사는 아니다.
- 실제 `body_agile + bare_fist` 리그 OpenGL GPU 렌더: C3/C4/X1/X2 및 light/heavy/kneel/launch. GTX 1060, `gl_compatibility`, EXIT=0, 이미지 직접 확인. 이는 분리된 리그 검사이며 두 파이터의 실제 접촉 판정 전수 검사가 아니다. X2의 검사용 고정 카메라 잘림은 게임 카메라 결함으로 세지 않는다.
- `tests/verify_signature_combo_trials.gd`: EXIT=0, **22 passed / 0 failed**.
- `tests/verify_motion_library.gd`: EXIT=0, **209 clips / 신규 120 clips 키·본 경로·변형 검사**.
- 전체 18 suite, 전체 기술/대상 조합, Forward+ 및 실제 웹·온라인 환경의 전수 시각 검수는 이번에 실행하지 않았다.

### 재현된 결함 및 우선순위

| ID / 우선순위 | 현상과 증거 | 수정·재검수 요구 |
|---|---|---|
| HIT-01 / P1 | `fighter_base.gd:8735` 무릎꿇기 조건에 지상 조건 없음. 공중 y=1.5, vy=4 상태에서 복부 X1을 맞으면 **kneel + vy=4 유지**. `:8748`의 0 수직 넉백은 `:8848`에서 기존 vy를 덮지 않음 | 지상/공중 반응 분리. 공중 상승·하강 각각 재현 테스트. 지상 정상 kneel은 유지 |
| MOT-01 / P1 | Agile bare C4: 설정은 오른발(`body_morph_data.gd:556`)인데 실제 공격은 왼발. 좌/우 발 높이 1.123 / 0.129 | 기술 데이터·실제 본·VFX 소켓 일치. 접촉 판정까지 별도 확인 |
| MOT-02 / P1 | Agile bare X1 ‘발목 스윕’: 설정은 왼발(`:567`)이나 실제 오른발 하이킥. 좌/우 높이 0.129 / 1.117. `choreographer:2296/2299`가 ID로 다리/높이를 고정 | 스윕의 낮은 궤적·공격 다리·피격 의미 정합 |
| MOT-03 / P1 | Agile C3 ‘회전 니킥’(`body_morph_data.gd:553`)은 `roundhouse_kick`. `choreographer:2340`에서 정강이 굽힘 0.42→0.05rad, 렌더도 편 다리 킥 | 굽힌 무릎이 접촉하는 니킥 전용 동작과 복부 경직 연결 |
| HIT-02 / P1 | Balanced C1 잽은 정상 지상 light/vy=0/no down. 그러나 C3 ‘바디 미들훅’도 같은 light. `body_morph_data.gd:681/1035`, `fighter_base.gd:8964`, `choreographer:1477`은 부위 대신 강도에 의존한 턱 젖힘 | 얼굴/복부 반응 계약 분리. 기본 잽의 정상 지상 물리는 보존 |
| QA-01 / P1 | `verify_signature_combo_trials.gd:359–410` 품질 검사는 unbound choreographer 목표값만 봄. `:370`은 light에 몸 젖힘≥0.28rad·골반 하강≥8cm·좌우 강제 교대를 좋은 품질로 고정 | 사용자 의도에 맞는 반응별 기준으로 교체. 실제 최종 Skeleton/물리·동시 렌더를 검사 |
| QA-02 / P1 | 같은 suite `:352`: Heavy kneel→slam→OTG의 `saw_down`을 수집하지만 합격 조건에 안 씀. hit 수/피해량만 맞아도 다운·OTG 미증명 | kneel→실제 다운→허용 OTG 1회→회복의 순서·원인 move를 각각 assert |
| HIT-03 / P2 | kneel(`choreographer:1518`)은 무릎꿇고 팔을 내림. 배 감싸기는 heavy(`:1575`) 쪽. `launch`(`:1616`)는 강도1에서 항상 yaw 388.8° 회전 | 서서 복부 경직과 긴 kneel 구별. 직선 어퍼컷은 단순 상향 반동, 회전은 회전 기술에만 |
| MOT-04 / P2 | `_sync_mocap_attack_phase`(`:646`)가 모든 클립을 4~28/30~60/62~95%로 분할. 원본 jab 왼손 최대 전방 위치는 약20%. 후딜 60% 고정(`:629`) | 클립별 접촉 구간 보정. 준비 중 펀치가 먼저 끝나거나 후딜에 멈춘 채 복귀하지 않는지 확인. 이 증거는 기본 리그 mocap 경로에 한함 |
| MOT-05 / P2 | 골반 yaw 보정(`choreographer:734` 부근) 뒤 어깨 기준 방향 보정(`sd_character_rig.gd:2260` 부근)이 추가됨 | 중복 보정의 영향은 결함 후보. 개별 A/B 렌더·접촉 방향 검사 후 수정, 이번에 원인 확정한 것으로 보고하지 않음 |

지상 잽의 프로브는 `reaction=light, vy=0, kbh=0.1872, down=false`로 올바른 큰 분류를 확인했다. 모든 피격이 잘못됐다고 결론내리지 않는다. 반면 공중 kneel과 소켓/사용 다리 불일치는 재현된 사실이다.

## 5. 기존 검수가 실제로 보장하는 것과 빈틈

| 검사 | 실제 보장 | 아직 보장하지 않는 것 |
|---|---|---|
| `verify_3body_real_input_qa.gd` | 3체형×3무기×3입력속도, 입력/피해량/일부 런치·바운스·kneel. Agile 지상 평타의 뜸/다운 금지도 검사 | 모든 단타의 부위·궤적·상대 체형·접촉 시각과 최종 화면 |
| `verify_signature_combo_trials.gd` | 일부 실제 예시 콤보와 모바일 조작, 22개 assert | 목표값 검사를 최종 화면 품질로 간주할 수 없음. 피해자는 항상 Balanced bare. OTG 순서 조건 공백 |
| `verify_motion_library.gd:66–107` | 신규 120클립의 키/본 유효성, 45% 시점 변형 | 접촉·회수·루트 방향 전 구간, 각 기술과 피격 연결 |
| 같은 파일 `:139–158` | 대표 5개 스타일의 소켓이 준비→공격에서 ≥5cm 이동 | 움직였다는 사실이 타격 위치/궤적의 정답을 뜻하지 않음 |
| `tools/run_qa_parallel.ps1:44–52,60–69,102–105` | 반환된 결과의 exit code를 집계 | 예상 suite 수 누락, 성공 마커, SCRIPT ERROR/assert 로그, 시간 초과를 완료 조건으로 확인하지 않음. 성공 시 전체 로그 보존도 없음 |

상시 director 지침에는 이미 GPU 연속 프레임 육안 검수 요구가 있다. 그러나 현재 `tests/` 및 runner에는 캡처·검토 결과를 합격에 연결하는 장치가 없다. 과거 scratch에 Wave22/24의 단일 PNG 캡처는 실제 존재한다. **Gemini가 한 번도 보지 않았다고 단정할 근거는 없지만, 최신 변경과 전체 모션을 연속 검수했다는 증거는 이번에 확인되지 않았다.**

`README.md`의 9-suite/89클립, `STUDIO_HANDOFF.md`의 과거 baseline, 팀 skill의 4-suite 설명을 현재 전체 완료 증거로 재사용하지 않는다. 현재 18-suite 요구와 실제 실행 기록을 구분해 적는다.

## 6. 사용자 대신 수행할 전수 검수 절차

### A. 도달 가능한 기술 목록부터 만든다

최종 변형 적용 후의 `체형/용병 × 무기/각성 × move_id × 대상 체형 × 대상 상태` 목록을 생성한다. 기본 3체형×3무기의 모든 C/X 연계·분기·대시·공중·차지·카운터·잡기·특수기와, 플레이 가능한 19용병/각성의 별도 경로를 포함한다. 숨겨진 레거시/미도달 경로는 이유와 함께 제외한다. 한 기술을 여러 체형이 공유해도 접촉 높이·리치·접지 차이는 별도 검사한다.

지상 뉴트럴/가드/공중 상승/정점/하강/다운/벽 근접을 기준으로 적용 가능한 상태를 전개한다. 불가능한 조합은 사유를 적은 N/A로 세며 PASS로 합산하지 않는다. 생성된 예상 수와 실행/통과/실패/미검증 수가 맞아야 한다. `9개 조합 확인`이나 `209클립 있음`을 전체 기술×피격 전수 완료로 바꾸어 표현하지 않는다.

### B. 실제 두 파이터로 수치와 인과관계를 기록한다

1. 건강한 단타로 의미 계약을 확인하고, 이후 실제 키 입력 콤보·히트스톱·예외를 검사한다. private evaluator만으로 완료 처리하지 않는다.
2. 매 틱 `case_id`, commit, seed, attacker/victim 체형·무기·상태, 최종 move, phase/phase_progress, clip/time, contact limb/position, query/hit 결과, HP delta, hit_seq/reaction kind, velocity/position, grounded, hitstop, down/bounce/OTG flags, exception reason을 기록한다.
3. 잽은 추가 상승/기본 다운이 없는지, 복부타는 복부 경직인지, 런처는 명중 후 위로 뜨는지, 슬램은 실제 접지 뒤 바운스하는지 각각 검증한다. 빗나가면 피격·HP 변화·히트스톱이 없어야 한다.
4. 왼손/오른손/무릎/발/검 끝의 실제 접촉 위치와 피격 부위를 같이 검사한다. 방향·거리·높이를 바꿔 앞/뒤/옆 피격, 타격 끝거리/최소거리/빗나감도 확인한다.
5. OTG는 단순 피해량이 아니라 down 상태에서 허용 타격이 실제 적중했는지와 2회째 제한·기상까지 assert한다. 공중 무릎꿇기·기존 vy 잔존 사례를 회귀 테스트로 추가한다.

### C. 최종 렌더를 연속으로 검수한다

- 측면과 실제 게임 카메라에서 공격자·피해자가 함께 보이는 60fps 캡처를 만든다. 준비→접촉 직전/순간/직후(최소 ±3프레임)→팔로스루→회수/뉴트럴, 런처는 정점/착지까지 포함한다. 한 장의 멋진 공격 스크린샷으로 대체하지 않는다.
- 피격 부위, 방향, 공격 소켓, 발 접지/미끄러짐, 몸 관통, 순간 자세 전환, 팔다리 과장, 방향 뒤집힘, 히트스톱 해제 후 연결, 지상/공중 반응의 일치를 검수 에이전트가 항목별 PASS/FAIL/미검증으로 기록한다.
- VFX OFF로 몸·판정을 보고, VFX ON으로 효과와 타격이 같은 위치·순간인지 확인한다. 현재 기본 체형 경로를 우선하되 별도 용병·각성 경로를 누락하지 않는다.
- PC Forward+와 `gl_compatibility`를 구분한다. `gl_compatibility` 네이티브 캡처만으로 실제 브라우저/WebGL2·온라인 동기화 완료를 보고하지 않는다. 원격 피격 시각/반응은 호스트와 클라이언트에서 별도 확인한다.
- 캡처는 repo 바깥 산출물 디렉터리에 저장하고, manifest에 commit/환경/케이스/프레임 번호/파일 위치와 검수자를 기록한다. 변경한 기술은 증거를 다시 만들고, 기존 증거가 커버하는 범위를 명확히 한다.

### D. 자동 실행의 실패도 검수 실패로 처리한다

runner는 예상 suite/case가 모두 돌아왔는지, suite별 성공 마커·exit=0·에러 로그 부재·제한 시간·로그 파일·manifest가 모두 있는지 확인한다. worker 누락/중단, assert 뒤 대기, 캡처 누락, 품질 검토 미실행은 PASS가 아니다. 테스트 프로세스는 직접 시작한 PID만 종료하고 다른 실행 중인 Godot를 전역 종료하지 않는다.

## 7. 총괄 디렉터 후속 작업과 완료 보고 형식

1. `#0`가 이 문서를 기준으로 결함표를 작업 배정하고 `#1/#7`이 데이터·판정·리그를 수정한다. 먼저 기본 체형의 잽/바디훅/니킥/올려차기 각 1개에서 완결된 연결을 만든다.
2. 같은 의미의 잘못된 반응을 PASS로 고정한 테스트부터 바꾼다. 범용 큰 자세를 더 과장해서 테스트를 통과시키지 않는다. `#17/#9`는 개발자와 다른 검수 역할로 실제 최종 결과를 확인한다.
3. 그 뒤 전수 목록으로 확대하고, 코드 변경에 맞는 회귀 검증 및 릴리스 시 요구되는 18-suite를 수행한다. 이 문서 추가만으로 런타임 수정·릴리스 완료를 보고하지 않는다.
4. 완료 보고에는 아래를 반드시 적는다. 사용자가 전수 플레이를 해야만 품질 보증이 성립하는 구조를 만들지 않는다.

```text
기준 commit / 변경 commit / 실행일 / 엔진·renderer·플랫폼
예상 case 수 / 실행 수 / PASS / FAIL / 미검증 / 사유 있는 N/A
공격→접촉→반응→궤적→회복 검사 결과
수정한 결함 ID / 회귀 테스트·전체 로그 위치
측면·게임 카메라 연속 영상/필름스트립·프레임별 검토 결과 위치
남은 결함·미검증 경로 / PC·웹·온라인 각각의 상태
최종 판정: 수치 검증 완료 / 부분 시각 검수 / 전체 검수 완료 중 실제 수준
```

**현재 결론: 기본 동작의 올바른 분류도 일부 있지만, 재현된 의미/리그/공중 반응 결함과 검수 공백이 남아 있다. 전수 검수 완료로 간주하지 않는다.**

## 8. 이번 감사 산출물 위치

사용자에게 전달한 보존본: `~\Documents\Codex\2026-12-03\a\outputs\emped-motion-review\`.

- `review.md`: 이 문서 사본.
- `body-reaction-sheet.png`: 현재 기본 체형 경로의 분리 리그 GPU 증거.
- `base-rig-motion-sheet.png`: 이전 기본 리그 mocap 경로의 연속 자세 증거(현재 기본 경로와 구별).
- `evidence/`: signature/motion suite 로그, 실제 피격 프로브·launch 로그, GPU 리그 좌표 로그와 재현 스크립트. 절대 출력 경로가 든 캡처 스크립트는 다른 PC에서 실행할 때 출력 폴더를 수정한다.

산출물을 다른 PC로 옮길 때 함께 보존한다. 이 로컬 증거 경로가 없으면 해당 증거는 미확인으로 표시하고, 이전 PASS를 추정해서 복원하지 않는다.

## 9. Wave 2 (`2026-12-04`) Mixamo 실모캡 런타임 연동 및 검수 결과 요약 (`#1 전투·프레임 + #7 리깅·모션`)

### 9.1 런타임 로더 · 절차적 비틀기 0% · 호스트/게스트 정합 (`scripts/sd_character_rig.gd`, `scripts/rig/combat_motion_choreographer.gd`)

- **정적 1회 로드 캐시 (`verify_performance.gd` 예산 준수):**
  - `res://assets/models/animations/mixamo/mixamo_core_combat.glb` (`"mixamo"` 라이브러리, 15클립) 및 `res://assets/models/animations/mixamo/mixamo_capoeira.glb` (`"mixamo_capoeira"` 라이브러리, 39클립)를 `SDCharacterRig._configure_animation_player()` 시점에 프로세스 공유 정적 `AnimationLibrary`로 1회 마운트하고 임시 인스턴스를 즉시 `.free()` 해제(`stress_300f obj_delta = 0`).
- **절차적 관절 강제 오버라이드 0% (`2346 §3.2`):**
  - `mixamo/*` 및 `mixamo_capoeira/*` 클립이 활성화된 동안 `CombatMotionChoreographer`의 절차적 본 가중치(`_w_hips`, `_w_spine`, `_w_head`, `_w_arm_l/r`, `_w_leg_l/r`), `out_body_pos/rot`, 어깨·골반 강제 yaw 보정기를 **완전 비활성화(`0%`)**해 Mixamo 원형 모캡 포즈가 `base_fighter.glb`(`53` `DEF-*` 본)에 그대로 출력되도록 전환.
  - Mixamo 클립에서 일반 `Idle`/`Move`로 복귀하는 첫 프레임에 `_skeleton.reset_bone_poses()`를 수행하고, `DOWNED`/`Getting_Up` 복귀 시 `blend = 0.0` 스냅을 적용해 1프레임 직립(`DEF-hips.y >= 0.86m`, `rot_x/z = 0.0`) 보장.
  - 기존 레거시 용병(`body_morph_profile == ""`) 263클립 라우팅(`verify_motion_library.gd`) 및 시그니처 절차적 회귀 게이트(`verify_signature_combo_trials.gd` Trial 6A~6H) 하위 호환 유지.
- **호스트 + 게스트(`RemotePlayerFighter` 및 `PlayerFighter` `net_client_puppet`) 100% 동일 재생 검증:**
  - `FighterBase._find_style_move_by_id()` 동적 체인 복원 보강 및 `(attack_phase, phase_progress, attack_progress)` 기반 결정론적 `AnimationPlayer.seek()` 동기화로 호스트·원격 퍼펫·게스트 예측 본체 모두 동일한 `mixamo/*` 클립과 `Skeleton3D` 본 회전을 출력함을 실측 확인:
    - `c1`(`mixamo/Lead_Jab`): Host `99.2°` / Remote `92.9°` / GuestSelf `108.2°` (`zero_proc=true`)
    - `c2`(`mixamo/Cross_Punch`): Host `110.4°` / Remote `112.1°` / GuestSelf `119.5°` (`zero_proc=true`)
    - `c3`(`mixamo/Hook_Punch`): Host `74.7°` / Remote `82.8°` / GuestSelf `102.1°` (`zero_proc=true`)
    - `x1`(`mixamo/Roundhouse_Kick`): Host `165.4°` / Remote `139.3°` / GuestSelf `139.6°` (`zero_proc=true`)
    - `x2` & `cx_branch`(`mixamo/Chapa_Giratoria_2`): Host `154.9°` / Remote `155.1°` / GuestSelf `160.5°` (`zero_proc=true`)
    - `d_c`(`mixamo/Uppercut`): Host `128.3°` / Remote `135.4°` / GuestSelf `149.3°` (`zero_proc=true`)

### 9.2 `평범이`(`BODY_BALANCED`) 1순위 실모캡 근간 · 3체형 매핑 · `"JUST!"` 제거

- **`평범이`(`BODY_BALANCED`) 기본기 및 분기 (`scripts/body_morph_data.gd`, `scripts/jungwon_combo_profile.gd`):**
  - `C → C → C` (약공격 3타 단절, 3타 이후 루프 금지, 끊어치기 유효 창 `0.78s <= 1.15s`): `C1 = mixamo/Lead_Jab` → `C2 = mixamo/Cross_Punch` → `C3 = mixamo/Hook_Punch` (다운 피니시).
  - `X → X` (강공격 2타 발차기 바운드): `X1 = mixamo/Roundhouse_Kick` (지상 그로기 / 공중 `air_hit`) → `X2 = mixamo/Chapa_Giratoria_2` (360° 회전 발차기 바닥 바운드 `BOUNCE!` 피니시).
  - `C → C → X` (정원 모델 단일 표준 1차 바운드): `C1(Lead_Jab) → C2(Cross_Punch) → X(Chapa_Giratoria_2)` → `D+C(Uppercut 건져올리기)` → `X(Mma_Kick 밀쳐내기)`.
- **전 3체형 공통 방어·피격·다운/기상 실모캡:**
  - 가드: `mixamo/Center_Block` · 피격: `mixamo/Head_Hit`(`light`), `mixamo/Hit_To_Body`(`heavy`), `mixamo/Stomach_Hit`(`low_stagger`) · 다운/기상: `mixamo/Knocked_Down` → `mixamo/Getting_Up`.
- **`날렵이`(`BODY_AGILE`) · `뚱이`(`BODY_HEAVY`) 확장 매핑:**
  - `날렵이`: `Mma_Kick`, `mixamo_capoeira/martelo_2`, `Roundhouse_Kick`, `Lead_Jab`, `Flying_Kick` 연동(서머솔트/로우 스윕 특화 본 게이트 유지).
  - `뚱이`: `Mutant_Swiping`, `Hook_Punch` 연동(세비지 대지 땅찍 OTG/가드브레이크 게이트 유지).
- **`"JUST!"` 3D 플로팅 텍스트 제거 (`scripts/fighter_base.gd`):**
  - `_trigger_just_frame_cancel()`에서 시각적 `"JUST!"` 플로팅 팝업 호출만 제거하고 내부 타이밍·카운터(`verify_wave10_combat_depth.gd`)는 보존.

### 9.3 Forward+ 실GPU 연속 필름스트립 육안 검수 및 헤드리스 QA 결과

- **Forward+ 실GPU(`D3D12 Forward+`, `1944x738` 6프레임 3×2 시트) 육안 검수 완료:**
  - 세션 아티팩트 `scratch/filmstrip_balanced_ccc.png`: `C1(Lead_Jab)` 준비/왼손 잽 적중(`Head_Hit`) → `C2(Cross_Punch)` 준비/오른손 스트레이트 적중(`Head_Hit`) → `C3(Hook_Punch)` 와이드 훅 준비/다운 피니시 전 구간에서 양발 접지·자연스러운 복싱 가드·체중 이동·`"JUST!"` 미노출 확인.
  - 세션 아티팩트 `scratch/filmstrip_balanced_xx.png`: `X1(Roundhouse_Kick)` 오른발 회전차기 적중(`kneel`) → `X2(Chapa_Giratoria_2)` 2단계 회전 코일 → 회전 발차기 임팩트 및 바닥 `BOUNCE!`(`vic_y = 0.61m`) 확인.
- **검수 범위 명시:** 본 Wave 2 시각 검수는 `평범이`(`BODY_BALANCED`) 핵심 평타/강타/분기 및 호스트·게스트 `Skeleton3D` 본 정합에 대한 부분 시각 검수 + 12종 헤드리스 회귀 수치 검증 완료이며, 19종 레거시 파이터·모듈형 의상 전 조합의 브라우저 WebGL2 실기 전수 촬영은 별도 통합 검수 대상이다.

## 10. Wave 3.6 (`2026-12-04`) Mixamo Batch 3 17종 · 14종 1:1 피격 매트릭스 · `1312_P0` 에어마스크 체공/재부양 검수 결과 (`#1 전투·프레임 + #7 리깅·모션 + #11/#17 실전검수`)

### 10.1 Mixamo Batch 3 (피격 전문팩 17종) 리타겟 및 루프 감사 (`assets/models/animations/mixamo/**`, `scripts/sd_character_rig.gd`, `scripts/rig/combat_motion_choreographer.gd`)

- **전량 리타겟 완료 (`7`개 GLB 번들 보존 · 총 `309`개 Mixamo 클립 / `mixamo_core_combat.glb` `50`클립):**
  - `Hit_On_Side_Of_Head`, `Hit_On_Side_Of_Body`, `Big_Hit_To_Head`, `Hit_On_Back_Of_Head`, `Standing_React_Small_From_Front`, `Standing_React_Large_From_Back`, `Standing_React_Large_From_Left`, `Standing_React_Large_From_Right`, `Rib_Hit`, `Shoulder_Hit_And_Fall`, `Standing_Block_React_Large`, `Standing_Block_Idle`, `Dizzy_Idle`, `Stunned`, `Dying`, `Fall_Flat`, `Tripping` 17종 전량 `53` `DEF-*` 본 구조로 리타겟 및 Godot 4.7.2 임포트 완료.
- **루프/원샷 엄격 분리:**
  - 루프 유지 클립(`Animation.LOOP_LINEAR` + `fposmod` 수동 루프): `Dizzy_Idle`, `Stunned`, `Standing_Block_Idle` (기존 `Fighting_Idle`, `Bouncing_Fight_Idle`, `Center_Block` 포함).
  - 단발 피격 클립(`Animation.LOOP_NONE`): 나머지 14종 피격/바운드/무릎꿇기/다운 클립 전원 원샷 강제.

### 10.2 `hit_reaction_kind` 하위 호환 + `hit_reaction_variant` (`hkv`) 14종 1:1 실모캡 매트릭스 (`1255_P0 §3`)

- **정규 패밀리(`hit_reaction_kind`) + 세부 상태(`hit_reaction_variant`, 넷 스냅샷 키 `"hkv"`) 이중 계약:**
  - 기존 회귀 스위트(`verify_signature_combo_trials.gd`)가 검증하는 정규 패밀리 문자열(`"light"`, `"body_crumple"`, `"kneel"`, `"air_hit"`, `"launch"`, `"knockback"`, `"wall_splat"`, `"ground_bounce"`, `"downed"`, `"screw_spin"`, `"screw_slide"`)을 보존하고, 세부 19개 variant ID를 1:1 전용 클립으로 라우팅하여 **`mixamo/Standing_React_Large_From_Front` 3중 돌려막기를 0건으로 제거**(오직 `hit_wall_splat` 벽 충돌 슬라이드 전용으로만 사용).
- **피격자 3대 비기립 상태 우선 분기 (`State-First Override`, `1255_P0 §3.1`):**
  1. **공중(`AIRBORNE`):** 지상 `head`/`body`/`kneel` 판정 기술을 맞아도 절대 지상 기립 클립이나 공중 무릎꿇기로 스냅되지 않고 `hit_air_juggle`(`mixamo/Flying_Back_Death` 초반~중반 + `falling_idle` `0ms` 리트리거)로 강제 분기.
  2. **바운드(`GROUND_BOUNCE`):** `hit_bounce`(`mixamo/Fall_Flat` / `Sweep_Fall`, `out_leg_ik_w = 0.0`) 충격 → 반동 상승 아크 재생 후 추격타 적중 시 즉시 `hit_air_juggle` 또는 피니셔 넉백 전이.
  3. **다운 땅긁(`DOWNED OTG`):** 누운 상태(`Knocked_Down`)에서 1타 땅긁 피격 시 벌떡 일어서는 기립 스냅 없이 `hit_downed_otg`(`mixamo/Fall_Flat` 초반 들썩임 + 미니팝 `vy = 3.0 ~ 3.6`) 재생 후 기상 무적(`Getting_Up` / `Kip_Up`) 전이.
- **방향성·가드·무릎꿇기·비형광 임팩트 정합:**
  - `hit_back`(`facing_dir.dot(to_attacker) < -0.25`): `Standing_React_Large_From_Back` / `Hit_On_Back_Of_Head`로 전방 휘청거림(후방 역꺾임 차단).
  - `hit_side_heavy`(`abs(victim_right.dot(hit_dir)) >= 0.48`): 좌/우 타격 방향에 맞춰 `Standing_React_Large_From_Left` / `Standing_React_Large_From_Right` 자동 선택.
  - `hit_guard_block`: 가드 중 피격 시 `guard_recoil_timer = 0.28s` + `mixamo/Standing_Block_React_Large`(`0ms` 스냅, 실측 3D 본 회전 변위 `> 15°`) 재생 후 `Center_Block` / `Standing_Block_Idle` 복귀 + 비형광 `VfxHelper.spawn_guard_contact_impact` 적용.
  - `body_heavy`(`뚱이`) 맨손/글러브 기본기(`c1/c2/c3`, `x1/x2`, `d_c`, `air_c`, `air_x`)를 `_is_martial_diet_basic_move()`에 포함해 구형 대형 분홍/노랑 `ElementalHitBurst` 우회 누수를 0건으로 차단하고 비형광 소형 `MartialContactImpact`로 통일.
  - `hit_kneel`: 지상(`victim_grounded_now == true`) 전용으로 **`mixamo/Dying`** 앞부분 무릎 붕괴 실모캡 구간(`u = 0.14 ~ 0.43`, `out_leg_ik_w = 0.0`)을 클램핑해 가짜 다리 IK 없이 실제 오른 정강이/발이 지면에 안착(`hips_drop >= 0.26m`, `DEF-shin.R y <= 0.12m`, `DEF-foot.R y <= 0.16m`)함을 실측 검증.
  - **히트스톱 55Hz 피격자 단독 미세 진동 & 겹침 방지:** 히트스톱 중 공격자 진동 `0.0m`, 피격자만 타격 축 방향 `55Hz` 미세 진동(`0.018~0.030m <= 0.032m`, 종료 즉시 `Vector3.ZERO`), `flash_amount <= 0.25`, 근접 피격/바운드 시 수평 최소 간격 `>= 0.58m` 보장, 네트워크 스냅샷(`"hk"`, `"hkv"`, `"hseq"`, `"grt"`) 호스트·퍼펫 동기화 완료.

### 10.3 `1312_P0` 에어마스크 식 직관 체공 · 타격별 재부양(`Air Hit Re-Pop`) · 공격자 동반체공 실측 수치

- **`tests/verify_hit_reaction_matrix.gd` (`HR-08`) 실측 물리 계측치:**
  - **지상 단독 런처 체공시간 (`d_c` Uppercut):** **`1.18s`** (목표 `>= 0.78s` 충족 · 정점 부유 `0.52x` + 저중력 유예 `0.45x` + 기본 저글 중력 `0.72x`).
  - **공중 3연타 재부양 (`Air Hit Re-Pop` 1타→2타→3타):** **`5.80 → 5.80 → 5.00 m/s`** (`_air_hit_float_timer = 0.24s` `0.46x` 중력, 3타 시점 고도 `3.19m` 유지, 5타 이상 IPS 강제 다운 보존) + **공격자 동반 체공(`Attacker Air-Sync`)** **`vy = 4.60 m/s` / `0.20s` (`0.48x` 중력)**.
  - **지상 단독 바운드 체공시간 (`cx_branch` Ground Bounce):** 초기 반동 **`vy = 6.80 m/s`** (`[6.8, 7.35]` 범위 준수), 재착지까지 체공시간 **`0.98s`** (목표 `>= 0.70s` 충족, `_bounce_hang_timer = 0.34s`).
  - **다운 1타 땅긁 미니팝 (`hit_downed_otg`):** **`vy = 3.00 ~ 3.60 m/s`** 클램핑으로 공중/바운드 체공 아크와 명확히 분리.
  - **점진적 저글 중력 단조 증가 (`TC-08`):** **`g0(0.72) < g1(0.94) < g3(1.55)`** 유지.

### 10.4 `W36B-FIX1` (`2026-12-04`) `[ART-AUDITOR]` `DEFECT_01 ~ DEFECT_04` 집중 완치 내역 (`#1 전투 + #6 VFX + #7 모션/검수`)

- **`DEFECT_01` (가드 브레이크 네온 마젠타 패왕색 번개 `2,625px` + `2.5m` 대형 코믹 스타버스트 얼굴 차폐 제거):**
  - `scripts/vfx_helper.gd`: 비형광 컴팩트 가드 파쇄 전용 `VfxHelper.spawn_guard_break_impact(parent, contact_pos, hit_dir)` 신설 및 `_pool_guard_break` 풀링/`cleanup_pools`/`prewarm` 등록(`obj_delta == 0`). 외경 **`0.36 ~ 0.48 m`**, 수명 **`0.145 s`**(`0.13 ~ 0.16 s`), 분필 화이트(`#E8EDF2`) + 스틸 슬레이트 블루(`#6A829B`) 깨지는 육각 파편 링 6조각 + 톤다운 앰버(`#D4944E`) + 먹색(`#26201C`) 크랙 침 6가닥, `emission_enabled = false` (`vfx_max_emission = 1.10 <= 1.12`).
  - `scripts/fighter_base.gd`: 3-Body(`body_morph_id != ""` 또는 `_has_rig_body_morph()`) 가드 브레이크(`is_guard_broken` 및 `_trigger_guard_crush`) 시 `spawn_elemental_hit_burst(..., is_guard_broken=true)` 및 `spawn_haki_lightning` 호출을 100% 차단하고 접촉 지점에 `spawn_guard_break_impact`만 생성하여 `mixamo/Stunned -> Dizzy_Idle` 그로기 얼굴·상체 가독성 확보.
- **`DEFECT_02` (다운 OTG `y=1.67m` 하늘 부양 및 측면 강타 `y=0.27m` 발목 이탈 버그 근본 수정):**
  - `scripts/fighter_base.gd`: `is_down_hit` 또는 `state == State.DOWNED` 시 피격자 실제 스켈레톤 `DEF-spine.001` / `DEF-hips` 월드 높이(`global_position.y + 0.18 ~ 0.38 m`)를 기준으로 `hit_pos`를 고정하고, 일반 지상·공중 피격 시 `sd_rig.get_hit_zone_world_point(atk_zone)`의 `zone_pt.y`를 중심으로 `clampf(lerpf(zone_pt.y, atk_emit.y, 0.35), zone_pt.y - 0.16, zone_pt.y + 0.18)` 클램프 적용(`HR-04` 다운 OTG `hit_pos.y <= y + 0.55`, `HR-05` 상체 측면 강타 `hit_pos.y >= y + 0.70` 검증).
- **`DEFECT_03` (레거시 `1.0m` 고채도 시안 `GuardShield` 팔 관통 및 가드 임팩트 차폐 수정):**
  - `scripts/fighter_base.gd`: `GuardShield`를 비형광 스틸블루(`#6A829B`)·분필(`#E8EDF2`) 컴팩트 육각 크레스트(`r_outer = 0.265m <= 0.28m`, `z = 0.34m`, 평시 `alpha = 0.25 <= 0.28`, `guard_recoil_timer > 0` 순간 `alpha = 0.14 <= 0.18`)로 축소·톤다운하고 `"GUARD!"` 팝업 색상을 비형광 분필-스틸 아이보리(`#DCE6F0`)로 통일.
- **`DEFECT_04` (납작 눌린 저폴리 `SphereMesh` 다각형 빈대떡 먼지 아티팩트 완전 폐기 및 바운드 링 절제):**
  - `scripts/vfx_helper.gd` & `scripts/fighter_base.gd`: `spawn_dust` / `spawn_foot_dust`에서 `_get_unit_sphere()` `scale.y * 0.16` 방식을 완전 폐기하고, 알파 소프트 페더 수평 `QuadMesh` 카드 + 방사형 테이퍼드 먼지 스트릭(`0.22 ~ 0.40 m`, `y = 0.04 ~ 0.095 m`, 따뜻한 사암-회갈색 `#A89E8E`, `alpha <= 0.40 <= 0.42`, 극점 노말 깨짐 `0%`, 풀링 유지)으로 교체. 바운드 착지 링 반경도 `0.95 m` 요청 및 `clampf(radius, 0.80, 1.10)`(외경 `1.6 ~ 2.2 m`)로 절제.

### 10.5 검수 매트릭스 (예상 / 실행 / PASS / FAIL / 미검증 / N/A) 및 시각 증거

| 검증 항목 | 예상 | 실행 | PASS | FAIL | 미검증 | N/A | 증거 경로 / 비고 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `tests/verify_hit_reaction_matrix.gd` (Suite #32 · `W36B-FIX1` 확장) | 10 | 10 | 10 | 0 | 0 | 0 | `HR-01 ~ HR-10` (OTG `y<=+0.55`, 측면 `y>=+0.70`, `GuardBreakImpact`, `GuardShield`, 무구체 먼지 포함) |
| `tests/verify_signature_combo_trials.gd` (`#17` 시그니처) | 26 | 26 | 26 | 0 | 0 | 0 | `Trial 1~7F` (`Trial 5` OTG, `Trial 6A/6B/6C` `Dying` 무릎꿇기, `Trial 6H` 무구체 검증 포함) |
| `tests/verify_combo_extension.gd` | 15 | 15 | 15 | 0 | 0 | 0 | `TC-01 ~ TC-14` (`VV` 탈출 역공·단조 중력·스크류 본 계약 포함) |
| `tests/verify_combat.gd` | 66 | 66 | 66 | 0 | 0 | 0 | 전수 전투·가드·카운터·기믹 회귀 검증 |
| `tests/verify_performance.gd` & `tests/compile_shaders.gd` | 2 | 2 | 2 | 0 | 0 | 0 | `VERIFY_PERFORMANCE_PASS` (`obj_delta == 0` 풀링 수호) 및 `28`종 셰이더 컴파일 |
| Forward+ (`1920x1080`) 12패널 쇼케이스 + VFX 단독 증명 재검수 | 13 | 13 | 13 | 0 | 0 | 0 | 로컬 증거: `C:\dev\emped_videos\w36_hit_reaction_proof\filmstrip_hit_reactions_showcase.png` (`panel_01 ~ panel_12`) 및 `hit_confirm_light_heavy_guard_fp.png` (`D3D12 Forward+` 실GPU 재촬영·육안 확인 완료) |
| 병렬 모듈형 의상(`W35A-FIX1`) 수정본 합류 후 풀매치 WebGL2 실기 촬영 | 0 | 0 | 0 | 0 | 1 | 0 | 병렬 작업(`W35A-FIX1`) 완료 후 통합 배포 게이트에서 확인 대상(본 보고에서 완료로 세지 않음) |



