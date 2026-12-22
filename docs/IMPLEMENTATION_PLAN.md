# GAME 상세 구현 계획 (2026-12-21)

GAME(가칭)은 MIE 브랜드의 고전 게임 모음 앱이다. 광고·가입·데이터 수집 없이 기기 안에서만 동작한다.
이 문서는 개발 스레드(사람·에이전트)가 그대로 따라 만들 수 있도록 단계별로 자세히 적은 계획이다.

- 기준 문서: Drive 「GAME 기획서」, 「MIE 컨셉과 기획의도」
- 디자인: Figma `GAME` 파일, 페이지 `G0 디자인` — https://www.figma.com/design/wBVDfO5SCn7n6MHzjtJ0Wr
- (제안) 표시: 기획서 10장 미정 항목은 기획서의 제안대로 진행한다. v1 게임 6개, 앱 이름 GAME 유지, 오목은 컴퓨터 상대 포함, iPhone 먼저 출시. 사용자가 확정하기 전까지 (제안)이다.

## 0. 진행 방식 (모든 단계 공통)

각 단계(M0~M5)는 아래 순서를 따른다. 사용자에게 단계마다 묻지 않는다.

1. **계획 확인**: 이 문서의 해당 단계를 코드·디자인과 대조해 빠진 것, 모순, 위험을 찾아 계획을 보완한다.
2. **개발**: 브랜치 `mN-<이름>`에서 구현, 테스트 작성, PR 생성. PR 하나 = 단계 하나.
3. **검정**: 보안·버그·성능·접근성·디자인 일치·MIE 원칙·상표 등 3000개 이상의 점검 관점(체크리스트)으로 PR을 살핀다. 찾은 문제는 고치고 테스트를 더한다. 점검 기록은 `docs/qa/mN-audit.md`.
4. **최종 검정**: 앞 단계와 독립적으로 PR을 다시 읽고 CI·테스트·분석을 돌려 통과/불통과를 판정한다. 불통과면 3으로 돌아간다.
5. **머지**: 최종 검정 통과 후 squash 머지, 다음 단계로.

공통 완료 기준(모든 PR):
- `dart format --set-exit-if-changed lib test`, `flutter analyze`(경고 0), `flutter test` 모두 통과.
- 게임 규칙 코드는 화면과 분리된 순수 Dart(`lib/src/games/<game>/*_engine.dart`)이며 단위 테스트로 고정.
- 무작위는 `Random(seed)`를 주입 받아 테스트에서 재현 가능.
- 저장 형식은 JSON + `v`(버전) 필드. 읽기 실패·형식 오류·범위 밖 값은 조용히 버리고 새 게임으로 시작(앱이 죽지 않음).
- 화면 글자는 모두 l10n(영어 원본 + 한국어). 하드코딩 문자열 금지.
- 색은 `GameColors`의 이름만 사용(`Color(0xFF...)` 직접 사용 금지, 테마 파일 제외).
- 네트워크 사용 없음. 새 패키지는 꼭 필요할 때만(허용: `shared_preferences`, `flutter_localizations`, `intl`, `package_info_plus`). 
- 상표: '테트리스', '2048', '마인스위퍼'(상표 표기), '오델로' 등의 이름·로고·고유 화면을 쓰지 않는다.

## 1. 기술 구조

```
lib/
  main.dart                 # runApp(GameApp(storage: PrefsStorage()))
  src/
    app.dart                # MaterialApp, 테마, l10n, 홈
    theme/game_colors.dart  # MIE 색
    theme/game_theme.dart
    l10n/app_en.arb, app_ko.arb (+ 생성 파일)
    core/
      game_id.dart          # enum GameId { sudoku, blocks, mines, merge, solitaire, omok }
      difficulty.dart       # enum Difficulty { easy, normal, hard }
      storage.dart          # abstract GameStorage + PrefsStorage + MemoryStorage(테스트)
      save_store.dart       # 게임별 저장/불러오기/삭제, 마지막 플레이 게임
      records.dart          # 게임별 기록(최고 점수, 가장 빠른 시간, 이긴/진 판)
      settings.dart         # 소리, 진동 (ChangeNotifier)
      feedback.dart         # 진동(HapticFeedback)·소리(SystemSound) 한 곳
      game_clock.dart       # 앱이 멈추면 멈추는 경과 시간
    screens/
      home_page.dart        # 01 홈
      settings_page.dart    # 02 기록과 설정
    widgets/
      game_scaffold.dart    # 공통 틀: 뒤로·이름·?·멈춤, 정보 줄, 판, 도구
      rules_sheet.dart      # 03
      pause_sheet.dart      # 04
      difficulty_sheet.dart # 05
      result_dialog.dart    # 06 / 16
      tool_button.dart
    games/
      registry.dart         # GameId → 이름, 설명, 아이콘, 페이지 생성, 난이도 유무, 기록 요약
      sudoku/  sudoku_engine.dart, sudoku_generator.dart, sudoku_page.dart, sudoku_board.dart
      blocks/  blocks_engine.dart, blocks_pieces.dart, blocks_page.dart
      mines/   mines_engine.dart, mines_page.dart
      merge/   merge_engine.dart, merge_page.dart
      solitaire/ solitaire_engine.dart, cards.dart, solitaire_page.dart
      omok/    omok_engine.dart, omok_ai.dart, omok_page.dart
```

- 상태 관리: 각 게임 페이지가 엔진 객체를 `State`에 들고 `setState`. 공통 설정·기록은 `ChangeNotifier` + `InheritedNotifier`(provider 없이).
- 저장: `shared_preferences`의 문자열 키. 키 이름 `save.<gameId>`, `records.<gameId>`, `settings`, `last_game`.
- 자동 저장 시점: 매 수(턴제 게임), 블록 내리기는 조각이 놓일 때 + 앱이 `paused/inactive`일 때 + 페이지를 나갈 때.
- 시간: `GameClock`이 `elapsedMs`를 누적. 앱이 백그라운드로 가면 멈추고, 저장에 포함.
- 아이콘: Figma와 같은 선 아이콘을 `CustomPainter`로 직접 그린다(이미지 파일·아이콘 폰트 추가 없음). Material Icons는 써도 되지만 Figma 모양에 가까운 것만.
- 글꼴: Inter를 assets에 넣고(OFL 라이선스 동봉) 한국어는 기기 기본 글꼴.
- 앱 ID: `app.mie.game`. Android/iOS 표시 이름 `GAME`.
- 지원 플랫폼: iOS, Android (+ 테스트용 Linux 데스크톱).

## 2. 디자인 값 (Figma G0)

- 색: ink `#2C2C2C`, red `#FF383C`(틀린 숫자·깃발·오목 마지막 수·기록 지우기), sub `#757575`, border `#D9D9D9`, divider `#E6E6E6`, surface `#F5F5F5`, surface2 `#F0F0F0`, white, blue `#5CA2F0`(스도쿠 사용자 입력), blockLanded `#C8C8C8`, cardRed `#E0524F`.
- 숫자 합치기 타일 회색 단계: 2 `#FFFFFF`(테두리 `#E6E6E6`), 4 `#E6E6E6`, 8 `#CFCFCF`, 16 `#B0B0B0`, 32 `#8F8F8F`, 64 `#6E6E6E`, 128 `#4D4D4D`, 256 `#3A3A3A`, 512 이상 `#2C2C2C`. 16 이상 흰 글자.
- 크기: 화면 393×852 기준, 좌우 여백 16(게임 판)·24(목록), 카드 모서리 12, 버튼 알약(높이 52), 시트 위 모서리 20, 움직임 250ms easeOutCubic.
- 홈: 로고 `GAME`(Inter Bold 34, 자간 -3%, 밑줄 3px) + `Make play easy`, 오른쪽 위 설정 아이콘. 하던 게임이 있으면 먹색 '이어 하기' 카드(게임 이름·난이도, 시간·진행 요약, 흰 원 재생 버튼). 목록 6줄(아이콘 상자 48, 이름, 한 줄 설명, 오른쪽 기록 요약).
- 게임 화면 공통: 위 막대(뒤로, 가운데 이름, ? 규칙, ‖ 멈춤), 정보 줄(왼쪽 난이도/점수, 오른쪽 시간), 판, 아래 도구.
- 난이도가 있는 게임(스도쿠·지뢰 찾기·오목)은 목록에서 누르면 난이도 시트(05). 하던 판이 있으면 바로 이어 하기(새 게임은 멈춤 시트에서).
- 결과: 가운데 카드(06/16). 최고 기록이면 '최고 기록' 알약.

## 3. 단계별 상세

### M0 기반 (PR 1)
- `flutter create --org app.mie --project-name game --platforms ios,android,linux`.
- CI(`.github/workflows/ci.yaml`): format, analyze, test, Linux 통합 테스트(xvfb), Android debug APK 빌드. `permissions: contents: read`, Flutter 3.50.3.
- 테마, 색, Inter 글꼴, l10n(en/ko), `GameStorage`·`SaveStore`·`Records`·`Settings`·`GameClock`·`Feedback`.
- 홈(01), 기록과 설정(02: 기록 요약, 소리·진동 토글, 기록 지우기 확인 대화상자, 안내 문구, 버전), 공통 시트(03·04·05), 결과 대화상자(06).
- `registry.dart`: 6개 게임 등록. 아직 만들지 않은 게임은 `enabled: false`로 목록에서 숨기고, 각 단계에서 켠다. 목록이 비어 있으면(M0) 안내 한 줄만 보인다.
- 테스트: 저장소(손상된 JSON 무시), 기록 갱신 규칙, 설정 유지, 홈 위젯 테스트(이어 하기 카드 표시/숨김), 시트 동작, l10n 키 누락 검사(en/ko 키 집합 동일).
- Android: release 매니페스트에 INTERNET 권한 없음 확인. `android:allowBackup` 은 기본 유지(기기 백업으로 기록 보존).

### M1 스도쿠 (PR 2)
- 생성기: 무작위 완성판(백트래킹, 숫자 순서 섞기) → 칸을 대칭적으로 지우며 해가 하나인지 검사(해 개수 2에서 중단하는 풀이기). 난이도별 남길 칸 수: 쉬움 40~45, 보통 32~35, 어려움 26~29. 생성은 `compute`/isolate로 화면 멈춤 없이(목표 < 300ms, 최대 2초에서 타임아웃 시 현재 최선 사용).
- 엔진: `givens`, `values`, `notes`(칸마다 1~9 비트마스크), `selected`, 실행 취소 스택(값·메모 변경 모두, 최대 500), `isComplete`, 충돌 검사(같은 줄·열·상자에 같은 숫자 → 빨강). '틀린 칸 표시'는 해답과 다르면 빨강(기획서: 켜기/끄기는 v1에선 항상 켬 (제안)).
- 숫자를 넣으면 같은 줄·열·상자의 그 숫자 메모 자동 제거. 9개 다 쓴 숫자는 숫자판에서 흐리게.
- UI: Figma 10 그대로. 선택 칸 `#E6E6E6`, 같은 줄·열·상자 `#F5F5F5`, 같은 숫자도 `#E6E6E6`. 지우기, 메모 토글(켜지면 회색 바탕), 되돌리기.
- 완료: 결과 대화상자, 기록(난이도별 가장 빠른 시간, 푼 판 수), 저장 삭제.
- 테스트: 생성기 유일해(여러 seed), 난이도 칸 수, 풀이기, 엔진 동작, 직렬화 왕복, 손상 저장 무시, 위젯 테스트(숫자 넣기·메모·되돌리기·완료).

### M2 블록 내리기 (PR 3)
- 독자 규칙·디자인: 판 9열 × 16행. 조각 세트(독자): 3칸 2종(I3, L3), 4칸 4종(O, T, S, L), 5칸 3종(플러스 +, U, 긴 L5) — 총 9종, 모두 먹색 한 가지. '7가지 4칸 조각 + 10×20 판 + 조각별 색' 조합을 쓰지 않는다.
- 생성: 9종을 섞은 가방(bag) 방식, 다음 2개 미리보기.
- 회전: 시계 방향, 벽 차기(0, ±1, ±2 칸 옆, 위로 1칸 순서로 시도).
- 낙하 속도: 단계 L에서 `max(100, 800 - (L-1)*70)` ms. 줄 10개마다 단계 +1.
- 점수: 한 번에 지운 줄 1/2/3/4+ → 100/300/500/800 × 단계, 빠른 내리기 칸당 1, 떨어뜨리기 칸당 2.
- 놓임 지연: 바닥에 닿은 뒤 400ms(움직이면 다시, 최대 15번).
- 끝: 새 조각이 놓일 자리가 막히면 게임 끝(16). 최고 점수 기록.
- 조작: 아래 5 버튼(왼쪽·돌리기·오른쪽·내리기·떨어뜨리기, 누르고 있으면 반복 170ms 후 50ms), 판 위 제스처(가로 끌기 = 칸 이동, 탭 = 돌리기, 아래로 빠르게 밀기 = 떨어뜨리기).
- 엔진은 `tick()`과 입력 메서드만 가진 순수 Dart(시간은 밖에서 주입). 화면은 `Ticker`.
- 앱이 백그라운드로 가면 자동 멈춤 + 저장, 돌아오면 멈춤 시트.
- 테스트: 회전·벽 차기, 줄 지우기, 점수, 게임 끝, 가방 공정성, 직렬화, 위젯(버튼 동작).

### M3 지뢰 찾기 + 숫자 합치기 (PR 4)
- 지뢰 찾기: 쉬움 9×9/10, 보통 12×12(화면 맞춤)/24, 어려움 14×14/36 (제안, 393폭에서 칸 ≥ 24). 첫 탭은 그 칸과 주변 8칸에 지뢰가 없도록 그때 배치. 0이면 퍼지며 열기(BFS, 재귀 금지). 열린 숫자 칸을 누르면 주변 깃발 수가 같을 때 나머지 열기(코드). 길게 누르기 = 깃발, 아래 열기/깃발 토글. 지면 모든 지뢰 보이기(빨강은 밟은 지뢰만). 기록: 난이도별 가장 빠른 시간.
- 숫자 합치기: 4×4, 시작 타일 2개, 새 타일 90% 2 / 10% 4, 밀기 규칙(한 번 합쳐진 타일은 같은 이동에 다시 합쳐지지 않음), 움직임 없으면 새 타일 없음, 2048 달성 시 '계속하기' 가능, 움직일 수 없으면 끝. 되돌리기 1단계(최근 한 수)… (제안: 무제한 대신 직전 한 수만). 점수 = 합쳐진 값의 합, 최고 점수, 가장 큰 수 기록. 스와이프 4방향(+ 키보드 화살표).
- 테스트: 지뢰 배치 안전성, 퍼짐, 승패 판정, 합치기 규칙 표준 사례 전부, 게임 끝 판정, 직렬화.

### M4 솔리테어 + 오목 (PR 5)
- 솔리테어(클론다이크, 한 장 뒤집기): 52장, 7열, 덱/버림/모으는 곳 4. 카드를 탭하면 갈 수 있는 곳으로 자동 이동(우선순위: 모으는 곳 → 다른 열(뒤집힌 카드가 드러나는 곳 우선)). 끌어서 옮기기도 지원. 덱을 다 넘기면 다시 뒤집기(무제한). 되돌리기(무제한). 모든 카드가 앞면이면 '자동 정리'로 한 번에 끝. 이기면 기록(이긴 판, 가장 빠른 시간, 이동 수). 카드 그림은 직접 그린 단순한 글자 + 무늬(♠♥♦♣ 글자).
- 오목: 15×15, 나는 흑(먼저), 컴퓨터 백. 규칙: 정확히 다섯(장목은 승리 아님 — (제안) 단순화: 다섯 이상이면 승리). 컴퓨터: 점수표 평가(열린 넷·막힌 넷·열린 셋…) + 쉬움(무작위성 큼)/보통(1수 평가)/어려움(2수 탐색 + 위협 우선). 컴퓨터 생각은 isolate나 프레임 분할로 화면 멈춤 없이(< 500ms). 마지막 수 빨간 점. 되돌리기 = 내 수와 컴퓨터 수 한 쌍. 무승부(판이 가득 참) 처리. 기록: 이긴/진 판.
- 테스트: 솔리테어 이동 규칙 전부, 자동 이동 우선순위, 승리 판정, 직렬화. 오목 승리 판정(가로·세로·대각 둘), AI가 즉시 이기는 수/막아야 할 수를 고르는지.

### M5 점검·출시 준비 (PR 6)
- 통합 테스트(Linux): 각 게임 시작 → 몇 수 → 앱 재시작(저장 유지) → 이어 하기.
- 접근성: 모든 버튼 `Semantics` 라벨, 글자 크기 1.3배에서 넘침 없음, 터치 영역 ≥ 44.
- 성능: 블록 내리기 60fps 유지(불필요한 rebuild 없음, `RepaintBoundary`), 오목 AI 시간 측정 테스트.
- 상표 점검 문서 `docs/trademark-check.md`, 스토어 문구 초안(en/ko) `docs/store.md`, 개인정보 처리방침 초안(수집 없음).
- 앱 아이콘(직접 그린 단순한 로고)과 스플래시(흰 바탕).
- README 갱신.

## 4. Figma 화면 노드 (파일 키 `wBVDfO5SCn7n6MHzjtJ0Wr`)

화면을 확인할 때는 Figma `get_screenshot`(읽기 전용, 크레딧 없음)에 아래 노드 ID를 넣는다. AI·생성 기능은 쓰지 않는다.

| 화면 | 노드 |
|---|---|
| 00 디자인 메모 | 5:571 |
| 01 홈 | 2:2 |
| 02 기록과 설정 | 2:71 |
| 03 규칙 보기 시트 | 5:2 |
| 04 멈춤 시트 | 5:133 |
| 05 새 게임 난이도 시트 | 5:262 |
| 06 완료 | 5:347 |
| 10 스도쿠 | 3:2 |
| 11 블록 내리기 | 3:121 |
| 12 지뢰 찾기 | 4:2 |
| 13 숫자 합치기 | 4:143 |
| 14 솔리테어 | 4:199 |
| 15 오목 | 4:330 |
| 16 블록 내리기 끝 | 5:476 |
