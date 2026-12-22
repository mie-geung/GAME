# GAME (MIE) — 작업 규칙

- 모든 설명·커밋 메시지·주석은 한국어로 쉽게 쓴다.
- 계획: `docs/IMPLEMENTATION_PLAN.md`. 디자인: Figma https://www.figma.com/design/wBVDfO5SCn7n6MHzjtJ0Wr (페이지 `G0 디자인`).
- Figma AI 기능·크레딧이 드는 기능(generate_image, generate_vector_illustration, weave, 생성형 플러그인 등)은 절대 쓰지 않는다.
- '테트리스' 등 다른 게임의 상표 이름·고유 모양·색을 쓰지 않는다.
- PR 하나 = 단계 하나. 머지 전 `dart format`, `flutter analyze`, `flutter test` 통과.
- Flutter SDK: /opt/flutter/bin (PATH에 추가해서 사용).
