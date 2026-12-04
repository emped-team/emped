# EMPED 60fps 실플레이 영상 녹화 · 트레일러 자동 제작 파이프라인 (`VIDEO_CAPTURE_PIPELINE.md`)

> **담당 부서:** `[15. 플레이 영상 녹화·트레일러 캡처팀 (Gameplay Capture & Trailer Studio)]`  
> **기준일:** `2026-12-02`  
> **엔진 · 툴체인 검증:** Godot `4.7.2-stable` (`D3D12 Forward+` · `--write-movie --fixed-fps 60`) + `ffmpeg 8.1.1` (`libx264` / `aac`) + `py` (Python 3.13.2 + Pillow)  
> **관련 문서:** [`COMMUNITY_PR_PLAYBOOK.md`](COMMUNITY_PR_PLAYBOOK.md) · [`DEVLOG_EPISODES_DRAFT.md`](DEVLOG_EPISODES_DRAFT.md) · [`EMPED_PROMO_NOTEBOOKLM_SOURCE.md`](EMPED_PROMO_NOTEBOOKLM_SOURCE.md)

---

## 1. 운영 원칙 및 리포지토리 용량 보호 규칙

1. **Git 용량 보호 (외부 출력 전용):**
   - 모든 `.avi` / `.mp4` 대용량 영상 파일과 검수용 임시 PNG는 **절대 `C:\dev\emped` Git 리포지토리 내부에 저장하지 않습니다.**
   - 최종 배포용 MP4 출력 폴더는 리포 외부 **`C:\dev\emped_videos\`** 로 고정합니다.
   - Godot `--write-movie`가 생성하는 중간 원본 `C:\dev\emped_videos\_raw_capture.avi`는 16:9 및 9:16 MP4 인코딩 + `ffprobe` 검증이 끝나는 즉시 자동 삭제합니다.
2. **Godot 리소스 격리 (`tools/.gdignore`):**
   - [`tools/.gdignore`](../../tools/.gdignore) (0바이트 빈 파일)을 유지해 Godot 에디터 리소스 스캔 및 `Web` / `Windows Desktop` Export(`index.pck`)에 `tools/` 스크립트가 섞이지 않도록 격리합니다.
   - 격리 상태에서도 `Godot_v4.7.2-stable_win64_console.exe ... -s tools/capture_gameplay_video.gd` 실행이 정상 동작함을 실전 테스트로 검증했습니다 (`EXIT=0`).
3. **엄격한 파일 소유권:**
   - 본 부서는 [`tools/.gdignore`](../../tools/.gdignore), [`tools/capture_gameplay_video.gd`](../../tools/capture_gameplay_video.gd), [`tools/build_promo_videos.ps1`](../../tools/build_promo_videos.ps1), 그리고 본 매뉴얼만 관리하며 게임 코어 코드(`scripts/`, `assets/`, `shaders/`, `tests/`, `site/`)는 수정하지 않습니다.

---

## 2. 원클릭 60fps 실플레이 녹화 & 듀얼 포맷 제작 명령어

Windows PowerShell 5.1 기준 (주의: `&&` 금지, `;` 사용):

```powershell
# 기본 원클릭 실행: 60fps Forward+ 녹화 -> 16:9 MP4 & 9:16 릴스 MP4 제작 -> _raw_capture.avi 자동 삭제
powershell -ExecutionPolicy Bypass -File "C:\dev\emped\tools\build_promo_videos.ps1"

# QA 키프레임(3s / 10s / 16s PNG)까지 %TEMP%\emped_w4_video_qa 로 함께 추출
powershell -ExecutionPolicy Bypass -File "C:\dev\emped\tools\build_promo_videos.ps1" -ExtractQaFrames

# 이미 녹화된 _raw_capture.avi 를 유지한 채 ffmpeg 인코딩만 재실행하고 싶을 때
powershell -ExecutionPolicy Bypass -File "C:\dev\emped\tools\build_promo_videos.ps1" -KeepRawAvi
powershell -ExecutionPolicy Bypass -File "C:\dev\emped\tools\build_promo_videos.ps1" -SkipCapture -ExtractQaFrames
```

### 파이프라인 동작 단계 ([`tools/build_promo_videos.ps1`](../../tools/build_promo_videos.ps1))
1. **Godot 4.7.2 실플레이 캡처:** `--rendering-method forward_plus --write-movie C:\dev\emped_videos\_raw_capture.avi --fixed-fps 60 --disable-vsync -s tools/capture_gameplay_video.gd` 실행 (총 `1260` 프레임 = `21.00s` @ 60fps, 오디오 `pcm_s16le 48kHz stereo` 동시 수록).
2. **초반 워밍업 컷 (`-ss 0.25`):** 엔진 부트/셰이더 워밍업 구간 `0.25s`를 깔끔히 트리밍해 시작부터 `20.77s` 분량의 순수 인게임 전투 화면만 남김 (`fade=in 0.22s`, `fade=out 0.45s`).
3. **16:9 가로형 트레일러 인코딩 (`emped_promo_trailer_16x9.mp4`):**
   - `1280×720`, `60fps`, `libx264` (`-preset medium -crf 21 -maxrate 14M -bufsize 28M`), `format=yuv420p` (`bt709`, TV range), `AAC 192kbps 48kHz`, `-movflags +faststart`.
4. **9:16 세로형 인스타 릴스 / 쇼츠 제작 (`emped_reels_vertical_9x16.mp4`):**
   - `1080×1920`, `60fps`, `libx264` + `AAC 192kbps`, `yuv420p`, `+faststart`.
   - **상단 ~34% 스튜디오 헤더 / 페이스캠 안전 영역 (`y = 0..656`):** `"BIOFORGE STUDIO // 60FPS REAL GAMEPLAY"` 배지, `"HeroCraft · 3-체형 단일 파이터 난투"` 타이틀, 3대 핵심 태그 필(`3-체형 공용 무기 콤보`, `2.5× 거대 레이드`, `완성체 각성 난투`), 그리고 대표님·정원님 실사 리액션 캠을 바로 덮어 올릴 수 있는 `FACECAM / TITLE SAFE AREA (TOP 35%)` 코너 브래킷 가이드 배치.
   - **중앙~하단 실플레이 뷰포트 (`y = 656..1800`, `1080×1144`):** `1280×720` 원본에서 양옆 HUD 패널과 최하단 키바가 반쪽 잘리지 않도록 정중앙 전투 영역(`crop=604:654:356:0`)만 정밀 크롭 후 `Lanczos` 업스케일 배치.
   - **하단 스튜디오 푸터 (`y = 1800..1920`):** 정통 키보드 조작 요약 및 공식 웹 플레이 URL (`emped-team.github.io/emped`) 고정 표기.

---

## 3. 3개 씬 릴레이 연출 디렉팅 ([`tools/capture_gameplay_video.gd`](../../tools/capture_gameplay_video.gd))

`capture_gameplay_video.gd`는 별도 더미 씬이 아닌 실제 `res://main.tscn` (`MainGame`, `ArenaBuilder`, `PlayerFighter`, `EnemyAIFighter`, `CameraRig`, `GameHUD`, `VfxHelper`, `BgmManager`, `SfxHelper`)를 구동하며 로비/기술표 모달을 닫고 실전 전투 HUD와 3D 액션을 녹화합니다.

| 구간 (원본 프레임 / 트리밍 후 영상 시간) | 씬 & 아레나 | 핵심 연출 · 검증 포인트 |
| :--- | :--- | :--- |
| **Scene 1**<br>`Frame 6 ~ 396`<br>(`0.00s ~ 6.35s`) | **단일 파이터 3-체형 콤보 & `Z` 락온**<br>(`SKY_ARENA` · `1:1 듀얼`) | `사이버 블레이드` 대시 연타 & 3D 검기 리본 → 바운드·저스트 캔슬 올려치기 → `Z` 수동 3D 락온 레티클·조준선 + 필살기 일섬 피니시 |
| **Scene 2**<br>`Frame 396 ~ 828`<br>(`6.35s ~ 13.55s`) | **2.5× 거대 보스 레이드 & 광폭화 + 카운터 브레이크**<br>(`SKY_ARENA` · `raid_ch2_kaido_descent`) | `2.55×` 거대 `[BOSS] 백수 카이도우`의 부채꼴 `COLOSSAL_CLEAVE` 장판 대시 회피 → `CATACLYSM_SAFEZONE` 도넛 장판 내부 진입 후 `고무 해적 주먹(루피)` `Z+X` / `Z+XC` 연타로 `COUNTER ×1.35!` 스태거 누적 → HP 50% 이하 `BOSS ENRAGE IMMINENT` 광폭화 예고 후 `1단계 각성 · 거대 청룡 강림!!` |
| **Scene 3**<br>`Frame 828 ~ 1260`<br>(`13.55s ~ 20.77s`) | **네온 타워 옥상 야간전 & 각성 변신 클라이맥스**<br>(`ROOFTOP_RING` · `4인 난투`) | 네온 헬리패드 전장 교전 중 `[Q]` **만화경 이타치 → `2.45×` 반투명 영체 완성체 스사노오** 각성 변신 → 마젠타 네온 낭떠러지 끝에서 `Z` 락온 후 `스사노오 · 토츠카의 검`으로 `AI 야스오`를 날려 **`RING OUT!!`** 스탬프 피니시 |

---

## 4. 1차 실전 녹화 결과 · `ffprobe` 실측 스펙 & 눈 검수 리포트

### 4.1 생성된 MP4 목록 및 `ffprobe` 실측치
- **가로형 트레일러:** `C:\dev\emped_videos\emped_promo_trailer_16x9.mp4`
  - **해상도 / 비율:** `1280×720` (16:9)
  - **비디오 스트림:** `h264`, `60/1 fps`, `pix_fmt=yuv420p`
  - **오디오 스트림:** `aac` (48kHz stereo, 게임 실전 BGM·SFX)
  - **길이 / 용량 / 비트레이트:** `20.766667s` · `37,471,898 bytes` (~35.7 MB) · `14,435,401 bps` (~14.4 Mbps)
- **세로형 인스타 릴스 / 쇼츠:** `C:\dev\emped_videos\emped_reels_vertical_9x16.mp4`
  - **해상도 / 비율:** `1080×1920` (9:16)
  - **비디오 스트림:** `h264`, `60/1 fps`, `pix_fmt=yuv420p`
  - **오디오 스트림:** `aac` (48kHz stereo, 게임 실전 BGM·SFX)
  - **길이 / 용량 / 비트레이트:** `20.766667s` · `36,579,704 bytes` (~34.9 MB) · `14,091,699 bps` (~14.1 Mbps)

### 4.2 키프레임 PNG 실사 눈 검수 결과 (`3s / 10s / 16s`)
검수용 추출 경로(`%TEMP%\emped_w4_video_qa\`):
- `qa_16x9_3s.png` / `qa_9x16_3s.png` — 천공 콜로세움 중앙에서 단일 파이터 `8 HIT!` 콤보 임팩트 및 전투 HUD 정상 확인. 로비 가림·잘림·검은 화면 없음.
- `qa_16x9_10s.png` / `qa_9x16_10s.png` — `2.55×` 거대 백수 카이도우의 마젠타 `CATACLYSM_SAFEZONE` 장판 안쪽에서 루피가 `COUNTER ×1.35!` 및 `BRK 73%` 스태거 게이지를 깎는 장면 선명 확인. 9:16 크롭 좌우 HUD 잘림 0건.
- `qa_16x9_16s.png` / `qa_9x16_16s.png` — 네온 타워 옥상 전경에서 `2.45×` 화염빛 **완성체 스사노오**(날개 + 토츠카의 검 + 골격/영체 셰이더)와 네온 가장자리 `AI 야스오`를 조준한 **시안-골드 `Z` 3D 락온 레티클·조준선**이 뚜렷하게 포착됨 확인 (`18.8s` 부근 `RING OUT!!` 피니시까지 정상 연결).
