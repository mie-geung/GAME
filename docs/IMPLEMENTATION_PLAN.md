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
- 네트워크 사용 없음. 새 패키지는 꼭 필요할 때만(허용: `material_ui`, `shared_preferences`, `flutter_localizations`, `intl`, `package_info_plus`). Flutter 3.50에서 `package:flutter/material.dart`는 사용 중단(deprecated)이라 `flutter analyze`가 실패한다 → 항상 `package:material_ui/material_ui.dart`를 쓴다(아래 'M0 계획 확인 결과' 참고).
- 상표: '테트리스', '2048', '마인스위퍼'(상표 표기), '오델로' 등의 이름·로고·고유 화면을 쓰지 않는다.

## 1. 기술 구조

```
lib/
  main.dart                 # final storage = await PrefsStorage.open(); runApp(GameApp(storage: storage))
  src/
    app.dart                # MaterialApp, 테마, l10n, 홈
    theme/game_colors.dart  # MIE 색
    theme/game_theme.dart
    l10n/app_en.arb, app_ko.arb (+ 생성 파일)
    core/
      game_id.dart          # enum GameId { sudoku, blocks, mines, merge, solitaire, omok }
      difficulty.dart       # enum Difficulty { easy, normal, hard }
      storage.dart          # abstract GameStorage + PrefsStorage + MemoryStorage(테스트)
      save_store.dart       # SaveStore: 게임별 저장/불러오기/삭제, 가장 최근 저장(이어 하기 카드)
      records.dart          # RecordsStore: 게임별 기록(최고 점수, 가장 빠른 시간, 이긴/진 판)
      settings.dart         # GameSettings: 소리, 진동 (ChangeNotifier)
      app_scope.dart        # AppScope(InheritedWidget): 저장소·기록·설정·피드백·게임 목록 전달
      format.dart           # 시간(mm:ss)·숫자(12,480) 글자 만들기
      feedback.dart         # GameFeedback: 진동(HapticFeedback)·소리(SystemSound) 한 곳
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
      game_icons.dart       # 6개 게임 아이콘·설정(슬라이더) 아이콘 CustomPainter
      pill_button.dart      # 먹색 알약 / 테두리 알약 / 글자 버튼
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
- 저장: `shared_preferences`의 문자열 키. 키 이름 `save.<gameId>`, `records.<gameId>`, `settings`. (`last_game` 키는 쓰지 않는다: 이어 하기 카드는 저장들 중 `savedAt`이 가장 최근인 것. 상세는 'M0 계획 확인 결과'.)
- 자동 저장 시점: 매 수(턴제 게임), 블록 내리기는 조각이 놓일 때 + 앱이 `inactive`/`hidden`이 될 때 + 페이지를 나갈 때(뒤로·목록으로). 끝난 판은 저장하지 않는다(저장 삭제).
- 시간: `GameClock`이 `elapsedMs`를 누적. 앱이 백그라운드(`hidden`)로 가면 멈추고, 저장에 포함. 돌아오면 멈춤 시트(04)를 띄우고 '계속하기'를 눌러야 다시 흐른다(모든 게임 공통).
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
- 난이도가 있는 게임(스도쿠·지뢰 찾기·오목)은 목록에서 누르면 난이도 시트(05). 하던 판이 있으면 바로 이어 하기(새 게임은 멈춤 시트에서). 멈춤 시트·결과 카드의 '새 게임'도 난이도 게임이면 05 시트(현재 난이도가 미리 선택됨)를 거친다.
- 결과: 가운데 카드(06/16). 최고 기록이면 '최고 기록' 알약.

## 3. 단계별 상세

### M0 기반 (PR 1)
- `flutter create --org app.mie --project-name game --platforms ios,android,linux`.
- CI(`.github/workflows/ci.yaml`): format, analyze, test, Linux 통합 테스트(xvfb), Android debug APK 빌드. `permissions: contents: read`, Flutter 3.50.3.
- 테마, 색, Inter 글꼴, l10n(en/ko), `GameStorage`·`SaveStore`·`Records`·`Settings`·`GameClock`·`Feedback`.
- 홈(01), 기록과 설정(02: 기록 요약, 소리·진동 토글, 기록 지우기 확인 대화상자, 안내 문구, 버전), 공통 시트(03·04·05), 결과 대화상자(06).
- `registry.dart`: 6개 게임 등록. 아직 만들지 않은 게임은 `enabled: false`로 목록·기록 화면·이어 하기 카드에서 숨기고, 각 단계에서 켠다. 목록이 비어 있으면(M0) 안내 한 줄만 보인다. 위젯 테스트는 `GameApp(games: [가짜 게임])`으로 목록·이어 하기·시트를 시험한다.
- 테스트: 저장소(손상된 JSON 무시), 기록 갱신 규칙, 설정 유지, 홈 위젯 테스트(이어 하기 카드 표시/숨김), 시트 동작, l10n 키 누락 검사(en/ko 키 집합 동일). 전체 목록은 'M0 계획 확인 결과 > 테스트 목록'.
- Android: release 매니페스트에 INTERNET 권한 없음 확인(CI에서 병합된 release 매니페스트를 검사). `android:allowBackup` 은 기본 유지(기기 백업으로 기록 보존).

### M1 스도쿠 (PR 2)
상세 결정은 아래 'M1 계획 확인 결과'를 따른다(이 절과 다르면 그 절이 우선).
- 생성기: 무작위 완성판(백트래킹, 숫자 순서 섞기) → 칸을 180° 회전 대칭 쌍으로 지우며 해가 하나인지 검사(해 개수 2에서 중단하는 비트마스크 풀이기). 난이도별 남길 칸 수: 쉬움 40~45, 보통 32~35, 어려움 26~29. 생성은 **메인 isolate에서 동기로**, 시간 예산 250ms(`Stopwatch`)를 넘으면 지금까지 가장 좋은(칸이 가장 적은) 유일해 퍼즐을 쓴다. 미리 재 본 값: 900판 평균 < 1ms, 최대 약 3ms(데스크톱) → `compute`/isolate 불필요(위젯 테스트에서 isolate는 가짜 시간 때문에 끝나지 않는 위험도 없앰).
- 엔진: `givens`, `values`, `notes`(칸마다 1~9 비트마스크), `selected`, 실행 취소 스택(값·메모 변경 모두, 최대 200 — 저장 크기 제한 때문), `isSolved`. 빨강은 **해답과 다른 내 숫자만**(충돌 칸을 따로 빨갛게 하지 않음 — 맞는 숫자가 빨개지는 혼란 방지, Figma 10의 빨간 3도 충돌 없는 틀린 칸). '틀린 칸 표시'는 v1에선 항상 켬 (제안).
- 숫자를 넣으면 같은 줄·열·상자의 그 숫자 메모 자동 제거. 맞게 9개 다 놓은 숫자는 숫자판에서 흐리게(`#D9D9D9`) + 누를 수 없음.
- UI: Figma 10 그대로. 선택 칸 `#E6E6E6`(divider), 같은 줄·열·상자 `#F5F5F5`(surface). 같은 숫자 바탕 강조는 **하지 않는다**(Figma 10에 없음). 지우기, 메모 토글(켜지면 `#F5F5F5` 바탕 + 먹색 글자), 되돌리기.
- 완료: 결과 대화상자, 기록(난이도별 가장 빠른 시간, 푼 판 수), 저장 삭제.
- 테스트: 'M1 계획 확인 결과 > 테스트 목록'.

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
- 솔리테어(클론다이크, 한 장 뒤집기): 52장, 7열, 덱/버림/모으는 곳 4. 카드를 탭하면 갈 수 있는 곳으로 자동 이동(우선순위: 모으는 곳 → 다른 열(뒤집힌 카드가 드러나는 곳 우선)). 끌어서 옮기기도 지원. 덱을 다 넘기면 다시 뒤집기(무제한). 되돌리기(무제한). 모든 카드가 앞면이면 '자동 정리'로 한 번에 끝. 이기면 기록(이긴 판, 가장 빠른 시간, 이동 수). 카드 그림은 직접 그린 단순한 글자 + 무늬(무늬는 CustomPainter로 그림 — ♠♥♦♣ 글자는 Inter에 없고 iOS에서 그림 문자로 바뀔 수 있음).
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

## M0 계획 확인 결과 (계획 확인 스레드)

2026-12-22. M0 글을 Figma 00~06, 뒤 단계(M1~M5)가 기반에 바라는 것, Flutter 3.50.3 실제 동작과 대조했다.
아래 결정은 M0 개발의 기준이다. 위 본문과 다르면 이 절을 따른다(본문의 모순은 이미 고쳤다).

### A. 꼭 알아야 할 위험 (먼저 읽기)

1. **`package:flutter/material.dart` 금지.** Flutter 3.50.3에서는 이 라이브러리가 `@Deprecated`라서 import만 해도 `flutter analyze`가 경고(=실패)를 낸다. `flutter create` 템플릿도 이미 `material_ui: ^1.14.0` + `import 'package:material_ui/material_ui.dart';`를 쓴다. 이것을 그대로 쓴다. `flutter gen-l10n`도 `material_ui`가 의존성에 있으면 `material_ui`의 `GlobalMaterialLocalizations`를 쓰는 코드를 만든다(직접 확인함). `flutter_localizations`의 `GlobalMaterialLocalizations`를 손으로 import하지 말 것(타입이 달라 한국어 Material 글자가 안 나온다). 위젯 delegates는 `AppLocalizations.localizationsDelegates`만 쓴다. DAY 앱(3.47.9)의 import는 그대로 베끼지 않는다.
2. `cupertino_icons`는 템플릿에서 지운다(안 씀).
3. 템플릿 Android는 AGP 9.3.1 · Kotlin 2.4.20 · Gradle 9.5.0 · Java 17. CI도 Java 17(temurin). 플러그인(`shared_preferences_android`, `package_info_plus`)이 AGP 9와 빌드되는지는 CI의 디버그 APK 빌드로 확인한다(이 컨테이너에는 Android SDK가 없을 수 있음).
4. `flutter pub get` 후 `pubspec.lock`을 커밋한다(앱이므로).
5. 끝난 판을 다시 저장하면 이어 하기 카드에 '끝난 판'이 살아난다. 결과가 나면 저장 삭제 후 `isOver=true`로 바꿔 이후 자동 저장(뒤로·앱 숨김)이 아무것도 하지 않게 한다(B-6).
6. 카드 무늬 ♠♥♦♣는 Inter에 없고 iOS에서 그림 문자(emoji)로 바뀔 수 있다 → M4에서 무늬는 `CustomPainter`로 그린다(본문 M4의 '무늬 글자'를 이렇게 바꿈).

### B. 결정 사항 (API·형식)

#### B-1. 패키지와 버전 (2026-12-22 pub.dev 확인)

| 패키지 | 제약 | 비고 |
|---|---|---|
| `material_ui` | `^1.14.0` | Material 위젯 (템플릿 기본) |
| `flutter_localizations` | sdk | |
| `intl` | `^0.20.2` | Flutter SDK가 0.20.3에 고정. `flutter pub add intl:any` 후 잠긴 값 사용 |
| `shared_preferences` | `^2.5.6` | 레거시 API `SharedPreferences.getInstance()` 사용(사용 중단 아님) |
| `package_info_plus` | `^10.2.2` | 설정의 버전 글자. Android 매니페스트에 권한 추가 없음(확인함) |
| dev: `flutter_lints` | `^6.0.0` | 템플릿 기본 |
| dev: `integration_test` | sdk | |

그 밖의 패키지(provider, go_router 등)는 넣지 않는다. `pubspec.yaml`의 `flutter: generate: true`는 꼭 둔다(없으면 gen-l10n이 거부).

#### B-2. 프로젝트 만들기와 표시 이름

- `flutter create --org app.mie --project-name game --platforms ios,android,linux .` → Android `namespace`/`applicationId`, iOS 번들 ID, Linux `APPLICATION_ID` 모두 `app.mie.game`(템플릿 결과 확인함).
- 표시 이름 `GAME`: `android/app/src/main/AndroidManifest.xml`의 `android:label="GAME"`, `ios/Runner/Info.plist`의 `CFBundleDisplayName`=`GAME`, `linux/runner/my_application.cc`의 창 제목 `GAME`(+ 기본 창 크기 430×900로 폰처럼).
- 세로 고정: `main()`에서 `SystemChrome.setPreferredOrientations([portraitUp])`, iOS Info.plist `UISupportedInterfaceOrientations`(iPhone)를 세로만. iPad 키는 템플릿 그대로 둔다(M5에서 결정).
- `pubspec.yaml` `version: 1.0.0+1`, `description: "GAME — classic games, made by MIE."`.
- 밝은 테마만(`themeMode: ThemeMode.light`). 다크 모드 없음.

#### B-3. 글꼴 (Inter)

- DAY 앱과 같은 파일을 쓴다: `/home/user/day/assets/fonts/`의 `Inter-Regular.ttf`(400), `Inter-Medium.ttf`(500), `Inter-SemiBold.ttf`(600), `Inter-Bold.ttf`(700)와 `OFL.txt`를 `assets/fonts/`로 **복사**(DAY는 읽기만). Inter 4.001, 라틴·숫자·기호만 남긴 약 64KB 파일이고 `tnum`(같은 폭 숫자) 기능이 남아 있음을 확인했다. ExtraBold는 안 쓰므로 넣지 않는다.
- 복사가 안 되면: https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip 의 `extras/ttf/Inter-*.ttf` 원본을 넣는다(파일당 약 400KB, 허용).
- `main()`에서 `LicenseRegistry.addLicense`로 `assets/fonts/OFL.txt`를 등록(DAY `lib/main.dart`와 같은 방식).
- 한글은 Inter에 없으므로 기기 기본 글꼴로 자동 대체된다(`fontFamilyFallback` 지정 안 함).
- 시간·점수 숫자에는 `FontFeature.tabularFigures()`를 써서 숫자가 바뀔 때 흔들리지 않게 한다.

#### B-4. 색·글자 크기 (`GameColors`, `GameText`)

- `GameColors`(본문 2장 값) + `scrim = Color(0x66000000)`(시트·대화상자 뒤 어둡게, Figma 03~06), `background = white`. 숫자 합치기 회색 단계는 M3에서 `GameColors.mergeTile(value)`로 추가.
- 글자(Figma 01~06 눈대중, 개발 때 `get_metadata`로 한 번 확인): 로고 Inter Bold 34 자간 -1.0(=-3%) + 밑줄 3px 먹색; 부제 14 sub; 위 막대 제목 17 SemiBold; 섹션 이름(‘게임’, ‘기록’, ‘설정’) 13 sub; 목록 이름 16 SemiBold, 설명 13 sub, 오른쪽 기록 13 sub; 이어 하기 카드 작은 글 12 흰색 70%, 제목 20 Bold 흰색, 진행 13 흰색 70%; 시트 제목 20 Bold, 시트 설명 14 sub, 규칙 줄 15(앞에 점); 버튼 16 SemiBold; 결과 제목 22 Bold, 부제 13 sub, 큰 숫자 48 Bold(tnum), '최고 기록' 알약 13 SemiBold 바탕 surface2.
- 모양: 알약 버튼 높이 52(먹색 채움 / 흰 바탕 border 1px / 글자만 sub), 난이도 줄 높이 52 모서리 12 테두리 divider, 선택된 줄은 바탕 surface + 먹색 1.5px 테두리. 시트 위 모서리 20 + 손잡이(36×4, border 색). 결과 카드 좌우 여백 24, 모서리 20. 아이콘 상자 48 모서리 12 바탕 surface. 스위치: 켜짐 트랙 먹색·흰 손잡이.

#### B-5. 저장소 (`GameStorage`)

```dart
abstract interface class GameStorage {
  String? getString(String key);          // 동기 읽기 (시작 때 한 번 불러둔 값)
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}
class PrefsStorage implements GameStorage { static Future<PrefsStorage> open(); }
class MemoryStorage implements GameStorage { MemoryStorage([Map<String, String>? initial]); }
```
- `main()`은 `WidgetsFlutterBinding.ensureInitialized()` → `await PrefsStorage.open()` → `runApp`. 스플래시 없음(흰 화면 잠깐).
- 쓰기 실패(`PlatformException` 등)는 잡아서 무시(`debugPrint`만). 앱이 죽지 않는다.
- 읽은 문자열이 256KB를 넘으면 손상으로 보고 버린다.

#### B-6. 저장 형식 (`SaveStore`)

키 `save.<gameId>` (gameId = `GameId.name`: `sudoku, blocks, mines, merge, solitaire, omok`). 값:
```json
{"v":1,"game":"sudoku","difficulty":"normal","elapsedMs":754000,
 "savedAt":1766400000000,"progress":{"kind":"cellsLeft","value":47},
 "state":{ ...게임 엔진의 toJson()... }}
```
- `difficulty`: `easy|normal|hard` 또는 `null`(난이도 없는 게임). 그 게임이 갖지 않은 난이도면 버림.
- `elapsedMs`: 0 이상 정수. 99:59:59(359999000)를 넘으면 그 값으로 자름. 음수·정수 아님이면 버림.
- `savedAt`: 저장한 시각(ms). 이어 하기 카드는 **켜진(enabled) 게임의 올바른 저장 중 `savedAt`이 가장 큰 것** 하나를 보인다(`last_game` 키 없음).
- `progress`(선택): 홈 카드 둘째 줄용 작은 요약. `kind`는 `cellsLeft`(스도쿠 "47칸 남음"), `score`(블록·합치기 "8,420점"), `minesLeft`(지뢰 "지뢰 12개 남음"), `cardsLeft`(솔리테어 "남은 카드 31장"), `moves`(오목 "23수"). 모르는 kind·음수면 진행 글자만 숨긴다(저장은 유지).
- `state`: 객체여야 함. 내용 검사는 각 게임 엔진의 `fromJson`이 하며, 실패하면 페이지가 `SaveStore.delete` 후 새 게임으로 시작한다.
- `v`가 1이 아니거나 `game`이 키와 다르면 버리고(키 삭제) `null`.
```dart
class SavedGame { final GameId game; final Difficulty? difficulty; final int elapsedMs;
  final int savedAt; final SaveProgress? progress; final Map<String, Object?> state; }
class SaveStore extends ChangeNotifier {
  SaveStore(GameStorage storage, {int Function()? now});
  SavedGame? load(GameId id);
  Future<void> save(SavedGame game);   // savedAt은 now()로 채움
  Future<void> delete(GameId id);
  SavedGame? latest(Iterable<GameId> enabled);
}
```
- JSON 해석은 `try { ... } on Object { return null; }` 한 곳에서(FormatException·TypeError 모두). `as` 캐스팅은 이 안에서만.

#### B-7. 기록 (`RecordsStore`)

키 `records.<gameId>`:
```json
{"v":1,"last":"normal","b":{"normal":{"wins":3,"losses":1,"draws":0,"played":4,
  "bestMs":252000,"bestScore":null,"bestTile":null,"fewestMoves":null}}}
```
- 버킷 `b`: 난이도별 기록 게임(스도쿠·지뢰)은 `easy|normal|hard`, 나머지(블록·합치기·솔리테어·오목)는 `all` 하나. 오목은 난이도가 있어도 기록은 `all`(Figma 02 "3판 이김 · 2판 짐").
- `last`: 마지막으로 결과가 난 난이도. 홈 목록 오른쪽 요약은 이 난이도의 기록(Figma: 스도쿠 "최고 04:12"=보통, 지뢰 "최고 01:36"=쉬움과 일치).
```dart
enum GameOutcome { won, lost, draw, ended } // ended = 점수 게임의 끝
class GameResult { final GameId game; final Difficulty? difficulty; final GameOutcome outcome;
  final int elapsedMs; final int? score; final int? maxTile; final int? moves; }
class RecordBucket { final int wins, losses, draws, played; final int? bestMs, bestScore, bestTile, fewestMoves; }
class GameRecord { final Difficulty? last; final Map<String, RecordBucket> buckets; RecordBucket bucket(Difficulty? d); }
class RecordsStore extends ChangeNotifier {
  GameRecord of(GameId id);
  Future<RecordUpdate> submit(GameResult r, {required bool perDifficulty});
  Future<void> clearAll();             // records.* 6개 키 삭제. 저장(save.*)과 설정은 그대로
}
class RecordUpdate { final RecordBucket before, after; final bool isNewBest; }
```
갱신 규칙(단위 테스트로 고정):
- 항상 `played+1`. `won`→`wins+1`, `lost`→`losses+1`, `draw`→`draws+1`, `ended`→승패 없음.
- `won`일 때만 `bestMs=min`, `fewestMoves=min(moves)`(moves가 있을 때). 진 판의 시간은 기록 안 함.
- `ended`·`won`에서 `score`가 있으면 `bestScore=max`, `maxTile`이 있으면 `bestTile=max`.
- `isNewBest`: 이번 결과로 `bestMs`·`bestScore` 중 하나가 **처음 생겼거나 엄격히 좋아졌을 때** true. 단 점수 0은 제외. 결과 카드의 '최고 기록' 알약은 이것으로 보인다.
- 숫자는 0~2³¹-1로 자른다. 읽을 때 음수·형식 오류 버킷은 빈 버킷으로.

게임별 사용 필드(뒤 단계 기준):

| 게임 | 버킷 | outcome | 기록 화면(02) | 홈 요약(01) |
|---|---|---|---|---|
| 스도쿠 | 난이도별 | won | "쉬움 02:51 · 보통 04:12 · 어려움 —" | "최고 04:12"(last 난이도) |
| 블록 내리기 | all | ended(score) | "최고 점수 12,480" | "최고 12,480" |
| 지뢰 찾기 | 난이도별 | won/lost | 스도쿠와 같은 꼴 | "최고 01:36" |
| 숫자 합치기 | all | ended(score, maxTile) — 2048 이후 '계속하기'해도 결과는 끝날 때 한 번 | "최고 점수 8,420 · 가장 큰 수 512" | "최고 8,420" |
| 솔리테어 | all | won(moves)/lost(포기는 기록 안 함) | "7판 이김 · 가장 빠른 03:58" | "이긴 판 7" |
| 오목 | all | won/lost/draw | "3판 이김 · 2판 짐" | "이긴 판 3" |

기록이 없으면 홈 요약은 빈칸, 기록 화면 값은 "—". 중간에 그만둔(새 게임으로 버린) 판은 기록하지 않는다.

#### B-8. 설정 (`GameSettings`)·피드백 (`GameFeedback`)

- 키 `settings`: `{"v":1,"sound":true,"haptics":true}`. 기본 둘 다 켬(Figma 02). 형식 오류면 기본값.
- `GameSettings extends ChangeNotifier { bool sound, haptics; Future<void> setSound(bool); Future<void> setHaptics(bool); }`
- `GameFeedback(GameSettings)`: `tap()`(selectionClick + SystemSoundType.click), `place()`(lightImpact), `success()`(mediumImpact), `error()`(heavyImpact). 설정이 꺼져 있으면 아무것도 안 함. 이름은 `Feedback`이 아니라 `GameFeedback`(옛 Material `Feedback` 클래스와 겹침 방지). 주의: iOS에서 `SystemSoundType.click`은 소리가 나지 않는다 → M5에서 점검 문서에 적는다(지금은 허용).

#### B-9. 시간 (`GameClock`)

```dart
class GameClock extends ChangeNotifier {   // 1초마다 notify (달릴 때만 Timer)
  GameClock({int initialMs = 0, Stopwatch Function()? stopwatch});
  int get elapsedMs; bool get isRunning;
  void start(); void pause(); void stop(); // stop = pause + 이후 start 무시(끝난 판)
  @override void dispose();               // Timer 취소
}
String formatClock(int ms); // "04:48", 1시간 이상 "1:02:03", 최대 "99:59:59"
```
- 벽시계(`DateTime.now`)가 아니라 `Stopwatch`(단조 시간)로 잰다 → 기기 시계를 바꿔도 안전. 테스트는 가짜 Stopwatch 주입.

#### B-10. 앱 묶음 (`AppScope`)과 `GameApp`

```dart
class GameApp extends StatefulWidget {
  const GameApp({required this.storage, this.games, this.locale, this.versionLoader});
  final GameStorage storage;
  final List<GameInfo>? games;               // null이면 gameRegistry. 테스트는 가짜 게임
  final Locale? locale;                      // 테스트용 고정
  final Future<String> Function()? versionLoader; // null이면 PackageInfo
}
class AppScope extends InheritedWidget { // AppScope.of(context)
  final SaveStore saves; final RecordsStore records; final GameSettings settings;
  final GameFeedback feedback; final List<GameInfo> games; }
```
- `ChangeNotifier`를 들어야 하는 화면은 `ListenableBuilder`로 듣는다(provider 없음).
- 지원 언어 en, ko. 그 밖의 언어는 en.
- 버전 글자: "GAME {version} · MIE". `1.0.0`처럼 끝이 `.0`이면 `1.0`으로 줄여 Figma와 맞춘다(`1.0.2`는 그대로). 순수 함수 + 테스트.

#### B-11. 게임 목록 (`GameInfo`, `gameRegistry`)

```dart
sealed class GameLaunch { const GameLaunch(); }
class NewGame extends GameLaunch { final Difficulty? difficulty; }
class ResumeGame extends GameLaunch { final SavedGame save; }

class GameInfo {
  final GameId id;
  final bool enabled;
  final List<Difficulty> difficulties;      // 비면 난이도 없음
  final bool recordsPerDifficulty;          // 스도쿠·지뢰 true
  final CustomPainter Function(Color color) icon;      // 24×24 선 아이콘
  final String Function(AppLocalizations) name, tagline;
  final List<String> Function(AppLocalizations) rules; // 규칙 시트 세 줄
  final String Function(AppLocalizations, Difficulty) difficultyHint; // 05 오른쪽 글
  final Widget Function(GameLaunch launch) buildPage;
  final String Function(AppLocalizations, GameRecord) homeSummary;     // 빈 문자열 가능
  final String Function(AppLocalizations, GameRecord) recordSummary;   // 02 둘째 줄
}
final List<GameInfo> gameRegistry; // 6개, 순서 = Figma 01 순서. M0에서는 모두 enabled:false
```
- 홈 동작: 목록 줄 탭 → 그 게임 저장이 있으면 `ResumeGame`; 없고 난이도 게임이면 05 시트(미리 선택 = 기록의 `last` 없으면 `normal`) → `NewGame(d)`; 난이도 없으면 바로 `NewGame(null)`. 이어 하기 카드 탭 → `ResumeGame(latest)`.
- 페이지에서 돌아오면 홈은 `SaveStore`·`RecordsStore` 알림으로 다시 그린다.
- M0의 `buildPage`는 아직 없는 게임이라 `enabled:false`라 불리지 않는다. 각 단계에서 `enabled: true`와 실제 `buildPage`를 넣는다.

#### B-12. 게임 화면 틀 (`GameScaffold`)과 결과

```dart
class GameScaffold extends StatefulWidget {
  const GameScaffold({
    required this.game,           // GameInfo (이름·규칙·난이도)
    required this.clock,          // GameClock (페이지가 만들고 dispose)
    required this.infoLeft,       // String: 난이도 이름 또는 "점수 1,240"
    required this.board,          // 판
    this.tools,                   // 아래 도구 줄
    this.hint,                    // 맨 아래 안내 한 줄(스도쿠 "칸을 누르고 숫자를 골라요")
    this.difficulty,              // 현재 난이도(새 게임 시트 미리 선택)
    required this.isOver,         // 끝난 판이면 저장·멈춤 시트 안 함
    required this.onSave,         // Future<void> Function()
    required this.onNewGame,      // void Function(Difficulty? d)
    this.onPausedChanged,         // void Function(bool paused) — 블록 내리기 Ticker 멈춤용
    this.pauseOnInactive = false, // 블록 내리기만 true
  });
}
```
- 위 막대: 뒤로(‹, `Icons.arrow_back_ios_new`), 가운데 이름, ?(`Icons.help_outline`), ‖(`Icons.pause`). 각 버튼 48×48 터치 영역 + `tooltip`/Semantics 라벨(l10n).
- 정보 줄: 왼쪽 `infoLeft`, 오른쪽 `formatClock(clock)`(sub 색, tnum).
- 뒤로·시스템 뒤로(`PopScope`)·'목록으로': `isOver`가 아니면 `await onSave()` 후 pop.
- ?: 시계 멈춤 → 규칙 시트(03) → 닫히면(멈춤 전 달리고 있었다면) 다시 시작.
- ‖: 시계 멈춤 → 멈춤 시트(04). '계속하기'/시트 밖 탭/뒤로 = 다시 시작. '새 게임' = 난이도 게임이면 05 시트(취소하면 04로 돌아가지 않고 다시 시작) → `onNewGame(d)`. '목록으로' = 저장 후 pop.
- 앱 생명주기(`AppLifecycleListener`): `onInactive` → `onSave()`(+ `pauseOnInactive`면 멈춤), `onHide` → 시계 멈춤 + `onSave()` + "돌아오면 멈춤 시트" 표시 예약, `onShow` → 예약돼 있으면 04 시트. `isOver`면 모두 무시.
- 결과 보고(모든 게임 공통 한 함수, `widgets/result_dialog.dart`):
```dart
Future<ResultAction> finishGame(BuildContext context, {
  required GameResult result, required String title,   // "다 풀었어요" / "졌어요" / "게임 끝"
  required String headline,                             // "04:48" 또는 "12,480"
}); // 순서: clock.stop → records.submit → saves.delete → 06 카드(isNewBest면 '최고 기록')
enum ResultAction { newGame, home }
```
  결과 카드 부제는 "게임 이름 · 난이도"(난이도 없으면 이름만). 바깥 탭으로 닫히지 않음, 시스템 뒤로 = 목록으로. '새 게임'은 난이도 게임이면 05 시트.
- 시트는 `showModalBottomSheet(barrierColor: GameColors.scrim, isScrollControlled: true, useSafeArea: true)`, 내용은 `SafeArea` + 글자 크기 1.3배에서도 넘치지 않게 `SingleChildScrollView`.

#### B-13. l10n

- `l10n.yaml`: DAY와 같음(`arb-dir: lib/src/l10n`, `template-arb-file: app_en.arb`, `output-localization-file: app_localizations.dart`, `output-class: AppLocalizations`, `nullable-getter: false`). 생성 파일은 커밋하고 `dart format` 대상에 포함.
- 키 이름: 공통 `appTitle, tagline("Make play easy"), continueLabel, gamesSection, recordsSection, settingsSection, sound, haptics, clearRecords, clearRecordsConfirmTitle/Body/Action, cancel, privacyNote, versionLine(version), homeEmpty, back, rules, pause, settingsTitle, rulesOk("알겠어요"), pausedTitle, pausedBody, resume("계속하기"), newGame, backToList("목록으로"), chooseDifficulty, start("시작하기"), difficultyEasy/Normal/Hard, newBest("최고 기록"), noRecord("—"), progressCellsLeft(n), progressScore(n), progressMinesLeft(n), progressCardsLeft(n), progressMoves(n), summaryBest(value), summaryWins(n), recordBestScore(value), recordWinsLosses(w,l)…`. 게임별 글자는 `<game>Name, <game>Tagline, <game>Rule1~3, <game>HintEasy/Normal/Hard` 형식으로 M0에서 6개 게임 모두 미리 넣는다(뒤 단계는 규칙 글만 다듬는다).
- 숫자는 `NumberFormat.decimalPattern(locale)`, 영어 복수형은 ICU `{n, plural, =1{…} other{…}}`.
- Figma 한국어 문구를 그대로 쓴다(예: "광고, 가입, 데이터 수집이 없어요. 모든 기록은 이 휴대폰에만 있어요.", "지금 상태는 자동으로 저장돼요. 나중에 이어서 할 수 있어요.", "잠시 멈췄어요", "난이도를 골라요").
- 기록 지우기 확인 대화상자(Figma에 없음, 결정): 제목 "기록을 지울까요?", 본문 "모든 게임의 기록이 지워져요. 하던 게임은 남아요.", 버튼 "취소" / "지우기"(빨강).

#### B-14. 접근성

- 아이콘만 있는 버튼은 모두 `tooltip` 또는 `Semantics(label:)`(l10n). 홈 목록 줄은 `MergeSemantics`로 "스도쿠, 숫자 1~9로 칸을 채워요, 최고 04:12" 한 번에 읽힘. 이어 하기 카드도 버튼 하나로 읽힘.
- 스위치 줄은 `SwitchListTile`처럼 줄 전체가 눌리고 라벨이 붙는다.
- 터치 영역 ≥ 48(Material 기본). 홈·설정·시트·결과를 글자 크기 1.3배로 띄워 넘침(overflow) 없음을 위젯 테스트로 확인.
- 색만으로 정보를 주지 않는다(선택된 난이도 줄은 테두리 굵기도 다름, `selected` 시맨틱).

#### B-15. CI (`.github/workflows/ci.yaml`)

DAY의 CI를 바탕으로:
- `on: pull_request, push(main)`, `permissions: contents: read`, `concurrency`(취소), `subosito/flutter-action@v2`(`channel: stable`, `flutter-version: 3.50.3`, `cache: true`), `actions/checkout@v4`.
- job `check`: `flutter pub get` → `flutter gen-l10n` 후 `git diff --exit-code`(생성 파일 최신 확인) → `dart format --output=none --set-exit-if-changed lib test integration_test` → `flutter analyze` → `flutter test` → `sudo apt-get install -y ninja-build libgtk-3-dev xvfb` → 통합 테스트 파일마다 따로 `xvfb-run -a flutter test "$f" -d linux`.
- job `android`: `actions/setup-java@v4`(temurin 17) → `gradle/actions/setup-gradle@v4` → flutter → `flutter build apk --debug` → **INTERNET 검사**: `cd android && ./gradlew :app:processReleaseMainManifest` 후 `find ../build -path '*merged_manifest*release*' -name AndroidManifest.xml`에서 찾은 파일에 `android.permission.INTERNET`이 있거나 파일을 못 찾으면 실패. (debug/profile 매니페스트의 INTERNET은 개발용 핫 리로드라 허용.)
- 더해서 `test/source_rules_test.dart`(빠른 정적 검사): `lib/`에서 ① `package:flutter/material.dart` import 없음 ② `Color(0x`는 `lib/src/theme/`에만 ③ `android/app/src/main/AndroidManifest.xml`에 INTERNET 없음 ④ `http`, `dart:io` `HttpClient`, `Socket` 사용 없음.

#### B-16. 테스트 목록 (M0 완료 기준)

- `test/flutter_test_config.dart`: `SharedPreferences.setMockInitialValues({})`, `PackageInfo.setMockInitialValues(...)`.
- `storage_test`: MemoryStorage 왕복, 256KB 초과 버림.
- `save_store_test`: 왕복; 깨진 JSON·`v:2`·다른 game·모르는 난이도·음수 elapsed·`state`가 배열 → `null`+키 삭제; elapsed 상한 자르기; `latest`가 enabled만·`savedAt` 최대 선택; 모르는 progress kind 무시.
- `records_test`: B-7 규칙 전부(첫 기록 isNewBest, 같은 시간은 false, 진 판 시간 무시, 점수 0 제외, 난이도별 버킷/all, last 갱신, clearAll이 save.* 안 건드림, 손상 값 복구).
- `settings_test`: 기본값, 바꾼 값 유지(새 인스턴스로 다시 읽기), 손상 값 기본값.
- `game_clock_test`: 가짜 Stopwatch로 시작·멈춤·재시작·stop 후 start 무시, `formatClock` 경계(0, 59.999초, 1시간, 상한).
- `format_test`: 버전 글자 줄이기, 숫자 쉼표(en/ko).
- `home_test`: M0 빈 목록 안내; 가짜 게임 2개(난이도 있음/없음)로 목록 표시, 저장 있을 때만 이어 하기 카드(가장 최근 것), enabled:false 게임 저장은 카드에 안 나옴, 난이도 게임 탭 → 05 시트 → 시작 → 페이지 열림(`NewGame(normal)`), 저장 있는 게임 탭 → `ResumeGame`.
- `settings_page_test`: 기록 요약 표시, 토글 저장, 기록 지우기 확인 → 취소/지우기, 버전 글자.
- `game_scaffold_test`(가짜 게임 페이지): ? → 03 시트 열고 닫으면 시계 다시 감; ‖ → 04 → 계속/새 게임(→05)/목록으로(onSave 불림); 뒤로 → onSave; `isOver`면 onSave 안 불림; 생명주기 hide→show 시 04 시트(`tester.binding.handleAppLifecycleStateChanged`).
- `result_dialog_test`: 최고 기록 알약 표시/숨김, 새 게임/목록으로 반환값, 바깥 탭 무시.
- `l10n_test`: en/ko ARB 키 집합 동일, 플레이스홀더 동일, 한국어로 홈 띄워 "게임" 글자 확인.
- `a11y_test`: 홈·설정·04 시트·06 카드를 textScaler 1.3에서 넘침 없음, 아이콘 버튼 시맨틱 라벨 존재.
- `source_rules_test`: B-15.
- `integration_test/app_flow_test.dart`(Linux): 앱 시작 → 설정 → 소리 끔 → 앱 위젯 다시 띄움(PrefsStorage 다시 열기) → 소리 꺼진 채 유지.

#### B-17. 뒤 단계로 넘기는 메모

- M1~M4 각 단계: `registry.dart`에서 그 게임 `enabled: true` + `buildPage`, 엔진 `toJson/fromJson` + `progress` 채우기, `finishGame` 호출만 하면 기록·저장 삭제·결과 카드가 따라온다.
- M2 블록 내리기: `pauseOnInactive: true`, `onPausedChanged`로 Ticker 멈춤. 16 화면은 `finishGame(title: 게임 끝, headline: 점수)`.
- M4 솔리테어 무늬는 CustomPainter(A-6). 오목 기록은 버킷 `all`.
- M5: iOS 앱 PrivacyInfo.xcprivacy(추적 없음·수집 없음; UserDefaults 이유 코드는 `shared_preferences_foundation`이 자체 포함), iOS 클릭 소리 점검, iPad 방향 결정.

## M1 계획 확인 결과 (계획 확인 스레드)

2026-12-22. M1 글을 main의 M0 코드(`core/`, `games/registry.dart`, `widgets/game_scaffold.dart`·`result_dialog.dart`·`tool_button.dart`, `test/support/`), `docs/qa/m0-audit.md`의 NOTE, Figma 10(3:2)·03·04·05·06·01과 대조했다.
아래 결정이 M1 개발의 기준이다. 본문 M1과 다르면 이 절을 따른다(본문의 모순은 이미 고쳤다).

### A. 찾은 문제와 위험 (먼저 읽기)

1. **`compute`/isolate 생성은 하지 않는다.** 시제품(같은 알고리즘, Dart AOT·JIT, seed 0~299 × 3난이도)으로 재 보니 평균 0.1~0.6ms, 최대 약 3ms. 느린 폰(10배)도 30ms 안. 반면 `testWidgets`의 가짜 시간 안에서 isolate 결과는 `tester.runAsync` 없이는 오지 않아 테스트가 멈춘다. → 동기 생성 + 시간 예산(B-2). 웹은 대상이 아니다.
2. **Figma 10은 같은 숫자 바탕 강조가 없다.** 선택 칸(5행 5열, 9)과 같은 9가 (1,9)·(6,2)·(9,1)에 있지만 바탕은 그대로다 → 본문의 "같은 숫자도 `#E6E6E6`" 삭제.
3. **충돌 빨강 vs 틀림 빨강이 겹친다.** 틀린 칸 표시를 항상 켜면 충돌 표시는 맞는 숫자까지 빨갛게 만든다(내가 맞게 넣은 숫자와 틀린 숫자가 충돌하면 둘 다 빨강) → 빨강은 "해답과 다른 내 숫자"만. 처음 숫자(given)는 절대 빨갛지 않다.
4. **`ToolButton`이 Figma와 다르다.** Figma 10 '메모 켜기' 켜짐 바탕은 `#F5F5F5`(surface, 화면 픽셀 확인)이고 글자는 먹색. M0 코드는 `surface2`(#F0F0F0) + 글자 sub. 또 꺼짐일 때 `toggled`가 null이라 화면 읽기가 토글인지 모른다(M0 감사 NOTE M0-1066). → B-6에서 고친다.
5. **M0 테스트가 깨진다.** `test/home_test.dart`의 `gameRegistry.every((g) => !g.enabled)`는 스도쿠를 켜면 실패 → "스도쿠만 enabled"로 바꾼다. 빈 목록 안내 테스트는 `GameApp(games: const [])`로 바꾼다(기본 레지스트리에 기대지 않기).
6. **저장 크기.** `PrefsStorage`는 256KB 넘는 값을 버린다(M0 NOTE). 실행 취소 500개 × 한 수에 최대 21칸 변경이면 최악 약 100KB+. → 최대 200개, 압축된 정수 목록(B-3). 최악 상태 JSON < 64KB를 테스트로 고정.
7. **작은 화면·글자 1.3배.** 393×852에서 판 360 + 도구 62 + 숫자판 56 + 안내를 쌓으면 남지만, 375×667이나 320×568에서는 넘친다 → 판은 남은 높이에 맞춰 줄어든다(B-5).
8. **숫자판 터치 폭.** 9개가 한 줄이라 버튼 폭은 판 칸 폭(393에서 40)으로 48보다 작다. 높이 56으로 보완하고 M5 접근성 점검에 예외로 적는다(Figma 그대로가 우선).
9. 메모 버튼 글자: Figma는 켜짐 상태에 "메모 켜기"를 보인다. 켜진 상태에서 "켜기"는 행동처럼 읽혀 헷갈린다 → 꺼짐 "메모 켜기" / 켜짐 "메모 켜짐"(en "Notes" / "Notes on"). 의도적인 작은 차이로 기록.

### B. 결정 사항

#### B-1. 파일

```
lib/src/games/sudoku/
  sudoku_generator.dart  # countSolutions, generateSudoku (순수 Dart, flutter import 없음)
  sudoku_engine.dart     # SudokuPuzzle, SudokuEngine, toJson/fromJson (순수 Dart)
  sudoku_page.dart       # SudokuPage(StatefulWidget): GameScaffold + 판 + 도구 + 숫자판, 저장·완료
  sudoku_board.dart      # SudokuBoard(81칸 + 선 그리기), NumberPad
```
`registry.dart`: 스도쿠 `enabled: true`, `buildPage: (launch) => SudokuPage(launch: launch)`. 다른 게임은 그대로 `false`.
엔진 두 파일은 `dart:math`·`core/difficulty.dart`만 import(테스트 `source_rules_test`에 "sudoku_engine/generator에 flutter import 없음" 추가).

#### B-2. 생성기

```dart
/// 칸 번호 i = row*9 + col (0~80). 값 0 = 빈칸.
int countSolutions(List<int> grid, {int limit = 2}); // 잘못된 판(같은 줄 중복 등)이면 0
typedef SudokuGenerator = SudokuPuzzle Function(Difficulty d, Random random);
SudokuPuzzle generateSudoku(Difficulty d, Random random,
    {Duration budget = const Duration(milliseconds: 250), Stopwatch Function()? stopwatch});
({int min, int max}) givensRange(Difficulty d); // easy 40~45, normal 32~35, hard 26~29
```
- 풀이기: 줄·열·상자 비트마스크(비트 1~9) + 남은 칸 중 후보가 가장 적은 칸 먼저(MRV), `limit`개 찾으면 즉시 멈춤. 재귀 깊이 ≤ 81.
- 완성판: 칸 0부터 숫자 순서를 `random`으로 섞어 백트래킹.
- 지우기: 목표 칸 수 `target = min + random.nextInt(max-min+1)`. 칸 0~40을 섞은 순서로, 칸 i와 80-i 쌍(40번은 혼자)을 지운다. 지운 뒤 칸 수가 `min`보다 작아지거나 `countSolutions(…, limit: 2) != 1`이면 되돌린다. 칸 수 ≤ `target`이면 멈춘다.
- 한 완성판으로 범위(`≤ max`)에 못 들면 새 완성판으로 다시. 예산을 넘으면 지금까지 가장 칸이 적은 퍼즐을 돌려준다(항상 유일해 — 지우는 내내 유일해를 지키므로). 결과는 항상 `min ≤ 칸 수`이고, 예산 안이면 `≤ max`.
- 페이지는 `seed = Random().nextInt(1 << 32)`로 `Random(seed)`를 만든다. seed는 저장하지 않는다(퍼즐 자체를 저장).
- 난이도는 남은 칸 수로만 정한다 (제안). 풀이 기법 등급은 v1 범위 밖.

#### B-3. 엔진과 저장 형식

```dart
class SudokuPuzzle { final List<int> givens; final List<int> solution; } // 각 81, 불변
class SudokuEngine {
  SudokuEngine(SudokuPuzzle p);            // selected = 첫 빈칸
  static SudokuEngine? fromJson(Object? json); // 틀리면 null
  Map<String, Object?> toJson();
  int valueAt(int i); int notesAt(int i);   // notes: 비트 (d-1), 0~511
  bool isGiven(int i); bool isWrong(int i); // isWrong = 내 숫자 && 값 != 해답
  int get selected; bool get notesMode; bool get canUndo; bool get canErase; bool get isSolved;
  int get emptyCount;                       // 값이 0인 칸 수 = 이어 하기 "N칸 남음"
  bool isDigitDone(int d);                  // 해답과 같은 d가 9개
  void select(int i);                       // 0~80 밖이면 무시
  void toggleNotesMode();
  bool input(int d);                        // 1~9. 바뀐 게 있으면 true
  bool erase(); bool undo();
}
```
동작(단위 테스트로 고정):
- `input(d)`, 메모 끔: 처음 숫자 칸·`isDigitDone(d)`면 무시. 같은 숫자가 이미 있으면 지움(토글). 아니면 값 = d, 그 칸 메모 0, 같은 줄·열·상자 20칸의 메모에서 d 제거. 모두 **한 번의 되돌리기 단위**.
- `input(d)`, 메모 켬: 값이 있는 칸·처음 숫자 칸이면 무시. 아니면 비트 d 토글(한 단위).
- `erase()`: 내 숫자가 있으면 값 0, 없고 메모가 있으면 메모 0, 그 밖(처음 숫자·빈칸)은 무시(`canErase=false`).
- `undo()`: 마지막 단위의 칸들을 옛 값·메모로 되돌리고 그 칸을 선택. `selected`·`notesMode` 변경은 되돌리기 단위가 아니다. 스택 최대 200(넘으면 가장 오래된 것 버림).
- 다 맞으면 `isSolved=true`, 이후 `input/erase/undo` 무시.

`state`(SavedGame.state) JSON:
```json
{"givens":"530070000600195000…(81자, 0=빈칸)","solution":"534678912…(81자)",
 "values":"534070000…(81자, 처음 숫자 포함 지금 판)","notes":[0,0,6,…(81개, 0~511)],
 "selected":40,"notesMode":false,"undo":[[12,0,0,13,0,64],[…]]}
```
- `undo` 한 단위 = `[칸, 옛 값, 옛 메모]` 세 개씩 반복(최대 21칸). 오래된 것이 앞.
- `fromJson` 검사(하나라도 틀리면 null → 페이지가 `saves.delete` 후 같은 난이도 새 게임): 문자열 길이 81·숫자만; `solution`이 올바른 완성판(모든 줄·열·상자 1~9); `givens`의 0 아닌 칸 = `solution`; `values`의 처음 숫자 칸 = givens, 나머지 0~9; `notes` 81개 정수 0~511(값 있는 칸 메모는 0으로 바로잡음); `selected` 0~80(아니면 첫 빈칸); `notesMode` bool(아니면 false); `undo`가 틀리면 **undo만 비움**(판은 살림). 이미 다 맞은 판이면 null(끝난 판이 살아나지 않게). 유일해 검사는 하지 않는다(시간 낭비, 해답이 저장돼 있음).
- `SavedGame.progress = SaveProgress(ProgressKind.cellsLeft, emptyCount)` → 홈 카드 "12:34 · 47칸 남음"(이미 M0 홈이 `formatClock · progressLabel`로 만든다. 새 코드 없음).
- 최악 크기(200단위 × 21칸) JSON < 64KB 테스트.

#### B-4. 페이지 흐름 (`SudokuPage`)

```dart
class SudokuPage extends StatefulWidget {
  const SudokuPage({super.key, required this.launch, this.generate = generateSudoku, this.random});
  final GameLaunch launch; final SudokuGenerator generate; final Random? random; // 테스트 주입
}
```
- `NewGame(d)`: `d ?? Difficulty.normal`로 생성 → `GameClock()..start()` → 바로 한 번 저장.
- `ResumeGame(save)`: `SudokuEngine.fromJson(save.state)`; null이면 `saves.delete` 후 `save.difficulty`로 새 게임. 시계 `GameClock(initialMs: save.elapsedMs)..start()`.
- 저장(`onSave` 및 값을 바꾼 매 입력 뒤 `unawaited`): `SavedGame(game: sudoku, difficulty, elapsedMs: clock.elapsedMs, progress, state: engine.toJson())`. 칸 선택·메모 모드 바꾸기만으로는 저장하지 않는다(나갈 때·숨길 때 저장됨).
- `GameScaffold(infoLeft: difficultyLabel(l, d), difficulty: d, hint: l.sudokuHint, isOver, onSave, onNewGame)`. `onNewGame(d)`: 옛 시계 dispose, 새 엔진·시계, `isOver=false`, 바로 저장(옛 판 덮어씀 — 버린 판은 기록 안 함).
- 완료: `isSolved`가 되면 `setState(isOver=true)` → `feedback.success()` → `finishGame(context, clock: clock, result: GameResult(game: sudoku, difficulty: d, outcome: won, elapsedMs: clock.elapsedMs), title: l.resultSolved, headline: formatClock(clock.elapsedMs))`. 순서상 `clock.stop()`이 먼저 되도록 `elapsedMs`는 `clock.pause()` 뒤 값을 쓴다. `home`이면 pop, `newGame`이면 그 난이도로 새 판(FakeGamePage `_win`과 같은 꼴).
- 피드백: 값 넣기 `place()`, 틀린 값 `error()`, 칸 선택·메모 `tap()`.
- 생명주기·멈춤·규칙 시트는 `GameScaffold`가 한다(새 코드 없음). 시계를 페이지가 직접 멈추는 곳은 완료뿐(M0 NOTE M0-0804와 충돌 없음).
- 하드웨어 키보드(리눅스·태블릿): 판에 `Focus(autofocus)` + `onKeyEvent`: 1~9(숫자패드 포함) 입력, Backspace/Delete 지우기, 화살표 칸 이동(가장자리에서 멈춤). 메모 키는 없음.

#### B-5. 화면 크기·색 (Figma 10 메타데이터·픽셀에서 잼, 393 폭 기준)

| 부분 | 값 |
|---|---|
| 판 | x 16.5, y 140, 360×360, 칸 40. 바깥 테두리 1.5 먹색, 모서리 2. 3칸마다 굵은 선 1.5 먹색, 나머지 0.5 `border`(#D9D9D9) |
| 칸 바탕 | 선택 `divider` #E6E6E6, 같은 줄·열·상자 `surface` #F5F5F5, 그 밖 흰색 |
| 칸 숫자 | Inter Regular, 크기 = 칸×22/40(=22), 가운데. 처음 숫자 `ink`, 내 숫자 `blue`, 틀린 내 숫자 `red` |
| 메모 | 칸을 3×3로 나눠 숫자 d를 (d-1)/3 행, (d-1)%3 열 자리에(1 왼쪽 위, 5 가운데, 9 오른쪽 아래). 크기 = 칸×9/40, 색 `sub` |
| 도구 줄 | 판 아래 22, 되돌리기·지우기·메모 세 개 가운데 정렬, 버튼 56×62, 사이 42. 아이콘 24 `Icons.undo`·`Icons.backspace_outlined`·`Icons.edit_outlined`, 글자 11 |
| 숫자판 | 도구 아래 29, 높이 56, 9칸 = 판 칸 폭, 숫자 Inter Regular 28 `ink`, 다 쓴 숫자 `border` #D9D9D9 |
| 안내 | `GameScaffold.hint`(13 sub, 위 24), `maxLines: 2` |

- 배치: `board`에 `Flexible(child: LayoutBuilder(...))`를 넘긴다. 판 한 변 = `min(폭 - 32, 남은 높이)`, 위 정렬. 남는 높이는 안내 아래로 간다(Figma처럼). 칸 크기 = 한 변/9(픽셀 반올림은 선 그리기에서).
- 판 숫자·메모·숫자판 숫자는 칸 크기에 묶여 있으므로 `TextScaler.noScaling`(글자 크기 설정과 무관, 칸 크기로 커짐). 도구 글자·안내·위 막대는 시스템 글자 크기를 따른다.
- 그리기: 81칸은 각자 위젯(Semantics·탭), 선은 판 위 `CustomPaint(foregroundPainter)` 하나, 판 전체 `RepaintBoundary`. 색은 `GameColors` 이름만.

#### B-6. `ToolButton` 고침 (M0 위젯)

- 켜짐 바탕 `surface`(#F5F5F5), 켜짐 글자 `ink`, 꺼짐 글자 `sub`, 못 누름 글자 `border`(지금 그대로).
- `final bool? toggled;` 매개변수 추가 → 주면 `Semantics(toggled: toggled)`로 꺼짐도 알림(M0-1066). 메모 버튼만 `toggled: notesMode`.
- `test/a11y_test.dart`의 기존 ToolButton 사용은 그대로 통과해야 한다.

#### B-7. 접근성

- 칸마다 `Semantics(button: true, selected: 선택, label: …, onTap: 선택)`. 라벨 = `sudokuCellLabel(row, col, 내용)`: 내용은 처음 숫자 "5, 처음 숫자" / 내 숫자 "5" / 틀림 "5, 틀림" / 빈칸 "빈칸" / 메모 "빈칸, 메모 1 4". 행·열은 1부터.
- 판 전체는 `Semantics(container: true, label: l.sudokuBoard)`; 81칸은 행 순서로 읽힌다(Row/Column 구조 그대로).
- 숫자판 버튼: `Semantics(button: true, enabled: !done, label: notesMode ? sudokuNoteDigit(d) : sudokuEnterDigit(d))`. 숫자 글자 자체는 `ExcludeSemantics`.
- 색만으로 알리지 않음: 틀림은 라벨에, 처음 숫자/내 숫자는 라벨에, 다 쓴 숫자는 `enabled: false`로.
- 끝난 판(`isOver`)에서는 칸·숫자판 탭 무시.

#### B-8. l10n (새 키, en/ko 모두)

| 키 | ko | en |
|---|---|---|
| `sudokuHint` | 칸을 누르고 숫자를 골라요 | Tap a cell, then pick a number |
| `toolUndo` | 되돌리기 | Undo |
| `toolErase` | 지우기 | Erase |
| `toolNotesOff` | 메모 켜기 | Notes |
| `toolNotesOn` | 메모 켜짐 | Notes on |
| `sudokuBoard` | 스도쿠 판 | Sudoku board |
| `sudokuCellLabel(row,col,content)` | {row}행 {col}열, {content} | Row {row}, column {col}, {content} |
| `sudokuCellGiven(digit)` | {digit}, 처음 숫자 | {digit}, given |
| `sudokuCellWrong(digit)` | {digit}, 틀림 | {digit}, wrong |
| `sudokuCellEmpty` | 빈칸 | empty |
| `sudokuCellNotes(notes)` | 빈칸, 메모 {notes} | empty, notes {notes} |
| `sudokuEnterDigit(digit)` | {digit} 넣기 | Enter {digit} |
| `sudokuNoteDigit(digit)` | 메모 {digit} | Note {digit} |

`row, col, digit`는 int, `content, notes`는 String. 결과 제목은 기존 `resultSolved`("다 풀었어요"), 진행은 기존 `progressCellsLeft`. `toolUndo/Erase/Notes*`는 공통 이름(뒤 단계 재사용).

### C. 테스트 목록 (M1 완료 기준)

- `test/sudoku_generator_test.dart`: `countSolutions` — 빈 판 limit 2 → 2, 완성판 → 1, 중복 있는 판 → 0, 알려진 유일해 퍼즐 → 1, 해 2개 퍼즐 → 2; 느린 단순 풀이기와 무작위 200판 비교 일치. `generateSudoku` — 난이도마다 seed 0~29: 유일해, givens ⊂ solution, solution 올바름, 칸 수 범위 안, 180° 대칭(`givens[i]==0 ⇔ givens[80-i]==0`), 같은 seed 같은 결과; 예산 0(가짜 Stopwatch)이어도 유일해 퍼즐을 돌려줌; 난이도마다 30판 총 시간 < 3초(느린 CI 여유).
- `test/sudoku_engine_test.dart`: 첫 선택 = 첫 빈칸; 처음 숫자 칸 입력·지우기 무시; 입력·같은 숫자 다시 = 지움; 메모 토글, 값 있는 칸 메모 무시; 값 넣으면 20칸 메모에서 제거 + 한 번 undo로 모두 복구; erase 우선순위(값 → 메모); undo가 선택을 되돌린 칸으로; 스택 200 상한; isWrong(내 틀린 값만, given 아님); isDigitDone; emptyCount; 마지막 칸 → isSolved, 이후 입력 무시.
- 직렬화: 왕복 같음(undo 포함); 손상 사례 각각 null — 길이 80, 글자 섞임, 올바르지 않은 solution, givens ≠ solution, values가 given 칸 바꿈, notes 512·음수·개수 틀림, 다 맞은 판; undo만 깨지면 판은 살고 undo 빔; selected 범위 밖 → 첫 빈칸; 최악 크기 JSON < 64KB.
- `test/sudoku_page_test.dart`(고정 퍼즐을 `generate`로 주입, `AppScope`는 `test/support/harness.dart`): 칸 탭 → 선택 시맨틱; 숫자판 → 파란 숫자; 틀린 숫자 → 빨강 + 라벨 "틀림"; 메모 켜기 → 작은 숫자 + `toggled`; 되돌리기; 지우기; 다 쓴 숫자 흐림·누를 수 없음; 마지막 칸 → 06 "다 풀었어요" + 기록 `bestMs`(보통 버킷) + 저장 삭제; 결과 '새 게임' → 05 → 새 판; 뒤로 → 저장(progress cellsLeft) → 홈 카드 "· N칸 남음"; `ResumeGame`으로 같은 판 복원(값·메모·선택·시간); 손상 저장 → 새 게임 + 옛 키 삭제; 키보드 숫자·Backspace·화살표.
- 접근성·크기: 393×852 / 375×667 / 320×568 × 글자 1.0·1.3에서 넘침 없음; 칸 81개 라벨 존재; 아이콘 도구 버튼 라벨.
- `home_test` 고침(A-5), `registry_test`에 "스도쿠 enabled + buildPage가 SudokuPage" 추가, `l10n_test`는 그대로(새 키 en/ko 같음), `source_rules_test`에 엔진 flutter import 금지 추가.
- 통합 테스트(`integration_test/app_flow_test.dart`에 추가 또는 새 파일): 홈 → 스도쿠 → 05 시작 → 숫자 하나 → 뒤로 → 앱 다시 띄움 → 이어 하기 카드에 스도쿠 → 눌러서 같은 값 확인. (CI는 결제 문제로 못 돌므로 로컬에서 `xvfb-run` 가능하면 돌리고, 아니면 점검 기록에 적는다.)

### D. 검정 스레드에 넘기는 메모

- 생성기 시간 예산과 무한 루프 없음(백트래킹 완성판은 항상 성공, 지우기 루프는 41번 이하).
- `fromJson`의 모든 `as`/인덱스 접근이 `try`/형 검사 안에 있는지, 256KB·64KB 크기.
- 처음 숫자 덮어쓰기 불가, 끝난 판 저장 부활 없음(`isOver`), 결과 뒤 뒤로 버튼.
- Figma 10과 화면 비교(get_screenshot 3:2), 상표 없음('스도쿠'는 일반 이름).
