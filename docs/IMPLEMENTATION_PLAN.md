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
      settings.dart         # GameSettings: 효과음, 음악, 진동 (ChangeNotifier)
      app_scope.dart        # AppScope(InheritedWidget): 저장소·기록·설정·피드백·게임 목록 전달
      format.dart           # 시간(mm:ss)·숫자(12,480) 글자 만들기
      feedback.dart         # GameFeedback: 진동(HapticFeedback)·효과음(SoundPlayer) 한 곳
      sound.dart            # 효과음 25개·음악 4곡의 이름과 기기 재생기(M9)
      music.dart            # GameMusic: 게임 화면에 맞는 음악 켜기·멈춤(M9)
      game_clock.dart       # 앱이 멈추면 멈추는 경과 시간
      home_memory.dart      # 홈에서 마지막으로 본 게임(키 `home`)
    screens/
      home_page.dart        # 01 홈 v2(가로로 넘기는 페이지 + START)
      home_art.dart         # 홈 게임 그림 6개(CustomPainter)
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
- 저장: `shared_preferences`의 문자열 키. 키 이름 `save.<gameId>`, `records.<gameId>`, `settings`, `home`(M4.5: 마지막으로 본 홈 페이지). (`last_game` 키는 쓰지 않는다: 앱을 열 때 보일 게임은 저장들 중 `savedAt`이 가장 최근인 것. 상세는 'M0 계획 확인 결과'와 'M4.5 계획 확인 결과'.)
- 자동 저장 시점: 매 수(턴제 게임), 블록 내리기는 조각이 놓일 때 + 앱이 `inactive`/`hidden`이 될 때 + 페이지를 나갈 때(뒤로·목록으로). 끝난 판은 저장하지 않는다(저장 삭제).
- 시간: `GameClock`이 `elapsedMs`를 누적. 앱이 백그라운드(`hidden`)로 가면 멈추고, 저장에 포함. 돌아오면 멈춤 시트(04)를 띄우고 '계속하기'를 눌러야 다시 흐른다(모든 게임 공통).
- 아이콘: Figma와 같은 선 아이콘을 `CustomPainter`로 직접 그린다(이미지 파일·아이콘 폰트 추가 없음). Material Icons는 써도 되지만 Figma 모양에 가까운 것만.
- 글꼴: Inter를 assets에 넣고(OFL 라이선스 동봉) 한국어는 기기 기본 글꼴.
- 앱 ID: `app.mie.game`. Android/iOS 표시 이름 `GAME`.
- 지원 플랫폼: iOS, Android (+ 테스트용 Linux 데스크톱).

## 2. 디자인 값 (Figma G0)

- 색: ink `#2C2C2C`, red `#FF383C`(틀린 숫자·깃발·오목 마지막 수·기록 지우기), sub `#6B6B6B`(M5에서 `#757575`를 대비 4.5:1 때문에 조금 짙게 — 'M5 계획 확인 결과' B-2, Figma도 같이 바꿈), border `#D9D9D9`, divider `#E6E6E6`, surface `#F5F5F5`, surface2 `#F0F0F0`, white, blue `#5CA2F0`(스도쿠 사용자 입력), blockLanded `#C8C8C8`, cardRed `#E0524F`.
- 숫자 합치기 타일 회색 단계: 2 `#FFFFFF`(테두리 `#E6E6E6`), 4 `#E6E6E6`, 8 `#CFCFCF`, 16 `#B0B0B0`, 32 `#8F8F8F`, 64 `#6E6E6E`, 128 `#4D4D4D`, 256 `#3A3A3A`, 512 이상 `#2C2C2C`. 16 이상 흰 글자.
- 크기: 화면 393×852 기준, 좌우 여백 16(게임 판)·24(목록), 카드 모서리 12, 버튼 알약(높이 52), 시트 위 모서리 20, 움직임 250ms easeOutCubic.
- 홈(M4.5부터 Figma `01 홈 v2`, 옛 목록 홈 01은 없어짐): 게임 하나가 화면 전체에 크게(도형 그림·이름·설명·기록 요약·가운데 START), 옆으로 밀면 다음 게임, 아래 점 6개. 위 왼쪽 작은 `GAME` 로고, 오른쪽 기록과 설정 아이콘. 하던 판이 있으면 START 아래 "이어서 해요 · 보통 · 12:34 · 진행" 한 줄. 상세는 'M4.5 계획 확인 결과'.
- 게임 화면 공통: 위 막대(뒤로, 가운데 이름, ? 규칙, ‖ 멈춤), 정보 줄(왼쪽 난이도/점수, 오른쪽 시간), 판, 아래 도구.
- 난이도가 있는 게임(스도쿠·지뢰 찾기·오목)은 홈의 START를 누르면 난이도 시트(05). 하던 판이 있으면 바로 이어 하기(새 게임은 멈춤 시트에서). 멈춤 시트·결과 카드의 '새 게임'도 난이도 게임이면 05 시트(현재 난이도가 미리 선택됨)를 거친다.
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
상세 결정은 아래 'M2 계획 확인 결과'를 따른다(이 절과 다르면 그 절이 우선).
- 독자 규칙·디자인: 판 9열 × 16행(숨은 줄 없음). 조각 세트(독자): 3칸 2종(I3, L3), 4칸 4종(O, T, S, L4), 5칸 3종(플러스 +, U, 긴 L5 = 4칸 막대 + 끝 1칸) — 총 9종, 모두 먹색 한 가지(쌓인 칸은 `blockLanded`). '7가지 4칸 조각 + 10×20 판 + 조각별 색' 조합을 쓰지 않는다. 떨어질 자리 미리 보기(그림자 조각)도 넣지 않는다.
- 생성: 9종을 섞은 가방(bag) 방식, 다음 2개 미리보기.
- 회전: 시계 방향만, 벽 차기 시도 순서 (0,0) → 왼쪽 1 → 오른쪽 1 → 왼쪽 2 → 오른쪽 2 → 위로 1 → 아래로 1(검정 후 추가: 나온 줄에서도 돌릴 수 있게, 아래 B-2).
- 낙하 속도: 단계 L에서 `max(100, 800 - (L-1)*70)` ms. 단계 = `1 + 지운 줄 ~/ 10`(최대 99).
- 점수: 한 번에 지운 줄 1/2/3/4 → 100/300/500/800 × (놓기 전 단계), 내리기 칸당 1, 떨어뜨리기 칸당 2.
- 놓임 지연: 바닥에 닿은 뒤 400ms(움직이거나 돌리면 다시, 최대 15번 — 더 낮은 줄에 닿으면 횟수 초기화). 15번을 다 쓴 뒤에는 조각이 잠깐 공중에 떠도 쌓인 지연 시간을 0으로 되돌리지 않고 이어서 센다(무한 끌기 막기, M2 검정 NOTE M2-3601 — 코드가 이 규칙).
- 끝: 새 조각이 나올 자리가 막히면 게임 끝(16). 최고 점수 기록.
- 조작: 아래 5 버튼(왼쪽·돌리기·오른쪽·내리기·떨어뜨리기; 왼쪽·오른쪽·내리기는 누르고 있으면 170ms 뒤 50ms마다 반복), 판 위 제스처(가로 끌기 = 칸 이동, 탭 = 돌리기, 아래로 빠르게 밀기 = 떨어뜨리기), 키보드.
- 엔진은 `tick(dtMs)`와 입력 메서드만 가진 순수 Dart(시간은 밖에서 주입). 화면은 `Ticker`.
- 앱이 가려지면(inactive 포함) 자동 멈춤 + 저장, 돌아오면 멈춤 시트. 저장된 판을 이어 하면 멈춤 시트(04)부터 보인다.
- 테스트: 'M2 계획 확인 결과 > 테스트 목록'.

### M3 지뢰 찾기 + 숫자 합치기 (PR 4)
상세 결정은 아래 'M3 계획 확인 결과'를 따른다(이 절과 다르면 그 절이 우선).
- 지뢰 찾기: 쉬움 9×9/10, 보통 12×12/24, 어려움 14×14/36(판은 폭에 맞춤, 스크롤·확대 없음. 393폭 어려움 칸 ≈24, 320폭은 더 작음 — M5 예외). 첫 탭은 그 칸과 주변 8칸에 지뢰가 없도록 그때 배치. 0이면 퍼지며 열기(BFS, 재귀 금지). 열린 숫자 칸을 누르면 주변 깃발 수가 같을 때 나머지 열기(코드). 길게 누르기 = 지금 모드의 반대 동작(열기 모드면 깃발), 아래 열기/깃발 토글. 시간은 첫 열기에서 시작. 지면 모든 지뢰 보이기(빨강은 밟은 지뢰만). 기록: 난이도별 가장 빠른 시간.
- 숫자 합치기: 4×4, 시작 타일 2개, 새 타일 90% 2 / 10% 4, 밀기 규칙(한 번 합쳐진 타일은 같은 이동에 다시 합쳐지지 않음), 움직임 없으면 새 타일 없음, 목표 수(2048 타일) 달성 시 '계속하기' 가능(화면 글에는 '2048'을 쓰지 않고 '목표 숫자'), 움직일 수 없으면 끝. 되돌리기는 직전 한 수만. 점수 = 합쳐진 값의 합, 최고 점수, 가장 큰 수 기록. 스와이프 4방향(+ 키보드 화살표).
- 테스트: 지뢰 배치 안전성, 퍼짐, 승패 판정, 합치기 규칙 표준 사례 전부, 게임 끝 판정, 직렬화.

### M4 솔리테어 + 오목 (PR 5)
상세 결정은 아래 'M4 계획 확인 결과'를 따른다(이 절과 다르면 그 절이 우선).
- 솔리테어(클론다이크, 한 장 뒤집기): 52장, 7열, 덱/버림/모으는 곳 4(무늬마다 자리 고정, Figma 14 순서 하트·스페이드·다이아몬드·클로버). 카드를 탭하면 갈 수 있는 곳으로 자동 이동(우선순위: 모으는 곳 → 카드가 있는 다른 열(왼쪽부터) → 빈 열(K일 때만)). 끌어서 옮기기도 지원. 덱을 다 넘기면 다시 뒤집기(무제한). 되돌리기(최근 1000번 — 저장 크기 때문, 사실상 무제한). 열에 뒷면 카드가 하나도 없으면 '자동 정리' 버튼으로 한 번에 끝(덱에 카드가 남아 있어도 됨). 이기면 기록(이긴 판, 가장 빠른 시간, 이동 수). 카드 그림은 직접 그린 단순한 글자 + 무늬(무늬는 CustomPainter로 그림 — ♠♥♦♣ 글자는 Inter에 없고 iOS에서 그림 문자로 바뀔 수 있음).
- 오목: 15×15, 나는 흑(먼저), 컴퓨터 백. 규칙: 다섯 이상 이으면 승리(장목 포함, 금수 없음 — (제안) 단순화). 컴퓨터: 점수표 평가(열린 넷·막힌 넷·열린 셋…) + 쉬움(위 3수 중 무작위, 막기 50%)/보통(1수 평가)/어려움(위 12수 × 상대 최선 응수 2수 탐색 + 위협 우선). 컴퓨터 생각은 **메인 isolate에서 동기로**, 후보 수를 고정 개수로 묶어(시간이 아니라 개수 예산) 몇 ms 안에 끝낸다. '생각 중'을 보이려고 350ms `Timer` 뒤에 계산한다(isolate 없음 — 위젯 테스트 가짜 시간 문제, M1과 같은 이유). 마지막 수 빨간 점. 되돌리기 = 내 수와 컴퓨터 수 한 쌍(무제한, 수 목록이 곧 기록). 무승부(판이 가득 참) 처리. 기록: 이긴/진/비긴 판(버킷 all).
- 테스트: 'M4 계획 확인 결과 > 테스트 목록'.

### M4.5 새 첫 화면 (사용자 요청 2026-12-22)
상세 결정은 아래 'M4.5 계획 확인 결과'를 따른다(이 절과 다르면 그 절이 우선). 브랜치 `m45-home-pager`, PR 하나.
- 사용자 요청: "게임 처음 페이지를 이렇게 하지말고, 게임 첫화면 및 전체화면으로 보이고 옆으로 밀면서 다른 게임으로 보이도록, 중앙에 start 누르면 시작하도록". 새 디자인 Figma `01 홈 v2`(4장 표)를 사용자가 승인했다.
- 옛 홈(01: 로고 + `Make play easy` + 이어 하기 카드 + 목록 6줄)을 **없애고** 가로로 넘기는 페이지 홈으로 바꾼다. 게임 화면·시트·기록과 설정 화면은 그대로.
- 한 페이지 = 게임 하나: 도형으로 그린 그림(CustomPainter, 이미지 파일 없음), 게임 이름(크게), 한 줄 설명, 기록 요약, 가운데 START 알약, 하던 판이 있으면 그 아래 "이어서 해요 · 보통 · 12:34 · 47칸 남음".
- START: 하던 판이 있으면 그 판 이어 하기, 없으면 난이도 게임은 05 시트 → 새 판, 난이도 없는 게임은 바로 새 판. 새 판을 원하면 게임 안 멈춤 시트(04)의 '새 게임'.
- 앱을 열면 가장 최근에 저장된 판의 게임 페이지, 없으면 마지막으로 본 페이지, 그것도 없으면 첫 페이지(스도쿠).
- 위(작은 `GAME` 로고, 기록과 설정 아이콘)와 아래 점 6개는 넘겨도 움직이지 않는다.
- 키보드 ←/→, 화면 읽기(다음·이전 게임 동작, 페이지 알림), 작은 화면(320×568)·글자 1.3/2배 넘침 없음.
- 테스트: 'M4.5 계획 확인 결과 > C'. 홈을 거치는 기존 테스트(이어 하기 카드·목록 줄 탭)는 모두 새 START로 바꾼다.

### M5 점검·출시 준비 (PR 6)
상세 결정은 아래 'M5 계획 확인 결과'를 따른다(이 절과 다르면 그 절이 우선). 브랜치 `m5-release-prep`, PR 하나.
- 통합 테스트(Linux): 게임별 흐름(시작 → 몇 수 → 앱 재시작 → 이어 하기)은 M1~M4.5에서 이미 있다. M5는 **새 홈에서 6개 게임을 차례로 다 해 보는** `integration_test/all_games_flow_test.dart`를 더한다.
- 접근성: 모든 버튼 라벨, 글자 1.3배 넘침 없음, 터치 영역 ≥ 44(예외는 `docs/accessibility.md`에 이유와 함께). 대비: 보조 글자색 `sub`를 `#6B6B6B`로(4.5:1), 빨강·스도쿠 파랑은 예외로 기록. 지뢰 깃발 칸의 엉뚱한 화면 읽기 동작 정리, 블록 내리기 Tab+Space 문제 고침.
- 오목 쉬움: 상대 다섯 막기가 실제로 약 50%가 되게 고침.
- 성능: 블록 내리기 rebuild·RepaintBoundary(이미 테스트), 오목 AI·스도쿠 생성 시간(이미 테스트) + 엔진 속도 테스트 하나 더, 기기 측정 방법 문서화.
- 출시 준비: 앱 아이콘(흰 바탕 + `GAME` 글자 + 밑줄, 스크립트로 생성), 스플래시 흰 바탕(다크 모드에서도), iOS `PrivacyInfo.xcprivacy`·iPhone 전용·암호화 신고 생략, Android 출시 서명 자리(비밀 값은 저장소에 없음), CI 액션 SHA 고정.
- 문서: `docs/trademark-check.md`, `docs/store.md`(en/ko), `docs/privacy.md`(개인정보 처리방침, 수집 없음), `docs/accessibility.md`, `docs/release.md`(사용자가 직접 할 출시 단계), README 다시 씀.

## 4. Figma 화면 노드 (파일 키 `wBVDfO5SCn7n6MHzjtJ0Wr`)

화면을 확인할 때는 Figma `get_screenshot`(읽기 전용, 크레딧 없음)에 아래 노드 ID를 넣는다. AI·생성 기능은 쓰지 않는다.

| 화면 | 노드 |
|---|---|
| 00 디자인 메모 | 5:571 |
| 01 홈 (옛 목록 홈, M4.5부터 안 씀) | 2:2 |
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
| 01 홈 v2 메모 (동작 설명) | 8:225 |
| 01 홈 v2 · 1 스도쿠 | 8:2 |
| 01 홈 v2 · 2 블록 내리기 | 8:35 |
| 01 홈 v2 · 3 지뢰 찾기 | 8:71 |
| 01 홈 v2 · 4 숫자 합치기 | 8:120 |
| 01 홈 v2 · 5 솔리테어 | 8:150 |
| 01 홈 v2 · 6 오목 | 8:181 |

(01 홈 2:2는 M4.5에서 `01 홈 v2`로 바뀌어 더 이상 쓰지 않는다. 기록과 설정 02는 그대로.)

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
| 솔리테어 | all | won(moves)만(진 판·포기는 기록 안 함, M4 확인) | "7판 이김 · 가장 빠른 03:58" | "이긴 판 7" |
| 오목 | all | won/lost/draw | "3판 이김 · 2판 짐" | "이긴 판 3" |

기록이 없으면 홈 요약은 빈칸, 기록 화면 값은 "—". 중간에 그만둔(새 게임으로 버린) 판은 기록하지 않는다.

#### B-8. 설정 (`GameSettings`)·피드백 (`GameFeedback`)

- 키 `settings`: `{"v":1,"sound":true,"music":true,"haptics":true}`. 기본 모두 켬(Figma 02). 옛 저장에 `music`이 없으면 `sound` 값을 따른다. 형식 오류면 기본값.
- `GameSettings extends ChangeNotifier { bool sound, music, haptics; Future<void> setSound(bool); Future<void> setMusic(bool); Future<void> setHaptics(bool); }`
- `GameFeedback(GameSettings, SoundPlayer)`: `tap()`(selectionClick), `place()`(lightImpact), `success()`(mediumImpact), `error()`(heavyImpact)에 어울리는 `Sfx`를 함께 낸다. 설정이 꺼져 있으면 아무것도 안 함. 이름은 `Feedback`이 아니라 `GameFeedback`(옛 Material `Feedback` 클래스와 겹침 방지).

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
- 홈 동작(M4.5부터는 목록 줄이 아니라 각 페이지의 START, 이어 하기 카드는 없어짐 — 'M4.5 계획 확인 결과' B-5): 목록 줄 탭 → 그 게임 저장이 있으면 `ResumeGame`; 없고 난이도 게임이면 05 시트(미리 선택 = 기록의 `last` 없으면 `normal`) → `NewGame(d)`; 난이도 없으면 바로 `NewGame(null)`. 이어 하기 카드 탭 → `ResumeGame(latest)`.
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

- 아이콘만 있는 버튼은 모두 `tooltip` 또는 `Semantics(label:)`(l10n). 홈 목록 줄은 `MergeSemantics`로 "스도쿠, 숫자 1~9로 칸을 채워요, 최고 04:12" 한 번에 읽힘. 이어 하기 카드도 버튼 하나로 읽힘. (M4.5에서 목록·카드가 없어짐 → 'M4.5 계획 확인 결과' B-8.)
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
- M2 블록 내리기: `pauseOnInactive: true`, `onPausedChanged`로 Ticker 멈춤. 16 화면은 `finishGame`에 매개변수를 더해 만든다(상세는 'M2 계획 확인 결과' B-6).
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

## M2 계획 확인 결과 (계획 확인 스레드)

2026-12-22. M2 글을 main의 코드(M0 `core/`·`widgets/game_scaffold.dart`·`result_dialog.dart`·`tool_button.dart`, M1 `games/sudoku/*`와 테스트 패턴), `docs/qa/m0-audit.md`·`m1-audit.md` NOTE, Figma 11(3:121)·16(5:476)·03(5:2)·04(5:133)·06(5:347)의 `get_metadata`와 화면 픽셀에 대조했다.
아래 결정이 M2 개발의 기준이다. 본문 M2와 다르면 이 절을 따른다(본문의 모순은 이미 고쳤다).

### A. 찾은 문제와 위험 (먼저 읽기)

1. **Figma 11에는 정보 줄(난이도·시간)이 없다.** 위 막대 바로 아래 20에 판(y 112)이 있고 점수·줄·단계는 오른쪽 옆 칸에 있다. 지금 `GameScaffold`는 정보 줄을 늘 그린다 → `showInfo` 매개변수 추가(B-7). 시간은 화면에 안 보여도 `GameClock`으로 재고 저장한다(홈 이어 하기 카드 "12:34 · 1,240점").
2. **Figma 16은 06 결과 카드와 다르다.** 제목 "게임이 끝났어요", 부제 자리에 "점수", 큰 숫자 아래 "최고 점수 12,480 · 줄 64", 버튼 "다시 하기"/"목록으로". 지금 `finishGame`은 부제=게임 이름, 버튼=새 게임 고정 → 선택 매개변수 3개 추가(B-6). `resultGameOver` ko를 "게임 끝" → "게임이 끝났어요"로 바꾼다(아직 쓰는 곳 없음, M3 숫자 합치기도 같은 글을 쓴다).
3. **Figma 11의 둘째 미리보기는 4칸 일자 막대다.** 우리 9종에는 4칸 일자가 없다(상표 거리 두기: 4칸 조각을 5종 이상 넣지 않는다). Figma의 그 그림은 예시일 뿐 → 우리 세트를 그대로 쓰고 점검 기록에 '의도된 차이'로 적는다. 첫 미리보기(L3), 떨어지는 조각(+), 16의 T는 우리 세트와 맞는다.
4. **`pumpAndSettle` 금지(게임이 달리는 동안).** `Ticker`가 매 프레임을 요청하므로 게임 화면이 달릴 때 `pumpAndSettle`은 시간 초과로 실패한다. 위젯 테스트는 `tester.pump(Duration)`으로 시간을 밀고, 시트가 떠서 Ticker가 멈춘 뒤에만 `pumpAndSettle`을 쓴다. 테스트 끝에는 `unmount`(Ticker·시계 정리).
5. **`GameScaffold.leave()`는 시계만 멈추고 `onPausedChanged`를 부르지 않는다.** 저장을 기다리는 사이에 조각이 계속 떨어질 수 있다 → Ticker 콜백 첫 줄에서 `clock.isRunning`이 아니면 아무것도 안 한다(B-4). `onPausedChanged`는 Ticker를 끄고 켜는 데만 쓰고, 진짜 문지기는 `clock.isRunning`이다.
6. **모달 시트는 아래 화면의 `TickerMode`를 끄지 않는다**(불투명 route가 아님). 그래서 시트·규칙·멈춤 동안 멈추는 것은 오직 `onPausedChanged(true)`(+ A-5의 문지기)에 달려 있다. 테스트로 고정(C).
7. **결과 카드를 Ticker 콜백 안에서 바로 열지 않는다.** 게임 끝은 `tick` 안에서 알게 되므로 `addPostFrameCallback`에서 `_finish()`를 부른다(프레임 처리 중 route push 피하기).
8. **매 프레임 `setState` 금지.** 판은 `CustomPainter(repaint: Listenable)`로만 다시 그리고, 옆 칸(점수·줄·단계·다음)은 값이 바뀔 때만 `setState`(B-5). 위젯 테스트로 "조각이 떨어지기만 하면 페이지 build가 늘지 않음"을 고정.
9. **반복 입력에 `Timer`를 쓰지 않는다.** 누르고 있기 반복은 같은 Ticker 안에서 센다(멈추면 반복도 자동으로 멈춤, 테스트 끝에 남는 Timer 없음).
10. **저장된 판을 이어 하면 바로 떨어지기 시작하면 안 된다.** 이어 하기(`ResumeGame`)는 첫 프레임 뒤 `GameScaffoldState.openPause()`(GlobalKey)로 멈춤 시트부터 띄운다. 새 게임은 바로 시작.
11. 숨은 줄이 없으므로 회전·벽 차기 결과 칸이 `y < 0`이면 막힌 것으로 본다(판 위로 나가는 조각 없음 → 'lock out' 규칙 불필요, 게임 끝은 '나올 자리 막힘' 하나). → 이 때문에 막 나온 3칸 막대(i3)가 세로로 서지 못했다(세로 윗칸이 -1행). 검정 뒤 벽 차기 끝에 '아래로 1'을 더해 고쳤다(B-2).

### B. 결정 사항

#### B-1. 파일

```
lib/src/games/blocks/
  blocks_pieces.dart  # PieceKind, 모양·회전·벽 차기 표 (순수 Dart)
  blocks_engine.dart  # BlocksEngine, toJson/fromJson (순수 Dart, dart:math만)
  blocks_input.dart   # AutoRepeat(누르고 있기 반복 계산, 순수 Dart)
  blocks_page.dart    # BlocksPage: GameScaffold + Ticker + 저장·끝
  blocks_board.dart   # BlocksBoardPainter, NextPreview, BlocksSidePanel, BlocksControls(5 버튼)
```
`registry.dart`: 블록 `enabled: true`, `buildPage: (launch) => BlocksPage(launch: launch)`. `source_rules_test`에 "blocks_pieces/engine/input에 flutter import 없음" 추가.

#### B-2. 조각 (`blocks_pieces.dart`)

좌표 `(x, y)`, y는 아래로. 각 조각은 N×N 상자 안의 0번 회전 칸. 시계 방향 회전: `(x, y) → (N-1-y, x)`. 4회전은 미리 계산한 `const` 표.

| kind(저장 이름) | N | 0번 회전 칸 |
|---|---|---|
| `i3` | 3 | (0,1) (1,1) (2,1) |
| `l3` | 2 | (0,0) (1,0) (1,1) |
| `o` | 2 | (0,0) (1,0) (0,1) (1,1) |
| `t` | 3 | (1,0) (0,1) (1,1) (2,1) |
| `s` | 3 | (1,0) (2,0) (0,1) (1,1) |
| `l4` | 3 | (2,0) (0,1) (1,1) (2,1) |
| `plus` | 3 | (1,0) (0,1) (1,1) (2,1) (1,2) |
| `u` | 3 | (0,0) (2,0) (0,1) (1,1) (2,1) |
| `l5` | 4 | (3,0) (0,1) (1,1) (2,1) (3,1) |

- `enum PieceKind { i3, l3, o, t, s, l4, plus, u, l5 }` — 이름이 곧 저장 문자열(`PieceKind.values.byName`, 모르면 실패).
- 나오는 자리: 상자 왼쪽 `x = (9 - N) ~/ 2`, `y = -(0번 회전의 가장 작은 y)` → 맨 윗줄이 판 0행. 회전 0.
- `o`, `plus`는 돌려도 모양이 같다 → `rotate()`는 아무것도 안 하고 false(놓임 지연 초기화 횟수도 안 씀).
- 벽 차기: `const kicks = [(0,0), (-1,0), (1,0), (-2,0), (2,0), (0,-1), (0,1)]` 순서로 첫 번째로 들어가는 자리. 모든 조각 공통.
  - 마지막 `(0,1)`(아래로 1)은 M2 검정 NOTE 뒤 추가했다. 나오는 자리는 맨 윗줄이 0행이라, 가로로 나온 `i3`를 세우면 윗칸이 -1행으로 나가 옆·위 차기가 모두 막혔다(누른 돌리기가 아무 반응 없음). 아래로 1이면 `(3,0)`에 세로로 선다.
  - 다른 방법(i3만 한 줄 아래에서 나오기)은 고르지 않았다: '맨 윗줄이 0행' 규칙·게임 끝 판정·저장 검사가 조각마다 달라지고, 맨 윗줄 근처에서 돌릴 때의 같은 문제(예: 위로 차기를 써서 0행에 붙은 조각)는 그대로 남는다. 차기 하나를 끝에 더하면 다른 모든 경우는 앞 차기가 먼저 맞으므로 지금 동작이 바뀌지 않는다.
  - 시간 끌기 불가: 아래로 1은 조각을 내리기만 하므로 판 높이(16)만큼만 쓸 수 있다. 한 칸 내려간 것으로 보고 `_afterDown`(더 낮은 줄이면 놓임 지연 횟수 초기화)을 부른다 — 내리기와 같은 규칙. 점수는 주지 않는다. 낙하 시계(`fallAcc`)는 그대로 둔다.
- 칸이 막힘 = `x<0 || x>=9 || y<0 || y>=16 || 쌓인 칸`.

#### B-3. 엔진 (`BlocksEngine`)

```dart
class BlocksEngine {
  static const cols = 9, rows = 16;
  BlocksEngine({required Random random});   // 가방 섞기용. 시작 때 지금 조각 + 다음 2개 뽑음
  static BlocksEngine? fromJson(Object? json, {required Random random});
  Map<String, Object?> toJson();

  bool isFilled(int x, int y);                // 쌓인 칸
  PieceKind get kind; int get rotation, x, y; // 지금 조각
  Iterable<(int, int)> get pieceCells;        // 판 좌표
  List<PieceKind> get next;                   // 길이 2
  int get score, lines, level;                // level = min(99, 1 + lines ~/ 10)
  int get fallIntervalMs;                     // max(100, 800 - (level-1)*70)
  bool get isOver;
  int get revision;    // 판·조각 그림이 바뀔 때마다 +1 (그리기용)
  int get statsRevision; // 점수·줄·단계·다음이 바뀔 때마다 +1 (옆 칸 setState용)
  int get lockCount;   // 조각이 놓인 횟수(+1이면 페이지가 저장·피드백)
  int get lastCleared; // 마지막으로 놓일 때 지운 줄 수(0~4)

  bool moveLeft(); bool moveRight();
  bool softDrop();    // 한 칸 아래. 성공하면 점수 +1, 떨어짐 누적 0으로. 바닥이면 false(놓지 않음)
  int hardDrop();     // 바닥까지 내리고 바로 놓음. 내린 칸 수 반환, 점수 +2×칸
  bool rotate();      // 시계 방향 + 벽 차기
  void tick(int dtMs);
}
```
규칙(단위 테스트로 고정):
- `tick(dt)`: `dt`를 `0..250`으로 자른다(긴 멈칫 뒤 한꺼번에 떨어짐 방지). 끝난 판이면 무시.
  - 바닥(한 칸 아래가 막힘)이 아니면: `fallAcc += dt`; `fallAcc >= fallIntervalMs`인 동안 한 칸씩 내린다(빼기). 내려가다 바닥에 닿으면 `fallAcc = 0`.
  - 바닥이면: `lockAcc += dt`; `lockAcc >= 400`이면 놓는다.
- 놓임 지연 초기화: 바닥에 있는 동안 `moveLeft/Right/rotate`가 **성공**하면 `lockAcc = 0`, `resets += 1`. `resets >= 15`이면 초기화하지 않는다(그 뒤 400ms 안에 놓임). 조각이 지금까지 닿은 가장 낮은 `y`보다 더 내려가면 `resets = 0`. 바닥에서 떨어지면(옆으로 옮겨 아래가 비면) `lockAcc = 0`이고 다시 떨어진다.
- 놓기: 조각 칸을 판에 채움 → 꽉 찬 줄 지움(위 줄을 내림) → 점수 `[0,100,300,500,800][n] × (놓기 전 level)` → `lines += n` → 다음 조각 꺼냄. 나올 자리가 막히면 `isOver = true`(조각은 판에 그리지 않는다, `pieceCells`는 그 자리 그대로 둬도 됨).
- 가방: 9종을 `random.shuffle`한 묶음에서 차례로 꺼낸다. 빈 가방이면 새로 섞는다. 처음부터 꺼낸 순서를 9개씩 자르면 언제나 9종 한 번씩.
- 점수·줄은 `0..2³¹-1`로 자른다(`min`).
- 끝난 판에서는 모든 입력이 false/0이고 상태가 바뀌지 않는다.

`state`(SavedGame.state) JSON:
```json
{"grid":"000000000…(144자, 행 우선 y*9+x, '0' 빈칸 '1' 쌓임)",
 "piece":{"k":"plus","r":0,"x":3,"y":0},"next":["l3","o"],"bag":["t","s","u"],
 "score":1240,"lines":18}
```
- 단계는 저장하지 않는다(`lines`에서 계산). 떨어짐·놓임 지연 누적과 `resets`도 저장하지 않는다(이어 하면 0부터).
- `fromJson` 검사(하나라도 틀리면 null → 페이지가 `saves.delete` 후 새 판): `grid` 길이 144·`0/1`만, **꽉 찬 줄 없음**; `piece`의 `k` 알려진 이름, `r` 0~3, `x`·`y` 정수이고 그 자리 칸이 막히지 않음; `next` 길이 정확히 2·알려진 이름; `bag` 길이 0~8·알려진 이름·중복 없음; `score`·`lines` 0~2³¹-1 정수. 모든 `as`는 `try … on Object` 안.
- `SavedGame(game: blocks, difficulty: null, elapsedMs, progress: SaveProgress(ProgressKind.score, score), state)`. 크기 < 1KB.

#### B-4. 페이지·게임 고리 (`BlocksPage`)

```dart
class BlocksPage extends StatefulWidget {
  const BlocksPage({super.key, required this.launch, this.random});
  final GameLaunch launch; final Random? random; // 테스트에서 Random(seed) 주입
}
class BlocksPageState extends State<BlocksPage> with SingleTickerProviderStateMixin { … }
```
- `initState`: `_ticker = createTicker(_onTick)`. `NewGame` → 새 엔진, `GameClock()..start()`, Ticker 시작, 첫 프레임 뒤 저장. `ResumeGame` → `fromJson`(null이면 삭제 + 새 판), `GameClock(initialMs: save.elapsedMs)..start()`, 첫 프레임 뒤 `_scaffoldKey.currentState?.openPause()`(A-10; `openPause`가 시계를 멈추고 `onPausedChanged(true)`를 부른다).
- `_onTick(Duration elapsed)`: `dt = elapsed - _last`(Ticker를 새로 시작하면 `elapsed`가 0부터라 `_last = Duration.zero`로 맞춤). 첫 줄: `if (isOver || !clock.isRunning) return;`(A-5). 그다음 `AutoRepeat.advance(dt)`가 돌려준 횟수만큼 누른 동작 반복 → `engine.tick(dt)` → 변화 처리:
  - `revision` 바뀜 → `_boardRepaint.notify()`(판만 다시 그림).
  - `statsRevision` 바뀜 → `setState`.
  - `lockCount` 바뀜 → `feedback.place()`(지운 줄이 있으면 `success()`), `unawaited(_save())`.
  - `isOver` → Ticker 멈춤, `addPostFrameCallback(_finish)`(A-7).
- 버튼·제스처·키 입력도 같은 '변화 처리'를 거친다(놓기·끝은 떨어뜨리기에서도 생김).
- `onPausedChanged(true)` → `_ticker.stop()`, 반복 입력 풀기. `(false)` → `isOver`가 아니고 `clock.isRunning`이면 `_last = 0`, `_ticker.start()`. 이미 돌면 아무것도 안 함(여러 번 불려도 안전).
- `onNewGame(_)`: 옛 시계 dispose, 새 엔진·시계 시작, `isOver = false`, 저장, Ticker 다시 시작(`GameScaffold._startNew`가 뒤이어 `onPausedChanged(false)`를 불러도 안전해야 함). 결과 카드 '다시 하기'도 같은 함수.
- `_finish()`: `clock.pause()` → `setState(isOver = true)` → `feedback.error()` → `finishGame(result: GameResult(game: blocks, outcome: ended, elapsedMs, score), title: l.resultGameOver, subtitle: l.blocksScore, headline: formatNumber(score), detail: (u) => l.blocksResultDetail(best, lines), newGameLabel: l.playAgain)`. `home`이면 pop, 아니면 새 판.
- `dispose`: `_ticker.dispose()` → `clock.dispose()` → `super.dispose()`.
- `GameScaffold(key: _scaffoldKey, showInfo: false, infoLeft: '', pauseOnInactive: true, onPausedChanged: _onPaused, hint: l.blocksHint, …)`.
- 입력 문지기: `_canPlay = !isOver && clock.isRunning`. 아니면 버튼·제스처·키 모두 무시.

#### B-5. 화면 (Figma 11, 393 폭 기준 `get_metadata`·픽셀 확인)

| 부분 | 값 |
|---|---|
| 판 | 위 막대 아래 20, x 16, 270×480(칸 30 × 9열 16행), 바탕 `surface` #F5F5F5, 모서리 8. 줄 선 없음 |
| 블록 칸 | 칸 안쪽으로 2씩 줄인 26×26(= 칸×26/30), 모서리 칸×3/30. 쌓인 칸 `blockLanded` #C8C8C8, 지금 조각 `ink` |
| 옆 칸 | 판 오른쪽 16(x 302), 폭 75. "다음" 12 `sub` → 6 → 첫 상자 75×75 → 6 → 둘째 상자 75×60(모서리 8, `surface`). 첫 상자 칸 15(간격 2, `ink`), 둘째 상자 칸 14(간격 2, `sub` #757575), 상자 가운데 정렬 |
| 점수·줄·단계 | y 298부터 60 간격: 이름 12 `sub`, 아래 4, 값 Inter Bold 20 `ink` tnum(`NumberFormat` 쉼표) |
| 버튼 | 판 아래 48, 지름 60 원 `surface`(누르는 동안 `divider`), 다섯 개 좌우 16 안에서 고르게(`spaceBetween`). 아이콘 26 `ink`: `Icons.chevron_left`·`Icons.refresh`·`Icons.chevron_right`·`Icons.expand_more`·떨어뜨리기는 `game_icons.dart`에 `LineIcon.drop`(아래 꺾쇠 + 밑줄) 새로 그림. 원 아래 8에 글자 11 `sub` |
| 안내 | `GameScaffold.hint` "판을 밀거나 눌러도 움직여요" |

- 크기 맞추기: `board`에 `Flexible(child: LayoutBuilder(...))`. `D = min(60, (W - 32 - 32) / 5)`, `labelH = scaler.scale(14)`, `controlsH = D + 8 + labelH`. `cell = floor(min((W - 32 - 16 - 75) / 9, (H - controlsH - 16) / 16))`(최소 8). 판과 버튼 사이 = `clamp(H - 16·cell - controlsH, 16, 48)`. 393×852에서 칸 30.
- 옆 칸 상자 크기는 `cell / 30` 비율로 줄이고, 점수·줄·단계 묶음은 `Expanded + FittedBox(scaleDown, topLeft)`로 판 높이 안에 넣는다(320×568·글자 1.3배에서 넘침 없음).
- 버튼 글자는 `FittedBox(scaleDown)` 한 줄(영어 "Drop" 등 짧게). 판 그림은 글자 크기와 무관.
- 그리기 성능: 판 = `RepaintBoundary(CustomPaint(painter: BlocksBoardPainter(engine, repaint: _boardRepaint)))` 하나(칸 위젯 144개 만들지 않음). `shouldRepaint`는 `engine`/`cell`이 바뀔 때만. 옆 칸·버튼 줄은 각자 `RepaintBoundary`. 색은 `GameColors` 이름만.

#### B-6. 결과 카드 (Figma 16)와 `finishGame` 고침

`finishGame`·`showResultDialog`·`ResultCard`에 선택 매개변수 추가(기존 호출은 그대로 동작):
- `String? subtitle` — 주면 "게임 이름 · 난이도" 대신 이 글(블록: "점수").
- `String Function(RecordUpdate update)? detail` — 큰 숫자 아래 13 `sub` 한 줄(블록: `blocksResultDetail(최고 점수, 줄)`; 최고 점수는 `update.after.bestScore`, 없으면 `noRecord`). 기록을 넣은 뒤 만들어야 하므로 함수.
- `String? newGameLabel` — 먹색 버튼 글자(블록: "다시 하기").
- 순서: 제목 → 부제 → 큰 숫자 → detail → (isNewBest면) '최고 기록' 알약 → 버튼. 같은 점수(동점)는 isNewBest가 아니라 알약이 없다(Figma 16과 일치).

#### B-7. `GameScaffold` 고침

- `final bool showInfo; // 기본 true`. false면 정보 줄 대신 높이 20 빈칸(Figma 11). 시계는 그대로 필요(저장·이어 하기 카드).
- 그 밖의 동작은 바꾸지 않는다. 기존 `game_scaffold_test` 그대로 통과 + `showInfo: false`에서 시간 글자 없음 테스트.

#### B-8. 입력

- **버튼**: `Listener(onPointerDown/Up/Cancel)`로 누름·뗌. 누르는 순간 1번 실행. 왼쪽·오른쪽·내리기는 `AutoRepeat`로 170ms 뒤부터 50ms마다 반복; 돌리기·떨어뜨리기는 반복 없음. 한 번에 하나만 반복(새로 누른 버튼이 이김, 뗀 버튼이 지금 반복 중인 것일 때만 멈춤). 멈춤·끝에서 반복 해제.
- `AutoRepeat { void press(Object id); void release(Object id); void clear(); int advance(int dtMs); }` — `advance`가 이번에 반복할 횟수(긴 dt면 여러 번, 최대 5). 순수 Dart 단위 테스트.
- **화면 읽기**: 각 버튼 `Semantics(button: true, label: …, onTap: 1번 실행)`, 보이는 글자는 `ExcludeSemantics`. 판은 `Semantics(label: l.blocksBoard)`, 옆 칸 값은 `MergeSemantics`("점수, 1,240").
- **판 제스처**(`GestureDetector` onTap/onPanStart/Update/End): 탭 = 돌리기. 끌기는 처음 12px 움직인 방향으로 축을 고정. 가로 축: 누적 dx가 칸 폭만큼 쌓일 때마다 한 칸 이동(빠르게 끌어도 한 번에 여러 칸). 세로 축: 끝날 때 아래 속도 > 1000 px/s면 떨어뜨리기, 그 밖(느린 끌기·위로)은 무시.
- **키보드**(`Focus(autofocus)` + `onKeyEvent`): ←/→ 이동(KeyRepeatEvent도 이동), ↑ 또는 X 돌리기, ↓ 내리기(반복 허용), Space 떨어뜨리기(반복 무시), Esc/P 멈춤 시트(`openPause`).
- 피드백: 이동·돌리기는 없음(너무 잦음), 놓기 `place()`, 줄 지움 `success()`, 게임 끝 `error()`.

#### B-9. l10n (새 키, en/ko 모두)

| 키 | ko | en |
|---|---|---|
| `blocksNext` | 다음 | Next |
| `blocksScore` | 점수 | Score |
| `blocksLines` | 줄 | Lines |
| `blocksLevel` | 단계 | Level |
| `blocksLeft` | 왼쪽 | Left |
| `blocksRotate` | 돌리기 | Rotate |
| `blocksRight` | 오른쪽 | Right |
| `blocksSoftDrop` | 내리기 | Down |
| `blocksHardDrop` | 떨어뜨리기 | Drop |
| `blocksHint` | 판을 밀거나 눌러도 움직여요 | Swipe or tap the board to play |
| `blocksBoard` | 블록 판 | Block board |
| `blocksResultDetail(best, lines)` | 최고 점수 {best} · 줄 {lines} | Best {best} · Lines {lines} |
| `playAgain` | 다시 하기 | Play again |

`best`, `lines`는 String(쉼표 넣은 숫자). 바꾸는 키: `resultGameOver` ko "게임이 끝났어요"(en "Game over" 그대로). 규칙 글(`blocksRule1~3`)은 그대로 둔다.

### C. 테스트 목록 (M2 완료 기준)

- `test/blocks_pieces_test.dart`: 9종 칸 수(3,3,4,4,4,4,5,5,5); 4번 돌리면 제자리; `o`·`plus` 회전 불변; 4칸 조각이 4종뿐이고 4칸 일자 없음(상표 거리); 나오는 자리가 판 안·맨 윗줄 0.
- `test/blocks_engine_test.dart`: 이동·벽에 막힘; 회전 + 벽 차기 순서(벽 왼쪽 붙은 `i3` 세로→가로, 오른쪽 벽, `l5`가 ±2 필요한 경우, 위로 1 차기, 모두 막히면 false; 나온 자리에서 모든 조각 4번 돌리기, 나온 i3 아래로 1 차기, 나온 줄 양쪽 벽에서 돌리기, 아래 차기가 쌓인 칸에 안 들어감, 돌리기만 해도 결국 놓임); 중력(단계 1에서 799ms 그대로·800ms 한 칸, 단계 11 이상 100ms); dt 250 자르기; 놓임 지연 400ms, 움직이면 다시, 15번 뒤에는 초기화 안 됨, 더 낮은 줄이면 횟수 초기화; 줄 1~4개 지움과 위 줄 내려옴(떨어진 줄 사이 빈 줄 포함); 점수 표 × 단계(놓기 전 단계), 내리기 +1, 떨어뜨리기 +2×칸; 10줄마다 단계 +1, 최대 99; 가방 900개 9개씩 모두 순열; 같은 seed 같은 순서; 나올 자리 막힘 → isOver, 이후 입력·tick 무시; 점수 상한.
- 직렬화: 왕복(판·조각·다음·가방·점수·줄); 손상 각각 null — grid 길이 143·글자 '2'·꽉 찬 줄, 모르는 kind, r 4, 조각이 쌓인 칸과 겹침·판 밖, next 1개, bag 중복·9개, 점수 음수·실수, state가 배열; 최악 크기 < 1KB.
- `test/blocks_input_test.dart`: AutoRepeat 170ms 전 0번, 170에 1번, 그 뒤 50마다, 긴 dt 최대 5, 다른 버튼 누르면 바뀜, 다른 버튼 떼도 계속, clear.
- `test/blocks_page_test.dart`(`Random(seed)` 주입, `pump(Duration)`만): 시작하면 조각이 800ms 뒤 한 칸 내려감; 왼쪽 버튼 1번 = 한 칸, 누르고 있기 → 170ms 뒤 반복, 떼면 멈춤; 돌리기·떨어뜨리기(점수 증가 표시); 판 탭 = 돌리기, 가로 끌기 = 이동, 아래로 빠르게 밀기 = 떨어뜨리기; 키보드; ‖ → 04 시트 동안 몇 초 pump해도 조각 그대로(A-6) → 계속하기 → 다시 떨어짐; ? 규칙 시트도 같음; 생명주기 inactive만 → 멈춤 + 저장 → resumed → 04 시트; hidden → 저장; 뒤로 → 저장(progress score) → 홈 카드 "· N점"; `ResumeGame` → 04 시트부터, 같은 판 복원; 손상 저장 → 새 판 + 키 삭제; 게임 끝(거의 찬 판을 저장으로 주입하고 떨어뜨리기) → 16 카드 "게임이 끝났어요"·"점수"·detail·"다시 하기", 기록 bestScore, 저장 삭제, 이후 뒤로·생명주기에 저장 부활 없음; '다시 하기' → 새 판이 달림; 정보 줄(시간) 없음; 3초 pump 동안 페이지 build 횟수 그대로(A-8).
- 접근성·크기: 393×852 / 375×667 / 320×568 × 글자 1.0·1.3·2.0 × en/ko 넘침 없음; 버튼 5개 라벨·`onTap` 시맨틱 동작; 판 라벨.
- 고칠 기존 테스트: `home_test`의 enabled 목록 → `[sudoku, blocks]`, `registry_test` 블록 enabled + `BlocksPage`, `result_dialog_test`에 subtitle/detail/newGameLabel, `game_scaffold_test`에 `showInfo: false`, `source_rules_test`(B-1), `l10n_test` 그대로.
- 통합 테스트 `integration_test/blocks_flow_test.dart`(Linux, xvfb): 홈 → 블록 내리기 → 떨어뜨리기 2번 → 뒤로 → 앱 다시 띄움 → 이어 하기 카드에 블록 → 누르면 04 시트 → 계속하기 → 점수 그대로.

### D. 검정 스레드에 넘기는 메모

- 게임 고리: Ticker가 멈춤·시트·생명주기·뒤로(저장 대기)·끝에서 정말 멈추는지, `dispose` 뒤 콜백 없음, 남는 Timer 없음.
- 놓임 지연 무한 끌기 불가(15번 + 가장 낮은 줄 규칙), 위로 차기로 무한히 오르기 불가. 아래로 1 차기는 내려가기만 하므로 끌기에 쓸 수 없다.
- `fromJson`의 모든 접근이 형 검사 안, 겹친 조각·꽉 찬 줄 거부.
- 성능: 프레임마다 build 없음, `RepaintBoundary` 3곳, painter가 매 프레임 새 객체를 만들지 않음.
- 상표: 9종·9×16·한 색·그림자 조각 없음·'테트리스' 글자 없음. Figma 11 둘째 미리보기의 4칸 일자는 의도된 차이(A-3).

## M3 계획 확인 결과 (계획 확인 스레드)

2026-12-22. M3 글을 main의 코드(M0 `core/`·`widgets/game_scaffold.dart`·`result_dialog.dart`·`tool_button.dart`·`game_icons.dart`, M1·M2 페이지·엔진·테스트 패턴, `registry.dart`의 지뢰·합치기 항목과 기존 l10n 키), `docs/qa/m0~m2-audit.md` NOTE, Figma 12(4:2)·13(4:143)의 `get_metadata`와 화면 픽셀에 대조했다.
아래 결정이 M3 개발의 기준이다. 본문 M3와 다르면 이 절을 따른다(본문의 모순은 이미 고쳤다).

### A. 찾은 문제와 위험 (먼저 읽기)

1. **지뢰 찾기 정보 줄은 난이도가 아니라 "⚑ 남은 지뢰 8"이다**(Figma 12: 깃발 아이콘 18 + 글 14 `sub`). 지금 `GameScaffold.infoLeft`는 글자만 받는다 → `infoLeading` 위젯 매개변수 추가(B-7). 숫자 합치기(Figma 13)는 정보 줄이 없고 점수·최고 카드가 그 자리에 있다 → `showInfo: false`(M2에서 만든 것 그대로).
2. **시간은 첫 열기에서 시작한다.** 새 판의 `GameClock`은 만들기만 하고 `start()`하지 않는다. `GameScaffold._hold/_release`는 "달리던 시계만" 다시 돌리므로 첫 탭 전에 규칙·멈춤 시트를 열고 닫아도 시계가 돌지 않는다(코드 확인). 첫 탭 전에 앱을 숨겨도 04 시트가 안 뜬다(M0-0804 NOTE와 같은 의도 동작).
3. **첫 탭 전의 판은 저장하지 않는다.** 지뢰가 아직 없는 판은 진행이 아니다. `_save()`는 `!engine.started`면 `saves.delete(mines)`를 한다(멈춤 시트 '새 게임'으로 옛 저장을 버린 경우도 이것으로 정리됨). 그래서 첫 탭 전에 꽂은 깃발은 나가면 사라진다(허용, 점검 기록에 NOTE).
4. **작은 화면 칸 크기.** 판은 폭에 맞춘다(스크롤·확대 없음, 결정). 393 폭(판 361)에서 칸 피치: 쉬움 40.4, 보통 ≈30, 어려움 ≈25.8(칸 ≈24). 375 폭 어려움 ≈23, **320 폭 어려움 ≈19로 24보다 작다.** 확대/스크롤은 탭·길게 누르기·끌기가 서로 다투고 v1 범위를 키우므로 하지 않는다. 대신 깃발 모드·코드(chord)로 정확한 탭 부담을 줄이고, M5 접근성 점검에 "지뢰 어려움 작은 화면 칸 < 44" 예외로 적는다. 난이도별 판 크기(9×9/10, 12×12/24, 14×14/36)는 이미 l10n 힌트 글에 있으므로 그대로 확정.
5. **상표 거리.** 지뢰 찾기 숫자는 Figma처럼 모두 먹색 한 가지(숫자마다 다른 색 쓰지 않음), 웃는 얼굴 버튼·회색 입체 칸 없음. 숫자 합치기는 '2048'이라는 글자를 이름·제목·안내·결과 어디에도 쓰지 않는다(타일에 그 값이 숫자로 보이는 것만 허용). 목표 도달 대화상자 글은 "목표 숫자"로 쓴다. 타일 색은 Figma 회색 단계(노랑·주황 계열 금지).
6. **`pumpAndSettle` 사용 가능**(두 게임 모두 Ticker 고리가 없다). 다만 결과 카드는 판을 잠깐 보여 준 뒤 `Timer`로 띄우므로(B-4, B-10) 테스트는 그 시간만큼 `pump`해야 하고, 페이지 `dispose`에서 그 Timer를 꼭 취소한다(테스트 끝에 남는 Timer 오류 방지).
7. **합치기 빈칸 색은 Figma에서 `#ECECEC`**(픽셀 확인)로 `GameColors` 어디에도 없다. 4 타일(`#E6E6E6`)과 너무 비슷한 `divider`를 쓰면 빈칸과 4가 구별되지 않는다 → 새 이름 `GameColors.mergeSlot`(B-11).
8. **합치기 되돌리기로 새 타일 다시 뽑기**가 된다(되돌린 뒤 같은 수를 두면 새 무작위 자리). 한 단계만이라 허용(일반적인 동작). 점검 기록에 NOTE.

### B. 결정 사항

#### B-1. 파일

```
lib/src/games/mines/
  mines_engine.dart   # MinesConfig, MinesEngine, toJson/fromJson (순수 Dart, dart:math만)
  mines_page.dart     # MinesPage: GameScaffold + 판 + 모드 토글, 저장·끝
  mines_board.dart    # MinesBoard(칸 위젯 + 판 전체 제스처), MinesModeToggle, MinePainter, FlagPainter
lib/src/games/merge/
  merge_engine.dart   # MergeDirection, MergeTile, MergeMove, MergeEngine, toJson/fromJson (순수 Dart)
  merge_page.dart     # MergePage: GameScaffold + 카드 + 판 + 되돌리기, 스와이프·키, 저장·끝
  merge_board.dart    # ScoreCards, MergeBoard(애니메이션 타일), 목표 도달 대화상자 열기
```
`registry.dart`: 지뢰 `enabled: true`, `buildPage: (l) => MinesPage(launch: l)`; 합치기 `enabled: true`, `buildPage: (l) => MergePage(launch: l)`. 이제 6개 중 4개가 켜진다. `source_rules_test`에 "mines_engine·merge_engine에 flutter import 없음" 추가.

#### B-2. 지뢰 엔진 (`MinesEngine`)

```dart
class MinesConfig { final int rows, cols, mines;
  static MinesConfig of(Difficulty d); } // easy 9×9/10, normal 12×12/24, hard 14×14/36
enum MinesStatus { playing, won, lost }
class MinesEngine {
  MinesEngine(Difficulty d, {required Random random}); // 지뢰는 아직 없음(started=false)
  static MinesEngine? fromJson(Object? json, {required Difficulty difficulty, required Random random});
  Map<String, Object?> toJson();
  int get rows, cols, mineCount, cellCount;   // 칸 번호 i = row*cols + col
  bool get started;                           // 지뢰를 놓았는지(첫 열기 뒤 true)
  MinesStatus get status;
  bool isOpen(int i); bool isFlagged(int i);
  bool isMine(int i);        // started 전엔 늘 false. 화면은 끝난 판에서만 씀
  bool isWrongFlag(int i);   // 졌을 때: 깃발인데 지뢰 아님
  bool isExploded(int i);    // 졌을 때: 이번에 밟은 지뢰(빨강)
  int adjacent(int i);       // 둘레 8칸 지뢰 수
  int get flagCount; int get minesLeft;       // minesLeft = mineCount - flagCount (음수 가능)
  int get openedSafe;                         // 열린 칸 수
  bool get flagMode; void setFlagMode(bool on);
  bool open(int i);          // 바뀐 게 있으면 true
  bool toggleFlag(int i);
  bool chord(int i);
}
```
규칙(단위 테스트로 고정):
- **첫 열기**(`started == false`인 `open(i)`): 그 칸과 둘레 8칸(판 안의 것만)을 뺀 칸을 행 우선 목록으로 만들고, 부분 Fisher–Yates로 `mineCount`개를 고른다(`for k in 0..mines-1: j = k + random.nextInt(len-k); swap(k, j)`). 이 순서를 고정해 같은 seed = 같은 판. 깃발은 배치에 영향 없음(첫 칸 둘레에 깃발이 있어도 그 칸은 지뢰가 아니게 됨). 빼는 칸은 최대 9개, 가장 많은 비율(어려움 196−9=187 ≥ 36)도 늘 충분.
- `open(i)`: 끝난 판·범위 밖·열린 칸·깃발 칸이면 false. 지뢰면 `status=lost`, 그 칸 exploded. 아니면 **반복 BFS**(`Queue<int>` 또는 리스트 + 머리 번호, 재귀 금지): 칸을 열고, `adjacent == 0`이면 둘레 중 닫혔고 **깃발 아닌** 칸을 큐에 넣는다(넣을 때 표시해 중복 없음). 깃발 칸은 퍼지기로 열지 않는다.
- `chord(i)`: 열린 숫자 칸(`adjacent > 0`)이고 둘레 깃발 수 == `adjacent`일 때만, 둘레의 닫힌·깃발 아닌 칸을 모두 `open`과 같은 규칙으로 연다. 그중 지뢰가 있으면 `lost`이고 **이번에 연 지뢰 모두** exploded. 아니면 false(아무것도 안 함).
- `toggleFlag(i)`: 닫힌 칸만, 끝난 판이면 false. 깃발 수 제한 없음(`minesLeft`는 음수가 될 수 있음).
- 이김: 열린 칸 수 == `cellCount - mineCount`이 되는 순간 `status=won`, 남은 지뢰 칸에 깃발을 모두 꽂는다(`minesLeft == 0`). `open`·`chord` 끝에서 검사.
- 짐: 모든 지뢰를 보이게(화면이 `isMine`으로 그림), 맞게 꽂은 깃발은 깃발 그대로, 틀린 깃발은 `isWrongFlag`.
- 끝난 판에서는 모든 입력이 false이고 상태가 안 바뀐다.

`state`(SavedGame.state) JSON:
```json
{"rows":9,"cols":9,"count":10,
 "mines":"000100…(rows*cols자, '1' 지뢰)","cells":"ccoof…(rows*cols자, c 닫힘·o 열림·f 깃발)",
 "flagMode":false}
```
- `fromJson` 검사(하나라도 틀리면 null → 페이지가 `saves.delete` 후 같은 난이도 새 판): rows/cols/count가 `MinesConfig.of(difficulty)`와 같음; 두 글자열 길이 = rows*cols, 허용 글자만; '1' 개수 == count; 지뢰 칸이 'o'가 아님; 'o'가 1개 이상(started); 이미 이긴 판(열린 칸 == 칸−지뢰)이면 null; `flagMode`가 bool 아니면 false. 모든 `as`는 `try … on Object` 안. 열린 칸의 퍼지기 일관성은 검사하지 않는다(해 없음).
- `SavedGame(game: mines, difficulty: d, elapsedMs, progress: SaveProgress(ProgressKind.minesLeft, max(0, minesLeft)), state)`. 크기 < 1KB. `save.difficulty == null`이면 `normal`로 보고 검사(맞지 않으면 null).

#### B-3. 지뢰 입력

- 판 전체에 `RawGestureDetector` 하나: `TapGestureRecognizer`(onTapUp) + `LongPressGestureRecognizer(duration: 400ms)`(onLongPressStart). 위치 → 칸(간격 위면 가까운 칸). 칸 196개에 제스처를 따로 달지 않는다.
- **열기 모드**: 탭 = 닫힌 칸 열기 / 열린 숫자 칸 코드. 길게 = 깃발 토글.
- **깃발 모드**: 탭 = 닫힌 칸 깃발 토글 / 열린 숫자 칸 코드. 길게 = 열기(반대 동작).
- 깃발 칸을 열기로 누르면 아무것도 안 함(실수 방지). 열린 빈칸(0) 탭·길게는 무시.
- 피드백: 열기 `tap()`, 깃발 `place()`(길게 누름 확인 겸), 짐 `error()`, 이김 `success()`.
- 모드 토글(Figma 12): 200×44 알약 `surface`, 안쪽 선택 96×36 `ink` + 흰 글자 14 SemiBold, 다른 쪽 글자 `sub`. 각 반쪽 `Semantics(button, selected, label)`. `flagMode`는 저장된다. 판 아래 29 간격.
- 하드웨어 키보드: Esc/P 멈춤 시트만(칸 커서는 만들지 않음 — 화면 읽기는 B-9 시맨틱으로 됨).

#### B-4. 지뢰 페이지 흐름 (`MinesPage`)

```dart
class MinesPage extends StatefulWidget {
  const MinesPage({super.key, required this.launch, this.random});
  final GameLaunch launch; final Random? random;
}
```
- `NewGame(d)`: `d ?? normal`로 엔진, `GameClock()`(시작 안 함, A-2). 저장 안 함(A-3).
- `ResumeGame(save)`: `fromJson`; null이면 삭제 + 같은 난이도 새 판. 시계 `GameClock(initialMs)..start()`(이어 하는 판은 늘 started).
- 첫 열기 성공 → `clock.start()`(이미 달리면 무시). 깃발만으로는 시작 안 함.
- 상태가 바뀐 입력마다 `unawaited(_save())`. `_save`: `isOver`면 무시, `!started`면 delete, 아니면 save.
- 끝(`status != playing`): 즉시 `clock.pause()` + `setState(isOver = true)` + 피드백 → 판(모든 지뢰)을 보여 주고 **600ms 뒤**(`Timer`, dispose에서 취소) `finishGame(result: GameResult(game: mines, difficulty: d, outcome: won|lost, elapsedMs), title: won ? l.resultWon : l.resultLost, headline: formatClock(elapsedMs))`. 기록 규칙은 M0 B-7 그대로(진 판 시간은 기록 안 함, `bestMs`는 이긴 판만).
- `onNewGame(d)`: 옛 시계 dispose, 새 엔진·시계(시작 안 함), `isOver=false`, `_save()`(= 옛 저장 삭제).
- `GameScaffold(infoLeft: l.minesLeftInfo(minesLeft), infoLeading: FlagIcon(18, sub), difficulty: d, hint: flagMode ? l.minesHintFlag : l.minesHint, …)`.

#### B-5. 지뢰 화면 (Figma 12, 393 폭 `get_metadata`·픽셀)

| 부분 | 값 |
|---|---|
| 정보 줄 | 깃발 아이콘 18×18 `sub` 선, 4 띄고 "남은 지뢰 8" 14 `sub`, 오른쪽 시간 |
| 판 | x 16.5, y 150(정보 줄 아래 ≈25), 9×9에서 한 변 ≈361 = 폭−32. 바탕 없음 |
| 칸 | 393·쉬움: 칸 38, 간격 2.4(피치 40.4). 모든 난이도: `g = clamp(side × 2.4/361.2, 1, 2.4)`, `cell = (side − (n−1)·g) / n`. 모서리 `cell × 6/38`(최소 3) |
| 닫힌 칸 | `surface2` #F0F0F0 |
| 열린 칸 | 흰색 + 1px `divider` #E6E6E6 테두리. 숫자 1~8 Inter SemiBold, 크기 `cell × 18/38`, **모두 `ink`**, 0은 빈칸 |
| 깃발 | 닫힌 칸 바탕 위 `cell × 22/38` 상자: 깃대 `ink` 선 + 삼각 깃발 `red` 채움(`FlagPainter`, `game_icons.dart`에 추가해 정보 줄 선 아이콘과 같은 모양) |
| 지뢰(짐) | 닫힌 칸 바탕 + `ink` 원(지름 cell×0.42) + 짧은 가시 8개(`MinePainter`). 밟은 지뢰 칸은 바탕 `red`, 지뢰 `white` |
| 틀린 깃발(짐) | 깃발 위에 `ink` × 선 2개(1.5) |
| 모드 토글 | B-3. 판 아래 29, 가운데 |
| 안내 | `GameScaffold.hint`(B-4) |

- 배치: `board`에 `Flexible(LayoutBuilder)`. `side = min(W − 32, H − toggleH − 29 − 8)`(`toggleH = max(44, scaler.scale(17)+27)`), 위 정렬. 판 숫자·깃발은 `TextScaler.noScaling`(칸 크기를 따름), 토글·안내는 시스템 글자 크기.
- 칸은 각자 위젯(196개 이하, `Semantics`용), 판 전체 `RepaintBoundary`. 테스트용 `Key('mines-cell-$i')`.

#### B-6. 합치기 엔진 (`MergeEngine`)

```dart
enum MergeDirection { left, right, up, down }
class MergeTile { final int id; final int value; }            // id는 화면 애니메이션용, 저장 안 함
class MergeMove {
  final List<({int id, int from, int to})> slides;             // 움직인(또는 제자리) 모든 옛 타일
  final List<({int id, int at, int value})> merged;            // 새로 생긴 합친 타일
  final ({int id, int at, int value})? spawned;
  final int gained; final bool reachedTarget; final bool isOver;
}
class MergeEngine {
  static const size = 4, target = 2048, maxValue = 131072;     // 2^17: 4×4에서 나올 수 있는 최대
  MergeEngine({required Random random});                       // 타일 2개 놓고 시작
  static MergeEngine? fromJson(Object? json, {required Random random});
  Map<String, Object?> toJson();
  MergeTile? tileAt(int i); int get score; int get maxTile;
  bool get targetReached; bool get isOver; bool get canUndo;
  MergeMove? move(MergeDirection d);   // 아무것도 안 움직이면 null(새 타일·되돌리기 상태 바뀌지 않음)
  bool undo();
}
```
규칙(단위 테스트로 고정):
- **한 줄 처리**: 미는 방향 쪽 끝부터 읽는다(left: 열 0→3, right: 3→0, up: 행 0→3, down: 3→0). 0을 건너뛰고 차례로 놓되, 바로 앞에 놓인 타일과 값이 같고 **그 타일이 이번 수에 합쳐져 생긴 것이 아니면** 합친다(값×2, 점수 += 값×2). 즉 한 타일은 한 수에 한 번만 합쳐지고, 미는 방향 쪽 짝이 먼저 합쳐진다.
  - 표준 사례: `[2,2,2,2]`←`[4,4,0,0]`, `[2,2,2,0]`←`[4,2,0,0]` / →`[0,0,2,4]`, `[4,4,8,0]`←`[8,8,0,0]`(16 아님), `[2,2,4,4]`←`[4,8,0,0]`, `[2,0,0,2]`←`[4,0,0,0]`, `[8,0,8,8]`←`[16,8,0,0]` / →`[0,0,8,16]`, `[2,4,2,4]` 움직임 없음, `[0,0,0,2]`← 움직임(점수 0).
- 움직였으면: 되돌리기 상태 = 이 수 **전의** 판·점수·`targetReached`(한 단계만), 그다음 새 타일 하나.
- **새 타일**: 빈칸을 행 우선 목록으로 만들고 `cell = empties[random.nextInt(empties.length)]`, 그다음 `value = random.nextInt(10) == 0 ? 4 : 2`(10% 4). 이 호출 순서 고정. 시작 타일 2개도 같은 방법.
- **목표**: 합친 값이 처음으로 `target` 이상이 되면 `targetReached = true`, `MergeMove.reachedTarget = true`(한 판에 한 번). 그 뒤에도 계속 둘 수 있다.
- **끝**: 새 타일을 놓은 뒤 빈칸이 없고 가로·세로로 붙은 같은 값이 없으면 `isOver = true`. 끝난 판에서 `move`는 null, `undo`는 false.
- `undo()`: 되돌리기 상태가 있으면 판·점수·`targetReached`를 돌리고 상태를 비움(`canUndo = false`). 타일 id는 새로 매긴다(애니메이션 없이 바로 그림).
- 점수는 `0..2³¹−1`로 자른다. `maxTile` = 판에서 가장 큰 값.

`state` JSON:
```json
{"grid":[2,0,4,2, 0,8,16,4, 4,32,64,8, 2,128,256,512],"score":2148,"target":false,
 "prev":{"grid":[…16개],"score":2140,"target":false}}
```
- `fromJson` 검사(틀리면 null → 삭제 + 새 판): `grid` 정확히 16개 정수, 각 0 또는 2^k(1 ≤ k ≤ 17); 타일 1개 이상; **움직일 수 없는 판이면 null**(끝난 판 부활 방지); `score` 0..2³¹−1 정수; `target`이 bool 아니면 false, 판에 `target` 이상 타일이 있으면 true로 바로잡음. `prev`는 없거나 null이면 되돌리기 없음, 있는데 틀리면 **prev만 버림**(판은 살림).
- `SavedGame(game: merge, difficulty: null, elapsedMs, progress: SaveProgress(ProgressKind.score, score), state)`. 크기 < 1KB.

#### B-7. `GameScaffold` 고침

- `final Widget? infoLeading;` — 주면 정보 줄 왼쪽 글 앞에 놓고 4 띄움(지뢰 깃발 아이콘). `ExcludeSemantics`로 감싼다(글이 같은 뜻). 기존 테스트 그대로 통과 + "infoLeading이 보임" 테스트 1개.

#### B-8. 합치기 페이지·입력·애니메이션 (`MergePage`)

```dart
class MergePage extends StatefulWidget {
  const MergePage({super.key, required this.launch, this.random});
}
class MergePageState extends State<MergePage> with SingleTickerProviderStateMixin { … }
```
- `NewGame` → 새 엔진, `GameClock()..start()`, 첫 프레임 뒤 저장. `ResumeGame` → `fromJson`(null이면 삭제 + 새 판), `GameClock(initialMs)..start()`(멈춤 시트 없이 바로 — 턴제).
- 수(`_move(d)`): `_canPlay = !isOver && !_dialogOpen`이 아니면 무시. 애니메이션 중이면 지금 것을 끝으로 건너뛰고(`controller.value = 1`) 새 수를 바로 처리(큐 없음). `move`가 null이면 아무것도 안 함(피드백 없음). 아니면 `setState` + 애니메이션 시작 + `unawaited(_save())`. 피드백: 합침이 있으면 `place()`, 목표 도달 `success()`, 끝 `error()`.
- **애니메이션(합계 250ms 이내)**: `AnimationController(duration: 250ms)` 하나. 0~150ms: 각 옛 타일이 `from → to`로 미끄러짐(`Curves.easeOutCubic`); 150~250ms: 합친 타일 크기 1.0→1.12→1.0, 새 타일 0→1(`easeOutCubic`). 합쳐지는 두 옛 타일은 150ms에 사라지고 합친 타일이 나타난다. 엔진 상태는 이미 끝 상태(저장·되돌리기는 애니메이션과 무관). `MediaQuery.disableAnimationsOf(context)`면 애니메이션 없이 바로 그림. 판은 `Stack` + 타일 `Positioned`(id 키), `RepaintBoundary`.
- **스와이프**: 판 영역 전체(카드 아래~도구 위 `Flexible`)에 `GestureDetector(behavior: opaque, onPanStart/Update/End)`. 한 번의 끌기에 수 하나: `onPanUpdate` 누적이 **24px 이상**이고 큰 축이 작은 축보다 크면 그 방향으로 한 번 두고 그 끌기는 끝까지 무시. 24px에 못 미치고 끝나면 `onPanEnd` 속도가 **300px/s 이상**일 때만 큰 축 방향으로 한 번. 화면에 스크롤 뷰가 없으므로 다툼 없음. `PopScope(canPop: false)`라 iOS 가장자리 뒤로 끌기와도 겹치지 않는다.
- **키보드**: 화살표 4개(KeyDown만, 반복 무시), Backspace·U·Ctrl/⌘+Z 되돌리기, Esc/P 멈춤 시트.
- **목표 도달**: 그 수의 애니메이션이 끝난 뒤(`addStatusListener` completed 또는 300ms `Timer`, dispose에서 취소) `showResultDialog`로 작은 카드: 제목 `mergeTargetTitle`, 부제 `mergeScore`, 큰 숫자 = 지금 점수, detail `mergeTargetDetail`, 먹색 버튼 `l.resume`("계속하기"), 아래 글자 버튼 `mergeEndHere`("여기서 끝내기"), **시스템 뒤로 = 계속하기**. 열린 동안 시계 멈춤(`clock.pause()` 뒤 계속하면 `start()`), `_dialogOpen = true`. '여기서 끝내기' → `_finish()`.
  - 이를 위해 `showResultDialog`/`ResultCard`에 선택 매개변수 `String? homeLabel`(아래 글자 버튼 글, 없으면 "목록으로"), `ResultAction backAction = ResultAction.home`(시스템 뒤로가 돌려줄 값) 추가. 기존 호출은 그대로.
- **끝**: `move`가 `isOver`인 수를 돌려주면 **그 즉시** `clock.pause()` + `setState(isOver = true)`(입력·자동 저장 막기), 애니메이션이 보이도록 300ms 뒤(`Timer`, dispose·새 게임에서 취소) `_finish()` → `finishGame(result: GameResult(game: merge, outcome: ended, elapsedMs, score, maxTile), title: l.resultGameOver, subtitle: l.mergeScore, headline: formatNumber(score), detail: (u) => l.mergeResultDetail(best, tile), newGameLabel: l.playAgain)`. best = `u.after.bestScore`, tile = `u.after.bestTile`(없으면 `noRecord`). `home`이면 pop, 아니면 새 판.
- 되돌리기: `ToolButton(icon: Icons.undo, label: l.toolUndo, onPressed: canUndo && _canPlay ? _undo : null)`. 피드백 `tap()`, 저장.
- `onNewGame(_)`: 옛 시계 dispose, 새 엔진·시계 시작, `isOver=false`, 애니메이션 멈춤, 저장.
- `GameScaffold(showInfo: false, infoLeft: '', hint: l.mergeHint, tools: 되돌리기 줄, …)`.

#### B-9. 접근성

- 지뢰 칸: `Semantics(button: true, label: l.minesCellLabel(row, col, 내용), onTap: 기본 동작, onLongPress: 반대 동작, onLongPressHint: 반대 동작 이름)`. 내용 = `minesCellClosed` / `minesCellFlagged` / `minesCellEmpty`(0) / `minesCellNumber(n)` / 끝난 판에서 `minesCellMine` / `minesCellExploded` / `minesCellWrongFlag`. 판 `Semantics(container, label: l.minesBoard)`. 끝난 판(`isOver`)에서는 칸 동작 없음.
- 합치기 판: `Semantics(container, label: l.mergeBoard, value: 4줄 글 — 각 줄 l.mergeRowValue(row, "2, 빈칸, 4, 2"), customSemanticsActions: 4방향 `mergeSlideLeft/Right/Up/Down`)`. 타일 글자는 `ExcludeSemantics`. 점수 카드 `MergeSemantics`("점수, 2,148").
- 색만으로 알리지 않음: 깃발·지뢰·밟은 지뢰·틀린 깃발 모두 라벨에 있음.

#### B-10. 합치기 화면 (Figma 13, 393 폭 `get_metadata`·픽셀)

| 부분 | 값 |
|---|---|
| 점수·최고 카드 | 위 막대 아래(정보 줄 대신 20), 두 개 174×64 사이 12(= `Expanded` 둘), 바탕 `surface`, 모서리 12. 안쪽 왼쪽 15.5·위 10: 이름 12 `sub`("점수"/"최고"), 4 아래 값 Inter Bold 20 `ink` tnum 쉼표. 최고 = `max(기록 bestScore, 지금 점수)` |
| 판 | 카드 아래 28, x 16.5, 360×360, 바탕 `surface`, 모서리 12, 안쪽 여백 9, 타일 사이 9 → 타일 78.75 |
| 빈칸 | `mergeSlot` #ECECEC, 모서리 8 |
| 타일 | 모서리 8(`cell × 8/78.75`), 색 `GameColors.mergeTile(v)`(2 흰색 + 1px `divider` 테두리, 4 #E6E6E6, 8 #CFCFCF, 16 #B0B0B0, 32 #8F8F8F, 64 #6E6E6E, 128 #4D4D4D, 256 #3A3A3A, 512 이상 #2C2C2C). 글자 Inter SemiBold `ink`(16 이상 `white`), 크기 = 타일 비율로 1~2자리 30, 3자리 26, 4자리 22, 5자리 이상 18(× 타일/78.75), `TextScaler.noScaling`, 한 줄 |
| 되돌리기 | 판 아래 32, 가운데 `ToolButton` |
| 안내 | `GameScaffold.hint` "밀어서 같은 숫자를 합쳐요" |

- 배치: `board`에 `Flexible(LayoutBuilder)`. 카드 높이 `max(64, scaler.scale(14)+scaler.scale(24)+24)`, 카드↔판 간격 `clamp(H − cardH − side, 12, 28)`, `side = min(W − 32, H − cardH − 12)`. 320×568·글자 1.3/2.0에서 넘침 없음(카드 값은 `FittedBox(scaleDown)`).

#### B-11. 색·아이콘

- `GameColors.mergeSlot = Color(0xFFECECEC)`, `static Color mergeTile(int v)`, `static Color mergeTileText(int v)`(v ≥ 16이면 white). 값 표는 B-10, `Color(0x…)`는 테마 파일에만.
- `game_icons.dart`: `LineIcon.flag`(정보 줄 선 깃발, Figma 12 4:16 모양), `FlagPainter`(판 깃발: 깃대 ink + 깃발 red 채움), `MinePainter`(color 매개변수).

#### B-12. l10n (새 키, en/ko 모두)

| 키 | ko | en |
|---|---|---|
| `minesLeftInfo(count)` | 남은 지뢰 {count} | Mines left {count} |
| `minesModeOpen` | 열기 | Open |
| `minesModeFlag` | 깃발 | Flag |
| `minesHint` | 길게 누르면 깃발을 꽂아요. 첫 칸은 언제나 안전해요. | Long-press to flag. Your first tap is always safe. |
| `minesHintFlag` | 누르면 깃발, 길게 누르면 열어요. | Tap to flag, long-press to open. |
| `minesBoard` | 지뢰 판 | Mine board |
| `minesCellLabel(row,col,content)` | {row}행 {col}열, {content} | Row {row}, column {col}, {content} |
| `minesCellClosed` | 닫힌 칸 | closed |
| `minesCellFlagged` | 깃발 | flagged |
| `minesCellEmpty` | 빈칸 | empty |
| `minesCellNumber(count)` | 숫자 {count} | {count} |
| `minesCellMine` | 지뢰 | mine |
| `minesCellExploded` | 밟은 지뢰 | exploded mine |
| `minesCellWrongFlag` | 잘못 꽂은 깃발 | wrong flag |
| `mergeScore` | 점수 | Score |
| `mergeBest` | 최고 | Best |
| `mergeHint` | 밀어서 같은 숫자를 합쳐요 | Swipe to merge equal numbers |
| `mergeBoard` | 숫자 판 | Number board |
| `mergeEmpty` | 빈칸 | empty |
| `mergeRowValue(row, cells)` | {row}줄: {cells} | Row {row}: {cells} |
| `mergeSlideLeft/Right/Up/Down` | 왼쪽으로 밀기 / 오른쪽으로 밀기 / 위로 밀기 / 아래로 밀기 | Slide left / right / up / down |
| `mergeTargetTitle` | 목표 숫자를 만들었어요 | Target number reached |
| `mergeTargetDetail` | 계속해서 더 큰 수를 만들어 봐요 | Keep going for a bigger number |
| `mergeEndHere` | 여기서 끝내기 | End here |
| `mergeResultDetail(best, tile)` | 최고 점수 {best} · 가장 큰 수 {tile} | Best {best} · Top tile {tile} |

`row, col, count`는 int, `content, cells, best, tile`은 String(쉼표 숫자). 재사용: `resultWon/resultLost/resultGameOver`, `resume`, `playAgain`, `toolUndo`, `progressMinesLeft`, `progressScore`, `noRecord`. 규칙 글(`minesRule1~3`, `mergeRule1~3`)은 그대로(이미 맞음).

### C. 테스트 목록 (M3 완료 기준)

- `test/mines_engine_test.dart`: 설정 3개; 첫 열기 안전(난이도 × 구석·가장자리·가운데 × seed 0~49: 그 칸·둘레 지뢰 0, 지뢰 수 정확); 같은 seed 같은 판; 첫 열기 전 `isMine` false·깃발 가능; 퍼지기(0 영역 + 경계 숫자, 깃발 칸은 안 열림, 큰 빈 판(지뢰 구석 1개를 저장으로 주입)에서 재귀 없이 끝남); 숫자 계산; 코드(깃발 수 같을 때만, 틀린 깃발이면 짐 + 연 지뢰 모두 exploded, 숫자 아닌 칸 무시); 깃발 토글(열린 칸 무시, 음수 minesLeft); 이김(마지막 칸 → 남은 지뢰 자동 깃발, minesLeft 0); 짐(exploded, wrong flag); 끝난 판 입력 무시.
- 직렬화: 왕복; 손상 각각 null — 길이 틀림, 모르는 글자, 지뢰 수 틀림, 열린 지뢰, 열린 칸 0개, 이긴 판, rows가 난이도와 다름, 배열 state; flagMode 이상값 → false; 크기 < 1KB.
- `test/merge_engine_test.dart`: B-6 표준 사례 전부 × 4방향(같은 줄을 돌려 넣어 확인); 한 수에 한 번만 합침; 점수 합; 움직임 없으면 null·새 타일 없음·`canUndo` 그대로; 새 타일은 빈칸에만, seed 고정 재현, 10000번 중 4의 비율 10%±1.5%; 시작 타일 2개; 끝 판정(가득 + 같은 이웃 없음 → over, 같은 이웃 하나 → 아님); 목표 한 번만 + 계속 가능; undo(판·점수·target 복구, 두 번째 undo false, 끝난 판 undo false); `MergeMove` slides/merged/spawned 일관(모든 옛 타일 id가 slides에 한 번씩).
- 직렬화: 왕복(prev 포함); 손상 null — 15개, 3·1·0만 판, 2^18, 음수 점수, 움직일 수 없는 판; prev만 깨지면 판 살고 undo 없음; target 바로잡기; 크기 < 1KB.
- `test/mines_page_test.dart`(`Random(seed)` 주입): 첫 탭 전 시간 00:00 그대로 + 저장 없음; 첫 탭 → 퍼지기 + 시간 흐름 + 저장(progress minesLeft); 길게 누르기 깃발 + 정보 줄 숫자 감소; 깃발 모드 토글(탭=깃발, 길게=열기, 안내 글 바뀜, 저장 유지); 깃발 칸 탭 무시; 코드; 짐 → 600ms 뒤 "졌어요" + losses 1 + 저장 삭제 + 모든 지뢰 라벨; 이김(저장 주입으로 한 칸 남김) → "이겼어요" + bestMs(그 난이도 버킷); 결과 '새 게임' → 05; 멈춤 '새 게임' → 옛 저장 삭제; `ResumeGame` 복원(열린 칸·깃발·모드·시간); 손상 저장 → 새 판 + 키 삭제; 끝난 뒤 뒤로·생명주기에 저장 부활 없음; 첫 탭 전 ? 시트 열고 닫아도 시계 안 돎.
- `test/merge_page_test.dart`: 스와이프 4방향(24px 넘는 끌기, 짧고 빠른 튕기기, 짧고 느린 끌기는 무시, 대각은 큰 축); 한 끌기에 한 수; 키보드 화살표·Backspace; 되돌리기 버튼 켜짐/꺼짐; 점수 카드·최고 카드 값; 애니메이션 250ms 안에 끝남(`pump(250ms)` 뒤 `hasRunningAnimations` false), 애니메이션 중 새 수; 목표 도달(저장 주입 1024+1024) → 목표 카드 → 계속하기 → 계속 둘 수 있음, 다시 안 뜸; 시스템 뒤로 = 계속; '여기서 끝내기' → 16꼴 결과 + 기록 bestScore·bestTile; 끝(저장 주입 거의 막힌 판) → "게임이 끝났어요" + detail + '다시 하기'; 뒤로 → 저장 → 홈 카드 "· N점"; Resume·손상 저장; 끝난 판 저장 부활 없음; '2048' 글자가 화면 어디에도 없음(타일 숫자 제외 — 목표 카드·안내·규칙 문자열 검사).
- 접근성·크기: 두 게임 393×852 / 375×667 / 320×568 × 글자 1.0·1.3·2.0 × en/ko 넘침 없음(지뢰는 세 난이도 모두); 지뢰 칸 라벨·onLongPress 시맨틱 동작; 합치기 판 value·4방향 시맨틱 동작으로 수 두기.
- 고칠 기존 테스트: `home_test` enabled 목록 → `[sudoku, blocks, mines, merge]`, `registry_test`(두 게임 enabled + 페이지 형), `game_scaffold_test`(`infoLeading`), `result_dialog_test`(`homeLabel`, `backAction`), `source_rules_test`(B-1), `l10n_test` 그대로.
- 통합 테스트(Linux, xvfb): `integration_test/mines_flow_test.dart`(홈 → 지뢰 찾기 → 05 쉬움 → 가운데 탭 → 뒤로 → 앱 다시 띄움 → 이어 하기 카드 "지뢰 N개 남음" → 눌러 같은 열린 칸), `integration_test/merge_flow_test.dart`(홈 → 숫자 합치기 → 스와이프 2번 → 뒤로 → 다시 띄움 → 이어 하기 → 같은 점수).

### D. 검정 스레드에 넘기는 메모

- 퍼지기가 재귀 없이 반복이고 중복 없이 끝나는지(14×14 지뢰 1개 판), 첫 열기 안전 수만 판 무작위 확인.
- 합치기 규칙은 따로 짠 기준 함수(한 줄 합치기)와 무작위 대조, 4방향 대칭(판을 돌려 같은 결과).
- `fromJson`의 모든 접근이 형 검사 안, 끝난 판(지뢰 이긴 판·합치기 막힌 판) 부활 없음.
- 결과 지연 `Timer`가 dispose·새 게임에서 취소되는지, 그 사이 입력·저장이 막히는지.
- 상표(A-5): '2048'·'마인스위퍼' 글자 없음, 숫자 색 한 가지, 회색 타일.

## M4 계획 확인 결과 (계획 확인 스레드)

2026-12-22. M4 글을 main의 코드(M0 `core/`·`widgets/game_scaffold.dart`·`result_dialog.dart`·`tool_button.dart`·`game_icons.dart`, M1~M3 페이지·엔진·테스트 패턴, `registry.dart`의 솔리테어·오목 항목과 기존 l10n 키), `docs/qa/m0~m3-audit.md` NOTE, Figma 14(4:199)·15(4:330)의 `get_metadata`와 화면 픽셀에 대조했다.
아래 결정이 M4 개발의 기준이다. 본문 M4와 다르면 이 절을 따른다(본문의 모순은 이미 고쳤다: 되돌리기 상한, 오목 AI를 isolate 대신 동기, 솔리테어 결과는 이긴 판만).

### A. 찾은 문제와 위험 (먼저 읽기)

1. **오목 AI는 isolate·`compute`를 쓰지 않는다.** `testWidgets`의 가짜 시간 안에서 isolate 결과는 `runAsync` 없이 오지 않아 테스트가 멈춘다(M1 A-1과 같은 이유). `Stopwatch` 시간 예산도 쓰지 않는다(가짜 시간에서도 진짜로 흐르고, 같은 판에서 결과가 달라져 테스트가 흔들림). 대신 **개수 예산**: 후보 수를 '돌 둘레 2칸 안 빈칸'으로 좁히고(최대 225), 어려움도 위 12수 × 상대 응수 전부 1번 평가만 한다 → 한 수에 평가 약 12×225×4방향 = 1만 번 남짓, 데스크톱 디버그에서도 수 ms. 같은 판·같은 seed면 늘 같은 수(결정적). M5의 'AI 시간 측정 테스트'를 이번에 앞당겨 넣는다(C).
2. **'생각 중'이 보이게 350ms 기다린다.** 내 수 → `setState(thinking)` → `Timer(350ms)` → 콜백에서 동기 계산 + 둠. 이 `Timer`는 멈춤 시트·규칙 시트·앱 숨김(`onPausedChanged(true)`)에서 취소하고, 다시 돌 때(`false`) 컴퓨터 차례면 새로 건다. `GameScaffold.leave()`는 `onPausedChanged`를 부르지 않으므로 콜백 첫 줄에서 `!mounted || isOver || !clock.isRunning`이면 아무것도 안 한다(M2 A-5와 같은 문지기). `dispose`에서 취소.
3. **Figma 15에는 시간 표시가 없다.** 정보 줄 자리에 "● 나 ○ 컴퓨터 · 보통"과 오른쪽 "내 차례" 알약(76×30)이 있다 → `GameScaffold`에 `infoBar` 위젯 매개변수 추가(B-9). 시간은 보이지 않아도 재고 저장한다(홈 카드 "12:34 · 23수").
4. **오목 결과 카드의 '최고 기록' 알약.** M0 기록 규칙상 이긴 판은 `bestMs`를 갱신하므로 가장 빨리 이긴 판에 '최고 기록'이 뜬다. 오목 기록 화면은 이긴/진 판만 보이므로 헷갈린다 → `finishGame`에 `bool showNewBest = true` 추가, 오목은 false(B-9).
5. **작은 화면 오목 터치.** 393 폭에서 줄 간격 24(Figma). 375 폭에서 좌우 여백 16을 그대로 두면 22.9로 24보다 작다 → 판 한 변을 360까지 키우되 좌우 여백은 최소 4(375 → 여백 7.5, 판 360, 줄 간격 24). 320 폭은 판 312, 줄 간격 20.8 → **줄 간격이 24보다 작을 때만 '두 번 눌러 두기'**(첫 탭 = 흐린 미리보기 돌, 같은 점 다시 탭 = 둠, 다른 점 탭 = 미리보기 옮김). 393·375에서는 한 번 탭으로 둔다. 점검 기록에 M5 예외로 적는다.
6. **솔리테어 긴 열이 화면을 넘는다.** 한 열 최대 19장(뒷면 6 + 앞면 K~A 13). Figma 간격(뒷면 12, 앞면 24, 카드 66)이면 393×852에서 426px로 맞지만, 375×667·320×568·글자 1.3/2.0에서는 넘친다 → 열마다 간격을 줄이는 규칙(B-4). 카드 크기는 폭으로만 정하고 판 중간에 바뀌지 않는다. 아주 낮은 화면에서는 앞면 간격이 카드 높이의 20%보다 작아질 수 있다(숫자 일부 가림) → M5 예외로 기록.
7. **'뒤집힌 카드가 드러나는 곳 우선'은 대상 고르기와 무관하다**(드러남은 출발 열이 정한다). 그래서 탭 우선순위를 "모으는 곳 → 카드 있는 다른 열(왼쪽부터) → 빈 열(K로 시작하는 묶음이고, 이미 열 맨 아래(0번)인 K가 아닐 때만)"으로 확정. 쓸모없는 K 왕복을 막는다.
8. **솔리테어 '짐'은 없다.** 더 둘 수 없는 판을 알아내기는 덱 무제한 반복 때문에 어렵고 v1 범위 밖. 결과는 이긴 판만 기록하고, 새 게임으로 버린 판은 기록하지 않는다(M0 B-7 표 고침). "더 옮길 카드 없음" 안내도 v1에서 하지 않는다(NOTE).
9. **자동 정리 조건 = 열에 뒷면 카드가 없음**(덱·버림에 카드가 남아도 됨). 한 장 뒤집기·무제한 반복이면 이때 늘 이길 수 있다: 남은 카드 중 가장 낮은 카드 m은, 열에 있으면 그 열의 맨 끝(앞면 묶음은 아래로 갈수록 낮음)이고 덱·버림에 있으면 넘기다 보면 나온다. m보다 낮은 카드는 모두 모으는 곳에 있으므로 m의 무늬 자리는 m−1이다. 귀납으로 끝까지 간다 → 엔진 `autoFinish()`가 이 순서대로 둔다(B-2).
10. **되돌리기 '무제한' vs 저장 256KB.** 덱을 계속 넘기면 동작 수가 수천이 될 수 있다 → 되돌리기 스택(메모리·저장 모두) 최근 **1000개**, 한 개 = 작은 정수 1개(B-2) → 저장 < 12KB. 오목은 수 목록 자체가 기록이라 상한 없음(최대 225개).
11. **카드 무늬 글자(♠♥♦♣) 금지**(M0 A-6) → `SuitPainter`로 그림. `source_rules_test`에 "lib/에 ♠♥♦♣ 글자 없음" 추가.
12. **`pumpAndSettle` 사용 가능**(두 게임 모두 Ticker 고리 없음). 다만 결과 지연 `Timer`(600ms)·오목 생각 `Timer`(350ms)는 `pump(Duration)`으로 밀어야 하고, `dispose`·새 게임에서 꼭 취소한다. 솔리테어 카드 움직임은 `AnimatedPositioned`(끝나면 멈춤).
13. 상표 거리: '클론다이크'·'Klondike' 글자는 화면에 쓰지 않는다(이름은 '솔리테어'). 초록 펠트 바탕·특정 OS 카드 뒷면 그림 없음(흰 바탕, 먹색 뒷면 + 안쪽 선, Figma 14). 오목은 일반 이름, '렌주'·'Gomoku Pro' 등 다른 제품 이름 없음.
14. `omokHintHard` en/ko 뜻 맞추기(M0 NOTE): en "The computer looks two moves ahead".

### B. 결정 사항

#### B-1. 파일

```
lib/src/games/solitaire/
  cards.dart              # Suit, 카드 번호 도우미(순수 Dart)
  solitaire_engine.dart   # SolitaireEngine, 되돌리기 코드, toJson/fromJson (순수 Dart, dart:math만)
  solitaire_layout.dart   # SolitaireLayout: 카드 크기·자리·열 간격 계산, 위치 → 대상 찾기 (flutter의 dart:ui Rect/Offset만)
  solitaire_page.dart     # SolitairePage: GameScaffold + 판 + 도구, 저장·끝
  solitaire_board.dart    # SolitaireBoard(카드 Stack + 판 전체 제스처), CardView, CardBackPainter, SuitPainter
lib/src/games/omok/
  omok_engine.dart        # Stone, OmokStatus, OmokEngine, toJson/fromJson (순수 Dart)
  omok_ai.dart            # chooseOmokMove(엔진, 난이도, Random) (순수 Dart)
  omok_page.dart          # OmokPage: GameScaffold(infoBar) + 판 + 되돌리기, 생각 Timer, 저장·끝
  omok_board.dart         # OmokBoard(CustomPainter + 판 전체 제스처), OmokInfoBar, TurnPill
```
`registry.dart`: 솔리테어 `enabled: true`, `buildPage: (l) => SolitairePage(launch: l)`; 오목 `enabled: true`, `buildPage: (l) => OmokPage(launch: l)`. 이제 6개 모두 켜진다. `source_rules_test`에 "cards·solitaire_engine·omok_engine·omok_ai에 flutter import 없음"과 A-11 추가.

#### B-2. 솔리테어 엔진

```dart
enum Suit { heart, spade, diamond, club }   // 순서 = 모으는 곳 자리(Figma 14), 이름이 저장·라벨용
// 카드 번호 id 0~51: suit = Suit.values[id ~/ 13], rank = id % 13 + 1 (1=A, 11=J, 12=Q, 13=K)
bool isRed(int id);  // heart, diamond

/// 더미 번호: 0 덱(stock), 1 버림(waste), 2~5 모으는 곳(Suit.index + 2), 6~12 열 0~6.
class SolitaireEngine {
  static const stock = 0, waste = 1, foundation0 = 2, column0 = 6, undoLimit = 1000;
  SolitaireEngine.deal(Random random);
  static SolitaireEngine? fromJson(Object? json);
  Map<String, Object?> toJson();

  List<int> get stockCards;            // 마지막이 맨 위(다음에 넘길 카드)
  List<int> get wasteCards;            // 마지막이 맨 위(앞면)
  int foundationCount(Suit s);         // 0~13 (그 무늬 A부터 차례로)
  List<int> column(int c);             // 0번이 맨 아래(가장 먼저 놓인 카드)
  int faceDownCount(int c);            // 열 아래쪽 뒷면 장수
  int get moves;                       // 이동 수(정보 줄 "이동 34")
  int get cardsLeft;                   // 52 - 모으는 곳 합 (이어 하기 "남은 카드 N장")
  bool get canUndo; bool get isWon; bool get canAutoFinish;

  bool drawOrRecycle();                // 덱 탭
  bool canMove(int from, int index, int to);
  bool move(int from, int index, int to); // index: 열이면 옮길 묶음의 첫 카드 자리, 덱·버림·모으는 곳이면 맨 위만
  int? autoTarget(int from, int index);   // 탭 자동 이동 대상(없으면 null)
  bool tap(int from, int index);          // autoTarget이 있으면 move
  List<({int card, int from, int to})> autoFinish(); // 둔 카드들(화면 애니메이션용). 끝나면 isWon
  bool undo();
}
```
규칙(단위 테스트로 고정):
- **섞기·나누기**: `deck = [0..51]`, Fisher–Yates를 직접 쓴다(`for i = 51 downTo 1: j = random.nextInt(i + 1); swap(i, j)` — `List.shuffle`은 SDK가 바뀌면 순서가 달라질 수 있음). 나누기: `k = 0; for row 0..6: for col row..6: column[col].add(deck[k++])` → 열 c에 c+1장, 각 열 맨 위 1장만 앞면(`faceDown[c] = c`). 남은 24장 `deck[28..51]`이 덱(리스트 순서 그대로, 마지막이 맨 위). seed는 저장하지 않는다(배치를 저장).
- **덱 탭** `drawOrRecycle()`: 덱에 카드가 있으면 맨 위 1장을 버림 맨 위로(앞면). 덱이 비고 버림이 있으면 **다시 뒤집기**: 덱 = 버림을 뒤집은 순서(버림 맨 아래 카드가 덱 맨 위 → 처음과 같은 순서로 다시 나옴), 버림 비움. 둘 다 비면 false. 횟수 무제한. 둘 다 `moves + 1`.
- **놓을 수 있음**:
  - 모으는 곳 s: 한 장만. 카드 무늬 = s이고 `rank == foundationCount(s) + 1`.
  - 열: 비었으면 K로 시작하는 묶음만. 아니면 맨 위 카드와 색이 다르고 `rank == 맨 위 rank − 1`.
  - 출발: 열(앞면인 아무 카드부터 끝까지 묶음), 버림 맨 위, 모으는 곳 맨 위(끌기로만, 탭은 B-5). 덱에서 직접 옮기기 없음. 같은 더미로는 false.
- **열의 앞면 묶음은 늘 '번갈아 색 + 하나씩 내려감'**(놓는 규칙이 지켜 줌, `fromJson`에서도 검사). 그래서 앞면인 어느 카드부터든 묶음으로 옮길 수 있다.
- **자동 뒤집기**: 열에서 카드를 빼서 맨 위가 뒷면이 되면 바로 앞면으로(같은 동작의 일부, 되돌리면 다시 뒷면).
- **이동 수**: 성공한 `move`·`drawOrRecycle`마다 +1. `undo`는 이동 수를 바꾸지 않는다(늘지도 줄지도 않음). `autoFinish`는 모으는 곳에 놓은 카드 수만큼 +1(그 안의 덱 넘기기는 세지 않음). `0..2³¹−1`로 자름.
- **탭 자동 이동** `autoTarget(from, index)`:
  1. 옮길 것이 한 장(열 맨 위·버림 맨 위)이고 그 무늬 모으는 곳에 놓을 수 있으면 → 모으는 곳.
  2. 열 0→6 순서로(출발 열 빼고) **카드가 있는** 열 중 놓을 수 있는 첫 열.
  3. 묶음 첫 카드가 K이고, 출발이 열 0번 자리(이미 맨 아래 K)가 아니면 → 첫 빈 열.
  4. 없으면 null(아무 일 없음, 피드백 없음).
  - 모으는 곳·덱·뒷면 카드를 탭하면 자동 이동 없음(덱은 `drawOrRecycle`).
- **이김** `isWon`: 네 모으는 곳 모두 13. 그 뒤 모든 입력 false.
- **자동 정리** `canAutoFinish`: 안 끝났고 모든 열 `faceDownCount == 0`. `autoFinish()`: 반복 — 남은 카드 중 (rank, suit.index)가 가장 작은 카드 m을 찾음 → 열 맨 위나 버림 맨 위면 모으는 곳으로, 덱·버림 안쪽이면 m이 버림 맨 위가 될 때까지 `drawOrRecycle`(이동 수 세지 않음). 안전 상한 52 × 26번 반복. 되돌리기 스택은 비운다(이긴 판).
- **되돌리기 코드**(동작 하나 = 정수 하나): `kind | from << 2 | to << 6 | count << 10 | flipped << 15`. kind 0 덱 넘김, 1 다시 뒤집기, 2 옮기기. `count` 1~13, `flipped`은 옮긴 뒤 출발 열 맨 위를 앞면으로 바꿨는지. 되돌리기: 0 → 버림 맨 위를 덱 맨 위로; 1 → 버림 = 덱을 뒤집은 순서, 덱 비움; 2 → (flipped면 출발 열 맨 위를 뒷면으로 먼저) `to` 맨 위 count장을 `from`으로. 스택 1000 넘으면 가장 오래된 것 버림.

`state`(SavedGame.state) JSON:
```json
{"stock":[12,40,…],"waste":[7,…],"found":[1,2,0,0],
 "cols":[[51,38,…],…7개],"down":[0,1,2,3,4,4,5],"moves":34,"undo":[2114,1,0,…]}
```
- `fromJson` 검사(하나라도 틀리면 null → 페이지가 `saves.delete` 후 새 판): 모두 정수 목록; `found` 4개 0~13; `cols` 7개; `down` 7개, `0 ≤ down[c] ≤ len`, 카드가 있으면 `down[c] < len`(맨 위는 늘 앞면); 덱·버림·열 카드 + 모으는 곳이 뜻하는 카드(무늬 s의 rank 1..found[s])가 **0~51을 정확히 한 번씩**; 각 열 앞면 묶음이 번갈아 색·하나씩 내려감; 이긴 판(found 모두 13)이면 null; `moves` 0..2³¹−1(아니면 0). `undo`는 모양이 틀리거나 **복사본에서 끝까지 되돌려 보니 안 맞으면 undo만 비움**(판은 살림), 1000개 넘으면 뒤쪽 1000개만.
- `SavedGame(game: solitaire, difficulty: null, elapsedMs, progress: SaveProgress(ProgressKind.cardsLeft, cardsLeft), state)`. 최악 크기 < 16KB 테스트.

#### B-3. 솔리테어 페이지 흐름 (`SolitairePage`)

```dart
class SolitairePage extends StatefulWidget {
  const SolitairePage({super.key, required this.launch, this.random});
}
```
- `NewGame` → `SolitaireEngine.deal(random)`, `GameClock()..start()`, 첫 프레임 뒤 저장. `ResumeGame` → `fromJson`(null이면 삭제 + 새 판), `GameClock(initialMs)..start()`(멈춤 시트 없이 바로 — 턴제, 스도쿠와 같음).
- 상태가 바뀐 동작마다 `setState` + `unawaited(_save())`. `_save`: `isOver`면 무시.
- 피드백: 카드 옮김 `place()`, 덱 넘김 `tap()`, 이김 `success()`. 자동 이동 대상이 없으면 아무것도 안 함.
- 이김(`isWon`): 즉시 `clock.pause()` + `setState(isOver = true)` + `saves.delete` + 결과를 들고 있다가 **600ms 뒤**(`Timer`, M3 지뢰 `_end/_finish`와 같은 꼴 — 위에 시트가 있으면 닫힌 뒤, 나가면 `dispose`에서 기록만) `finishGame(result: GameResult(game: solitaire, outcome: won, elapsedMs, moves: engine.moves), title: l.resultWon, headline: formatClock(elapsedMs), detail: (u) => l.solitaireResultDetail(formatNumber(moves), u.after.bestMs == null ? l.noRecord : formatClock(u.after.bestMs!)))`. '새 게임' → 바로 새 판(난이도 없음).
- 자동 정리 버튼: `engine.autoFinish()` → 카드가 250ms 동안 모으는 곳으로 날아감(`AnimatedPositioned`) → 위 이김 흐름(600ms 뒤 결과).
- `onNewGame(_)`: 옛 시계 dispose, 새 판·시계 시작, `isOver=false`, 끌기·타이머 취소, 저장.
- `GameScaffold(infoLeft: l.solitaireMoves(moves), hint: l.solitaireHint, tools: 도구 줄, board: Expanded(LayoutBuilder))`.
- 도구 줄: `ToolButton(되돌리기, onPressed: canUndo && !isOver ? _undo : null)` + `engine.canAutoFinish`일 때만 그 오른쪽에 `ToolButton(icon: Icons.done_all, label: l.solitaireAutoFinish)`(사이 42). 되돌리기 피드백 `tap()`, 저장.
- 키보드(`Focus(autofocus)`): Space·D 덱 넘김, Backspace·U·Ctrl/⌘+Z 되돌리기, A 자동 정리(가능할 때), Esc/P 멈춤 시트.

#### B-4. 솔리테어 화면 (Figma 14, 393 폭 `get_metadata`·픽셀)

| 부분 | 값 |
|---|---|
| 정보 줄 | 왼쪽 "이동 34"(기존 `infoLeft`), 오른쪽 시간 |
| 카드 | 393에서 46×66, 열 간격 6.33(피치 52.33), x 16.5. 일반식: `cardW = (W − 32) / (7 + 6 × 0.1377)`, `gap = cardW × 0.1377`, `cardH = cardW × 66/46`, 모서리 `cardW × 6/46`(393에서 6) |
| 윗줄 | 정보 줄 아래(y 140). 자리 0 덱, 1 버림, 2 비움, 3~6 모으는 곳(하트·스페이드·다이아몬드·클로버) |
| 열 | 윗줄 카드 아래 `cardH × 24/66`(393에서 24, y 230). 뒷면 간격 `cardH × 12/66`(12), 앞면 간격 `cardH × 24/66`(24) |
| 앞면 | 흰색 + 1px `border` #D9D9D9. 왼쪽 위(안쪽 5, 3) 숫자 Inter SemiBold `cardW × 13/46`, 오른쪽 위 작은 무늬 `cardW × 12/46` 상자(카드 오른쪽에서 5). **맨 위 카드(열 끝·버림·모으는 곳)만** 가운데 아래쪽(y + cardH × 30/66)에 큰 무늬 `cardW × 26/46`. 빨강 무늬 `cardRed` #E0524F, 검정 `ink`. 숫자 글자는 `TextScaler.noScaling` |
| 뒷면 | `ink` 채움 + 안쪽 4 띄운 모서리 `cardW × 4/46` 선 1px 새 색 `GameColors.cardBackLine` #474747(픽셀 확인) |
| 빈 모으는 곳 | `surface` #F5F5F5 채움, 가운데 그 무늬 `cardW × 20/46` 크기 `border` #D9D9D9 색 |
| 빈 덱(버림만 남음) | `surface` 채움 + 가운데 `Icons.refresh` `border` 색(탭 = 다시 뒤집기). 덱·버림 모두 비면 `surface`만 |
| 빈 열 | `surface` 채움(무늬 없음) — K를 놓는 자리 표시 |
| 되돌리기·안내 | 판(`Expanded`) 아래 도구 줄, 그 아래 `hint` "카드를 누르면 갈 수 있는 곳으로 옮겨요"(Figma: y 700·770 — 판이 남은 높이를 다 쓰므로 아래에 붙음) |

- **열 간격 줄이기**(열마다, A-6): 열 영역 높이 `T = 판 높이 − cardH − rowGap`. `avail = T − cardH`. `need = down × dDown + (up − 1) × dUp`. `need > avail`이면 먼저 `dDown = max(cardH × 4/66, (avail − (up−1) × dUp) / down)`, 그래도 넘치면 `dUp = max(2, (avail − down × dDown) / (up − 1))`. 393×852 Figma 상태는 줄지 않음.
- 판 = `RepaintBoundary(Stack)`: 빈 자리 그림 + 카드 52장 각각 `AnimatedPositioned(key: ValueKey(card), duration: 200ms, curve: easeOutCubic)`. z 순서는 덱 → 버림 → 모으는 곳 → 열(아래 카드부터) → 끄는 묶음(맨 위). `MediaQuery.disableAnimationsOf`면 `Duration.zero`. 덱 안의 카드는 맨 위 1장만 그리고 나머지는 같은 자리에 겹쳐 둔다(`Offstage` 아님 — 날아갈 때 출발점이 맞게).
- 테스트용 키: `Key('card-$id')`, `Key('pile-$n')`.

#### B-5. 솔리테어 입력

- 판 전체 `GestureDetector(behavior: opaque, onTapUp, onPanStart/Update/End/Cancel)` 하나. 카드마다 제스처를 달지 않는다. `SolitaireLayout`이 위치 → (더미, index)를 돌려준다: z 순서 위에서부터, 보이는 카드 사각형 안에 있는 첫 카드. 빈 자리 사각형도 대상.
- **탭**: 덱 자리 → `drawOrRecycle`; 버림 맨 위·열의 앞면 카드 → `tap(from, index)`; 그 밖(뒷면, 모으는 곳, 버림 아래, 빈 자리) → 무시.
- **끌기**: 시작점이 열의 앞면 카드·버림 맨 위·모으는 곳 맨 위일 때만. 손가락을 따라 그 묶음을 맨 위 층에 그린다(애니메이션 없이). 끝: 끄는 묶음 첫 카드의 **가운데 점**이 들어간 대상 영역 — 모으는 곳은 카드 사각형을 gap/2만큼 넓힌 것(한 장일 때만), 열은 `x ∈ [열 x − gap/2, 열 x + cardW + gap/2]`, `y ≥ 열 영역 위 − gap/2`(아래 끝까지). 놓을 수 있으면 `move`(제자리 스냅, 애니메이션 없음), 아니면 묶음이 원래 자리로 200ms 돌아감. 뒷면·덱에서 시작한 끌기는 무시. 멈춤·결과·새 게임에서 끌기 취소.
- 끝난 판(`isOver`)·자동 정리 중에는 모든 입력 무시.
- **화면 읽기**: 보이는 카드마다 `Semantics(button: 앞면, label: …, onTap: 탭 동작)`. 라벨: 앞면 `solitaireCard(rank, suit)`("하트 7" / "7 of hearts"), 뒷면 `solitaireFaceDown`. 자리: 덱 `solitaireStock(count)`(onTap 넘기기), 빈 덱 `solitaireRecycle`, 버림 `solitaireWaste`, 모으는 곳 `solitaireFoundation(suit, card)`/`solitaireFoundationEmpty(suit)`, 빈 열 `solitaireColumnEmpty(col)`. 판 `Semantics(container, label: solitaireBoard)`. 끌기의 대체는 탭 자동 이동(NOTE: 원하는 다른 대상으로 보내는 화면 읽기 동작은 v1 없음).

#### B-6. 오목 엔진

```dart
enum Stone { none, black, white }
enum OmokStatus { playing, blackWon, whiteWon, draw }
class OmokEngine {
  static const size = 15, cellCount = 225;   // 칸 i = row*15 + col
  OmokEngine();
  static OmokEngine? fromJson(Object? json);
  Map<String, Object?> toJson();
  Stone at(int i);
  List<int> get moves;          // 둔 순서. 짝수 번째(0,2,…) 흑 = 나
  int? get lastMove;
  Stone get toPlay;             // moves.length 짝수면 black
  OmokStatus get status;
  List<int> get winLine;        // 이긴 줄의 돌(5개 이상, 끝나기 전엔 빈 목록)
  bool get canUndoPair;         // playing && toPlay == black && moves.length >= 2
  bool play(int i);             // 지금 차례의 돌. 끝난 판·범위 밖·빈칸 아님이면 false
  bool undoPair();              // 마지막 두 수(컴퓨터 + 나) 빼기
}
```
- 승리: 방금 둔 돌에서 4방향(가로, 세로, ↘, ↗) 각각 양쪽으로 같은 돌을 세어 **5 이상**이면 그 돌의 승(장목 포함, 흑·백 같은 규칙, 금수 없음). `winLine` = 그 줄의 모든 같은 돌(여러 방향이면 첫 방향: 가로→세로→↘→↗).
- 무승부: 둔 뒤 225칸이 다 찼고 승자가 없으면 `draw`(225번째는 흑의 수).
- 끝난 판에서 `play`·`undoPair` false.

`state` JSON: `{"moves":[112,113,97,…]}`.
- `fromJson` 검사: 정수 0~224, 중복 없음, 길이 0~224; 그 수들로 만든 판에 5 이상 줄이 있으면 null(끝난 판 부활 방지 — 돌은 빠지지 않으므로 끝 판만 보면 됨); 길이 225면 null. 길이가 홀수면 컴퓨터 차례인 판(생각 중에 저장됨) → 페이지가 이어 하면 생각부터.
- `SavedGame(game: omok, difficulty: d, elapsedMs, progress: SaveProgress(ProgressKind.moves, moves.length), state)`. 최대 약 1KB. `save.difficulty == null`이면 normal.

#### B-7. 오목 AI (`omok_ai.dart`)

```dart
int chooseOmokMove(OmokEngine e, Difficulty d, Random random); // 백(컴퓨터) 차례에만 부름. 늘 빈칸 하나
int omokScore(OmokEngine e, int i, Stone me);                     // 테스트용 공개
```
- **후보**: 어떤 돌과도 가로·세로 거리(체비쇼프) ≤ 2인 빈칸. 판이 비었으면 가운데(112). 후보 순서 = 칸 번호 오름차순. 동점은 **칸 번호가 작은 쪽**(결정적).
- **한 방향 값**(빈칸 i에 돌 p를 놓았다고 보고): 양쪽으로 이어진 p 돌 수 `n`(i 포함), 양 끝 다음 칸이 판 안의 빈칸인 수 `open`(0~2).
  | n | open 2 | open 1 | open 0 |
  |---|---|---|---|
  | ≥5 | 1,000,000 | 1,000,000 | 1,000,000 |
  | 4 | 100,000 | 10,000 | 0 |
  | 3 | 5,000 | 300 | 0 |
  | 2 | 200 | 30 | 0 |
  | 1 | 10 | 2 | 0 |
- **칸 점수** `score(i) = 10 × Σ방향 값(백) + 9 × Σ방향 값(흑) + (7 − max(|r−7|, |c−7|))`. 공격(내 다섯 10M)이 막기(상대 다섯 9M)보다 크고, 상대 열린 넷 만들기 막기(900K)가 내 막힌 넷(100K)보다 크며, 내 열린 넷(1M)이 상대 열린 넷 막기(900K)보다 크다. 띈 모양(X X _ X X)은 '그 빈칸에 놓으면 이어진 5'로 막기 쪽에서 잡힌다.
- **보통**: 점수가 가장 큰 후보.
- **쉬움**: ① 내가 바로 다섯을 만들 수 있으면 그 수. ② 상대가 다음에 다섯을 만들 칸이 있으면 `random.nextBool()`이 true일 때만 막음. ③ 그 밖에는 점수 위 3개(후보가 적으면 그만큼) 중 `random.nextInt(k)`. 호출 순서 고정(재현).
- **어려움**: ① 내 다섯 → 그 수. ② 상대 다섯 위협 → 그 칸(여럿이면 점수 큰 것). ③ 점수 위 12개 후보 m마다: m에 백을 놓은 복사 판에서 흑의 최선 응수 점수 `opp(m) = max over 흑 후보 j of score_흑(j)`(흑 입장의 같은 식: 10 × 흑 + 9 × 백). `value(m) = 5 × score(m) − 4 × opp(m)`, 가장 큰 m. 무작위 없음.
- 엔진을 바꾸지 않는다(복사 판 또는 놓고-빼기). 모든 레벨이 늘 빈칸을 돌려준다.

#### B-8. 오목 페이지 흐름 (`OmokPage`)

```dart
class OmokPage extends StatefulWidget {
  const OmokPage({super.key, required this.launch, this.random, this.chooseMove = chooseOmokMove});
}
const omokThinkDelay = Duration(milliseconds: 350);
```
- `NewGame(d)` → `d ?? normal`, 빈 판, `GameClock()..start()`, 첫 프레임 뒤 저장. `ResumeGame` → `fromJson`(null이면 삭제 + 같은 난이도 새 판), `GameClock(initialMs)..start()`(멈춤 시트 없음), 컴퓨터 차례면 첫 프레임 뒤 생각 시작.
- 내 수(`_tapPoint(i)`): `isOver || thinking || toPlay != black`이면 무시. 두 번 눌러 두기(A-5)면 미리보기 처리. `play(i)` → `feedback.place()` → 끝났나 확인 → 아니면 `thinking = true`, `_thinkTimer = Timer(omokThinkDelay, _computerMove)`, `setState`, 저장.
- `_computerMove`: 문지기(A-2) → `i = chooseMove(engine, d, random)` → `play(i)` → `thinking = false` → `place()` → 끝 확인 → `setState` + 저장.
- `onPausedChanged(true)`: 생각 Timer 취소(`thinking` 표시는 그대로). `(false)`: `!isOver && toPlay == white`면 Timer 다시. `onNewGame`: Timer 취소, 새 판, 미리보기 지움.
- 끝(`status != playing`): 즉시 `clock.pause()` + `isOver` + Timer 취소 + 저장 삭제 + 피드백(이김 `success()`, 짐 `error()`, 비김 `tap()`) → 이긴 줄을 보여 주고 **600ms 뒤**(지뢰와 같은 꼴) `finishGame(result: GameResult(game: omok, difficulty: d, outcome: won|lost|draw, elapsedMs), title: resultWon|resultLost|resultDraw, headline: formatClock(elapsedMs), detail: (u) => l.recordWinsLosses(formatNumber(u.after.wins), formatNumber(u.after.losses)), showNewBest: false)`. '새 게임' → 05 시트(현재 난이도 미리 선택, 기존 동작).
- 되돌리기: `ToolButton(되돌리기, onPressed: canUndoPair && !thinking && !isOver ? _undo : null)` → `undoPair()`, `tap()`, 미리보기 지움, 저장.
- `GameScaffold(infoLeft: '', infoBar: OmokInfoBar(...), difficulty: d, hint: confirmMode ? l.omokHintConfirm : l.omokHint, onPausedChanged: _onPaused, …)`.
- 키보드: U·Backspace·Ctrl/⌘+Z 되돌리기, Esc/P 멈춤 시트(칸 커서 없음).

#### B-9. 공통 틀 고침

- `GameScaffold`: `final Widget? infoBar;` — 주면 정보 줄 안을 이 위젯으로 바꾼다(시간 글자 없음). 바깥 여백 `fromLTRB(16, 4, 16, 16)` → 393에서 알약 y 104~134, 판 y 150(Figma 15). `showInfo`·`infoLeading`과 함께 쓰지 않음(assert).
- `finishGame`: `bool showNewBest = true` — false면 `isNewBest`여도 알약 없음(기록은 그대로 넣음).
- `GameColors`: `cardBackLine = Color(0xFF474747)`, `omokStar = Color(0xFFBDBDBD)`(픽셀 확인).
- 기존 테스트 그대로 통과 + `infoBar` 테스트 1개, `showNewBest: false` 테스트 1개.

#### B-10. 오목 화면 (Figma 15, 393 폭 `get_metadata`·픽셀)

| 부분 | 값 |
|---|---|
| 정보 줄(`infoBar`) | 흑 원 14 `ink` + 6 + "나" 14 `ink` · 16 · 백 원 14(흰 채움 + 1.5 `ink` 선) + 6 + "컴퓨터 · 보통" 14 `sub`. 오른쪽 차례 알약: 최소 76×30, 모서리 15, 좌우 12. 내 차례 = `ink` 바탕 + 흰 글자 13 SemiBold "내 차례"; 컴퓨터 차례 = `surface` 바탕 + `sub` 글자 "생각 중"; 끝난 판은 알약 숨김. 알약 `Semantics(liveRegion: true)`. 왼쪽 묶음은 `Flexible` + 말줄임, 알약은 `FittedBox(scaleDown)` |
| 판 | y 150, x 16.5, 360×360, `surface` #F5F5F5, 모서리 12. 줄 15개씩 1px `border` #D9D9D9, 첫 줄 판 안쪽 11.5, 간격 24 (`pitch = side / 15`, `inset = pitch × 11.5/24`) |
| 화점 | (3,3)(3,11)(7,7)(11,3)(11,11) 지름 `pitch × 5/24` `omokStar` |
| 돌 | 지름 `pitch × 20/24`. 흑 `ink`, 백 흰 채움 + `ink` 1.5 선 |
| 마지막 수 | 그 돌 가운데 지름 `pitch × 6/24` `red` 점. 끝나면 이긴 줄 돌 모두에 같은 빨간 점 |
| 미리보기(두 번 눌러 두기) | 흑 돌 40% 불투명 |
| 되돌리기 | 판 아래 38, 가운데 `ToolButton` |
| 안내 | `hint` "다섯 개를 먼저 한 줄로 이으면 이겨요"(Figma 15 문구) |

- 배치: `board`에 `Flexible(LayoutBuilder)`. `side = min(max(W − 32, min(360, W − 8)), H − toolH − 38)`(393 → 361, 375 → 360, 320 → 312), 가운데 정렬·위 정렬. `pitch = side / 15`, `confirmMode = pitch < 24`.
- 그리기: `RepaintBoundary(CustomPaint(OmokBoardPainter))` 하나(점 위젯 225개 만들지 않음). 위치 → 칸: `col = ((x − inset) / pitch).round()`, `row` 같은 식, 0~14로 자름, 판 사각형 밖이면 무시(칸 하나 = 한 변 pitch인 사각형 전체가 터치 영역).
- 화면 읽기: 판 위에 투명 `Semantics` 225개(각 pitch 사각형, `label: omokPointLabel(row, col, 내용)`, 빈칸이고 내 차례면 `onTap`). 내용 `omokPointEmpty`/`omokPointBlack`/`omokPointWhite`, 마지막 수는 `omokPointLast(content)`. 판 `Semantics(container, label: omokBoard)`. 이렇게 하면 두 번 눌러 두기와 상관없이 화면 읽기는 한 번에 둔다.

#### B-11. l10n (새 키, en/ko 모두)

| 키 | ko | en |
|---|---|---|
| `solitaireMoves(count)` | 이동 {count} | Moves {count} |
| `solitaireHint` | 카드를 누르면 갈 수 있는 곳으로 옮겨요 | Tap a card to move it where it can go |
| `solitaireAutoFinish` | 자동 정리 | Auto finish |
| `solitaireBoard` | 카드 판 | Card table |
| `solitaireStock(count)` | 덱, {count}장 | Stock, {count, plural, =1{1 card} other{{count} cards}} |
| `solitaireRecycle` | 덱 다시 뒤집기 | Turn the stock over |
| `solitaireWaste` | 넘긴 카드 | Waste |
| `solitaireFoundation(suit, card)` | {suit} 모으는 곳, {card} | {suit} pile, {card} |
| `solitaireFoundationEmpty(suit)` | {suit} 모으는 곳, 비어 있음 | {suit} pile, empty |
| `solitaireColumnEmpty(col)` | {col}열, 비어 있음 | Column {col}, empty |
| `solitaireFaceDown` | 뒷면 카드 | Face-down card |
| `solitaireCard(rank, suit)` | {suit} {rank} | {rank} of {suit} |
| `suitHeart/Spade/Diamond/Club` | 하트 / 스페이드 / 다이아몬드 / 클로버 | hearts / spades / diamonds / clubs |
| `rankAce/Jack/Queen/King` | 에이스 / 잭 / 퀸 / 킹 | Ace / Jack / Queen / King |
| `solitaireResultDetail(moves, best)` | 이동 {moves} · 가장 빠른 {best} | Moves {moves} · Fastest {best} |
| `omokMe` | 나 | You |
| `omokComputer(level)` | 컴퓨터 · {level} | Computer · {level} |
| `omokYourTurn` | 내 차례 | Your turn |
| `omokThinking` | 생각 중 | Thinking |
| `omokHint` | 다섯 개를 먼저 한 줄로 이으면 이겨요 | Get five in a row first to win |
| `omokHintConfirm` | 한 번 더 누르면 돌을 놓아요 | Tap again to place |
| `omokBoard` | 오목 판 | Omok board |
| `omokPointLabel(row, col, content)` | {row}행 {col}열, {content} | Row {row}, column {col}, {content} |
| `omokPointEmpty / Black / White` | 빈칸 / 흑돌 / 백돌 | empty / black stone / white stone |
| `omokPointLast(content)` | {content}, 마지막 수 | {content}, last move |

`count, col, row`는 int, 나머지는 String. 숫자 카드 rank는 "2"~"10" 그대로, 1·11·12·13은 rank 키. 바꾸는 키: `omokHintHard` en → "The computer looks two moves ahead"(A-14). 재사용: `resultWon/Lost/Draw`, `toolUndo`, `recordWinsLosses`, `progressCardsLeft`, `progressMoves`, `noRecord`. 규칙 글(`solitaireRule1~3`, `omokRule1~3`)은 그대로(이미 맞음).

### C. 테스트 목록 (M4 완료 기준)

- `test/solitaire_engine_test.dart`: 나누기(열 c에 c+1장·맨 위만 앞면·덱 24장·52장 한 번씩, 같은 seed 같은 배치, seed 고정 기대값 1개); 덱 넘김·다시 뒤집기 순서(두 바퀴째 같은 순서)·둘 다 비면 false; 모으는 곳 규칙(A만 빈 곳, 무늬·순서, 묶음은 안 됨); 열 규칙(색 번갈아·하나 낮게, 빈 열은 K 묶음만); 묶음 옮기기(중간 앞면 카드부터), 자동 뒤집기 + 되돌리면 다시 뒷면; 버림→열·모으는 곳; 모으는 곳→열(끌기); 같은 더미·뒷면·덱에서 옮기기 false; 탭 우선순위 4단계 각각(모으는 곳 먼저, 왼쪽 열 먼저, 빈 열은 마지막, 0번 K는 빈 열로 안 감, 대상 없으면 null); 이동 수(+1, undo는 그대로, autoFinish는 놓은 장수); 되돌리기 각 종류 왕복으로 처음 상태와 같음, 1000 상한; 이김 판정 + 이후 입력 false; `canAutoFinish` 조건(덱에 카드 있어도 true, 뒷면 하나면 false), `autoFinish`가 무작위 '뒷면 없는' 판 200개에서 늘 이김(A-9).
- 직렬화: 왕복(undo 포함); 손상 각각 null — 카드 중복·빠짐, 53, found 14, cols 6개, down > len, 맨 위 뒷면, 앞면 묶음 규칙 깨짐, 이긴 판, state가 배열; undo만 깨지거나 되돌려 보니 안 맞으면 판은 살고 undo 빔; 최악(1000 undo) < 16KB.
- `test/solitaire_page_test.dart`(`Random(seed)` 주입 + 저장 주입 배치): 정보 줄 "이동 N"; 덱 탭 → 버림 + 이동 +1; 빈 덱 탭 → 다시 뒤집기; 카드 탭 → 자동 이동(모으는 곳/열) + 저장(progress cardsLeft); 대상 없는 탭 → 그대로; 끌어서 놓기(맞는 열·틀린 곳이면 제자리); 되돌리기 켜짐/꺼짐; 자동 정리 버튼 보임/숨김 → 누르면 600ms 뒤 "이겼어요" + 기록 wins·bestMs·fewestMoves + 저장 삭제; 결과 '새 게임' → 새 판(05 시트 없음); 뒤로 → 저장 → 홈 카드 "· 남은 카드 N장"; Resume 복원·손상 저장; 끝난 판 저장 부활 없음; 결과 지연 중 뒤로 → 기록만.
- `test/omok_engine_test.dart`: 승리 가로·세로·↘·↗ 각각(판 가장자리 포함), 여섯 이상도 승리, 넷은 아님, 막힌 다섯도 승리, 백도 같은 규칙; `winLine`; 무승부(225칸 채운 판); 차례 번갈아; 빈칸 아님·범위 밖·끝난 판 false; `undoPair` 두 수 빼기·조건; 직렬화 왕복, 손상 null(중복·225 이상·음수·다섯 있는 판·꽉 찬 판·배열 아님), 홀수 길이 허용.
- `test/omok_ai_test.dart`: 세 난이도 × 여러 판: 바로 다섯 만들기(가로·대각·띈 모양 X X _ X X); 보통·어려움은 상대 넷(열린·막힌·띈) 막기, 어려움은 상대 열린 셋 막기 또는 자기 열린 넷 만들기; 쉬움은 같은 seed 같은 수, seed 여럿이면 다섯 막기를 할 때도 안 할 때도 있음; 늘 빈칸; 같은 판 같은 수(결정적); 판이 거의 찬 판에서도 빈칸 하나 찾음; **시간: 어려움 무작위 중반 판 50개(돌 40~120개) 한 수 평균 < 20ms, 최대 < 100ms**(테스트 VM 기준, 느린 CI 여유).
- `test/omok_page_test.dart`(`chooseMove`·`Random` 주입): 탭 → 흑 놓임 + 알약 "생각 중" → 350ms 뒤 백 + 빨간 점 이동 + "내 차례"; 생각 중 탭 무시; 생각 중 ‖ → 몇 초 pump해도 백 안 둠 → 계속하기 → 둠; ? 시트도 같음; 생각 중 앱 숨김 → 저장(홀수 수) → Resume하면 생각부터; 되돌리기 한 쌍·생각 중 꺼짐; 이김 → 600ms 뒤 "이겼어요" + `recordWinsLosses` detail + '최고 기록' 알약 없음 + wins 1; 짐(컴퓨터 다섯) → "졌어요" + losses; 비김(저장 주입 224수) → "비겼어요" + draws; 결과 '새 게임' → 05; 정보 줄 "컴퓨터 · 보통"·시간 글자 없음; 320 폭: 두 번 눌러 두기(첫 탭 미리보기, 다른 점 탭 옮김, 같은 점 다시 탭 둠, 안내 글 바뀜), 393 폭: 한 번 탭; 시맨틱 onTap으로 두기; 뒤로 → 저장 → 홈 카드 "· N수"; Resume·손상 저장; 끝난 판 저장 부활 없음.
- 접근성·크기: 두 게임 393×852 / 375×667 / 320×568 × 글자 1.0·1.3·2.0 × en/ko 넘침 없음; 솔리테어 19장 열(저장 주입: 뒷면 6 + K~A)이 판 안에 들어감(마지막 카드 아래 끝 ≤ 판 아래 끝); 오목 줄 간격 393 ≥ 24, 375 = 24(판 360), 320 < 24 → confirmMode(글자 1.0 기준).
- 고칠 기존 테스트: `home_test` enabled 목록 → 6개 모두, `registry_test`(두 게임 enabled + 페이지 형), `game_scaffold_test`(`infoBar`), `result_dialog_test`(`showNewBest`), `source_rules_test`(B-1, A-11), `l10n_test` 그대로.
- 통합 테스트(Linux, xvfb): `integration_test/solitaire_flow_test.dart`(홈 → 솔리테어 → 덱 탭 2번 → 뒤로 → 앱 다시 띄움 → 이어 하기 카드 "남은 카드 52장" → 눌러 같은 이동 수), `integration_test/omok_flow_test.dart`(홈 → 오목 → 05 쉬움 → 가운데 탭 → 컴퓨터 응수 기다림 → 뒤로 → 다시 띄움 → 이어 하기 "2수" → 같은 돌).

### D. 검정 스레드에 넘기는 메모

- 솔리테어 엔진은 계획만 보고 따로 짠 기준 엔진과 무작위 수천 판 대조(탭·끌기·덱·되돌리기), 52장 보존 불변식(모든 동작 뒤 0~51 한 번씩), 되돌리기 끝까지 = 처음 배치.
- 오목 AI: 결정성, 늘 빈칸, 시간 상한, 다섯 막기·만들기. 생각 Timer가 시트·숨김·뒤로·새 게임·dispose에서 멈추는지, 끝난 뒤 컴퓨터가 두지 않는지.
- `fromJson` 형 검사 안·끝난 판 부활 없음(솔리테어 이긴 판, 오목 다섯·꽉 찬 판).
- 결과 지연 600ms × 생명주기·멈춤 시트·뒤로(M3 FIXED와 같은 겹침이 없는지).
- 작은 화면: 19장 열, 오목 320 두 번 눌러 두기. 상표(A-13), 무늬 글자 없음(A-11).

## M4.5 계획 확인 결과 (계획 확인 스레드)

2026-12-22. 사용자 요청(가로로 넘기는 전체 화면 홈 + 가운데 START)과 승인된 Figma `01 홈 v2`(8:2·8:35·8:71·8:120·8:150·8:181, 메모 8:225)의 `get_metadata`·화면 픽셀을, main의 `screens/home_page.dart`·`app.dart`·`core/app_scope.dart`·`core/save_store.dart`·`games/registry.dart`·`widgets/difficulty_sheet.dart`·`widgets/game_icons.dart`, 그리고 홈을 거치는 테스트(`home_test`·`a11y_test`·`l10n_test`·`audit_matrix_test`·게임별 `*_page_test`·`m3/m4_audit_page_test`·`game_scaffold_test`·`integration_test/*`)에 대조했다.
아래 결정이 M4.5 개발의 기준이다. 본문과 다르면 이 절을 따른다(본문 1·2·4장과 M0 B-11·B-14의 옛 홈 글은 그 자리에서 고쳤다).

### A. 찾은 문제와 위험 (먼저 읽기)

1. **홈을 거치는 테스트가 많다.** `ValueKey('continue-card')`·`ValueKey('game-<id>')`·`find.text('이어 하기')`를 쓰는 곳이 test 13개·integration 7개 파일(약 70곳)이다. 이 키들은 없어진다 → 테스트 도우미 두 개(B-10)로 한 번에 바꾸고, 각 테스트의 뜻(이어 하기 = 저장된 판으로 들어감, 새 판 = 05 시트 거침)은 그대로 지킨다. 테스트를 지우지 말고 바꾼다.
2. **`PageView`는 보이는 페이지만 만든다.** 다른 페이지의 START는 `find`로 못 찾는다(그리고 `allowImplicitScrolling`이면 옆 페이지 하나가 더 만들어져 `findsOneWidget`이 '이름 6개 모두 보임' 같은 검사에 맞지 않는다) → 테스트는 페이지를 옮긴 뒤 찾는다(B-10 `showHomeGame`).
3. **처음 페이지는 한 번만 정한다.** `latest()`를 `build`마다 다시 보면, 게임에서 돌아올 때(저장 시각이 바뀜) 페이지가 튄다. `PageController`는 홈 `State`가 처음 `didChangeDependencies`에서 한 번 만든다. 게임에서 돌아오면 사용자가 START를 누른 그 페이지 그대로.
4. **마우스 끌기.** Flutter 기본 `ScrollBehavior`는 데스크톱(Linux)에서 마우스 끌기로 넘기지 않는다 → `PageView`에만 `ScrollConfiguration.of(context).copyWith(dragDevices: {touch, mouse, trackpad, stylus})`. (통합 테스트의 `tester.drag`는 터치라 상관없음.)
5. **화면 읽기 알림 API.** `SemanticsService.announce`는 Flutter 3.50에서 사용 중단(쓰면 `flutter analyze` 실패) → `SemanticsService.sendAnnouncement(View.of(context), 글, Directionality.of(context))`만 쓴다(B-8).
6. **START 두 번 누르기.** 빠르게 두 번 누르면 게임 화면이 두 번 열리거나 05 시트가 두 개 뜰 수 있다(옛 목록에도 있던 틈) → `_starting` 문지기(B-5).
7. **작은 화면·큰 글자.** 393×852에서 Figma 세로 배치는 꽉 차지 않지만, 320×568 + 글자 2배에서는 이름(34×2)·설명·START·이어서 줄이 넘친다 → 간격은 늘어나는 칸(Spacer)으로, 그래도 모자라면 **페이지 안 세로 스크롤**(B-3). 가로 넘기기와 축이 달라 겹치지 않는다.
8. **상표.** 그림은 우리 것만: 블록은 우리 조각 '플러스 +'(9종 중 하나), 먹색 한 가지 + 쌓인 칸 `blockLanded`. 합치기 그림은 2·4·16·128(‘2048’ 글자·노랑 계열 없음). 카드는 흰 바탕 + 무늬 `SuitPainter`(무늬 글자 금지 그대로). 'START'는 일반 영어 낱말.
9. **꺼진 게임**(테스트의 가짜 목록에만 있음)은 페이지를 만들지 않고, 그 저장은 처음 페이지 고르기에 쓰지 않는다(`latest(enabled)` 그대로).

### B. 결정 사항

#### B-1. 파일

```
lib/src/core/home_memory.dart     # HomeMemory: 마지막으로 본 홈 페이지(키 `home`)
lib/src/screens/home_page.dart    # 새 HomePage(StatefulWidget): 위 막대 + PageView + 점. startGame()
lib/src/screens/home_art.dart     # HomeArt(id, size) + 게임 6개 그림 CustomPainter
```
- `AppScope`에 `final HomeMemory home;` 추가(`_GameAppState`가 `HomeMemory(widget.storage)`로 만듦, `updateShouldNotify`에도 추가). `AppScope(`를 직접 만드는 곳은 `app.dart` 하나뿐(확인함).
- `registry.dart`·게임 페이지·`GameInfo`는 바꾸지 않는다. 그림은 `GameId`로 고른다(가짜 게임도 진짜 id를 쓰므로 그대로 그려짐).
- 지우는 것: `_ContinueCard`, `_GameRow`, `startFromList`(→ `startGame`), `_Header`의 `Make play easy`. 쓰는 곳이 없어지는 `GameText.logo`·`tagline`·`listName`·`cardTitle`·`cardSmall`·`cardProgress`와 `GameColors.whiteSoft`는 지운다(남는 곳이 있으면 둔다 — `GameText.section`은 설정 화면이 씀).

#### B-2. `HomeMemory` (키 `home`)

```dart
class HomeMemory {
  HomeMemory(GameStorage storage);            // 만들 때 한 번 읽음(동기)
  static const key = 'home', version = 1;
  GameId? get lastViewed;                     // 없거나 형식 오류·모르는 id면 null
  Future<void> setLastViewed(GameId id);      // 같은 값이면 쓰지 않음
}
```
- 값: `{"v":1,"page":"blocks"}`(번호가 아니라 `GameId.name` — 게임 순서가 바뀌어도 안전). `v`가 1이 아니거나 JSON이 아니면 무시(지우지 않아도 됨, 다음 쓰기가 덮음). 쓰기 실패는 `GameStorage`가 삼킴.
- `RecordsStore.clearAll`은 이 키를 건드리지 않는다(기록이 아님).
- `ChangeNotifier` 아님(화면이 듣지 않는다).

#### B-3. 화면 구조와 크기 (Figma 01 홈 v2, 393×852 `get_metadata`·픽셀)

```
Scaffold(white) → SafeArea → Focus(autofocus, onKeyEvent) → Column[
  _TopBar,                                  // 넘겨도 고정
  Expanded(PageView.builder(...)),          // 페이지 = _GamePage
  _PageDots,                                // 넘겨도 고정
]
```
| 부분 | 값 |
|---|---|
| 위 막대 | 높이 48, SafeArea 위에서 4 아래(393×852에서 로고 글자 y 60 ≈ 상태 막대 47 + 13). 왼쪽 여백 24 |
| 작은 로고 | "GAME" 새 `GameText.logoSmall`: Inter Bold 22, `height: 27/22`, 자간 −0.66(−3%), `ink`. 아래 1 띄우고 밑줄 2.5 `ink`, 폭 = 글자 폭(`IntrinsicWidth`, 지금과 같은 방식). 393에서 글자 65×27(Figma). `Semantics(header: true)`. 글자 크기 확대에 맞춰 커져도 됨(막대 높이는 최소 48, 글자가 크면 늘어남) |
| 기록과 설정 | 오른쪽, 24 아이콘 `LineIcon.settings`(지금 것), 아이콘 x 345 → 48 터치 상자를 오른쪽 여백 12로(아이콘 가운데 357). `tooltip: l.settingsTitle`(테스트가 `byTooltip('기록과 설정')`로 찾음 — 그대로) |
| 그림 | 정사각형 한 변 `side = min(220, W − 96, bodyH × 0.34)` (393×852 → 220, 가운데 정렬). `HomeArt`(B-6) |
| 이름 | Figma 글자 상자 높이 41 → 새 `GameText.homeName`: Inter Bold 34, `height: 41/34`, `ink`, 가운데, `maxLines: 2`. 그림 아래 48 |
| 설명 | `game.tagline(l)`, 새 `GameText.homeTagline`: 15, `height: 18/15`, `sub`, 가운데, `maxLines: 2`. 이름 아래 13 |
| 기록 요약 | `game.homeSummary(l, records.of(id))`, `GameText.small`(13 `sub`) + `tabular`, 가운데, `maxLines: 1` + 말줄임. 설명 아래 12. **비어 있어도 자리(한 줄 높이)를 남긴다** — 페이지마다 START 높이가 같게 |
| START | 200×60(최소), 모서리 30, `ink` 채움, 글자 "START" 새 `GameText.homeStart`: Inter Bold 18, 자간 1.8, 흰색. 요약 아래 72(가변). 폭은 `min(200, W − 48)`, 글자가 커지면 높이만 늘어남(`ConstrainedBox(minHeight: 60)` + 세로 안쪽 여백 16). 눌림 `InkWell` 물결(흰 12%) |
| 이어서 줄 | START 아래 16. `GameText.small` + `tabular`, 가운데, `maxLines: 2`. 저장이 없으면 **자리 없이** 숨김(아래 가변 간격이 흡수) |
| 점 | 아래 고정, 세로 가운데 y 793(393×852): 막대 위 가변 간격 아래, SafeArea 아래 위로 22. 지금 페이지 18×6 `ink`, 나머지 6×6 `border` #D9D9D9, 모두 모서리 3, 사이 8(Figma x 152.5부터 14 간격). 폭 변화 `AnimatedContainer` 250ms `easeOutCubic`(`disableAnimations`면 0). 게임이 1개 이하면 점 줄 없음 |

- **세로 배치**(`_GamePage`): `LayoutBuilder` → `SingleChildScrollView(physics: ClampingScrollPhysics)` → `ConstrainedBox(minHeight: 높이)` → `IntrinsicHeight` → `Column`:
  `Spacer(flex: 82)` · 그림 · `SizedBox(48)` · 이름 · `SizedBox(13)` · 설명 · `SizedBox(12)` · 요약 · `SizedBox(24)` + `Spacer(flex: 48)` · START · (이어서 줄이 있으면 `SizedBox(16)` + 줄) · `SizedBox(16)` + `Spacer(flex: 70)`.
  393×852(SafeArea 47/34)에서 각 위치가 Figma와 ±4 이내여야 한다(그림 y 172, 이름 440, START 612, 점 790 — 위젯 테스트로 `getRect` 확인, C). 공간이 모자라면 Spacer가 0이 되고 그다음 세로 스크롤.
- 페이지 좌우 여백 24(글자 줄의 최대 폭 = W − 48).
- `bodyH` = `PageView`가 받은 높이(LayoutBuilder).

#### B-4. `PageView`와 넘기기

- `PageView.builder(key: ValueKey('home-pager'), controller: _controller, itemCount: games.length, allowImplicitScrolling: true, onPageChanged: _onPageChanged, itemBuilder: (_, i) => _GamePage(key: ValueKey('home-page-${games[i].id.name}'), game: games[i], index: i, total: n))`. 직접 만든 가로 끌기 대신 `PageView`를 쓴다(손가락 속도로 넘김·접근성 스크롤 동작·키보드 `animateToPage`가 다 들어 있음).
- 끝에서 넘기면 멈춘다(마지막 → 처음으로 돌아가는 무한 넘기기 없음 — 점 6개의 뜻이 분명하게). `physics`는 기본(플랫폼 튕김).
- `_onPageChanged(i)`: `setState(_page = i)`(점), `unawaited(scope.home.setLastViewed(games[i].id))`, 화면 읽기 알림(B-8). 피드백(진동)은 하지 않는다.
- **처음 페이지** `_initialPage()`(A-3, 한 번): ① `saves.latest(enabled ids)`가 있으면 그 게임의 번호 ② 없으면 `home.lastViewed`가 켜진 게임이면 그 번호 ③ 없으면 0. START를 누른 게임은 이미 그 페이지가 `lastViewed`라 "마지막으로 한 게임"이 된다(저장이 끝난 판으로 지워져도).
- 게임이 0개면 `PageView`·점 없이 가운데에 `l.homeEmpty`(지금 키, M0 동작 유지). 위 막대는 보인다.
- `_controller`는 `dispose`에서 정리.

#### B-5. START 동작 (`startGame`)

```dart
/// 홈 START: 저장이 있으면 이어 하기, 난이도 게임이면 05 시트, 아니면 새 판.
Future<void> startGame(BuildContext context, GameInfo game);   // 지금 startFromList 내용 그대로 + 이름만 바꿈
Future<void> openGame(BuildContext context, GameInfo game, GameLaunch launch); // 그대로
```
- 순서(지금과 같음): `feedback.tap()` → `saves.load(id)`가 있으면 `ResumeGame(save)`(시트 없음) → 난이도 없으면 `NewGame()` → 있으면 `showDifficultySheet(initial: records.of(id).last ?? normal)` → 고르면 `NewGame(d)`, 닫으면 아무것도 안 함.
- 이어 하기의 '새 판'은 홈에 두지 않는다(Figma 메모): 게임 안 ‖ → 04 '새 게임'.
- 문지기: `_GamePage`(또는 홈 State)의 `bool _starting` — START 누름에서 true, `startGame`의 Future가 끝나면(게임 화면에서 돌아옴·시트 닫힘) false. true인 동안 START·Enter 무시.
- 키: START `ValueKey('home-start-${id.name}')`, 이어서 줄 `ValueKey('home-resume-${id.name}')`.

#### B-6. 그림 (`home_art.dart`)

`HomeArt({required GameId id, required double size})` = `ExcludeSemantics(RepaintBoundary(CustomPaint(size: Size.square(size), painter: _painterOf(id))))`. 모든 그림은 **220×220 좌표**로 그리고 `canvas.scale(size / 220)`. 글자는 `TextPainter`(Inter, `TextScaler.noScaling`). 색은 `GameColors`만. `shouldRepaint`는 id가 다를 때만. 좌표는 그림 상자 왼쪽 위 기준(Figma 상자 x 86.5, y 172).

| 게임 | 그림 (Figma 노드 값) |
|---|---|
| 스도쿠 8:2 | 220 상자 흰 채움 + `ink` 2 테두리, 모서리 8. 안 줄 `ink` 1.5: 세로 x 72.6·145.9, 가로 y 72.6·145.9. 숫자 Inter Regular 38 `ink`, 칸 가운데: (0,0)5 (0,2)3 (2,0)9 (2,2)1, 가운데 (1,1) 7은 `blue` |
| 블록 내리기 8:35 | 칸 32×32, 모서리 5. 먹색 '플러스' 5칸: (94,12)(58,48)(94,48)(130,48)(94,84). `blockLanded` 칸: y 150에 x 22·58·130·166, y 186에 x 22·58·94·130·166 |
| 지뢰 찾기 8:71 | 4×4 칸 50×50, 간격 6(피치 56), 시작 (1,0), 모서리 6. 닫힌 칸 `surface2` 채움(테두리 없음); 열린 칸 흰 채움 + `divider` 1 테두리. 배치(행마다, C=닫힘, F=깃발 닫힘, 숫자=열림, _=빈 열림): `C C 1 _` / `C 2 1 _` / `1 F 1 _` / `1 1 1 _`. 숫자 Inter SemiBold 22 `ink`. 깃발은 기존 `FlagPainter`를 28×28로 칸 가운데 |
| 숫자 합치기 8:120 | 타일 100×100, 모서리 12, 자리 (4,0)=2, (116,0)=4, (4,112)=16, (116,112)=128. 바탕 `GameColors.mergeTile(v)`, 2는 `divider` 1 테두리, 글자 `mergeTileText(v)` Inter Bold 38(128은 32) |
| 솔리테어 8:150 | 카드 96×136, 모서리 8, 흰 채움 + `border` 1. 그리는 순서: K(가운데 (63,126.9), −14° 회전, 검정 스페이드), A(왼쪽 위 (62,40), 회전 없음, 빨강 `cardRed` 하트), 7(가운데 (187,126.9), +14°, 스페이드). 카드 안: 숫자 Inter SemiBold 24 (10,6), 큰 무늬 36×36 (30,54). 무늬는 `solitaire_board.dart`의 `SuitPainter` 재사용 |
| 오목 8:181 | 220 상자 `surface` 채움, 모서리 12. 줄 7×7 `border` 1, 첫 줄 19.5, 간격 30(끝 199.5). 돌 지름 26, 교차점 (열,행): 흑 `ink` (2,2)(3,3)(4,4); 백(흰 채움 + `ink` 1.5 선) (4,2)(2,3)(5,5). (5,5) 백 돌 가운데 지름 8 `red` 점(마지막 수) |

#### B-7. 페이지 글과 이어서 줄

- 이어서 줄 = `[l.homeResume, if (게임에 난이도 있고 save.difficulty != null) difficultyLabel(l, d), formatClock(save.elapsedMs), if (progress != null) progressLabel(l, progress)].join(dotSeparator)`. 예: "이어서 해요 · 보통 · 12:34 · 47칸 남음", 블록 "이어서 해요 · 03:10 · 8,420점", en "Continue · Normal · 12:34 · 47 cells left". Figma 예시("이어서 해요 · 보통 · 12:34")에 옛 이어 하기 카드의 진행 글을 뒤에 붙인다(옛 카드가 주던 정보를 잃지 않게 — 결정). `progressLabel`은 지금 함수 그대로.
- 각 페이지는 `ListenableBuilder(listenable: Listenable.merge([saves, records]))`로 자기 게임의 `saves.load(id)`·`records.of(id)`만 읽는다(게임에서 돌아오면 줄이 생기거나 사라지고 요약이 바뀜). 끝난 판(저장 삭제)이면 줄이 사라진다.
- 기록 요약은 `GameInfo.homeSummary` 그대로(Figma: "최고 04:12", "최고 12,480", "최고 01:36", "최고 8,420", "이긴 판 7", "이긴 판 3").

#### B-8. 접근성·키보드

- **화면 읽기 구조**: 각 `_GamePage` = `Semantics(container: true, explicitChildNodes: true, label: l.homePageSemantics(i + 1, n), customSemanticsActions: {다음 게임: …, 이전 게임: …})` (첫 페이지는 '이전' 없음, 마지막은 '다음' 없음; 동작은 `animateToPage`). 그 안에서 이름은 `Semantics(header: true)`, 설명·요약은 글자 그대로, 그림은 `ExcludeSemantics`.
- **START**: `Semantics(button: true, label: 저장 있으면 l.continueSemantics(nameWithDifficulty(...)) 아니면 l.homeStartSemantics(이름), excludeSemantics: true, onTap: 같은 동작)` — 글자 "START"만 읽히지 않게. 이어서 줄은 따로 글자로 읽힌다.
- **넘긴 뒤 알림**: `_onPageChanged`에서 `MediaQuery.accessibleNavigationOf(context)`가 true일 때만 `SemanticsService.sendAnnouncement(View.of(context), '${이름}, ${l.homePageSemantics(i + 1, n)}', Directionality.of(context))`. (A-5. 화면 읽기가 꺼져 있으면 채널을 부르지 않는다.)
- `PageView`의 `allowImplicitScrolling: true` → VoiceOver/TalkBack이 마지막 요소 다음에 옆 페이지로 넘어갈 수 있고 세 손가락/두 손가락 넘기기도 된다.
- 점은 `ExcludeSemantics`(뜻은 페이지 라벨이 줌). 점 줄을 눌러 옮기기는 없음(6px — 터치 영역 규칙 때문에 장식만).
- **키보드**(`Focus(autofocus: true)`, 홈 경로가 맨 위일 때만 포커스): → / ← = 다음/이전 페이지(`animateToPage`, 250ms `easeOutCubic`, `disableAnimations`면 `jumpToPage`), Enter·NumpadEnter·Space = 지금 페이지 START(문지기 B-5). 끝에서는 아무것도 안 함. 처리한 키만 `KeyEventResult.handled`.
- 터치 영역: START ≥ 200×60, 설정 48×48.

#### B-9. l10n (en/ko 모두)

| 키 | ko | en | 비고 |
|---|---|---|---|
| `homeStart` | START | START | Figma: 두 언어 모두 영어 'START' |
| `homeResume` | 이어서 해요 | Continue | 이어서 줄 맨 앞 |
| `homeStartSemantics(game)` | {game} 시작 | Start {game} | START 버튼 라벨(저장 없음) |
| `homePageSemantics(index, total)` | {total}개 중 {index}번째 게임 | Game {index} of {total} | 정수 placeholder |
| `homeNextGame` | 다음 게임 | Next game | 화면 읽기 동작 |
| `homePrevGame` | 이전 게임 | Previous game | 화면 읽기 동작 |

- 그대로 쓰는 키: `appTitle`, `settingsTitle`, `homeEmpty`, `continueSemantics`(저장 있을 때 START 라벨 "스도쿠 · 보통 이어 하기"), `progress*`, `summary*`, 난이도 이름.
- 지우는 키(쓰는 곳이 없어짐): `tagline`("Make play easy"), `gamesSection`("게임"), `continueLabel`("이어 하기"). 지운 뒤 `flutter gen-l10n`으로 생성 파일 갱신.

#### B-10. 테스트 도우미 (`test/support/harness.dart`)

```dart
/// 홈 PageView를 [id] 게임 페이지로 옮긴다(jumpToPage + pumpAndSettle).
Future<void> showHomeGame(WidgetTester tester, GameId id);
/// 그 페이지의 START를 누른다(showHomeGame + tap(home-start-<id>) + pumpAndSettle).
Future<void> tapHomeStart(WidgetTester tester, GameId id);
```
- 바꾸는 법: `tap(find.byKey(ValueKey('continue-card')))` → `tapHomeStart(tester, <그 게임>)`(앱을 다시 띄운 직후면 그 게임이 이미 처음 페이지라는 것도 같이 확인); `tap(find.byKey(ValueKey('game-<id>')))` → `tapHomeStart(tester, id)`; `find.text('이어 하기')` → `find.byKey(ValueKey('home-resume-<id>'))` 또는 `find.textContaining('이어서 해요')`; 진행 글 검사(`textContaining('남은 카드 52장')` 등)는 이어서 줄에 그대로 있으므로 유지.
- 통합 테스트(`integration_test/`)는 `harness.dart`를 쓰지 않으면 같은 두 함수를 그 파일 안 도우미로 둔다(또는 `integration_test/support/`로 공유).

### C. 테스트 목록 (M4.5 완료 기준)

- `test/home_memory_test.dart`: 없음 → null; 왕복(새 인스턴스로 다시 읽기); `v:2`·JSON 아님·모르는 id·숫자 → null; 같은 값 두 번이면 한 번만 씀; `clearAll`이 `home`을 안 건드림.
- `test/home_test.dart`(다시 씀):
  - 게임 0개: 로고·설정 아이콘 + `homeEmpty`, PageView·점 없음.
  - 실제 목록: 6페이지 Figma 순서(페이지마다 옮겨 가며 이름·설명 확인), 점 6개.
  - 처음 페이지: 저장 없음·기억 없음 → 스도쿠; 저장 둘 → `savedAt` 큰 게임; 꺼진 게임 저장은 무시; 저장 없고 `home` = blocks → 블록; `home`이 모르는 id·꺼진 게임 → 처음; 저장이 기억보다 우선.
  - 넘기기: `drag(home-pager, Offset(-300, 0))` → 다음 페이지 + 점 바뀜 + `home` 키 저장; 첫 페이지에서 오른쪽으로 끌면 그대로; → / ← 키, 끝에서 무시.
  - START: 난이도 없음 → `NewGame(null)`; 난이도 → 05 → 시작 → `NewGame(normal)`; 05에서 다른 난이도; 05 닫기 → 아무것도 안 열림; 05 미리 선택 = `records.last`; 저장 있음 → 시트 없이 `ResumeGame`; 빠르게 두 번 탭 → 화면 하나; Enter 키 = START.
  - 이어서 줄: 저장 있을 때만, "이어서 해요 · 보통 · 12:34 · 47칸 남음"(ko), en "Continue · Normal · 12:34 · 47 cells left"(실제 en 문구로), 난이도 없는 게임은 난이도 없이, 모르는 progress면 진행 없이; 게임에서 뒤로 오면 줄이 생기고 같은 페이지 그대로; 결과로 저장이 지워지면 줄이 사라짐.
  - 기록 요약 표시(마지막 난이도), 기록 없으면 빈 줄이어도 START 위치가 같은 높이(두 페이지 `getRect` 비교).
  - 설정 아이콘 → 기록과 설정.
  - Figma 위치(393×852, `MediaQuery` 패딩 위 47·아래 34 주입): 로고·그림·이름·START·점의 `getRect`가 B-3 값 ±4.
  - 아주 큰 기록 요약(옛 테스트) → 말줄임, 넘침 없음.
- `test/home_art_test.dart`: 6개 그림이 220·120·80 크기에서 예외 없이 그려짐, 시맨틱 노드 없음, `shouldRepaint` 같은 id false.
- `test/a11y_test.dart`: '홈(이어 하기 카드 포함)' → '홈(이어서 줄 포함)' 6페이지 각각; '목록 줄 한 번에 읽힘'·'이어 하기 카드' 두 개 → START 라벨(`스도쿠 시작` / `스도쿠 · 보통 이어 하기`), 시맨틱 onTap으로 열림, 페이지 라벨 "6개 중 1번째 게임", 사용자 지정 동작 '다음 게임'으로 페이지가 넘어감(첫 페이지에 '이전 게임' 없음); `accessibleNavigation: true`에서 넘기면 `SystemChannels.accessibility`로 알림 하나(`TestDefaultBinaryMessenger`로 확인); START 터치 영역 ≥ 48.
- 크기: 6페이지 × 393×852 / 375×667 / 320×568 × 글자 1.0·1.3·2.0 × en/ko × (저장 있음·없음) 넘침 없음(`takeException` null), 320×568 글자 2.0에서 START를 스크롤해 찾아 누를 수 있음.
- `test/l10n_test.dart`: '한국어로 홈 "게임"'/'영어 "Games"' → 홈에 "START"가 있고 START 시맨틱 라벨이 언어별("스도쿠 시작" / "Start Sudoku"); 키 집합·플레이스홀더 검사는 그대로(지운 키는 en/ko 함께 지움).
- `test/source_rules_test.dart`: `home_art.dart`에 이미지 자산·`Image.` 없음, '2048' 글자 없음(lib 전체 기존 검사로 충분하면 그대로).
- 고칠 기존 테스트(뜻은 그대로, B-10 도우미로): `home_test`, `a11y_test`, `l10n_test`, `audit_matrix_test`(01 홈 줄), `game_scaffold_test`(`'이어 하기'` 2곳), `sudoku/blocks/mines/merge/solitaire/omok_page_test`, `m3_audit_page_test`, `m4_audit_page_test`. `settings_page_test`·엔진 테스트는 그대로.
- 통합 테스트(Linux, xvfb): 7개 파일의 `continue-card`·`game-<id>`·'이어 하기'를 바꾼다(다시 띄우면 그 게임 페이지가 처음 → START → 같은 판). 새 `integration_test/home_pager_flow_test.dart`: 빈 저장으로 시작 → 스도쿠 페이지 → 손가락으로 왼쪽 두 번 밀기 → 지뢰 찾기 → START → 05 쉬움 → 한 칸 열기 → 뒤로 → 앱 다시 띄움 → 지뢰 찾기 페이지가 처음 + "이어서 해요 · 쉬움 · …" → START → 같은 판; 그다음 오목 페이지까지 밀고 다시 띄우면(저장은 지뢰가 최신) 지뢰 페이지(저장 우선) 확인.

### D. 검정 스레드에 넘기는 메모

- 처음 페이지 규칙 3단계와 경계(꺼진 게임·모르는 id·손상 `home` 값·저장 손상으로 `load`가 지운 경우).
- START 문지기(두 번 탭, Enter + 탭, 시트 열린 채 넘기기 불가 확인), 게임에서 돌아올 때 페이지가 튀지 않음.
- 작은 화면·큰 글자에서 세로 스크롤 + 가로 넘기기가 서로 먹지 않는지(320×568 글자 2배에서 세로로 끌어도 페이지가 안 넘어감).
- 화면 읽기: START 라벨, 페이지 라벨, 다음/이전 동작, 알림이 화면 읽기 꺼짐에서 안 나감.
- 그림이 Figma와 같은지(좌표·색, 6개 스크린샷 대조), 상표(A-8).
- 지운 l10n 키·`GameText`·`GameColors`가 다른 곳에서 안 쓰이는지, `flutter gen-l10n` diff 없음.

### E. 검정에서 바뀐 것 (M4.5 검정 스레드)

- 멈춤 시트(04)·결과 카드(06)의 아래 버튼 글 "목록으로 / Back to list" → **"처음으로 / Home"**(홈이 더 이상 목록이 아님). 키 `backToList` → `backToHome`, `PauseAction.backToHome`. 위 본문의 '목록으로'는 이 글로 읽는다.
- 홈 키보드: Enter·Space는 홈 자체에 포커스가 있을 때만 START, 옆 페이지는 `ExcludeFocus`, 넘기면 START 포커스가 새 페이지로 따라감. 빈 기록 요약 자리는 시맨틱에서 뺌. 상세는 `docs/qa/m45-audit.md`.

## M5 계획 확인 결과 (계획 확인 스레드)

2026-12-22. M5 글을 main(M4.5 머지 후)의 `lib/src`(theme·widgets·게임 6개·home), 테스트(`test/`·`integration_test/` 8개), 플랫폼 파일(`android/`·`ios/`·`.github/workflows/ci.yaml`), 오케스트레이터가 넘긴 남은 일 목록, `docs/qa/m0~m45-audit.md`의 NOTE 전부와 대조했다. 형제 앱 DAY(`/home/user/day`)의 아이콘 스크립트·`PrivacyInfo.xcprivacy`·출시 문서는 참고만 했다(읽기 전용).
아래 결정이 M5 개발의 기준이다. 본문과 다르면 이 절을 따른다(본문 2장 sub 색, M2 놓임 지연 글, M5 본문은 그 자리에서 고쳤다).

### A. 찾은 문제와 위험 (먼저 읽기)

1. **앱 코드는 조금만 바꾼다.** M5의 코드 변경은 B-1 표의 6가지뿐이다(색 하나, 블록 키, 지뢰 시맨틱, 오목 쉬움, 영어 설명 3개, arb 설명). 나머지는 플랫폼 파일·문서·테스트. 새 패키지 없음(아이콘은 Python 스크립트, `flutter_launcher_icons` 안 씀).
2. **iOS는 이 컨테이너·CI에서 빌드할 수 없다**(macOS 없음, macOS 러너는 비용 때문에 안 씀). `project.pbxproj`를 손으로 고치는 B-7은 실수해도 CI가 못 잡는다 → `test/release_files_test.dart`(C)로 글자 수준 검사를 하고, 첫 Xcode 빌드는 사용자 단계(`docs/release.md`)로 적는다.
3. **오목 쉬움을 바꾸면 무작위 호출 순서가 바뀐다.** `omok_ai_test`·`omok_audit_test`의 기준 엔진(쉬움 부분)과 seed에 기대는 기대값을 같이 고친다. 상대 다섯 위협이 **없을** 때의 호출 순서는 그대로라서(`nextBool`을 부르지 않음) 오목 통합 테스트·첫 수는 바뀌지 않는다.
4. **sub 색을 바꾸면 Figma와 다르게 된다** → 오케스트레이터가 Figma의 `#757575`를 전부 `#6B6B6B`로 바꾼다(이 스레드·개발·검정 스레드는 Figma 쓰기 금지). 코드 테스트는 색 이름(`GameColors.sub`)만 보므로 깨지지 않는다.
5. **블록 내리기 Tab+Space(M2-3630)**: 위 막대 버튼에 포커스가 있으면 Space가 앱 맨 위 `Shortcuts`(Space → ActivateIntent)로 가서 버튼(뒤로·규칙·멈춤)을 누른다. 판의 `Focus`는 그 버튼의 조상이 아니라 키를 못 받는다(B-3).
6. **영어 홈 설명 줄바꿈**: Inter 15에서 "Read the numbers, avoid the mines" 249px, "Five in a row against the computer" 244px → 320 폭(글자 줄 272) × 글자 1.3배에서 두 줄. 위젯 테스트는 Ahem 글꼴이라 폭을 잴 수 없다 → 테스트에서 Inter를 직접 읽어 잰다(B-5, C).
7. **Linux 통합 테스트에서 블록 내리기는 `pumpAndSettle`이 끝나지 않는다**(Ticker). 6게임 흐름 테스트에서 블록 화면에 있는 동안은 `pump(Duration)`만 쓴다(`blocks_flow_test.dart` 방식).

### B. 결정 사항

#### B-1. 남은 일 처리표 (넘겨받은 목록 + audit NOTE 전부)

| 항목 (출처) | 결정 | 내용 |
|---|---|---|
| 보조 글자 대비 4.23:1 (M0-1865) | **고침** | B-2: `sub` `#757575` → `#6B6B6B` |
| 빨강 대비 3.57:1 (M0-1862) | **예외** | B-2 |
| 스도쿠 파랑 대비 2.66:1 (M1-3045) | **예외** | B-2 |
| 데스크톱 Tab+Space (M2-3630) | **고침** | B-3 |
| 오목 쉬움 실제 막기 약 80% (M4-2521~2524, 3047) | **고침** | B-4: 정확히 50% |
| 영어 홈 설명 두 줄 | **고침** | B-5: 영어 문구 3개 줄임 |
| 지뢰 깃발 칸 '길게 누르기: 열기' 힌트가 아무것도 안 함 (M3-3008) | **고침** | B-6 |
| arb `continueSemantics` 설명 "continue card" (M4.5 L10N-8) | **고침** | 설명만 "Screen reader label for the home START button when the game has a saved game" → `flutter gen-l10n` |
| m45-audit SEC-5 "CI 안 돎" (M2-3645·M3-3010·M4-3054·M0-2586 같은 뜻) | **고침(글)** | 지난 기록은 그대로 두고 `docs/qa/m45-audit.md` NOTE 목록 끝에 한 줄: "(M5에서 바로잡음) GitHub 결제가 풀려 CI가 다시 돈다 — M4.5 머지 후 main의 check·android 초록." |
| 계획 글: 15번 뒤 공중 지연 누적 (M2-3601) | **고침(글)** | 본문 M2 놓임 지연 줄에 적었다 |
| iOS PrivacyInfo.xcprivacy (M0-2564, B-17) | **고침** | B-7 |
| iPad 방향 (M0-2563) | **고침** | B-7: iPhone 전용(`TARGETED_DEVICE_FAMILY = 1`) |
| 릴리스 서명이 debug 키 (M0-2559) | **고침(자리만)** | B-8: `key.properties`가 있으면 그것으로 서명. 비밀 값은 사용자가 만든다 |
| Actions 태그 고정 (M0-2585) | **고침** | B-9: 커밋 SHA로 고정 |
| 앱 아이콘·스플래시 (M5 본문) | **고침** | B-10, B-11 |
| iOS 클릭 소리 무음 (M0-1070, B-8) | **예외(문서)** | iOS `SystemSoundType.click`은 기기의 '키보드 클릭' 설정과 무음 스위치를 따른다(끄여 있으면 안 들림). 진동은 따로 동작. 코드 그대로, `docs/release.md`의 실기기 확인 목록에 "소리 켜기 + 무음 스위치 끔 + 키보드 클릭 켬에서 탭 소리" 한 줄 |
| 스도쿠 숫자판 폭 40 < 44 (M1-3044, A-8) | **예외** | 높이 56, 9개 한 줄(Figma). `docs/accessibility.md` |
| 지뢰 어려움 320 폭 칸 ≈19 (M3-3007) | **예외** | 깃발 모드·코드로 정확한 탭 부담을 줄임, 쉬움·보통 선택 가능. 문서 |
| 오목 320 폭 칸 20.8 (M4-3052) | **예외** | 그 크기에서만 '두 번 눌러 두기'(M4 A-5). 문서 |
| 솔리테어 아주 낮은 화면 19장 열 넘침 (M4-3051) | **예외** | 판 높이 < 약 300에서만 생김. 세로 고정 앱이라 보통 휴대폰에서는 닿지 않는다(320×568 글자 2.0에서 판 높이를 개발 때 재서 문서에 적는다). 문서 |
| 스도쿠 메모 모드에서 다 쓴 숫자 막힘 | **예외(그대로)** | 9개 다 맞게 놓인 숫자는 어느 빈칸의 후보도 될 수 없어 메모가 뜻이 없다. 지금 동작이 맞다. M1-3049(다 쓴 숫자로 틀린 칸 지우기 불가)도 지우기 버튼이 있어 그대로 |
| 256KB 넘는 저장 키를 안 지움 (M0-0148·1065) | **예외** | 실제 상태는 수 KB라 닿지 않음. 지우지 않는 쪽이 안전(읽기 실패 = 새 게임) |
| 결과 카드 지연(300~600ms) 중 프로세스 종료 시 기록 누락 (M3-3002·M4-3049) | **예외** | 저장이 이미 지워져 끝난 판이 살아나지 않는 쪽이 안전. 창이 짧아 드묾 |
| 숫자 합치기: 목표 카드 대기 중 나가면 카드가 다시 안 뜸 | **예외** | 목표 달성 표시(`target`)는 저장되고 판은 '계속하기'와 같은 상태로 이어진다. 축하 카드 하나만 빠짐 |
| 오목 inactive 동안 컴퓨터가 둠 (M4-3048) | **예외** | 턴제라 시간 손해 없음, 저장 맞음 |
| 솔리테어 '더 둘 곳 없음' 안내 없음 (M4-3050) | **범위 밖** | v1 이후 후보로 `docs/release.md` '다음 버전 후보'에 적음 |
| 화면 읽기로 솔리테어 끌기 대상 고르기 없음 (M4-3053) | **예외** | 탭 자동 이동으로 모든 이동이 가능 |
| 홈 화살표 키가 설정 포커스에서도 넘김 (KB-11), 안드로이드 알림 범위 (A11Y-8) | **예외** | M4.5 검정 판단 그대로 |
| Figma 04·06 글 "목록으로" (DS-6) | **오케스트레이터(Figma)** | 앱은 "처음으로". Figma 고치기는 오케스트레이터 |
| 그 밖의 NOTE(M0 시계 1초 늦음·손상 last 빈 요약·played 검사 없음·언어 첫째만·debugPrint·M1~M4 디자인 의도 차이·M3 00:00 기록·131072 상한·되돌리기 다시 뽑기·첫 탭 전 깃발·오른쪽 클릭·솔리테어 끌기 중 다른 손가락·M2 Paint/Ticker/포인터 취소·점수표) | **예외(그대로)** | 각 audit의 판단 그대로. `docs/qa/m5-audit.md`에서 한 줄씩 '확인함'으로 다시 적는다(검정 스레드) |
| `omokHintHard` en/ko 뜻 (M0-3266) | **이미 고쳐짐** | en "The computer looks two moves ahead" / ko "두 수 앞을 봐요" |

#### B-2. 색 대비 (WCAG 2.x, 스크립트로 잰 값)

| 색 | 흰 | surface F5 | surface2 F0 | divider E6 |
|---|---|---|---|---|
| sub `#757575`(지금) | 4.61 | 4.23 | 4.04 | 3.69 |
| **sub `#6B6B6B`(M5)** | **5.33** | **4.89** | **4.68** | 4.27 |
| red `#FF383C` | 3.57 | 3.27 | 3.13 | 2.86 |
| blue `#5CA2F0` | 2.66 | 2.44 | 2.34 | 2.13 |

- **sub → `#6B6B6B`로 바꾼다.** 밝기 L* 약 49 → 45로 눈으로는 거의 같은 회색이고, 아이콘 상자·'최고 기록' 알약·난이도 줄(옅은 바탕) 위 작은 글자가 AA 4.5를 넘는다. 바꾸는 곳은 `GameColors.sub` 한 줄(테마 파일)과 그 주석. 스도쿠 메모 글자가 선택 칸(E6) 위에서 4.27로 남는 것은 문서에 예외(메모는 보조 정보, 칸을 벗어나면 4.89).
  - 오케스트레이터: Figma 파일의 `#757575` 채우기를 모두 `#6B6B6B`로 바꾼다(00 디자인 메모의 색표 포함).
- **red `#FF383C`는 그대로(예외).** 3:1은 넘는다(그래픽 요소 기준 충족: 깃발·점·지뢰 바탕). 글자로 쓰이는 두 곳의 이유: '기록 지우기'는 뜻이 글자로 있고 확인 대화상자가 한 번 더 물음; 스도쿠 틀린 숫자는 화면 읽기가 "틀림"으로 읽음. 짙게 바꾸면 Figma의 경고 색 느낌이 바뀌어(`#D93033` 정도가 필요) '거의 같은 색' 조건을 못 지킨다.
- **blue `#5CA2F0`는 그대로(예외).** 4.5:1을 맞추려면 `#2F7BD8`보다 짙어야 해서 Figma 색과 눈에 띄게 달라진다. 파랑은 '내가 넣은 숫자'라는 출처만 알리고(숫자 값은 먹색·파랑 어느 쪽이든 읽힘), 화면 읽기는 처음 숫자에 "처음 숫자"를 붙여 구분한다. 22px 숫자(칸의 55%). 사용자가 나중에 더 짙은 파랑을 원하면 Figma부터 바꾼다 — `docs/accessibility.md`에 적는다.

#### B-3. 블록 내리기 키보드 (Tab+Space)

- `BlocksPageState.build`: 반환하는 `GameScaffold`를 바깥 `Focus(canRequestFocus: false, skipTraversal: true, onKeyEvent: _onKey, child: GameScaffold(...))`로 감싼다. 판의 `Focus(autofocus: true)`는 남기되 **`onKeyEvent`는 뺀다**(같은 키를 두 번 처리하지 않게). 키는 포커스된 노드부터 조상으로 올라가므로, 위 막대 버튼에 포커스가 있어도 앱 맨 위 `Shortcuts`보다 먼저 이 `Focus`가 받는다.
- 결과: 화살표·Space·X·Esc·P는 어디에 포커스가 있든 게임 동작. **Enter·NumpadEnter는 처리하지 않으므로** 포커스된 위 막대 버튼은 Enter로 누를 수 있다(키보드로 버튼을 쓰는 길 유지). 시트(03·04)는 다른 route라 이 `Focus`의 자식이 아니다 → 시트 안의 Space·Enter는 그대로 시트 버튼.
- 끝난 판(`isOver`) 처리·키 반복 규칙은 지금 `_onKey` 그대로. 다른 5개 게임은 턴제라 바꾸지 않는다(Space로 포커스된 버튼을 누르는 것이 보통 동작).

#### B-4. 오목 쉬움 = 상대 다섯 막기 정확히 50%

```dart
case Difficulty.easy:
  if (block != null) {
    if (random.nextBool()) return block;
    // 막지 않기로 한 판: 상대가 다섯을 만드는 칸은 모두 뺀 뒤 위 3개 중 무작위.
    final rest = [for (final (i, _) in ranked) if (!_makesFive(e, i, opp)) i];
    if (rest.isEmpty) return block;
    return rest[random.nextInt(min(omokEasyTop, rest.length))];
  }
  final k = min(omokEasyTop, ranked.length);
  return ranked[random.nextInt(k)].$1;
```
- ①(내가 바로 다섯)은 그대로 먼저. 상대 다섯 위협이 없을 때는 지금과 똑같다(무작위 호출 순서 같음).
- `_makesFive(opp)` 검사는 후보 전부에 하므로 위협 칸이 둘(열린 넷)이어도 '안 막기' 쪽은 둘 다 피한다. 비용: 후보 ≤ 225 × 4방향, 수 ms 안.
- 계획 본문 M4 "쉬움(위 3수 중 무작위, 막기 50%)"와 M4 B-7 ②③ 글은 이 동작을 뜻하는 것으로 읽는다.

#### B-5. 영어 홈 설명 (en만, ko 그대로)

| 키 | 지금 | M5 | Inter 15 폭(×1.3) |
|---|---|---|---|
| `minesTagline` | Read the numbers, avoid the mines | **Read numbers, dodge mines** | 203 (264) |
| `mergeTagline` | Slide equal numbers together | **Slide and merge numbers** | 182 (236) |
| `omokTagline` | Five in a row against the computer | **Five in a row vs. computer** | 186 (242) |

- 기준: 320 폭의 글자 줄(272) × 글자 1.3배에서 한 줄. 나머지 3개(스도쿠 200·블록 247·솔리테어 196, ×1.3)는 그대로. 규칙 시트 등 다른 곳에서 같은 키를 쓰면 같이 바뀐다(`grep`으로 확인). 이 문구를 찾는 테스트가 있으면 새 문구로.

#### B-6. 지뢰 칸 화면 읽기 동작 = 실제 동작과 같게

`MinesBoard`에서 칸마다 `onTap`/`onLongPress`를 넘길 때, **아무 일도 안 하는 동작은 `null`**로 넘긴다(시맨틱 동작·힌트가 사라짐). 페이지 규칙(`tapCell`·`longPressCell`)과 같은 조건:
- 탭: 열린 칸(코드) → 있음; 닫힌 칸 + 깃발 모드 → 있음(깃발 꽂기/뽑기); 닫힌 칸 + 열기 모드 + 깃발 → **없음**; 그 밖 → 있음.
- 길게 누르기: 열린 칸 → **없음**; 깃발 모드 + 깃발 칸 → **없음**; 그 밖 → 있음(힌트: 깃발 모드면 '열기', 아니면 '깃발').
- 손가락 제스처(`GestureDetector`/recognizer)는 지금 그대로 두고 시맨틱에만 적용해도 된다(어느 쪽이든 동작 결과 같음). 끝난 판은 지금처럼 모두 없음.

#### B-7. iOS

- **`ios/Runner/PrivacyInfo.xcprivacy`** (새 파일): `NSPrivacyTracking` false, `NSPrivacyTrackingDomains` 빈 배열, `NSPrivacyCollectedDataTypes` 빈 배열, `NSPrivacyAccessedAPITypes` = [{`NSPrivacyAccessedAPICategoryUserDefaults`, 이유 [`CA92.1`]}]. (DAY 파일과 같은 형식, 단 GAME은 앱 그룹이 없어 `1C8F.1`은 넣지 않는다. `shared_preferences_foundation`·Flutter 엔진도 자기 매니페스트가 있지만 앱 쪽에도 적는다.)
- **`project.pbxproj`에 등록**(안 하면 번들에 안 들어감). 24자리 16진 ID 두 개를 새로 정해(파일 안에 없는 값, 예: `4D5E00000000000000000001`/`…02`):
  1. `PBXBuildFile` 절: `…01 /* PrivacyInfo.xcprivacy in Resources */ = {isa = PBXBuildFile; fileRef = …02 /* PrivacyInfo.xcprivacy */; };`
  2. `PBXFileReference` 절: `…02 /* PrivacyInfo.xcprivacy */ = {isa = PBXFileReference; lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; sourceTree = "<group>"; };`
  3. `Runner` 그룹(`97C146F01CF9000F007C117D /* Runner */`)의 `children`에 `…02`.
  4. Runner 타깃의 `PBXResourcesBuildPhase`(`97C146EC1CF9000F007C117D /* Resources */`)의 `files`에 `…01`.
- **iPhone 전용**: `TARGETED_DEVICE_FAMILY = "1,2";` 3곳 → `TARGETED_DEVICE_FAMILY = 1;`. Info.plist의 `UISupportedInterfaceOrientations~ipad` 키와 배열을 지운다(세로 고정 앱 + iPad 스크린샷 부담 없음, iPad에서는 iPhone 호환 모드로 돈다). 이유: 계획 '(제안) iPhone 먼저 출시', 앱은 이미 세로 고정.
- **Info.plist**에 `ITSAppUsesNonExemptEncryption` = `<false/>`(암호화 신고 질문 생략, DAY와 같음).
- 시작 화면: `LaunchScreen.storyboard` 바탕은 이미 흰색 고정(`red=1 green=1 blue=1`, 다크 모드에서도 흰색) → 그대로. `LaunchImage`는 템플릿의 1×1 투명 그림 그대로(로고 없음 = 흰 화면).

#### B-8. Android 출시 서명 (비밀 값 없음)

- `android/app/build.gradle.kts` 맨 위에 `import java.util.Properties` / `import java.io.FileInputStream`, `android {}` 앞에:
  ```kotlin
  // 출시 서명 정보. android/key.properties 는 저장소에 올리지 않는다(.gitignore).
  val keystoreProperties = Properties()
  val keystorePropertiesFile = rootProject.file("key.properties")
  if (keystorePropertiesFile.exists()) {
      keystoreProperties.load(FileInputStream(keystorePropertiesFile))
  }
  ```
  `android { signingConfigs { create("release") { if (keystorePropertiesFile.exists()) { keyAlias = …["keyAlias"] as String; keyPassword = …; storeFile = file(…["storeFile"] as String); storePassword = … } } } }`, `buildTypes.release.signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")` + 한국어 주석("key.properties가 없으면 debug 키 — 스토어에 올릴 수 없음"). 템플릿의 영어 TODO 주석은 지운다.
- `android/key.properties.example`(새 파일, 커밋): `storePassword=여기에_비밀번호` / `keyPassword=…` / `keyAlias=upload` / `storeFile=/절대/경로/upload-keystore.jks` + 주석 "이 파일을 key.properties로 복사해 채운다. 절대 커밋하지 않는다". `.gitignore`의 `key.properties`·`*.jks`·`*.keystore`는 이미 있음(확인함).
- CI android 잡은 그대로(debug 빌드 + release 매니페스트 INTERNET 검사). key.properties가 없으니 release 설정 블록이 비어도 빌드가 깨지지 않아야 한다 — 그래서 `create("release")` 안을 `if`로 감싼다.
- 키 만들기(`keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`), Play 앱 서명, `flutter build appbundle --release`는 `docs/release.md`의 사용자 단계.

#### B-9. CI 액션 SHA 고정

- `.github/workflows/ci.yaml`의 `actions/checkout@v4`(2곳), `subosito/flutter-action@v2`(2곳), `actions/setup-java@v4`, `gradle/actions/setup-gradle@v4`를 지금 그 태그가 가리키는 **커밋 SHA 40자**로 바꾸고 뒤에 `# v4.x.y` 주석. SHA 찾기: `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`(태그 → 커밋으로 풀림). 같은 태그의 최신 패치 버전을 쓴다. 그 밖의 CI 단계는 그대로.

#### B-10. 앱 아이콘 (직접 그림, AI·외부 이미지 서비스 없음)

- **모양**: 흰 바탕(`#FFFFFF`) 가운데 `GAME` 글자(Inter Bold, 자간 −3%, 먹색 `#2C2C2C`) + 글자 아래 먹색 밑줄. 앱 안 왼쪽 위 로고·DAY 앱 아이콘과 같은 MIE 모양(브랜드 통일). 그라데이션·그림자·다른 색 없음.
- **스크립트** `tool/make_icons.py`(Python 3 + Pillow, 네트워크 없음, 실행: `python3 tool/make_icons.py`). DAY의 `tool/make_icons.py`의 `draw_wordmark`/`draw_centered`를 가져와(읽기 전용 원본을 복사) 글자를 `GAME`, 색을 `#2C2C2C`로 바꾼다. 글자별로 그리고 실제 잉크 범위로 가운데 맞춤 → 밑줄 가운데와 맞춤.
  - **iOS 원본 1024**: 프레임 1024, 글자 크기 225, 글자 상자 아래 간격 32, 밑줄 657×19(글자 폭 ≈ 밑줄 폭 657 = 64%, DAY 1024 아이콘과 같은 비율). 눈에 보이는 묶음(글자 위 ~ 밑줄 아래)을 세로 가운데. **RGB(알파 없음)**로 저장. 시험 그림으로 확인함(보기 좋음).
  - **iOS 크기들**: 1024 원본을 `Image.LANCZOS`로 줄여 `ios/Runner/Assets.xcassets/AppIcon.appiconset/`의 지금 파일 이름 그대로 덮어쓴다(20@1/2/3x, 29@1/2/3x, 40@1/2/3x, 60@2/3x, 76@1/2x, 83.5@2x, 1024@1x — 픽셀 = pt × 배율, 83.5@2x = 167). `Contents.json`은 그대로. 모두 RGB.
  - **Android 옛 아이콘** `mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png` = 48·72·96·144·192, 1024 원본을 줄여서(RGB).
  - **Android 적응형 아이콘**(Android 8+): 앞면 `mipmap-*/ic_launcher_foreground.png` = 108·162·216·324·432, **투명 바탕(RGBA)**에 먹색 글자·밑줄. 432 프레임 기준 글자 크기 51, 간격 7, 밑줄 148×4(안전 영역 지름 264 안: 묶음 약 148×85). 큰 크기에서 그려 줄인다. `res/mipmap-anydpi-v26/ic_launcher.xml`:
    `<adaptive-icon><background android:drawable="@color/ic_launcher_background"/><foreground android:drawable="@mipmap/ic_launcher_foreground"/><monochrome android:drawable="@mipmap/ic_launcher_foreground"/></adaptive-icon>`, `res/values/colors.xml`에 `ic_launcher_background` = `#FFFFFF`. 매니페스트 `android:icon="@mipmap/ic_launcher"` 그대로.
  - **스토어용**(커밋, 앱에는 안 들어감): `store/icon-512.png`(Play 512×512, RGB), `store/feature-graphic.png`(Play 1024×500, 흰 바탕 + 가운데 같은 로고 높이 약 40% + 아래 "Make play easy" Inter Regular 36 `#6B6B6B`).
- 생성 PNG는 커밋한다(CI는 스크립트를 돌리지 않음). 스크립트를 다시 돌리면 같은 결과(결정적)여야 한다.
- 오케스트레이터: Figma에 `07 앱 아이콘` 프레임(1024, 같은 값)을 그려 기록으로 남긴다(선택).

#### B-11. 스플래시 (흰 바탕)

- iOS: B-7(이미 흰색).
- Android: 앱은 밝은 테마만인데 템플릿의 `values-night/styles.xml`이 `Theme.Black.NoTitleBar`이고 `drawable-v21/launch_background.xml`이 `?android:colorBackground`라서 **다크 모드 기기에서 시작 화면이 검정**이다 → `res/values-night/` 폴더를 지우고(밝은 `values/styles.xml`만 남음), `drawable-v21/launch_background.xml`의 바탕을 `@android:color/white`로. Android 12+는 시스템 스플래시가 흰 바탕 + 적응형 아이콘을 자동으로 보인다(추가 설정 없음).

#### B-12. 문서 (모두 한국어 설명, 스토어·방침은 en/ko 둘 다)

| 파일 | 내용 |
|---|---|
| `README.md` | 다시 씀: 한 줄 소개(MIE의 고전 게임 6개, 광고·가입·데이터 수집 없음, `Make play easy`), 게임 목록, 화면 원칙, 폴더 구조(계획 1장 요약), 개발 준비(Flutter 3.50.3, `flutter pub get`), 실행(`flutter run`, Linux `-d linux`), 검사 명령(gen-l10n·format·analyze·test·통합 테스트 xvfb), 아이콘 다시 만들기, 문서 링크(계획·qa·release·store·privacy·trademark·accessibility), 디자인 Figma 링크. 비밀 값·개인 정보 없음 |
| `docs/trademark-check.md` | 표: 게임 이름(en/ko) · 피한 이름 · 피한 모양/색/규칙 · 판단. Sudoku(일본 Nikoli 상표 '数独' — 영어 'Sudoku'는 일반 명사로 널리 쓰임, 앱 이름에 단독 브랜드로 쓰지 않고 게임 종류 이름으로만, 상표 표기 없이), 블록 내리기(이름·9×16 판·9종 3~5칸 조각·먹색 한 가지·그림자 없음 — 유명 낙하 퍼즐의 7조각·10×20·조각별 색 조합 안 씀), 지뢰 찾기(일반 명칭, 특정 제품 아이콘·얼굴 버튼 없음), 숫자 합치기(숫자 이름 제목·노랑 계열 타일 없음, 회색 단계, 화면 글 '목표 숫자'), 솔리테어(클론다이크 규칙은 공공, 카드 그림 직접), 오목(일반 명칭, 장기·바둑 앱 그림 안 씀). 앱 이름 'GAME'은 일반 낱말이라 상표 등록은 어렵고 스토어 이름은 B-13. 글꼴 Inter(OFL, 앱 정보의 라이선스에 등록됨). 검사 자동화: `source_rules_test`의 금지어 검사 |
| `docs/store.md` | en/ko: 스토어 이름(제안 B-13), 부제(iOS 30자) "Make play easy"(두 언어 같은 영어 문구 — 브랜드 말), 홍보 문구(170자), 설명(게임 6개 한 줄씩 + 원칙: 광고 없음·가입 없음·데이터 수집 없음·인터넷 없이 됨·기록은 기기 안에만), iOS 키워드(100자, 경쟁 상표 이름 넣지 않음), Play 짧은 설명(80자), 카테고리(게임 > 퍼즐/보드), 연령 4+/전체, App Privacy "데이터를 수집하지 않음", Play 데이터 보안 "수집·공유 없음", 스크린샷 규격 메모(iPhone 6.9형 1320×2868, Play 휴대폰). 글자 수는 문서에 세어 적는다 |
| `docs/privacy.md` | 개인정보 처리방침 en/ko: 수집하는 정보 없음, 기록·설정은 기기 안(앱 저장소)에만, 인터넷 권한 없음(Android)·네트워크 안 씀, 광고·분석·추적 없음, 기기 백업(iCloud/Android 백업)은 OS 기능, 앱을 지우면 기록도 지워짐, 앱 안 '기록 지우기', 아동, 바뀌면 이 문서 날짜를 고침, 문의처 자리(`[문의 이메일]` — 사용자가 채움), 시행일 |
| `docs/accessibility.md` | 확인한 것(라벨·글자 1.3/2.0·터치 44·대비·화면 읽기·키보드)과 B-1의 접근성 예외 전부(이유와 줄이는 방법) + B-2 대비 표 |
| `docs/release.md` | ★ 사용자가 할 일 순서: Apple 개발자 계정·App Store Connect 앱 등록(번들 ID `app.mie.game`) → Mac에서 `open ios/Runner.xcworkspace` 첫 빌드(서명 Team, PrivacyInfo가 Runner 번들에 들어갔는지 'Copy Bundle Resources' 확인) → `flutter build ipa` → TestFlight; Android 업로드 키 만들기 + `key.properties` + `flutter build appbundle` + Play Console; 개인정보 처리방침 URL 올리기(예: DAY처럼 공개 `game-support` 저장소의 GitHub Pages — 사용자 결정); 실기기 확인 목록(6게임 한 판씩, 앱 전환 후 멈춤 시트, 소리·진동, VoiceOver/TalkBack로 홈 넘기기, 글자 크게, 다크 모드에서 시작 화면 흰색, 비행기 모드에서 정상); 성능 재기(`flutter run --profile` + DevTools 성능 탭에서 블록 내리기 1분, 프레임 16ms 넘는 비율) ; 버전 올리기(`pubspec.yaml` `version`); 다음 버전 후보(솔리테어 '더 둘 곳 없음' 안내, iPad 전용 배치 등) |

#### B-13. 스토어 이름 (제안)

- 기기 홈 화면 이름은 `GAME` 그대로(앱 표시 이름). 스토어 이름은 `GAME`만으로는 이미 쓰였을 가능성이 크다 → (제안) **`GAME by MIE`**(en/ko 같음). 사용자가 App Store Connect에서 이름을 등록할 때 확정. 문서에 '(제안)' 표시.

#### B-14. 성능

- 이미 있는 자동 검사(그대로 유지·확인): 블록 내리기 "조각이 떨어지기만 하면 페이지 build가 늘지 않는다"(`blocks_page_test`), 판·미리보기 `RepaintBoundary`, 오목 AI 시간(어려움 중반 50판 평균 < 20ms·최대 < 100ms), 스도쿠 생성 예산 250ms, 홈 그림 `RepaintBoundary`·`shouldRepaint`.
- 새 `test/m5_perf_test.dart`(순수 Dart `test`, 실제 `Stopwatch` — lib 아님이라 `source_rules_test`와 충돌 없음, 느린 CI 여유로 넉넉한 기준): 블록 엔진 seed 고정 무작위 입력 + `tick(16)` 1만 번 < 500ms; 지뢰 어려움 14×14 첫 열기(퍼짐) 100판 평균 < 5ms; 숫자 합치기 1만 수 < 500ms; 솔리테어 새 판 + 모든 카드 `autoTarget` 100판 < 500ms; 오목 쉬움 한 수(B-4 후) 무작위 중반 50판 최대 < 100ms.
- 기기에서 60fps 재기는 사용자 단계(B-12 release.md). 통합 테스트로 프레임 시간을 재지는 않는다(xvfb 소프트웨어 그리기·debug 모드라 숫자가 뜻이 없고 흔들림).

#### B-15. 접근성 점검 테스트

- 새 `test/m5_a11y_test.dart`: 화면 목록 = 홈 6페이지(저장 있음·없음), 02 기록과 설정, 03·04·05 시트, 06 결과(최고 기록 알약 포함), 16 블록 끝, 6개 게임 화면(진행 중 판).
  - 모든 화면: `expect(tester, meetsGuideline(labeledTapTargetGuideline))`.
  - 홈·02·03·04·05·06·16: `meetsGuideline(iOSTapTargetGuideline)`(44×44). 게임 화면: 위 막대 버튼·도구 버튼·블록 조작 버튼의 `tester.getSize` ≥ 44(판의 칸·카드·스도쿠 숫자판은 B-1 예외라 제외).
  - 홈 6페이지·03·04·05·06: `meetsGuideline(textContrastGuideline)`(빨강·파랑이 없는 화면만; 02는 '기록 지우기' 빨강 예외라 제외).
  - 크기 393×852·320×568 × 글자 1.0·1.3 × ko·en에서 넘침 없음(`takeException` null) — 이미 있는 게임별 매트릭스와 겹치면 빠진 화면만.
- 새 `test/home_tagline_test.dart`: `FontLoader('Inter')`로 `assets/fonts/Inter-Regular.ttf`를 읽어 들인 뒤 `TextPainter(GameText.homeTagline, textScaler: 1.3, maxWidth: 272)`로 en 6개 설명이 모두 한 줄(`computeLineMetrics().length == 1`).

### C. 테스트 목록 (M5 완료 기준)

- `test/omok_ai_test.dart`·`test/omok_audit_test.dart`: 기준 엔진(쉬움)을 B-4로 고침. 새: 상대 다섯 위협 칸이 하나인 판 × seed 2000개 → 막는 비율 45~55%; '안 막기' 쪽(`nextBool` false가 나오는 seed)에서는 고른 수가 상대 다섯 칸이 아님; 위협 칸이 둘(열린 넷)이어도 '안 막기'는 둘 다 피함; 내가 바로 다섯이면 늘 그 수; 위협이 없는 판은 고치기 전과 같은 수(seed 고정 몇 판, 고치기 전 값을 적어 둠).
- `test/blocks_page_test.dart`(또는 audit): 위 막대 '멈춤'에 Tab으로 포커스(`tester.sendKeyEvent(Tab)` 여러 번 또는 `FocusNode.requestFocus`) → Space → 조각이 떨어짐(점수 +, 멈춤 시트 없음); 같은 포커스에서 Enter → 멈춤 시트 열림; 규칙 버튼 포커스 + 화살표 → 조각 이동; 시트 안에서 Space는 시트 버튼.
- `test/mines_page_test.dart`(시맨틱): 열기 모드 깃발 칸 = 탭 동작 없음·길게 누르기('깃발') 있음; 깃발 모드 깃발 칸 = 탭 있음·길게 누르기 없음; 깃발 모드 닫힌 칸 = 길게 누르기 힌트 '열기'; 열린 숫자 칸 = 탭 있음·길게 누르기 없음.
- `test/home_tagline_test.dart`(B-15), `test/m5_a11y_test.dart`(B-15), `test/m5_perf_test.dart`(B-14).
- `test/release_files_test.dart`(글자 검사, 빠름): `ios/Runner/PrivacyInfo.xcprivacy`가 있고 `NSPrivacyTracking`+`<false/>`, `NSPrivacyAccessedAPICategoryUserDefaults`, `CA92.1`, 빈 `NSPrivacyCollectedDataTypes`; `project.pbxproj`에 `PrivacyInfo.xcprivacy in Resources`가 `PBXBuildFile` 절과 Resources 단계에, 파일 참조가 Runner 그룹에, `{`/`}` 개수 같음, `TARGETED_DEVICE_FAMILY = 1;` 3번·`"1,2"` 없음; Info.plist에 `~ipad` 없음·`ITSAppUsesNonExemptEncryption` false·`CFBundleDisplayName` GAME; 아이콘 PNG(IHDR을 바이트로 읽음): iOS `Contents.json`의 모든 항목이 파일로 있고 크기 = pt×배율, 모두 색 형식 2(RGB, 알파 없음); Android `ic_launcher.png` 5개 크기, `ic_launcher_foreground.png` 5개 크기·색 형식 6(RGBA), `mipmap-anydpi-v26/ic_launcher.xml`에 background·foreground·monochrome; `res/values-night` 없음; `drawable-v21/launch_background.xml`에 `@android:color/white`; `build.gradle.kts`에 `key.properties`와 `signingConfigs.getByName("debug")` 대체 경로, 저장소에 `android/key.properties`·`*.jks` 없음; `ci.yaml`의 모든 `uses:`가 `@[0-9a-f]{40}`; `docs/privacy.md`·`docs/store.md`·`docs/trademark-check.md`·`docs/accessibility.md`·`docs/release.md` 있음.
- `test/source_rules_test.dart`에 새 검사: `lib/src/l10n/app_en.arb`·`app_ko.arb`·`docs/store.md`·`docs/privacy.md`·`README.md`에 `RegExp(r'tetris|테트리스|2048|minesweeper|마인스위퍼|othello|오델로|threes|renju|렌주', caseSensitive: false)`가 없다(지금은 오목 arb의 렌주만 봄. lib 코드의 `MergeEngine.target = 2048` 상수는 화면 글이 아니라 제외). `docs/trademark-check.md`·`docs/qa/`·계획 문서는 '피한 이름'을 적어야 하므로 제외.
- `test/l10n_test.dart`: 바뀐 en 설명 3개를 찾는 기존 검사가 있으면 새 문구로.
- 통합 테스트 새 `integration_test/all_games_flow_test.dart`(Linux, xvfb, 실제 `PrefsStorage`, 시작 전 `prefs.clear()`): 빈 저장 → 스도쿠 페이지 → **6게임을 홈 순서대로**: (스도쿠) START → 05 쉬움 → 시작하기 → 빈칸 하나 고르고 숫자 → 뒤로; (블록) 손가락으로 밀어 다음 페이지 → START → `blocks-hardDrop` 2번(`pump`만) → 뒤로; (지뢰) START → 05 쉬움 → 가운데 칸 열기 → 뒤로; (합치기) START → 화살표 키 또는 밀기 2번 → 뒤로; (솔리테어) START → 덱 탭 2번 → 뒤로; (오목) START → 05 쉬움 → 가운데 탭 → 컴퓨터 응수 기다림 → 뒤로. 매번 홈으로 돌아오면 그 페이지에 "이어서 해요" 줄. 그다음 **앱 다시 띄움** → 처음 페이지 = 오목(가장 최근 저장) → 오목부터 거꾸로 6페이지 모두 "이어서 해요" 줄이 있고, 각 START가 시트 없이 같은 판(게임별로 남은 칸 수·점수·열린 칸·이동 수·돌 수가 같음)으로 들어갔다 뒤로. 마지막에 기록과 설정 화면이 열림(넘침 없음). 블록 화면에 있는 동안 `pumpAndSettle` 금지(A-7).
- 기존 테스트 전부 통과(바뀐 색·문구에 기대는 것은 이름으로 바꿈).

### D. 검정 스레드에 넘기는 메모

- B-1 표의 모든 줄이 실제로 처리됐는지(고침은 테스트로, 예외는 `docs/accessibility.md`·`docs/release.md`에 이유와 함께) 하나씩 대조. `docs/qa/m5-audit.md`에 M0~M4.5의 NOTE 전부를 '처리 결과' 열과 함께 다시 적는다.
- 비밀 값·개인 정보가 저장소에 없는지(key.properties·jks·문의 이메일 실제 값·팀 ID). README·문서에 사용자 이름·이메일을 넣지 않는다.
- 아이콘: 스크립트를 다시 돌리면 같은 PNG(바이트 같음 또는 픽셀 같음), 1024 iOS에 알파 없음, 적응형 앞면이 안전 영역 안, 상표 모양 없음. AI·외부 이미지 서비스·Figma 생성 기능을 안 썼는지.
- pbxproj: 새 ID가 파일 안에서 유일, 네 곳 모두 들어감, 다른 줄 안 건드림.
- 오목 쉬움 막기 비율(B-4)과 '안 막기'에서 위협 칸 회피, 위협 없는 판의 수가 바뀌지 않았는지.
- 블록 Tab+Space(B-3): 바깥 Focus가 시트·결과 카드·다른 화면의 키를 먹지 않는지, 끝난 판에서 키 무시, 키보드로 위 막대 버튼을 Enter로 쓸 수 있는지.
- 대비 값 다시 재기(B-2 표), sub 색이 쓰이는 모든 화면이 Figma와 '거의 같은 회색'인지 스크린샷으로 확인. Figma 반영은 오케스트레이터 몫이라 PR 설명에 적는다.
- 스토어 글 글자 수 한도(iOS 부제 30, 키워드 100, 홍보 170; Play 짧은 설명 80, 제목 30), 금지 상표 이름 없음, 'Make play easy' 들어감.
- CI SHA 고정 뒤 CI(check·android) 초록.

---

## M6 계획 확인 결과 — 마지막 게임(Unknown)

사용자가 2026-12-23 전체 화면 디자인(Figma 20~33번)을 보고 개발을 승인했다. '놈'의 이름·캐릭터·그림·스테이지는 쓰지 않는다. 수치는 모두 (제안)이고 봇 테스트로 "깰 수 있음"을 확인한다.

### A. 구조
- 게임 id `finale`(저장 키라 바꾸지 않음). 홈 맨 마지막 순서. 난이도 시트 없음.
- `lib/src/games/finale/`
  - `finale_stage.dart` 스테이지 공통 틀(순수 Dart). 393×852 고정 세계, 1/120초 고정 걸음, 입력(누름·끌기·뗌·밀기·키), 상태(진행·통과·잡힘), 처음 5초 연습(`grace`).
  - `stage_*.dart` 엔진 8개: 블록, 스도쿠, 지뢰, 합치기, 카드(솔리테어), 오목, 비행기, 마지막 판. `Random` 주입, 바퀴(1~5)마다 새 규칙 하나. (2026-12-24 사용자 결정) 세 바퀴에서 다섯 바퀴로 늘렸고 4·5바퀴의 블록·스도쿠는 판이 화면보다 커서 화면이 따라간다(`docs/qa/m11-five-laps.md`).
  - `finale_run.dart` 이어가기(바퀴·스테이지·연속 실패) JSON과 다음 순서.
  - `finale_draw.dart` 주인공·문·빛·파편 공통 그림, `paint_*.dart` 스테이지 그림.
  - `finale_page.dart` 화면(진행 → 문 → 다음, 잡힘, 한 바퀴, 스테이지 고르기).
- `GameScaffold`에 전체 화면 모양(`overlay`)을 더한다. 시계·멈춤·저장·나가기 규칙은 그대로 쓴다.

### B. 저장과 기록
- (2026-12-23 사용자 의견) 스테이지는 순서대로가 아니라 섞여 나온다. 바퀴마다 새로 섞고, 일곱 스테이지가 한 번씩 나오며, 마지막 판은 늘 바퀴 끝, 앞 바퀴의 일곱 번째 스테이지로 다음 바퀴를 시작하지 않는다(세부는 제안). 순서가 없는 옛 저장은 섞지 않은 순서로 이어진다.
- 저장은 스테이지 단위: `{lap, stage, fails, order}`. 앱이 꺼지면 그 스테이지 처음부터(20초~1분이라 짧음).
- 기록은 기존 형식 그대로: 바퀴별 가장 빠른 시간 = `easy|normal|hard|lap4|lap5` 칸의 `bestMs`, 가장 멀리 간 곳 = `all` 칸의 `bestScore`(바퀴×10+스테이지). 형식 버전이 안 바뀌어 옛 기록이 안전하다.
- 3바퀴를 끝낸 뒤에는 START가 스테이지 고르기를 연다(고른 스테이지는 연습이라 기록하지 않음). 4·5바퀴가 남았으면 거기서 다음 바퀴를 시작한다.

### C. 접근성
- 움직임 줄이기 설정이면 문에서 돌지 않고 서서히 바뀐다. 화살표·Space로도 모두 할 수 있다. 두 번 연속 잡히면 조금 느려진다.
- 화면 읽기: 버튼·상태는 읽지만, 눈으로 피하는 놀이라 소리만으로 하기는 어렵다(예외로 `accessibility.md`에 적음).

### D. 테스트
- 엔진: 스테이지×바퀴×seed마다 봇이 깰 수 있는지, 가만히 있으면 잡히는지, 연습 5초 안에는 잡히지 않는지, 무작위 입력에도 값이 깨지지 않는지.
- 화면: 문·잡힘·한 바퀴·고르기·저장·멈춤, 크기×글자×언어 넘침, 옛 저장 호환. 통합: 7번째 게임까지 이어 하기.

---

## M7 계획 — 비행기 슈팅

사용자가 2026-12-23(KST) Figma 40~44번(홈 15:1074, 놀이 15:1138, 대장 15:1284, 끝 15:1437, 규칙 15:1592, 메모 15:1750)을 보고 '이대로 만들기'를 골라 승인했다. 아래 수치는 모두 (제안)이고 봇 테스트로 확인한다. 다른 비행기 게임의 이름·비행기 모양·무기는 쓰지 않는다.

### A. 구조
- 게임 id `shooter`(저장 키). `GameId`와 홈에서 오목 다음, 마지막 게임(`finale`) 바로 앞(7번째). 점은 8개. 난이도 시트 없음.
- `lib/src/games/shooter/`
  - `shooter_engine.dart` 규칙(순수 Dart). 판은 361×560 고정 세계(Figma 1:1), 1/60초 고정 걸음, `Random` 주입, `tick(ms)`.
  - `shooter_sprites.dart` 비행기·적·대장·폭탄 그림(판, 남은 비행기, 홈 그림이 같이 씀).
  - `shooter_board.dart` 판 그림. `shooter_page.dart` 화면(블록 내리기 화면과 같은 Ticker·멈춤·저장 규칙).

### B. 규칙
- 내 비행기: 밀기(손가락이 움직인 만큼), 총알은 0.16초마다 저절로. 맞는 범위는 그림보다 작다(반지름 7). 3대. 맞으면 1대 줄고, 총알 한 줄 줄고, 가까운 총알이 사라지고, 2초 동안 맞지 않는다(깜빡임 없이 옅게 보임).
- 적: 작은 적(한 발), 쏘는 적(여섯 발, 잠깐 머물며 나를 향해 쏨), 대장. 몸에 부딪혀도 맞은 것이다.
- +: 쏘는 적을 2대 떨어뜨릴 때마다 하나. 총알 1→2→3줄, 3줄이면 점수 300.
- 폭탄: 2개로 시작, 대장을 이기면 1개 더(최대 9). 빨간 총알만 모두 사라진다. 총알이 하나도 없을 때 눌러도 쓴다(단순하게).
- 단계: 45초 뒤 대장, 이기면 다음 단계. 단계마다 적·총알이 빨라지고 15단계부터는 같은 빠르기(봇으로 재 보고 9에서 늘림: 잘하는 사람도 언젠가 끝나게). 점수: 작은 적 50, 쏘는 적 200, 대장 1000×단계(9까지).
- 끝: 3대를 다 잃으면. 기록은 최고 점수만.

### C. 저장
- 형식은 기존 봉투 + `state`(비행기, 적, 빨간 총알, +, 단계·점수·시간). 내 총알은 저장하지 않는다. 값이 범위를 벗어나면 새 판.
- 시점: 시작, 단계가 바뀔 때, 대장이 나올 때, 멈춤·가려짐·나가기(공통 틀). 이어 하면 멈춤 시트부터 보이고, 다시 움직일 때 1초 동안 맞지 않는다.

### D. 화면
- 위 줄 왼쪽 "단계 2 · 대장", 오른쪽 점수(20 굵게). 판, 아래 남은 비행기와 폭탄 버튼(60), 안내 한 줄. 판과 그 아래 어디를 밀어도 움직인다. 첫 손가락이 운전하고 다른 손가락으로 폭탄을 누를 수 있다.
- 키보드: 화살표(누르고 있기), Space 폭탄, P·Esc 멈춤. '동작 줄이기'면 구름이 흐르지 않는다.
- 화면 읽기 예외는 `accessibility.md`에 적는다.

### E. 테스트
- 엔진: 규칙마다, 씨앗별 봇이 1단계를 깰 수 있음, 가만히 있으면 끝남, 무작위 입력, 저장 왕복·손상 저장.
- 화면: 시작·밀기·두 손가락·폭탄·멈춤·이어 하기·끝·다시 하기, 크기×글자×언어 넘침. 통합: 8개 게임 이어 하기.

### F. 계획 확인에서 정한 것
- 대장이 있는 동안은 단계 시계와 적 생성을 멈춘다(시간 끌기로 점수를 모을 수 없게). 같은 걸음에 대장과 내가 함께 맞으면 대장이 먼저 쓰러지고 총알이 사라진다.
- 1초 보호는 저장에서 이어 할 때 한 번만 준다(멈춤을 거듭해 계속 안 맞는 것을 막음).
- 저장에는 남은 비행기·폭탄·총알 줄·남은 보호 시간·떨어뜨린 수·적과 대장의 체력과 시간까지 넣는다. NaN·범위 밖·너무 긴 목록은 버린다.
- 시간은 정수로 쌓는다(ms×60이 1000이 될 때마다 한 걸음). 한 번에 따라잡는 시간은 최대 100ms. 단계 길이는 `GameClock`이 아니라 엔진 걸음으로 잰다. `Timer`는 쓰지 않는다.
- 손가락은 `Listener`로 하나씩 따라가고, 폭탄을 누른 손가락은 운전하지 않는다. 멈춤·끝·새 판에서 눌린 키와 손가락을 비운다. 안내 한 줄도 미는 영역 안에 둔다.
- 끝난 뒤(`isOver`)에는 규칙 시트를 열지 않는다(결과 카드와 겹치지 않게, 공통 틀).
- 글: 이름 비행기 슈팅 / Plane Shooter, 설명 "총알을 피하며 적을 맞혀요" / "Dodge shots, hit planes", 안내 "화면을 밀면 움직여요" / "Slide anywhere to fly".

## M9 계획 — 효과음과 음악

- 소리는 사용자가 듣고 고른 것만 쓴다. 모두 CC0이고 출처는 `assets/audio/CREDITS.txt`.
- 새 패키지 없이 `MethodChannel`(`app.mie.game/sound`) 하나로 iOS(AVAudioPlayer)와 Android(SoundPool·MediaPlayer)를 부른다. 권한과 네트워크는 쓰지 않는다.
- 조용한 게임 여섯은 Contemplation과 November Snow를 번갈아(첫 곡은 게임마다 바뀜), 비행기 슈팅은 Out There, 마지막 게임은 Chase!. 홈과 설정은 조용하다(제안).
- 멈춤 시트(이어지는 난이도 시트 포함)·앱 가림·나가기에서 음악이 그친다. 다른 앱의 음악이 나고 있으면 틀지 않는다.
- 메뉴 버튼은 모두 `AppScope.withTap`으로 같은 소리를 낸다. 판이 끝날 때는 끝나는 소리 하나만 낸다.
- 검정 기록: `docs/qa/m9-audit.md`.
