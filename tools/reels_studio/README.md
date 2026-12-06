# BioForge × HeroCraft — Remotion 4 Reels Studio v2 (`tools/reels_studio/`)

> **공식 릴스·쇼츠 공장 (공동창업자 P0 `2026-12-06 16:38` 확정 · 기존 `tools/build_reels_mp4.py` v1 Pillow 정지 슬라이드쇼 영구 폐기)**
>
> - **안전 헌법 (`auto_upload=false` 영구 고정):** Instagram / YouTube Shorts / TikTok 등 외부 SNS 자동 업로드 `0%`. 오직 **Live Studio 웹 시사실 (`site/assets/reels/`)** + **공동창업자 폰 텔레그램 `sendVideo` 시사** 전용입니다.
> - **실제 렌더링 워크스페이스:** `C:\dev\bioforge_reels\` (`node_modules` 사전 설치 완료, 리포 밖 격리). 본 폴더(`tools/reels_studio/`)는 Git으로 추적되는 공식 소스 정본입니다.

## v2 품질 헌법 (다시는 PPT 슬라이드쇼 금지)
1. **실제 3D 전투 영상 풀폭 루프:** 씬 1(Hook)·씬 4(Before/After 상하 분할)·씬 5(Outro)는 반드시 `<OffthreadVideo>` 실플레이 영상 루프 사용(정지 PNG 슬라이드쇼 금지).
2. **단어 단위 키네틱 자막 + 구어체 대본:** `scripts/gen_voice.py` (`edge-tts` `WordBoundary` 타임스탬프) + `scripts/trim_voice.py`로 생성한 `src/timeline.json` 기반 노랑 팝업 단어별 자막.
3. **3트랙 오디오 믹싱:** 한국어 나레이션 + BGM 덕킹 + 실녹음 `CC0 1.0` 타격/스캔 SFX 3트랙 믹싱.
4. **발송 전 6-키프레임 육안 검수 필수:** `ffmpeg`로 5개 씬을 아우르는 핵심 6프레임 PNG를 `C:\dev\emped_videos\reels_v2_audit\`에 추출해 캐릭터 잘림 `0건` · 엔진 디버그 텍스트 겹침 `0건` · 자막 가독성을 확인한 뒤에만 `site/assets/reels/` 및 정기 납품 번들에 편입.

## 기본 제작·납품 절차
```powershell
# 1) 워크스페이스(C:\dev\bioforge_reels)에서 소스 동기화 후 음성 + 타임라인 생성
cd C:\dev\bioforge_reels
$env:PYTHONDONTWRITEBYTECODE='1'
py scripts/gen_voice.py
py scripts/trim_voice.py

# 2) Remotion 9:16 (1080x1920 30fps) 렌더링 + 모바일 H.264/AAC 압축 + 썸네일 추출
npm run render

# 3) 핵심 6프레임 육안 검수 후 Live Studio 배치
Copy-Item -Force out\pilot_01_v2_mobile.mp4 C:\dev\emped\site\assets\reels\pilot_01_combat_xray_30s.mp4
Copy-Item -Force out\pilot_01_v2_thumb.jpg  C:\dev\emped\site\assets\reels\pilot_01_combat_xray_30s.jpg

# 4) 07:30 / 19:30 정기 납품 통합 발송 (Gmail '릴스 시사본 ▶' 버튼 + Telegram sendVideo 자동 동봉)
cd C:\dev\emped
py tools/send_delivery_report.py --dry-run
py tools/send_delivery_report.py
```

## 단독 텔레그램 시사 발송 (`auto_upload=false`)
```powershell
$env:PYTHONDONTWRITEBYTECODE='1'
py tools/reels_studio/scripts/send_telegram_preview.py --video site/assets/reels/pilot_01_combat_xray_30s.mp4 --thumb site/assets/reels/pilot_01_combat_xray_30s.jpg --dry-run
```
