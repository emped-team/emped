/* ==========================================================================
   BioForge — HeroCraft Live Office Floorplan, Inspector & Editorial Gallery
   ========================================================================== */

(() => {
  'use strict';

  const SVG_NS = 'http://www.w3.org/2000/svg';

  const STATUS_META = {
    working: {
      label: 'WORKING',
      kr: '작업중',
      color: '#22C55E',
      ledClass: 'led-working'
    },
    shipped: {
      label: 'SHIPPED',
      kr: '완료',
      color: '#3B82F6',
      ledClass: 'led-shipped'
    },
    standby: {
      label: 'STANDBY',
      kr: '대기',
      color: '#64748B',
      ledClass: 'led-standby'
    }
  };

  const GALLERY_FRAMES = [
    {
      frame: 'FRAME 01A · FORWARD+ / SKY COLOSSEUM',
      src: './assets/hero_boss_raid.jpg',
      alt: '천공 콜로세움 2.5배 거대 레이드 보스 실전 장면',
      title: '2.5배 거대 레이드 보스 · 천공 콜로세움',
      desc: '기존 대비 +40% 확장된 천공 콜로세움 위에서 발동하는 대형 공격 텔레그래프와 1.35× 그로기 카운터 실전 장면.'
    },
    {
      frame: 'FRAME 02A · WEBGL2 GL_COMPATIBILITY',
      src: './assets/rooftop_phase2.jpg',
      alt: '네온 타워 옥상 페이즈 2 각성 보스 광폭화 장판',
      title: '네온 타워 옥상 · 페이즈 2 각성 보스 광폭화',
      desc: 'HP 50% 이하 진입 시 발동하는 페이즈 2 각성 보스 광폭화 패턴 & 원형·직선 복합 장판 전개 (WebGL2 실측).'
    },
    {
      frame: 'FRAME 03A · 7,480 TRIS · 18 WEAPONS GLB',
      src: './assets/hero_duel_compare.jpg',
      alt: '오리지널 커스텀 파이터 및 전용 3D 무기 클로즈업',
      title: '오리지널 커스텀 파이터 & 전용 3D 무기 클로즈업',
      desc: '53본 7,480 tris 유기체 바디·전용 512px 얼굴·18종 3D 무기 메쉬 정합 및 실루엣·체형별 커스텀 파츠 분리 완료.'
    },
    {
      frame: 'FRAME 04A · PVE CLEAR RANK & PITY +10',
      src: './assets/pve_reward_rank.jpg',
      alt: '보스 토벌 S랭크 종합 스코어 및 보상 모달',
      title: 'S랭크 토벌 정산 & 무파괴 성장',
      desc: '타임·피격·콤보·브레이크 정산 보상. 파밍한 강화석은 파괴 0% 천장 강화로 +10까지 안전 누적.'
    },
    {
      frame: 'FRAME 05A · 100° MELEE / Z-LOCK RETICLE',
      src: './assets/combat_lockon.jpg',
      alt: '정면 100도 근접 락온과 Z 수동 3D 락온 레티클 표시',
      title: '정면 100° 근접 락온 & Z 수동 3D 레티클',
      desc: '평타는 정면 100° 시야 내 적을 자연스럽게 포착하고, Z 키를 누르는 동안만 발밑 링·머리 마커·예측 조준 라인이 활성화됩니다.'
    }
  ];

  // Fallback used ONLY when opened directly via file:// protocol where fetch() is blocked by browser CORS.
  const FALLBACK_STUDIO_DATA = {
    "studio_name": "BioForge",
    "sprint": "Sprint 42",
    "version": "v0.42.0-w12b",
    "qa_status": "16/16 QA",
    "perf_ms": "6.8ms (60fps)",
    "live_play_url": "../",
    "fallback_play_url": "https://emped-team.github.io/emped/",
    "repo_url": "https://github.com/emped-team/emped",
    "mirror_urls": [
      {
        "label": "Official (HeroCraft Live)",
        "url": "https://emped-team.github.io/emped/",
        "note": "Primary GitHub Pages WebGL2"
      },
      {
        "label": "Mirror 1 (Backup Server A)",
        "url": "https://ljh-9809.github.io/emped-play/",
        "note": "Secondary Mirror"
      },
      {
        "label": "Mirror 2 (Backup Server B)",
        "url": "https://jvngw0n.github.io/emped/",
        "note": "Co-Founder Mirror"
      }
    ],
    "updated_at": "2026-12-02 18:10 KST",
    "command_logs": [
      {
        "id": "S42-W12B-06",
        "time": "18:10",
        "sender": "우정원 · 임정혁 (CEO)",
        "prompt": "지금 캐릭터들 색칠·색감이 약간 기계/플라스틱 같잖아. 디자인 팀 중에 색감팀 하나 붙여서 애니메이션 셀화 색감으로 살려주고, 외부 자문 AX Team 브릿지도 정식 등재하자!",
        "director_reply": "제16부서 [색감·룩뎁팀] 데뷔작 완료! 4대 재질 분리(천/피부 코랄 SSS/머리카락 엔젤링/금속)·손채색 원단 AO·색상 연동 잉크 외곽선·60-30-10 컬러 스크립트 적용 및 외부 자문 [AX Team] 오피스 합류!",
        "action": "work",
        "target_desks": [
          "0",
          "5",
          "13",
          "14",
          "16",
          "ax"
        ],
        "source": "wave12b-archive"
      },
      {
        "id": "S41-W11-05",
        "time": "17:15",
        "sender": "우정원 · 임정혁 (CEO)",
        "prompt": "홈페이지에서 타사 게임명 다 빼고 '당신이 원하는 영웅으로' 톤으로 리브랜딩! Wave 10 전투 깊이(SkillRegistry·MP=0·저스트 캔슬) 성과까지 반영하자.",
        "director_reply": "Wave 11C 브랜드 오리지널 리브랜딩 & Wave 10(15/15 QA) 성과 반영 완료! 금지 키워드 0건 검증 및 오피스 카드 전수 정화.",
        "action": "work",
        "target_desks": [
          "0",
          "1",
          "10",
          "11",
          "14"
        ],
        "source": "wave11-archive"
      },
      {
        "id": "S41-W10-04",
        "time": "17:10",
        "sender": "우정원 · 임정혁 (전투 디렉션)",
        "prompt": "캐릭터 바디랑 기술 100% 분해하고, MP 0 시작·비전투 6초 감소·정면 100도 락온·저스트 캔슬 콤보 천장까지 QA로 못 박자!",
        "director_reply": "SkillRegistry 100% 분해 · MP=0 평타 수급/6초 차감 · 정면 100° 근접 락온 · 저스트(0.085s)/대시/점프 캔슬 & 연습장 콤보 HUD 완료!",
        "action": "work",
        "target_desks": [
          "1",
          "7",
          "9",
          "10",
          "11"
        ],
        "source": "wave10-archive"
      },
      {
        "id": "S41-W9-03",
        "time": "16:05",
        "sender": "대표단 실전 테스트",
        "prompt": "웹 첫 실행 28초 멈춤 없애고 한글 ETA 로딩 띄우고, 11종 투사체 3D 리메이크에 60fps 영상·공유 아이디어함까지 올리자.",
        "director_reply": "Wave 9 무프리즈 WebGL2 부팅(화질 0% 저하) · 한글 3단계 ETA 셸 · 11종 3D/CC0 투사체 · 60fps 트레일러 & 공유 아이디어함 완비!",
        "action": "work",
        "target_desks": [
          "4",
          "6",
          "8",
          "14",
          "15"
        ],
        "source": "wave9-archive"
      }
    ],
    "zones": [
      {
        "id": "command_bridge",
        "code": "ZONE 01",
        "name": "COMMAND BRIDGE",
        "kr_name": "총괄 지휘실",
        "x": 20,
        "y": 20,
        "w": 330,
        "h": 210
      },
      {
        "id": "combat_lab",
        "code": "ZONE 02",
        "name": "COMBAT & STABILITY LAB",
        "kr_name": "전투 · 안정성 연구실",
        "x": 20,
        "y": 254,
        "w": 330,
        "h": 486
      },
      {
        "id": "art_atelier",
        "code": "ZONE 03",
        "name": "3D ART, LOOK-DEV & VFX ATELIER",
        "kr_name": "3D · 룩뎁 · VFX 아틀리에",
        "x": 378,
        "y": 20,
        "w": 404,
        "h": 408
      },
      {
        "id": "content_engine",
        "code": "ZONE 04",
        "name": "CONTENT & ENGINE ROOM",
        "kr_name": "콘텐츠 · 엔진실",
        "x": 378,
        "y": 448,
        "w": 404,
        "h": 292
      },
      {
        "id": "publishing_lounge",
        "code": "ZONE 05",
        "name": "PUBLISHING, AX & GROWTH LOUNGE",
        "kr_name": "퍼블리싱 · AX자문 · 성장 라운지",
        "x": 810,
        "y": 20,
        "w": 330,
        "h": 720
      }
    ],
    "desks": [
      {
        "id": "0",
        "number": "00",
        "name": "총괄디렉터",
        "full_title": "0. 총괄디렉터",
        "wing": "COMMAND BRIDGE",
        "zone_id": "command_bridge",
        "role_tag": "16-DIV + AX RELAY",
        "status": "working",
        "current_task": "Sprint 42 16개 내부 부서 + 외부 자문 [AX Team] 4자 협업 오케스트레이션 & Wave 12 룩뎁·모션 개혁 총괄",
        "recent_deliverables": [
          "제16부서 [색감·룩뎁팀] 신설 및 외부 자문 [AX Team] ↔ CEO 지식 도우미 브릿지 정식 편성",
          "Wave 10 전투 깊이 4대 개혁(SkillRegistry 분해·MP=0·100° 락온·저스트 캔슬) 16/16 QA 체계 확립",
          "실시간 공유 REST API 기반 [공동창업자 아이디어 제출함] & 60fps 웹 트레일러 운영"
        ],
        "owned_files": [
          "docs/STUDIO_HANDOFF.md",
          "docs/design/ANTI_AI_SLOP_DESIGN_SYSTEM.md"
        ],
        "speech_bubble": "제16부서 색감·룩뎁팀과 외부 자문 AX Team 합류! 이제 손채색 셀화 색감까지 완성형으로 올라왔습니다.",
        "desk_coord": {
          "x": 38,
          "y": 76,
          "w": 196,
          "h": 128,
          "layout": "compact",
          "shirt": "#E5392D"
        }
      },
      {
        "id": "1",
        "number": "01",
        "name": "전투·프레임",
        "full_title": "1. 전투·프레임",
        "wing": "COMBAT & STABILITY LAB",
        "zone_id": "combat_lab",
        "role_tag": "SKILL REGISTRY · JUST CANCEL",
        "status": "shipped",
        "current_task": "Wave 10 SkillRegistry 100% 분해 · MP=0 평타 수급/비전투 6초 차감 · 정면 100° 근접 락온 · 저스트/대시/점프 캔슬 완료",
        "recent_deliverables": [
          "19종×5슬롯 특수기 SkillRegistry 완전 분리 — 외형 바디와 독립된 자유 스킬 교체 실현",
          "MP=0 시작 + 평타 적중 전용 수급(+2.5/+3.0 MP) + 비전투 6초 초당 6.0 차감 적용",
          "0.085s 저스트 프레임(+1.2 DMG · 선딜 0.80×)·대시 1회·확장 점프 캔슬로 고수 천장 개방"
        ],
        "owned_files": [
          "scripts/skill_registry.gd",
          "scripts/fighter_base.gd",
          "scripts/player.gd",
          "scripts/projectile.gd"
        ],
        "speech_bubble": "정면 100° 근접 락온에 0.085초 저스트 캔슬까지! 이제 교전할수록 MP가 차고 콤보가 터집니다.",
        "desk_coord": {
          "x": 46,
          "y": 304,
          "w": 278,
          "h": 92,
          "layout": "wide",
          "shirt": "#1D4ED8"
        }
      },
      {
        "id": "10",
        "number": "10",
        "name": "전투 밸런스팀",
        "full_title": "10. 전투 밸런스팀",
        "wing": "COMBAT & STABILITY LAB",
        "zone_id": "combat_lab",
        "role_tag": "16/16 BALANCE & PILLAR 9",
        "status": "shipped",
        "current_task": "Wave 10 원/중/근 역할군 · 빙결 상한/파쇄/면역 · 발밑 즉발 스킬 0건(Pillar 9) · 고수 vs 초심자 콤보 격차 검증 완료",
        "recent_deliverables": [
          "원거리·중거리·근거리 역할군 및 MP=0/6초 차감 기반 도망 플레이 원천 억제 수렴",
          "빙결 1.15s 상한 + 피격 파쇄 + 4.0s 빙결 면역 및 발밑 즉발 Z+X 스킬 0/19 완전 제거",
          "초심자 기본 루트 대비 저스트/대시/점프 캔슬 루트 +3.68~5.71 DMG 우위 자동 검증"
        ],
        "owned_files": [
          "scripts/character_style_data.gd",
          "docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md",
          "tests/verify_balance_metrics.gd"
        ],
        "speech_bubble": "고수는 저스트·대시 캔슬로 확실한 리턴을 챙기고, 무한콤보는 IPS 5타로 공정하게 막아놨습니다!",
        "desk_coord": {
          "x": 46,
          "y": 414,
          "w": 278,
          "h": 92,
          "layout": "wide",
          "shirt": "#0EA5E9"
        }
      },
      {
        "id": "11",
        "number": "11",
        "name": "버그수정·안정성팀",
        "full_title": "11. 버그수정·안정성팀",
        "wing": "COMBAT & STABILITY LAB",
        "zone_id": "combat_lab",
        "role_tag": "16/16 QA WATCHDOG",
        "status": "shipped",
        "current_task": "19종 1,425프레임 키난타 퍼즈 0에러 & 16종 헤드리스 QA 스위트(모션·룩뎁 포함) 안정성 검증 완료",
        "recent_deliverables": [
          "19종 파이터 1,425프레임 키난타 퍼즈(verify_key_mash_stability) 0에러 통과",
          "SkillRegistry 분해·MP=0·100° 락온·저스트 캔슬 자동 QA(verify_wave10_combat_depth) PASS",
          "유저 노출 한자 0건 검증 및 빈 공격 상태 루프·히트스톱 0.24s 상한·투사체 이중히트 차단"
        ],
        "owned_files": [
          "scripts/fighter_base.gd",
          "scripts/vfx_blade_trail.gd",
          "tests/verify_wave10_combat_depth.gd",
          "tests/verify_key_mash_stability.gd"
        ],
        "speech_bubble": "16종 헤드리스 QA 체계 가동! 키난타도, 스킬 교체도, 룩뎁 셰이더도 프리즈 0건입니다.",
        "desk_coord": {
          "x": 46,
          "y": 524,
          "w": 278,
          "h": 92,
          "layout": "wide",
          "shirt": "#10B981"
        }
      },
      {
        "id": "4",
        "number": "04",
        "name": "3D모델·텍스처",
        "full_title": "4. 3D모델·텍스처",
        "wing": "3D ART, LOOK-DEV & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "53-BONE · BODY4 · WEAPON18",
        "status": "shipped",
        "current_task": "53본 7,480 tris 노장비 맨몸 베이스 + 체형 4종 + 512px SDF 얼굴·18종 전용 3D 무기 메쉬 정합 완료",
        "recent_deliverables": [
          "완전 맨몸(노장비) 53본 베이스 + 슬림/표준/장신/헤비 4종 체형 스케일 규격화",
          "오리지널 파이터 전용 512×512 SDF 얼굴 텍스처 & 투구·클로·견갑·스태프 3D 리모델링",
          "18종 전용 3D 무기 .glb 정합 및 실루엣·체형별 커스텀 파츠 밀착도 개선 완료"
        ],
        "owned_files": [
          "assets/models/base_fighter.glb",
          "assets/models/weapons/",
          "assets/textures/char/",
          "docs/ANIME_BRAWLER_POSE_AND_MODEL_STUDY.md"
        ],
        "speech_bubble": "체형 4종 맨몸 위에 어떤 모자·아머·무기를 얹어도 실루엣이 자연스럽게 살아납니다!",
        "desk_coord": {
          "x": 398,
          "y": 68,
          "w": 172,
          "h": 98,
          "layout": "compact",
          "shirt": "#D97706"
        }
      },
      {
        "id": "5",
        "number": "05",
        "name": "셀셰이딩·아레나",
        "full_title": "5. 셀셰이딩·아레나",
        "wing": "3D ART, LOOK-DEV & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "NO NEON · 2F FLOOR",
        "status": "shipped",
        "current_task": "네온 발광 톤다운 · 전장/캐릭터 가시성 개선 & 천공 콜로세움/네온 옥상 2층 플로어 상향 완료",
        "recent_deliverables": [
          "+40% 광활 아레나(천공 콜로세움·네온 옥상) 확장 및 2.5× 거대 레이드 보스전 레이아웃 완성",
          "과포화 형광 알베도·네온 발광 톤다운으로 WebGL2 눈부심·백화 해소 완료",
          "2층 상단 플랫폼 높이·동선 상향으로 입체 고저차 공방 활성화"
        ],
        "owned_files": [
          "scripts/arena_builder.gd",
          "shaders/arena_banner_wind.gdshader",
          "shaders/arena_stone_floor.gdshader"
        ],
        "speech_bubble": "아레나 환경광과 #16 색감·룩뎁팀 셰이더가 만나 전장 대비와 입체감이 살아났습니다!",
        "desk_coord": {
          "x": 590,
          "y": 68,
          "w": 172,
          "h": 98,
          "layout": "compact",
          "shirt": "#3B82F6"
        }
      },
      {
        "id": "6",
        "number": "06",
        "name": "VFX·타격감",
        "full_title": "6. VFX·타격감",
        "wing": "3D ART, LOOK-DEV & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "11-PROJ · 6-ELEM · JUST FX",
        "status": "shipped",
        "current_task": "Wave 9 11종 3D/CC0 투사체 VFX 리메이크 & Wave 10 황금 JUST! 스파크/히트스톱 연동 완료",
        "recent_deliverables": [
          "11종 3D/CC0 투사체 VFX 리메이크 & vfx_projectile_core.gdshader(verify_projectiles.gd PASS)",
          "화염·번개·질풍·빙정·그림자사이버·무술충격 6대 속성 풀링 VFX와 히트박스 1:1 정합",
          "저스트 캔슬 황금 JUST! 스파크 + HDR 백화 제어 + Catmull-Rom 3D 검기 리본"
        ],
        "owned_files": [
          "scripts/vfx_helper.gd",
          "scripts/camera_rig.gd",
          "shaders/vfx_slash.gdshader",
          "docs/VFX_HITBOX_SYNC_SPEC.md"
        ],
        "speech_bubble": "11종 투사체 리메이크부터 황금 JUST! 스파크까지, 보이는 검기·장판과 판정이 1:1입니다!",
        "desk_coord": {
          "x": 398,
          "y": 178,
          "w": 172,
          "h": 98,
          "layout": "compact",
          "shirt": "#EF4444"
        }
      },
      {
        "id": "7",
        "number": "07",
        "name": "영웅·각성 리깅",
        "full_title": "7. 영웅·각성 리깅",
        "wing": "3D ART, LOOK-DEV & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "CUSTOM RIG · AWAKENING",
        "status": "shipped",
        "current_task": "노장비·체형 4종·범용 파츠 동적 스와프 리깅 & 19종 각성 변신·비대칭 S-커브 스탠스 연동 완료",
        "recent_deliverables": [
          "Tri-Axis Counter-Twist 비대칭 전투 스탠스 & 전용 Idle/액션 포즈 구축",
          "노장비 완전 맨몸 + 체형 4종 + 캐주얼·아머 범용 파츠 동적 스와프 리깅",
          "19종 각성 변신 스킬 전환(verify_awakening_skills.gd PASS) & 무기 소켓 밀착도 고도화"
        ],
        "owned_files": [
          "scripts/sd_character_rig.gd",
          "scripts/rig/combat_motion_choreographer.gd",
          "scripts/rig/rig_dispatcher.gd"
        ],
        "speech_bubble": "슬림부터 헤비 체형까지 어떤 범용 파츠·무기를 조합해도 관절이 자연스럽게 맞물립니다!",
        "desk_coord": {
          "x": 590,
          "y": 178,
          "w": 172,
          "h": 98,
          "layout": "compact",
          "shirt": "#6366F1"
        }
      },
      {
        "id": "16",
        "number": "16",
        "name": "색감·룩뎁팀",
        "full_title": "16. 캐릭터 색감·룩뎁팀",
        "wing": "3D ART, LOOK-DEV & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "LOOK-DEV · HERO COLOR SCRIPT",
        "status": "shipped",
        "current_task": "Wave 12B 애니메이션 셀화 룩뎁 v3 데뷔 — 천·피부·머리카락·금속 4대 재질 분리, 피부 코랄 SSS, 엔젤링, 손채색 원단 AO & 색상 연동 잉크 완료",
        "recent_deliverables": [
          "4대 재질 완전 분리(천 플라스틱 광택 0% · 피부 코랄 SSS 혈색 · 머리카락 엔젤링 · 금속 2단 스페큘러)",
          "512×512 손채색 원단 AO(cloth_painterly_ao.png) & 회화적 색상 이동 그림자(WebGL2 노출 균형화)",
          "19종 영웅 + 커스텀 파이터 60-30-10 컬러 스크립트(HeroColorScript) & 부위별 색상 연동 잉크 외곽선"
        ],
        "owned_files": [
          "shaders/toon_character.gdshader",
          "shaders/toon_outline.gdshader",
          "assets/textures/char/cloth_painterly_ao.png",
          "scripts/rig/hero_color_script.gd"
        ],
        "speech_bubble": "기계·플라스틱 느낌 싹 빼고 피부 혈색, 손채색 천 주름, 엔젤링, 색상 연동 잉크선까지 셀 애니메이션 질감으로 살렸습니다!",
        "desk_coord": {
          "x": 398,
          "y": 288,
          "w": 364,
          "h": 78,
          "layout": "wide",
          "shirt": "#EC4899"
        }
      },
      {
        "id": "2",
        "number": "02",
        "name": "PVE 사업부",
        "full_title": "2. PVE 사업부",
        "wing": "CONTENT & ENGINE ROOM",
        "zone_id": "content_engine",
        "role_tag": "2.5X BOSS RAID & HOOK",
        "status": "working",
        "current_task": "2.5× 거대 레이드 보스 4종 패턴 · 페이즈 2 광폭화 브레이크 & 커스텀 파츠/스킬 해금 훅 고도화 중",
        "recent_deliverables": [
          "4대 스토리 챕터 보스 2.5× 체급 · 장판 텔레그래프 1.35× 그로기 브레이크 완료",
          "능동형 듀얼 AI 전환(중립 교착 1.2s 돌파) & 입문 EASY/NORMAL/HARD 난이도 지원",
          "거대 보스 토벌 스태거 타격감 & 커스텀 파츠/스킬 해금 트리거 연동 중"
        ],
        "owned_files": [
          "scripts/pve_manager.gd",
          "scripts/enemy_ai.gd",
          "docs/pve/PVE_MASTER_DESIGN.md"
        ],
        "speech_bubble": "거대 레이드 보스 장판 끊고 스태거 터질 때 커스텀 영웅 파츠 보상까지 짜릿하게 이어집니다!",
        "desk_coord": {
          "x": 398,
          "y": 496,
          "w": 172,
          "h": 100,
          "layout": "compact",
          "shirt": "#EA580C"
        }
      },
      {
        "id": "3",
        "number": "03",
        "name": "보상·강화·BM",
        "full_title": "3. 보상·강화·BM",
        "wing": "CONTENT & ENGINE ROOM",
        "zone_id": "content_engine",
        "role_tag": "PART UNLOCK · FAIR PLAY",
        "status": "working",
        "current_task": "무파괴 +0→+10 천장 강화 & PVE 토벌 연계 커스텀 파츠/스킬 해금 저장 훅 구축 (PVP 1.0× 공정 스탯 준수)",
        "recent_deliverables": [
          "파괴·하락 0% 장인의 기운 100% 천장 확정 강화 & PVP 1.0× Fair Play 평준화",
          "IndexedDB / 데스크톱 로컬 프로필 영구 세이브",
          "상업화 커스텀 파츠·SkillRegistry 스킬 해금 인벤토리 훅 연동 중"
        ],
        "owned_files": [
          "scripts/progression_manager.gd",
          "docs/economy/REWARD_UPGRADE_BM_DESIGN.md"
        ],
        "speech_bubble": "보스 잡으면 오리지널 커스텀 파츠와 기술이 해금되고, 대전은 1.0× 순수 실력전을 지킵니다!",
        "desk_coord": {
          "x": 590,
          "y": 496,
          "w": 172,
          "h": 100,
          "layout": "compact",
          "shirt": "#64748B"
        }
      },
      {
        "id": "8",
        "number": "08",
        "name": "전담 최적화",
        "full_title": "8. 전담 최적화",
        "wing": "CONTENT & ENGINE ROOM",
        "zone_id": "content_engine",
        "role_tag": "NO-FREEZE WEBGL2 · 6.8MS",
        "status": "shipped",
        "current_task": "Wave 9 28초 웹 부팅 멈춤 제거(화질 0% 저하) & 4P 각성 난투 6.8ms 방어선 수호 완료",
        "recent_deliverables": [
          "WebGL2 첫 부팅 28초 프리징 제거 · 비동기 셰이더 워밍업으로 화질 손실 0% 달성",
          "4P 각성 난투 120프레임 평균 6.799ms / p95 9.78ms · obj_delta=0 회귀 방어",
          "OmniLight3D 0개 유지 & 6대 속성/11종 투사체 VFX 풀링 통합"
        ],
        "owned_files": [
          "tests/verify_performance.gd",
          "project.godot"
        ],
        "speech_bubble": "웹 부팅 28초 멈춤 제거 완료! 룩뎁 셰이더 업그레이드 후에도 60fps 칼유지합니다.",
        "desk_coord": {
          "x": 398,
          "y": 608,
          "w": 172,
          "h": 100,
          "layout": "compact",
          "shirt": "#475569"
        }
      },
      {
        "id": "9",
        "number": "09",
        "name": "UI·로비·QA·웹배포",
        "full_title": "9. UI·로비·QA·웹배포",
        "wing": "PUBLISHING, AX & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "COMBO LAB HUD · 16/16 QA",
        "status": "working",
        "current_task": "Wave 10 연습장 콤보 연구 HUD(발생/후딜 F · JUST 플래시) & 16/16 QA + 한글 3단계 ETA 웹 배포 유지",
        "recent_deliverables": [
          "Wave 10 Training Combo Lab HUD(누적 DMG·최고 기록·JUST 횟수·발생/후딜 프레임) 구축",
          "Wave 9 실시간 한글 3단계 ETA 웹 로딩 셸(custom_shell.html) & 한자 두부 0건 검증",
          "헤드리스 QA 체계 유지 & 3-체형 단일 파이터 로비·대기방·10초 원클릭 멀티 UX"
        ],
        "owned_files": [
          "scripts/ui.gd",
          "scripts/ui_shonen_theme.gd",
          "scripts/main.gd",
          "web/custom_shell.html"
        ],
        "speech_bubble": "연습장에서 발생·후딜 프레임과 JUST 타이밍 보면서 몇 시간이고 콤보 연구해 보세요!",
        "desk_coord": {
          "x": 836,
          "y": 64,
          "w": 278,
          "h": 74,
          "layout": "wide",
          "shirt": "#E5392D"
        }
      },
      {
        "id": "12",
        "number": "12",
        "name": "홍보·커뮤니티·바이럴팀",
        "full_title": "12. 홍보·커뮤니티·바이럴팀",
        "wing": "PUBLISHING, AX & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "ORIGINAL LAUNCH · REELS",
        "status": "shipped",
        "current_task": "오리지널 영웅 톤앤매너 기반 3단계 개발일지 · NotebookLM 7분19초 쇼케이스 & 2인 실사 릴스 파이프라인 준비 완료",
        "recent_deliverables": [
          "NotebookLM 한국어 홍보 동영상 'HeroCraft 3D 액션 아레나 쇼케이스'(7:19 · 720p) 제작",
          "커뮤니티 무링크 개발일지 1~3화 & 2인 공동창업자 실사 릴스 5편 대본 완성",
          "CEO 지식 도우미 '오늘의 한줌' 블로그/카드뉴스/30초 릴스 원소스 연계"
        ],
        "owned_files": [
          "docs/marketing/COMMUNITY_PR_PLAYBOOK.md",
          "docs/marketing/DEVLOG_EPISODES_DRAFT.md",
          "docs/marketing/NOTEBOOKLM_VIDEO_GUIDE.md"
        ],
        "speech_bubble": "'당신이 원하는 영웅으로' 브랜드 메시지에 맞춰 쇼케이스·릴스 공개 준비 끝났습니다!",
        "desk_coord": {
          "x": 836,
          "y": 145,
          "w": 278,
          "h": 74,
          "layout": "wide",
          "shirt": "#2563EB"
        }
      },
      {
        "id": "13",
        "number": "13",
        "name": "브레인스토밍·CEO지식",
        "full_title": "13. 브레인스토밍·아이디어 · CEO 지식 도우미",
        "wing": "PUBLISHING, AX & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "BLUEPRINT · HANJUM · AX BRIDGE",
        "status": "working",
        "current_task": "[AX Team] ↔ [CEO 지식 도우미] 협업 브릿지 운영 & 상업화 커스텀 영웅 청사진 · CEO '오늘의 한줌' 아카이빙 중",
        "recent_deliverables": [
          "외부 자문 [AX Team] ↔ [CEO 지식 도우미] 4자 협업 브릿지(AX_TO_CEO_BRIEFING_BRIDGE.md) 연계",
          "대표단 실전 테스트·카톡 아이디어 전수 아카이빙(IDEA_INBOX_AND_BRAINSTORM.md)",
          "CEO 지식 도우미 '오늘의 한줌' 시각 브리핑 시리즈 & 텔레그램 발송기(send_telegram_hanjum.py)"
        ],
        "owned_files": [
          "docs/COMMERCIAL_CUSTOM_FIGHTER_DESIGN.md",
          "docs/IDEA_INBOX_AND_BRAINSTORM.md",
          "docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md",
          "tools/send_telegram_hanjum.py"
        ],
        "speech_bubble": "AX Team 자문 소재와 실제 코드를 엮어 매일 아침 대표님 시각 PPT 브리핑을 띄워드립니다!",
        "desk_coord": {
          "x": 836,
          "y": 226,
          "w": 278,
          "h": 74,
          "layout": "wide",
          "shirt": "#F59E0B"
        }
      },
      {
        "id": "14",
        "number": "14",
        "name": "홈페이지·오피스 대시보드팀",
        "full_title": "14. 홈페이지·오피스 대시보드팀",
        "wing": "PUBLISHING, AX & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "16-DIV + AX · LIVE FLOORPLAN",
        "status": "working",
        "current_task": "#16 색감·룩뎁팀 & 외부 자문 [AX Team] 18석 오피스 배치도 확장 · 브랜드 오리지널 정화 유지 중",
        "recent_deliverables": [
          "제16부서 [색감·룩뎁팀] & 외부 자문 [AX Team] 실시간 오피스 배치도 18석 확장 반영",
          "홈페이지 전 영역 타사 게임·IP 키워드 0건 정화 및 오리지널 영웅 톤앤매너 리브랜딩",
          "relay_server /api/ideas 실시간 공유 제출함 & 1280×720 60fps 웹 트레일러 운영"
        ],
        "owned_files": [
          "site/index.html",
          "site/styles.css",
          "site/app.js",
          "site/data/studio_status.json"
        ],
        "speech_bubble": "신설 #16 색감·룩뎁팀과 외부 자문 AX Team까지 18석 라이브 오피스 배치도에 깔끔하게 자리 잡았습니다!",
        "desk_coord": {
          "x": 836,
          "y": 307,
          "w": 278,
          "h": 74,
          "layout": "wide",
          "shirt": "#14151A"
        }
      },
      {
        "id": "15",
        "number": "15",
        "name": "영상 녹화·트레일러팀",
        "full_title": "15. 플레이 영상 녹화·트레일러 캡처팀",
        "wing": "PUBLISHING, AX & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "60FPS MOVIE & REELS",
        "status": "standby",
        "current_task": "Godot --write-movie 60fps Forward+ 캡처 + 웹 스트리밍 최적화 7.8MB 16:9 트레일러 홈페이지 탑재 완료",
        "recent_deliverables": [
          "3씬 실전 전투 디렉팅(PC Forward+ 3-체형 콤보 → 2.5× 레이드 보스 브레이크 → 아레나 링아웃)",
          "1280×720 60fps 웹 스트리밍 MP4(7.8MB) & 10s 포스터 JPG 추출",
          "tools/.gdignore 리포 외부 대용량 영상 격리 및 키프레임 6종 눈검수 통과"
        ],
        "owned_files": [
          "tools/capture_gameplay_video.gd",
          "tools/build_promo_videos.ps1",
          "tools/.gdignore",
          "docs/marketing/VIDEO_CAPTURE_PIPELINE.md"
        ],
        "speech_bubble": "새로운 셀화 룩뎁으로 리뉴얼된 영웅들의 60fps 실전 릴스 2탄 촬영 대기 중입니다!",
        "desk_coord": {
          "x": 836,
          "y": 388,
          "w": 278,
          "h": 74,
          "layout": "wide",
          "shirt": "#0D9488"
        }
      },
      {
        "id": "ax",
        "number": "AX",
        "name": "AX Team (외부 자문)",
        "full_title": "AX. 외부 자문 [AX Team]",
        "wing": "PUBLISHING, AX & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "EXTERNAL ADVISORY · BRIDGE",
        "status": "working",
        "current_task": "AI·게임화·콘텐츠 전략 외부 자문 & [AX Team] ↔ [CEO 지식 도우미] 4자 협업 브릿지 정례 소재 공급 중",
        "recent_deliverables": [
          "공용 협업 브릿지(docs/ax/AX_TO_CEO_BRIEFING_BRIDGE.md) 기반 실무 인사이트·시각 비유 연계",
          "아트·룩뎁·커스텀 조립 UX 및 공동창업자 학습 덱 전략 자문 지원",
          "#13 CEO 지식 도우미 · #0 총괄디렉터와 4자 브리핑 파이프라인 가동"
        ],
        "owned_files": [
          "docs/ax/AX_TO_CEO_BRIEFING_BRIDGE.md"
        ],
        "speech_bubble": "외부 자문 AX Team입니다! 실무 인사이트를 CEO 지식 도우미 브릿지로 바로 넘겨드리고 있어요.",
        "desk_coord": {
          "x": 836,
          "y": 469,
          "w": 278,
          "h": 74,
          "layout": "wide",
          "shirt": "#8B5CF6"
        }
      }
    ]
  };

  let studioData = null;
  let activeFilter = 'all';
  let selectedDeskId = '0';
  let lightboxIndex = 0;

  function el(tag, attrs = {}, text = '') {
    const node = document.createElementNS(SVG_NS, tag);
    for (const [key, val] of Object.entries(attrs)) {
      node.setAttribute(key, String(val));
    }
    if (text) {
      node.textContent = text;
    }
    return node;
  }

  function resolvePlayLinks(data) {
    const winDownloadUrl =
      data.windows_download_url ||
      'https://github.com/emped-team/emped/releases/download/preview-win64/HeroCraft-win64.zip';
    const isFileProtocol = window.location.protocol === 'file:';
    const isLocalHost = window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1';
    const servedStandaloneFromSite = isLocalHost && !window.location.pathname.includes('/site/');
    const inStudioSubpath = window.location.pathname.includes('/studio');

    document.querySelectorAll('a.play-cta').forEach((anchor) => {
      anchor.setAttribute('href', winDownloadUrl);
      anchor.setAttribute('target', '_blank');
      anchor.setAttribute('rel', 'noopener');
    });

    const previewHref =
      isFileProtocol || servedStandaloneFromSite
        ? 'https://emped-team.github.io/emped/preview/'
        : inStudioSubpath
          ? '../preview/'
          : './preview/';
    document.querySelectorAll('a.web-preview-cta').forEach((anchor) => {
      anchor.setAttribute('href', previewHref);
      if (isFileProtocol || servedStandaloneFromSite) {
        anchor.setAttribute('target', '_blank');
        anchor.setAttribute('rel', 'noopener');
      }
    });
  }

  function hydrateMeta(data) {
    const navSprint = document.getElementById('nav-sprint-tag');
    const heroUpdated = document.getElementById('hero-updated-at');
    const statSprint = document.getElementById('stat-sprint');
    const statQa = document.getElementById('stat-qa');
    const statPerf = document.getElementById('stat-perf');
    const statDesks = document.getElementById('stat-desks');

    const internalCount = data.desks
      ? data.desks.filter((d) => /^\d+$/.test(String(d.id)) && String(d.id) !== '0').length
      : 16;
    const hasAx = data.desks ? data.desks.some((d) => String(d.id) === 'ax') : true;
    if (navSprint) navSprint.textContent = `${data.sprint.toUpperCase()} · ${internalCount}-DIV${hasAx ? ' + AX' : ''}`;
    if (heroUpdated) heroUpdated.textContent = `UPDATED: ${data.updated_at}`;
    if (statSprint) statSprint.textContent = data.sprint;
    if (statQa) statQa.textContent = data.qa_status;
    if (statPerf) statPerf.textContent = data.perf_ms;
    if (statDesks) statDesks.textContent = `${data.desks.length} / ${data.desks.length} ONLINE`;

    updateCountsUI(data);

    const footerRepo = document.getElementById('footer-repo-link');
    if (footerRepo && data.repo_url) {
      footerRepo.href = data.repo_url;
    }
  }

  function buildSvgDefs(svg) {
    const defs = el('defs');
    const pattern = el('pattern', {
      id: 'cad-dot-grid',
      width: 20,
      height: 20,
      patternUnits: 'userSpaceOnUse'
    });
    pattern.appendChild(el('circle', { cx: 10, cy: 10, r: 1, fill: '#202432' }));
    defs.appendChild(pattern);
    svg.appendChild(defs);
  }

  function renderStudioProps(svg, data) {
    const propsLayer = el('g', { class: 'studio-props', 'aria-hidden': 'true' });

    // Corridors & Architectural Doorway Arcs
    const corridors = el('g', { stroke: '#232837', 'stroke-width': 1, fill: 'none' });
    // Corridor dashed centerlines
    corridors.appendChild(el('line', { x1: 364, y1: 32, x2: 364, y2: 730, 'stroke-dasharray': '5 6' }));
    corridors.appendChild(el('line', { x1: 796, y1: 32, x2: 796, y2: 730, 'stroke-dasharray': '5 6' }));
    corridors.appendChild(el('line', { x1: 32, y1: 242, x2: 346, y2: 242, 'stroke-dasharray': '5 6' }));
    corridors.appendChild(el('line', { x1: 386, y1: 438, x2: 774, y2: 438, 'stroke-dasharray': '5 6' }));
    propsLayer.appendChild(corridors);

    // Door openings & swing arcs (CAD style)
    const doors = [
      // Zone 01 east door into vertical corridor
      { x1: 350, y1: 112, x2: 350, y2: 148, arc: 'M 350 112 A 36 36 0 0 1 314 148', lx1: 350, ly1: 112, lx2: 314, ly2: 112 },
      // Zone 02 east door
      { x1: 350, y1: 350, x2: 350, y2: 386, arc: 'M 350 350 A 36 36 0 0 1 314 386', lx1: 350, ly1: 350, lx2: 314, ly2: 350 },
      // Zone 03 west door
      { x1: 378, y1: 140, x2: 378, y2: 176, arc: 'M 378 140 A 36 36 0 0 0 414 176', lx1: 378, ly1: 140, lx2: 414, ly2: 140 },
      // Zone 04 west door
      { x1: 378, y1: 500, x2: 378, y2: 536, arc: 'M 378 500 A 36 36 0 0 0 414 536', lx1: 378, ly1: 500, lx2: 414, ly2: 500 },
      // Zone 05 west door
      { x1: 810, y1: 190, x2: 810, y2: 226, arc: 'M 810 190 A 36 36 0 0 0 846 226', lx1: 810, ly1: 190, lx2: 846, ly2: 190 }
    ];
    doors.forEach((d) => {
      propsLayer.appendChild(el('line', { x1: d.x1, y1: d.y1, x2: d.x2, y2: d.y2, stroke: '#0D0F14', 'stroke-width': 4 }));
      propsLayer.appendChild(el('path', { d: d.arc, fill: 'none', stroke: '#475569', 'stroke-width': 1, 'stroke-dasharray': '3 3' }));
      propsLayer.appendChild(el('line', { x1: d.lx1, y1: d.ly1, x2: d.lx2, y2: d.ly2, stroke: '#64748B', 'stroke-width': 1.5 }));
    });

    // Helper: Studio Plant (top-down leaves)
    const addPlant = (cx, cy, scale = 1) => {
      const g = el('g', { transform: `translate(${cx}, ${cy}) scale(${scale})` });
      g.appendChild(el('circle', { cx: 0, cy: 0, r: 12, fill: '#1B222C', stroke: '#334155', 'stroke-width': 1 }));
      const angles = [0, 60, 120, 180, 240, 300];
      angles.forEach((deg, idx) => {
        const rad = (deg * Math.PI) / 180;
        const lx = Math.cos(rad) * 8;
        const ly = Math.sin(rad) * 8;
        g.appendChild(el('ellipse', {
          cx: lx, cy: ly, rx: 6.5, ry: 3.5,
          fill: idx % 2 === 0 ? '#15803D' : '#16A34A',
          opacity: 0.9,
          transform: `rotate(${deg} ${lx} ${ly})`
        }));
      });
      g.appendChild(el('circle', { cx: 0, cy: 0, r: 3.5, fill: '#22C55E' }));
      propsLayer.appendChild(g);
    };

    // ZONE 01: Relay Monitor Wallboard + Plant (x: 248..336, y: 76..204)
    const z1Board = el('g');
    z1Board.appendChild(el('rect', { x: 242, y: 74, width: 96, height: 88, rx: 3, fill: '#111520', stroke: '#3D4B6A', 'stroke-width': 1.4 }));
    z1Board.appendChild(el('rect', { x: 247, y: 79, width: 86, height: 17, fill: '#1D4ED8', opacity: 0.95 }));
    z1Board.appendChild(el('text', { x: 290, y: 91, 'text-anchor': 'middle', fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, 'RELAY BOARD'));
    z1Board.appendChild(el('text', { x: 252, y: 113, fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 600 }, `QA: ${data.qa_status}`));
    z1Board.appendChild(el('text', { x: 252, y: 131, fill: '#4ADE80', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, 'FPS: 6.8ms'));
    z1Board.appendChild(el('text', { x: 252, y: 149, fill: '#FCA5A5', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, `SEATS: ${data.desks ? data.desks.length : 18}`));
    propsLayer.appendChild(z1Board);
    addPlant(314, 188, 0.95);

    // ZONE 02 Bottom Props (y: 634..724): Fight Stick Bench + Frame Whiteboard
    const z2Props = el('g');
    // Fight Stick Test Bench
    z2Props.appendChild(el('rect', { x: 42, y: 636, width: 136, height: 82, rx: 3, fill: '#171C28', stroke: '#3D4863', 'stroke-width': 1.3 }));
    z2Props.appendChild(el('text', { x: 110, y: 654, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, 'ARCADE TEST RIG'));
    // Two stick boxes
    [56, 118].forEach((bx) => {
      z2Props.appendChild(el('rect', { x: bx, y: 664, width: 46, height: 36, rx: 2, fill: '#0E1017', stroke: '#475569' }));
      z2Props.appendChild(el('circle', { cx: bx + 13, cy: 682, r: 5.2, fill: '#E5392D' }));
      z2Props.appendChild(el('circle', { cx: bx + 28, cy: 676, r: 2.5, fill: '#3B82F6' }));
      z2Props.appendChild(el('circle', { cx: bx + 36, cy: 676, r: 2.5, fill: '#22C55E' }));
      z2Props.appendChild(el('circle', { cx: bx + 28, cy: 686, r: 2.5, fill: '#F59E0B' }));
      z2Props.appendChild(el('circle', { cx: bx + 36, cy: 686, r: 2.5, fill: '#F8FAFC' }));
    });
    // Frame-Data Whiteboard
    z2Props.appendChild(el('rect', { x: 188, y: 636, width: 140, height: 82, rx: 3, fill: '#1D2333', stroke: '#4E5C7A', 'stroke-width': 1.3 }));
    z2Props.appendChild(el('text', { x: 198, y: 655, fill: '#93C5FD', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, 'FRAME / IPS SPEC'));
    z2Props.appendChild(el('text', { x: 198, y: 674, fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, 'HP 100 · SPD 5.5'));
    z2Props.appendChild(el('text', { x: 198, y: 691, fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, 'IPS: 5-HIT → KD'));
    z2Props.appendChild(el('text', { x: 198, y: 708, fill: '#4ADE80', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, 'WATCHDOG: ARMED'));
    propsLayer.appendChild(z2Props);

    // ZONE 03 Bottom Strip (y: 376..418, below Desk #16): 3D Turntable + Look-Dev Palette Swatches + Plant
    const z3Props = el('g');
    // Turntable
    z3Props.appendChild(el('rect', { x: 396, y: 376, width: 152, height: 42, rx: 3, fill: '#171C28', stroke: '#3D4863' }));
    z3Props.appendChild(el('circle', { cx: 418, cy: 397, r: 12, fill: '#0F131D', stroke: '#3B82F6', 'stroke-width': 1.4 }));
    z3Props.appendChild(el('circle', { cx: 418, cy: 397, r: 5, fill: '#60A5FA', opacity: 0.85 }));
    z3Props.appendChild(el('text', { x: 438, y: 393, fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, '3D TURNTABLE'));
    z3Props.appendChild(el('text', { x: 438, y: 409, fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.5 }, '53-BONE / 89-CLIP'));
    // Look-Dev Palette rail
    z3Props.appendChild(el('rect', { x: 558, y: 376, width: 162, height: 42, rx: 3, fill: '#171C28', stroke: '#3D4863' }));
    z3Props.appendChild(el('text', { x: 568, y: 392, fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.5, 'font-weight': 700 }, 'LOOK-DEV PALETTE'));
    ['#EDE6D8', '#F2C4A3', '#E5392D', '#1D4ED8', '#EC4899', '#231D2B'].forEach((hex, idx) => {
      z3Props.appendChild(el('rect', { x: 568 + idx * 23, y: 400, width: 17, height: 11, rx: 1, fill: hex, stroke: '#475569', 'stroke-width': 0.9 }));
    });
    propsLayer.appendChild(z3Props);
    addPlant(748, 397, 1.0);

    // ZONE 04 Bottom-Right Bay (x: 590..762, y: 608..704): Server Rack & Telemetry Bay
    const z4Rack = el('g');
    z4Rack.appendChild(el('rect', { x: 590, y: 608, width: 172, height: 96, rx: 3, fill: '#121621', stroke: '#3D4863', 'stroke-width': 1.5 }));
    z4Rack.appendChild(el('text', { x: 602, y: 627, fill: '#93C5FD', 'font-family': 'JetBrains Mono, monospace', 'font-size': 11, 'font-weight': 700 }, 'SERVER & PERF BAY'));
    [0, 1, 2].forEach((rIdx) => {
      const ry = 637 + rIdx * 21;
      z4Rack.appendChild(el('rect', { x: 602, y: ry, width: 148, height: 16, rx: 2, fill: '#1B2130', stroke: '#3D4863' }));
      z4Rack.appendChild(el('circle', {
        cx: 612, cy: ry + 8, r: 2.8,
        fill: rIdx === 1 ? '#3B82F6' : '#22C55E',
        class: rIdx % 2 === 0 ? 'server-blink-a' : 'server-blink-b'
      }));
      z4Rack.appendChild(el('circle', { cx: 622, cy: ry + 8, r: 2.8, fill: '#22C55E' }));
      z4Rack.appendChild(el('rect', { x: 634, y: ry + 5.5, width: 58, height: 5, rx: 1, fill: '#2E384E' }));
      z4Rack.appendChild(el('text', { x: 744, y: ry + 11.5, 'text-anchor': 'end', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.5, 'font-weight': 700 }, ['WEBGL2', '6.8MS', '0 LEAK'][rIdx]));
    });
    z4Rack.appendChild(el('text', { x: 580, y: 724, 'text-anchor': 'middle', fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 600 }, 'ARENA +40% · 4-MAT CEL · 27 SHADERS OK'));
    propsLayer.appendChild(z4Rack);

    // ZONE 05 Lounge Area (y: 554..726, below AX Desk): Brainstorm Table + Coffee Machine + Whiteboard + Plants
    const z5Lounge = el('g');
    // Brainstorm Round Table
    z5Lounge.appendChild(el('rect', { x: 836, y: 554, width: 142, height: 94, rx: 3, fill: '#161B26', stroke: '#364057' }));
    z5Lounge.appendChild(el('text', { x: 907, y: 570, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'IDEA TABLE'));
    // 4 Stools
    [[907, 581], [907, 639], [876, 610], [938, 610]].forEach(([sx, sy]) => {
      z5Lounge.appendChild(el('circle', { cx: sx, cy: sy, r: 7.5, fill: '#262D40', stroke: '#52607D' }));
    });
    // Round table surface
    z5Lounge.appendChild(el('circle', { cx: 907, cy: 610, r: 20, fill: '#2E2622', stroke: '#7B695B', 'stroke-width': 1.5 }));
    // Sticky notes on table
    z5Lounge.appendChild(el('rect', { x: 896, y: 600, width: 8, height: 8, fill: '#F59E0B', transform: 'rotate(-8 900 604)' }));
    z5Lounge.appendChild(el('rect', { x: 909, y: 602, width: 8, height: 8, fill: '#E5392D', transform: 'rotate(10 913 606)' }));
    z5Lounge.appendChild(el('rect', { x: 901, y: 613, width: 8, height: 8, fill: '#8B5CF6', transform: 'rotate(4 905 617)' }));

    // Espresso Coffee Bar
    z5Lounge.appendChild(el('rect', { x: 990, y: 554, width: 124, height: 94, rx: 3, fill: '#161B26', stroke: '#364057' }));
    z5Lounge.appendChild(el('text', { x: 1052, y: 570, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'ESPRESSO BAR'));
    // Countertop & coffee machine
    z5Lounge.appendChild(el('rect', { x: 1004, y: 578, width: 96, height: 32, rx: 2, fill: '#232837', stroke: '#52607D' }));
    z5Lounge.appendChild(el('rect', { x: 1014, y: 583, width: 42, height: 22, rx: 2, fill: '#11131A', stroke: '#E5392D', 'stroke-width': 1.2 }));
    z5Lounge.appendChild(el('circle', { cx: 1047, cy: 590, r: 2.5, fill: '#22C55E' }));
    // 2 Mugs
    z5Lounge.appendChild(el('circle', { cx: 1072, cy: 594, r: 5, fill: '#EDE6D8' }));
    z5Lounge.appendChild(el('circle', { cx: 1088, cy: 594, r: 5, fill: '#EC4899' }));
    z5Lounge.appendChild(el('text', { x: 1052, y: 626, 'text-anchor': 'middle', fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, '2-DEV FUEL'));
    z5Lounge.appendChild(el('text', { x: 1052, y: 641, 'text-anchor': 'middle', fill: '#94A3B8', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.2 }, 'NO CRUNCH SLEEP'));

    // Lounge Bottom Whiteboard & Plants
    z5Lounge.appendChild(el('rect', { x: 874, y: 658, width: 202, height: 68, rx: 3, fill: '#1D2333', stroke: '#52607D', 'stroke-width': 1.4 }));
    z5Lounge.appendChild(el('text', { x: 975, y: 676, 'text-anchor': 'middle', fill: '#FCA5A5', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 700 }, 'WHITEBOARD // ROADMAP'));
    z5Lounge.appendChild(el('text', { x: 975, y: 695, 'text-anchor': 'middle', fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'WAVE 12B · 16-DIV + AX'));
    z5Lounge.appendChild(el('text', { x: 975, y: 713, 'text-anchor': 'middle', fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, 'LOOK-DEV v3 · 16/16 QA'));
    propsLayer.appendChild(z5Lounge);

    addPlant(850, 692, 1.0);
    addPlant(1100, 692, 1.0);

    svg.appendChild(propsLayer);
  }

  const AGENT_SHORT_LABELS = {
    '0': '#00 총괄',
    '1': '#01 전투',
    '2': '#02 PVE',
    '3': '#03 보상',
    '4': '#04 3D모델',
    '5': '#05 아레나',
    '6': '#06 VFX',
    '7': '#07 리깅',
    '8': '#08 최적화',
    '9': '#09 UI·QA',
    '10': '#10 밸런스',
    '11': '#11 버그수정',
    '12': '#12 홍보',
    '13': '#13 CEO지식',
    '14': '#14 홈피',
    '15': '#15 영상캡처',
    '16': '#16 룩뎁',
    'ax': 'AX 자문팀'
  };

  const STUDIO_NAV_NODES = {
    L1: { x: 364, y: 130 },
    L2: { x: 364, y: 242 },
    L3: { x: 364, y: 438 },
    L4: { x: 364, y: 518 },
    L5: { x: 364, y: 706 },
    C3: { x: 580, y: 438 },
    R1: { x: 796, y: 208 },
    R3: { x: 796, y: 438 },
    R4: { x: 796, y: 598 },
    R5: { x: 796, y: 696 },
    P_ARC: { x: 145, y: 724 },
    P_PERF: { x: 675, y: 708 },
    P_TURN: { x: 472, y: 438 },
    P_PAL: { x: 642, y: 438 },
    P_IDEA: { x: 896, y: 634 },
    P_BRD: { x: 975, y: 652 },
    P_COF: { x: 1052, y: 620 }
  };

  const STUDIO_NAV_EDGES = {
    L1: ['L2'],
    L2: ['L1', 'L3'],
    L3: ['L2', 'L4', 'P_TURN', 'C3'],
    L4: ['L3', 'L5'],
    L5: ['L4', 'P_ARC', 'P_PERF'],
    C3: ['L3', 'P_TURN', 'P_PAL', 'R3'],
    R1: ['R3'],
    R3: ['R1', 'C3', 'P_PAL', 'R4'],
    R4: ['R3', 'R5', 'P_IDEA', 'P_BRD', 'P_COF'],
    R5: ['R4', 'P_PERF'],
    P_ARC: ['L5'],
    P_PERF: ['L5', 'R5'],
    P_TURN: ['L3', 'C3'],
    P_PAL: ['C3', 'R3'],
    P_IDEA: ['R4', 'P_BRD', 'P_COF'],
    P_BRD: ['R4', 'P_IDEA', 'P_COF'],
    P_COF: ['R4', 'P_IDEA', 'P_BRD']
  };

  const STROLL_SPOTS = {
    coffee1: { x: 1052, y: 608, act: '에스프레소' },
    coffee2: { x: 1052, y: 612, act: '커피 수혈' },
    idea1: { x: 896, y: 634, act: '수다 타임' },
    idea2: { x: 930, y: 638, act: '아이디어 구경' },
    board: { x: 975, y: 652, act: '로드맵 체크' },
    boardReels: { x: 676, y: 724, act: '릴스 휴식' },
    turntable: { x: 472, y: 432, act: '턴테이블 구경' },
    palette: { x: 642, y: 432, act: '색감 감상' },
    arcade: { x: 145, y: 724, act: '오락실 한판' },
    perf: { x: 676, y: 724, act: '서버 산책' },
    hallL: { x: 364, y: 268, act: '복도 어슬렁' },
    hallR: { x: 796, y: 310, act: '기지개 켜기' }
  };

  const DESK_STROLL_LOOPS = {
    '0': ['coffee2', 'hallR', 'board', 'hallL'],
    '1': ['arcade', 'hallL', 'coffee1', 'idea2'],
    '2': ['perf', 'idea1', 'coffee2', 'hallL'],
    '3': ['idea1', 'coffee2', 'board', 'hallR'],
    '4': ['turntable', 'palette', 'coffee1', 'hallL'],
    '5': ['palette', 'turntable', 'coffee2', 'hallR'],
    '6': ['palette', 'turntable', 'idea2', 'coffee2'],
    '7': ['hallR', 'perf', 'coffee1', 'turntable'],
    '8': ['perf', 'arcade', 'coffee2', 'hallR'],
    '9': ['coffee1', 'board', 'hallR', 'turntable'],
    '10': ['arcade', 'idea2', 'coffee1', 'hallL'],
    '11': ['arcade', 'hallL', 'perf', 'idea1'],
    '12': ['coffee1', 'board', 'idea2', 'hallR'],
    '13': ['idea2', 'coffee1', 'board', 'turntable'],
    '14': ['board', 'coffee2', 'palette', 'hallR'],
    '15': ['boardReels', 'coffee2', 'turntable', 'hallR'],
    '16': ['palette', 'turntable', 'coffee1', 'hallR'],
    'ax': ['idea1', 'board', 'coffee2', 'hallR']
  };

  let roamingRafId = null;
  let agentStates = new Map();
  let deskNodesById = new Map();
  let roamerNodesById = new Map();

  function getDeskSeatAnchor(desk) {
    const { x, y, w, h, layout } = desk.desk_coord;
    if (layout === 'wide') {
      const cy = y + h / 2 - (h <= 84 ? 1 : 2);
      return { x: x + 42, y: cy + 12, rigX: x + 42, rigY: cy, compact: false };
    }
    const cy = y + h / 2 - 4;
    return { x: x + w / 2, y: cy + 9, rigX: x + w / 2, rigY: cy, compact: true };
  }

  function getZoneDoorPoint(desk) {
    switch (desk.zone_id) {
      case 'command_bridge':
        return { x: 356, y: 130, node: 'L1' };
      case 'combat_lab':
        return { x: 356, y: 368, node: 'L3' };
      case 'art_atelier':
        if (String(desk.id) === '16') {
          return { x: 580, y: 424, node: 'C3' };
        }
        return { x: 372, y: 158, node: 'L1' };
      case 'content_engine':
        return { x: 372, y: 518, node: 'L4' };
      case 'publishing_lounge':
        if (String(desk.id) === '15' || String(desk.id) === 'ax') {
          return { x: 802, y: 506, node: 'R4' };
        }
        return { x: 802, y: 208, node: 'R1' };
      default:
        return { x: 580, y: 438, node: 'C3' };
    }
  }

  function findNearestNavNode(pt) {
    let bestKey = 'C3';
    let bestDist = Infinity;
    for (const [key, node] of Object.entries(STUDIO_NAV_NODES)) {
      const d = Math.hypot(node.x - pt.x, node.y - pt.y);
      if (d < bestDist) {
        bestDist = d;
        bestKey = key;
      }
    }
    return bestKey;
  }

  function bfsNavNodes(startKey, endKey) {
    if (startKey === endKey) return [startKey];
    const queue = [[startKey]];
    const visited = new Set([startKey]);
    while (queue.length > 0) {
      const path = queue.shift();
      const tail = path[path.length - 1];
      const neighbors = STUDIO_NAV_EDGES[tail] || [];
      for (const next of neighbors) {
        if (next === endKey) return path.concat(next);
        if (!visited.has(next)) {
          visited.add(next);
          queue.push(path.concat(next));
        }
      }
    }
    return [startKey, endKey];
  }

  function buildCorridorPath(fromPt, toPt, options = {}) {
    const startKey = options.startNode || findNearestNavNode(fromPt);
    const endKey = options.endNode || findNearestNavNode(toPt);
    const navKeys = bfsNavNodes(startKey, endKey);

    const pts = [];
    const pushUnique = (pt) => {
      const prev = pts[pts.length - 1];
      if (!prev || Math.hypot(pt.x - prev.x, pt.y - prev.y) > 4) {
        pts.push({ x: pt.x, y: pt.y });
      }
    };

    if (options.exitDoor) pushUnique(options.exitDoor);
    navKeys.forEach((k) => {
      if (STUDIO_NAV_NODES[k]) pushUnique(STUDIO_NAV_NODES[k]);
    });
    if (options.entryDoor) pushUnique(options.entryDoor);
    pushUnique(toPt);
    return pts;
  }

  function renderDeskRigSlot(rigSlot, desk, isSeated) {
    rigSlot.innerHTML = '';
    const seat = getDeskSeatAnchor(desk);
    const shirt = (desk.desk_coord && desk.desk_coord.shirt) || '#3B82F6';
    const isWorking = desk.status === 'working';
    const isShipped = desk.status === 'shipped';

    const rig = el('g', { transform: `translate(${seat.rigX}, ${seat.rigY})`, 'aria-hidden': 'true' });

    // Monitor screen (top)
    rig.appendChild(el('rect', {
      x: -24, y: -18, width: 48, height: 14, rx: 2,
      fill: isSeated && isWorking ? '#0E1722' : '#0A0D14',
      stroke: isSeated && isWorking ? '#34D399' : '#52607D',
      'stroke-width': 1.1
    }));

    // Monitor code/activity lines (pulses when actively working & seated!)
    const screenContent = el('g', { class: isSeated && isWorking ? 'screen-glow' : '' });
    screenContent.appendChild(el('line', {
      x1: -18, y1: -13, x2: 6, y2: -13,
      stroke: isWorking ? '#22C55E' : '#3B82F6',
      'stroke-width': 1.8
    }));
    screenContent.appendChild(el('line', {
      x1: -18, y1: -9, x2: 15, y2: -9,
      stroke: isWorking ? '#86EFAC' : '#64748B',
      'stroke-width': 1.3
    }));
    rig.appendChild(screenContent);

    // Keyboard
    rig.appendChild(el('rect', { x: -16, y: 0, width: 32, height: 6, rx: 1, fill: '#2A3142', stroke: '#475569', 'stroke-width': 0.8 }));

    // Chair back behind developer
    rig.appendChild(el('rect', { x: -12, y: 18, width: 24, height: 6, rx: 3, fill: '#11131A', stroke: '#475569', 'stroke-width': 1 }));

    if (!isSeated) {
      // Empty swivel chair cushion (developer is currently out strolling or dashing!)
      rig.appendChild(el('rect', {
        x: -10, y: 10, width: 20, height: 9, rx: 4,
        fill: '#1D2332', stroke: '#475569', 'stroke-width': 1, 'stroke-dasharray': '2 2'
      }));
    } else {
      // Seated Developer Shoulders
      rig.appendChild(el('rect', { x: -13, y: 9, width: 26, height: 11, rx: 5, fill: shirt, stroke: '#0D0F14', 'stroke-width': 1 }));

      // Left & Right typing hands
      rig.appendChild(el('circle', { cx: -7, cy: 6, r: 2.5, fill: '#F3D2B3', class: 'hand-left' }));
      rig.appendChild(el('circle', { cx: 7, cy: 6, r: 2.5, fill: '#F3D2B3', class: 'hand-right' }));

      // Head & Hair
      rig.appendChild(el('circle', { cx: 0, cy: 13, r: 6.2, fill: '#F3D2B3', stroke: '#0D0F14', 'stroke-width': 1 }));
      rig.appendChild(el('path', { d: 'M -6.2 13 A 6.2 6.2 0 0 1 6.2 13 L 6.2 10 Q 0 7 -6.2 10 Z', fill: '#14151A' }));

      // Subtle floating "타닥" typing indicator when actively working at desk
      if (isWorking) {
        const clack = el('g', { class: 'typing-clack' });
        const clackX = seat.compact ? 43 : 0;
        const clackY = seat.compact ? -1 : -23;
        clack.appendChild(el('text', {
          class: 'typing-clack-txt',
          x: clackX, y: clackY,
          'text-anchor': 'middle'
        }, '타닥'));
        rig.appendChild(clack);
      }
    }

    // Tiny coffee mug or shipped badge on desk side
    if (isShipped) {
      rig.appendChild(el('circle', { cx: 22, cy: 1, r: 4.5, fill: '#1D4ED8' }));
      rig.appendChild(el('path', { d: 'M 19.8 1 L 21.3 2.5 L 24.4 -0.8', fill: 'none', stroke: '#FFFFFF', 'stroke-width': 1.3, 'stroke-linecap': 'round' }));
    } else if (!seat.compact) {
      rig.appendChild(el('circle', { cx: 23, cy: 2, r: 3.5, fill: '#F5F3EE' }));
    }

    rigSlot.appendChild(rig);
  }

  function refreshDeskVisualNode(desk) {
    const refs = deskNodesById.get(String(desk.id));
    if (!refs) return;
    const meta = STATUS_META[desk.status] || STATUS_META.standby;
    const isWorking = desk.status === 'working';
    const agent = agentStates.get(String(desk.id));
    const isSeated = agent ? agent.mode === 'seated' : isWorking;

    refs.g.setAttribute('data-status', desk.status);
    refs.g.classList.toggle('is-seated', isSeated);
    refs.g.setAttribute('aria-label', `${desk.full_title}, 구역 ${desk.wing}, 상태 ${meta.kr}`);

    if (refs.pulseRing) {
      refs.pulseRing.style.display = isWorking ? '' : 'none';
      refs.pulseRing.setAttribute('fill', meta.color);
    }
    refs.ledCircle.setAttribute('fill', meta.color);
    refs.statusTxt.setAttribute('fill', meta.color);
    refs.statusTxt.textContent = meta.label;

    renderDeskRigSlot(refs.rigSlot, desk, isSeated);

    if (refs.seatedPop) {
      const showPop = agent && agent.seatedPopTimer > 0 && isSeated;
      refs.seatedPop.setAttribute('opacity', showPop ? '1' : '0');
    }
  }

  function renderDeskNode(svg, desk) {
    const { x, y, w, h, layout } = desk.desk_coord;
    const meta = STATUS_META[desk.status] || STATUS_META.standby;
    const isWorking = desk.status === 'working';

    const g = el('g', {
      class: 'desk-node',
      'data-id': desk.id,
      'data-status': desk.status,
      role: 'button',
      tabindex: '0',
      'aria-label': `${desk.full_title}, 구역 ${desk.wing}, 상태 ${meta.kr}`
    });

    // Outer desk frame
    g.appendChild(el('rect', {
      class: 'desk-shell',
      x, y, width: w, height: h, rx: 4
    }));

    const rigSlot = el('g', { class: 'desk-rig-slot' });
    g.appendChild(rigSlot);

    let pulseRing = null;
    let ledCircle = null;
    let statusTxt = null;

    if (layout === 'wide') {
      const isSlim = h <= 84;
      g.appendChild(el('line', {
        x1: x + 78, y1: y + 10, x2: x + 78, y2: y + h - 10,
        stroke: '#364057', 'stroke-width': 1.2
      }));
      g.appendChild(el('text', { class: 'desk-num', x: x + 88, y: y + (isSlim ? 21 : 24) }, `#${desk.number}`));

      const ledX = x + w - 82;
      const ledY = y + (isSlim ? 16 : 19);
      pulseRing = el('circle', {
        class: 'led-pulse-ring',
        cx: ledX, cy: ledY, r: 4.2, fill: meta.color
      });
      if (!isWorking) pulseRing.style.display = 'none';
      g.appendChild(pulseRing);

      ledCircle = el('circle', { cx: ledX, cy: ledY, r: 4, fill: meta.color });
      g.appendChild(ledCircle);

      statusTxt = el('text', {
        class: 'desk-status-txt',
        x: ledX + 8, y: y + (isSlim ? 20 : 23),
        fill: meta.color
      }, meta.label);
      g.appendChild(statusTxt);

      g.appendChild(el('text', {
        class: 'desk-name',
        x: x + 88, y: y + (isSlim ? 45 : 51)
      }, desk.name));

      g.appendChild(el('text', {
        class: 'desk-role',
        x: x + 88, y: y + (isSlim ? 66 : 73)
      }, desk.role_tag));
    } else {
      g.appendChild(el('text', { class: 'desk-num', x: x + 11, y: y + 22 }, `#${desk.number}`));

      const ledX = x + w - 74;
      const ledY = y + 18;
      pulseRing = el('circle', {
        class: 'led-pulse-ring',
        cx: ledX, cy: ledY, r: 4, fill: meta.color
      });
      if (!isWorking) pulseRing.style.display = 'none';
      g.appendChild(pulseRing);

      ledCircle = el('circle', { cx: ledX, cy: ledY, r: 3.8, fill: meta.color });
      g.appendChild(ledCircle);

      statusTxt = el('text', {
        class: 'desk-status-txt',
        x: ledX + 7.5, y: y + 21.5,
        fill: meta.color
      }, meta.label);
      g.appendChild(statusTxt);

      g.appendChild(el('text', {
        class: 'desk-name',
        x: x + w / 2, y: y + h - 11,
        'text-anchor': 'middle'
      }, desk.name));
    }

    // "착석!" pop badge shown briefly when agent finishes dashing back into chair
    const seat = getDeskSeatAnchor(desk);
    const seatedPop = el('g', {
      class: 'seated-pop-group',
      transform: `translate(${seat.rigX}, ${seat.rigY - 26})`,
      opacity: 0,
      'aria-hidden': 'true'
    });
    seatedPop.appendChild(el('rect', {
      x: -20, y: -11, width: 40, height: 16, rx: 3,
      fill: '#15803D', stroke: '#86EFAC', 'stroke-width': 1.1
    }));
    seatedPop.appendChild(el('text', {
      x: 0, y: 0.5, 'text-anchor': 'middle',
      fill: '#FFFFFF', 'font-family': 'Pretendard Variable, Pretendard, sans-serif',
      'font-size': 10, 'font-weight': 800
    }, '착석!'));
    g.appendChild(seatedPop);

    deskNodesById.set(String(desk.id), {
      g,
      rigSlot,
      pulseRing,
      ledCircle,
      statusTxt,
      seatedPop
    });

    // Event bindings
    g.addEventListener('click', () => selectDesk(desk.id));
    g.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter' || ev.key === ' ') {
        ev.preventDefault();
        selectDesk(desk.id);
      }
    });
    g.addEventListener('mouseenter', () => showSpeechBubble(desk, g));
    g.addEventListener('focus', () => showSpeechBubble(desk, g));
    g.addEventListener('mouseleave', hideSpeechBubble);
    g.addEventListener('blur', hideSpeechBubble);

    svg.appendChild(g);
    refreshDeskVisualNode(desk);
  }

  function renderFloorplan(data) {
    const svg = document.getElementById('floorplan-svg');
    if (!svg) return;
    svg.innerHTML = '';
    deskNodesById.clear();
    roamerNodesById.clear();
    agentStates.clear();

    buildSvgDefs(svg);

    // Architectural Blueprint Base
    svg.appendChild(el('rect', { x: 0, y: 0, width: 1160, height: 760, fill: '#0D0F14' }));
    svg.appendChild(el('rect', { x: 0, y: 0, width: 1160, height: 760, fill: 'url(#cad-dot-grid)' }));

    // Outer boundary frame
    svg.appendChild(el('rect', { x: 8, y: 8, width: 1144, height: 744, fill: 'none', stroke: '#232837', 'stroke-width': 1 }));

    const zoneAccents = {
      'ZONE 01': '#E5392D',
      'ZONE 02': '#3B82F6',
      'ZONE 03': '#F59E0B',
      'ZONE 04': '#10B981',
      'ZONE 05': '#06B6D4'
    };
    const zoneShortEn = {
      'ZONE 01': 'BRIDGE',
      'ZONE 02': 'COMBAT LAB',
      'ZONE 03': 'ART ATELIER',
      'ZONE 04': 'ENGINE ROOM',
      'ZONE 05': 'LOUNGE'
    };
    const roomsLayer = el('g', { class: 'studio-zones' });
    data.zones.forEach((zone) => {
      const accent = zoneAccents[zone.code] || '#60A5FA';
      const shortEn = zoneShortEn[zone.code] || zone.name;
      const zGroup = el('g');
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: zone.h, rx: 3,
        fill: '#141822', stroke: '#46526E', 'stroke-width': 2
      }));
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: 36, rx: 2,
        fill: '#1E2434', stroke: '#46526E', 'stroke-width': 1
      }));
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: 3.5, rx: 1,
        fill: accent
      }));
      const zoneNum = zone.code.replace('ZONE ', '');
      zGroup.appendChild(el('rect', {
        x: zone.x + 9, y: zone.y + 9, width: 26, height: 19, rx: 2,
        fill: accent
      }));
      zGroup.appendChild(el('text', {
        x: zone.x + 22, y: zone.y + 22.5,
        'text-anchor': 'middle',
        fill: '#FFFFFF',
        'font-family': 'JetBrains Mono, monospace',
        'font-size': 11,
        'font-weight': 700
      }, zoneNum));

      zGroup.appendChild(el('text', {
        x: zone.x + 42, y: zone.y + 23.5,
        fill: '#FFFFFF',
        'font-family': 'Pretendard Variable, Pretendard, sans-serif',
        'font-size': 13.5,
        'font-weight': 800
      }, zone.kr_name));

      zGroup.appendChild(el('text', {
        x: zone.x + zone.w - 10, y: zone.y + 22.5,
        'text-anchor': 'end',
        fill: '#94A3B8',
        'font-family': 'JetBrains Mono, monospace',
        'font-size': 10,
        'font-weight': 700
      }, shortEn));

      roomsLayer.appendChild(zGroup);
    });
    svg.appendChild(roomsLayer);

    // Render Doors, Furniture, Server Rack, Espresso Bar, Plants
    renderStudioProps(svg, data);

    // Initialize runtime state per desk BEFORE rendering desks & roamers
    data.desks.forEach((desk, idx) => {
      desk._restStatus = desk.status === 'working' ? 'standby' : desk.status;
      const seat = getDeskSeatAnchor(desk);
      const isWorking = desk.status === 'working';
      const loopKeys = DESK_STROLL_LOOPS[String(desk.id)] || ['coffee1', 'hallR', 'turntable', 'hallL'];
      const loopPts = loopKeys.map((k) => STROLL_SPOTS[k] || STROLL_SPOTS.coffee1);
      const startSpot = loopPts[0];

      agentStates.set(String(desk.id), {
        desk,
        mode: isWorking ? 'seated' : 'strolling',
        x: isWorking ? seat.x : startSpot.x,
        y: isWorking ? seat.y : startSpot.y,
        seatX: seat.x,
        seatY: seat.y,
        strollSpeed: 35 + (idx % 4) * 3,
        dashSpeed: 245,
        loopPts,
        spotIdx: 0,
        waypoints: [],
        pauseLeft: isWorking ? 0 : 1.0 + (idx % 5) * 0.65,
        currentAct: isWorking ? '' : startSpot.act,
        leaveBubbleTimer: 0,
        seatedPopTimer: 0,
        phase: idx * 1.15
      });
    });

    // Render all 16 Interactive Desks
    data.desks.forEach((desk) => renderDeskNode(svg, desk));

    // Render All 16 Staff Agents in Roaming Layer (visible when strolling/leaving/dashing!)
    renderRoamingStaff(svg, data);
  }

  function createRoamerNode(desk, agent) {
    const shirt = (desk.desk_coord && desk.desk_coord.shirt) || '#3B82F6';
    const label = AGENT_SHORT_LABELS[String(desk.id)] || `#${desk.number} ${desk.name}`;

    const g = el('g', {
      class: 'roamer-node',
      'data-id': desk.id,
      'data-status': desk.status,
      transform: `translate(${agent.x.toFixed(1)}, ${agent.y.toFixed(1)})`,
      role: 'button',
      tabindex: '0',
      'aria-label': `${desk.full_title} 오피스 이동 중`
    });
    if (agent.mode === 'seated') {
      g.style.display = 'none';
    }

    // Dash Dust Puffs & Speed Streaks (shown only when dashing back to seat!)
    const dustGroup = el('g', { opacity: 0, 'aria-hidden': 'true' });
    dustGroup.appendChild(el('circle', { class: 'dash-dust-a', cx: -14, cy: 11, r: 4.5, fill: '#F5F3EE', opacity: 0.78 }));
    dustGroup.appendChild(el('circle', { class: 'dash-dust-b', cx: -22, cy: 8, r: 3.4, fill: '#E2E8F0', opacity: 0.62 }));
    dustGroup.appendChild(el('line', { x1: -12, y1: -2, x2: -26, y2: -2, stroke: '#FCA5A5', 'stroke-width': 1.8, 'stroke-linecap': 'round' }));
    dustGroup.appendChild(el('line', { x1: -14, y1: 4, x2: -29, y2: 4, stroke: '#FDE68A', 'stroke-width': 1.5, 'stroke-linecap': 'round' }));
    g.appendChild(dustGroup);

    // Ground shadow
    g.appendChild(el('ellipse', { cx: 0, cy: 13, rx: 10, ry: 4.5, fill: '#000000', opacity: 0.45 }));

    // Animated walking/sprinting feet
    const footL = el('circle', { cx: -4, cy: 11, r: 2.7, fill: '#0F172A', stroke: '#64748B', 'stroke-width': 0.8 });
    const footR = el('circle', { cx: 4, cy: 11, r: 2.7, fill: '#0F172A', stroke: '#64748B', 'stroke-width': 0.8 });
    g.appendChild(footL);
    g.appendChild(footR);

    // Character body sub-group (bob + lean when dashing)
    const body = el('g');
    body.appendChild(el('rect', { x: -8.5, y: -1, width: 17, height: 12, rx: 5, fill: shirt, stroke: '#0B0D14', 'stroke-width': 1.2 }));
    body.appendChild(el('circle', { cx: -9.5, cy: 4, r: 2.5, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 0.8 }));
    body.appendChild(el('circle', { cx: 9.5, cy: 4, r: 2.5, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 0.8 }));
    body.appendChild(el('circle', { cx: 0, cy: -6.5, r: 6.8, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 1.1 }));
    body.appendChild(el('path', { d: 'M -6.8 -6.5 A 6.8 6.8 0 0 1 6.8 -6.5 L 6.8 -9.5 Q 0 -13 -6.8 -9.5 Z', fill: '#14151A' }));
    body.appendChild(el('circle', { cx: -2.2, cy: -5.5, r: 1, fill: '#14151A' }));
    body.appendChild(el('circle', { cx: 2.2, cy: -5.5, r: 1, fill: '#14151A' }));
    g.appendChild(body);

    // High-contrast floating name tag above head
    const tagW = label.length > 7 ? 84 : 72;
    g.appendChild(el('rect', {
      class: 'roamer-tag-bg',
      x: -tagW / 2, y: -33, width: tagW, height: 17, rx: 3,
      fill: '#0B0E17', stroke: shirt, 'stroke-width': 1.3
    }));
    g.appendChild(el('text', {
      class: 'roamer-tag-txt',
      x: 0, y: -21, 'text-anchor': 'middle'
    }, label));

    // Hangout activity chip when paused strolling
    const actGroup = el('g', { opacity: agent.mode === 'strolling' && agent.currentAct ? 0.96 : 0 });
    actGroup.appendChild(el('rect', {
      x: -38, y: -51, width: 76, height: 15, rx: 2,
      fill: '#1E2434', stroke: '#F59E0B', 'stroke-width': 0.9
    }));
    const actTxt = el('text', {
      class: 'roamer-act-txt',
      x: 0, y: -40.5, 'text-anchor': 'middle'
    }, agent.currentAct || '');
    actGroup.appendChild(actTxt);
    g.appendChild(actGroup);

    // Comic "도도도도!" Dash Bubble
    const dashGroup = el('g', { opacity: 0 });
    dashGroup.appendChild(el('rect', {
      x: -34, y: -53, width: 68, height: 17, rx: 3,
      fill: '#E5392D', stroke: '#FEF08A', 'stroke-width': 1.3
    }));
    dashGroup.appendChild(el('text', {
      class: 'roamer-dash-txt',
      x: 0, y: -41, 'text-anchor': 'middle'
    }, '도도도도!'));
    g.appendChild(dashGroup);

    // "휴식~" Leaving Bubble
    const leaveGroup = el('g', { opacity: 0 });
    leaveGroup.appendChild(el('rect', {
      x: -24, y: -51, width: 48, height: 15, rx: 3,
      fill: '#1D4ED8', stroke: '#93C5FD', 'stroke-width': 1.0
    }));
    leaveGroup.appendChild(el('text', {
      class: 'roamer-dash-txt',
      x: 0, y: -40.5, 'text-anchor': 'middle'
    }, '휴식~'));
    g.appendChild(leaveGroup);

    g.addEventListener('click', () => selectDesk(desk.id));
    g.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter' || ev.key === ' ') {
        ev.preventDefault();
        selectDesk(desk.id);
      }
    });
    g.addEventListener('mouseenter', () => showSpeechBubble(desk, g));
    g.addEventListener('mouseleave', hideSpeechBubble);

    return { g, dustGroup, body, footL, footR, actGroup, actTxt, dashGroup, leaveGroup };
  }

  function renderRoamingStaff(svg, data) {
    if (roamingRafId) {
      cancelAnimationFrame(roamingRafId);
      roamingRafId = null;
    }

    const layer = el('g', { id: 'roaming-staff-layer', class: 'roaming-staff-layer' });

    data.desks.forEach((desk) => {
      const agent = agentStates.get(String(desk.id));
      if (!agent) return;
      const refs = createRoamerNode(desk, agent);
      roamerNodesById.set(String(desk.id), refs);
      layer.appendChild(refs.g);
    });

    svg.appendChild(layer);

    if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      return;
    }

    let lastTs = performance.now();
    const tick = (now) => {
      const dt = Math.min(0.05, Math.max(0.001, (now - lastTs) / 1000));
      lastTs = now;

      for (const agent of agentStates.values()) {
        const refs = roamerNodesById.get(String(agent.desk.id));
        if (!refs) continue;

        if (agent.seatedPopTimer > 0) {
          agent.seatedPopTimer = Math.max(0, agent.seatedPopTimer - dt);
          if (agent.seatedPopTimer === 0) {
            refreshDeskVisualNode(agent.desk);
          }
        }

        if (agent.mode === 'seated') {
          if (refs.g.style.display !== 'none') {
            refs.g.style.display = 'none';
          }
          continue;
        }

        if (refs.g.style.display === 'none') {
          refs.g.style.display = '';
        }

        const isDashing = agent.mode === 'dashing';
        const isLeaving = agent.mode === 'leaving';
        refs.g.classList.toggle('is-dashing', isDashing);

        if (agent.leaveBubbleTimer > 0) {
          agent.leaveBubbleTimer = Math.max(0, agent.leaveBubbleTimer - dt);
        }

        // Handle idle pause while strolling at a hangout spot
        if (agent.mode === 'strolling' && agent.pauseLeft > 0) {
          agent.pauseLeft -= dt;
          refs.body.setAttribute('transform', 'translate(0, 0)');
          refs.footL.setAttribute('cy', '11');
          refs.footR.setAttribute('cy', '11');
          refs.dustGroup.setAttribute('opacity', '0');
          refs.dashGroup.setAttribute('opacity', '0');
          refs.leaveGroup.setAttribute('opacity', '0');

          if (agent.currentAct) {
            refs.actTxt.textContent = agent.currentAct;
            refs.actGroup.setAttribute('opacity', '0.96');
          } else {
            refs.actGroup.setAttribute('opacity', '0');
          }

          if (agent.pauseLeft <= 0) {
            const curSpot = agent.loopPts[agent.spotIdx];
            const nextIdx = (agent.spotIdx + 1) % agent.loopPts.length;
            const nextSpot = agent.loopPts[nextIdx];
            agent.spotIdx = nextIdx;
            agent.currentAct = nextSpot.act;
            agent.waypoints = buildCorridorPath(curSpot, nextSpot);
          }
          continue;
        }

        // Ensure strolling agents always have a next waypoint
        if (agent.waypoints.length === 0) {
          const nextIdx = (agent.spotIdx + 1) % agent.loopPts.length;
          const nextSpot = agent.loopPts[nextIdx];
          agent.spotIdx = nextIdx;
          agent.currentAct = nextSpot.act;
          agent.waypoints = buildCorridorPath({ x: agent.x, y: agent.y }, nextSpot);
        }

        const target = agent.waypoints[0];
        const dx = target.x - agent.x;
        const dy = target.y - agent.y;
        const dist = Math.hypot(dx, dy);
        const speed = isDashing ? agent.dashSpeed : (isLeaving ? agent.strollSpeed * 1.25 : agent.strollSpeed);
        const step = speed * dt;

        // UI Bubble & Dust visibility during motion
        refs.actGroup.setAttribute('opacity', '0');
        refs.dashGroup.setAttribute('opacity', isDashing ? '1' : '0');
        refs.leaveGroup.setAttribute('opacity', !isDashing && agent.leaveBubbleTimer > 0 ? '1' : '0');
        refs.dustGroup.setAttribute('opacity', isDashing ? '0.95' : '0');

        if (isDashing && dist > 1) {
          // Flip dust trail behind movement direction
          const dustDir = dx < -1 ? -1 : 1;
          refs.dustGroup.setAttribute('transform', `scale(${dustDir}, 1)`);
        }

        if (dist <= step + 0.8) {
          agent.x = target.x;
          agent.y = target.y;
          agent.waypoints.shift();

          if (agent.waypoints.length === 0) {
            if (isDashing) {
              // Arrived right back at own desk seat! Snap into seated working mode!
              agent.mode = 'seated';
              agent.seatedPopTimer = 1.4;
              refs.g.style.display = 'none';
              refs.g.classList.remove('is-dashing');
              refs.dustGroup.setAttribute('opacity', '0');
              refs.dashGroup.setAttribute('opacity', '0');
              refreshDeskVisualNode(agent.desk);
              if (String(selectedDeskId) === String(agent.desk.id)) {
                updateInspector(agent.desk);
              }
              continue;
            } else {
              // Arrived at hangout spot (either from 'leaving' or 'strolling')
              agent.mode = 'strolling';
              agent.pauseLeft = 2.2 + ((Number(agent.desk.id) || 0) % 4) * 0.5;
            }
          }
        } else {
          agent.x += (dx / dist) * step;
          agent.y += (dy / dist) * step;
          agent.phase += dt * (isDashing ? 32 : 11);
          const stride = Math.sin(agent.phase);
          const bob = Math.abs(stride) * (isDashing ? -2.8 : -1.8);
          const leanDeg = isDashing ? (dx >= 0 ? 12 : -12) : 0;
          refs.body.setAttribute('transform', `translate(0, ${bob.toFixed(2)}) rotate(${leanDeg})`);
          refs.footL.setAttribute('cy', (11 + stride * (isDashing ? 3.8 : 2.4)).toFixed(1));
          refs.footR.setAttribute('cy', (11 - stride * (isDashing ? 3.8 : 2.4)).toFixed(1));
        }

        refs.g.setAttribute('transform', `translate(${agent.x.toFixed(1)}, ${agent.y.toFixed(1)})`);
      }

      roamingRafId = requestAnimationFrame(tick);
    };

    roamingRafId = requestAnimationFrame(tick);
  }

  function updateCountsUI(data) {
    const counts = { all: data.desks.length, working: 0, shipped: 0, standby: 0 };
    data.desks.forEach((d) => {
      if (counts[d.status] !== undefined) counts[d.status] += 1;
    });

    const mapIds = [
      ['count-working', counts.working],
      ['count-shipped', counts.shipped],
      ['count-standby', counts.standby],
      ['pill-all', counts.all],
      ['pill-working', counts.working],
      ['pill-shipped', counts.shipped],
      ['pill-standby', counts.standby]
    ];
    mapIds.forEach(([id, value]) => {
      const node = document.getElementById(id);
      if (node) node.textContent = String(value);
    });
  }

  function setDeskWorking(deskId, shouldWork) {
    if (!studioData) return;
    const desk = studioData.desks.find((d) => String(d.id) === String(deskId));
    if (!desk) return;
    const agent = agentStates.get(String(desk.id));
    const door = getZoneDoorPoint(desk);
    const seat = getDeskSeatAnchor(desk);

    if (shouldWork) {
      desk.status = 'working';
      if (agent) {
        if (agent.mode !== 'seated') {
          agent.mode = 'dashing';
          agent.pauseLeft = 0;
          agent.leaveBubbleTimer = 0;
          const distToSeat = Math.hypot(seat.x - agent.x, seat.y - agent.y);
          if (distToSeat < 110) {
            agent.waypoints = [{ x: seat.x, y: seat.y }];
          } else {
            agent.waypoints = buildCorridorPath(
              { x: agent.x, y: agent.y },
              { x: seat.x, y: seat.y },
              { endNode: door.node, entryDoor: { x: door.x, y: door.y } }
            );
          }
        }
      }
    } else {
      desk.status = desk._restStatus || 'standby';
      if (agent) {
        if (agent.mode === 'seated') {
          agent.x = seat.x;
          agent.y = seat.y;
        }
        agent.mode = 'leaving';
        agent.pauseLeft = 0;
        agent.seatedPopTimer = 0;
        agent.leaveBubbleTimer = 1.65;
        const targetSpot = agent.loopPts[agent.spotIdx] || STROLL_SPOTS.coffee1;
        agent.currentAct = targetSpot.act;
        agent.waypoints = buildCorridorPath(
          { x: agent.x, y: agent.y },
          targetSpot,
          { startNode: door.node, exitDoor: { x: door.x, y: door.y } }
        );
      }
    }

    const roamerRefs = roamerNodesById.get(String(desk.id));
    if (roamerRefs) {
      roamerRefs.g.setAttribute('data-status', desk.status);
      if (agent && agent.mode !== 'seated') {
        roamerRefs.g.style.display = '';
        roamerRefs.g.setAttribute('transform', `translate(${agent.x.toFixed(1)}, ${agent.y.toFixed(1)})`);
      }
    }

    const pill = document.querySelector(`.desk-pill[data-id="${desk.id}"]`);
    if (pill) {
      const meta = STATUS_META[desk.status] || STATUS_META.standby;
      pill.setAttribute('data-status', desk.status);
      const led = pill.querySelector('.led');
      if (led) led.className = `led ${meta.ledClass}`;
    }

    refreshDeskVisualNode(desk);
    updateCountsUI(studioData);
    applySelectionAndFilter();

    if (String(selectedDeskId) === String(desk.id)) {
      updateInspector(desk);
    }
  }

  function triggerRandomDrill() {
    if (!studioData) return;
    const resting = studioData.desks.filter((d) => {
      const a = agentStates.get(String(d.id));
      return d.status !== 'working' || (a && (a.mode === 'strolling' || a.mode === 'leaving'));
    });
    const workingSeated = studioData.desks.filter((d) => {
      const a = agentStates.get(String(d.id));
      return d.status === 'working' && a && a.mode === 'seated';
    });

    const shuffle = (arr) => arr.slice().sort(() => Math.random() - 0.5);
    const toSummon = shuffle(resting).slice(0, 2);
    const toRest = shuffle(workingSeated).slice(0, toSummon.length > 0 ? 1 : 2);

    toSummon.forEach((d) => setDeskWorking(d.id, true));
    toRest.forEach((d) => setDeskWorking(d.id, false));

    if (toSummon.length > 0) {
      selectDesk(toSummon[0].id);
    } else if (toRest.length > 0) {
      selectDesk(toRest[0].id);
    }
  }

  function showSpeechBubble(desk, svgGroup) {
    const popover = document.getElementById('speech-popover');
    const viewport = document.getElementById('floorplan-viewport');
    const deptNode = document.getElementById('speech-dept');
    const textNode = document.getElementById('speech-text');
    if (!popover || !viewport || !deptNode || !textNode) return;

    deptNode.textContent = `${desk.number}. ${desk.name}`;
    textNode.textContent = `“${desk.speech_bubble}”`;
    popover.hidden = false;
    popover.classList.remove('is-below');

    const vpRect = viewport.getBoundingClientRect();
    const deskRect = svgGroup.getBoundingClientRect();
    const popRect = popover.getBoundingClientRect();

    let left = deskRect.left - vpRect.left + viewport.scrollLeft + deskRect.width / 2 - popRect.width / 2;
    const minLeft = viewport.scrollLeft + 10;
    const maxLeft = viewport.scrollLeft + viewport.clientWidth - popRect.width - 10;
    left = Math.max(minLeft, Math.min(left, maxLeft));

    let top = deskRect.top - vpRect.top - popRect.height - 10;
    if (top < 8) {
      top = deskRect.bottom - vpRect.top + 10;
      popover.classList.add('is-below');
    }

    popover.style.left = `${Math.round(left)}px`;
    popover.style.top = `${Math.round(top)}px`;
  }

  function hideSpeechBubble() {
    const popover = document.getElementById('speech-popover');
    if (popover) popover.hidden = true;
  }

  function renderDeskPills(data) {
    const container = document.getElementById('desk-pills');
    if (!container) return;
    container.innerHTML = '';

    data.desks.forEach((desk) => {
      const meta = STATUS_META[desk.status] || STATUS_META.standby;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'desk-pill';
      btn.setAttribute('data-id', desk.id);
      btn.setAttribute('data-status', desk.status);
      btn.innerHTML = `
        <i class="led ${meta.ledClass}" aria-hidden="true"></i>
        <span class="desk-pill-num mono">#${desk.number}</span>
        <span class="desk-pill-name">${desk.name}</span>
      `;
      btn.addEventListener('click', () => selectDesk(desk.id));
      container.appendChild(btn);
    });
  }

  function updateInspector(desk) {
    if (!desk) return;
    const meta = STATUS_META[desk.status] || STATUS_META.standby;
    const agent = agentStates.get(String(desk.id));
    const isWorking = desk.status === 'working';

    const setText = (id, text) => {
      const node = document.getElementById(id);
      if (node) node.textContent = text;
    };

    setText('insp-num', `#${desk.number}`);
    setText('insp-status-label', `${meta.label} · ${meta.kr}`);
    setText('insp-title', desk.full_title);
    setText('insp-wing', desk.wing);
    setText('insp-role', desk.role_tag);
    setText('insp-bubble', `“${desk.speech_bubble}”`);
    setText('insp-task', desk.current_task);

    const stateNode = document.getElementById('insp-agent-state');
    const toggleBtn = document.getElementById('toggle-work-btn');
    if (stateNode) {
      if (agent && agent.mode === 'dashing') {
        stateNode.textContent = '💨 도도도도! 자기 자리로 전력 복귀 중';
      } else if (isWorking) {
        stateNode.textContent = '🪑 자리 착석 · 타이핑 열일 중';
      } else {
        const actLabel = agent && agent.currentAct ? ` (${agent.currentAct})` : '';
        stateNode.textContent = `☕ 자리 비움 · 오피스 산책 중${actLabel}`;
      }
    }
    if (toggleBtn) {
      if (isWorking) {
        toggleBtn.textContent = '☕ 휴식 보내기 (산책)';
        toggleBtn.className = 'agent-toggle-btn is-rest';
      } else {
        toggleBtn.textContent = '⚡ 작업 투입 (도도도 복귀!)';
        toggleBtn.className = 'agent-toggle-btn is-work';
      }
    }

    const led = document.getElementById('insp-status-led');
    if (led) {
      led.className = `led ${meta.ledClass}`;
    }

    const delivList = document.getElementById('insp-deliverables');
    if (delivList) {
      delivList.innerHTML = '';
      (desk.recent_deliverables || []).forEach((item) => {
        const li = document.createElement('li');
        li.textContent = item;
        delivList.appendChild(li);
      });
    }

    const filesWrap = document.getElementById('insp-files');
    if (filesWrap) {
      filesWrap.innerHTML = '';
      (desk.owned_files || []).forEach((filePath) => {
        const span = document.createElement('span');
        span.className = 'insp-file-tag';
        span.textContent = filePath;
        filesWrap.appendChild(span);
      });
    }
  }

  function applySelectionAndFilter() {
    if (!studioData) return;

    document.querySelectorAll('.desk-node').forEach((node) => {
      const id = node.getAttribute('data-id');
      const status = node.getAttribute('data-status');
      const matches = activeFilter === 'all' || status === activeFilter;
      node.classList.toggle('is-selected', id === selectedDeskId);
      node.classList.toggle('is-dimmed', !matches);
    });

    document.querySelectorAll('.roamer-node').forEach((node) => {
      const id = node.getAttribute('data-id');
      const desk = studioData.desks.find((d) => String(d.id) === String(id));
      const status = desk ? desk.status : node.getAttribute('data-status');
      const matches = activeFilter === 'all' || status === activeFilter;
      node.classList.toggle('is-selected', id === selectedDeskId);
      node.classList.toggle('is-dimmed', !matches);
    });

    document.querySelectorAll('.desk-pill').forEach((pill) => {
      const id = pill.getAttribute('data-id');
      const status = pill.getAttribute('data-status');
      const matches = activeFilter === 'all' || status === activeFilter;
      pill.classList.toggle('is-selected', id === selectedDeskId);
      pill.classList.toggle('is-dimmed', !matches);
    });

    const filterNote = document.getElementById('roster-filter-note');
    if (filterNote) {
      const visibleCount = studioData.desks.filter(
        (d) => activeFilter === 'all' || d.status === activeFilter
      ).length;
      const labelMap = {
        all: `SHOWING ALL ${visibleCount} SEATS`,
        working: `FILTER: WORKING (${visibleCount})`,
        shipped: `FILTER: SHIPPED (${visibleCount})`,
        standby: `FILTER: STANDBY (${visibleCount})`
      };
      filterNote.textContent = labelMap[activeFilter] || `SHOWING ${visibleCount}`;
    }
  }

  function selectDesk(id) {
    if (!studioData) return;
    const found = studioData.desks.find((d) => String(d.id) === String(id));
    if (!found) return;
    selectedDeskId = String(found.id);
    updateInspector(found);
    applySelectionAndFilter();
  }

  function setupFilterButtons() {
    const buttons = document.querySelectorAll('.filter-btn');
    buttons.forEach((btn) => {
      btn.addEventListener('click', () => {
        const filter = btn.getAttribute('data-filter') || 'all';
        activeFilter = filter;
        buttons.forEach((b) => {
          const active = b === btn;
          b.classList.toggle('is-active', active);
          b.setAttribute('aria-pressed', active ? 'true' : 'false');
        });

        // If current selected desk doesn't match filter, switch to first matching desk
        if (studioData && activeFilter !== 'all') {
          const current = studioData.desks.find((d) => d.id === selectedDeskId);
          if (!current || current.status !== activeFilter) {
            const firstMatch = studioData.desks.find((d) => d.status === activeFilter);
            if (firstMatch) selectedDeskId = firstMatch.id;
          }
          const sel = studioData.desks.find((d) => d.id === selectedDeskId);
          if (sel) updateInspector(sel);
        }

        applySelectionAndFilter();
      });
    });
  }

  const DEFAULT_IDEA_API_BASE = 'https://emped-relay.onrender.com';
  const IDEAS_STORAGE_KEY = 'emped_studio_ideas_v1';
  const IDEA_AUTHOR_STORAGE_KEY = 'emped_studio_idea_author_v1';

  function resolveIdeaApiBase() {
    try {
      const params = new URLSearchParams(window.location.search || '');
      const override = (params.get('idea_api') || '').trim();
      if (override && /^https?:\/\//i.test(override)) {
        return override.replace(/\/+$/, '');
      }
    } catch (_err) {
      // ignore invalid URLSearchParams
    }
    return DEFAULT_IDEA_API_BASE;
  }

  function formatKstMinuteStr(isoOrDate) {
    const ms = isoOrDate ? Date.parse(isoOrDate) : Date.now();
    const safeMs = Number.isFinite(ms) ? ms : Date.now();
    const kst = new Date(safeMs + 9 * 60 * 60 * 1000);
    const yyyy = kst.getUTCFullYear();
    const mm = String(kst.getUTCMonth() + 1).padStart(2, '0');
    const dd = String(kst.getUTCDate()).padStart(2, '0');
    const hh = String(kst.getUTCHours()).padStart(2, '0');
    const mi = String(kst.getUTCMinutes()).padStart(2, '0');
    return `${yyyy}-${mm}-${dd} ${hh}:${mi}`;
  }

  async function copyTextToClipboard(text) {
    if (!text) return false;
    if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
      try {
        await navigator.clipboard.writeText(text);
        return true;
      } catch (_err) {
        // fallback below
      }
    }
    try {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'fixed';
      ta.style.left = '-9999px';
      ta.style.top = '0';
      document.body.appendChild(ta);
      ta.select();
      const ok = document.execCommand('copy');
      document.body.removeChild(ta);
      return Boolean(ok);
    } catch (_err) {
      return false;
    }
  }

  function setupTrailerPlayer() {
    const video = document.getElementById('studio-gameplay-video');
    const playBtn = document.getElementById('video-play-btn');
    const muteBtn = document.getElementById('video-mute-btn');
    const fsBtn = document.getElementById('video-fullscreen-btn');
    if (!video) return;

    const syncControls = () => {
      if (playBtn) {
        playBtn.textContent = video.paused ? '재생' : '일시정지';
      }
      if (muteBtn) {
        const muted = video.muted;
        muteBtn.textContent = muted ? '음소거 해제' : '음소거';
        muteBtn.setAttribute('aria-pressed', muted ? 'true' : 'false');
        muteBtn.classList.toggle('is-muted', muted);
        muteBtn.classList.toggle('is-unmuted', !muted);
      }
    };

    if (playBtn) {
      playBtn.addEventListener('click', () => {
        if (video.paused) {
          const p = video.play();
          if (p && typeof p.catch === 'function') p.catch(() => {});
        } else {
          video.pause();
        }
      });
    }

    if (muteBtn) {
      muteBtn.addEventListener('click', () => {
        video.muted = !video.muted;
        syncControls();
      });
    }

    if (fsBtn) {
      fsBtn.addEventListener('click', () => {
        const target = video.parentElement || video;
        if (document.fullscreenElement) {
          if (document.exitFullscreen) document.exitFullscreen();
          return;
        }
        if (video.requestFullscreen) {
          video.requestFullscreen().catch(() => {});
        } else if (target.requestFullscreen) {
          target.requestFullscreen().catch(() => {});
        } else if (video.webkitEnterFullscreen) {
          video.webkitEnterFullscreen();
        }
      });
    }

    video.addEventListener('play', syncControls);
    video.addEventListener('pause', syncControls);
    video.addEventListener('volumechange', syncControls);
    syncControls();
  }

  function setupIdeaInbox() {
    const apiBase = resolveIdeaApiBase();
    const form = document.getElementById('idea-inbox-form');
    const authorInput = document.getElementById('idea-author-input');
    const authorChips = Array.from(document.querySelectorAll('#inbox-author-chips .inbox-chip'));
    const categoryChips = Array.from(document.querySelectorAll('#inbox-category-chips .inbox-chip'));
    const textInput = document.getElementById('idea-text-input');
    const charCount = document.getElementById('idea-char-count');
    const feedbackEl = document.getElementById('idea-form-feedback');
    const submitBtn = document.getElementById('idea-submit-btn');

    const syncPill = document.getElementById('inbox-sync-pill');
    const syncLed = document.getElementById('inbox-sync-led');
    const syncText = document.getElementById('inbox-sync-text');
    const apiCopyBtn = document.getElementById('inbox-api-copy-btn');
    const bannerEl = document.getElementById('inbox-director-banner');

    const filterBtns = Array.from(document.querySelectorAll('.inbox-filter-btn'));
    const refreshBtn = document.getElementById('inbox-refresh-btn');
    const copyAllBtn = document.getElementById('inbox-copy-all-btn');
    const listEl = document.getElementById('idea-list');

    if (!form || !listEl) return;

    const apiEndpoint = `${apiBase}/api/ideas`;
    if (apiCopyBtn) {
      apiCopyBtn.textContent = 'API 주소 복사 (GET /api/ideas)';
      apiCopyBtn.title = `직통 JSON API 복사: ${apiEndpoint}`;
    }
    if (bannerEl) {
      bannerEl.innerHTML = '';
      const span = document.createElement('span');
      span.appendChild(document.createTextNode('총괄디렉터 직통 JSON API 연동 ('));
      const code = document.createElement('code');
      code.textContent = 'GET /api/ideas';
      span.appendChild(code);
      span.appendChild(
        document.createTextNode(') · 공동창업자 메모를 1초 만에 가져와 HeroCraft 패치에 반영합니다.')
      );
      bannerEl.appendChild(span);
    }

    let selectedCategory = '밸런스';
    let inboxFilter = 'all';
    let ideas = [];
    let isSyncing = false;

    const loadCachedIdeas = () => {
      try {
        const raw = window.localStorage.getItem(IDEAS_STORAGE_KEY);
        if (!raw) return [];
        const parsed = JSON.parse(raw);
        return Array.isArray(parsed) ? parsed : [];
      } catch (_err) {
        return [];
      }
    };

    const saveCachedIdeas = (items) => {
      try {
        window.localStorage.setItem(IDEAS_STORAGE_KEY, JSON.stringify(items.slice(0, 200)));
      } catch (_err) {
        // ignore storage quota errors
      }
    };

    const setSyncBadge = (mode, text) => {
      if (!syncPill || !syncLed || !syncText) return;
      syncPill.classList.remove('is-online', 'is-waking', 'is-offline');
      if (mode === 'online') {
        syncPill.classList.add('is-online');
        syncLed.className = 'led led-working';
      } else if (mode === 'waking') {
        syncPill.classList.add('is-waking');
        syncLed.className = 'led led-waking';
      } else {
        syncPill.classList.add('is-offline');
        syncLed.className = 'led led-standby';
      }
      syncText.textContent = text;
    };

    const setFormFeedback = (tone, message) => {
      if (!feedbackEl) return;
      feedbackEl.classList.remove('is-ok', 'is-warn', 'is-err');
      if (tone) feedbackEl.classList.add(`is-${tone}`);
      feedbackEl.textContent = message;
    };

    const syncAuthorChipsFromInput = () => {
      if (!authorInput) return;
      const cur = authorInput.value.trim();
      authorChips.forEach((chip) => {
        chip.classList.toggle('is-selected', (chip.getAttribute('data-author') || '') === cur);
      });
      try {
        if (cur) window.localStorage.setItem(IDEA_AUTHOR_STORAGE_KEY, cur);
      } catch (_err) {
        // ignore
      }
    };

    try {
      const savedAuthor = window.localStorage.getItem(IDEA_AUTHOR_STORAGE_KEY);
      if (savedAuthor && authorInput) {
        authorInput.value = savedAuthor;
      }
    } catch (_err) {
      // ignore
    }
    syncAuthorChipsFromInput();

    authorChips.forEach((chip) => {
      chip.addEventListener('click', () => {
        const val = chip.getAttribute('data-author') || '';
        if (authorInput) authorInput.value = val;
        syncAuthorChipsFromInput();
      });
    });

    if (authorInput) {
      authorInput.addEventListener('input', syncAuthorChipsFromInput);
    }

    categoryChips.forEach((chip) => {
      chip.addEventListener('click', () => {
        selectedCategory = chip.getAttribute('data-category') || '밸런스';
        categoryChips.forEach((c) => c.classList.toggle('is-selected', c === chip));
      });
    });

    const updateCharCounter = () => {
      if (!charCount || !textInput) return;
      charCount.textContent = `${textInput.value.length} / 2000`;
    };

    if (textInput) {
      textInput.addEventListener('input', updateCharCounter);
      textInput.addEventListener('keydown', (ev) => {
        if ((ev.ctrlKey || ev.metaKey) && ev.key === 'Enter') {
          ev.preventDefault();
          form.requestSubmit();
        }
      });
      updateCharCounter();
    }

    const formatIdeaLine = (idea) => {
      const ts = idea.created_kst || formatKstMinuteStr(idea.created_at);
      const author = String(idea.author || '익명').trim() || '익명';
      const category = String(idea.category || '일반').trim() || '일반';
      const statusTag = idea.status === 'done' ? '[반영완료 ✓] ' : '';
      const cleanBody = String(idea.text || '').replace(/\r?\n+/g, ' / ').trim();
      return `- [${ts}] [${author} / ${category}] ${statusTag}${cleanBody}`;
    };

    const getAuthorBadgeClass = (author) => {
      if (author.includes('정원')) return 'author-jw';
      if (author.includes('정혁')) return 'author-jh';
      if (author.includes('테스터')) return 'author-tester';
      return '';
    };

    const updateCountsAndFilterUI = () => {
      const openCount = ideas.filter((i) => i.status !== 'done').length;
      const doneCount = ideas.filter((i) => i.status === 'done').length;
      const map = [
        ['inbox-count-all', ideas.length],
        ['inbox-count-open', openCount],
        ['inbox-count-done', doneCount]
      ];
      map.forEach(([id, val]) => {
        const node = document.getElementById(id);
        if (node) node.textContent = String(val);
      });
      filterBtns.forEach((btn) => {
        const mode = btn.getAttribute('data-inbox-filter') || 'all';
        const active = mode === inboxFilter;
        btn.classList.toggle('is-active', active);
        btn.setAttribute('aria-pressed', active ? 'true' : 'false');
      });
    };

    const renderIdeas = () => {
      updateCountsAndFilterUI();
      listEl.innerHTML = '';

      const visible = ideas.filter((item) => {
        if (inboxFilter === 'open') return item.status !== 'done';
        if (inboxFilter === 'done') return item.status === 'done';
        return true;
      });

      if (visible.length === 0) {
        const empty = document.createElement('li');
        empty.className = 'idea-empty-state';
        const title = document.createElement('p');
        title.className = 'idea-empty-title';
        title.textContent =
          ideas.length === 0
            ? '아직 등록된 아이디어·피드백이 없습니다.'
            : '선택한 필터에 해당하는 항목이 없습니다.';
        const sub = document.createElement('p');
        sub.className = 'idea-empty-sub mono';
        sub.textContent =
          ideas.length === 0
            ? '왼쪽 메모창에 첫 피드백을 적고 [📩 아이디어함에 등록]을 눌러보세요!'
            : '상단 [전체] 탭을 누르면 모든 항목을 볼 수 있습니다.';
        empty.appendChild(title);
        empty.appendChild(sub);
        listEl.appendChild(empty);
        return;
      }

      visible.forEach((idea) => {
        const isDone = idea.status === 'done';
        const isPending = Boolean(idea.pendingSync);

        const li = document.createElement('li');
        li.className = `idea-card${isDone ? ' is-done' : ''}${isPending ? ' is-pending' : ''}`;
        li.setAttribute('data-idea-id', idea.id);

        const meta = document.createElement('div');
        meta.className = 'idea-card-meta';

        const badges = document.createElement('div');
        badges.className = 'idea-card-badges';

        const authorBadge = document.createElement('span');
        const extraAuthorCls = getAuthorBadgeClass(String(idea.author || ''));
        authorBadge.className = `idea-author-badge${extraAuthorCls ? ` ${extraAuthorCls}` : ''}`;
        authorBadge.textContent = idea.author || '익명';
        badges.appendChild(authorBadge);

        const catBadge = document.createElement('span');
        catBadge.className = 'idea-cat-badge mono';
        catBadge.textContent = idea.category || '일반';
        badges.appendChild(catBadge);

        const timeBadge = document.createElement('span');
        timeBadge.className = 'idea-time-badge mono';
        timeBadge.textContent = idea.created_kst || formatKstMinuteStr(idea.created_at);
        badges.appendChild(timeBadge);

        const rightBadges = document.createElement('div');
        rightBadges.className = 'idea-card-badges';

        if (isPending) {
          const pendBadge = document.createElement('span');
          pendBadge.className = 'idea-state-badge is-pending mono';
          pendBadge.textContent = '로컬 대기 · 재전송 예정';
          rightBadges.appendChild(pendBadge);
        }

        const stateBadge = document.createElement('span');
        stateBadge.className = `idea-state-badge mono${isDone ? ' is-done' : ''}`;
        stateBadge.textContent = isDone ? '반영완료 ✓' : '미반영';
        rightBadges.appendChild(stateBadge);

        meta.appendChild(badges);
        meta.appendChild(rightBadges);

        const bodyP = document.createElement('p');
        bodyP.className = 'idea-card-text';
        bodyP.textContent = idea.text || '';

        const actions = document.createElement('div');
        actions.className = 'idea-card-actions';

        const copyBtn = document.createElement('button');
        copyBtn.type = 'button';
        copyBtn.className = 'idea-act-btn mono';
        copyBtn.textContent = '복사';
        copyBtn.addEventListener('click', async () => {
          const ok = await copyTextToClipboard(formatIdeaLine(idea));
          if (ok) {
            copyBtn.textContent = '복사됨 ✓';
            copyBtn.classList.add('is-copied');
            window.setTimeout(() => {
              copyBtn.textContent = '복사';
              copyBtn.classList.remove('is-copied');
            }, 1400);
          }
        });

        const toggleBtn = document.createElement('button');
        toggleBtn.type = 'button';
        toggleBtn.className = `idea-act-btn is-done-btn mono${isDone ? ' is-active' : ''}`;
        toggleBtn.textContent = isDone ? '다시 열기' : '반영완료 ✓';
        toggleBtn.addEventListener('click', () => handleToggleStatus(idea.id));

        const delBtn = document.createElement('button');
        delBtn.type = 'button';
        delBtn.className = 'idea-act-btn is-del-btn mono';
        delBtn.textContent = '삭제';
        delBtn.addEventListener('click', () => handleDeleteIdea(idea.id));

        actions.appendChild(copyBtn);
        actions.appendChild(toggleBtn);
        actions.appendChild(delBtn);

        li.appendChild(meta);
        li.appendChild(bodyP);
        li.appendChild(actions);
        listEl.appendChild(li);
      });
    };

    const fetchWithTimeout = async (url, options = {}, timeoutMs = 22000) => {
      const controller = new AbortController();
      const timer = window.setTimeout(() => controller.abort(), timeoutMs);
      try {
        return await fetch(url, { ...options, signal: controller.signal });
      } finally {
        window.clearTimeout(timer);
      }
    };

    const pushPendingLocalIdeas = async () => {
      const pending = ideas.filter((item) => item.pendingSync);
      if (pending.length === 0) return;
      for (const localItem of pending.slice().reverse()) {
        try {
          const res = await fetchWithTimeout(
            apiEndpoint,
            {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({
                author: localItem.author,
                category: localItem.category,
                text: localItem.text
              })
            },
            20000
          );
          if (!res.ok) continue;
          const payload = await res.json();
          if (payload && payload.ok && payload.idea) {
            const idx = ideas.findIndex((i) => i.id === localItem.id);
            if (idx >= 0) {
              ideas[idx] = { ...payload.idea, pendingSync: false };
            }
          }
        } catch (_err) {
          // keep pending for next retry
        }
      }
    };

    const syncFromServer = async () => {
      if (isSyncing) return;
      isSyncing = true;
      setSyncBadge('waking', '공유 서버 동기화 중...');

      try {
        await pushPendingLocalIdeas();
        const res = await fetchWithTimeout(apiEndpoint, { cache: 'no-store' }, 22000);
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        if (!data || data.ok !== true || !Array.isArray(data.ideas)) {
          throw new Error('Unexpected payload');
        }

        const stillPending = ideas.filter((i) => i.pendingSync);
        ideas = stillPending.concat(data.ideas.map((item) => ({ ...item, pendingSync: false })));
        saveCachedIdeas(ideas);
        renderIdeas();
        setSyncBadge('online', `실시간 공유 연결됨 (${ideas.length}건)`);
      } catch (_err) {
        setSyncBadge('offline', '서버 절전/오프라인 · 로컬 백업 활성');
      } finally {
        isSyncing = false;
      }
    };

    const handleToggleStatus = async (id) => {
      const idx = ideas.findIndex((i) => i.id === id);
      if (idx < 0) return;
      const target = ideas[idx];
      const nextStatus = target.status === 'done' ? 'open' : 'done';
      target.status = nextStatus;
      target.updated_at = new Date().toISOString();
      saveCachedIdeas(ideas);
      renderIdeas();

      if (target.pendingSync || String(id).startsWith('local_')) {
        return;
      }

      try {
        const res = await fetchWithTimeout(
          `${apiEndpoint}/${encodeURIComponent(id)}`,
          {
            method: 'PATCH',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ status: nextStatus })
          },
          18000
        );
        if (res.ok) {
          const data = await res.json();
          if (data && data.ok && data.idea) {
            const curIdx = ideas.findIndex((i) => i.id === id);
            if (curIdx >= 0) ideas[curIdx] = { ...data.idea, pendingSync: false };
            saveCachedIdeas(ideas);
            renderIdeas();
            setSyncBadge('online', `실시간 공유 연결됨 (${ideas.length}건)`);
          }
        }
      } catch (_err) {
        setSyncBadge('offline', '서버 연결 지연 · 로컬 상태 우선 반영됨');
      }
    };

    const handleDeleteIdea = async (id) => {
      const idx = ideas.findIndex((i) => i.id === id);
      if (idx < 0) return;
      const removed = ideas[idx];
      ideas.splice(idx, 1);
      saveCachedIdeas(ideas);
      renderIdeas();

      if (removed.pendingSync || String(id).startsWith('local_')) {
        setFormFeedback('ok', '로컬 대기 항목을 삭제했습니다.');
        return;
      }

      try {
        const res = await fetchWithTimeout(
          `${apiEndpoint}/${encodeURIComponent(id)}`,
          { method: 'DELETE' },
          18000
        );
        if (res.ok) {
          setSyncBadge('online', `실시간 공유 연결됨 (${ideas.length}건)`);
          setFormFeedback('ok', '공유 아이디어함에서 항목을 삭제했습니다.');
        }
      } catch (_err) {
        setSyncBadge('offline', '서버 삭제 요청 대기 · 로컬 목록에서 제거됨');
      }
    };

    form.addEventListener('submit', async (ev) => {
      ev.preventDefault();
      const rawText = textInput ? textInput.value.trim() : '';
      if (!rawText) {
        setFormFeedback('err', '등록할 아이디어 또는 피드백 내용을 입력해주세요.');
        if (textInput) textInput.focus();
        return;
      }

      const author = (authorInput ? authorInput.value.trim() : '') || '우정원';
      const category = selectedCategory || '밸런스';
      const nowIso = new Date().toISOString();
      const tempId = `local_${Date.now()}_${Math.random().toString(16).slice(2, 6)}`;

      const optimisticIdea = {
        id: tempId,
        author,
        category,
        text: rawText.slice(0, 2000),
        status: 'open',
        created_at: nowIso,
        created_kst: formatKstMinuteStr(nowIso),
        updated_at: nowIso,
        pendingSync: true
      };

      ideas.unshift(optimisticIdea);
      saveCachedIdeas(ideas);
      renderIdeas();

      if (textInput) {
        textInput.value = '';
        updateCharCounter();
      }
      if (submitBtn) submitBtn.disabled = true;
      setFormFeedback('warn', '등록 중... (내 브라우저에 즉시 백업했고 공유 서버로 전송하고 있습니다)');

      try {
        const res = await fetchWithTimeout(
          apiEndpoint,
          {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              author,
              category,
              text: optimisticIdea.text
            })
          },
          22000
        );
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        if (!data || !data.ok || !data.idea) throw new Error('Invalid server reply');

        const curIdx = ideas.findIndex((i) => i.id === tempId);
        if (curIdx >= 0) {
          ideas[curIdx] = { ...data.idea, pendingSync: false };
        }
        saveCachedIdeas(ideas);
        renderIdeas();
        setSyncBadge('online', `실시간 공유 연결됨 (${ideas.length}건)`);
        setFormFeedback('ok', '✅ 공유 아이디어함 등록 완료! 정혁·정원 화면에서 바로 확인할 수 있습니다.');
      } catch (_err) {
        setSyncBadge('offline', '서버 절전/오프라인 · 로컬 백업 저장됨');
        setFormFeedback(
          'warn',
          '📌 로컬 백업에 안전 저장했습니다! Render 서버가 깨어나거나 [새로고침] 시 자동 전송됩니다.'
        );
      } finally {
        if (submitBtn) submitBtn.disabled = false;
      }
    });

    filterBtns.forEach((btn) => {
      btn.addEventListener('click', () => {
        inboxFilter = btn.getAttribute('data-inbox-filter') || 'all';
        renderIdeas();
      });
    });

    if (refreshBtn) {
      refreshBtn.addEventListener('click', () => {
        syncFromServer();
      });
    }

    if (copyAllBtn) {
      const defaultCopyLabel = copyAllBtn.textContent;
      copyAllBtn.addEventListener('click', async () => {
        if (ideas.length === 0) {
          setFormFeedback('warn', '복사할 아이디어가 아직 없습니다.');
          return;
        }
        const markdown = ideas.map(formatIdeaLine).join('\n');
        const ok = await copyTextToClipboard(markdown);
        if (ok) {
          copyAllBtn.textContent = `✅ 복사 완료! (${ideas.length}건)`;
          copyAllBtn.classList.add('is-copied');
          setFormFeedback('ok', `✅ ${ideas.length}건 전체 복사 완료! 총괄디렉터에게 바로 붙여넣기 하세요.`);
          window.setTimeout(() => {
            copyAllBtn.textContent = defaultCopyLabel;
            copyAllBtn.classList.remove('is-copied');
          }, 2000);
        } else {
          setFormFeedback('err', '클립보드 자동 복사가 차단되었습니다. 항목 텍스트를 직접 드래그해 복사해주세요.');
        }
      });
    }

    if (apiCopyBtn) {
      const defaultApiLabel = apiCopyBtn.textContent;
      apiCopyBtn.addEventListener('click', async () => {
        const ok = await copyTextToClipboard(apiEndpoint);
        if (ok) {
          apiCopyBtn.textContent = '✅ API 주소 복사됨';
          apiCopyBtn.classList.add('is-copied');
          window.setTimeout(() => {
            apiCopyBtn.textContent = defaultApiLabel;
            apiCopyBtn.classList.remove('is-copied');
          }, 1600);
        }
      });
    }

    ideas = loadCachedIdeas();
    renderIdeas();
    syncFromServer();
  }

  function setupInspectorSteppers() {
    const prevBtn = document.getElementById('prev-desk-btn');
    const nextBtn = document.getElementById('next-desk-btn');
    const toggleBtn = document.getElementById('toggle-work-btn');
    const drillBtn = document.getElementById('random-drill-btn');

    const step = (delta) => {
      if (!studioData) return;
      const pool = activeFilter === 'all'
        ? studioData.desks
        : studioData.desks.filter((d) => d.status === activeFilter);
      if (!pool.length) return;
      const idx = pool.findIndex((d) => d.id === selectedDeskId);
      const nextIdx = idx < 0 ? 0 : (idx + delta + pool.length) % pool.length;
      selectDesk(pool[nextIdx].id);
    };
    if (prevBtn) prevBtn.addEventListener('click', () => step(-1));
    if (nextBtn) nextBtn.addEventListener('click', () => step(1));

    if (toggleBtn) {
      toggleBtn.addEventListener('click', () => {
        if (!studioData) return;
        const desk = studioData.desks.find((d) => String(d.id) === String(selectedDeskId));
        if (!desk) return;
        setDeskWorking(desk.id, desk.status !== 'working');
      });
    }

    if (drillBtn) {
      drillBtn.addEventListener('click', triggerRandomDrill);
    }
  }

  function setupMobileMenu() {
    const btn = document.getElementById('mobile-menu-btn');
    const drawer = document.getElementById('mobile-drawer');
    if (!btn || !drawer) return;

    const toggle = (forceOpen) => {
      const open = typeof forceOpen === 'boolean' ? forceOpen : drawer.hidden;
      drawer.hidden = !open;
      btn.setAttribute('aria-expanded', open ? 'true' : 'false');
    };

    btn.addEventListener('click', () => toggle());
    drawer.querySelectorAll('a').forEach((a) => {
      a.addEventListener('click', () => toggle(false));
    });
  }

  function setupLightbox() {
    const modal = document.getElementById('lightbox');
    const img = document.getElementById('lightbox-img');
    const frameEl = document.getElementById('lightbox-frame');
    const titleEl = document.getElementById('lightbox-title');
    const descEl = document.getElementById('lightbox-desc');
    const prevBtn = document.getElementById('lightbox-prev');
    const nextBtn = document.getElementById('lightbox-next');

    if (!modal || !img) return;

    const renderFrame = (idx) => {
      lightboxIndex = (idx + GALLERY_FRAMES.length) % GALLERY_FRAMES.length;
      const item = GALLERY_FRAMES[lightboxIndex];
      img.src = item.src;
      img.alt = item.alt;
      if (frameEl) frameEl.textContent = item.frame;
      if (titleEl) titleEl.textContent = item.title;
      if (descEl) descEl.textContent = item.desc;
    };

    const open = (idx) => {
      renderFrame(idx);
      modal.hidden = false;
      document.body.style.overflow = 'hidden';
    };

    const close = () => {
      modal.hidden = true;
      document.body.style.overflow = '';
    };

    document.querySelectorAll('.contact-trigger').forEach((trigger) => {
      trigger.addEventListener('click', () => {
        const idx = Number(trigger.getAttribute('data-gallery-index') || 0);
        open(idx);
      });
    });

    document.querySelectorAll('[data-lightbox-close]').forEach((node) => {
      node.addEventListener('click', close);
    });

    if (prevBtn) prevBtn.addEventListener('click', () => renderFrame(lightboxIndex - 1));
    if (nextBtn) nextBtn.addEventListener('click', () => renderFrame(lightboxIndex + 1));

    document.addEventListener('keydown', (ev) => {
      if (modal.hidden) return;
      if (ev.key === 'Escape') close();
      if (ev.key === 'ArrowLeft') renderFrame(lightboxIndex - 1);
      if (ev.key === 'ArrowRight') renderFrame(lightboxIndex + 1);
    });
  }

  async function loadStudioData() {
    if (window.location.protocol === 'file:') {
      return FALLBACK_STUDIO_DATA;
    }
    try {
      const res = await fetch('./data/studio_status.json', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      return await res.json();
    } catch (err) {
      console.warn('[BioForge] Falling back to embedded studio snapshot:', err);
      return FALLBACK_STUDIO_DATA;
    }
  }

  async function loadDeliveryData() {
    const emptyData = { version: 1, updated: '', slots: ['07:30', '12:30', '19:30'], deliveries: [] };
    if (window.location.protocol === 'file:') {
      return emptyData;
    }
    try {
      const res = await fetch('./data/deliveries.json', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const json = await res.json();
      if (!json || !Array.isArray(json.deliveries)) return emptyData;
      return json;
    } catch (err) {
      console.warn('[BioForge] Delivery calendar fallback (empty):', err);
      return emptyData;
    }
  }

  function getKstNowParts() {
    const nowUtc = new Date();
    const kst = new Date(nowUtc.getTime() + 9 * 60 * 60 * 1000);
    const y = kst.getUTCFullYear();
    const m = kst.getUTCMonth() + 1;
    const d = kst.getUTCDate();
    const hh = kst.getUTCHours();
    const mm = kst.getUTCMinutes();
    const pad = (n) => String(n).padStart(2, '0');
    return {
      year: y,
      month: m,
      day: d,
      dateStr: `${y}-${pad(m)}-${pad(d)}`,
      hhmm: `${pad(hh)}:${pad(mm)}`,
      kstDate: new Date(Date.UTC(y, m - 1, d)),
    };
  }

  function formatDateYmd(utcDate) {
    const pad = (n) => String(n).padStart(2, '0');
    return `${utcDate.getUTCFullYear()}-${pad(utcDate.getUTCMonth() + 1)}-${pad(utcDate.getUTCDate())}`;
  }

  function addUtcDays(utcDate, delta) {
    return new Date(utcDate.getTime() + delta * 86400000);
  }

  function deliveryStatusMeta(status) {
    if (status === 'pass') return { cls: 'is-pass', label: '통과' };
    if (status === 'hold') return { cls: 'is-hold', label: '보류' };
    return { cls: 'is-planned', label: '예정' };
  }

  function escapeHtmlDelivery(str) {
    return String(str || '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function renderDeliveryCalendar(deliveryData) {
    const gridEl = document.getElementById('delivery-cal-grid');
    const monthLabelEl = document.getElementById('delivery-month-label');
    const prevMonthBtn = document.getElementById('delivery-prev-month');
    const nextMonthBtn = document.getElementById('delivery-next-month');
    const weekListEl = document.getElementById('delivery-week-list');
    const weekLabelEl = document.getElementById('delivery-week-label');
    const prevWeekBtn = document.getElementById('delivery-prev-week');
    const nextWeekBtn = document.getElementById('delivery-next-week');
    const latestBannerEl = document.getElementById('delivery-latest-banner');
    if (!gridEl || !monthLabelEl) return;

    const slots = Array.isArray(deliveryData.slots) && deliveryData.slots.length
      ? deliveryData.slots
      : ['07:30', '12:30', '19:30'];
    const deliveries = Array.isArray(deliveryData.deliveries) ? deliveryData.deliveries : [];

    const byKey = new Map();
    deliveries.forEach((item) => {
      if (item && item.date && item.slot) {
        byKey.set(`${item.date}|${item.slot}`, item);
      }
    });

    const kstNow = getKstNowParts();
    const todayStr = kstNow.dateStr;
    const tomorrowStr = formatDateYmd(addUtcDays(kstNow.kstDate, 1));

    // Latest delivery highlight banner
    if (latestBannerEl && deliveries.length > 0) {
      const sorted = [...deliveries].sort((a, b) => String(b.id || '').localeCompare(String(a.id || '')));
      const latest = sorted[0];
      const st = deliveryStatusMeta(latest.status);
      latestBannerEl.hidden = false;
      latestBannerEl.innerHTML = `
        <div class="delivery-latest-inner">
          <div class="delivery-latest-meta">
            <span class="delivery-status-pill ${st.cls} mono"><i class="delivery-led ${st.cls}"></i>${st.label}</span>
            <span class="delivery-latest-id mono">${escapeHtmlDelivery(latest.date)} · ${escapeHtmlDelivery(latest.slot)} KST</span>
            ${latest.commit ? `<span class="delivery-latest-sha mono">${escapeHtmlDelivery(latest.commit)}</span>` : ''}
          </div>
          <p class="delivery-latest-summary">${escapeHtmlDelivery(latest.summary || latest.title || '')}</p>
          ${latest.auditor ? `<p class="delivery-latest-auditor mono">AUDITOR // ${escapeHtmlDelivery(latest.auditor)}</p>` : ''}
        </div>
        ${latest.report ? `<a class="btn btn-vermilion delivery-latest-cta" href="${escapeHtmlDelivery(latest.report)}">최신 보고서 보기 ↗</a>` : ''}
      `;
    }

    let viewYear = kstNow.year;
    let viewMonth = kstNow.month; // 1..12

    // Monday of the current KST week for mobile weekly list
    const dowMon0 = (kstNow.kstDate.getUTCDay() + 6) % 7;
    let weekStartUtc = addUtcDays(kstNow.kstDate, -dowMon0);

    const buildChipHtml = (dateStr, slot, isMobile) => {
      const entry = byKey.get(`${dateStr}|${slot}`);
      if (entry) {
        const st = deliveryStatusMeta(entry.status);
        const tip = escapeHtmlDelivery(`${entry.date} ${entry.slot} [${st.label}] ${entry.summary || entry.title || ''}`);
        const inner = isMobile
          ? `<span class="delivery-chip-left"><i class="delivery-led ${st.cls}"></i><strong class="mono">${escapeHtmlDelivery(slot)}</strong><span class="delivery-chip-status mono">${st.label}</span></span><span class="delivery-chip-summary">${escapeHtmlDelivery(entry.summary || entry.title || '')}</span><span class="delivery-chip-arrow mono" aria-hidden="true">→</span>`
          : `<i class="delivery-led ${st.cls}"></i><span class="mono">${escapeHtmlDelivery(slot)}</span><span class="delivery-chip-tag">${st.label}</span>`;
        if (entry.report) {
          return `<a class="delivery-chip ${st.cls}" href="${escapeHtmlDelivery(entry.report)}" title="${tip}">${inner}</a>`;
        }
        return `<span class="delivery-chip ${st.cls} is-static" title="${tip}">${inner}</span>`;
      }

      // Upcoming scheduled slots for today (not yet passed) and tomorrow
      const isUpcomingToday = dateStr === todayStr && slot >= kstNow.hhmm;
      const isTomorrow = dateStr === tomorrowStr;
      if (isUpcomingToday || isTomorrow) {
        const inner = isMobile
          ? `<span class="delivery-chip-left"><i class="delivery-led is-planned"></i><strong class="mono">${escapeHtmlDelivery(slot)}</strong><span class="delivery-chip-status mono">예정</span></span><span class="delivery-chip-summary">정기 납품 예정</span>`
          : `<i class="delivery-led is-planned"></i><span class="mono">${escapeHtmlDelivery(slot)}</span><span class="delivery-chip-tag">예정</span>`;
        return `<span class="delivery-chip is-planned is-upcoming" aria-label="${escapeHtmlDelivery(dateStr)} ${escapeHtmlDelivery(slot)} 예정">${inner}</span>`;
      }
      return '';
    };

    const renderMonth = () => {
      const pad = (n) => String(n).padStart(2, '0');
      monthLabelEl.textContent = `${viewYear}.${pad(viewMonth)}`;

      const firstOfMonth = new Date(Date.UTC(viewYear, viewMonth - 1, 1));
      const daysInMonth = new Date(Date.UTC(viewYear, viewMonth, 0)).getUTCDate();
      const leadBlanks = (firstOfMonth.getUTCDay() + 6) % 7; // Monday = 0
      const totalCells = Math.ceil((leadBlanks + daysInMonth) / 7) * 7;

      const cellsHtml = [];
      for (let i = 0; i < totalCells; i++) {
        const dayNum = i - leadBlanks + 1;
        const cellDate = new Date(Date.UTC(viewYear, viewMonth - 1, dayNum));
        const inMonth = dayNum >= 1 && dayNum <= daysInMonth;
        const dateStr = formatDateYmd(cellDate);
        const isToday = dateStr === todayStr;

        const chips = slots
          .map((slot) => buildChipHtml(dateStr, slot, false))
          .filter(Boolean)
          .join('');

        cellsHtml.push(`
          <div class="delivery-day${inMonth ? '' : ' is-outside'}${isToday ? ' is-today' : ''}" data-date="${dateStr}">
            <div class="delivery-day-head mono">
              <span class="delivery-day-num">${cellDate.getUTCDate()}</span>
              ${isToday ? '<span class="delivery-today-badge">TODAY</span>' : ''}
            </div>
            <div class="delivery-day-chips">${chips}</div>
          </div>
        `);
      }
      gridEl.innerHTML = cellsHtml.join('');
    };

    const renderWeek = () => {
      if (!weekListEl || !weekLabelEl) return;
      const wdNames = ['일', '월', '화', '수', '목', '금', '토'];
      const endUtc = addUtcDays(weekStartUtc, 6);
      const pad = (n) => String(n).padStart(2, '0');
      weekLabelEl.textContent = `${pad(weekStartUtc.getUTCMonth() + 1)}.${pad(weekStartUtc.getUTCDate())} – ${pad(endUtc.getUTCMonth() + 1)}.${pad(endUtc.getUTCDate())}`;

      const rows = [];
      for (let i = 0; i < 7; i++) {
        const dUtc = addUtcDays(weekStartUtc, i);
        const dateStr = formatDateYmd(dUtc);
        const isToday = dateStr === todayStr;
        const wd = wdNames[dUtc.getUTCDay()];
        const chips = slots
          .map((slot) => buildChipHtml(dateStr, slot, true))
          .filter(Boolean)
          .join('');

        rows.push(`
          <div class="delivery-week-day${isToday ? ' is-today' : ''}${chips ? '' : ' is-empty'}">
            <div class="delivery-week-date mono">
              <span>${pad(dUtc.getUTCMonth() + 1)}.${pad(dUtc.getUTCDate())} (${wd})</span>
              ${isToday ? '<span class="delivery-today-badge">TODAY</span>' : ''}
            </div>
            <div class="delivery-week-chips">
              ${chips || '<span class="delivery-week-none mono">납품 기록 없음</span>'}
            </div>
          </div>
        `);
      }
      weekListEl.innerHTML = rows.join('');
    };

    if (prevMonthBtn) {
      prevMonthBtn.addEventListener('click', () => {
        viewMonth -= 1;
        if (viewMonth < 1) { viewMonth = 12; viewYear -= 1; }
        renderMonth();
      });
    }
    if (nextMonthBtn) {
      nextMonthBtn.addEventListener('click', () => {
        viewMonth += 1;
        if (viewMonth > 12) { viewMonth = 1; viewYear += 1; }
        renderMonth();
      });
    }
    if (prevWeekBtn) {
      prevWeekBtn.addEventListener('click', () => {
        weekStartUtc = addUtcDays(weekStartUtc, -7);
        renderWeek();
      });
    }
    if (nextWeekBtn) {
      nextWeekBtn.addEventListener('click', () => {
        weekStartUtc = addUtcDays(weekStartUtc, 7);
        renderWeek();
      });
    }

    renderMonth();
    renderWeek();
  }

  async function loadLearningPreviewData() {
    if (window.location.protocol === 'file:') {
      return null;
    }
    try {
      const res = await fetch('./data/learning.json', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const json = await res.json();
      if (!json || !Array.isArray(json.items) || !json.items.length) return null;
      return json;
    } catch (err) {
      console.warn('[BioForge] Learning hub preview using static fallback cards:', err);
      return null;
    }
  }

  function renderLearningPreview(learningData) {
    const gridEl = document.getElementById('learning-preview-grid');
    if (!gridEl || !learningData || !Array.isArray(learningData.items) || !learningData.items.length) return;

    const latestGame = learningData.items.find((it) => it.track === 'gamedev' || it.category === 'hanjum');
    const latestAi = learningData.items.find((it) => it.track === 'ai-harness');
    const latestPaper = learningData.items.find((it) => it.track === 'papers' || it.category === 'paper');
    const featured = [];
    [latestGame, latestAi, latestPaper].forEach((it) => {
      if (it && !featured.includes(it) && featured.length < 3) featured.push(it);
    });
    learningData.items.forEach((it) => {
      if (featured.length < 3 && !featured.includes(it)) featured.push(it);
    });

    const resolveThumb = (src) => {
      if (!src) return '';
      const s = String(src).trim();
      if (s.startsWith('http://') || s.startsWith('https://') || s.startsWith('data:')) return s;
      if (s.startsWith('../assets/')) return `./${s.slice(3)}`;
      if (
        s.startsWith('./assets/') ||
        s.startsWith('./gamedev/') ||
        s.startsWith('./ai-harness/') ||
        s.startsWith('./papers/') ||
        s.startsWith('./glossary/')
      ) {
        return `./learning/${s.slice(2)}`;
      }
      return s;
    };

    gridEl.innerHTML = featured
      .map((item) => {
        const isPaper = item.category === 'paper';
        const thumbSrc = resolveThumb(item.cover_image);
        const slideCount = Array.isArray(item.slides) ? item.slides.length : 0;
        return `
          <article class="learning-preview-card${isPaper ? ' is-paper' : ''}">
            <div class="learning-preview-top mono">
              <span class="learning-preview-badge">${escapeHtmlDelivery(item.badge)}</span>
              <span>${escapeHtmlDelivery(item.date)} · ${slideCount}장 · ${escapeHtmlDelivery(item.read_minutes || 3)}분 컷</span>
            </div>
            ${
              thumbSrc
                ? `<a class="learning-preview-thumb" href="./learning/deck.html?id=${encodeURIComponent(item.id)}" aria-label="${escapeHtmlDelivery(item.title)}">
                    <img src="${escapeHtmlDelivery(thumbSrc)}" alt="${escapeHtmlDelivery(item.cover_alt || item.title)}" loading="lazy" width="1280" height="720" />
                  </a>`
                : ''
            }
            <div class="learning-preview-body">
              <h3><a href="./learning/deck.html?id=${encodeURIComponent(item.id)}">${escapeHtmlDelivery(item.title)}</a></h3>
              <p>${escapeHtmlDelivery(item.why_know || item.subtitle || '')}</p>
              <a class="learning-preview-link mono" href="./learning/deck.html?id=${encodeURIComponent(item.id)}">3분 슬라이드 보기 →</a>
            </div>
          </article>
        `;
      })
      .join('');
  }

  function setupScrollSpy() {
    const progressBar = document.getElementById('scroll-progress-bar');
    const navLinks = Array.from(document.querySelectorAll('.site-nav a[data-section]'));
    const targets = ['overview', 'deliveries', 'learning', 'office', 'gallery', 'changelog', 'controls']
      .map((id) => ({ id, el: document.getElementById(id) }))
      .filter((t) => t.el);

    const update = () => {
      const doc = document.documentElement;
      const scrollTop = window.scrollY || doc.scrollTop || 0;
      const maxScroll = Math.max(1, doc.scrollHeight - window.innerHeight);
      if (progressBar) {
        const pct = Math.min(100, Math.max(0, (scrollTop / maxScroll) * 100));
        progressBar.style.width = `${pct.toFixed(1)}%`;
      }
      let currentId = 'overview';
      const probeY = scrollTop + 140;
      for (const t of targets) {
        const rect = t.el.getBoundingClientRect();
        const topAbs = rect.top + scrollTop;
        if (topAbs <= probeY) {
          currentId = t.id;
        }
      }
      if (scrollTop + window.innerHeight >= doc.scrollHeight - 24) {
        currentId = 'controls';
      }
      navLinks.forEach((a) => {
        a.classList.toggle('is-current', a.getAttribute('data-section') === currentId);
      });
    };

    window.addEventListener('scroll', update, { passive: true });
    window.addEventListener('resize', update, { passive: true });
    update();
  }

  async function init() {
    setupMobileMenu();
    setupLightbox();
    setupTrailerPlayer();
    setupFilterButtons();
    setupInspectorSteppers();
    setupScrollSpy();
    setupIdeaInbox();

    studioData = await loadStudioData();
    resolvePlayLinks(studioData);
    hydrateMeta(studioData);
    renderFloorplan(studioData);
    renderDeskPills(studioData);

    const deliveryData = await loadDeliveryData();
    renderDeliveryCalendar(deliveryData);

    const learningData = await loadLearningPreviewData();
    renderLearningPreview(learningData);

    // Default active desk: #0 총괄디렉터
    selectDesk('0');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
