<div align="center">

<img src="./docs/images/bioforge_brand_banner.jpg" alt="BioForge Brand Banner — BioForge Studio, BioForge Intelligence, BioForge Media" width="100%" />

# BioForge × HeroCraft

**`Godot 4.7.2` PC 네이티브 (`Vulkan Forward+`) · 마우스 0% `Z·X·C·V` 단일 파이터 3D 대전 액션**  
<sub>공동창업자 <b>임정혁 · 우정원</b> · 100% 오리지널 IP · 클린 쿼드 아바타 v3 · AWS 서울 4인 멀티플레이어</sub>

![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-111827?style=flat-square&logo=godotengine&logoColor=white)
![Vulkan Forward+](https://img.shields.io/badge/Renderer-Vulkan%20Forward%2B-111827?style=flat-square)
![Multiplayer](https://img.shields.io/badge/AWS%20Seoul%204P-~9ms%20WebSocket-111827?style=flat-square)
![Headless QA](https://img.shields.io/badge/Headless%20QA-30%20Suites-111827?style=flat-square)
![Audio](https://img.shields.io/badge/Audio-CC0%201.0%20Real%20SFX-111827?style=flat-square)

**[Windows PC 다운로드 (.exe)](https://github.com/emped-team/emped/releases/latest)** &nbsp;·&nbsp; **[라이브 시사·선정실 (`/studio/`)](https://emped-team.github.io/emped/studio/review/)** &nbsp;·&nbsp; **[BioForge Intelligence 세컨드 브레인](https://emped-team.github.io/emped/learning/wiki/)** &nbsp;·&nbsp; **[네이버 개발일지 (`bioforgedev`)](https://blog.naver.com/bioforgedev)**

</div>

---

## BioForge

**BioForge**(공동창업자 **임정혁 · 우정원**)는 오리지널 3D 액션 게임 개발과 게임개발용 AI 엔지니어링 파이프라인을 함께 구축하는 독립 테크 스튜디오입니다.

| 본부 | 핵심 역할 | 주요 산출물 |
| :--- | :--- | :--- |
| **BioForge Studio** | 3D 대전 액션 게임 **HeroCraft** 개발 | `Godot 4.7.2` PC 네이티브 클라이언트 · 전투·물리 코어 · 클린 쿼드 아바타 v3 · AWS 서울 4인 멀티플레이어 |
| **BioForge Intelligence** | 게임개발용 AI 스킬 R&D & 지식 컴파일 | `godot-combat-xray` · `godot-move-showcase-ci` · Quartz 4 기반 AI 세컨드 브레인 |
| **BioForge Media** | 제작 과정 기록 & 실기 영상 파이프라인 | Remotion 4 키네틱 릴스·쇼츠 · 네이버 개발일지(`bioforgedev`) |

---

## HeroCraft — 100% 오리지널 3D 대전 액션

- **PC 네이티브 순수 액션 (`Godot 4.7.2` · `Vulkan Forward+` 기본):** 로비와 마이페이지에서 단일 파이터를 완성한 뒤, 인게임에서는 마우스 없이 왼손 `Z·X·C·V` + 오른손 방향키만으로 공방·대시·가드·점프·공중 추격에 집중합니다.
- **오리지널 클린 쿼드 아바타 v3 × 공용 무기:** 6체형(남/여 × 날렵이·평범이·뚱이), 6헤어, 2K 셀 얼굴, 전용 툰 셰이더 기반 단일 커스텀 파이터에 공용 무기(**맨손 · 복싱 글러브 · 한 자루의 검**)를 조합하며, 체형에 따라 평타와 콤보 루트가 완전히 달라집니다.
- **전투 판정·사운드·네트워크 검증 체계:** **AWS 서울 4인 WebSocket 멀티플레이어(`~9ms` 핑)**, **30종 헤드리스 자동 QA 스위트**, **CC0 1.0 실녹음 사운드(`sfx_material` 재질 라우팅)**, **Combat X-Ray 히트박스 정밀 시각화**로 매 빌드를 검증합니다.

---

## Vulkan Forward+ 캡처 & Combat X-Ray

<div align="center">
  <img src="./docs/images/herocraft_combat_forward_plus.jpg" alt="HeroCraft Vulkan Forward+ 1:1 전투 및 5-HIT 콤보 HUD 캡처" width="100%" /><br />
  <sub><b>HeroCraft Vulkan Forward+ 1:1 실전 교전</b> — 천공 콜로세움 툰 셰이딩 · 실시간 초상화 HUD · 5-HIT 콤보 피드백 · 하단 <code>Z·X·C·V</code> 키 가이드</sub>
</div>

<br />

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/herocraft_avatar_v3_workshop.png" alt="HeroCraft 모듈 아바타 공방 — 클린 쿼드 아바타 v3 2K 셀 얼굴 커스터마이징" width="100%" /><br />
      <b>클린 쿼드 아바타 v3 공방 (MY PAGE)</b><br />
      <sub>6체형 · 6헤어 · 2K 셀 얼굴 · 눈 위치/크기 미세조정 · 전용 툰 셰이더</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/herocraft_combat_xray.png" alt="BioForge Intelligence Combat X-Ray — 직교 측면 히트박스 및 리치 시각화" width="100%" /><br />
      <b><code>godot-combat-xray</code> 히트박스 시각화</b><br />
      <sub>실제 전투 판정 볼륨(빨강) · 최대 피격 거리(<code>1.84m</code>) · 타격 부위 정점 정량 감사</sub>
    </td>
  </tr>
</table>

---

## 조작 체계 (`마우스 0%`)

| 입력 | 동작 | 비고 |
| :--- | :--- | :--- |
| `← → ↑ ↓` / 방향 ×2 | 이동 / **대시 (`D`)** | 수동 조준 기반 이동·회피 |
| `C` | **약공격 (`C→C→C`)** | 콤보 시동 · 필드 아이템 줍기 |
| `X` / `X` 꾹 | **강공격 (`X→X`)** / **차지 가드 브레이크** | `C→X` 띄우기 연계 · 차지 강타 |
| `X + C` | **가드** (직후 `C`/`X` 가드 카운터) | 정면 180° 방어 · 동시입력 유예창 지원 |
| `V` (`Space`) | **점프** · 공중 추격 · 낙법 | 피격 착지 타이밍 무적 낙법 |
| `Z` (홀드) + `C` / `X` / `XC` | **수동 락온** + 특수기 / 필살기 | `D+XC` 대시 특수기 · `V+XC` 공중 특수기 |

---

## 로컬 빌드 · QA · Combat X-Ray

Windows PC (`Godot 4.7.2-stable`, PowerShell 5.1) 기준 주요 검증·빌드 명령입니다.

```powershell
# 1. 30종 헤드리스 QA 병렬 전수 검증
powershell -ExecutionPolicy Bypass -File tools/run_qa_parallel.ps1

# 2. Combat X-Ray 2단계 히트박스·리치 감사 (Stage 1 수치 + Stage 2 Forward+ 직교 캡처)
powershell -ExecutionPolicy Bypass -File tools/combat_xray/run_combat_xray.ps1

# 3. Windows PC 네이티브 빌드 (build/windows/HeroCraft.exe)
powershell -ExecutionPolicy Bypass -File tools/build_windows.ps1
```

---

## 공식 링크

- **Windows PC 다운로드 (`.exe`)**: https://github.com/emped-team/emped/releases/latest
- **라이브 시사·선정실 (`/studio/`)**: https://emped-team.github.io/emped/studio/review/
- **BioForge Intelligence 세컨드 브레인**: https://emped-team.github.io/emped/learning/wiki/
- **네이버 개발일지 (`bioforgedev`)**: https://blog.naver.com/bioforgedev

---

<div align="center">
  <sub>© BioForge · 공동창업자 임정혁 · 우정원 — BioForge Studio · BioForge Intelligence · BioForge Media</sub>
</div>
