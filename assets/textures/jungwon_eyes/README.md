# 남/녀 10종 투명 눈 프린팅 스티커 (ssets/textures/jungwon_eyes/)

> 기존 modular/ 및 scripts/를 건드리지 않고 격리 추가된 3D Tampo 프린팅용 눈 스티커 10종입니다.

## 1. 파일 매핑 (1024x384 RGBA PNG, 투명 배경 + 불투명 흰자 보존)
- **남성 5종 (직선 아이라인 스타일):**
  - eye_male_01_hero.png, eye_male_02_sharp.png, eye_male_03_fierce.png, eye_male_04_calm.png, eye_male_05_bright.png
- **여성 5종 (풍성한 속눈썹 & 윙 아이라인 스타일):**
  - eye_female_01_anime.png, eye_female_02_soft.png, eye_female_03_cat.png, eye_female_04_chic.png, eye_female_05_sparkle.png

## 2. 권장 적용 방식 (3D Tampo 투영)
- 3D 헤드 메쉬의 
ext_pass Spatial 셰이더에서 로컬 버텍스 좌표 기반으로 정면 투영하면 0mm 곡면 밀착 + 앞머리 깊이 가림(Depth Occlusion)이 자연스럽게 유지됨.
- 지원 유니폼: eye_spacing (눈 사이 거리, 홍채 왜곡 없이 중심선 대칭 이동), eye_offset_y (눈 높이), eye_scale (눈 크기).

## 3. 알려진 참고사항
- 실제 셰이더/마이페이지 UI 적용 코드는 docs/jungwon/local_scripts_reference.patch (eye_sticker_projector.gd, my_page_panel.gd)에 레퍼런스로 수록됨.