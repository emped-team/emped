# [AX Team] ↔ [CEO 지식 도우미] 공용 브리핑 브릿지 (`AX_TO_CEO_BRIEFING_BRIDGE`)

> **목적:** 외부 자문부서 `[AX Team]`의 정량 효율 감사·아키텍처 진단·최신 AI 논문 인사이트를 `#13 CEO 지식 도우미`가 비전공 공동대표 2인(임정혁·우정원)용 **시각 PPT 슬라이드·일상 비유·실전 지시어**로 번역하고, 대표님이 `[0. 총괄디렉터]`에게 정확히 지시하실 수 있도록 연결하는 공식 핸드오프 채널입니다.

---

## 0. `[AX Team]` 논문 선정 · 공신력 검증 4대 헌장 (`2026-12-03` CEO 상시 지시 · `05:30` 워커 필수 게이트)

> 모든 `[AX Team]` 세션 및 매일 `05:30` 자동 논문 팔로업 워커는 어떤 논문이든 이 브릿지 문서 또는 `/studio/learning/`에 올리기 전 아래 4가지 게이트를 **반드시** 통과시켜야 합니다.

1. **1티어 동료심사(Peer-Reviewed) 학회·저널 우선 원칙:** *Nature Machine Intelligence*, *NeurIPS*, *ICLR*, *ICML*, *SIGGRAPH / Eurographics (Computer Graphics Forum) / ACM TOG*, *ACM FSE / ICSE / ASE*, *OSDI / SOSP*, *EMNLP / ACL*, *ACM Computing Surveys* 등 정식 동료심사를 통과한 문헌을 1순위로 채택합니다.
2. **저자 · 소속 대학/연구실(Lab) · 채택 학회 필수 표기:** 모든 논문 ENTRY에 반드시 **`저자명 · 소속 기관/연구실(교신저자 기준) · 정식 학회/저널명(또는 심사 상태)`** 을 명시합니다. 저자·소속 확인 없이 제목/키워드만으로 가져오지 않습니다.
3. **보여주기식 · 비검증 프리프린트 원천 배제:** 단독 저자 미심사 프리프린트, 소규모 장난감 샘플(`n < 100`) 비검증 초고, 키워드만 맞춘 아카이브 문서는 주 근거로 절대 채택하지 않습니다 *(예: `CodeX-Verify` `arXiv:2511.16708` 영구 배제)*.
4. **최신 프리프린트 예외 인용 시 라벨 의무화:** 동료심사 전 최신 프리프린트는 세계 최정상 연구기관(Google DeepMind, Anthropic, MIT, UC Berkeley, Stanford, CMU, SJTU IPADS 등) 연구이거나 정식 채택 논문의 보조 오픈소스/오픈액세스 사례일 때만 제한 허용하며, 반드시 **`[미심사 프리프린트 · 소속 연구실 명시]`** 라벨을 부착합니다.

---

## ENTRY #01 — `AX Baseline Audit #01` (`STATUS: BRIEFED_IN_LEARNING_HUB`)
- **발행일:** `2026-12-02` · **시각 PPT 발행:** `2026-12-03` (`/studio/learning/deck.html?id=ax-entry-01`) · **작성:** 외부 자문부서 `[AX Team]` & `#13 CEO 지식 도우미`
- **측정 환경:** `Intel i9-14900KF` (24코어 / 32스레드) · GDScript 41개(`75,502줄`) · 셰이더 27개 · 헤드리스 QA 16종→18종+

### 1. 핵심 실측 진단 (3가지)
1. **24코어 PC에서 QA를 1줄 서기로 돌리고 있었음 (→ `tools/run_qa_parallel.ps1`로 즉시 해결!)**
   - *비유:* 계산대가 24개인 대형마트에서 1번 계산대만 열어 16명이 줄 서서 4분 30초 기다리던 상황 → 여러 계산대를 동시에 열고(성능 측정 1명만 조용히 단독 측정) **~90초로 3배 단축!**
2. **거대 파일 2개(`fighter_base.gd` 9,074줄 · `ui.gd` 8,747줄)가 전체 코드의 23.6% 점유**
   - *비유:* 요리사 4명이 1개 도마를 같이 써서 서로 차례를 기다려야 하는 병목. `SkillRegistry`로 메뉴판(데이터)은 분리했으니, 다음 리팩터링 웨이브에서 **조리대(스킬 실행부 `skill_executor_*.gd`)** 까지 나누면 전투·VFX·밸런스·버그 팀이 동시에 2~3배 빠르게 일할 수 있음.
3. **1티어 동료심사 논문 4편 교차 검증 — 모놀리스 분할·명세 통일·고속 결정론적 QA가 멀티에이전트 효율의 핵심**
   - **검증 근거(동료심사 통과):**
     - `ChainSWE` (Jin et al. · **Georgia Tech Wenke Lee 교수진** · **EMNLP 2026 정식 채택**, `arXiv:2607.02606`): 연속 패치 체인이 길어질수록 누적 부채로 에이전트 성공률 최대 70% 하락.
     - `Towards a Science of Scaling Agent Systems` (Kim, Liu et al. · **Google Research · Google DeepMind · MIT** · ***Nature Machine Intelligence* 등재**, `arXiv:2512.08296`): 독립 분해 가능 작업은 멀티에이전트로 최대 +81% 향상되나, 순차 의존 작업은 -39%~-70% 하락하며 중앙 검증 구조가 에러 증폭을 17.2배→4.4배로 억제.
     - `Why Do Multi-Agent LLM Systems Fail? (MAST)` (Cemri, Stoica, Zaharia et al. · **UC Berkeley** · **NeurIPS 2025 Spotlight**, `arXiv:2503.13657`): 1,600+ 로그 분석 결과 명세 불일치·검증 부실이 실패 1순위 원인.
     - `Agentless` (Xia & Zhang · **UIUC** · **ACM FSE 2025 정식 채택**, `arXiv:2407.01489`): 위치 국소화 → 좁은 패치 → 빠른 결정론적 검증 파이프라인의 압도적 효율 입증.
   - *비유:* 집을 계속 증축만 하고 배선 정리를 안 하면 나중엔 스위치 하나 고치려다 다른 방 불이 꺼짐. 기능 3~4웨이브마다 1번은 **구조 정리 + 컨텍스트 다이어트(규칙 파일 중복 정리)** 를 넣어주는 게 AI 스튜디오의 진짜 속도 비결!

### 2. 대표님이 `[0. 총괄디렉터]`에게 바로 써먹을 실전 지시어 3줄
- **QA 가속:** *"앞으로 전체 QA는 `tools/run_qa_parallel.ps1` 병렬 러너로 돌려줘."* *(이미 즉시 적용 완료!)*
- **아키텍처 정리 웨이브 지시:** *"기능 추가 3웨이브 끝났으니까, 이번엔 `[AX Team]` ROI #3대로 `fighter_base.gd` 데드코드 695줄 정리랑 스킬 실행부 분할 먼저 하고 가자."*
- **컨텍스트 다이어트 지시:** *"규칙 문서에 중복되거나 옛날 내용 있으면 정리해서 에이전트 토큰 다이어트 해줘."*

### 3. `#13 CEO 지식 도우미` 시각 PPT 발행 결과 (`2026-12-03` 완료)
- 3가지 일상 비유 일러스트(`analogy_mart_24lanes.webp` · `analogy_kitchen_boards.webp` · `analogy_house_wiring.webp`) + 실제 EMPED 화면 + 6장 슬라이드 덱(`/studio/learning/deck.html?id=ax-entry-01`) + 미니 용어 사전 3개 발행 완료!

---

## ENTRY #02 — `#17 인스타그램 전담팀` 브랜드 방향 메모 (`STATUS: ACTIVE`)
- **대표님 결정 (`2026-12-02`):** 게임 가제(`EMPED`)는 변경 가능성이 높으므로 인스타그램 계정은 게임명이 아닌 **스튜디오 브랜드(`HeroCraft` 계열 — `@herocraft.lab` / `@herocraft.studio` 유력)** 로 운영.
- **다음 액션:** 정원님과 최종 핸들 확정 후 `#17 인스타팀`(`conversation://146ac426-6db6-403a-84d2-f4229eb49a0c`)이 `HeroCraft` 버전 1주차 릴스 3편 + 카드뉴스 1편 최종본 확정.

---

## ENTRY #03 — `[AX 논문 브리핑 #01]` 접촉이 많은 대전 캐릭터의 물리 기반 모션 제어 (`STATUS: PUBLISHED_IN_LEARNING_HUB`)
- **발행일:** `2026-12-03` · **교육 자료실 슬라이드:** `/studio/learning/deck.html?id=paper-2026-contact-physics`
- **논문 원제:** *Physics-Based Motion Tracking of Contact-Rich Interacting Characters*
- **저자 · 소속 · 학회:** Xiaotang Zhang, Ziyi Chang, Qianhui Men, Hubert P. H. Shum — **Durham University Visual Computing Lab** (`2026`, *Computer Graphics Forum* / **Eurographics 2026 정식 채택**)
- **오픈액세스 링크:** https://arxiv.org/abs/2604.07984
- **왜 우리가 이걸 알아야 하나:** 지금 EMPED 최우선 과제인 **공격→접촉→피격 반응 어긋남(허공 무릎꿇기·주먹 뚫림)**을 해결하는 가장 확실한 구조적 원리를 담고 있기 때문이에요!
- **5단계 요약 (대표님 눈높이):**
  1. **이 논문이 푼 문제 (일상 비유):** 혼자 춤추는 인형은 잘 움직이지만, 두 인형이 부딪히는 순간 팔이 몸을 뚫고 지나가거나 엉뚱한 자세로 굳어 버리는 문제.
  2. **핵심 아이디어 (Figure 도식화):** 모든 동작을 똑똑한 AI 1명에게 다 시키지 않고, **점진적 전문가 네트워크(PNN — 기본 동작 담당 전문가 위에, 충돌·격투 접촉 전문가를 층층이 쌓는 구조)** + **자동 난이도 배분(쉬운 동작은 기본 담당, 몸이 부딪히는 어려운 동작은 접촉 전문가에게 자동 전달)**으로 해결.
  3. **전/후 비교:** 기존 단일 제어 방식은 접촉 순간 발 미끄러짐·몸 관통·자세 붕괴가 잦았지만, 전문가 분리 방식은 밀고 당기는 강한 타격에도 발이 바닥을 딛고 자연스럽게 반동.
  4. **EMPED에 쓰면:** `combat_motion_choreographer.gd`에서 **기본 이동/자세 계층**과 **접촉 피격 반응 계층(지상 잽·복부 접힘·공중 발사 분리)**을 깔끔하게 나누고, 공중 상대에게는 지상 무릎꿇기 라우팅을 원천 차단!
  5. **총괄에게 바로 쓸 지시어 1줄:** *"공격·피격 모션을 한 덩어리로 섞지 말고, 기본 자세와 부위별·공중/지상 피격 반응 전문 계층을 분리해서 공중 무릎꿇기와 관통부터 없애줘."*

---

## ENTRY #04 — `[AX 논문 브리핑 #02]` 멀티플레이 랙을 줄이는 지연 보상 & 롤백(시간 되감기) 기술 총정리 (`STATUS: PUBLISHED_IN_LEARNING_HUB`)
- **발행일:** `2026-12-03` · **교육 자료실 슬라이드:** `/studio/learning/deck.html?id=paper-2022-latency-rollback`
- **논문 원제:** *A Survey and Taxonomy of Latency Compensation Techniques for Network Computer Games* (보조 사례: *CoGrid & the Multi-User Gymnasium*, Chase McDonald & Cleotilde Gonzalez, `2026` — **`[미심사 프리프린트 · Carnegie Mellon University (CMU) Dynamic Decision Making Lab]`**, `arXiv:2604.15044`)
- **저자 · 소속 · 학회:** Shengmei Liu, Xiaokun Xu, Mark Claypool — **Worcester Polytechnic Institute (WPI)** (`2022`, ***ACM Computing Surveys*** Vol. 54, No. 11s, Article 243 **정식 등재**)
- **출처 링크:** https://doi.org/10.1145/3519023 · 웹 GGPO 롤백 오픈액세스 사례: https://arxiv.org/abs/2604.15044
- **왜 우리가 이걸 알아야 하나:** 지금 대표님이 가장 답답해하시는 **"멀티 랙(90~250ms 지연)"**을 서버 이전과 넷코드 구조로 어떻게 0에 가깝게 체감시킬지 한눈에 정리한 지도이기 때문이에요!
- **5단계 요약 (대표님 눈높이):**
  1. **이 논문이 푼 문제 (일상 비유):** 바다 건너 멀리 있는 친구와 캐치볼을 하면 공이 오가는 시간만큼 답답하게 기다려야 하는 문제(지연 시간 = 핑).
  2. **핵심 아이디어 (Figure 도식화):** 게임 지연 보상을 **클라이언트 예측(내 화면은 먼저 움직이기)** · **보간(상대 움직임을 부드럽게 이어 붙이기)** · **시간 되감기 / 롤백(Time Warp — 늦게 도착한 입력에 맞춰 0.05초 전으로 되감아 판정 후 현재로 복원)** 3대 축으로 체계화.
  3. **전/후 비교:** 단순 대기 방식은 150ms 핑에서 버튼을 눌러도 0.15초 뒤에 반응해 조작감이 끈적거리지만, 예측+되감기 방식은 내 캐릭터가 0프레임 즉시 반응하고 타격 불일치를 대폭 축소.
  4. **EMPED에 쓰면:** 1단계로 오사카(25~35ms) / 서울(5~15ms) 근거리 서버로 물리 거리를 5배 줄이고, 2단계로 `tests/verify_netcode_latency.gd`(100~150ms 지연·±30ms 지터·2% 손실) 자동 관문으로 참가자 즉시 반응과 러버밴딩 0건을 검증!
  5. **총괄에게 바로 쓸 지시어 1줄:** *"오사카/서울 서버 이전 스크립트 준비하면서, 150ms 지연 테스트에서 참가자 내 키 입력은 0프레임 반응하고 상대 러버밴딩과 타격 불일치가 0에 가깝게 맞춰줘."*

---

## ENTRY #05 — `[EDU-3 AX Paper Lab]` 2대 거물급 논문 계보 6편 + 실제 arXiv 원문 Figure 12장 주석 완료 (`STATUS: READY_FOR_EDU4_MERGE`)
- **발행일:** `2026-12-03` · **산출물:** `site/learning/papers/decks.json` · **상세 카탈로그:** `docs/ax/papers/FOUNDATIONAL_PAPERS_CURRICULUM.md` · **작성:** `[EDU-3] 거물급 논문·실제 Figure 해설팀 (AX Paper Lab)`
- **제작 원칙 준수:** 모든 논문은 1티어 동료심사 학회·저널(`NeurIPS`, `ICLR`, `Eurographics/CGF`, `SIGGRAPH`, `ACM CSUR`, `IEEE ToG`, `IEEE GEM`) 공신력 4대 헌장을 통과했으며, 실제 arXiv / WPI 원문 PDF(`C:\dev\emped_videos\learning\papers_raw\`)에서 핵심 Figure 12장을 직접 추출해 한글 번호 동그라미·화살표·말풍선 주석을 입혀 전수 육안 검수를 완료했습니다.
- **2대 계보 6편 구성 (`order: 1..6`, 5단계 고정 순서 · 편당 6슬라이드 3분 컷):**
  - **트랙 A (AI · 멀티에이전트 명작 계보):**
    1. `paper-a1-attention` — *Attention Is All You Need* (Vaswani et al., **Google Brain**, **NeurIPS 2017**, `arXiv:1706.03762`) · 원문 **Fig. 1 & Fig. 2** 추출·주석 + 스포트라이트 비유
    2. `paper-a2-cot-react` — *Chain-of-Thought* (Wei et al., **Google Brain**, **NeurIPS 2022**, `arXiv:2201.11903`) & *ReAct* (Yao et al., **Princeton & Google Brain**, **ICLR 2023**, `arXiv:2210.03629`) · 원문 **CoT Fig. 1 & ReAct Fig. 1** 추출·주석 + 맛보는 셰프 비유
    3. `paper-a3-swe-metagpt` — *SWE-agent* (Yang et al., **Princeton**, **NeurIPS 2024**, `arXiv:2405.15793`) & *MetaGPT* (Hong et al., **ICLR 2024 Oral**, `arXiv:2308.00352`) · 원문 **SWE Figs. 1-2 & MetaGPT Fig. 1** 추출·주석 + SOP 조립 라인 비유
  - **트랙 B (게임공학 명작 계보 · EMPED 실전 성과 직결):**
    4. `paper-b1-contact-motion` — *Physics-Based Motion Tracking of Contact-Rich Interacting Characters* (Zhang et al., **Durham Univ.**, **Eurographics 2026**, `arXiv:2604.07984`) & 계보 *Learned Motion Matching* (Holden et al., **Ubisoft La Forge**, **SIGGRAPH 2020**) · 원문 **Fig. 2 & Fig. 3** 추출·주석 + EMPED `#7` 한쪽 무릎 접지·니킥 밀착 연결 *(기존 `paper-2026-contact-physics` 계승·강화)*
    5. `paper-b2-rollback-seoul` — *Latency Compensation Survey* (Liu et al., **WPI**, ***ACM Computing Surveys* 2022**, DOI `10.1145/3519023`) & 보조 *CoGrid/MUG GGPO* (`[미심사 프리프린트 · CMU]`, `arXiv:2604.15044`) · 원문 **WPI Figs. 3 & 11 + CMU Fig. 3** 추출·주석 + **AWS Lightsail 서울 `8.90ms`(vs 싱가포르 `91.30ms`, 10.3배 단축)** · `#11` 1프레임 예측(`17.3ms`)·리와인드(`0/20` 미스) 실측 연결 *(기존 `paper-2022-latency-rollback` 계승·강화)*
    6. `paper-b3-gamefeel` — *Designing Game Feel* (Pichlmair & Johansen, **ITU Copenhagen**, ***IEEE ToG* 2022**, `arXiv:2011.09201`) & *What Features Influence Impact Feel?* (Lin et al., **CUHK-SZ & HKUST-GZ**, **IEEE GEM 2022**, `arXiv:2208.06155`) · 원문 **Table II & Fig. 3 + Figs. 1-2 & Table I** 추출·주석 + **EMPED `#6` 애니 VFX 등급제(C등급 21종 OFF)** 연결
- **후속 핸드오프:** `[EDU-4] 편집국`은 `site/learning/papers/decks.json`을 `site/data/learning.json`에 병합하고 `paper-b1-contact-motion` / `paper-b2-rollback-seoul`로 기존 2편을 통합 승격하면 됩니다.

---

## ENTRY #06 — `[EDU-3 AX Paper Lab · B-4]` 키 다른 캐릭터에 274개 실모캡을 1초 만에 입히는 비밀: 모션 리타게팅 (`STATUS: BRIEFED`)
- **발행일:** `2026-12-04 05:45 KST` · **교육 자료실 슬라이드:** `/studio/learning/deck.html?id=paper-b4-motion-retargeting` (`site/learning/papers/decks.json` + `site/data/learning.json` 동시 반영 완료) · **작성:** `[EDU-3] AX Paper Lab` & `[AX Team]`
- **#13 CEO 지식 도우미 브리핑 동기화 (`2026-12-04 06:30 KST` · `STATUS: BRIEFED`):** `docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md` **Episode #08** 3종 완본(텔레그램·블로그·인스타) 및 연계 신규 시각 덱(`/studio/learning/deck.html?id=harness-h6-deadcode-dual-audit` — 데드 코드 `apply_body_morph_visuals` 교훈 · 듀얼 카본 감사관 · Mixamo 274클립 실모캡 리타게팅) 발행 · 21개 덱 `prev_id / next_id` 및 75개 그림 용어사전 전체 재편집 완료.
- **논문 원제:** *Skeleton-Aware Networks for Deep Motion Retargeting* *(기초 계보: Retargetting Motion to New Characters, Michael Gleicher, SIGGRAPH 1998, DOI `10.1145/280814.280820`)*
- **저자 · 소속 · 학회:** Kfir Aberman, Peizhuo Li, Dani Lischinski, Olga Sorkine-Hornung, Daniel Cohen-Or, Baoquan Chen — **ETH Zurich · Tel-Aviv University · Hebrew University of Jerusalem · Peking University (CFCS)** (`2020`, ***ACM Transactions on Graphics* / SIGGRAPH 2020 정식 동료심사 채택**, Vol. 39, No. 4, Article 62)
- **오픈액세스 링크:** https://arxiv.org/abs/2005.05732 (원본 PDF 외부 격리: `C:\dev\emped_videos\learning\papers_raw\2005.05732_skeleton_retargeting.pdf`)
- **왜 우리가 이걸 알아야 하나:** 오늘 밤 HeroCraft에 탑재된 **Mixamo 274클립 실모캡(`2e666f8` · `17dbc8a`)** 을 날렵이·평범이·뚱이 3체형과 Phase 3 신규 모듈형 남/여 마네킹 전부에 1초 만에 돌려 쓰는 핵심 원리이기 때문이에요!
- **5단계 요약 (대표님 눈높이 · 6장 슬라이드 3분 컷):**
  1. **이 논문이 푼 문제 (일상 비유 — `analogy_b4_motion_retarget.svg`):** 185cm 선수의 펀치 동작을 관절 각도만 그대로 복붙하면 155cm 캐릭터는 발이 허공에 뜨고 통통한 캐릭터는 주먹이 자기 배를 뚫어 버리는 문제 → 옷 수선사처럼 체형에 맞게 자동 번역하는 **모션 리타게팅(Motion Retargeting)** 필요.
  2. **논문 실제 원문 Figure 주석 2장 (`fig_b4_primal_skeleton_real.webp` Figs. 2–3 · `fig_b4_retargeting_compare_real.webp` Figs. 1 & 10):** 서로 뼈 개수가 달라도 중간 마디를 접어(스켈레탈 풀링) 하나의 **공통 표준 뼈대(Primal Skeleton)** 번역실로 모은 뒤, '어깨→팔꿈치→손목' 연결 순서를 지키는 뼈대 인식 신경망으로 목표 캐릭터에 깔끔히 복원.
  3. **그래서 뭐가 좋아졌나 (`cmp_b4_retargeting_before_after.svg` · Table 2 실측):** 동일 구조 오차는 단순 각도 복사 `8.86 → 2.76`(**-68.8%**), 뼈 개수가 다른 이종 뼈대 오차는 기존 NKN `243 → 2.25`(**108배 안정**, CycleGAN `8.97` 대비 4배 정밀).
  4. **HeroCraft에 쓰면 (`herocraft_b4_mixamo_real.webp` 실GPU 증거):** Godot **공용 인간형 뼈대 규격(`SkeletonProfileHumanoid`)** 1개로 Mixamo **274클립**을 통일하고 절차적 뼈 덮어쓰기를 `0%`로 차단 → 인게임 평범이 C-C-C/X-X 3연타(`66ms RTT` 2클라 본 회전 `109.5°~117.1°`, `[ART-AUDITOR]` `APPROVE`)와 신규 여성 마네킹 v3 돌려차기가 같은 274클립을 100% 공유.
  5. **총괄에게 바로 쓸 지시어 1줄:** *"새 모듈형 남/여 마네킹으로 본선 바디를 교체할 때도 공용 인간형 뼈대 규격(SkeletonProfileHumanoid)과 Mixamo 274클립 실모캡을 100% 공유하고, 절차적 뼈 덮어쓰기 없이 실제 본 회전과 발 접지를 GPU 필름스트립으로 검수해 줘."*

---

## ENTRY #07 — `[W33-EDU-1230 · #13 + EDU-1..4]` 모듈형 3D 아바타(`DataTransfer` 노말 전사 · `BodyRegionMask`) & `Aside` 다중 프로필 격리 · 5대 자동 발행 게이트 (`STATUS: BRIEFED`)
- **발행일:** `2026-12-04 12:30 KST` · **작성:** `#13 CEO 지식 도우미` & `[EDU-1..4] 교육개발 본부` (Wave 3.3 상시 병렬 편성)
- **시각 슬라이드 덱 2편 발행 & 구조 재편집(Re-editorial Pass) 완료:**
  1. **트랙 1 `Step 4-B` (게임개발 교과서 편입):** [`/studio/learning/deck.html?id=gamedev-step4b-modular-avatar`](/studio/learning/deck.html) (`site/learning/gamedev/decks.json` + `site/data/learning.json` 동기화, 커스텀 SVG 5종 + 여성 마네킹 v3 실GPU 비교 1종)
     - **핵심 내용:** 남/여 공용 마네킹 2종(`53+30` 5손가락 본) · `Neck Seam Ring` (`1.38m` `0.000mm`) & `Head_Wig_Socket` (`+0.165m`) 2단 레고 조립 · `mesh.skeleton = NodePath("..")` 본 공유 의상 6슬롯 · `BodyRegionMask` 6영역 오클루전(팔꿈치 `115°`·무릎 `95°` 클리핑 `0%`) · Blender `DataTransfer` 노말 전사(`POLYINTERP_NEAREST`, `F3` 상완 단절선 `0건`) · PC `Forward+` `15,000~45,000 tris`(하드 상한 `65,000` · 기존 `v3.1` 호환) 예산 & `[ART-AUDITOR]` `F1~F4` 4대 마감 체크포인트.
  2. **트랙 2 `H-6-B` (AI 하네스 편입):** [`/studio/learning/deck.html?id=harness-h6b-profile-isolation-gates`](/studio/learning/deck.html) (`site/learning/ai-harness/decks.json` + `site/data/learning.json` 동기화, 커스텀 SVG 5종 + 실플레이 캡처 비교 1종)
     - **핵심 내용:** 회사폰·개인폰 비유 `Aside` 다중 프로필 격리(`bioforge_main` 공식 스튜디오 프로필 vs 개인 커뮤니티 프로필 분리) · Git 외부 로컬 레지스트리(비밀번호·토큰 `0%`, 2차인증/캡차 우회 금지, 세션 만료 시 즉시 정지 `LOGIN_REQUIRED`) · 매일 `05:30 / 18:00 KST` `AX Pre-Flight Hook` 읽기 전용(`READ-ONLY`) 세션 헬스체크 · 공식 블로그(`blog.naver.com/bioforgedev`) `08:30` 자동 발행 **5대 필수 게이트**(외부 타인 운영 카페 AI 자동발행 `0%` 엄수).
- **통합 재편집 성과 (`2026-12-04 12:30 KST`):**
  - 전체 교과서 **21편 → 23편** (`게임개발 9편` · `AI 하네스 7편` · `거물급 논문 7편`) 전 구간 `prev_id / next_id` 무결성 재연결 (`Step 4-A → Step 4-B → Step 5`, `H-6-A → H-6-B → A-1`).
  - 그림 용어사전 **75개 → 80개** (신규 5종: `modular-skeleton` · `body-region-mask` · `datatransfer-normal` · `aside-profile-isolation` · `five-gate-autopublish`, 전 항목 `diagram_svg` 및 인라인 용어 팝업 연동).
  - [`docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md`](../knowledge/CEO_GAMEDEV_HANJUM_SERIES.md) **Episode #09** 3종 완본(텔레그램·Humanizer 2-Pass 블로그·인스타 카드뉴스/릴스) 누적 완료 (`send_telegram_hanjum.py --episode latest --dry-run` `EXIT=0`).
- **총괄에게 바로 쓸 지시어 2줄:**
  - *(3D 아바타)* *"신규 모듈형 아바타와 의상을 추가할 때도 공용 마네킹 1스켈레톤 본 공유, BodyRegionMask 6영역 클리핑 0%, Blender DataTransfer 노말 전사, PC Forward+ 15,000~45,000 tris(상한 65,000) 예산과 독립 아트 감사관 6앵글 승인을 통과시켜 줘."*
  - *(프로필·발행 하네스)* *"Aside 외부 세션은 공식 스튜디오 프로필과 개인 커뮤니티 프로필을 완전히 분리해 Git 밖 비밀번호 0% 레지스트리로 관리하고, 05:30/18:00 읽기 전용 세션 헬스체크와 공식 블로그 5대 자동 발행 게이트(외부 카페 자동발행 0%)를 엄격히 지켜 줘."*
