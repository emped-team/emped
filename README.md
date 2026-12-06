<div align="center">

# HeroCraft (by BioForge) — 3D Action Arena

**Windows PC 네이티브 (`Forward+` / D3D12) · PVE 2.5× 거대 보스 레이드 · 무한의 탑 로그라이트 · 단일 커스텀 파이터 3D 난투 액션**  
*(3-체형 × 모듈러 아바타 v3 × 공용 무기 · 마우스 0% `Z·X·C·V` 순수 액션 · 모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종))*

[![GitHub Repo](https://img.shields.io/badge/GitHub-emped--team%2Femped-181717?logo=github)](https://github.com/emped-team/emped)
![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)
![Forward+ & WebGL2](https://img.shields.io/badge/Forward%2B%20%26%20WebGL2-25%20Custom%20Shaders-00ADD8)
![Multiplayer](https://img.shields.io/badge/Multiplayer-4P%20WebSocket%20Relay-F97316)
![Fair Play](https://img.shields.io/badge/PVP-1.0x%20Fair%20Play-22C55E)
![QA Suites](https://img.shields.io/badge/Headless%20QA-9%20Suites%20PASS-A855F7)

🌐 **[공식 PC/스튜디오 허브 (GitHub Pages)](https://emped-team.github.io/emped/)** &nbsp;|&nbsp; 🏢 **[모듈형 병렬 스튜디오 지휘판 (12 Modules)](https://emped-team.github.io/emped/studio/)** &nbsp;|&nbsp; 💻 **[Windows x64 최신 빌드](https://github.com/emped-team/emped/releases/latest)** &nbsp;|&nbsp; 📚 **[공식 위키 · 기획 허브](./docs/wiki/INDEX.md)**

</div>

---

## 🚀 Sprint 40 핵심 업그레이드 (Pure Mercenary & Combat Overhaul)

- **단일 커스텀 파이터 체제 (Single-Fighter Pure Action):** 로비·마이룸에서 내 단일 파이터(**3-체형 + 모듈러 아바타 v3 + 공용 무기**)를 완성 세팅하고, 인게임에서는 오직 `Z·X·C·V` + 이동/점프/대시/가드 순수 액션에 집중합니다 *(경기 중 `F1~F4` 태그·캐릭터 교체 기능 영구 폐지)*. `#03 성좌 중력 해머`와 `#19 카이도우` 모델·실루엣을 완전 분리했고, [`ULTRA_SYNC_CHARACTER_PIPELINE.md`](./docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md) PC 네이티브(`15,000~45,000 tris`, 하드 상한 `65,000`) 및 [`VRoid 외부 3D 파일럿 설계서`](./docs/VROID_EXTERNAL_3D_PILOT_DESIGN.md)를 확정했습니다.
- **키난타 프리즈 P0 버그 근절 (`1,425프레임` 퍼즈 `0에러`):** `42ms` Chord 디바운스(`XC_CHORD_DEBOUNCE`), 빈 `_active_move` 진입 가드, 7종 상태머신 워치독, 히트스톱 `0.24s` 상한, `BladeTrail3D` 링버퍼 클램프로 키 연타 멈춤을 완전히 제거했습니다 ([`verify_key_mash_stability.gd`](./tests/verify_key_mash_stability.gd)).
- **공방 호흡 · `Z` 수동 락온 · 피격 1회 각성:** `HP 100` 기준 평타 `1.5~3` · 기술 `4~6.5` · 필살 `12`(`10.5~14`) 압축, 이동속도 `-24%`(`BASE_SPEED 5.5`), 5타/`2.1s` IPS 강제 다운(무콤 차단), 오토에임 제거 & `Z` 수동 3D 락온 레티클, 피격·가드 중심 라운드당 1회 각성 제한을 적용했습니다 ([`COMBAT_BALANCE_AND_STABILITY_SPEC.md`](./docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md)).
- **`+40%` 광활 아레나 & `2.5×` 거대 보스 레이드 (`25 shaders`):** 천공 콜로세움·네온 타워 옥상 면적을 `+40%` 확장하고, 4대 PVE 보스 `2.5×` 거대화 및 장판 텔레그래프(`vfx_pve_telegraph.gdshader` 포함 **25종** 커스텀 셰이더) 카운터 브레이크를 도입했습니다.
- **헤드리스 QA PASS & 모듈형 병렬 스튜디오:** 자동화 헤드리스 QA 스위트 전수 검증 및 **모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종)** 실시간 지휘판([`/studio/`](https://emped-team.github.io/emped/studio/))을 가동합니다 — 독립 모듈별 배타적 파일 소유권을 바탕으로 고정 부서/트랙 수에 묶이지 않고 병렬 워커를 탄력적으로 확장합니다.

---

## 📸 인게임 스크린샷 갤러리 (Studio Forward+ 실사 캡처)

<div align="center">
  <img src="./docs/images/roster_19_heroes.png" alt="EMPED 전 19종 크로스오버 스튜디오 로스터 갤러리" width="100%" /><br />
  <sub><b>전 19종 크로스오버 플레이어블 로스터 실사 보드</b> — 탈-마네킹 리스컬핑 인체(7,480 tris · 53본) · 19종 전용 얼굴 · 18종 3D 무기/투구 `.glb`</sub>
</div>

<br />

<div align="center">
  <img src="./docs/images/arenas_awakenings_showcase.png" alt="2대 아레나, 로비 3D 포디움, 6대 간판 각성 변신 쇼케이스" width="100%" /><br />
  <sub><b>2대 전장(천공 콜로세움 · 네온 타워 옥상) · 로비 3D 포디움 · 6대 간판 각성 변신</b> (구미 차크라 모드 · 완전체 스사노오 · 카이도우 1·2단 · 기어 5 니카 · 폭풍용 리 신)</sub>
</div>

<br />

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/arena_sky_colosseum.png" alt="천공 콜로세움 1:1 실전 대전" width="100%" /><br />
      <b>천공 콜로세움 (`SKY_ARENA`) · 바람 깃발 실전 대전</b><br />
      <sub>절차적 천공 깃발 셰이더(`arena_banner_wind.gdshader`) · 루피 vs 조로 3D 스미어 교전</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/arena_rooftop_ring.png" alt="네온 타워 옥상 사이버펑크 야경 대전" width="100%" /><br />
      <b>네온 타워 옥상 (`ROOFTOP_RING`) · 사이버펑크 대전</b><br />
      <sub>사이버펑크 스카이라인 · 습윤 반사 헬리패드 · 사이버 블레이드 vs 야스오 결투</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/lobby_showcase.png" alt="대전 로비 & 내 정보 3D 포디움" width="100%" /><br />
      <b>아케이드 대전 로비 · 3D 포디움 & +0→+10 강화</b><br />
      <sub>시네마틱 3점 스튜디오 라이팅 포디움 · 4대 스토리 챕터/무한의 탑 · 19종 3D 턴어라운드</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/waiting_room_2v2.png" alt="겟앰프드식 3D 포디움 대기방 2:2 팀전" width="100%" /><br />
      <b>겟앰프드식 3D 포디움 대기방 (2:2 BLUE vs RED)</b><br />
      <sub>4인 360° 3D 포디움 · 무VPN 4자리 방코드 · READY/팀/채팅 동기화 · 인룸 장비 교체</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/awakening_susanoo.png" alt="반투명 영체 완전체 스사노오 무신 리깅" width="100%" /><br />
      <b>만화경 이타치 [Q] 완전체 스사노오 무신 각성</b><br />
      <sub>반투명 영체 외갑·내부 갈비뼈/이타치 파일럿 · 토츠카 불꽃 대검 · 야타의 거울</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/combat_kaido_dragon.png" alt="카이도우 완전 청룡 용폼 각성 전투" width="100%" /><br />
      <b>백수 카이도우 1단계 완전 청룡 & 2단계 인수형 진화</b><br />
      <sub>다관절 청룡 + 호무라구모 셰이더 · [Q] 재입력 시 2단계 흑요석 비늘 인수형 각성</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/awakening_kurama.png" alt="나루토 구미 차크라 모드 9미 각성" width="100%" /><br />
      <b>나루토 [Q] 구미 차크라 모드 · 9꼬리 & 구도옥 각성</b><br />
      <sub>27노드 다관절 꼬리 + 구미 차크라 셰이더 · 각성 전용 12.5m 미수옥 브레스</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/arenas_awakenings_showcase.png" alt="기어 5 태양신 니카 및 폭풍용 리 신 각성 포함 6대 각성" width="100%" /><br />
      <b>기어 5 태양신 니카 · 폭풍용 리 신 · 카이도우 인수형</b><br />
      <sub>니카 백발/하고로모 구름 날개옷 · 폭풍용 아오신 번개 후광 · 20종 원작 각성 풀 스펙</sub>
    </td>
  </tr>
</table>

---

## 🏛️ EMPED 핵심 5대 기둥 (PVE 중심 + 공정 PVP)

### 1. 🐉 PVE 엔드게임: 4대 스토리 챌린지 · 무한의 탑 · 보스 레이드
혼자서도, 온라인 협동으로도 매일 성장하며 도전하는 **4대 PVE 콘텐츠**가 게임의 본편을 이룹니다.

- **4대 스토리 챌린지 챕터 (총 16 웨이브 · 4-Wave Boss Raid)**:
  | 챕터 ID | 챕터명 | 전장 | 핵심 적 & Wave 4 최종 보스 |
  | :--- | :--- | :---: | :--- |
  | `ch1_pirate_raid` | **Ch.1 해적단 소탕** | 천공 콜로세움 | 견습 해적 → 조로·로우 → 아카이누·아오키지 → **`[BOSS]` 사황 샹크스** |
  | `ch2_kaido_descent` | **Ch.2 사황 카이도우 강림** | 천공 콜로세움 | 백수 선봉대 → 최악의 세대 → 마그마·중력 → **`[BOSS]` 백수 카이도우** (`kaido_dragon`) |
  | `ch3_akatsuki_susanoo` | **Ch.3 아카츠키 & 스사노오** | 천공 콜로세움 | 사스케·나루토 → 제드 → 윤회안 페인 → **`[BOSS]` 만화경 이타치** (`susanoo`) |
  | `ch4_lol_rift` | **Ch.4 롤 전설 스킨 차원 균열** | 네온 타워 옥상 | 야스오·럭스 → 제드·리 신 → 초월 수호대 → **`[BOSS]` 어둠의 인도자 야스오 & 리 신** |
- **보스 레이드 전투 메커니즘 (`PveManager`)**:
  - **바닥 장판 텔레그래프**: `circle` · `ring` · `line` · `cone` 예고 장판 충전 중 강공격/필살기 적중 시 **그로기 피해 `1.35x`** 및 시전 **즉시 캔슬(Interrupt)**.
  - **그로기(Stagger) 브레이크**: 스태거 게이지가 가득 차면 **4.5초 무방비 폭딜 타임 (`받는 피해 1.65x`)** 발동.
  - **HP 50% 페이즈 2 각성**: 보스 HP 50% 이하 진입 시 `1.4s` 무적 전환과 함께 원작 전용 폼(`kaido_dragon`, `susanoo`, `lol_ascended`, `haki_emperor`)으로 각성하며 공격력 상승·장판 패턴 해금.
  - **1~4인 파티 스케일링**: 솔로(1P)부터 4P 풀파티까지 인원수에 맞춰 보스 HP·스태거·적 공격력을 자동 보정.
- **무한의 탑 (Endless Tower · 로그라이트 3택1 버프 카드 18종)**:
  - 동적 층 스케일링 + **엘리트 층(`3의 배수`)** + **보스 층(`5의 배수`)** + 전장 변칙 룰(`저중력 공중전`, `과충전 차크라`, `번지 위험 지대`, `광란의 투기장`).
  - 웨이브·층 클리어마다 화력/차크라/각성/생존/유틸 카테고리의 **18종 로그라이트 버프 카드 중 3택1 선택** (`1`/`2`/`3` 키 즉시 선택 지원).
- **S / A / B / C 클리어 랭크 평가 & 보상**:
  - 클리어 타임 · 피격 관리 · 최대 콤보 · 격파 기여 4대 지표 합산 점수(`S 820+ / A 640+ / B 440+ / C ~439`)로 랭크를 판정하고, 등급에 따라 골드·강화석·보스 코어·경험치 보상 및 무한의 탑 최초 5층 마일스톤 보상(크리스탈 +25 · 보스 코어 +1)을 지급합니다.

### 2. ⚒️ 파괴 없는 +0→+10 천장 강화 · 일일 미션 4종 · PVP 1.0x 공정 평준화
- **노-스트레스 +0 → +10 천장 강화 (`ProgressionManager`)**:
  - **장비 파괴 · 단계 하락 영구 금지!** 강화 실패 시에도 **장인의 기운(Pity 0%~100%)**이 확정 누적되어, 100% 도달 시 다음 강화는 **확률 무관 100% 확정 돌파**합니다.
  - **PVE 성장 체감 & 마일스톤 오라**: 강화 단계에 따라 PVE 전용 **ATK `1.00x→1.50x` / DEF `1.00x→1.35x` / HP `1.00x→1.45x` / MP `1.00x→1.30x`** 보너스가 적용되며, **`+5` 에테르 공명(Tier 1)** · **`+7` 패왕 폭풍(Tier 2)** · **`+10` 신화 초월(Tier 3)** 달성 시 전용 오라와 PVE 패시브가 해금됩니다.
- **일반 PVP 자동 1.0x 공정 평준화 (`Fair Play Protocol`)**:
  - 일반 대전(`1:1 듀얼`, `4인 난투`, `2:2 팀전`) 진입 시 강화 스탯 및 패시브가 **자동으로 `1.00x` 공정 평준화**되어 과금·파밍 격차 없는 실력 기반 승부를 보장합니다 *(친선/자유방 옵션 ON 시 예외 허용, 코스메틱 오라 표시는 유지)*.
- **4대 재화 & 무과금 19종 100% 해금**:
  - **골드(GM)** · **강화석(에테르 샤드)** · **보스 코어** · **크리스탈(코스메틱 전용)** 체계로 확률형 가챠와 P2W 유료 스탯 판매를 원천 배제했습니다. 스타터 4종 외 15종(총 19종) 모두 GM으로 해금 가능하며, 연습장에서는 전 로스터를 자유롭게 시연할 수 있습니다.
- **일일 미션 4종 · 영구 업적 · 웹/PC 영구 저장**:
  - 매일 자동 초기화되는 **일일 미션 4종**(`PVE 전장 돌파`, `공정한 아레나 승부`, `강적 토벌 & 등반`, `장비 단련의 시간`)과 **6대 영구 업적** 제공.
  - **`user://emped_profile.json`** 세이브 포맷으로 **WebGL2 브라우저(`IndexedDB`/IDBFS)**와 **Windows Desktop(`%APPDATA%/Godot/app_userdata/EMPED/`)** 모두에서 진행 데이터를 영구 보존합니다.

### 3. ⚔️ 마우스 0% 순수 아케이드 단일 파이터 전투 시스템
- **단일 커스텀 파이터 & 5대 스탯 실전 반영:** 레거시 기본 스타일 및 경기 중 태그 교체를 완전히 폐지하고, 로비·마이룸에서 선택한 단일 파이터(3-체형 · 모듈러 아바타 v3 · 공용 무기)가 `STR · TEC · SPD · JMP · DEF` 스탯·평타·무기·각성을 완결 보유한 채 순수 1인 액션으로 승부합니다 *(연타·바운드·공중 연장 전체에 IPS 무한콤보 방지 적용)*.
- **HP 100 공방 호흡 & 약/강 공격:** `HP 100` 기준 평타 `1.5~3` · 강타/기술 `4~6.5` · 필살기 `10.5~14`(중심 `12`), `BASE_SPEED 5.5`(-24% 템포 여유). `C` 다단 연타 · `X` 띄우기 · `X` 홀드 **차지 가드 브레이크(디꾹)** · `C→X` 시그니처 런처.
- **오토에임 제거 & `Z` 수동 3D 락온 레티클:**
  - 일반·대시·공중기의 패시브 오토에임을 전면 제거하고, `Z` 홀드 시에만 3D 시안-골드 락온 레티클이 켜져 `Z+C` / `Z+X` / `Z+XC` 수동 예측샷을 구사합니다 *(대시 `D+XC` · 공중 `V+XC` 지원)*.
  - `X+C`/`Z+XC` **`42ms` Chord 디바운스** + 7종 상태머신 워치독으로 키난타 프리즈 및 MP 이중 차감을 근절했습니다.
  - 텔레포트 조준기 절벽 안전 클램프, 투사체·장판 역방향 가드, 허공 낙법 차단, **5타/`2.1s` IPS 강제 다운 + 다운 1타(OTG) 제한**을 적용했습니다.
- **공방 & 기동:** `X+C` 전방 180° 가드 및 피격 직후 `C`/`X` **무적 가드 반격**, `F` 가드 무시 근접 잡기, `V`/`Space` 점프 & 기상 **낙법(Ukemi)**, 번지 링아웃 & 필드 아이템(파워 배트·폭탄).
- **`[Q]` 피격·가드 충전 각성 (라운드당 1회):** 비가드 피격·가드 방어로 게이지를 충전해 라운드당 1회 각성 변신(카이도우는 `[Q]` 재입력 시 1단 청룡 → 2단 인수형 연쇄 변신 지원, 본부 연습모드는 무제한).

### 4. 🌐 온라인 4P 멀티플레이 (`WebSocket Relay`)
- **무VPN 4자리 방코드 & 초대 링크**: Node.js 18+ 제로 디펜던시 릴레이(`wss://emped-relay.onrender.com` / 로컬 `relay_server/server.mjs`)를 통해 브라우저·Windows PC 간 크로스 접속과 `?room=ABCD` 초대 링크를 지원합니다.
- **실시간 공개 방 목록**: `GET /rooms` 및 WebSocket `list_rooms`로 현재 열린 방의 제목·모드·인원(`1/4`)·진행 상태를 실시간 조회하고 필터링·새로고침할 수 있습니다.
- **대기방 3D 포디움 동기화**: 실시간 채팅 & 빠른 매크로, `READY` 상태 토글, `RED`/`BLUE` 팀 선택, 인룸 장비/스타일 교체(`loadout`), 방장 설정 변경(`room_update`).
- **방장 자동 위임 (`Host Migration`)**: 방장이 이탈해도 방을 닫지 않고 다음 참가자에게 방장 권한을 자동 승계합니다.
- **실시간 `Ping RTT` 측정**: 2초 간격 `ping`/`pong`으로 왕복 지연시간(`PING ms`)을 대기방과 인게임 HUD 상단에 실시간 표기합니다.

### 5. 🎨 비주얼 & 🔊 오디오 파이프라인
- **탈-마네킹 리스컬핑 유기체 3D 캐릭터 (`7,480 tris`) & 89클립 모션**: 기존 로봇 마네킹을 단일 매니폴드 소년만화 V-테이퍼 인체로 리스컬핑한 [`base_fighter.glb`](./assets/models/base_fighter.glb) (`4,312` verts / `7,480` tris, `Skeleton3D` **53본**, 연속 래핑 UV 및 100% 외향 노말 정합)에 내장 **46클립** + UAL2 **43클립** = 총 **89클립** 액션을 100% 호환합니다.
- **전 19종 1:1 전용 얼굴(`20`장) · 18종 베벨 조각 3D 무기 `.glb` · `BladeTrail3D`**:
  - [`assets/textures/char/face_*.png`](./assets/textures/char/) (`512×512` RGBA, 전 19종 캐릭터 1:1 맞춤 안면·흉터·동술 + 공용 폴백 1장 = **20장**) 및 [`assets/models/weapons/*.glb`](./assets/models/weapons/) (**18종** 베벨·조각 3D 무기/모자/가면 `.glb`, [`FULL_19_ROSTER_ASSET_SPEC.md`](./docs/FULL_19_ROSTER_ASSET_SPEC.md) 참조).
  - **`BladeTrail3D`** ([`scripts/vfx_blade_trail.gd`](./scripts/vfx_blade_trail.gd)): 양손·무기 끝단 궤적을 실시간 리본 메쉬로 그리는 3D 검기 스미어 시스템 적용.
  - **2대 광활 아레나(`+40%` 확장) & 로비 3D 포디움 시네마틱**: **천공 콜로세움**(`SKY_ARENA`) 절차적 바람 깃발 셰이더(`arena_banner_wind.gdshader`), **네온 타워 옥상**(`ROOFTOP_RING`) 사이버펑크 고층 빌딩 스카이라인·습윤 반사 헬리패드·네온 링, 로비 3D 포디움 스튜디오 3점 라이팅.
- **PC `Forward+` / WebGL2 (`gl_compatibility`) 듀얼 파이프라인 · 25종 커스텀 셰이더**:
  - **데스크톱 (`Forward+` / Windows D3D12)**: 4x MSAA(`msaa_3d=2`), 4096px 고해상도 소프트 섀도우(`soft_shadow_filter_quality=3`) 지원.
  - **웹 (`gl_compatibility` / WebGL2)**: 1024px 경량 섀도우(`soft_shadow_filter_quality.web=0`) · 셰이더/라이트 최적화로 브라우저 60fps 대응.
  - `shaders/*.gdshader` **25종**: 셀 툰/아웃라인(`toon_character`, `toon_outline`, `emped_toon_cel`), 각성/원소 전용(`rig_toon_scales`, `rig_toon_aura`, `emped_susanoo_spirit`, `emped_homuragumo`, `emped_kurama_chakra`, `emped_chakra_core`, `emped_flame_blade`, `emped_dome_shield`, `emped_black_lightning`, `emped_obsidian_lava`), 전투 VFX(`vfx_slash`, `vfx_element`, `vfx_ground_decal`, `vfx_haki_lightning`, `vfx_impact_frame`, `vfx_cel_smoke`, `vfx_starburst`, `vfx_pve_telegraph`), 아레나(`arena_stone_floor`, `arena_sky_clouds`, `arena_pillar_stone`, `arena_banner_wind`).
- **CC0 1.0 오디오 에셋 13종 (`assets/audio/`)**:
  - **BGM 4트랙** (`lobby.ogg`, `battle.ogg`, `awakening.ogg`, `victory.ogg`): `BgmManager` 듀얼 플레이어 크로스페이드 & WebGL2 첫 사용자 입력 자동 오디오 언락.
  - **전투 SFX 9종** (`hit_light`, `hit_light_alt`, `hit_heavy`, `guard`, `guard_break`, `slash`, `awakening`, `ko`, `ko_gong`): `SfxHelper` 12채널 풀링 + 보조 사운드 절차적 신스 폴백.

---

## ⚔️ 단일 커스텀 파이터 체제 (Single-Fighter Pure Action)

HeroCraft는 레거시 기본 스타일 이중 구조와 경기 중 태그 교체 시스템을 영구 폐지하고 **단일 커스텀 파이터 체제**로 일원화했습니다.

| 세팅 단계 | 구성 요소 | 전투 특징 |
| :---: | :--- | :--- |
| **로비 · 마이룸** | **3-체형(날렵이·평범이·뚱이) + 모듈러 아바타 v3 + 공용 무기** | 경기 진입 전 단일 파이터를 자유롭게 커스텀 세팅하고, 인게임에서는 오직 **`Z·X·C·V` + 방향키** 순수 액션과 저스트/대시/점프 캔슬 콤보에 집중 *(IPS 무콤 카운터 & `VV` 능동 탈출 적용)* |

---

## 🎭 파이터 프리셋 & 크로스오버 연구실 로스터 (19종)

> **무과금 100% 해금**: 스타터 **4종**(`에이스`, `사이버 블레이드`, `#03 성좌 중력 해머`, `조로`)은 기본 무료 지급되며, 나머지 15종도 플레이로 모은 **골드(GM)**로 전부 해금할 수 있습니다. 로비 **내 정보 / 마이룸**, 대기방 **파이터 로드아웃**에서 단일 파이터와 무기를 자유롭게 세팅합니다. *(★ = Flagship 심화 콤보 튜닝)*

### ⚡ 오리지널 (Original) — 2종 *(외부 공개 Green Zone 우선 라인업)*

| 슬롯/코드 | 이름 (리디자인) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC` · `D/V+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `#02` | **사이버 블레이드** ★스타터 | 사이버 대거 2연사 / 크로스 레이저 / 사이버 검기 참격 / 팬텀 일섬 | 오버드라이브 각성 |
| `#03` | **성좌 중력 해머** (`#19 카이도우` 완전 분리) ★스타터 | 조준 중력장 인력 / 그라비티 스매시(가브) / 중력 메테오 | 성좌 중력 각성 |

### 🏴‍☠️ 원피스 (One Piece) — 9종

| 태그 | 이름 (캐릭터) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC` · `D/V+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `OP` | **이글 화염 주먹** (에이스) ★스타터 | 화권 / 조준 염계 화주 / 대염계·염제 / 이럽션 브레이크 | 대염제 각성 |
| `OP` | **삼도류 귀기검** (조로) ★스타터 | 108번뇌봉 / 조준 용권 회오리 / 오의·삼천세계 / 아수라 일무은 | 아수라 삼도류 각성 |
| `OP` | **고무 해적 주먹** (루피) ★Flagship | 8m 피스톨 / 쌍팔 바주카 / 제트 개틀링 / 기어2 제트 라이플 | **기어 5 · 태양신 니카** |
| `OP` | **마그마그** (아카이누) | 명구 / 대분화(가드브레이크) / 유성화산 / 견교홍련 돌진 | 마그마 대분화 각성 |
| `OP` | **얼음얼음** (아오키지) | 파르티잔 5연창 / 아이스 타임(빙결) / 아이스 에이지 | 절대영도 빙하 각성 |
| `OP` | **번쩍번쩍** (키자루) | 야타의 거울(배후 워프) / 천총운검 / 야사카니의 곡옥 | 팔척경 광속 각성 |
| `OP` | **수술수술** (트라팔가 로우) | ROOM 샴블즈(배후 워프) / 라디오 나이프 / ROOM·감마 나이프 | K-ROOM 각성 |
| `OP` | **패왕색** (샹크스) | 패기 섬광참 / 패왕색 위압(흑적 번개) / 신피(카무사리) | 패왕색 극의 각성 |
| `OP` | **백수 카이도우 (팔재계)** ★Flagship | 보로브레스 / 괴풍 / 강삼제·라그나로크 / 용권괴풍 / 화룡대거 | **1단 완전 청룡 → 2단 청룡 인수형** |

### 🍥 나루토 (Naruto) — 4종

| 태그 | 이름 (캐릭터) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC` · `D/V+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `NR` | **치도리 뇌전 수갑** (사스케) | 비뢰신 배후 이동 / 치도리·뇌절 관통 / 기린 낙뢰 | **주인 2단계 · 흑치도리** |
| `NR` | **나선환 두루마리** (나루토) ★Flagship | 그림자 분신 2체 협공 / 나선환 돌진 / 풍둔 나선수리검 | **구미 차크라 모드 (9꼬리 · 미수옥)** |
| `NR` | **만화경** (우치하 이타치) ★Flagship | 호화구 / 아마테라스(흑염) / 스사노오·토츠카의 검 | **만화경 · 완전체 스사노오** |
| `NR` | **윤회안** (페인 천도) | 만상천인(인력) / 신라천정(전방위 폭풍) / 지폭천성 | **윤회안 육도 각성** |

### ⚔️ 리그 오브 레전드 (LoL) — 4종

| 태그 | 이름 (챔피언) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC` · `D/V+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `LoL` | **질풍검** (야스오) ★Flagship | 강철 폭풍 Q3(에어본) / 질풍검 관통 / 최후의 숨결(R 블링크) | **어둠의 인도자 야스오** |
| `LoL` | **용의 분노** (리 신) | 음파·공명의 일격(추격킥) / 폭풍 강타 / 용의 분노(링아웃 킥) | **폭풍용 리 신** |
| `LoL` | **그림자** (제드) | 예리한 표창 3연발 / 그림자 베기 / 죽음의 표식(배후 워프) | **은하계 학살자 제드** |
| `LoL` | **최후의 섬광** (럭스) | 빛의 속박(고정) / 광휘의 특이점 / 최후의 섬광(14m 레이저) | **우주 · 원소술사 럭스** |

---

## 🎮 조작법 요약

| 입력 키 | 동작 |
| :--- | :--- |
| `WASD` / `방향키` | 8방향 이동 (같은 방향 2연타 또는 `Shift` 유지 시 대시) |
| `C` | 약공격 다단 콤보 · 추격(`Chase`) · 대시(`D+C`) · 공중(`V+C`) · 아이템 줍기 |
| `X` | 강공격 · 경직 + 띄우기 · `C→X` 파생 런처 (`X` 홀드 시 **차지 가드 브레이크**) |
| `Z` (유지) | 수동 3D 락온 레티클 활성화 · `Z+C` / `Z+X` / `Z+XC` 용병 필살기 |
| `D+XC` / `V+XC` | 대시 필살기 / 공중 급강하 필살기 |
| `X+C` (동시) | 전방 180° 가드 (피격 직전 방어 성공 시 `C`/`X`로 **무적 가드 반격**) |
| `V` / `Space` | 점프 · 기상 **우케미(Ukemi) 낙법** (지상 착지 검증 적용) |
| `F` | 가드 무시 근접 잡기 & 던지기 |
| `Q` | 피격·가드 게이지 100% 달성 시 **각성 변신** (라운드당 1회 · 카이도우 2단계 진화) |
| `1` / `2` / `3` | PVE 무한의 탑 3택1 로그라이트 버프 선택 모달 카드 선택 |
| `Tab` / `H` | 인게임 기술표 미니 시트 접기·펼치기 |
| `Esc` / `R` | 로비·대기방 메뉴 열기·닫기(`Esc`) / 즉시 재경기(`R`) |

---

## 🛠 로컬 실행 · QA 테스트 (9종) · 빌드 가이드

### 1. Windows 로컬 실행
> PC 데스크톱은 기본 `Forward+`(D3D12 · MSAA 4x · 4096px 섀도우)로 동작하며, 저사양/웹 호환 검증 시 `--rendering-method gl_compatibility` 옵션을 사용할 수 있습니다.

```powershell
# 저장소 루트(emped/)에서 Godot 4.7.2로 실행 (Forward+ 기본 / WebGL2 호환 선택)
Godot_v4.7.2-stable_win64.exe --path .
Godot_v4.7.2-stable_win64.exe --rendering-method gl_compatibility --path .
```

### 2. 헤드리스 자동화 QA 스위트 (총 9종 · `9/9 PASS`)

```powershell
$GODOT = "Godot_v4.7.2-stable_win64_console.exe"

& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/compile_shaders.gd           # 1. WebGL2 커스텀 셰이더 25종 컴파일·유니폼 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_rig_and_basics.gd      # 2. 53본·89클립·18무기·19얼굴·각성폼·기본기 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_combat.gd              # 3. 전투 FSM · IPS/Z락온/가드/낙법/번지 · Fair Play 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_key_mash_stability.gd  # 4. 19종 용병 1,425프레임 키난타 퍼즈 · 워치독 복구 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/test_ui_layout.gd             # 5. 6해상도 x 10화면(60화면) UI 레이아웃 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_pve.gd                 # 6. 2.5x 거대 보스 · 장판/그로기/페이즈2 · 무한의 탑 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_progression.gd         # 7. 4대 재화 · +0->+10 천장 강화 · Fair Play · 저장 검증
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_performance.gd         # 8. 4P FFA·각성 스파이크·6.8ms/60fps 성능 회귀 가드

# 9. 멀티플레이 릴레이 E2E (로컬 Node 릴레이 서버 구동 후 실행)
node relay_server/server.mjs
& $GODOT --headless --rendering-method gl_compatibility --path . -s tests/verify_multiplayer.gd         # 공개 방 목록 · 채팅/READY/팀 · 방장 위임 · Ping RTT
```

| # | 테스트 파일 | 검증 대상 |
| :-: | :--- | :--- |
| 1 | [`tests/compile_shaders.gd`](./tests/compile_shaders.gd) | `shaders/*.gdshader` **25종** WebGL2 컴파일 및 유니폼 바인딩 |
| 2 | [`tests/verify_rig_and_basics.gd`](./tests/verify_rig_and_basics.gd) | 리스컬핑 53본 릭 · 89클립 · 19얼굴 · 18무기 · 각성 폼 · 기본기/VFX |
| 3 | [`tests/verify_combat.gd`](./tests/verify_combat.gd) | 14슬롯 전투, IPS/Z락온/피격각성/가드/낙법/텔레포트/번지, Fair Play 계약 |
| 4 | [`tests/verify_key_mash_stability.gd`](./tests/verify_key_mash_stability.gd) | **19종 용병 1,425프레임 키난타 퍼즈 스트레스** · NaN/히트스톱 차단 · 워치독 복구 |
| 5 | [`tests/test_ui_layout.gd`](./tests/test_ui_layout.gd) | 16:9 · 울트라와이드 · 4:3 해상도별 HUD/로비/챌린지/대기방/마이룸/PVE 모달 배치 |
| 6 | [`tests/verify_pve.gd`](./tests/verify_pve.gd) | 4대 스토리 챕터, 2.5× 보스 그로기/페이즈2/텔레그래프, 무한의 탑, 18종 버프, 랭크 |
| 7 | [`tests/verify_progression.gd`](./tests/verify_progression.gd) | 4대 재화, +0→+10 무파괴 천장 강화, PVP 1.0x Fair Play 분리, 일일 미션 4종·업적, 저장 |
| 8 | [`tests/verify_performance.gd`](./tests/verify_performance.gd) | 4P FFA·스사노오/카이도우 각성 빌드 스파이크, 60프레임 avg/p95/max(ms), SubViewport·라이트 회귀 가드 |
| 9 | [`tests/verify_multiplayer.gd`](./tests/verify_multiplayer.gd) | 4자리 방코드, `GET /rooms` 공개 목록, 채팅/READY/팀/로드아웃, 방장 위임, Ping RTT |

### 3. Web & Windows Desktop 릴리즈 익스포트

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" "build/web/index.html"
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/windows/EMPED.exe"
```

---

## 📖 공식 문서 허브 (Documentation Hub)

| 분류 | 폴더 / 대표 문서 | 주요 내용 |
| :--- | :--- | :--- |
| **스튜디오 오피스 · 브랜드** | [`site/index.html`](./site/index.html) · [모듈형 병렬 스튜디오 지휘판](https://emped-team.github.io/emped/studio/) | 모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종) 실시간 지휘판 · 12-도메인 모듈 맵 · 시간·병목 프로파일러 · 조작법 |
| **전투 밸런스 · 안정성** | [`docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md`](./docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md) · [`docs/GETAMPED_COMBAT_AUDIT.md`](./docs/GETAMPED_COMBAT_AUDIT.md) | 키난타 P0 근절·워치독, HP 100 호흡·템포, IPS 무콤 차단, Z 수동 락온, 피격 1회 각성 |
| **외부 3D · VRoid 파일럿** | [`docs/VROID_EXTERNAL_3D_PILOT_DESIGN.md`](./docs/VROID_EXTERNAL_3D_PILOT_DESIGN.md) | VRoid `.vrm`/`.glb` + 89클립 리타게팅 · WebGL2 예산 · 오리지널 IP 파일럿 파이프라인 |
| **홍보 · 브레인스토밍** | [`docs/marketing/COMMUNITY_PR_PLAYBOOK.md`](./docs/marketing/COMMUNITY_PR_PLAYBOOK.md) · [`docs/IDEA_INBOX_AND_BRAINSTORM.md`](./docs/IDEA_INBOX_AND_BRAINSTORM.md) | 겟콤카/로사카페 개발일지·릴스 5편·IP 안전 Green Zone · 오리지널 신캐 10종 인큐베이터 |
| **PVE 마스터 기획** | [`docs/pve/`](./docs/pve/) · [`PVE_MASTER_DESIGN.md`](./docs/pve/PVE_MASTER_DESIGN.md) | 4대 스토리 챕터, 2.5× 거대 보스 레이드(그로기/장판/페이즈2), 무한의 탑, 18종 버프, 랭크 |
| **경제 · 강화 · BM** | [`docs/economy/`](./docs/economy/) · [`REWARD_UPGRADE_BM_DESIGN.md`](./docs/economy/REWARD_UPGRADE_BM_DESIGN.md) | 4대 재화, +0→+10 무파괴 천장 강화, PVP Fair Play, 일일 미션 4종, 무과금 19종 해금 |
| **캐릭터 무브셋 바이블** | [`docs/character_bible/`](./docs/character_bible/) · [`00_MASTER_MOVESET_MATRIX.md`](./docs/character_bible/00_MASTER_MOVESET_MATRIX.md) | 19종 통합 매트릭스 + [원피스](./docs/character_bible/01_onepiece_bible.md) · [나루토](./docs/character_bible/02_naruto_bible.md) · [LoL·클래식](./docs/character_bible/03_lol_classic_bible.md) · [재미 아이디어 Top 10](./docs/character_bible/04_FUN_IDEAS_BACKLOG.md) |
| **개발 · 기획 위키** | [`docs/wiki/`](./docs/wiki/) · [`INDEX.md`](./docs/wiki/INDEX.md) | 겟앰프드·로스트사가·원피스·나루토·LoL 전투 메커니즘 & 에픽 기술표 위키 01~07 |
| **코어 스펙 & 에셋** | [`GAME.md`](./GAME.md) · [`docs/FULL_19_ROSTER_ASSET_SPEC.md`](./docs/FULL_19_ROSTER_ASSET_SPEC.md) · [`docs/CROSSOVER_ROSTER_BIBLE.md`](./docs/CROSSOVER_ROSTER_BIBLE.md) | 결정론적 전투 규격, [리스컬핑 53본/89클립·18무기·19얼굴](./docs/FULL_19_ROSTER_ASSET_SPEC.md), [CC0 오디오 13종](./docs/AUDIO_ASSET_SPEC.md), [각성 비주얼 셰이더](./docs/refs/VISUAL_SPEC.md), [릴레이 서버](./relay_server/README.md) |
