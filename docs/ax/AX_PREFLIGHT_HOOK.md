# BioForge × HeroCraft `[AX Team]` Pre-Flight Hook & 재발 방지 가드레일 정본 프로토콜 (`AX_PREFLIGHT_HOOK.md` v1.6)

- **원장 상태:** `CANONICAL_MASTER` ([DOCS_REGISTRY.md](../DOCS_REGISTRY.md) §7 등재 · `py tools/doc_guardian.py` 자동 검증 대상)
- **관리 주체:** **`[AX Team]`** (`[AX-SCOUT]` 포함 · `gemini-4-neon-xhigh` / 대형 구조 감사 시 `gemini-4-carbon-high`) · **`#0 총괄디렉터`**
- **설립 근거:** `2026-12-03 23:46 KST` 공동대표(임정혁·우정원) 56분 실플레이 회의 최종 결론 P0 총지시서 (§1) — *"개발팀이 일 시작하기 전에 `[AX Team]`이 Hook처럼 먼저 돌아서 스킬/도구 배치 + 직전 버그 재발 방지 가드레일을 사전 주입하는 영구 체계를 확립한다."*
- **연계 정본:** [DOCS_REGISTRY.md](../DOCS_REGISTRY.md) · [AX_SKILL_SCOUT_CATALOG.md](AX_SKILL_SCOUT_CATALOG.md) · [AX_TO_CEO_BRIEFING_BRIDGE.md](AX_TO_CEO_BRIEFING_BRIDGE.md) · [COMBAT_MOTION_HIT_REACTION_REVIEW.md](../COMBAT_MOTION_HIT_REACTION_REVIEW.md) · [LATENCY_REPORT.md](../netcode/LATENCY_REPORT.md) · [ART_AUDITOR_PROTOCOL.md](../art/ART_AUDITOR_PROTOCOL.md)

---

## 1. 매일 `05:30 KST` / `18:00 KST` 개발 사이클 선행 자동 Hook 운영 프로토콜

BioForge 스튜디오의 모든 정기 개발·납품 Wave는 **개발 워커가 코드를 단 1줄도 수정하기 전에** `[AX Team]` Pre-Flight Hook을 먼저 통과해야 합니다. 개발 중간에 사후 수습하는 비용을 없애고, 직전 실플레이·감사 리젝트 교훈과 검증된 오픈소스 도구·스킬을 **브리프 최상단에 선행 주입**하는 상시 자동 관문입니다.

```mermaid
flowchart LR
    T["자동 트리거 (KST)<br/>매일 05:30 / 18:00<br/>+ 긴급 P0 Wave 직전"] --> H1["1. 사후 부검 스캔<br/>audit/*.json · art_audit/*.json<br/>직전 HOLD/REJECT · 버그 패턴 추출"]
    H1 --> H2["2. AX-SCOUT 도구·스킬 배치<br/>보안/텔레메트리 0% 검문<br/>부서당 1~3개 핀포인트 배정"]
    H2 --> H3["3. DOC-GUARDIAN 사전 검문<br/>py tools/doc_guardian.py<br/>고아 문서 · 퇴출 브랜드 · 링크 0건"]
    H3 --> H4["4. Aside 세션 사전 헬스체크<br/>py tools/aside_session_healthcheck.py<br/>읽기 전용 점검 · 만료 시 최상단 배너"]
    H4 --> H5["5. 워커 브리프 최상단 주입<br/>표준 Pre-Flight 블록 삽입<br/>배타 소유권 + 실증 Gate 확정"]
    H5 --> DEV["전 부서 병렬 개발 Wave 착수<br/>06:30~07:30 / 19:00~19:30 납품<br/>+ 08:30 공식 블로그 5대 게이트 발행"]
```

### 1.1 영구 정기 Hook 실행 스케줄 (Daemon Cron 규격)

| 슬롯 | 실행 시각 (KST) | Cron 표현식 | 선행 대상 사이클 | 담당 모델 & 실행 주체 | 필수 산출물 |
| :--- | :---: | :---: | :--- | :--- | :--- |
| **Morning Pre-Flight** | **매일 `05:30`** | `30 5 * * *` | `06:30~07:30` 아침 개발·납품 Wave (`05:30` AX 논문 · `08:30` 블로그 발행 선행) | `[AX Team]` (`gemini-4-neon-xhigh`) · `#0 총괄디렉터` | 당일 아침 Pre-Flight 주입 블록 + 직전 야간 리젝트 Top N + **Aside 세션 헬스체크(만료 시 리포트 최상단 배너)** + 신규 스킬/모캡 검수 누적 |
| **Daily Blog Auto-Publish** | **매일 `08:30`** | `30 8 * * *` | 공식 자체 블로그 `blog.naver.com/bioforgedev` 1일 1편 연재 (`bioforge_main`) | `#12 홍보·커뮤니티팀` + `[AX Team]` (`gemini-4-neon-xhigh`) | [publish_naver_blog_daily.py](../../tools/publish_naver_blog_daily.py) 5대 게이트 검증 → 미발행 시 1편 발행 및 [COMMUNITY_PR_PLAYBOOK.md](../marketing/COMMUNITY_PR_PLAYBOOK.md) `§4` 자동 기록 *(기발행 시 자동 스킵)* |
| **Comment Reply Loop** | **매일 `12:00` / `20:00`** | `0 12,20 * * *` | BioForge 블로그(`bioforgedev`) · 겟콤카(`irisflag`) · **DC 승인 2갤(`getampedfight`·`lostsaga`)** 미답변 댓글 체크 · 자연 답글 통합 루프 | `#12 홍보·커뮤니티팀` + `[AX Team]` (`gemini-4-neon-xhigh`) | [comment_reply_loop.py](../../tools/comment_reply_loop.py) `--list-targets` 자동 파싱(`mini/getamped`·`board/getamped` 제외) + 5대 안전 가드레일 · **`'ㅋㅋ'` 비꼼 방지(`REJECT_TONE_KK_SARCASM_RISK`)** · **DC 어그로 무시(`SKIP_IGNORE_TROLL_DC`)** 통과 자연 답글(채널별 최대 `5`건) + 민감 댓글 `ESCALATE_TO_CEO` + `§4` 누적 |
| **DC Stage 0 Daily Loop** | **매일 `14:30`** | `30 14 * * *` | **DC 승인 2개 갤러리(`getampedfight` 공방 미니 + `lostsaga` 로사 마갤)** 일일 Stage 0 루핑 *(갤러리당 최대 1일 1글 · `mini/getamped` & `board/getamped` 명시 제외 · 네이버 외부 카페 `0748` 경계 유지)* | `#12 홍보·커뮤니티팀` + `[AX Team]` (`gemini-4-neon-xhigh`) | [dc_stage0_daily_loop.py](../../tools/dc_stage0_daily_loop.py) **6대 안전 게이트** 검증(`cafe_marketing` DC 고닉/반고닉 로그인 필수, `loggedIn==false` 시 `SKIPPED_DC_LOGIN_REQUIRED` 유동 차단, 캡차 즉시 `STOP_CAPTCHA_OR_AUTH`) → `§2.2` 14편 순환 풀 발행 및 `§4` 누적 · `USED` 마킹 · 잔여 `<= 2편` `POOL_LOW_WATER_ALERT` |
| **Evening Pre-Flight** | **매일 `18:00`** | `0 18 * * *` | `19:00~19:30` 저녁 개발·납품 Wave (및 낮 실플레이 피드백 반영) | `[AX Team]` (`gemini-4-neon-xhigh`) · `#0 총괄디렉터` | 당일 저녁 Pre-Flight 주입 블록 + 낮 플레이테스트 회귀 체크항목 + **Aside 세션 헬스체크(DC `DC_LOGIN_PENDING` 경고 포함 · 만료 시 저녁 리포트 최상단 배너)** + `doc_guardian` 사전 확인 |
| **On-Demand P0 Hook** | **긴급 P0 지시 직후** | 수동/즉시 | 긴급 P0 핫픽스 · 대개편 Wave 착수 전 | `[AX Team]` (`gemini-4-carbon-high` 권장) | P0 사고 원인 1:1 재발 방지 assert 조건 + 격리 테스트 스펙 선행 확정 |

### 1.2 매 Pre-Flight Hook 실행 시 5단계 강제 절차

1. **Step 1 — 직전 감사·플레이테스트 리젝트/버그 로그 전수 스캔:**
   - 외부 감사 원장(`C:\dev\emped_ceo_relay\audit\*.json`, `C:\dev\emped_ceo_relay\art_audit\*.json`), 최근 처리된 CEO 릴레이 지시서(`C:\dev\emped_ceo_relay\processed\*.md`), `site/data/deliveries.json`의 최근 `HOLD` / `REJECT` / `P0` 항목을 읽어 **재발 위험 항목(Top 3~5)** 을 추출합니다.
   - 추출된 항목은 추상적 경고("주의하라")가 아니라 **검증 가능한 수치·명령·스크린샷 조건**으로 변환해 §4 주입 템플릿의 `[직전 Wave 재발 방지 강제 체크]`에 삽입합니다.
2. **Step 2 — `[AX-SCOUT]` 필요 스킬·도구·CC0 에셋 탐색 및 핀포인트 배치:**
   - 당일 Wave 핵심 과제(`Mixamo/Godot 4.7 SkeletonProfileHumanoid 리타게팅`, `Blender 5.3`, `호스트/게스트 2클라 실렌더 비교`, `적대적 입력 퍼징`, `웹 UI/디자인`)에 필요한 외부 스킬·도구·무료 상업 허용(CC0/MIT) 자산을 **읽기 전용·무텔레메트리 검문** 후 [AX_SKILL_SCOUT_CATALOG.md](AX_SKILL_SCOUT_CATALOG.md)에 날짜별로 누적합니다.
   - Context Rot 방지를 위해 각 개발 부서 브리프에는 **핵심 스킬 `1~3개` 상한**으로만 핀포인트 배정합니다.
3. **Step 3 — `[DOC-GUARDIAN]` 사전 정합성 점검:**
   - 개발 Wave 착수 전 `$env:PYTHONDONTWRITEBYTECODE='1'; py tools/doc_guardian.py`를 실행해 `DOC_GUARDIAN_PASS` (`EXIT=0`) 기준선을 확인합니다([doc_guardian.py](../../tools/doc_guardian.py)).
   - 신규 파편 `.md` 무단 생성 금지(기존 `CANONICAL_MASTER` 날짜별 누적 원칙)를 모든 워커 브리프에 재명시합니다.
4. **Step 4 — Aside 다중 프로필 읽기 전용 세션 사전 헬스체크 (`05:30` / `18:00 KST` 영구 편입 · CEO 지시 `0748` + `1012_P1`):**
   - `$env:PYTHONDONTWRITEBYTECODE='1'; py tools/aside_session_healthcheck.py --live`를 실행해 Git 외부 레지스트리(`C:\Users\wjdgu\.bioforge_aside_profiles.json`, 비밀번호/토큰 `0%`) 기준 두 프로필(`bioforge_main` `04e0e5e8-9a80-404a-812e-a019bc6f6020`, `getcomca_personal` `9afb11bc-c18e-49b6-b900-26dada2cc451`)의 연결 상태 및 주요 서비스(`blog.naver.com/bioforgedev`, `mixamo.com`, `fal.ai`, `studio.tripo3d.ai`, `cafe.naver.com/irisflag`, **DC Inside `gall.dcinside.com/mini/board/lists/?id=getampedfight`**)의 로그인 생존 여부를 **100% 읽기 전용(READ-ONLY)** 으로 점검합니다([aside_session_healthcheck.py](../../tools/aside_session_healthcheck.py)).
   - **절대 준법 규칙:** 로그인 시도·비밀번호 입력·CAPTCHA/2FA 우회를 전면 금지합니다. 로그아웃·만료·계정 불일치·인증 화면 감지 즉시 `LOGIN_REQUIRED`(DC 미로그인 시 **`DC_LOGIN_PENDING`** 경고 로그 출력 · 유동 작성 차단)로 판정하고, 출력된 **`세션 만료 알림 (재로그인 1회 필요)`** 마크다운 배너를 아침/저녁 리포트 **최상단**에 그대로 첨부해 개발·발행 중단 사고를 사전에 예방합니다.
5. **Step 5 — 전 개발 워커 브리프 최상단 강제 주입 (`#0 총괄디렉터` 게이트):**
   - `#0 총괄디렉터`는 모든 개발/검수 워커(`CreateConversation` 또는 `invoke_subagent`) 생성 시 §4의 **표준 Pre-Flight 가드레일 블록**을 프롬프트 최상단에 빠짐없이 주입합니다.
   - 배타적 소유 파일 목록이 명시되지 않거나, 실증 Gate(exit code + 3D 본/실렌더 육안 검수)가 빠진 워커 브리프는 착수 불가입니다.

### 1.3 대외 발행 경계 & Aside 다중 프로필 자동화 규격 (`2026-12-04` CEO 지시 `0748`)

| 채널 구분 | 대상 URL & 프로필 | 자동발행 정책 | 필수 관문 & 안전 경계 |
| :--- | :--- | :---: | :--- |
| **자체 공식 블로그 (BioForge 소유)** | `https://blog.naver.com/bioforgedev`<br>(`bioforge_main` · `04e0e5e8-9a80-404a-812e-a019bc6f6020` · `bioforge_lab`) | **매일 `08:30 KST` 조건부 자동발행 허용** *(1일 1편 엄수)* | [publish_naver_blog_daily.py](../../tools/publish_naver_blog_daily.py) **5대 필수 게이트** 전원 통과 시에만 실행:<br>① `bioforge_main` 연결 + `bioforge_lab` 로그인(`wjdgur2531`/로그아웃 즉시 차단) + 당일 미발행 확인(라이브 RSS + `COMMUNITY_PR_PLAYBOOK.md §4`)<br>② `BLOG_DEVLOG_DRAFTS.md` 당일 회차 `Humanizer 2-Pass PASS (>=85점)`<br>③ 대외 안전 스캔 `0건` (단독 `EMPED` · 3자 IP · PII 전부 `0건`)<br>④ 실존 이미지 2~3장 PNG/JPG 준비 + 대표사진 지정<br>⑤ 공식 카테고리 3종(`HeroCraft 개발일지` / `AI 직원 사고 모음` / `바이오인포매틱스 잡담`) 자동 매핑 + 태그 `5~10개` |
| **타인 운영 외부 카페 (제3자 커뮤니티)** | `https://cafe.naver.com/irisflag` (겟콤카)<br>`https://cafe.naver.com/lostsagasecond` (로사 타임게이트)<br>(`getcomca_personal` · `9afb11bc-c18e-49b6-b900-26dada2cc451`) | **AI 신규 창작글 자동발행 `0%` 영구 금지** | CEO가 명시적으로 승인한 확정 원고 풀(`#05`, `#03`, `#02` 등 · [COMMUNITY_PR_PLAYBOOK.md](../marketing/COMMUNITY_PR_PLAYBOOK.md) `§1.2 C` Ground-Truth Rule + `'ㅋㅋ'` 비꼼 방지 톤 가드 통과본)만 `getcomca_personal` 프로필로 수동 또는 사전 승인 게시. `bioforge_main`과 쿠키·계정 교차 사용 영구 금지. |
| **DC 인시이드 승인 2개 갤러리 (`1012_P1`)** | 승인 ① `getampedfight` (공방 미니 · 일 5~10글)<br>승인 ② `lostsaga` (로사 마갤 · 일 10~15글 · 말머리 `일반`/`질문`)<br>(`getcomca_personal` · `9afb11bc-c18e-49b6-b900-26dada2cc451`)<br>*(⛔ 명시 제외: `mini/getamped` 닉언 금지 · `board/getamped` 핵/저격판)* | **매일 `14:30 KST` 6대 게이트 조건부 Stage 0 일일 루핑** *(갤러리당 최대 1일 1글 · `12:00/20:00` 댓글 통합 · `1012_P1` CEO 명시 승인 · 로그인/CAPTCHA 우회 & 유동 작성 `0%`)* | [dc_stage0_daily_loop.py](../../tools/dc_stage0_daily_loop.py) **6대 필수 안전 게이트** 전원 통과 시에만 실행:<br>① `cafe_marketing` (`9afb11bc`) DC 고닉/반고닉 로그인 필수 (`loggedIn==false` → `SKIPPED_DC_LOGIN_REQUIRED`, 유동 작성 차단)<br>② reCAPTCHA·Turnstile·이미지 캡차·본인인증 감지 즉시 `STOP_CAPTCHA_OR_AUTH` (우회 `0%`)<br>③ Stage 0 금지어(`BioForge`·`HeroCraft`·`EMPED`·AI·개발·URL·프리서버 등) `0건`<br>④ 승인 2갤 화이트리스트(`mini/getamped`·`board/getamped` 차단) & Ground-Truth 100% + `lostsaga` 말머리(`일반`/`질문`) 검증<br>⑤ 1~3줄 DC 반말·이모지 `0%`·관성적 `'ㅋㅋ'` 차단·어그로 무시(`SKIP_IGNORE_TROLL_DC`)<br>⑥ `§4` 당일 1일 1글 중복 차단 + `§2.2` 14편 순환 풀 `UNUSED` 선택/`USED` 마킹 + 잔여 `<= 2편` `POOL_LOW_WATER_ALERT` |

### 1.4 댓글 자동 체크 & 자연 답글 루프 프로토콜, 5대 안전 가드레일 · `'ㅋㅋ'` 비꼼 방지 · DC 어그로 무시 (매일 `12:00` & `20:00` KST · CEO 지시 `0945_P1` + `0955_P0` + `1012_P1`)

- **실행 주기 (Daemon Cron):** 매일 **`12:00` & `20:00` KST** (`0 12,20 * * *`, `IsDaemon=true`).
- **추적 대상 소스:** [COMMUNITY_PR_PLAYBOOK.md](../marketing/COMMUNITY_PR_PLAYBOOK.md) `§4 실전 게시 반응 트래커`의 실발행 URL을 [comment_reply_loop.py](../../tools/comment_reply_loop.py) `--list-targets`가 자동 파싱합니다(BioForge 블로그 `bioforge_main` + 겟콤카 `getcomca_personal` + **승인 DC 2개 갤러리 `getampedfight`·`lostsaga` `getcomca_personal` DC 고닉/반고닉 로그인 필수** · 제외 갤러리 `mini/getamped`·`board/getamped` 코드 레벨 차단).
- **전 채널 공통 `'ㅋㅋ'` 비꼼/긁힘 방지 하드 룰 (`REJECT_TONE_KK_SARCASM_RISK` — `2026-12-04` CEO 지시 `0955_P0` + `1012_P1`):**
  - **원칙:** **타인의 댓글·의견·정보에 대한 답글 및 질문글에서 `'ㅋㅋ'`(문장 끝·관성적 `ㅋㅋ`/`ㅋㅋㅋ` 포함) 사용 시 채널 불문 무조건 `REJECT_TONE_KK_SARCASM_RISK`로 하드 차단**합니다. 오직 **본인 자조 썰 본문**에서만 맥락상 자연스러울 때 제한적 허용하며, 타인에게 대꾸할 때는 절대 `'ㅋㅋ'`를 쓰지 않습니다.
  - **권장 대안:** 카페/블로그 존댓말은 담백한 평서문(`~네요`, `~군요`, `~감사합니다!`) 또는 절제된 **`ㅎㅎ`**만 허용; DC 승인 2갤 답글은 **`ㅇㅇ 감사` · `오 그렇구나` · `맞음 진짜` · `아 그거 때문이었네`** 등 담백한 반말(`'ㅋㅋ'` `0%`)만 허용.
- **5대 필수 안전 가드레일 (`tools/comment_reply_loop.py` 자동 강제 · 단 1건 위반 시 즉시 차단/중단):**
  1. **중복 답글 차단 (`SKIP_ALREADY_REPLIED`):** 부모 댓글 작성자 또는 하위 답글 작성자 목록에 `커먼쨱깃`/`wjdgur2531` 또는 `BioForge`/`bioforge_lab`/`bioforgedev` 등 본인 계정이 이미 존재하면 무조건 스킵합니다.
  2. **민감·분쟁·모호 댓글 분기 (`ESCALATE_TO_CEO` / DC `SKIP_IGNORE_TROLL_DC`):**
     - **블로그/겟콤카:** 욕설·시비·비꼬기·홍보/바이럴/AI 의심 지적·구체적 개인 신상 질문·운영/규정/약관/저작권 문의·외부 URL·기호만 있는 모호 댓글 감지 시 즉시 중단하고 CEO 보고 포맷(`ESCALATE_TO_CEO`)을 출력합니다.
     - **DC 승인 2개 갤러리:** 어그로·욕설·시비·분쟁 댓글 감지 시 절대 맞대응하지 않고 **`SKIP_IGNORE_TROLL_DC`**(무시/스킵) 판정합니다(홍보/AI 의심·개인 신상·운영/규정 문의는 `ESCALATE_TO_CEO` 유지).
  3. **겟콤카 / DC Stage 0 답글 검증기 (`REJECT_DRAFT` / `REJECT_TONE_KK_SARCASM_RISK`):** `HeroCraft`/`BioForge`/`EMPED`/개발/AI/링크/프리서버 언급 `0건`, 이모지 `0건`, 과장 코스프레체(`~심동`/`~있잖슴까`/`형님들`) `0건`, `'ㅋㅋ'` 비꼼/긁힘 위험 `0건`, 1줄(`2~85자`) 담백한 순수 겟앰/로사 유저 톤을 강제합니다.
  4. **BioForge 블로그 답글 검증기 (`REJECT_DRAFT` / `REJECT_TONE_KK_SARCASM_RISK`):** `1~2줄`(`8~220자`) 담백한 존댓말 개발자/바이오인포 톤(절제된 `ㅎㅎ`만 허용 · `'ㅋㅋ'` 하드 차단), 이모지·AI투·3자 IP·퇴출 브랜드·스팸·PII `0건`을 강제합니다.
  5. **속도·준법 가드 (`RATE_LIMIT_REACHED` / `LOGIN_REQUIRED` / `WRONG_ACCOUNT`):** 채널별 1회 최대 **`5`건** 상한(`MAX_REPLIES_PER_CHANNEL = 5`)을 적용하고, CAPTCHA·보안문자·로그아웃·2FA·DC 미로그인(`유동`) 또는 프로필 간 계정 혼선 감지 즉시 작업을 중단합니다(로그인·CAPTCHA 우회 `0%` · 비밀번호 저장 `0%`).

---

## 2. 2026-12-03~04 대참사 5대 교훈 사후 부검 & 영구 차단 규칙

`2026-12-03`~`2026-12-04` 공동창업자 실플레이(`68a2901` → `bd991ac` → `1ea15a2`) 및 Wave 3.1 외부 감사(`51db66d`)에서 적발된 **5대 치명 사고**를 영구 재발 방지 규칙으로 명문화합니다. 아래 5개 항목은 모든 향후 개발 Wave에서 **예외 없이 자동 검사**됩니다.

| # | 대참사 분류 | 실제 재현 사건 및 근본 원인 (`2026-12-03~04`) | 영구 차단 규칙 (Permanent Invariant) | 강제 검증 게이트 |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **브라우저 `.pck` 캐시 함정** | `index.html` 빌드 배지 타임스탬프만 갱신되고 브라우저 HTTP 캐시·구 ServiceWorker가 낡은 `index.pck` / `index.wasm` / `index.js`를 계속 로드 → *"코드 고쳐 배포했는데 라이브에서는 옛날 버그가 그대로 재현"* 되는 유령 결함 발생. | 1. [deploy_web.ps1](../../tools/deploy_web.ps1) 빌드 시 `index.js`·`index.wasm`·`index.pck` 전부에 **`?v=<short_sha>_<HHmmss>` 하드 캐시 버스팅** 주입.<br>2. `web/custom_shell.html`에서 `fetch`/`XHR` 에셋 요청 인터셉트 + 구 ServiceWorker 자동 해제.<br>3. 엔진 내부 `build_stamp.txt`를 런타임에 읽어 `#herocraft-build-badge`에 **`PCK:<sha>`** 직접 표기. | 라이브 접속 시 HTML 배지 SHA와 `PCK:<sha>` 100% 일치 확인. 불일치 시 배포 **즉시 FAIL**. |
| **2** | **상태 숫자 QA 맹점 vs 3D 본 이동량 · 2클라 RTT 실렌더 부재** | `bd991ac` 1차 핫픽스 당시 `motion_style != ""`, `atk_prog != 0.5` 같은 **내부 변수 숫자**만 assert하고 `PASS` 보고. 그러나 실제 게스트 화면에서는 스냅샷 도착 시 로컬 예측 콤보 와이프·무기/VFX 누락으로 **캐릭터 모션이 안 보이거나 굳는 결함**이 그대로 남음. | 1. 내부 변수·딕셔너리 문자열·클립 수 같은 **상태 숫자만 보고 `PASS` 선언 영구 금지**.<br>2. 모든 모션·전투·넷코드 수정은 **2-월드 실 RTT 릴레이 환경**에서 `Skeleton3D` 팔/다리 본 회전량 델타(`> 15°`) 및 누적 3D 본 이동량(`>= 0.38m`)을 실측 assert.<br>3. 호스트 화면 vs 게스트 화면 **Forward+ 실GPU 연속 프레임 PNG**를 나란히 캡처해 `read_file`로 직접 육안 검수. | [verify_guest_motion_and_net_sync.gd](../../tests/verify_guest_motion_and_net_sync.gd) (`GM-05` 2-월드 RTT 3D 본 이동량) + `tests/verify_host_guest_visual_motion.gd` + Forward+ PNG 육안 검수 증거 첨부. |
| **3** | **인간 연타(Rapid Mash) · `X` 단타(`60~120ms`) 미검증** | 깨끗한 고정 간격 시뮬레이션만 테스트했다가, 실플레이에서 인간이 `C`/`X`를 빠르게 연타할 때 선딜(windup) 중 콤보 버퍼 유실 + **`60~120ms` 짧은 `X` 단타가 `"x_charge"`(차지 홀드)로 오인**되어 게스트 캐릭터가 공격을 못 하고 굳어버리는 치명 결함 노출(`1ea15a2`에서 `GUEST_X_CHARGE_HOLD_SEC = 0.135s`로 분리 해결). | 1. 모든 전투 패치는 **적대적 인간 입력 퍼징**(연타·초단타·홀드·지연 입력·동시입력)을 반드시 통과.<br>2. **`X` 단타(`60~120ms`) vs `X` 차지 홀드(`>= 150ms`)** 를 호스트·게스트 양쪽에서 명확히 분리 검증.<br>3. 가드·끊어치기·대응 프레임은 **인간 평균 반응 여유 `~300ms`** 기준으로 설계해 중도 가드 심리전 성립을 보장. | `tests/verify_combat_fuzzing.gd` (`C` 20연타 · `X` 20연타 · `X` 단타 `chg=0` · `X` 홀드 · `1.3s` 대기 뉴트럴 리셋 · `F` 연타 · 무작위 퍼징). |
| **4** | **`C-C-C` 13연타 무한루프 & 느슨한 커맨드 매칭 (`CCCCCCCC X`)** | 구 코드 위에 3체형 코드를 덧칠하면서 `c4` 다운 누락 + `% c_chain.size()` 순환 + 막타 캔슬 미차단 + `0.44s` 자동 버퍼 + IPS `>= 12` Off-by-one이 겹쳐 **정확히 13연타 무한루프** 발생. 동시에 `_combo_step >= 1` 느슨한 분기 조건으로 `CCCCCCCC X`에서도 `cx_branch`가 발동하고 날렵이/평범이에 구형 공용 `F` 잡기가 잔존. | 1. 모든 기본 체인 막타(`C3`·`X2`)에 **체인 종료 플래그(`chain_finisher`) + 버퍼 폐기 + 다운 피니시** 강제(모듈로 `%` 무한 순환 영구 금지).<br>2. **`cx_allowed_steps` 엄격 화이트리스트 + 중립 타임아웃**으로 지정 커맨드 외 **창작 콤보 `0%`** 보장.<br>3. IPS는 `next_combo_hits` 기준으로 `12타` 초과 영구 차단.<br>4. 레거시 코드 위 덧칠 금지 — 클린 베이스 정리·격리 선행. | [verify_combat_command_strictness.gd](../../tests/verify_combat_command_strictness.gd) (`6/6 PASS`: `C` 20연타 ≤3타 다운, `C→X`/`C→C→X` 엄격 매칭, `F` 잡기 차단, IPS ≤12타). |
| **5** | **`has_method(...)` 메서드명 오타 Dead Code 불발 (`51db66d`)** | Wave 3.1(`51db66d`) PVE 1클릭 비주얼 치환 시 `scripts/main.gd:1432,1447`에서 존재하지 않는 `sd_rig.has_method("apply_body_morph")` / `apply_body_morph(vis_bm, vis_bw)`를 호출(실제 시그니처는 `scripts/sd_character_rig.gd:4470`의 `apply_body_morph_visuals(body_id, held_item_visual, weapon_id)` 3인자). `has_method()`가 에러 없이 `false`를 반환하며 **100% Dead Code 불발**되었고, 헤드리스 31/31은 통과했으나 `[ART-AUDITOR]` 실GPU 캡처에서 구형 부착물 누출이 즉시 적발됨. | 1. **`has_method()`·`call()`·`connect()` 작성 전 대상 파일에서 `func <name>(` 실제 시그니처·인자 수·타입 직접 `grep` 대조 의무화**.<br>2. `has_method()` 분기는 "호출이 실제 실행되어 대상 상태/노드가 기대값으로 치환되었는지"를 검증하는 **사후 상태 assert** 없이 통과 인정 금지.<br>3. 외형·장비·VFX 변경은 **Forward+ 실GPU 렌더링 캡처를 `read_file`로 직접 육안 대조**해 화면 픽셀 반영을 입증. | 대상 클래스 `grep` 시그니처 대조 로그 + 사후 상태(구형 부착물 `0건`) 헤드리스 assert + Forward+ 실GPU 캡처 `read_file` 육안 검수 증거. |

---

## 3. 영구 Pre-Flight 체크리스트 (전 부서 + 도메인별 필수 관문)

### 3.1 공통 불변 가드레일 (모든 워커 · 예외 0건)
- [ ] **Primary Platform 헌법 (`2026-12-04` `1055_P0`):** `HeroCraft`의 유일한 메인 타깃은 **`Windows PC Native (Godot 4.7.2 Forward+ / Direct3D12 · 4× MSAA · 4096px 그림자 · HeroCraft.exe · Steam 지향)`** 이다. Web (`preview/`)은 타격감/모션 빠른 확인용 **선택적 비차단(Optional Best-Effort / Non-Blocking)** 보조 채널이며, **WebGL2 호환성·용량 제한을 이유로 PC 본편의 셰이더·폴리곤·모캡·에셋을 절대 반려하거나 다운그레이드하지 않는다.**
- [ ] **단일 파이터 순수 액션 & PC 폴리곤 `15K~45K / 65K` 영구 불변 (`2026-12-04` `1100_P0`):**
  - **단일 파이터 정체성 (레거시 경기 중 캐릭터 전환 `0%`):** HeroCraft는 로비·마이룸에서 내 단일 파이터(3-체형 + 모듈러 아바타 v3 + 공용 무기)를 세팅하고 인게임에서 오직 `Z·X·C·V` + 방향키 순수 액션에 집중한다. 코드(`try_tag_switch_mercenary`, `set_mercenary_squad`, `style_brawler`~`style_wind`)·UI·`site/`·`README.md`·문서에 레거시 경기 중 `F1~F4` 캐릭터 전환·다인 덱 태그매치 기능/문구가 재유입되면 `py tools/doc_guardian.py`에서 즉시 `EXIT=1` 차단한다.
  - **PC 네이티브 캐릭터 폴리곤 해방:** 권장 `15,000 ~ 45,000 tris` (`LOD0`) · 하드 상한 `MAX_ASSEMBLED_TRIS = 65,000` · 저폴리 하한 `< 1,500 tris`(기존 `v3.1 ~10,500 tris` 호환) · 단일 GLB `15 MB` / `2K (2048px)` PBR 텍스처 허용. 구 WebGL2 `MAX_ASSEMBLED_TRIS = 14500` 재유입 시 `doc_guardian.py` 자동 차단.
- [ ] **작업 경로 & Git 경계:** 작업 디렉토리는 `C:\dev\emped` 고정. 워커는 `git commit` / `git push` / `deploy_web.ps1` / `build_windows.ps1` 단독 실행 금지(`#0 총괄디렉터` 일괄 통합 커밋·배포).
- [ ] **배타적 파일 소유권:** 브리프에 명시된 `[배타적 소유 파일]` 외 단 1바이트도 수정·생성·삭제 금지.
- [ ] **저장소 청결도:** 임시 캡처 스크립트·PNG·로그·캐시는 절대 `C:\dev\emped\` 안에 남기지 않고 세션 `scratch/` 디렉토리 또는 외부 `C:\dev\emped_videos\`에만 저장.
- [ ] **Windows PowerShell 5.1 & Python 위생:** 명령 체이닝에 `&&` 절대 금지(`;` 사용 + `$LASTEXITCODE` 확인). 모든 Python 실행 전 `$env:PYTHONDONTWRITEBYTECODE='1'` 설정.
- [ ] **브랜드 & IP 0% · 대외 발행 경계 규칙:** 대외·UI·문서 브랜드는 **`BioForge` × `HeroCraft`** 단일 통일(타사 IP명·퇴출 브랜드 대외 노출·타인 운영 외부 카페 AI 자동발행 전부 `0%`; 자체 공식 블로그 `blog.naver.com/bioforgedev`만 `bioforge_main` 프로필 5대 게이트 하에 매일 `08:30 KST` 조건부 자동발행 허용).
- [ ] **정직 실증 보고:** 상태 변수 숫자만으로 `PASS` 선언 금지 — 실제 명령 `EXIT=0` 출력과 시각 변경 시 Forward+ PNG를 `read_file`로 직접 육안 검수한 증거 필수 보고.

### 3.2 도메인별 추가 Pre-Flight 관문

| 대상 부서 | 착수 전 선행 확인 (Pre-Flight) | 완료 전 강제 실증 게이트 (Exit Gate) |
| :--- | :--- | :--- |
| **`#1 전투·프레임`** | Mixamo/CC0 실모캡 프레임과 히트박스 1:1 정렬 계획 확인 · 레거시 분기 덧칠 금지 · `~300ms` 끊어치기 심리전 기준 확인 | [verify_combat_command_strictness.gd](../../tests/verify_combat_command_strictness.gd) + `tests/verify_combat_fuzzing.gd` `EXIT=0` · 창작 콤보 `0%` · `C-C-C`/`X-X`/`C-C-X` 실플레이 영상 증빙 |
| **`#4 / #7 3D·모션·리깅`** | `blender-skills` 로드 · Mixamo/CC0 실모캡 우선(`C:\dev\emped_mixamo_raw\` + [AX_SKILL_SCOUT_CATALOG.md](AX_SKILL_SCOUT_CATALOG.md) §6) · 실모캡 매핑 기술의 절차적 관절 강제 오버라이드 OFF 확인 | `SkeletonProfileHumanoid` 남/여 마네킹 & `base_fighter.glb` 양쪽 리타게팅 검증 + `validate-glb` `EXIT=0` + 독립 `[ART-AUDITOR]` (`gemini-4-carbon-high`) `APPROVE` |
| **`#2 / #11 멀티·넷코드`** | 스냅샷 델타 키·코얼레싱·`PCK:<sha>` 캐시 버스팅 경로 확인 · 호스트 vs 게스트 비대칭 예측 경로 점검 | [verify_guest_motion_and_net_sync.gd](../../tests/verify_guest_motion_and_net_sync.gd) (`GM-05` 2-월드 RTT 3D 본 이동량 `>= 0.38m`) + `tests/verify_host_guest_visual_motion.gd` (팔/다리 회전 `> 15°`) + 호스트/게스트 나란히 PNG 육안 검수 |
| **`#6 QA·검증`** | "AI 자기채점" 폐기 선언 · 3대 강제 게이트(적대적 퍼징 · 2클라 3D 본/실렌더 비교 · 실플레이 30fps MP4) 준비 확인 | `tools/run_qa_parallel.ps1` 전 스위트 `EXIT=0` (`FAILED=0`, `MISSING=0`) + 실렌더 PNG/MP4 육안 검수 로그 |
| **`#3 / #5 / #9 / #14 UI·웹·배포`** | `JUST!` 팝업 금지 · 오버레이 스택 단일 복귀 · `PCK:<sha>` 배지 표시 · `hallmark`/`frontend-design`/`ui-ux-pro-max` 중 `1~3개` 핀포인트 적용 | `tests/test_ui_layout.gd` 60화면 `0 violations` + `py tools/doc_guardian.py` `DOC_GUARDIAN_PASS` + 라이브 `HTTP 200` & `PCK:<sha>` 일치 확인 |
| **`#12 / #17 마케팅·콘텐츠`** | `humanizer` 2-Pass 적용 · 외부 IP `0%` · 실제 게임 구조 사실 검증(`Ground-Truth Rule`) · 네이버 외부 카페 AI 자동발행 `0%`(`0748` 경계 유지) · 공식 블로그(`bioforgedev`) `08:30` 5대 게이트 · **DC 승인 2갤(`getampedfight`·`lostsaga`) `14:30` 6대 게이트(고닉 로그인 필수·유동 금지·캡차 우회 `0%`)** · `12:00/20:00` 댓글 루프(`'ㅋㅋ'` 차단 `REJECT_TONE_KK_SARCASM_RISK` · DC 어그로 무시 `SKIP_IGNORE_TROLL_DC`) · 기존 `CANONICAL_MASTER`에만 누적 | `py tools/doc_guardian.py` `DOC_GUARDIAN_PASS` + `py tools/aside_session_healthcheck.py --self-test` + `py tools/publish_naver_blog_daily.py --check-gates` + `py tools/comment_reply_loop.py --self-test` & `--list-targets` + `py tools/dc_stage0_daily_loop.py --self-test` (퇴출 브랜드·구 강화정책 잔존 `0건` · 고아 `.md` `0건`) |

---

## 4. 매 개발 워커 브리프 상단 강제 주입 표준 템플릿 (Copy-Paste Template)

`#0 총괄디렉터`는 모든 개발·검수 워커를 스폰할 때 아래 블록을 **브리프 최상단**에 그대로 복사해 `[...]` 항목만 채워 주입합니다.

```markdown
[AX Pre-Flight 재발 방지 강제 가드레일 — YYYY-MM-DD HH:MM KST]
※ 정본 근거: docs/ax/AX_PREFLIGHT_HOOK.md (매일 05:30 / 18:00 KST 자동 Hook 갱신)

1. [작업 경계] 작업 디렉토리는 C:\dev\emped 고정. git commit / git push / deploy_web.ps1 단독 실행 금지(#0 총괄디렉터 일괄 통합 커밋).
2. [배타적 소유 파일] 아래 명시된 파일 외에는 단 1바이트도 수정·생성·삭제 금지! 신규 .md 무단 생성 금지(기존 CANONICAL_MASTER 날짜별 누적).
   - (여기에 배타적 소유 파일 목록 기재)
3. [저장소 청결] 임시 캡처 스크립트·PNG·로그·캐시는 절대 C:\dev\emped\ 안에 남기지 말고 네 세션 scratch/ 폴더에만 저장할 것.
4. [PowerShell 5.1 / Python] 명령어에 `&&` 사용 금지(`;` 사용 + $LASTEXITCODE 확인). Python 실행 전 `$env:PYTHONDONTWRITEBYTECODE='1'` 설정.
5. [브랜드·IP·보안·발행 경계·1100_P0 불변] 대외/UI/문서 브랜드는 `BioForge` × `HeroCraft` 단일 통일(타사 IP 0% · 네이버 외부 카페 AI 자동발행 0% [`0748` 유지] · 로그인/CAPTCHA/2FA 우회 & DC `유동` 작성 0% · 타인 댓글/의견 답글 `'ㅋㅋ'` 금지 `REJECT_TONE_KK_SARCASM_RISK` · DC 어그로 무시 `SKIP_IGNORE_TROLL_DC` · 미검증 외부 스크립트 실행 0%; 공식 블로그 `08:30` 5대 게이트 & DC 승인 2갤 `getampedfight`/`lostsaga` `14:30` 6대 게이트만 조건부 실행). **단일 파이터 순수 `Z·X·C·V` 액션 불변**(레거시 경기 중 `F1~F4` 태그매치·다인 덱 전환 재유입 `0%`) & **PC `Forward+` 캐릭터 예산 `15,000~45,000 tris` / 하드 상한 `65,000` / `15 MB` GLB / `2K` PBR**(`14500` 구 상한 금지).
6. [5대 대참사 영구 차단 Gate — 상태 숫자·에러 0건만 보고 PASS 선언 절대 금지!]
   - (캐시 함정) 웹 배포/셸 변경 시 `?v=<sha>_<HHmmss>` + 엔진 내부 `PCK:<sha>` 배지 일치 실증 필수.
   - (3D 실증) 모션·전투·넷코드 변경 시 변수 숫자만 보지 말고 2-월드 RTT `Skeleton3D` 본 회전량(`> 15°`)/이동량(`>= 0.38m`) assert + Forward+ PNG `read_file` 직접 육안 검수 필수.
   - (적대적 퍼징) 인간 연타(`C`/`X` 20연타)·`X` 단타(`60~120ms` vs 홀드 `>= 150ms`)·`1.3s` 대기 뉴트럴 리셋·`F` 잡기 연타·무작위 키 퍼징 검증 필수.
   - (루프/커맨드 차단) 체인 막타 `chain_finisher` 종료(무한 `%` 순환 금지) · `cx_allowed_steps` 엄격 매칭(창작 콤보 0%) · IPS `<= 12타` 준수.
   - (동적 호출 Dead Code 차단) `has_method()`·`call()`·`connect()` 작성 전 대상 파일에서 `func <name>(` 실제 시그니처·인자 수/타입을 직접 `grep` 대조 + 호출 사후 상태 assert + 실GPU 렌더링 대조 의무!
7. [직전 Wave 재발 주의 항목 (이번 Hook 자동 주입)]
   - (여기에 직전 감사/실플레이 리젝트 항목 1~3건 기재)
8. [핀포인트 배정 스킬 (1~3개 상한 — Context Rot 방지)]
   - (docs/ax/AX_SKILL_SCOUT_CATALOG.md §4 기준 해당 부서 스킬 1~3개 기재)
```

---

## 5. 일일 Pre-Flight 실행 로그 (날짜별 누적)

### 5.1 `2026-12-04 05:30 KST` — `12:30 KST` 개발 사이클 선행 주입 (`Wave 3.3`)

- **실행 주체:** `[AX Team]` Pre-Flight Hook (`gemini-4-neon-xhigh`)
- **직전 감사 원장 부검 대상 (`2026-12-04-0730`):**
  - 외부 감사관 원장: `C:\dev\emped_ceo_relay\audit\2026-12-04-0730.json` (`commit: 51db66d`, `verdict: REJECT` [공식 루트 `/` HOLD], `preview_safe: true`, `p0_count: 0`, `p1_count: 2`, `p2_count: 0`)
  - 독립 아트 감사관 원장: `C:\dev\emped_ceo_relay\art_audit\2026-12-04-0730-art.json` (`commit: 51db66d`, `overall_verdict: REJECT`, `mixamo_mocap_visual: APPROVE`, `emote_shop_camera_framing: APPROVE`, `modular_female_v3: REJECT`, `ip_purge: REJECT`)
  - 직전 코드 핫픽스 커밋: `4993c68` (*Wave 3.2 — `main.gd:1432,1447` `apply_body_morph_visuals` 3인자 호출 수정 및 PVE/챌린지 80건 외부 IP 고유명사 치환; 실GPU 재검증 대기 중*)
- **확보된 PASS 기준선 (회귀 금지):** Mixamo 274클립 실모캡·절차적 오버라이드 `0%` (`[ART-AUDITOR]` `APPROVE`), 66ms RTT 호스트/게스트 2클라 실본 회전(`75.9°~117.1°`), `.pck`/`.wasm`/`.js` 캐시 버스팅 + `PCK:<sha>` 배지(대괄호/비대괄호 양쪽 해소), 이모션 상점 카메라 프레이밍(`fov=36°`, `dist>=5.95`, `[ART-AUDITOR]` `APPROVE`), 31/31 병렬 QA `EXIT=0`, 보안/PII `0건`.

#### A. 이번 사이클 핵심 부검 & 재발 방지 강제 체크리스트 (`2026-12-04 12:30 KST`)

1. **[P0 재발방지 · 동적 호출 Dead Code 원천 봉쇄 — `has_method("apply_body_morph")` 오타 교훈]**
   - **사건 요약:** Wave 3.1(`51db66d`)에서 `scripts/main.gd:1432,1447`이 존재하지 않는 `has_method("apply_body_morph")` / `apply_body_morph(vis_bm, vis_bw)`를 호출(실제 시그니처는 `scripts/sd_character_rig.gd:4470`의 `apply_body_morph_visuals(body_id: String, held_item_visual: Node3D = null, weapon_id: String = "bare_fist")`). 헤드리스 에러 0건으로 조용히 스킵(`false`)되면서 3체형 오리지널 외형 치환이 **0% 동작(Dead Code)** 했고, `[ART-AUDITOR]` 실GPU 캡처에서 타사 구형 부착물이 그대로 노출됨.
   - **필수 강제 절차 (전 부서 예외 0건):**
     - [ ] **① 시그니처 사전 `grep` 의무:** `has_method()`·`call()`·`call_deferred()`·`connect()`를 한 줄이라도 작성·수정하기 전에 대상 스크립트에서 `func <method_name>(` 선언부와 인자 개수·타입·기본값을 **직접 `grep`으로 대조**하고 보고서에 `파일:행번호` 증거를 기재할 것.
     - [ ] **② 실행 사후 상태 Assert 의무:** `has_method()` 분기 통과 여부만 믿지 말고, 호출 직후 실제 기대 상태(예: 구형 부착 노드 자식 `0건`, 타깃 스켈레톤/메쉬 활성화)를 검증하는 단위 assert를 실행할 것.
     - [ ] **③ 실GPU 렌더링 대조 의무:** 캐릭터·의상·무기·PVE 보스/적 외형·VFX 수정 시 반드시 **Forward+ 실GPU 렌더링 PNG를 캡처해 `read_file`로 직접 육안 대조**한 뒤에만 완료 보고할 것.

2. **[트랙 1 · `#4 / #7 / #16` 여성 마네킹 v3 4대 룩뎁 마감 (6부문 `>= 8/10` → `[ART-AUDITOR]` 재심사 `APPROVE` 목표)]**
   - 직전 점수(`2026-12-04-0730-art.json`): 해부학 `8` · 얼굴 `8` · 5손가락 `9` 통과 / **헤어 `6` · 의상 드레이프 `6` · 셀 룩뎁 `6`** 미달. 아래 **4대 결함(F1~F4)** 을 `blender-skills` 공법으로 100% 해소할 것:
   - [ ] **F1 (단발 가발 백페이스 외곽선 파편화 & 귀 위 두피 빈틈):** `wig_02_twist_bob.glb` 얇은 데시메이트 헤어 카드 머티리얼의 백페이스 압출 `toon_outline` 두께를 제거/축소해 뒷머리·정수리 검푸른 톱니 폴리곤 파편(Z-fighting/outline bleed)을 `0건`으로 없애고, 좌측 귀 상단 옆머리 가닥 사이 갈색 두피 캡 빈틈을 밀착 보강할 것.
   - [ ] **F2 (민소매 암홀 내피 돌출 & 앞목 계단 톱니/쇄골 얼룩):** `mannequin_female_base.glb` 파란 기본 상의 양쪽 암홀(겨드랑이) 아래로 삐져나오는 짙은 갈색 내피 메쉬 덩어리를 정리하고, 앞목 라운드 절단면 계단식 톱니·흰색 미세 삼각형 틈·좌측 쇄골 파란 얼룩을 매끄럽게 정돈할 것.
   - [ ] **F3 (상완 서브메쉬 경계 노말 단절선):** `mannequin_torso` / `mannequin_upper_arms` / `mannequin_forearms` 분할 경계에 **Custom Split Normals `DataTransfer` (`POLYINTERP_NEAREST`)** 를 전사해 양팔 상완 중앙의 뚜렷한 명암 단절 링을 `0건`으로 제거할 것.
   - [ ] **F4 (운동화 발목 림 클리핑):** Mixamo `Roundhouse_Kick` 지지발(왼발) 스니커즈 발목 상단 테두리에 미세 관통되는 흰색 톱니 삼각형을 정리해 극한 킥 포즈에서도 발목 클리핑 `0%`를 달성할 것.
   - [ ] **제출 게이트:** `py tools/char_pipeline_scaffold.py validate-glb` (`EXIT=0`, `>=3,500 verts`, 양손 30관절 5손가락 유지) + `tests/verify_modular_avatar.gd` (`100/100 PASS`) + **6앵글(정/측/후/얼굴근접/Mixamo Lead_Jab/Roundhouse_Kick) Forward+ PNG 육안 검수** 후 독립 `[ART-AUDITOR]` 재제출.

3. **[트랙 2 · `#4 / #7 / #1` Phase 3 모듈형 아바타 본선 바디 교체 파일럿 (`P1-01` 해소 경로)]**
   - [ ] 본선 파이터·로비 포디움·이모션 상점 프리뷰의 구형 `base_fighter.glb`(무손가락 통주먹·평면 안면·허리 부양 벨트 링·뚱이 스케일 기형 — `AUTO_REJECT_01/03/04/06`) 교체 파일럿 경로를 `ModularAvatarAssembler` + `SkeletonProfileHumanoid` + Mixamo 274클립 공유 재생으로 검증할 것.
   - [ ] 기존 `SDCharacterRig`↔`ModularAvatarAssembler` 연결부 모든 메서드 호출(`has_method` 포함)을 대상 스크립트 시그니처와 **100% `grep` 대조**하고, `C-C-C`/`X-X`/`C-C-X` 실모캡 본 회전(`> 15°`)·발 접지(`y ≈ 0`)·이모션 상점 프레이밍(`fov=36°`, `dist>=5.95`) 무회귀를 Forward+ PNG로 실증할 것.

4. **[트랙 3 · `#2 / #11 / 감사관` Wave 3.2 `4993c68` 실GPU 재검증 & PVE 연쇄 누출 완전 차단 (`P1-02` 종결)]**
   - [ ] `4993c68`에서 수정된 `scripts/main.gd:1432,1447` `apply_body_morph_visuals(vis_bm, ai_f.held_item_visual, vis_bw)`가 실제 런타임에서 `true` 분기로 실행되어 **Ch.1 W1 / Ch.2 W2 / Ch.2 W4 / Ch.3 W4 4개 웨이브** Forward+ 실GPU 캡처에서 구형 타사 크로스오버 모자·망토·입검·구름 부착물이 **100% 0건**임을 픽셀 단위로 재확인할 것.
   - [ ] **연쇄 누출 추가 차단 확인 (미완료 잔여 항목!):** PVE 적/보스가 `equip_accessory(ac_id)` 기반 `body_morph_id == ""` 상태로 스폰될 때 **보스 2페이즈 광폭화(`main.gd:1772` → `try_activate_awakening()`) 및 적 각성 발동 시 구 IP 3D 각성 메쉬·컷인 및 `character_style_data.gd` IP 플로팅 기술명 콜아웃이 절대 노출되지 않도록** PVE 적 각성 폼을 `core_aura`로 강제하고 콜아웃을 100% 오리지널 명칭으로 정화했는지 코드 `grep` + 헤드리스 assert + 실GPU 캡처로 최종 검증할 것.
   - [ ] `scripts/pve_manager.gd` · `scripts/challenge/challenge_campaign_data.gd` · `scripts/challenge/challenge_boss_patterns.gd` + `scripts/character_style_data.gd` 화면 노출 문자열에서 잔여 외부 IP 고유명사 **`0건`** 재스캔 확인.

#### B. `2026-12-04 12:30 KST` 개발 워커 브리프 최상단 즉시 주입 블록 (Copy-Paste Ready)

```markdown
[AX Pre-Flight 재발 방지 강제 가드레일 — 2026-12-04 12:30 KST 사이클 (Wave 3.3)]
※ 정본 근거: docs/ax/AX_PREFLIGHT_HOOK.md §5.1 (05:30 KST 자동 Hook 갱신 · 직전 감사 2026-12-04-0730 반영)

1. [작업 경계] 작업 디렉토리는 C:\dev\emped 고정. git commit / git push / deploy_web.ps1 단독 실행 금지(#0 총괄디렉터 일괄 통합 커밋).
2. [배타적 소유 파일] 브리프에 지정된 소유 파일 외 단 1바이트도 수정·생성·삭제 금지! 신규 미등록 .md 무단 생성 금지(기존 CANONICAL_MASTER 날짜별 누적).
3. [저장소 청결] 임시 캡처 스크립트·PNG·로그·캐시는 절대 C:\dev\emped\ 안에 남기지 말고 네 세션 scratch/ 폴더에만 저장할 것.
4. [PowerShell 5.1 / Python] 명령어에 `&&` 사용 금지(`;` 사용 + $LASTEXITCODE 확인). Python 실행 전 `$env:PYTHONDONTWRITEBYTECODE='1'` 설정.
5. [브랜드·IP·보안] 대외/UI/문서 브랜드는 `BioForge` × `HeroCraft` 단일 통일(타사 IP명·외부 자동발행·PII 0%).
6. [치명 재발 차단 — 동적 호출 Dead Code 원천 금지 (`51db66d` `has_method("apply_body_morph")` 교훈)]
   - `has_method()`·`call()`·`connect()` 작성 전 대상 파일에서 `func <method_name>(` 실제 시그니처와 인자 개수/타입을 반드시 `grep` 대조해 파일:행번호를 보고할 것!
   - "헤드리스 에러 0건"만으로 PASS 선언 절대 금지 — 호출 사후 상태 assert + Forward+ 실GPU 캡처 `read_file` 육안 대조를 반드시 첨부할 것!
7. [2026-12-04 12:30 트랙별 필수 검문 항목]
   - (#4/#7/#16 여성 마네킹 v3 마감): F1 단발 가발 백페이스 외곽선 파편 제거 & 좌측 귀 위 두피 빈틈 밀폐 · F2 파란 상의 암홀 갈색 내피 돌출 & 앞목 계단 톱니/쇄골 얼룩 정리 · F3 상완 경계 Custom Split Normals DataTransfer 전사 · F4 킥 지지발 운동화 발목 흰 톱니 클리핑 제거 + 6앵글 Forward+ 육안 검수.
   - (#4/#7/#1 Phase 3 본선 바디 파일럿): 구형 `base_fighter.glb` 대체 시 `ModularAvatarAssembler` + `SkeletonProfileHumanoid` + Mixamo 274클립 공유 재생 + 본 회전(>15°)/발 접지/상점 프레이밍 무회귀 실GPU 검수.
   - (#2/#11/감사관 Wave 3.2 `4993c68` 재검증): `main.gd:1432,1447` `apply_body_morph_visuals` 실제 실행 확인(Ch.1 W1 / Ch.2 W2 / Ch.2 W4 / Ch.3 W4 4개 웨이브 실GPU 캡처 구형 부착물 0건) + PVE 보스 2페이즈/적 각성(`main.gd:1772`) `core_aura` 강제 & 플로팅 콜아웃 오리지널 정화 확인.
8. [기존 4대 영구 Gate 유지] `.pck` 캐시 버스팅(`PCK:<sha>` 일치) · 2-월드 RTT 본 회전(>15°)/이동(>=0.38m) · 적대적 퍼징(`X` 단타 60~120ms vs 홀드 >=150ms) · `C-C-C` 막타 종료 & 창작 콤보 0% · `py tools/doc_guardian.py` `EXIT=0`.
```

---

## 6. 변경 이력 (Changelog)

- **`2026-12-04 11:00 KST` (`v1.6` CEO 지시 `1100_P0` 단일 파이터 순수 액션 & PC `15K~45K / 65K` 폴리곤 예산 영구 불변 편입):** `§3.1`·`§4` 및 [doc_guardian.py](../../tools/doc_guardian.py)에 영구 회귀 게이트 편입 — ① 코드(`try_tag_switch_mercenary`, `set_mercenary_squad`)·UI·`site/`·`README.md`·`CANONICAL_MASTER` 문서 전반에서 레거시 경기 중 `F1~F4` 캐릭터 전환/다인 덱 태그매치 재유입 자동 차단(`FORBIDDEN_TAG_SWAP_RESIDUE`), ② PC 네이티브 `Forward+` 캐릭터 예산 권장 `15,000~45,000 tris` / 하드 상한 `MAX_ASSEMBLED_TRIS = 65,000` / 하한 `< 1,500 tris`(기존 `v3.1 ~10,500 tris` 호환) / `15 MB` GLB / `2K` PBR 텍스처 표준 확정 및 구 `14500` 하드캡 재유입 자동 차단(`LEGACY_POLY_CAP_14500`).
- **`2026-12-04 10:20 KST` (`v1.5` CEO 지시 `1012_P1` DC 승인 2갤 `getampedfight` + `lostsaga` 6대 게이트 일일 Stage 0 루핑 & 14편 순환 풀 · 댓글 통합 · Aside DC 헬스체크 편입):** `§1.1`에 **`DC Stage 0 Daily Loop`** (매일 `14:30 KST`, `30 14 * * *`, `IsDaemon=true`, 갤러리당 최대 1일 1글 · `mini/getamped` & `board/getamped` 명시 제외) 정식 편입 및 `§1.2 Step 4` Aside 헬스체크에 `getcomca_personal`의 DC Inside(`getampedfight`) 읽기 전용 점검(`DC_LOGIN_PENDING` 경고 · 자동 로그인/캡차 우회 `0%`) 추가. `§1.3`·`§1.4`·`§3.2`·`§4`에 네이버 외부 카페 `0748` 수동/승인 풀 경계 유지 vs DC 승인 2갤 `1012_P1` 6대 게이트([dc_stage0_daily_loop.py](../../tools/dc_stage0_daily_loop.py)) · `12:00/20:00` 댓글 통합([comment_reply_loop.py](../../tools/comment_reply_loop.py) `--list-targets` 승인 DC 2갤 포함 & `SKIP_IGNORE_TROLL_DC` 어그로 무시) 및 `COMMUNITY_PR_PLAYBOOK.md §2.2` 14편 순환 풀(`POOL_LOW_WATER_ALERT` 잔여 `<= 2편` 보충 경보) 명문화 완료.
- **`2026-12-04 10:05 KST` (`v1.4` CEO 지시 `0955_P0` `'ㅋㅋ'` 비꼼 방지 톤 가드 & DC 겟앰 갤러리 경계 영구 편입):** `§1.1`·`§1.3`·`§1.4`·`§3.2`·`§4` 및 [comment_reply_loop.py](../../tools/comment_reply_loop.py)에 **타인 댓글·의견·정보 답글 `'ㅋㅋ'` 전면 금지 하드 룰(`REJECT_TONE_KK_SARCASM_RISK`)** 영구 명문화(카페/블로그는 담백한 평서문 또는 절제된 `ㅎㅎ`, DC 사전 승인 수동 응대는 `~함`/`~임?`/`~네`/`ㅇㅇ`/`ㄷㄷ`만 허용 · 본인 자조 본문 썰에서만 제한적 예외). `§1.3`에 DC 겟앰프드 3개 실존 갤러리(`getampedfight` 1순위 · `getamped` 미니 2순위 · 본갤 Stage 0 비추천) 경계 및 **CEO DC 로그인 + 사전 승인 수동 게시 전용(자동 DC 게시·캡차/로그인 우회 `0%`)** 원칙 영구 등재 완료.
- **`2026-12-04 09:55 KST` (`v1.3` CEO 지시 `0945_P1` 댓글 루프 & 실전 트래커 동기화):** `§1.1` 영구 정기 스케줄에 **`Comment Reply Loop`** (매일 `12:00` / `20:00 KST`, `0 12,20 * * *`, `IsDaemon=true`) 정식 편입, `§1.4`에 댓글 자동 체크 & 자연 답글 루프 **5대 안전 가드레일**(① 중복 답글 차단 `SKIP_ALREADY_REPLIED` ② 민감·분쟁·모호 댓글 자동 중단 `ESCALATE_TO_CEO` ③ 겟콤카 Stage 0 1줄 검증기 ④ BioForge 블로그 1~2줄 존댓말 검증기 ⑤ 채널별 5건 상한 & CAPTCHA/로그인/계정 혼선 즉시 중단 `LOGIN_REQUIRED`/`WRONG_ACCOUNT`) 명문화, Python stdlib 검증·오케스트레이션 도구 [comment_reply_loop.py](../../tools/comment_reply_loop.py) 신설 및 `§3.2` `#12/#17` 게이트 동기화 완료.
- **`2026-12-04 08:20 KST` (`v1.2` CEO 지시 `0748` 영구 편입):** `05:30` / `18:00 KST` Pre-Flight Hook 절차에 **Step 4 Aside 다중 프로필 읽기 전용 세션 사전 헬스체크**([aside_session_healthcheck.py](../../tools/aside_session_healthcheck.py) — 로그인 시도·CAPTCHA/2FA 우회 `0%`, 만료 시 아침/저녁 리포트 최상단 `세션 만료 알림 (재로그인 1회 필요)` 배너 출력)를 영구 편입. `§1.3` 대외 발행 경계 규격 신설(자체 공식 블로그 `blog.naver.com/bioforgedev` 매일 `08:30 KST` [publish_naver_blog_daily.py](../../tools/publish_naver_blog_daily.py) 5대 게이트 자동발행 허용 vs 타인 운영 외부 카페 AI 신규 창작글 자동발행 `0%` 영구 금지) 및 `§3`·`§4` 가드레일 동기화 완료.
- **`2026-12-04 05:30 KST` (`v1.1` 일일 Hook 로그 누적):** `2026-12-04-0730` 외부 감사 2종(`audit/2026-12-04-0730.json`, `art_audit/2026-12-04-0730-art.json`) 및 Wave 3.2(`4993c68`) 부검 완료. **5번째 영구 차단 규칙(`has_method()` 메서드명 오타 Dead Code 원천 봉쇄 — 실제 시그니처 `grep` + 사후 상태 assert + 실GPU 렌더링 대조 의무)** 을 §2·§4에 편입하고, §5.1 **`2026-12-04 12:30 KST` 개발 사이클 선행 주입 체크리스트**(여성 마네킹 v3 4대 룩뎁 F1~F4 마감 · Phase 3 본선 바디 교체 파일럿 · Wave 3.2 `4993c68` 실GPU 재검증 및 PVE 각성/콜아웃 연쇄 누출 차단) 및 즉시 주입 Copy-Paste 블록 누적.
- **`2026-12-04` (`v1.0` 정본 신설):** 공동대표 `2026-12-03 23:46 KST` P0 총지시서 §1에 따라 `[AX Team]` Pre-Flight Hook 영구 프로토콜 정본 신설. 매일 `05:30 / 18:00 KST` 개발 선행 자동 Hook 4단계 절차, `2026-12-03~04` 대참사 4대 교훈(① `.pck` 캐시 함정 ② 상태 숫자 QA 맹점 vs 3D 본 이동량/2클라 RTT 실렌더 ③ 인간 연타·`X` 단타 미검증 ④ `C-C-C` 13연타 무한루프·커맨드 느슨 매칭) 영구 차단 규칙, 부서별 Pre-Flight 관문, 매 개발 워커 브리프 최상단 주입 표준 템플릿 확정 및 [DOCS_REGISTRY.md](../DOCS_REGISTRY.md) §7 `CANONICAL_MASTER` 등재 완료.
