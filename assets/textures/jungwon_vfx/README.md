# 절제된 격투 타격감 VFX 텍스처 6종 (ssets/textures/jungwon_vfx/)

> 기존 modular/ 및 scripts/를 건드리지 않고 격리 추가된 EMPED 독자 격투 VFX 텍스처(6종 RGBA) 번들입니다.  
> **설계 원칙:** 격투게임 실루엣 최우선 — 모든 링 중앙 60~70% 완전 투명, 거대 불투명 먼지/눈부신 백화 금지, 깔끔한 4~5F 피격자 점멸 + 소형 방향 스파크 지향.

## 1. 파일 매핑 (전 6종 투명 배경, order_max_alpha = 0, 0% 검은 할로)
- fx_impact_spark_radial.png (512x512 RGBA): 비대칭 침상 임팩트 스파크 (지상 경직/접촉 타격)
- fx_shockwave_ring_mask.png (512x512 RGBA): 중앙 60% 완전 투명 얇은 방사 충격파 링 (바닥 바운드 앰버 / 공중 상승 시안)
- fx_ground_crater_decal.png (512x512 RGBA): 절제된 방사형 석재 균열 크레이터 (바닥 바운드 착지점)
- fx_otg_pulse_ring_mask.png (512x512 RGBA): 중앙 70% 완전 투명 점선 + 4방위 셰브론 바닥 링 (DOWNED_OTG_PICKUP 민트-라임 펄스 큐 / 무적 기상 실버 실드 링)
- fx_dust_ring_flipbook_4x4.png (1024x1024 4x4 16프레임 RGBA): 중앙이 비어 있는 저고도(Y <= 0.24m) 링형 더스트 확장·소멸 플립북
- fx_slash_trail_mask.png (512x256 RGBA): 테이퍼드 키네틱 브러시/공중 리본 트레일 마스크

## 2. 페어링 셰이더 (shaders/jungwon_vfx/)
- fx_kinetic_ring.gdshader, fx_ground_crater.gdshader, fx_otg_pulse_ring.gdshader, fx_dust_flipbook.gdshader, fx_air_trail.gdshader

## 3. 알려진 참고사항
- 인게임 풀링 컨트롤러(HitStateVfxController, 58노드 사전 파킹 풀) 및 ighter_base.gd 시그널 연결·	oon_character.gdshader 피격 점멸 플래시 보정 패치는 docs/jungwon/local_scripts_reference.patch 참고.