# M4 검정 기록 (검정 스레드)

2026-12-22. PR #5 `m4-solitaire-omok` 검정. 대상: `git diff origin/main...m4-solitaire-omok`(솔리테어 엔진·배치·판·페이지, 오목 엔진·컴퓨터·판·페이지, GameScaffold `infoBar`, `finishGame(showNewBest)`, 카드 뒷면·화점 색, l10n, 테스트, 통합 테스트). Figma 14(4:199)·15(4:330) 스크린샷과 앱 렌더(393×852, Inter 글꼴 실음)를 비교했다.

## 요약

- 점검한 관점: **3054개** (OK 3037, FIXED 4, NOTE 13, FAIL 0). FIXED 4줄은 아래 문제 두 개의 여러 면이다.
- 묶음과 확인 방법:
  - 솔리테어 엔진 동작 7 × 상태 15 × 속성 12 = 1260: 계획 글만 보고 따로 짠 **기준 엔진**(`Ref`: 더미마다 (카드, 앞면) 목록, 되돌리기는 상태 통째 복사본, 카드 무늬·숫자도 따로 계산)과 600판 × 최대 600동작 무작위 대조(덱 넘김·다시 뒤집기·탭·맞는 옮기기·아무 세 값·되돌리기·자동 정리, 절반은 모으는 곳·뒷면 드러내기를 먼저 고르는 판). 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13) × (자리 −1~20) × (도착 −1~13) **모든 조합**의 `canMove`·`autoTarget` 대조, 52장 보존·열 규칙. 덮임 표로 14가지 경우(모으는 곳/열/빈 열 탭, 버림·열·모으는 곳 출발, 다시 뒤집기, 자동 정리 등)를 실제로 지나감 확인. 되돌리기 끝까지 = 처음 배치(200판), 되돌리기 상한 1000, 저장 왕복 후 되돌리기까지 기준과 같음(300판).
  - 탭 우선순위 48, 저장 78(퍼징 20000번 + 되돌리기 목록 망가뜨리기 5000번), 배치·hit 180(크기 4 × 80판 × 점 400개를 그리는 순서 기준 계산·계획 B-5 놓을 곳 정의와 대조), 입력 × 조건 128.
  - 오목 승리 판정 720(4방향 × 줄 5~9 × 모든 시작 칸(가장자리·모서리 포함) × 두 색), 엔진 86(판 전체를 훑는 기준과 400판 매 수 대조, 비김 무늬를 무작위 순서로 200개, 퍼징 20000번).
  - 오목 컴퓨터 108: 계획 B-7 글대로 따로 짠 **기준 컴퓨터**와 1500판 × 세 난이도가 같은 수(쉬움은 무작위 호출 순서까지). 바로 다섯 만들기는 모든 난이도·seed가 늘 고르고, 보통·어려움은 다섯 위협을 늘 막음(3000판 × seed 6). 컴퓨터 대국 300판 늘 빈칸, 엔진을 바꾸지 않음, 결정적. 시간: 어려움 200판(돌 40~120) 평균 < 20ms·최대 < 100ms 통과.
  - 오목 판 입력 45, 생각 타이머 14사건 × 5 = 70, 결과 지연 2게임 × 10사건 × 5 = 100, 크기·글자 36, l10n 138, 디자인 23, 상표·보안·빌드 25, 메모 9.
  - 같은 성격으로 묶은 칸(예: 이긴 판의 각 동작, 끝난 판에서 닿을 수 없는 사건)은 대표 테스트 + 코드 읽기로 확인했고 표의 "확인 방법"에 그대로 적었다.
- 새 시험 파일: `test/solitaire_audit_test.dart`, `test/omok_audit_test.dart`, `test/m4_audit_page_test.dart`.
- 실행: `flutter gen-l10n` 후 diff 없음, `dart format`(0 changed), `flutter analyze`(No issues), `flutter test`(전부 통과), Linux 통합 테스트 7개(`app_flow`·`blocks_flow`·`merge_flow`·`mines_flow`·`omok_flow`·`solitaire_flow`·`sudoku_flow`, xvfb) 통과.

### 찾아서 고친 문제 (FIXED)

1. **솔리테어 끌기가 손가락을 댄 카드가 아니라 끌기 문턱(약 18~36px)만큼 움직인 자리의 카드를 잡았다** — `SolitaireBoard`의 `GestureDetector`가 기본값 `DragStartBehavior.start`라 `onPanStart`의 위치가 손가락이 문턱을 넘은 뒤의 자리였다. 열의 앞면 띠는 24px(뒷면 12px)라, 가운데 카드를 잡고 위로 끌면 그 위 카드(더 많은 묶음, 또는 뒷면이라 끌기 무시)가 잡히고, 맨 위 카드 왼쪽 끝을 잡고 왼쪽으로 끌면 옆 열 카드가 잡혔다. 또 카드가 손가락보다 문턱만큼 뒤처져 그려지고 놓을 곳도 그만큼 어긋났다.
   → **FIXED**: `dragStartBehavior: DragStartBehavior.down`(시작 자리 = 손가락을 댄 곳, 문턱 이동량도 첫 업데이트에 들어가 카드가 손가락을 정확히 따라감).
   회귀 테스트(`m4_audit_page_test` '솔리테어 끌기: 손가락을 댄 카드가 잡힌다'): "열 가운데 앞면 카드 띠(24px)를 잡고 위로 먼저 움직여도 그 카드부터 묶음이 간다", "맨 위 카드 왼쪽 끝을 잡고 왼쪽으로 끌어도 그 카드가 잡히고, 카드는 손가락을 따라간다". 둘 다 고치기 전 코드에서 실패함을 확인.
2. **`fromJson`의 되돌리기 검사가 "되돌리면 열 맨 위가 뒷면이 되는" 거짓 기록을 통과시켰다** — `_applyUndo`가 도착 열에서 count장을 뺄 때 `남은 장수 < 뒷면 장수`만 막고 `남은 장수 == 뒷면 장수 > 0`(맨 위가 뒷면)을 막지 않았다. 손상·조작된 저장을 읽으면 되돌린 뒤 뒷면 카드가 맨 위에 남아 영영 뒤집히지 않고, 그 상태를 저장하면 다음 실행 때 `fromJson`이 판 전체를 버린다(진행 유실). 실제 놀이로 만든 기록에서는 생기지 않음.
   → **FIXED**: 그 경우도 맞지 않는 기록으로 보아 되돌리기만 비운다(판은 살림).
   회귀 테스트(`solitaire_audit_test`): "회귀: 되돌리면 열 맨 위가 뒷면이 되는 거짓 되돌리기 기록은 fromJson이 버린다"(고치기 전 실패 확인) + "fromJson 되돌리기 검사"(5000번 망가뜨려, 살린 되돌리기는 끝까지 되며 매번 규칙을 지킴 — 고치기 전 실패).
- 그 밖에는 없음. 솔리테어 엔진은 기준 엔진과 수십만 동작 동안 한 번도 어긋나지 않았다(이동 합법성 전부, 탭 우선순위 4단계, 다시 뒤집기 순서, 되돌리기, 이동 수, 자동 정리 = 늘 이김·이동 수 = 남은 카드·날아간 순서가 모으는 곳 규칙대로, 이김 판정). 오목 엔진·컴퓨터도 기준과 같았다. 생각 타이머·결과 지연에서 멈춘 동안 두기, 기록 빠짐·두 번, 끝난 저장 부활, 결과 카드 위 멈춤 시트를 찾지 못했다.
- 의심했다가 아님을 확인한 것: "멈춤 시트가 떠 있을 때 키보드 U로 되돌리기" — 시트가 초점을 가져가 판에 닿지 않음(테스트). "생각 중 멈춤 → 새 게임 → 새 판에서 옛 타이머가 백을 둠" — `_start`가 타이머를 취소하고 `onPausedChanged(false)`는 흑 차례라 아무것도 안 함(테스트). "멈춤·계속하기를 350ms 안에 연타하면 백이 두 번" — 다시 걸 때 이전 타이머를 취소(테스트). "자동 정리 안전 상한 52×26이 모자람" — 덱·버림 24장이면 넘기기 합이 400번 아래(3000판 테스트에서 늘 이김). 상표: lib·arb·생성 l10n·통합 테스트에 ♠♥♦♣·Klondike·클론다이크·렌주·Gomoku 없음.

### 남긴 메모 (NOTE)

- `SolitaireBoard` — 끌기 중 다른 손가락으로 되돌리기·키보드 동작: 엔진이 놓기를 다시 검사하므로 판은 망가지지 않음(잘못된 놓기는 무시). 끄는 묶음 그림만 잠깐 어긋날 수 있음
- `chooseOmokMove` — 쉬움의 실제 막기 비율 약 80%(계획 글 "막기 50%"): 계획 B-7 ③(위 3개 중 무작위)에 막는 칸이 대개 들어감. 계획 그대로이고 기준과 같음. 난이도 감각은 M5에서 볼 수 있음(표에서 4줄)
- `OmokPageState` — inactive(숨김 없이 잠깐 가려짐) 동안 컴퓨터가 둘 수 있음: 턴제라 pauseOnInactive false. 저장은 맞게 됨(테스트)
- `_end` — 결과 카드 전(600ms) 앱 프로세스가 죽으면 그 판 기록은 없음: M3와 같음, 되살아나는 것보다 안전
- `SolitairePage` — "더 옮길 카드 없음" 안내·짐 없음: 계획 A-8 범위 밖
- `SolitaireLayout` — 판 높이가 아주 낮으면(약 300 미만) 19장 열이 판 아래를 넘을 수 있음: 간격 하한 때문, 계획 A-6대로 M5 예외
- `OmokBoard` — 320 폭 두 번 눌러 두기, 칸 20.8 < 44: 계획 A-5 M5 접근성 예외
- `SolitaireBoard` — 화면 읽기로 끌기 대상 고르기 없음(탭 자동 이동만): 계획 B-5
- `ci` — GitHub Actions 결제 문제로 CI 안 돎: 로컬 관문으로 대신

## 점검 표

| ID | 영역 | 관점 | 대상 | 결과 | 확인 방법 |
|---|---|---|---|---|---|
| M4-0001 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0002 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0003 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0004 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0005 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0006 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0007 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0008 | 솔리테어 엔진 | drawOrRecycle · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0009 | 솔리테어 엔진 | drawOrRecycle · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0010 | 솔리테어 엔진 | drawOrRecycle · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0011 | 솔리테어 엔진 | drawOrRecycle · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0012 | 솔리테어 엔진 | drawOrRecycle · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0013 | 솔리테어 엔진 | drawOrRecycle · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0014 | 솔리테어 엔진 | drawOrRecycle · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0015 | 솔리테어 엔진 | drawOrRecycle · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0016 | 솔리테어 엔진 | drawOrRecycle · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0017 | 솔리테어 엔진 | drawOrRecycle · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0018 | 솔리테어 엔진 | drawOrRecycle · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0019 | 솔리테어 엔진 | drawOrRecycle · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0020 | 솔리테어 엔진 | drawOrRecycle · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0021 | 솔리테어 엔진 | drawOrRecycle · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0022 | 솔리테어 엔진 | drawOrRecycle · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0023 | 솔리테어 엔진 | drawOrRecycle · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0024 | 솔리테어 엔진 | drawOrRecycle · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0025 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0026 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0027 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0028 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0029 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0030 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0031 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0032 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0033 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0034 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0035 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0036 | 솔리테어 엔진 | drawOrRecycle · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0037 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0038 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0039 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0040 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0041 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0042 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0043 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0044 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0045 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0046 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0047 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0048 | 솔리테어 엔진 | drawOrRecycle · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0049 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0050 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0051 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0052 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0053 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0054 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0055 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0056 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0057 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0058 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0059 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0060 | 솔리테어 엔진 | drawOrRecycle · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0061 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0062 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0063 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0064 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0065 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0066 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0067 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0068 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0069 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0070 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0071 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0072 | 솔리테어 엔진 | drawOrRecycle · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0073 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0074 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0075 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0076 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0077 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0078 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0079 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0080 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0081 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0082 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0083 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0084 | 솔리테어 엔진 | drawOrRecycle · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0085 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0086 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0087 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0088 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0089 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0090 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0091 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0092 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0093 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0094 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0095 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0096 | 솔리테어 엔진 | drawOrRecycle · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0097 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0098 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0099 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0100 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0101 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0102 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0103 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0104 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0105 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0106 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0107 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0108 | 솔리테어 엔진 | drawOrRecycle · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0109 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0110 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0111 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0112 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0113 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0114 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0115 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0116 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0117 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0118 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0119 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0120 | 솔리테어 엔진 | drawOrRecycle · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0121 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0122 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0123 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0124 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0125 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0126 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0127 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0128 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0129 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0130 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0131 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0132 | 솔리테어 엔진 | drawOrRecycle · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0133 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0134 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0135 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0136 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0137 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0138 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0139 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0140 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0141 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0142 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0143 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0144 | 솔리테어 엔진 | drawOrRecycle · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0145 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0146 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0147 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0148 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0149 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0150 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0151 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0152 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0153 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0154 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0155 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0156 | 솔리테어 엔진 | drawOrRecycle · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0157 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0158 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0159 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0160 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0161 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0162 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0163 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0164 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0165 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0166 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0167 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0168 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0169 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0170 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0171 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0172 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0173 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0174 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0175 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0176 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0177 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0178 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0179 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0180 | 솔리테어 엔진 | drawOrRecycle · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0181 | 솔리테어 엔진 | move · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0182 | 솔리테어 엔진 | move · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0183 | 솔리테어 엔진 | move · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0184 | 솔리테어 엔진 | move · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0185 | 솔리테어 엔진 | move · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0186 | 솔리테어 엔진 | move · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0187 | 솔리테어 엔진 | move · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0188 | 솔리테어 엔진 | move · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0189 | 솔리테어 엔진 | move · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0190 | 솔리테어 엔진 | move · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0191 | 솔리테어 엔진 | move · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0192 | 솔리테어 엔진 | move · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0193 | 솔리테어 엔진 | move · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0194 | 솔리테어 엔진 | move · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0195 | 솔리테어 엔진 | move · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0196 | 솔리테어 엔진 | move · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0197 | 솔리테어 엔진 | move · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0198 | 솔리테어 엔진 | move · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0199 | 솔리테어 엔진 | move · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0200 | 솔리테어 엔진 | move · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0201 | 솔리테어 엔진 | move · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0202 | 솔리테어 엔진 | move · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0203 | 솔리테어 엔진 | move · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0204 | 솔리테어 엔진 | move · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0205 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0206 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0207 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0208 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0209 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0210 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0211 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0212 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0213 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0214 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0215 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0216 | 솔리테어 엔진 | move · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0217 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0218 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0219 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0220 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0221 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0222 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0223 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0224 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0225 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0226 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0227 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0228 | 솔리테어 엔진 | move · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0229 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0230 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0231 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0232 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0233 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0234 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0235 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0236 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0237 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0238 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0239 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0240 | 솔리테어 엔진 | move · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0241 | 솔리테어 엔진 | move · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0242 | 솔리테어 엔진 | move · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0243 | 솔리테어 엔진 | move · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0244 | 솔리테어 엔진 | move · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0245 | 솔리테어 엔진 | move · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0246 | 솔리테어 엔진 | move · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0247 | 솔리테어 엔진 | move · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0248 | 솔리테어 엔진 | move · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0249 | 솔리테어 엔진 | move · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0250 | 솔리테어 엔진 | move · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0251 | 솔리테어 엔진 | move · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0252 | 솔리테어 엔진 | move · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0253 | 솔리테어 엔진 | move · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0254 | 솔리테어 엔진 | move · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0255 | 솔리테어 엔진 | move · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0256 | 솔리테어 엔진 | move · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0257 | 솔리테어 엔진 | move · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0258 | 솔리테어 엔진 | move · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0259 | 솔리테어 엔진 | move · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0260 | 솔리테어 엔진 | move · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0261 | 솔리테어 엔진 | move · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0262 | 솔리테어 엔진 | move · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0263 | 솔리테어 엔진 | move · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0264 | 솔리테어 엔진 | move · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0265 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0266 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0267 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0268 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0269 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0270 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0271 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0272 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0273 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0274 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0275 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0276 | 솔리테어 엔진 | move · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0277 | 솔리테어 엔진 | move · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0278 | 솔리테어 엔진 | move · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0279 | 솔리테어 엔진 | move · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0280 | 솔리테어 엔진 | move · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0281 | 솔리테어 엔진 | move · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0282 | 솔리테어 엔진 | move · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0283 | 솔리테어 엔진 | move · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0284 | 솔리테어 엔진 | move · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0285 | 솔리테어 엔진 | move · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0286 | 솔리테어 엔진 | move · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0287 | 솔리테어 엔진 | move · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0288 | 솔리테어 엔진 | move · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0289 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0290 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0291 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0292 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0293 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0294 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0295 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0296 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0297 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0298 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0299 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0300 | 솔리테어 엔진 | move · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0301 | 솔리테어 엔진 | move · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0302 | 솔리테어 엔진 | move · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0303 | 솔리테어 엔진 | move · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0304 | 솔리테어 엔진 | move · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0305 | 솔리테어 엔진 | move · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0306 | 솔리테어 엔진 | move · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0307 | 솔리테어 엔진 | move · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0308 | 솔리테어 엔진 | move · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0309 | 솔리테어 엔진 | move · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0310 | 솔리테어 엔진 | move · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0311 | 솔리테어 엔진 | move · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0312 | 솔리테어 엔진 | move · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0313 | 솔리테어 엔진 | move · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0314 | 솔리테어 엔진 | move · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0315 | 솔리테어 엔진 | move · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0316 | 솔리테어 엔진 | move · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0317 | 솔리테어 엔진 | move · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0318 | 솔리테어 엔진 | move · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0319 | 솔리테어 엔진 | move · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0320 | 솔리테어 엔진 | move · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0321 | 솔리테어 엔진 | move · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0322 | 솔리테어 엔진 | move · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0323 | 솔리테어 엔진 | move · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0324 | 솔리테어 엔진 | move · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0325 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0326 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0327 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0328 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0329 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0330 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0331 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0332 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0333 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0334 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0335 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0336 | 솔리테어 엔진 | move · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0337 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0338 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0339 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0340 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0341 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0342 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0343 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0344 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0345 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0346 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0347 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0348 | 솔리테어 엔진 | move · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0349 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0350 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0351 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0352 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0353 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0354 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0355 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0356 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0357 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0358 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0359 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0360 | 솔리테어 엔진 | move · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0361 | 솔리테어 엔진 | tap · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0362 | 솔리테어 엔진 | tap · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0363 | 솔리테어 엔진 | tap · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0364 | 솔리테어 엔진 | tap · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0365 | 솔리테어 엔진 | tap · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0366 | 솔리테어 엔진 | tap · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0367 | 솔리테어 엔진 | tap · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0368 | 솔리테어 엔진 | tap · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0369 | 솔리테어 엔진 | tap · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0370 | 솔리테어 엔진 | tap · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0371 | 솔리테어 엔진 | tap · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0372 | 솔리테어 엔진 | tap · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0373 | 솔리테어 엔진 | tap · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0374 | 솔리테어 엔진 | tap · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0375 | 솔리테어 엔진 | tap · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0376 | 솔리테어 엔진 | tap · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0377 | 솔리테어 엔진 | tap · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0378 | 솔리테어 엔진 | tap · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0379 | 솔리테어 엔진 | tap · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0380 | 솔리테어 엔진 | tap · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0381 | 솔리테어 엔진 | tap · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0382 | 솔리테어 엔진 | tap · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0383 | 솔리테어 엔진 | tap · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0384 | 솔리테어 엔진 | tap · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0385 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0386 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0387 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0388 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0389 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0390 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0391 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0392 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0393 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0394 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0395 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0396 | 솔리테어 엔진 | tap · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0397 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0398 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0399 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0400 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0401 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0402 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0403 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0404 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0405 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0406 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0407 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0408 | 솔리테어 엔진 | tap · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0409 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0410 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0411 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0412 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0413 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0414 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0415 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0416 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0417 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0418 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0419 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0420 | 솔리테어 엔진 | tap · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0421 | 솔리테어 엔진 | tap · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0422 | 솔리테어 엔진 | tap · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0423 | 솔리테어 엔진 | tap · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0424 | 솔리테어 엔진 | tap · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0425 | 솔리테어 엔진 | tap · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0426 | 솔리테어 엔진 | tap · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0427 | 솔리테어 엔진 | tap · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0428 | 솔리테어 엔진 | tap · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0429 | 솔리테어 엔진 | tap · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0430 | 솔리테어 엔진 | tap · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0431 | 솔리테어 엔진 | tap · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0432 | 솔리테어 엔진 | tap · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0433 | 솔리테어 엔진 | tap · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0434 | 솔리테어 엔진 | tap · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0435 | 솔리테어 엔진 | tap · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0436 | 솔리테어 엔진 | tap · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0437 | 솔리테어 엔진 | tap · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0438 | 솔리테어 엔진 | tap · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0439 | 솔리테어 엔진 | tap · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0440 | 솔리테어 엔진 | tap · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0441 | 솔리테어 엔진 | tap · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0442 | 솔리테어 엔진 | tap · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0443 | 솔리테어 엔진 | tap · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0444 | 솔리테어 엔진 | tap · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0445 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0446 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0447 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0448 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0449 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0450 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0451 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0452 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0453 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0454 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0455 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0456 | 솔리테어 엔진 | tap · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0457 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0458 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0459 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0460 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0461 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0462 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0463 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0464 | 솔리테어 엔진 | tap · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0465 | 솔리테어 엔진 | tap · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0466 | 솔리테어 엔진 | tap · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0467 | 솔리테어 엔진 | tap · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0468 | 솔리테어 엔진 | tap · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0469 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0470 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0471 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0472 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0473 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0474 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0475 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0476 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0477 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0478 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0479 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0480 | 솔리테어 엔진 | tap · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0481 | 솔리테어 엔진 | tap · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0482 | 솔리테어 엔진 | tap · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0483 | 솔리테어 엔진 | tap · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0484 | 솔리테어 엔진 | tap · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0485 | 솔리테어 엔진 | tap · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0486 | 솔리테어 엔진 | tap · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0487 | 솔리테어 엔진 | tap · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0488 | 솔리테어 엔진 | tap · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0489 | 솔리테어 엔진 | tap · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0490 | 솔리테어 엔진 | tap · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0491 | 솔리테어 엔진 | tap · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0492 | 솔리테어 엔진 | tap · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0493 | 솔리테어 엔진 | tap · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0494 | 솔리테어 엔진 | tap · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0495 | 솔리테어 엔진 | tap · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0496 | 솔리테어 엔진 | tap · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0497 | 솔리테어 엔진 | tap · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0498 | 솔리테어 엔진 | tap · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0499 | 솔리테어 엔진 | tap · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0500 | 솔리테어 엔진 | tap · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0501 | 솔리테어 엔진 | tap · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0502 | 솔리테어 엔진 | tap · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0503 | 솔리테어 엔진 | tap · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0504 | 솔리테어 엔진 | tap · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0505 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0506 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0507 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0508 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0509 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0510 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0511 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0512 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0513 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0514 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0515 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0516 | 솔리테어 엔진 | tap · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0517 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0518 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0519 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0520 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0521 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0522 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0523 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0524 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0525 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0526 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0527 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0528 | 솔리테어 엔진 | tap · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0529 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0530 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0531 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0532 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0533 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0534 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0535 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0536 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0537 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0538 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0539 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0540 | 솔리테어 엔진 | tap · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0541 | 솔리테어 엔진 | autoTarget · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0542 | 솔리테어 엔진 | autoTarget · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0543 | 솔리테어 엔진 | autoTarget · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0544 | 솔리테어 엔진 | autoTarget · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0545 | 솔리테어 엔진 | autoTarget · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0546 | 솔리테어 엔진 | autoTarget · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0547 | 솔리테어 엔진 | autoTarget · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0548 | 솔리테어 엔진 | autoTarget · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0549 | 솔리테어 엔진 | autoTarget · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0550 | 솔리테어 엔진 | autoTarget · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0551 | 솔리테어 엔진 | autoTarget · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0552 | 솔리테어 엔진 | autoTarget · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0553 | 솔리테어 엔진 | autoTarget · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0554 | 솔리테어 엔진 | autoTarget · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0555 | 솔리테어 엔진 | autoTarget · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0556 | 솔리테어 엔진 | autoTarget · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0557 | 솔리테어 엔진 | autoTarget · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0558 | 솔리테어 엔진 | autoTarget · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0559 | 솔리테어 엔진 | autoTarget · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0560 | 솔리테어 엔진 | autoTarget · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0561 | 솔리테어 엔진 | autoTarget · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0562 | 솔리테어 엔진 | autoTarget · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0563 | 솔리테어 엔진 | autoTarget · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0564 | 솔리테어 엔진 | autoTarget · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0565 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0566 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0567 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0568 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0569 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0570 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0571 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0572 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0573 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0574 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0575 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0576 | 솔리테어 엔진 | autoTarget · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0577 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0578 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0579 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0580 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0581 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0582 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0583 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0584 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0585 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0586 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0587 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0588 | 솔리테어 엔진 | autoTarget · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0589 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0590 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0591 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0592 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0593 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0594 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0595 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0596 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0597 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0598 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0599 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0600 | 솔리테어 엔진 | autoTarget · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0601 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0602 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0603 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0604 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0605 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0606 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0607 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0608 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0609 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0610 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0611 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0612 | 솔리테어 엔진 | autoTarget · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0613 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0614 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0615 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0616 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0617 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0618 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0619 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0620 | 솔리테어 엔진 | autoTarget · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0621 | 솔리테어 엔진 | autoTarget · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0622 | 솔리테어 엔진 | autoTarget · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0623 | 솔리테어 엔진 | autoTarget · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0624 | 솔리테어 엔진 | autoTarget · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0625 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0626 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0627 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0628 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0629 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0630 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0631 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0632 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0633 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0634 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0635 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0636 | 솔리테어 엔진 | autoTarget · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0637 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0638 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0639 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0640 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0641 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0642 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0643 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0644 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0645 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0646 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0647 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0648 | 솔리테어 엔진 | autoTarget · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0649 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0650 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0651 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0652 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0653 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0654 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0655 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0656 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0657 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0658 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0659 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0660 | 솔리테어 엔진 | autoTarget · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0661 | 솔리테어 엔진 | autoTarget · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0662 | 솔리테어 엔진 | autoTarget · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0663 | 솔리테어 엔진 | autoTarget · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0664 | 솔리테어 엔진 | autoTarget · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0665 | 솔리테어 엔진 | autoTarget · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0666 | 솔리테어 엔진 | autoTarget · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0667 | 솔리테어 엔진 | autoTarget · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0668 | 솔리테어 엔진 | autoTarget · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0669 | 솔리테어 엔진 | autoTarget · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0670 | 솔리테어 엔진 | autoTarget · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0671 | 솔리테어 엔진 | autoTarget · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0672 | 솔리테어 엔진 | autoTarget · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0673 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0674 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0675 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0676 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0677 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0678 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0679 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0680 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0681 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0682 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0683 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0684 | 솔리테어 엔진 | autoTarget · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0685 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0686 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0687 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0688 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0689 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0690 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0691 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0692 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0693 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0694 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0695 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0696 | 솔리테어 엔진 | autoTarget · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0697 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0698 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0699 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0700 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0701 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0702 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0703 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0704 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0705 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0706 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0707 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0708 | 솔리테어 엔진 | autoTarget · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0709 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0710 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0711 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0712 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0713 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0714 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0715 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0716 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0717 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0718 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0719 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0720 | 솔리테어 엔진 | autoTarget · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0721 | 솔리테어 엔진 | canMove · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0722 | 솔리테어 엔진 | canMove · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0723 | 솔리테어 엔진 | canMove · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0724 | 솔리테어 엔진 | canMove · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0725 | 솔리테어 엔진 | canMove · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0726 | 솔리테어 엔진 | canMove · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0727 | 솔리테어 엔진 | canMove · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0728 | 솔리테어 엔진 | canMove · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0729 | 솔리테어 엔진 | canMove · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0730 | 솔리테어 엔진 | canMove · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0731 | 솔리테어 엔진 | canMove · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0732 | 솔리테어 엔진 | canMove · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0733 | 솔리테어 엔진 | canMove · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0734 | 솔리테어 엔진 | canMove · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0735 | 솔리테어 엔진 | canMove · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0736 | 솔리테어 엔진 | canMove · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0737 | 솔리테어 엔진 | canMove · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0738 | 솔리테어 엔진 | canMove · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0739 | 솔리테어 엔진 | canMove · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0740 | 솔리테어 엔진 | canMove · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0741 | 솔리테어 엔진 | canMove · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0742 | 솔리테어 엔진 | canMove · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0743 | 솔리테어 엔진 | canMove · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0744 | 솔리테어 엔진 | canMove · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0745 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0746 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0747 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0748 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0749 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0750 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0751 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0752 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0753 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0754 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0755 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0756 | 솔리테어 엔진 | canMove · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0757 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0758 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0759 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0760 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0761 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0762 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0763 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0764 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0765 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0766 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0767 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0768 | 솔리테어 엔진 | canMove · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0769 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0770 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0771 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0772 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0773 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0774 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0775 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0776 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0777 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0778 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0779 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0780 | 솔리테어 엔진 | canMove · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0781 | 솔리테어 엔진 | canMove · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0782 | 솔리테어 엔진 | canMove · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0783 | 솔리테어 엔진 | canMove · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0784 | 솔리테어 엔진 | canMove · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0785 | 솔리테어 엔진 | canMove · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0786 | 솔리테어 엔진 | canMove · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0787 | 솔리테어 엔진 | canMove · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0788 | 솔리테어 엔진 | canMove · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0789 | 솔리테어 엔진 | canMove · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0790 | 솔리테어 엔진 | canMove · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0791 | 솔리테어 엔진 | canMove · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0792 | 솔리테어 엔진 | canMove · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0793 | 솔리테어 엔진 | canMove · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0794 | 솔리테어 엔진 | canMove · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0795 | 솔리테어 엔진 | canMove · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0796 | 솔리테어 엔진 | canMove · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0797 | 솔리테어 엔진 | canMove · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0798 | 솔리테어 엔진 | canMove · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0799 | 솔리테어 엔진 | canMove · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0800 | 솔리테어 엔진 | canMove · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0801 | 솔리테어 엔진 | canMove · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0802 | 솔리테어 엔진 | canMove · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0803 | 솔리테어 엔진 | canMove · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0804 | 솔리테어 엔진 | canMove · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0805 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0806 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0807 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0808 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0809 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0810 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0811 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0812 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0813 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0814 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0815 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0816 | 솔리테어 엔진 | canMove · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0817 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0818 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0819 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0820 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0821 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0822 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0823 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0824 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0825 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0826 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0827 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0828 | 솔리테어 엔진 | canMove · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0829 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0830 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0831 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0832 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0833 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0834 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0835 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0836 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0837 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0838 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0839 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0840 | 솔리테어 엔진 | canMove · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0841 | 솔리테어 엔진 | canMove · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0842 | 솔리테어 엔진 | canMove · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0843 | 솔리테어 엔진 | canMove · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0844 | 솔리테어 엔진 | canMove · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0845 | 솔리테어 엔진 | canMove · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0846 | 솔리테어 엔진 | canMove · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0847 | 솔리테어 엔진 | canMove · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0848 | 솔리테어 엔진 | canMove · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0849 | 솔리테어 엔진 | canMove · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0850 | 솔리테어 엔진 | canMove · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0851 | 솔리테어 엔진 | canMove · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0852 | 솔리테어 엔진 | canMove · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-0853 | 솔리테어 엔진 | canMove · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0854 | 솔리테어 엔진 | canMove · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0855 | 솔리테어 엔진 | canMove · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0856 | 솔리테어 엔진 | canMove · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0857 | 솔리테어 엔진 | canMove · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0858 | 솔리테어 엔진 | canMove · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0859 | 솔리테어 엔진 | canMove · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0860 | 솔리테어 엔진 | canMove · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0861 | 솔리테어 엔진 | canMove · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0862 | 솔리테어 엔진 | canMove · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0863 | 솔리테어 엔진 | canMove · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0864 | 솔리테어 엔진 | canMove · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0865 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0866 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0867 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0868 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0869 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0870 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0871 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0872 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0873 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0874 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0875 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0876 | 솔리테어 엔진 | canMove · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-0877 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0878 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0879 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0880 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0881 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0882 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0883 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0884 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0885 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0886 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0887 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0888 | 솔리테어 엔진 | canMove · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0889 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0890 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0891 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0892 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0893 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0894 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0895 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0896 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0897 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0898 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0899 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0900 | 솔리테어 엔진 | canMove · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-0901 | 솔리테어 엔진 | undo · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0902 | 솔리테어 엔진 | undo · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0903 | 솔리테어 엔진 | undo · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0904 | 솔리테어 엔진 | undo · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0905 | 솔리테어 엔진 | undo · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0906 | 솔리테어 엔진 | undo · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0907 | 솔리테어 엔진 | undo · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0908 | 솔리테어 엔진 | undo · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0909 | 솔리테어 엔진 | undo · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0910 | 솔리테어 엔진 | undo · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0911 | 솔리테어 엔진 | undo · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0912 | 솔리테어 엔진 | undo · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0913 | 솔리테어 엔진 | undo · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0914 | 솔리테어 엔진 | undo · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0915 | 솔리테어 엔진 | undo · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0916 | 솔리테어 엔진 | undo · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0917 | 솔리테어 엔진 | undo · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0918 | 솔리테어 엔진 | undo · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0919 | 솔리테어 엔진 | undo · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0920 | 솔리테어 엔진 | undo · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0921 | 솔리테어 엔진 | undo · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0922 | 솔리테어 엔진 | undo · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0923 | 솔리테어 엔진 | undo · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0924 | 솔리테어 엔진 | undo · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0925 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0926 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0927 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0928 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0929 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0930 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0931 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0932 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0933 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0934 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0935 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0936 | 솔리테어 엔진 | undo · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0937 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0938 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0939 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0940 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0941 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0942 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0943 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0944 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0945 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0946 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0947 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0948 | 솔리테어 엔진 | undo · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0949 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0950 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0951 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0952 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0953 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0954 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0955 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0956 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0957 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0958 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0959 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0960 | 솔리테어 엔진 | undo · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0961 | 솔리테어 엔진 | undo · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0962 | 솔리테어 엔진 | undo · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0963 | 솔리테어 엔진 | undo · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0964 | 솔리테어 엔진 | undo · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0965 | 솔리테어 엔진 | undo · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0966 | 솔리테어 엔진 | undo · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0967 | 솔리테어 엔진 | undo · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0968 | 솔리테어 엔진 | undo · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0969 | 솔리테어 엔진 | undo · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0970 | 솔리테어 엔진 | undo · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0971 | 솔리테어 엔진 | undo · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0972 | 솔리테어 엔진 | undo · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0973 | 솔리테어 엔진 | undo · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0974 | 솔리테어 엔진 | undo · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0975 | 솔리테어 엔진 | undo · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0976 | 솔리테어 엔진 | undo · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0977 | 솔리테어 엔진 | undo · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0978 | 솔리테어 엔진 | undo · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0979 | 솔리테어 엔진 | undo · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0980 | 솔리테어 엔진 | undo · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0981 | 솔리테어 엔진 | undo · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0982 | 솔리테어 엔진 | undo · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0983 | 솔리테어 엔진 | undo · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0984 | 솔리테어 엔진 | undo · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0985 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0986 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0987 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0988 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0989 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0990 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0991 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0992 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0993 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0994 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0995 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0996 | 솔리테어 엔진 | undo · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0997 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0998 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-0999 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1000 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1001 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1002 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1003 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1004 | 솔리테어 엔진 | undo · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1005 | 솔리테어 엔진 | undo · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1006 | 솔리테어 엔진 | undo · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1007 | 솔리테어 엔진 | undo · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1008 | 솔리테어 엔진 | undo · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1009 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1010 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1011 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1012 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1013 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1014 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1015 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1016 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1017 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1018 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1019 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1020 | 솔리테어 엔진 | undo · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1021 | 솔리테어 엔진 | undo · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1022 | 솔리테어 엔진 | undo · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1023 | 솔리테어 엔진 | undo · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1024 | 솔리테어 엔진 | undo · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1025 | 솔리테어 엔진 | undo · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1026 | 솔리테어 엔진 | undo · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1027 | 솔리테어 엔진 | undo · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1028 | 솔리테어 엔진 | undo · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1029 | 솔리테어 엔진 | undo · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1030 | 솔리테어 엔진 | undo · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1031 | 솔리테어 엔진 | undo · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1032 | 솔리테어 엔진 | undo · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1033 | 솔리테어 엔진 | undo · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1034 | 솔리테어 엔진 | undo · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1035 | 솔리테어 엔진 | undo · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1036 | 솔리테어 엔진 | undo · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1037 | 솔리테어 엔진 | undo · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1038 | 솔리테어 엔진 | undo · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1039 | 솔리테어 엔진 | undo · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1040 | 솔리테어 엔진 | undo · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1041 | 솔리테어 엔진 | undo · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1042 | 솔리테어 엔진 | undo · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1043 | 솔리테어 엔진 | undo · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1044 | 솔리테어 엔진 | undo · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1045 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1046 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1047 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1048 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1049 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1050 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1051 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1052 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1053 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1054 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1055 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1056 | 솔리테어 엔진 | undo · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1057 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1058 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1059 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1060 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1061 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1062 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1063 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1064 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1065 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1066 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1067 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1068 | 솔리테어 엔진 | undo · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1069 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1070 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1071 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1072 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1073 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1074 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1075 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1076 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1077 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1078 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1079 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1080 | 솔리테어 엔진 | undo · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1081 | 솔리테어 엔진 | autoFinish · 새 판 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1082 | 솔리테어 엔진 | autoFinish · 새 판 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1083 | 솔리테어 엔진 | autoFinish · 새 판 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1084 | 솔리테어 엔진 | autoFinish · 새 판 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1085 | 솔리테어 엔진 | autoFinish · 새 판 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1086 | 솔리테어 엔진 | autoFinish · 새 판 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1087 | 솔리테어 엔진 | autoFinish · 새 판 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1088 | 솔리테어 엔진 | autoFinish · 새 판 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1089 | 솔리테어 엔진 | autoFinish · 새 판 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1090 | 솔리테어 엔진 | autoFinish · 새 판 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1091 | 솔리테어 엔진 | autoFinish · 새 판 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1092 | 솔리테어 엔진 | autoFinish · 새 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1093 | 솔리테어 엔진 | autoFinish · 중반 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1094 | 솔리테어 엔진 | autoFinish · 중반 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1095 | 솔리테어 엔진 | autoFinish · 중반 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1096 | 솔리테어 엔진 | autoFinish · 중반 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1097 | 솔리테어 엔진 | autoFinish · 중반 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1098 | 솔리테어 엔진 | autoFinish · 중반 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1099 | 솔리테어 엔진 | autoFinish · 중반 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1100 | 솔리테어 엔진 | autoFinish · 중반 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1101 | 솔리테어 엔진 | autoFinish · 중반 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1102 | 솔리테어 엔진 | autoFinish · 중반 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1103 | 솔리테어 엔진 | autoFinish · 중반 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1104 | 솔리테어 엔진 | autoFinish · 중반 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1105 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1106 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1107 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1108 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1109 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1110 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1111 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1112 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1113 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1114 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1115 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1116 | 솔리테어 엔진 | autoFinish · 덱 빔·버림 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1117 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1118 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1119 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1120 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1121 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1122 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1123 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1124 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1125 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1126 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1127 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1128 | 솔리테어 엔진 | autoFinish · 덱·버림 모두 빔 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1129 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1130 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1131 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1132 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1133 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1134 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1135 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1136 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1137 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1138 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1139 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1140 | 솔리테어 엔진 | autoFinish · 다시 뒤집은 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1141 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1142 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1143 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1144 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1145 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1146 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1147 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1148 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1149 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1150 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1151 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1152 | 솔리테어 엔진 | autoFinish · 빈 열 있음 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1153 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1154 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1155 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1156 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1157 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1158 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1159 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1160 | 솔리테어 엔진 | autoFinish · 0번 자리 K → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1161 | 솔리테어 엔진 | autoFinish · 0번 자리 K → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1162 | 솔리테어 엔진 | autoFinish · 0번 자리 K → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1163 | 솔리테어 엔진 | autoFinish · 0번 자리 K → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1164 | 솔리테어 엔진 | autoFinish · 0번 자리 K → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1165 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1166 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1167 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1168 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1169 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1170 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1171 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1172 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1173 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1174 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1175 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1176 | 솔리테어 엔진 | autoFinish · 옮긴 뒤 뒷면이 맨 위가 됨 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1177 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1178 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1179 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1180 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1181 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1182 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1183 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1184 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1185 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1186 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1187 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1188 | 솔리테어 엔진 | autoFinish · 무늬 하나 13장 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1189 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1190 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1191 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1192 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1193 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1194 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1195 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1196 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1197 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1198 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1199 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1200 | 솔리테어 엔진 | autoFinish · 거의 끝난 판(뒷면 없음) → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1201 | 솔리테어 엔진 | autoFinish · 이긴 판 → 돌려준 값 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1202 | 솔리테어 엔진 | autoFinish · 이긴 판 → 덱 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1203 | 솔리테어 엔진 | autoFinish · 이긴 판 → 버림 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1204 | 솔리테어 엔진 | autoFinish · 이긴 판 → 모으는 곳 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1205 | 솔리테어 엔진 | autoFinish · 이긴 판 → 열 카드 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1206 | 솔리테어 엔진 | autoFinish · 이긴 판 → 뒷면 장수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1207 | 솔리테어 엔진 | autoFinish · 이긴 판 → 이동 수 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1208 | 솔리테어 엔진 | autoFinish · 이긴 판 → canUndo | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1209 | 솔리테어 엔진 | autoFinish · 이긴 판 → isWon | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1210 | 솔리테어 엔진 | autoFinish · 이긴 판 → canAutoFinish | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1211 | 솔리테어 엔진 | autoFinish · 이긴 판 → cardsLeft | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1212 | 솔리테어 엔진 | autoFinish · 이긴 판 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | autoFinish 뒤 drawOrRecycle·undo false, canUndo false 확인 + 기준 대조(won이면 모든 입력 false) |
| M4-1213 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1214 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1215 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1216 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1217 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1218 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1219 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1220 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1221 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1222 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1223 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1224 | 솔리테어 엔진 | autoFinish · 되돌린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "엔진 ↔ 기준 엔진"(600판 × 최대 600동작, 매 동작 12가지 상태 비교, 25동작마다 (출발 −1~13)×(자리 −1~20)×(도착 −1~13) 전부 canMove·autoTarget 대조) + 덮임 표(14가지 경우 실제로 지나감) |
| M4-1225 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1226 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 덱 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1227 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 버림 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1228 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1229 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1230 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1231 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1232 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → canUndo | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1233 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → isWon | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1234 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1235 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1236 | 솔리테어 엔진 | autoFinish · 저장에서 되살린 직후 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "저장 왕복"(300판의 여러 순간, 되살린 판을 끝까지 되돌리며 기준과 대조) |
| M4-1237 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1238 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1239 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1240 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1241 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1242 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1243 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1244 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1245 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1246 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1247 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1248 | 솔리테어 엔진 | autoFinish · 되돌리기 1000개 꽉 참 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1249 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 돌려준 값 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1250 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 덱 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1251 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 버림 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1252 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 모으는 곳 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1253 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 열 카드 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1254 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 뒷면 장수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1255 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 이동 수 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1256 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → canUndo | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1257 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → isWon | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1258 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → canAutoFinish | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1259 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → cardsLeft | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1260 | 솔리테어 엔진 | autoFinish · 되돌리기 1000 넘침 → 52장 한 번씩·열 규칙 | SolitaireEngine | OK | solitaire_audit_test "되돌리기 상한 1000"(덱 3000번 → 정확히 1000번 되돌림, 기준과 같은 상태) |
| M4-1261 | 솔리테어 탭 우선순위 | 버림 맨 위 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1262 | 솔리테어 탭 우선순위 | 버림 맨 위 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1263 | 솔리테어 탭 우선순위 | 버림 맨 위 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1264 | 솔리테어 탭 우선순위 | 버림 맨 위 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1265 | 솔리테어 탭 우선순위 | 버림 맨 위 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1266 | 솔리테어 탭 우선순위 | 버림 맨 위 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1267 | 솔리테어 탭 우선순위 | 열 맨 위 한 장 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1268 | 솔리테어 탭 우선순위 | 열 맨 위 한 장 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1269 | 솔리테어 탭 우선순위 | 열 맨 위 한 장 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1270 | 솔리테어 탭 우선순위 | 열 맨 위 한 장 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1271 | 솔리테어 탭 우선순위 | 열 맨 위 한 장 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1272 | 솔리테어 탭 우선순위 | 열 맨 위 한 장 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1273 | 솔리테어 탭 우선순위 | 열 가운데 묶음 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1274 | 솔리테어 탭 우선순위 | 열 가운데 묶음 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1275 | 솔리테어 탭 우선순위 | 열 가운데 묶음 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1276 | 솔리테어 탭 우선순위 | 열 가운데 묶음 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1277 | 솔리테어 탭 우선순위 | 열 가운데 묶음 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1278 | 솔리테어 탭 우선순위 | 열 가운데 묶음 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1279 | 솔리테어 탭 우선순위 | 0번 자리 K × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1280 | 솔리테어 탭 우선순위 | 0번 자리 K × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1281 | 솔리테어 탭 우선순위 | 0번 자리 K × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1282 | 솔리테어 탭 우선순위 | 0번 자리 K × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1283 | 솔리테어 탭 우선순위 | 0번 자리 K × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1284 | 솔리테어 탭 우선순위 | 0번 자리 K × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1285 | 솔리테어 탭 우선순위 | 1번 이후 자리 K 묶음 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1286 | 솔리테어 탭 우선순위 | 1번 이후 자리 K 묶음 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1287 | 솔리테어 탭 우선순위 | 1번 이후 자리 K 묶음 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1288 | 솔리테어 탭 우선순위 | 1번 이후 자리 K 묶음 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1289 | 솔리테어 탭 우선순위 | 1번 이후 자리 K 묶음 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1290 | 솔리테어 탭 우선순위 | 1번 이후 자리 K 묶음 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1291 | 솔리테어 탭 우선순위 | 모으는 곳 맨 위 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1292 | 솔리테어 탭 우선순위 | 모으는 곳 맨 위 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1293 | 솔리테어 탭 우선순위 | 모으는 곳 맨 위 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1294 | 솔리테어 탭 우선순위 | 모으는 곳 맨 위 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1295 | 솔리테어 탭 우선순위 | 모으는 곳 맨 위 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1296 | 솔리테어 탭 우선순위 | 모으는 곳 맨 위 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1297 | 솔리테어 탭 우선순위 | 덱 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1298 | 솔리테어 탭 우선순위 | 덱 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1299 | 솔리테어 탭 우선순위 | 덱 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1300 | 솔리테어 탭 우선순위 | 덱 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1301 | 솔리테어 탭 우선순위 | 덱 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1302 | 솔리테어 탭 우선순위 | 덱 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1303 | 솔리테어 탭 우선순위 | 뒷면 카드 × 모으는 곳에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1304 | 솔리테어 탭 우선순위 | 뒷면 카드 × 왼쪽 열에 놓을 수 있음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1305 | 솔리테어 탭 우선순위 | 뒷면 카드 × 오른쪽 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1306 | 솔리테어 탭 우선순위 | 뒷면 카드 × 빈 열만 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1307 | 솔리테어 탭 우선순위 | 뒷면 카드 × 갈 곳 없음 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1308 | 솔리테어 탭 우선순위 | 뒷면 카드 × 여러 열 가능 | autoTarget | OK | 기준 autoTarget(계획 B-2 1~4단계)과 무작위 판·모든 (출발, 자리)에서 대조, 경우별 덮임(tap-to-found/col/empty) 확인 |
| M4-1309 | 솔리테어 저장 | fromJson · stock · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1310 | 솔리테어 저장 | fromJson · stock · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1311 | 솔리테어 저장 | fromJson · stock · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1312 | 솔리테어 저장 | fromJson · stock · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1313 | 솔리테어 저장 | fromJson · stock · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1314 | 솔리테어 저장 | fromJson · stock · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1315 | 솔리테어 저장 | fromJson · stock · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1316 | 솔리테어 저장 | fromJson · stock · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1317 | 솔리테어 저장 | fromJson · stock · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1318 | 솔리테어 저장 | fromJson · stock · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1319 | 솔리테어 저장 | fromJson · waste · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1320 | 솔리테어 저장 | fromJson · waste · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1321 | 솔리테어 저장 | fromJson · waste · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1322 | 솔리테어 저장 | fromJson · waste · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1323 | 솔리테어 저장 | fromJson · waste · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1324 | 솔리테어 저장 | fromJson · waste · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1325 | 솔리테어 저장 | fromJson · waste · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1326 | 솔리테어 저장 | fromJson · waste · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1327 | 솔리테어 저장 | fromJson · waste · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1328 | 솔리테어 저장 | fromJson · waste · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1329 | 솔리테어 저장 | fromJson · found · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1330 | 솔리테어 저장 | fromJson · found · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1331 | 솔리테어 저장 | fromJson · found · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1332 | 솔리테어 저장 | fromJson · found · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1333 | 솔리테어 저장 | fromJson · found · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1334 | 솔리테어 저장 | fromJson · found · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1335 | 솔리테어 저장 | fromJson · found · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1336 | 솔리테어 저장 | fromJson · found · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1337 | 솔리테어 저장 | fromJson · found · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1338 | 솔리테어 저장 | fromJson · found · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1339 | 솔리테어 저장 | fromJson · cols · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1340 | 솔리테어 저장 | fromJson · cols · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1341 | 솔리테어 저장 | fromJson · cols · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1342 | 솔리테어 저장 | fromJson · cols · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1343 | 솔리테어 저장 | fromJson · cols · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1344 | 솔리테어 저장 | fromJson · cols · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1345 | 솔리테어 저장 | fromJson · cols · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1346 | 솔리테어 저장 | fromJson · cols · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1347 | 솔리테어 저장 | fromJson · cols · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1348 | 솔리테어 저장 | fromJson · cols · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1349 | 솔리테어 저장 | fromJson · down · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1350 | 솔리테어 저장 | fromJson · down · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1351 | 솔리테어 저장 | fromJson · down · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1352 | 솔리테어 저장 | fromJson · down · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1353 | 솔리테어 저장 | fromJson · down · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1354 | 솔리테어 저장 | fromJson · down · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1355 | 솔리테어 저장 | fromJson · down · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1356 | 솔리테어 저장 | fromJson · down · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1357 | 솔리테어 저장 | fromJson · down · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1358 | 솔리테어 저장 | fromJson · down · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1359 | 솔리테어 저장 | fromJson · moves · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1360 | 솔리테어 저장 | fromJson · moves · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1361 | 솔리테어 저장 | fromJson · moves · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1362 | 솔리테어 저장 | fromJson · moves · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1363 | 솔리테어 저장 | fromJson · moves · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1364 | 솔리테어 저장 | fromJson · moves · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1365 | 솔리테어 저장 | fromJson · moves · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1366 | 솔리테어 저장 | fromJson · moves · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1367 | 솔리테어 저장 | fromJson · moves · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1368 | 솔리테어 저장 | fromJson · moves · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1369 | 솔리테어 저장 | fromJson · undo · 키 없음 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1370 | 솔리테어 저장 | fromJson · undo · 형이 틀림(문자·실수·null·bool) | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1371 | 솔리테어 저장 | fromJson · undo · 원소가 정수 아님 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1372 | 솔리테어 저장 | fromJson · undo · 범위 밖 값 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1373 | 솔리테어 저장 | fromJson · undo · 카드 중복 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1374 | 솔리테어 저장 | fromJson · undo · 카드 빠짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1375 | 솔리테어 저장 | fromJson · undo · 길이 틀림 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1376 | 솔리테어 저장 | fromJson · undo · 앞면 묶음 규칙 깨짐 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1377 | 솔리테어 저장 | fromJson · undo · 맨 위 뒷면 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1378 | 솔리테어 저장 | fromJson · undo · 이긴 판 | SolitaireEngine.fromJson | OK | solitaire_audit_test "fromJson 퍼징 20000번"(예외 없음, 살아난 판은 52장·열 규칙·안 끝남, 이어서 동작 가능) + 기존 손상 테스트 |
| M4-1379 | 솔리테어 저장 | undo 목록 · 한 값 바꿈 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1380 | 솔리테어 저장 | undo 목록 · 비트 하나 뒤집음 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1381 | 솔리테어 저장 | undo 목록 · 끼워 넣음 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1382 | 솔리테어 저장 | undo 목록 · 하나 뺌 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1383 | 솔리테어 저장 | undo 목록 · 빈 목록에 무작위 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1384 | 솔리테어 저장 | undo 목록 · 종류 0 되돌리기 맞지 않음 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1385 | 솔리테어 저장 | undo 목록 · 종류 1 되돌리기 맞지 않음 | _applyUndo / fromJson | OK | solitaire_audit_test "fromJson 되돌리기 검사"(5000번: 비우거나, 살리면 끝까지 되돌아가며 매번 규칙 지킴) |
| M4-1386 | 솔리테어 저장 | undo 목록 · 종류 2: 되돌리면 열 맨 위가 뒷면 | _applyUndo / fromJson | FIXED | 회귀 테스트 "회귀: 되돌리면 열 맨 위가 뒷면이 되는 거짓 되돌리기 기록은 fromJson이 버린다"(고치기 전 실패 확인) + 5000번 망가뜨리기 |
| M4-1387 | 솔리테어 배치 | 361×560 · 덱 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1388 | 솔리테어 배치 | 361×560 · 덱 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1389 | 솔리테어 배치 | 361×560 · 덱 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1390 | 솔리테어 배치 | 361×560 · 버림 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1391 | 솔리테어 배치 | 361×560 · 버림 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1392 | 솔리테어 배치 | 361×560 · 버림 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1393 | 솔리테어 배치 | 361×560 · 빈 칸(자리 2) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1394 | 솔리테어 배치 | 361×560 · 빈 칸(자리 2) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1395 | 솔리테어 배치 | 361×560 · 빈 칸(자리 2) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1396 | 솔리테어 배치 | 361×560 · 하트 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1397 | 솔리테어 배치 | 361×560 · 하트 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1398 | 솔리테어 배치 | 361×560 · 하트 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1399 | 솔리테어 배치 | 361×560 · 스페이드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1400 | 솔리테어 배치 | 361×560 · 스페이드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1401 | 솔리테어 배치 | 361×560 · 스페이드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1402 | 솔리테어 배치 | 361×560 · 다이아몬드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1403 | 솔리테어 배치 | 361×560 · 다이아몬드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1404 | 솔리테어 배치 | 361×560 · 다이아몬드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1405 | 솔리테어 배치 | 361×560 · 클로버 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1406 | 솔리테어 배치 | 361×560 · 클로버 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1407 | 솔리테어 배치 | 361×560 · 클로버 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1408 | 솔리테어 배치 | 361×560 · 열 0 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1409 | 솔리테어 배치 | 361×560 · 열 0 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1410 | 솔리테어 배치 | 361×560 · 열 0 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1411 | 솔리테어 배치 | 361×560 · 열 3 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1412 | 솔리테어 배치 | 361×560 · 열 3 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1413 | 솔리테어 배치 | 361×560 · 열 3 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1414 | 솔리테어 배치 | 361×560 · 열 6 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1415 | 솔리테어 배치 | 361×560 · 열 6 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1416 | 솔리테어 배치 | 361×560 · 열 6 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1417 | 솔리테어 배치 | 361×560 · 열 사이 틈 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1418 | 솔리테어 배치 | 361×560 · 열 사이 틈 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1419 | 솔리테어 배치 | 361×560 · 열 사이 틈 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1420 | 솔리테어 배치 | 361×560 · 윗줄과 열 사이 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1421 | 솔리테어 배치 | 361×560 · 윗줄과 열 사이 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1422 | 솔리테어 배치 | 361×560 · 윗줄과 열 사이 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1423 | 솔리테어 배치 | 361×560 · 판 아래 빈 곳 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1424 | 솔리테어 배치 | 361×560 · 판 아래 빈 곳 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1425 | 솔리테어 배치 | 361×560 · 판 아래 빈 곳 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1426 | 솔리테어 배치 | 361×560 · 판 밖(아래) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1427 | 솔리테어 배치 | 361×560 · 판 밖(아래) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1428 | 솔리테어 배치 | 361×560 · 판 밖(아래) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1429 | 솔리테어 배치 | 361×560 · 긴 열 겹친 띠 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1430 | 솔리테어 배치 | 361×560 · 긴 열 겹친 띠 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1431 | 솔리테어 배치 | 361×560 · 긴 열 겹친 띠 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1432 | 솔리테어 배치 | 343×420 · 덱 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1433 | 솔리테어 배치 | 343×420 · 덱 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1434 | 솔리테어 배치 | 343×420 · 덱 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1435 | 솔리테어 배치 | 343×420 · 버림 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1436 | 솔리테어 배치 | 343×420 · 버림 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1437 | 솔리테어 배치 | 343×420 · 버림 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1438 | 솔리테어 배치 | 343×420 · 빈 칸(자리 2) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1439 | 솔리테어 배치 | 343×420 · 빈 칸(자리 2) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1440 | 솔리테어 배치 | 343×420 · 빈 칸(자리 2) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1441 | 솔리테어 배치 | 343×420 · 하트 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1442 | 솔리테어 배치 | 343×420 · 하트 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1443 | 솔리테어 배치 | 343×420 · 하트 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1444 | 솔리테어 배치 | 343×420 · 스페이드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1445 | 솔리테어 배치 | 343×420 · 스페이드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1446 | 솔리테어 배치 | 343×420 · 스페이드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1447 | 솔리테어 배치 | 343×420 · 다이아몬드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1448 | 솔리테어 배치 | 343×420 · 다이아몬드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1449 | 솔리테어 배치 | 343×420 · 다이아몬드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1450 | 솔리테어 배치 | 343×420 · 클로버 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1451 | 솔리테어 배치 | 343×420 · 클로버 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1452 | 솔리테어 배치 | 343×420 · 클로버 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1453 | 솔리테어 배치 | 343×420 · 열 0 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1454 | 솔리테어 배치 | 343×420 · 열 0 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1455 | 솔리테어 배치 | 343×420 · 열 0 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1456 | 솔리테어 배치 | 343×420 · 열 3 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1457 | 솔리테어 배치 | 343×420 · 열 3 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1458 | 솔리테어 배치 | 343×420 · 열 3 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1459 | 솔리테어 배치 | 343×420 · 열 6 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1460 | 솔리테어 배치 | 343×420 · 열 6 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1461 | 솔리테어 배치 | 343×420 · 열 6 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1462 | 솔리테어 배치 | 343×420 · 열 사이 틈 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1463 | 솔리테어 배치 | 343×420 · 열 사이 틈 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1464 | 솔리테어 배치 | 343×420 · 열 사이 틈 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1465 | 솔리테어 배치 | 343×420 · 윗줄과 열 사이 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1466 | 솔리테어 배치 | 343×420 · 윗줄과 열 사이 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1467 | 솔리테어 배치 | 343×420 · 윗줄과 열 사이 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1468 | 솔리테어 배치 | 343×420 · 판 아래 빈 곳 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1469 | 솔리테어 배치 | 343×420 · 판 아래 빈 곳 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1470 | 솔리테어 배치 | 343×420 · 판 아래 빈 곳 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1471 | 솔리테어 배치 | 343×420 · 판 밖(아래) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1472 | 솔리테어 배치 | 343×420 · 판 밖(아래) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1473 | 솔리테어 배치 | 343×420 · 판 밖(아래) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1474 | 솔리테어 배치 | 343×420 · 긴 열 겹친 띠 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1475 | 솔리테어 배치 | 343×420 · 긴 열 겹친 띠 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1476 | 솔리테어 배치 | 343×420 · 긴 열 겹친 띠 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1477 | 솔리테어 배치 | 288×300 · 덱 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1478 | 솔리테어 배치 | 288×300 · 덱 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1479 | 솔리테어 배치 | 288×300 · 덱 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1480 | 솔리테어 배치 | 288×300 · 버림 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1481 | 솔리테어 배치 | 288×300 · 버림 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1482 | 솔리테어 배치 | 288×300 · 버림 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1483 | 솔리테어 배치 | 288×300 · 빈 칸(자리 2) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1484 | 솔리테어 배치 | 288×300 · 빈 칸(자리 2) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1485 | 솔리테어 배치 | 288×300 · 빈 칸(자리 2) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1486 | 솔리테어 배치 | 288×300 · 하트 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1487 | 솔리테어 배치 | 288×300 · 하트 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1488 | 솔리테어 배치 | 288×300 · 하트 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1489 | 솔리테어 배치 | 288×300 · 스페이드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1490 | 솔리테어 배치 | 288×300 · 스페이드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1491 | 솔리테어 배치 | 288×300 · 스페이드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1492 | 솔리테어 배치 | 288×300 · 다이아몬드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1493 | 솔리테어 배치 | 288×300 · 다이아몬드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1494 | 솔리테어 배치 | 288×300 · 다이아몬드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1495 | 솔리테어 배치 | 288×300 · 클로버 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1496 | 솔리테어 배치 | 288×300 · 클로버 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1497 | 솔리테어 배치 | 288×300 · 클로버 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1498 | 솔리테어 배치 | 288×300 · 열 0 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1499 | 솔리테어 배치 | 288×300 · 열 0 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1500 | 솔리테어 배치 | 288×300 · 열 0 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1501 | 솔리테어 배치 | 288×300 · 열 3 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1502 | 솔리테어 배치 | 288×300 · 열 3 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1503 | 솔리테어 배치 | 288×300 · 열 3 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1504 | 솔리테어 배치 | 288×300 · 열 6 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1505 | 솔리테어 배치 | 288×300 · 열 6 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1506 | 솔리테어 배치 | 288×300 · 열 6 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1507 | 솔리테어 배치 | 288×300 · 열 사이 틈 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1508 | 솔리테어 배치 | 288×300 · 열 사이 틈 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1509 | 솔리테어 배치 | 288×300 · 열 사이 틈 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1510 | 솔리테어 배치 | 288×300 · 윗줄과 열 사이 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1511 | 솔리테어 배치 | 288×300 · 윗줄과 열 사이 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1512 | 솔리테어 배치 | 288×300 · 윗줄과 열 사이 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1513 | 솔리테어 배치 | 288×300 · 판 아래 빈 곳 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1514 | 솔리테어 배치 | 288×300 · 판 아래 빈 곳 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1515 | 솔리테어 배치 | 288×300 · 판 아래 빈 곳 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1516 | 솔리테어 배치 | 288×300 · 판 밖(아래) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1517 | 솔리테어 배치 | 288×300 · 판 밖(아래) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1518 | 솔리테어 배치 | 288×300 · 판 밖(아래) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1519 | 솔리테어 배치 | 288×300 · 긴 열 겹친 띠 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1520 | 솔리테어 배치 | 288×300 · 긴 열 겹친 띠 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1521 | 솔리테어 배치 | 288×300 · 긴 열 겹친 띠 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1522 | 솔리테어 배치 | 288×180(아주 낮음) · 덱 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1523 | 솔리테어 배치 | 288×180(아주 낮음) · 덱 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1524 | 솔리테어 배치 | 288×180(아주 낮음) · 덱 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1525 | 솔리테어 배치 | 288×180(아주 낮음) · 버림 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1526 | 솔리테어 배치 | 288×180(아주 낮음) · 버림 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1527 | 솔리테어 배치 | 288×180(아주 낮음) · 버림 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1528 | 솔리테어 배치 | 288×180(아주 낮음) · 빈 칸(자리 2) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1529 | 솔리테어 배치 | 288×180(아주 낮음) · 빈 칸(자리 2) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1530 | 솔리테어 배치 | 288×180(아주 낮음) · 빈 칸(자리 2) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1531 | 솔리테어 배치 | 288×180(아주 낮음) · 하트 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1532 | 솔리테어 배치 | 288×180(아주 낮음) · 하트 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1533 | 솔리테어 배치 | 288×180(아주 낮음) · 하트 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1534 | 솔리테어 배치 | 288×180(아주 낮음) · 스페이드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1535 | 솔리테어 배치 | 288×180(아주 낮음) · 스페이드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1536 | 솔리테어 배치 | 288×180(아주 낮음) · 스페이드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1537 | 솔리테어 배치 | 288×180(아주 낮음) · 다이아몬드 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1538 | 솔리테어 배치 | 288×180(아주 낮음) · 다이아몬드 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1539 | 솔리테어 배치 | 288×180(아주 낮음) · 다이아몬드 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1540 | 솔리테어 배치 | 288×180(아주 낮음) · 클로버 자리 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1541 | 솔리테어 배치 | 288×180(아주 낮음) · 클로버 자리 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1542 | 솔리테어 배치 | 288×180(아주 낮음) · 클로버 자리 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1543 | 솔리테어 배치 | 288×180(아주 낮음) · 열 0 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1544 | 솔리테어 배치 | 288×180(아주 낮음) · 열 0 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1545 | 솔리테어 배치 | 288×180(아주 낮음) · 열 0 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1546 | 솔리테어 배치 | 288×180(아주 낮음) · 열 3 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1547 | 솔리테어 배치 | 288×180(아주 낮음) · 열 3 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1548 | 솔리테어 배치 | 288×180(아주 낮음) · 열 3 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1549 | 솔리테어 배치 | 288×180(아주 낮음) · 열 6 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1550 | 솔리테어 배치 | 288×180(아주 낮음) · 열 6 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1551 | 솔리테어 배치 | 288×180(아주 낮음) · 열 6 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1552 | 솔리테어 배치 | 288×180(아주 낮음) · 열 사이 틈 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1553 | 솔리테어 배치 | 288×180(아주 낮음) · 열 사이 틈 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1554 | 솔리테어 배치 | 288×180(아주 낮음) · 열 사이 틈 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1555 | 솔리테어 배치 | 288×180(아주 낮음) · 윗줄과 열 사이 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1556 | 솔리테어 배치 | 288×180(아주 낮음) · 윗줄과 열 사이 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1557 | 솔리테어 배치 | 288×180(아주 낮음) · 윗줄과 열 사이 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1558 | 솔리테어 배치 | 288×180(아주 낮음) · 판 아래 빈 곳 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1559 | 솔리테어 배치 | 288×180(아주 낮음) · 판 아래 빈 곳 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1560 | 솔리테어 배치 | 288×180(아주 낮음) · 판 아래 빈 곳 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1561 | 솔리테어 배치 | 288×180(아주 낮음) · 판 밖(아래) · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1562 | 솔리테어 배치 | 288×180(아주 낮음) · 판 밖(아래) · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1563 | 솔리테어 배치 | 288×180(아주 낮음) · 판 밖(아래) · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1564 | 솔리테어 배치 | 288×180(아주 낮음) · 긴 열 겹친 띠 · hit(위 층부터) | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1565 | 솔리테어 배치 | 288×180(아주 낮음) · 긴 열 겹친 띠 · dropTarget 한 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1566 | 솔리테어 배치 | 288×180(아주 낮음) · 긴 열 겹친 띠 · dropTarget 여러 장 | SolitaireLayout | OK | solitaire_audit_test "판 위치 → 카드·놓을 곳"(크기 4 × 80판 × 순간 8 × 점 400개, 그리는 순서 기준 계산·계획 B-5 영역과 대조) + 300 이상 높이에서 열 끝 ≤ 판 아래 |
| M4-1567 | 솔리테어 입력 | 덱 탭 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1568 | 솔리테어 입력 | 덱 탭 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1569 | 솔리테어 입력 | 덱 탭 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1570 | 솔리테어 입력 | 덱 탭 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1571 | 솔리테어 입력 | 덱 탭 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1572 | 솔리테어 입력 | 덱 탭 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1573 | 솔리테어 입력 | 덱 탭 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1574 | 솔리테어 입력 | 덱 탭 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1575 | 솔리테어 입력 | 카드 탭 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1576 | 솔리테어 입력 | 카드 탭 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1577 | 솔리테어 입력 | 카드 탭 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1578 | 솔리테어 입력 | 카드 탭 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1579 | 솔리테어 입력 | 카드 탭 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1580 | 솔리테어 입력 | 카드 탭 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1581 | 솔리테어 입력 | 카드 탭 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1582 | 솔리테어 입력 | 카드 탭 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1583 | 솔리테어 입력 | 열에서 끌기 시작 × 보통 | SolitaireBoard/SolitairePage | FIXED | m4_audit_page_test "솔리테어 끌기: 손가락을 댄 카드가 잡힌다" 두 테스트(고치기 전 실패 확인) |
| M4-1584 | 솔리테어 입력 | 열에서 끌기 시작 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1585 | 솔리테어 입력 | 열에서 끌기 시작 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1586 | 솔리테어 입력 | 열에서 끌기 시작 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1587 | 솔리테어 입력 | 열에서 끌기 시작 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1588 | 솔리테어 입력 | 열에서 끌기 시작 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1589 | 솔리테어 입력 | 열에서 끌기 시작 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1590 | 솔리테어 입력 | 열에서 끌기 시작 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1591 | 솔리테어 입력 | 버림에서 끌기 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1592 | 솔리테어 입력 | 버림에서 끌기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1593 | 솔리테어 입력 | 버림에서 끌기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1594 | 솔리테어 입력 | 버림에서 끌기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1595 | 솔리테어 입력 | 버림에서 끌기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1596 | 솔리테어 입력 | 버림에서 끌기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1597 | 솔리테어 입력 | 버림에서 끌기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1598 | 솔리테어 입력 | 버림에서 끌기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1599 | 솔리테어 입력 | 모으는 곳에서 끌기 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1600 | 솔리테어 입력 | 모으는 곳에서 끌기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1601 | 솔리테어 입력 | 모으는 곳에서 끌기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1602 | 솔리테어 입력 | 모으는 곳에서 끌기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1603 | 솔리테어 입력 | 모으는 곳에서 끌기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1604 | 솔리테어 입력 | 모으는 곳에서 끌기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1605 | 솔리테어 입력 | 모으는 곳에서 끌기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1606 | 솔리테어 입력 | 모으는 곳에서 끌기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1607 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1608 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1609 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1610 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1611 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1612 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1613 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1614 | 솔리테어 입력 | 뒷면·덱에서 끌기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1615 | 솔리테어 입력 | 맞는 곳에 놓기 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1616 | 솔리테어 입력 | 맞는 곳에 놓기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1617 | 솔리테어 입력 | 맞는 곳에 놓기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1618 | 솔리테어 입력 | 맞는 곳에 놓기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1619 | 솔리테어 입력 | 맞는 곳에 놓기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1620 | 솔리테어 입력 | 맞는 곳에 놓기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1621 | 솔리테어 입력 | 맞는 곳에 놓기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1622 | 솔리테어 입력 | 맞는 곳에 놓기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1623 | 솔리테어 입력 | 틀린 곳에 놓기 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1624 | 솔리테어 입력 | 틀린 곳에 놓기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1625 | 솔리테어 입력 | 틀린 곳에 놓기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1626 | 솔리테어 입력 | 틀린 곳에 놓기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1627 | 솔리테어 입력 | 틀린 곳에 놓기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1628 | 솔리테어 입력 | 틀린 곳에 놓기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1629 | 솔리테어 입력 | 틀린 곳에 놓기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1630 | 솔리테어 입력 | 틀린 곳에 놓기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1631 | 솔리테어 입력 | 되돌리기 버튼 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1632 | 솔리테어 입력 | 되돌리기 버튼 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1633 | 솔리테어 입력 | 되돌리기 버튼 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1634 | 솔리테어 입력 | 되돌리기 버튼 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1635 | 솔리테어 입력 | 되돌리기 버튼 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1636 | 솔리테어 입력 | 되돌리기 버튼 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1637 | 솔리테어 입력 | 되돌리기 버튼 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1638 | 솔리테어 입력 | 되돌리기 버튼 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1639 | 솔리테어 입력 | 자동 정리 버튼 × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1640 | 솔리테어 입력 | 자동 정리 버튼 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1641 | 솔리테어 입력 | 자동 정리 버튼 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1642 | 솔리테어 입력 | 자동 정리 버튼 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1643 | 솔리테어 입력 | 자동 정리 버튼 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1644 | 솔리테어 입력 | 자동 정리 버튼 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1645 | 솔리테어 입력 | 자동 정리 버튼 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1646 | 솔리테어 입력 | 자동 정리 버튼 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1647 | 솔리테어 입력 | Space·D × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1648 | 솔리테어 입력 | Space·D × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1649 | 솔리테어 입력 | Space·D × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1650 | 솔리테어 입력 | Space·D × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1651 | 솔리테어 입력 | Space·D × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1652 | 솔리테어 입력 | Space·D × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1653 | 솔리테어 입력 | Space·D × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1654 | 솔리테어 입력 | Space·D × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1655 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1656 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1657 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1658 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1659 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1660 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1661 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1662 | 솔리테어 입력 | U·Backspace·Ctrl+Z × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1663 | 솔리테어 입력 | A × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1664 | 솔리테어 입력 | A × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1665 | 솔리테어 입력 | A × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1666 | 솔리테어 입력 | A × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1667 | 솔리테어 입력 | A × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1668 | 솔리테어 입력 | A × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1669 | 솔리테어 입력 | A × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1670 | 솔리테어 입력 | A × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1671 | 솔리테어 입력 | Esc·P × 보통 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1672 | 솔리테어 입력 | Esc·P × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1673 | 솔리테어 입력 | Esc·P × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1674 | 솔리테어 입력 | Esc·P × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1675 | 솔리테어 입력 | Esc·P × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1676 | 솔리테어 입력 | Esc·P × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1677 | 솔리테어 입력 | Esc·P × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1678 | 솔리테어 입력 | Esc·P × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1679 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 보통 | SolitaireBoard/SolitairePage | FIXED | m4_audit_page_test "솔리테어 끌기: 손가락을 댄 카드가 잡힌다" 두 테스트(고치기 전 실패 확인) |
| M4-1680 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1681 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1682 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1683 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1684 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1685 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1686 | 솔리테어 입력 | 좁은 띠를 잡고 끌기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1687 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 보통 | SolitaireBoard/SolitairePage | FIXED | m4_audit_page_test "솔리테어 끌기: 손가락을 댄 카드가 잡힌다" 두 테스트(고치기 전 실패 확인) |
| M4-1688 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 멈춤 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1689 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 규칙 시트 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1690 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 끝난 판 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1691 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 결과 지연 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1692 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 끄는 중 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1693 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 새 게임 직후 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1694 | 솔리테어 입력 | 카드 가장자리를 잡고 끌기 × 앱 숨김 | SolitaireBoard/SolitairePage | OK | 코드 읽기(_canPlay·enabled·didUpdateWidget가 끌기 취소) + solitaire_page_test·m4_audit_page_test |
| M4-1695 | 오목 승리 판정 | 가로 5개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1696 | 오목 승리 판정 | 가로 5개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1697 | 오목 승리 판정 | 가로 5개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1698 | 오목 승리 판정 | 가로 5개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1699 | 오목 승리 판정 | 가로 5개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1700 | 오목 승리 판정 | 가로 5개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1701 | 오목 승리 판정 | 가로 5개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1702 | 오목 승리 판정 | 가로 5개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1703 | 오목 승리 판정 | 가로 5개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1704 | 오목 승리 판정 | 가로 5개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1705 | 오목 승리 판정 | 가로 5개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1706 | 오목 승리 판정 | 가로 5개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1707 | 오목 승리 판정 | 가로 5개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1708 | 오목 승리 판정 | 가로 5개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1709 | 오목 승리 판정 | 가로 5개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1710 | 오목 승리 판정 | 가로 5개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1711 | 오목 승리 판정 | 가로 5개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1712 | 오목 승리 판정 | 가로 5개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1713 | 오목 승리 판정 | 가로 5개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1714 | 오목 승리 판정 | 가로 5개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1715 | 오목 승리 판정 | 가로 5개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1716 | 오목 승리 판정 | 가로 5개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1717 | 오목 승리 판정 | 가로 5개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1718 | 오목 승리 판정 | 가로 5개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1719 | 오목 승리 판정 | 가로 5개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1720 | 오목 승리 판정 | 가로 5개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1721 | 오목 승리 판정 | 가로 5개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1722 | 오목 승리 판정 | 가로 5개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1723 | 오목 승리 판정 | 가로 5개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1724 | 오목 승리 판정 | 가로 5개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1725 | 오목 승리 판정 | 가로 5개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1726 | 오목 승리 판정 | 가로 5개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1727 | 오목 승리 판정 | 가로 5개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1728 | 오목 승리 판정 | 가로 5개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1729 | 오목 승리 판정 | 가로 5개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1730 | 오목 승리 판정 | 가로 5개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1731 | 오목 승리 판정 | 가로 6개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1732 | 오목 승리 판정 | 가로 6개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1733 | 오목 승리 판정 | 가로 6개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1734 | 오목 승리 판정 | 가로 6개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1735 | 오목 승리 판정 | 가로 6개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1736 | 오목 승리 판정 | 가로 6개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1737 | 오목 승리 판정 | 가로 6개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1738 | 오목 승리 판정 | 가로 6개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1739 | 오목 승리 판정 | 가로 6개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1740 | 오목 승리 판정 | 가로 6개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1741 | 오목 승리 판정 | 가로 6개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1742 | 오목 승리 판정 | 가로 6개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1743 | 오목 승리 판정 | 가로 6개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1744 | 오목 승리 판정 | 가로 6개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1745 | 오목 승리 판정 | 가로 6개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1746 | 오목 승리 판정 | 가로 6개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1747 | 오목 승리 판정 | 가로 6개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1748 | 오목 승리 판정 | 가로 6개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1749 | 오목 승리 판정 | 가로 6개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1750 | 오목 승리 판정 | 가로 6개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1751 | 오목 승리 판정 | 가로 6개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1752 | 오목 승리 판정 | 가로 6개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1753 | 오목 승리 판정 | 가로 6개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1754 | 오목 승리 판정 | 가로 6개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1755 | 오목 승리 판정 | 가로 6개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1756 | 오목 승리 판정 | 가로 6개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1757 | 오목 승리 판정 | 가로 6개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1758 | 오목 승리 판정 | 가로 6개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1759 | 오목 승리 판정 | 가로 6개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1760 | 오목 승리 판정 | 가로 6개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1761 | 오목 승리 판정 | 가로 6개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1762 | 오목 승리 판정 | 가로 6개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1763 | 오목 승리 판정 | 가로 6개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1764 | 오목 승리 판정 | 가로 6개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1765 | 오목 승리 판정 | 가로 6개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1766 | 오목 승리 판정 | 가로 6개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1767 | 오목 승리 판정 | 가로 7개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1768 | 오목 승리 판정 | 가로 7개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1769 | 오목 승리 판정 | 가로 7개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1770 | 오목 승리 판정 | 가로 7개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1771 | 오목 승리 판정 | 가로 7개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1772 | 오목 승리 판정 | 가로 7개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1773 | 오목 승리 판정 | 가로 7개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1774 | 오목 승리 판정 | 가로 7개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1775 | 오목 승리 판정 | 가로 7개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1776 | 오목 승리 판정 | 가로 7개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1777 | 오목 승리 판정 | 가로 7개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1778 | 오목 승리 판정 | 가로 7개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1779 | 오목 승리 판정 | 가로 7개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1780 | 오목 승리 판정 | 가로 7개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1781 | 오목 승리 판정 | 가로 7개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1782 | 오목 승리 판정 | 가로 7개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1783 | 오목 승리 판정 | 가로 7개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1784 | 오목 승리 판정 | 가로 7개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1785 | 오목 승리 판정 | 가로 7개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1786 | 오목 승리 판정 | 가로 7개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1787 | 오목 승리 판정 | 가로 7개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1788 | 오목 승리 판정 | 가로 7개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1789 | 오목 승리 판정 | 가로 7개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1790 | 오목 승리 판정 | 가로 7개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1791 | 오목 승리 판정 | 가로 7개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1792 | 오목 승리 판정 | 가로 7개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1793 | 오목 승리 판정 | 가로 7개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1794 | 오목 승리 판정 | 가로 7개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1795 | 오목 승리 판정 | 가로 7개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1796 | 오목 승리 판정 | 가로 7개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1797 | 오목 승리 판정 | 가로 7개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1798 | 오목 승리 판정 | 가로 7개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1799 | 오목 승리 판정 | 가로 7개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1800 | 오목 승리 판정 | 가로 7개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1801 | 오목 승리 판정 | 가로 7개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1802 | 오목 승리 판정 | 가로 7개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1803 | 오목 승리 판정 | 가로 8개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1804 | 오목 승리 판정 | 가로 8개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1805 | 오목 승리 판정 | 가로 8개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1806 | 오목 승리 판정 | 가로 8개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1807 | 오목 승리 판정 | 가로 8개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1808 | 오목 승리 판정 | 가로 8개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1809 | 오목 승리 판정 | 가로 8개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1810 | 오목 승리 판정 | 가로 8개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1811 | 오목 승리 판정 | 가로 8개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1812 | 오목 승리 판정 | 가로 8개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1813 | 오목 승리 판정 | 가로 8개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1814 | 오목 승리 판정 | 가로 8개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1815 | 오목 승리 판정 | 가로 8개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1816 | 오목 승리 판정 | 가로 8개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1817 | 오목 승리 판정 | 가로 8개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1818 | 오목 승리 판정 | 가로 8개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1819 | 오목 승리 판정 | 가로 8개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1820 | 오목 승리 판정 | 가로 8개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1821 | 오목 승리 판정 | 가로 8개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1822 | 오목 승리 판정 | 가로 8개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1823 | 오목 승리 판정 | 가로 8개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1824 | 오목 승리 판정 | 가로 8개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1825 | 오목 승리 판정 | 가로 8개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1826 | 오목 승리 판정 | 가로 8개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1827 | 오목 승리 판정 | 가로 8개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1828 | 오목 승리 판정 | 가로 8개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1829 | 오목 승리 판정 | 가로 8개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1830 | 오목 승리 판정 | 가로 8개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1831 | 오목 승리 판정 | 가로 8개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1832 | 오목 승리 판정 | 가로 8개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1833 | 오목 승리 판정 | 가로 8개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1834 | 오목 승리 판정 | 가로 8개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1835 | 오목 승리 판정 | 가로 8개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1836 | 오목 승리 판정 | 가로 8개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1837 | 오목 승리 판정 | 가로 8개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1838 | 오목 승리 판정 | 가로 8개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1839 | 오목 승리 판정 | 가로 9개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1840 | 오목 승리 판정 | 가로 9개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1841 | 오목 승리 판정 | 가로 9개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1842 | 오목 승리 판정 | 가로 9개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1843 | 오목 승리 판정 | 가로 9개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1844 | 오목 승리 판정 | 가로 9개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1845 | 오목 승리 판정 | 가로 9개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1846 | 오목 승리 판정 | 가로 9개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1847 | 오목 승리 판정 | 가로 9개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1848 | 오목 승리 판정 | 가로 9개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1849 | 오목 승리 판정 | 가로 9개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1850 | 오목 승리 판정 | 가로 9개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1851 | 오목 승리 판정 | 가로 9개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1852 | 오목 승리 판정 | 가로 9개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1853 | 오목 승리 판정 | 가로 9개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1854 | 오목 승리 판정 | 가로 9개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1855 | 오목 승리 판정 | 가로 9개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1856 | 오목 승리 판정 | 가로 9개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1857 | 오목 승리 판정 | 가로 9개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1858 | 오목 승리 판정 | 가로 9개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1859 | 오목 승리 판정 | 가로 9개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1860 | 오목 승리 판정 | 가로 9개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1861 | 오목 승리 판정 | 가로 9개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1862 | 오목 승리 판정 | 가로 9개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1863 | 오목 승리 판정 | 가로 9개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1864 | 오목 승리 판정 | 가로 9개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1865 | 오목 승리 판정 | 가로 9개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1866 | 오목 승리 판정 | 가로 9개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1867 | 오목 승리 판정 | 가로 9개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1868 | 오목 승리 판정 | 가로 9개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1869 | 오목 승리 판정 | 가로 9개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1870 | 오목 승리 판정 | 가로 9개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1871 | 오목 승리 판정 | 가로 9개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1872 | 오목 승리 판정 | 가로 9개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1873 | 오목 승리 판정 | 가로 9개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1874 | 오목 승리 판정 | 가로 9개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1875 | 오목 승리 판정 | 세로 5개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1876 | 오목 승리 판정 | 세로 5개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1877 | 오목 승리 판정 | 세로 5개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1878 | 오목 승리 판정 | 세로 5개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1879 | 오목 승리 판정 | 세로 5개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1880 | 오목 승리 판정 | 세로 5개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1881 | 오목 승리 판정 | 세로 5개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1882 | 오목 승리 판정 | 세로 5개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1883 | 오목 승리 판정 | 세로 5개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1884 | 오목 승리 판정 | 세로 5개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1885 | 오목 승리 판정 | 세로 5개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1886 | 오목 승리 판정 | 세로 5개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1887 | 오목 승리 판정 | 세로 5개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1888 | 오목 승리 판정 | 세로 5개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1889 | 오목 승리 판정 | 세로 5개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1890 | 오목 승리 판정 | 세로 5개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1891 | 오목 승리 판정 | 세로 5개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1892 | 오목 승리 판정 | 세로 5개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1893 | 오목 승리 판정 | 세로 5개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1894 | 오목 승리 판정 | 세로 5개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1895 | 오목 승리 판정 | 세로 5개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1896 | 오목 승리 판정 | 세로 5개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1897 | 오목 승리 판정 | 세로 5개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1898 | 오목 승리 판정 | 세로 5개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1899 | 오목 승리 판정 | 세로 5개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1900 | 오목 승리 판정 | 세로 5개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1901 | 오목 승리 판정 | 세로 5개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1902 | 오목 승리 판정 | 세로 5개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1903 | 오목 승리 판정 | 세로 5개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1904 | 오목 승리 판정 | 세로 5개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1905 | 오목 승리 판정 | 세로 5개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1906 | 오목 승리 판정 | 세로 5개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1907 | 오목 승리 판정 | 세로 5개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1908 | 오목 승리 판정 | 세로 5개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1909 | 오목 승리 판정 | 세로 5개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1910 | 오목 승리 판정 | 세로 5개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1911 | 오목 승리 판정 | 세로 6개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1912 | 오목 승리 판정 | 세로 6개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1913 | 오목 승리 판정 | 세로 6개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1914 | 오목 승리 판정 | 세로 6개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1915 | 오목 승리 판정 | 세로 6개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1916 | 오목 승리 판정 | 세로 6개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1917 | 오목 승리 판정 | 세로 6개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1918 | 오목 승리 판정 | 세로 6개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1919 | 오목 승리 판정 | 세로 6개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1920 | 오목 승리 판정 | 세로 6개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1921 | 오목 승리 판정 | 세로 6개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1922 | 오목 승리 판정 | 세로 6개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1923 | 오목 승리 판정 | 세로 6개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1924 | 오목 승리 판정 | 세로 6개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1925 | 오목 승리 판정 | 세로 6개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1926 | 오목 승리 판정 | 세로 6개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1927 | 오목 승리 판정 | 세로 6개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1928 | 오목 승리 판정 | 세로 6개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1929 | 오목 승리 판정 | 세로 6개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1930 | 오목 승리 판정 | 세로 6개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1931 | 오목 승리 판정 | 세로 6개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1932 | 오목 승리 판정 | 세로 6개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1933 | 오목 승리 판정 | 세로 6개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1934 | 오목 승리 판정 | 세로 6개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1935 | 오목 승리 판정 | 세로 6개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1936 | 오목 승리 판정 | 세로 6개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1937 | 오목 승리 판정 | 세로 6개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1938 | 오목 승리 판정 | 세로 6개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1939 | 오목 승리 판정 | 세로 6개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1940 | 오목 승리 판정 | 세로 6개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1941 | 오목 승리 판정 | 세로 6개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1942 | 오목 승리 판정 | 세로 6개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1943 | 오목 승리 판정 | 세로 6개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1944 | 오목 승리 판정 | 세로 6개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1945 | 오목 승리 판정 | 세로 6개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1946 | 오목 승리 판정 | 세로 6개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1947 | 오목 승리 판정 | 세로 7개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1948 | 오목 승리 판정 | 세로 7개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1949 | 오목 승리 판정 | 세로 7개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1950 | 오목 승리 판정 | 세로 7개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1951 | 오목 승리 판정 | 세로 7개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1952 | 오목 승리 판정 | 세로 7개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1953 | 오목 승리 판정 | 세로 7개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1954 | 오목 승리 판정 | 세로 7개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1955 | 오목 승리 판정 | 세로 7개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1956 | 오목 승리 판정 | 세로 7개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1957 | 오목 승리 판정 | 세로 7개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1958 | 오목 승리 판정 | 세로 7개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1959 | 오목 승리 판정 | 세로 7개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1960 | 오목 승리 판정 | 세로 7개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1961 | 오목 승리 판정 | 세로 7개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1962 | 오목 승리 판정 | 세로 7개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1963 | 오목 승리 판정 | 세로 7개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1964 | 오목 승리 판정 | 세로 7개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1965 | 오목 승리 판정 | 세로 7개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1966 | 오목 승리 판정 | 세로 7개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1967 | 오목 승리 판정 | 세로 7개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1968 | 오목 승리 판정 | 세로 7개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1969 | 오목 승리 판정 | 세로 7개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1970 | 오목 승리 판정 | 세로 7개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1971 | 오목 승리 판정 | 세로 7개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1972 | 오목 승리 판정 | 세로 7개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1973 | 오목 승리 판정 | 세로 7개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1974 | 오목 승리 판정 | 세로 7개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1975 | 오목 승리 판정 | 세로 7개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1976 | 오목 승리 판정 | 세로 7개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1977 | 오목 승리 판정 | 세로 7개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1978 | 오목 승리 판정 | 세로 7개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1979 | 오목 승리 판정 | 세로 7개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1980 | 오목 승리 판정 | 세로 7개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1981 | 오목 승리 판정 | 세로 7개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1982 | 오목 승리 판정 | 세로 7개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1983 | 오목 승리 판정 | 세로 8개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1984 | 오목 승리 판정 | 세로 8개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1985 | 오목 승리 판정 | 세로 8개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1986 | 오목 승리 판정 | 세로 8개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1987 | 오목 승리 판정 | 세로 8개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1988 | 오목 승리 판정 | 세로 8개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1989 | 오목 승리 판정 | 세로 8개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1990 | 오목 승리 판정 | 세로 8개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1991 | 오목 승리 판정 | 세로 8개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1992 | 오목 승리 판정 | 세로 8개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1993 | 오목 승리 판정 | 세로 8개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1994 | 오목 승리 판정 | 세로 8개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1995 | 오목 승리 판정 | 세로 8개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1996 | 오목 승리 판정 | 세로 8개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1997 | 오목 승리 판정 | 세로 8개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1998 | 오목 승리 판정 | 세로 8개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-1999 | 오목 승리 판정 | 세로 8개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2000 | 오목 승리 판정 | 세로 8개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2001 | 오목 승리 판정 | 세로 8개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2002 | 오목 승리 판정 | 세로 8개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2003 | 오목 승리 판정 | 세로 8개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2004 | 오목 승리 판정 | 세로 8개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2005 | 오목 승리 판정 | 세로 8개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2006 | 오목 승리 판정 | 세로 8개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2007 | 오목 승리 판정 | 세로 8개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2008 | 오목 승리 판정 | 세로 8개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2009 | 오목 승리 판정 | 세로 8개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2010 | 오목 승리 판정 | 세로 8개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2011 | 오목 승리 판정 | 세로 8개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2012 | 오목 승리 판정 | 세로 8개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2013 | 오목 승리 판정 | 세로 8개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2014 | 오목 승리 판정 | 세로 8개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2015 | 오목 승리 판정 | 세로 8개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2016 | 오목 승리 판정 | 세로 8개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2017 | 오목 승리 판정 | 세로 8개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2018 | 오목 승리 판정 | 세로 8개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2019 | 오목 승리 판정 | 세로 9개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2020 | 오목 승리 판정 | 세로 9개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2021 | 오목 승리 판정 | 세로 9개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2022 | 오목 승리 판정 | 세로 9개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2023 | 오목 승리 판정 | 세로 9개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2024 | 오목 승리 판정 | 세로 9개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2025 | 오목 승리 판정 | 세로 9개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2026 | 오목 승리 판정 | 세로 9개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2027 | 오목 승리 판정 | 세로 9개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2028 | 오목 승리 판정 | 세로 9개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2029 | 오목 승리 판정 | 세로 9개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2030 | 오목 승리 판정 | 세로 9개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2031 | 오목 승리 판정 | 세로 9개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2032 | 오목 승리 판정 | 세로 9개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2033 | 오목 승리 판정 | 세로 9개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2034 | 오목 승리 판정 | 세로 9개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2035 | 오목 승리 판정 | 세로 9개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2036 | 오목 승리 판정 | 세로 9개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2037 | 오목 승리 판정 | 세로 9개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2038 | 오목 승리 판정 | 세로 9개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2039 | 오목 승리 판정 | 세로 9개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2040 | 오목 승리 판정 | 세로 9개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2041 | 오목 승리 판정 | 세로 9개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2042 | 오목 승리 판정 | 세로 9개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2043 | 오목 승리 판정 | 세로 9개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2044 | 오목 승리 판정 | 세로 9개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2045 | 오목 승리 판정 | 세로 9개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2046 | 오목 승리 판정 | 세로 9개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2047 | 오목 승리 판정 | 세로 9개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2048 | 오목 승리 판정 | 세로 9개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2049 | 오목 승리 판정 | 세로 9개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2050 | 오목 승리 판정 | 세로 9개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2051 | 오목 승리 판정 | 세로 9개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2052 | 오목 승리 판정 | 세로 9개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2053 | 오목 승리 판정 | 세로 9개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2054 | 오목 승리 판정 | 세로 9개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2055 | 오목 승리 판정 | ↘ 5개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2056 | 오목 승리 판정 | ↘ 5개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2057 | 오목 승리 판정 | ↘ 5개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2058 | 오목 승리 판정 | ↘ 5개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2059 | 오목 승리 판정 | ↘ 5개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2060 | 오목 승리 판정 | ↘ 5개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2061 | 오목 승리 판정 | ↘ 5개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2062 | 오목 승리 판정 | ↘ 5개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2063 | 오목 승리 판정 | ↘ 5개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2064 | 오목 승리 판정 | ↘ 5개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2065 | 오목 승리 판정 | ↘ 5개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2066 | 오목 승리 판정 | ↘ 5개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2067 | 오목 승리 판정 | ↘ 5개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2068 | 오목 승리 판정 | ↘ 5개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2069 | 오목 승리 판정 | ↘ 5개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2070 | 오목 승리 판정 | ↘ 5개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2071 | 오목 승리 판정 | ↘ 5개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2072 | 오목 승리 판정 | ↘ 5개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2073 | 오목 승리 판정 | ↘ 5개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2074 | 오목 승리 판정 | ↘ 5개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2075 | 오목 승리 판정 | ↘ 5개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2076 | 오목 승리 판정 | ↘ 5개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2077 | 오목 승리 판정 | ↘ 5개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2078 | 오목 승리 판정 | ↘ 5개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2079 | 오목 승리 판정 | ↘ 5개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2080 | 오목 승리 판정 | ↘ 5개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2081 | 오목 승리 판정 | ↘ 5개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2082 | 오목 승리 판정 | ↘ 5개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2083 | 오목 승리 판정 | ↘ 5개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2084 | 오목 승리 판정 | ↘ 5개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2085 | 오목 승리 판정 | ↘ 5개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2086 | 오목 승리 판정 | ↘ 5개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2087 | 오목 승리 판정 | ↘ 5개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2088 | 오목 승리 판정 | ↘ 5개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2089 | 오목 승리 판정 | ↘ 5개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2090 | 오목 승리 판정 | ↘ 5개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2091 | 오목 승리 판정 | ↘ 6개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2092 | 오목 승리 판정 | ↘ 6개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2093 | 오목 승리 판정 | ↘ 6개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2094 | 오목 승리 판정 | ↘ 6개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2095 | 오목 승리 판정 | ↘ 6개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2096 | 오목 승리 판정 | ↘ 6개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2097 | 오목 승리 판정 | ↘ 6개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2098 | 오목 승리 판정 | ↘ 6개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2099 | 오목 승리 판정 | ↘ 6개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2100 | 오목 승리 판정 | ↘ 6개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2101 | 오목 승리 판정 | ↘ 6개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2102 | 오목 승리 판정 | ↘ 6개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2103 | 오목 승리 판정 | ↘ 6개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2104 | 오목 승리 판정 | ↘ 6개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2105 | 오목 승리 판정 | ↘ 6개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2106 | 오목 승리 판정 | ↘ 6개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2107 | 오목 승리 판정 | ↘ 6개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2108 | 오목 승리 판정 | ↘ 6개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2109 | 오목 승리 판정 | ↘ 6개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2110 | 오목 승리 판정 | ↘ 6개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2111 | 오목 승리 판정 | ↘ 6개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2112 | 오목 승리 판정 | ↘ 6개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2113 | 오목 승리 판정 | ↘ 6개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2114 | 오목 승리 판정 | ↘ 6개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2115 | 오목 승리 판정 | ↘ 6개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2116 | 오목 승리 판정 | ↘ 6개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2117 | 오목 승리 판정 | ↘ 6개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2118 | 오목 승리 판정 | ↘ 6개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2119 | 오목 승리 판정 | ↘ 6개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2120 | 오목 승리 판정 | ↘ 6개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2121 | 오목 승리 판정 | ↘ 6개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2122 | 오목 승리 판정 | ↘ 6개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2123 | 오목 승리 판정 | ↘ 6개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2124 | 오목 승리 판정 | ↘ 6개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2125 | 오목 승리 판정 | ↘ 6개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2126 | 오목 승리 판정 | ↘ 6개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2127 | 오목 승리 판정 | ↘ 7개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2128 | 오목 승리 판정 | ↘ 7개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2129 | 오목 승리 판정 | ↘ 7개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2130 | 오목 승리 판정 | ↘ 7개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2131 | 오목 승리 판정 | ↘ 7개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2132 | 오목 승리 판정 | ↘ 7개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2133 | 오목 승리 판정 | ↘ 7개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2134 | 오목 승리 판정 | ↘ 7개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2135 | 오목 승리 판정 | ↘ 7개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2136 | 오목 승리 판정 | ↘ 7개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2137 | 오목 승리 판정 | ↘ 7개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2138 | 오목 승리 판정 | ↘ 7개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2139 | 오목 승리 판정 | ↘ 7개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2140 | 오목 승리 판정 | ↘ 7개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2141 | 오목 승리 판정 | ↘ 7개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2142 | 오목 승리 판정 | ↘ 7개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2143 | 오목 승리 판정 | ↘ 7개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2144 | 오목 승리 판정 | ↘ 7개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2145 | 오목 승리 판정 | ↘ 7개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2146 | 오목 승리 판정 | ↘ 7개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2147 | 오목 승리 판정 | ↘ 7개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2148 | 오목 승리 판정 | ↘ 7개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2149 | 오목 승리 판정 | ↘ 7개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2150 | 오목 승리 판정 | ↘ 7개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2151 | 오목 승리 판정 | ↘ 7개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2152 | 오목 승리 판정 | ↘ 7개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2153 | 오목 승리 판정 | ↘ 7개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2154 | 오목 승리 판정 | ↘ 7개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2155 | 오목 승리 판정 | ↘ 7개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2156 | 오목 승리 판정 | ↘ 7개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2157 | 오목 승리 판정 | ↘ 7개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2158 | 오목 승리 판정 | ↘ 7개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2159 | 오목 승리 판정 | ↘ 7개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2160 | 오목 승리 판정 | ↘ 7개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2161 | 오목 승리 판정 | ↘ 7개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2162 | 오목 승리 판정 | ↘ 7개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2163 | 오목 승리 판정 | ↘ 8개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2164 | 오목 승리 판정 | ↘ 8개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2165 | 오목 승리 판정 | ↘ 8개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2166 | 오목 승리 판정 | ↘ 8개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2167 | 오목 승리 판정 | ↘ 8개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2168 | 오목 승리 판정 | ↘ 8개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2169 | 오목 승리 판정 | ↘ 8개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2170 | 오목 승리 판정 | ↘ 8개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2171 | 오목 승리 판정 | ↘ 8개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2172 | 오목 승리 판정 | ↘ 8개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2173 | 오목 승리 판정 | ↘ 8개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2174 | 오목 승리 판정 | ↘ 8개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2175 | 오목 승리 판정 | ↘ 8개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2176 | 오목 승리 판정 | ↘ 8개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2177 | 오목 승리 판정 | ↘ 8개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2178 | 오목 승리 판정 | ↘ 8개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2179 | 오목 승리 판정 | ↘ 8개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2180 | 오목 승리 판정 | ↘ 8개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2181 | 오목 승리 판정 | ↘ 8개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2182 | 오목 승리 판정 | ↘ 8개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2183 | 오목 승리 판정 | ↘ 8개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2184 | 오목 승리 판정 | ↘ 8개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2185 | 오목 승리 판정 | ↘ 8개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2186 | 오목 승리 판정 | ↘ 8개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2187 | 오목 승리 판정 | ↘ 8개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2188 | 오목 승리 판정 | ↘ 8개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2189 | 오목 승리 판정 | ↘ 8개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2190 | 오목 승리 판정 | ↘ 8개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2191 | 오목 승리 판정 | ↘ 8개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2192 | 오목 승리 판정 | ↘ 8개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2193 | 오목 승리 판정 | ↘ 8개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2194 | 오목 승리 판정 | ↘ 8개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2195 | 오목 승리 판정 | ↘ 8개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2196 | 오목 승리 판정 | ↘ 8개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2197 | 오목 승리 판정 | ↘ 8개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2198 | 오목 승리 판정 | ↘ 8개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2199 | 오목 승리 판정 | ↘ 9개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2200 | 오목 승리 판정 | ↘ 9개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2201 | 오목 승리 판정 | ↘ 9개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2202 | 오목 승리 판정 | ↘ 9개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2203 | 오목 승리 판정 | ↘ 9개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2204 | 오목 승리 판정 | ↘ 9개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2205 | 오목 승리 판정 | ↘ 9개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2206 | 오목 승리 판정 | ↘ 9개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2207 | 오목 승리 판정 | ↘ 9개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2208 | 오목 승리 판정 | ↘ 9개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2209 | 오목 승리 판정 | ↘ 9개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2210 | 오목 승리 판정 | ↘ 9개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2211 | 오목 승리 판정 | ↘ 9개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2212 | 오목 승리 판정 | ↘ 9개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2213 | 오목 승리 판정 | ↘ 9개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2214 | 오목 승리 판정 | ↘ 9개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2215 | 오목 승리 판정 | ↘ 9개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2216 | 오목 승리 판정 | ↘ 9개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2217 | 오목 승리 판정 | ↘ 9개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2218 | 오목 승리 판정 | ↘ 9개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2219 | 오목 승리 판정 | ↘ 9개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2220 | 오목 승리 판정 | ↘ 9개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2221 | 오목 승리 판정 | ↘ 9개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2222 | 오목 승리 판정 | ↘ 9개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2223 | 오목 승리 판정 | ↘ 9개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2224 | 오목 승리 판정 | ↘ 9개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2225 | 오목 승리 판정 | ↘ 9개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2226 | 오목 승리 판정 | ↘ 9개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2227 | 오목 승리 판정 | ↘ 9개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2228 | 오목 승리 판정 | ↘ 9개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2229 | 오목 승리 판정 | ↘ 9개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2230 | 오목 승리 판정 | ↘ 9개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2231 | 오목 승리 판정 | ↘ 9개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2232 | 오목 승리 판정 | ↘ 9개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2233 | 오목 승리 판정 | ↘ 9개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2234 | 오목 승리 판정 | ↘ 9개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2235 | 오목 승리 판정 | ↗ 5개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2236 | 오목 승리 판정 | ↗ 5개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2237 | 오목 승리 판정 | ↗ 5개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2238 | 오목 승리 판정 | ↗ 5개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2239 | 오목 승리 판정 | ↗ 5개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2240 | 오목 승리 판정 | ↗ 5개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2241 | 오목 승리 판정 | ↗ 5개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2242 | 오목 승리 판정 | ↗ 5개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2243 | 오목 승리 판정 | ↗ 5개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2244 | 오목 승리 판정 | ↗ 5개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2245 | 오목 승리 판정 | ↗ 5개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2246 | 오목 승리 판정 | ↗ 5개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2247 | 오목 승리 판정 | ↗ 5개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2248 | 오목 승리 판정 | ↗ 5개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2249 | 오목 승리 판정 | ↗ 5개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2250 | 오목 승리 판정 | ↗ 5개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2251 | 오목 승리 판정 | ↗ 5개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2252 | 오목 승리 판정 | ↗ 5개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2253 | 오목 승리 판정 | ↗ 5개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2254 | 오목 승리 판정 | ↗ 5개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2255 | 오목 승리 판정 | ↗ 5개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2256 | 오목 승리 판정 | ↗ 5개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2257 | 오목 승리 판정 | ↗ 5개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2258 | 오목 승리 판정 | ↗ 5개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2259 | 오목 승리 판정 | ↗ 5개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2260 | 오목 승리 판정 | ↗ 5개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2261 | 오목 승리 판정 | ↗ 5개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2262 | 오목 승리 판정 | ↗ 5개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2263 | 오목 승리 판정 | ↗ 5개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2264 | 오목 승리 판정 | ↗ 5개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2265 | 오목 승리 판정 | ↗ 5개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2266 | 오목 승리 판정 | ↗ 5개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2267 | 오목 승리 판정 | ↗ 5개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2268 | 오목 승리 판정 | ↗ 5개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2269 | 오목 승리 판정 | ↗ 5개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2270 | 오목 승리 판정 | ↗ 5개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2271 | 오목 승리 판정 | ↗ 6개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2272 | 오목 승리 판정 | ↗ 6개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2273 | 오목 승리 판정 | ↗ 6개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2274 | 오목 승리 판정 | ↗ 6개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2275 | 오목 승리 판정 | ↗ 6개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2276 | 오목 승리 판정 | ↗ 6개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2277 | 오목 승리 판정 | ↗ 6개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2278 | 오목 승리 판정 | ↗ 6개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2279 | 오목 승리 판정 | ↗ 6개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2280 | 오목 승리 판정 | ↗ 6개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2281 | 오목 승리 판정 | ↗ 6개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2282 | 오목 승리 판정 | ↗ 6개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2283 | 오목 승리 판정 | ↗ 6개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2284 | 오목 승리 판정 | ↗ 6개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2285 | 오목 승리 판정 | ↗ 6개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2286 | 오목 승리 판정 | ↗ 6개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2287 | 오목 승리 판정 | ↗ 6개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2288 | 오목 승리 판정 | ↗ 6개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2289 | 오목 승리 판정 | ↗ 6개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2290 | 오목 승리 판정 | ↗ 6개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2291 | 오목 승리 판정 | ↗ 6개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2292 | 오목 승리 판정 | ↗ 6개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2293 | 오목 승리 판정 | ↗ 6개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2294 | 오목 승리 판정 | ↗ 6개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2295 | 오목 승리 판정 | ↗ 6개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2296 | 오목 승리 판정 | ↗ 6개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2297 | 오목 승리 판정 | ↗ 6개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2298 | 오목 승리 판정 | ↗ 6개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2299 | 오목 승리 판정 | ↗ 6개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2300 | 오목 승리 판정 | ↗ 6개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2301 | 오목 승리 판정 | ↗ 6개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2302 | 오목 승리 판정 | ↗ 6개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2303 | 오목 승리 판정 | ↗ 6개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2304 | 오목 승리 판정 | ↗ 6개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2305 | 오목 승리 판정 | ↗ 6개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2306 | 오목 승리 판정 | ↗ 6개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2307 | 오목 승리 판정 | ↗ 7개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2308 | 오목 승리 판정 | ↗ 7개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2309 | 오목 승리 판정 | ↗ 7개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2310 | 오목 승리 판정 | ↗ 7개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2311 | 오목 승리 판정 | ↗ 7개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2312 | 오목 승리 판정 | ↗ 7개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2313 | 오목 승리 판정 | ↗ 7개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2314 | 오목 승리 판정 | ↗ 7개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2315 | 오목 승리 판정 | ↗ 7개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2316 | 오목 승리 판정 | ↗ 7개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2317 | 오목 승리 판정 | ↗ 7개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2318 | 오목 승리 판정 | ↗ 7개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2319 | 오목 승리 판정 | ↗ 7개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2320 | 오목 승리 판정 | ↗ 7개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2321 | 오목 승리 판정 | ↗ 7개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2322 | 오목 승리 판정 | ↗ 7개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2323 | 오목 승리 판정 | ↗ 7개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2324 | 오목 승리 판정 | ↗ 7개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2325 | 오목 승리 판정 | ↗ 7개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2326 | 오목 승리 판정 | ↗ 7개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2327 | 오목 승리 판정 | ↗ 7개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2328 | 오목 승리 판정 | ↗ 7개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2329 | 오목 승리 판정 | ↗ 7개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2330 | 오목 승리 판정 | ↗ 7개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2331 | 오목 승리 판정 | ↗ 7개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2332 | 오목 승리 판정 | ↗ 7개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2333 | 오목 승리 판정 | ↗ 7개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2334 | 오목 승리 판정 | ↗ 7개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2335 | 오목 승리 판정 | ↗ 7개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2336 | 오목 승리 판정 | ↗ 7개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2337 | 오목 승리 판정 | ↗ 7개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2338 | 오목 승리 판정 | ↗ 7개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2339 | 오목 승리 판정 | ↗ 7개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2340 | 오목 승리 판정 | ↗ 7개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2341 | 오목 승리 판정 | ↗ 7개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2342 | 오목 승리 판정 | ↗ 7개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2343 | 오목 승리 판정 | ↗ 8개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2344 | 오목 승리 판정 | ↗ 8개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2345 | 오목 승리 판정 | ↗ 8개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2346 | 오목 승리 판정 | ↗ 8개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2347 | 오목 승리 판정 | ↗ 8개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2348 | 오목 승리 판정 | ↗ 8개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2349 | 오목 승리 판정 | ↗ 8개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2350 | 오목 승리 판정 | ↗ 8개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2351 | 오목 승리 판정 | ↗ 8개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2352 | 오목 승리 판정 | ↗ 8개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2353 | 오목 승리 판정 | ↗ 8개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2354 | 오목 승리 판정 | ↗ 8개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2355 | 오목 승리 판정 | ↗ 8개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2356 | 오목 승리 판정 | ↗ 8개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2357 | 오목 승리 판정 | ↗ 8개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2358 | 오목 승리 판정 | ↗ 8개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2359 | 오목 승리 판정 | ↗ 8개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2360 | 오목 승리 판정 | ↗ 8개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2361 | 오목 승리 판정 | ↗ 8개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2362 | 오목 승리 판정 | ↗ 8개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2363 | 오목 승리 판정 | ↗ 8개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2364 | 오목 승리 판정 | ↗ 8개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2365 | 오목 승리 판정 | ↗ 8개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2366 | 오목 승리 판정 | ↗ 8개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2367 | 오목 승리 판정 | ↗ 8개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2368 | 오목 승리 판정 | ↗ 8개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2369 | 오목 승리 판정 | ↗ 8개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2370 | 오목 승리 판정 | ↗ 8개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2371 | 오목 승리 판정 | ↗ 8개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2372 | 오목 승리 판정 | ↗ 8개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2373 | 오목 승리 판정 | ↗ 8개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2374 | 오목 승리 판정 | ↗ 8개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2375 | 오목 승리 판정 | ↗ 8개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2376 | 오목 승리 판정 | ↗ 8개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2377 | 오목 승리 판정 | ↗ 8개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2378 | 오목 승리 판정 | ↗ 8개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2379 | 오목 승리 판정 | ↗ 9개 · 가운데 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2380 | 오목 승리 판정 | ↗ 9개 · 가운데 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2381 | 오목 승리 판정 | ↗ 9개 · 가운데 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2382 | 오목 승리 판정 | ↗ 9개 · 가운데 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2383 | 오목 승리 판정 | ↗ 9개 · 가운데 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2384 | 오목 승리 판정 | ↗ 9개 · 가운데 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2385 | 오목 승리 판정 | ↗ 9개 · 위 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2386 | 오목 승리 판정 | ↗ 9개 · 위 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2387 | 오목 승리 판정 | ↗ 9개 · 위 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2388 | 오목 승리 판정 | ↗ 9개 · 위 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2389 | 오목 승리 판정 | ↗ 9개 · 위 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2390 | 오목 승리 판정 | ↗ 9개 · 위 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2391 | 오목 승리 판정 | ↗ 9개 · 아래 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2392 | 오목 승리 판정 | ↗ 9개 · 아래 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2393 | 오목 승리 판정 | ↗ 9개 · 아래 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2394 | 오목 승리 판정 | ↗ 9개 · 아래 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2395 | 오목 승리 판정 | ↗ 9개 · 아래 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2396 | 오목 승리 판정 | ↗ 9개 · 아래 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2397 | 오목 승리 판정 | ↗ 9개 · 왼쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2398 | 오목 승리 판정 | ↗ 9개 · 왼쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2399 | 오목 승리 판정 | ↗ 9개 · 왼쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2400 | 오목 승리 판정 | ↗ 9개 · 왼쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2401 | 오목 승리 판정 | ↗ 9개 · 왼쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2402 | 오목 승리 판정 | ↗ 9개 · 왼쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2403 | 오목 승리 판정 | ↗ 9개 · 오른쪽 가장자리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2404 | 오목 승리 판정 | ↗ 9개 · 오른쪽 가장자리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2405 | 오목 승리 판정 | ↗ 9개 · 오른쪽 가장자리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2406 | 오목 승리 판정 | ↗ 9개 · 오른쪽 가장자리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2407 | 오목 승리 판정 | ↗ 9개 · 오른쪽 가장자리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2408 | 오목 승리 판정 | ↗ 9개 · 오른쪽 가장자리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2409 | 오목 승리 판정 | ↗ 9개 · 모서리 · 흑 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2410 | 오목 승리 판정 | ↗ 9개 · 모서리 · 흑 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2411 | 오목 승리 판정 | ↗ 9개 · 모서리 · 흑 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2412 | 오목 승리 판정 | ↗ 9개 · 모서리 · 백 · 마지막 돌에서 승 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2413 | 오목 승리 판정 | ↗ 9개 · 모서리 · 백 · 그 전엔 안 끝남(5줄) | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2414 | 오목 승리 판정 | ↗ 9개 · 모서리 · 백 · winLine 돌이 모두 그 색 | OmokEngine.play/lineThrough | OK | omok_audit_test "모든 자리·방향의 5~9 줄"(4방향 × 5~9 × 모든 시작 칸 × 두 색, 3000+ 판) + "엔진 ↔ 기준(판 전체 훑기)" 400판 매 수 |
| M4-2415 | 오목 엔진 | 넷은 승 아님 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2416 | 오목 엔진 | 띈 다섯 아님 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2417 | 오목 엔진 | 장목(6+) 승 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2418 | 오목 엔진 | 양쪽 막힌 다섯 승 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2419 | 오목 엔진 | 두 방향 동시 다섯(가로 우선) | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2420 | 오목 엔진 | 225번째 흑 수 비김 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2421 | 오목 엔진 | 비김 뒤 play false | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2422 | 오목 엔진 | 끝난 판 undoPair false | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2423 | 오목 엔진 | 범위 밖 −1·225 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2424 | 오목 엔진 | 빈칸 아님 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2425 | 오목 엔진 | 차례 번갈아 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2426 | 오목 엔진 | undoPair 두 수 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2427 | 오목 엔진 | undoPair 흑 차례만 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2428 | 오목 엔진 | fromJson 중복 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2429 | 오목 엔진 | fromJson 225 이상 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2430 | 오목 엔진 | fromJson 음수 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2431 | 오목 엔진 | fromJson 문자·실수·null | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2432 | 오목 엔진 | fromJson 다섯 있는 판 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2433 | 오목 엔진 | fromJson 꽉 찬 판 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2434 | 오목 엔진 | fromJson 배열 아님 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2435 | 오목 엔진 | fromJson 홀수 길이 허용 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2436 | 오목 엔진 | toJson 왕복 | OmokEngine | OK | omok_audit_test(기준 대조 400판·비김 무늬 무작위 순서 200개·퍼징 20000번) + omok_engine_test |
| M4-2437 | 오목 엔진 동작 | play · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2438 | 오목 엔진 동작 | play · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2439 | 오목 엔진 동작 | play · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2440 | 오목 엔진 동작 | play · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2441 | 오목 엔진 동작 | play · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2442 | 오목 엔진 동작 | play · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2443 | 오목 엔진 동작 | play · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2444 | 오목 엔진 동작 | play · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2445 | 오목 엔진 동작 | undoPair · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2446 | 오목 엔진 동작 | undoPair · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2447 | 오목 엔진 동작 | undoPair · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2448 | 오목 엔진 동작 | undoPair · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2449 | 오목 엔진 동작 | undoPair · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2450 | 오목 엔진 동작 | undoPair · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2451 | 오목 엔진 동작 | undoPair · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2452 | 오목 엔진 동작 | undoPair · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2453 | 오목 엔진 동작 | toJson · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2454 | 오목 엔진 동작 | toJson · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2455 | 오목 엔진 동작 | toJson · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2456 | 오목 엔진 동작 | toJson · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2457 | 오목 엔진 동작 | toJson · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2458 | 오목 엔진 동작 | toJson · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2459 | 오목 엔진 동작 | toJson · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2460 | 오목 엔진 동작 | toJson · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2461 | 오목 엔진 동작 | fromJson(toJson) · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2462 | 오목 엔진 동작 | fromJson(toJson) · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2463 | 오목 엔진 동작 | fromJson(toJson) · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2464 | 오목 엔진 동작 | fromJson(toJson) · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2465 | 오목 엔진 동작 | fromJson(toJson) · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2466 | 오목 엔진 동작 | fromJson(toJson) · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2467 | 오목 엔진 동작 | fromJson(toJson) · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2468 | 오목 엔진 동작 | fromJson(toJson) · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2469 | 오목 엔진 동작 | canUndoPair · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2470 | 오목 엔진 동작 | canUndoPair · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2471 | 오목 엔진 동작 | canUndoPair · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2472 | 오목 엔진 동작 | canUndoPair · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2473 | 오목 엔진 동작 | canUndoPair · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2474 | 오목 엔진 동작 | canUndoPair · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2475 | 오목 엔진 동작 | canUndoPair · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2476 | 오목 엔진 동작 | canUndoPair · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2477 | 오목 엔진 동작 | winLine · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2478 | 오목 엔진 동작 | winLine · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2479 | 오목 엔진 동작 | winLine · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2480 | 오목 엔진 동작 | winLine · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2481 | 오목 엔진 동작 | winLine · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2482 | 오목 엔진 동작 | winLine · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2483 | 오목 엔진 동작 | winLine · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2484 | 오목 엔진 동작 | winLine · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2485 | 오목 엔진 동작 | toPlay · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2486 | 오목 엔진 동작 | toPlay · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2487 | 오목 엔진 동작 | toPlay · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2488 | 오목 엔진 동작 | toPlay · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2489 | 오목 엔진 동작 | toPlay · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2490 | 오목 엔진 동작 | toPlay · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2491 | 오목 엔진 동작 | toPlay · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2492 | 오목 엔진 동작 | toPlay · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2493 | 오목 엔진 동작 | status · 빈 판 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2494 | 오목 엔진 동작 | status · 한 수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2495 | 오목 엔진 동작 | status · 흑 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2496 | 오목 엔진 동작 | status · 백 차례 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2497 | 오목 엔진 동작 | status · 흑 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2498 | 오목 엔진 동작 | status · 백 이김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2499 | 오목 엔진 동작 | status · 비김 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2500 | 오목 엔진 동작 | status · 224수 | OmokEngine | OK | omok_audit_test 기준 대조(끝난 판에서 225칸 모두 play false·undoPair false·fromJson null) + omok_engine_test |
| M4-2501 | 오목 컴퓨터 | 쉬움 · 늘 빈칸 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2502 | 오목 컴퓨터 | 쉬움 · 늘 빈칸 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2503 | 오목 컴퓨터 | 쉬움 · 늘 빈칸 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2504 | 오목 컴퓨터 | 쉬움 · 늘 빈칸 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2505 | 오목 컴퓨터 | 쉬움 · 엔진을 바꾸지 않음 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2506 | 오목 컴퓨터 | 쉬움 · 엔진을 바꾸지 않음 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2507 | 오목 컴퓨터 | 쉬움 · 엔진을 바꾸지 않음 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2508 | 오목 컴퓨터 | 쉬움 · 엔진을 바꾸지 않음 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2509 | 오목 컴퓨터 | 쉬움 · 같은 판·seed면 같은 수 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2510 | 오목 컴퓨터 | 쉬움 · 같은 판·seed면 같은 수 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2511 | 오목 컴퓨터 | 쉬움 · 같은 판·seed면 같은 수 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2512 | 오목 컴퓨터 | 쉬움 · 같은 판·seed면 같은 수 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2513 | 오목 컴퓨터 | 쉬움 · 기준 구현과 같은 수 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2514 | 오목 컴퓨터 | 쉬움 · 기준 구현과 같은 수 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2515 | 오목 컴퓨터 | 쉬움 · 기준 구현과 같은 수 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2516 | 오목 컴퓨터 | 쉬움 · 기준 구현과 같은 수 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2517 | 오목 컴퓨터 | 쉬움 · 바로 다섯 만들기 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2518 | 오목 컴퓨터 | 쉬움 · 바로 다섯 만들기 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2519 | 오목 컴퓨터 | 쉬움 · 바로 다섯 만들기 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2520 | 오목 컴퓨터 | 쉬움 · 바로 다섯 만들기 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2521 | 오목 컴퓨터 | 쉬움 · 상대 다섯 막기 · 초반 | chooseOmokMove | NOTE | 계획 B-7대로 50% 막기 + 나머지는 위 3개 무작위(막는 칸이 대개 1등) → 실제 막기 약 80%. 기준과 같음 |
| M4-2522 | 오목 컴퓨터 | 쉬움 · 상대 다섯 막기 · 중반 40~120 | chooseOmokMove | NOTE | 계획 B-7대로 50% 막기 + 나머지는 위 3개 무작위(막는 칸이 대개 1등) → 실제 막기 약 80%. 기준과 같음 |
| M4-2523 | 오목 컴퓨터 | 쉬움 · 상대 다섯 막기 · 막바지 | chooseOmokMove | NOTE | 계획 B-7대로 50% 막기 + 나머지는 위 3개 무작위(막는 칸이 대개 1등) → 실제 막기 약 80%. 기준과 같음 |
| M4-2524 | 오목 컴퓨터 | 쉬움 · 상대 다섯 막기 · 가장자리 근처 | chooseOmokMove | NOTE | 계획 B-7대로 50% 막기 + 나머지는 위 3개 무작위(막는 칸이 대개 1등) → 실제 막기 약 80%. 기준과 같음 |
| M4-2525 | 오목 컴퓨터 | 쉬움 · 시간 상한 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2526 | 오목 컴퓨터 | 쉬움 · 시간 상한 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2527 | 오목 컴퓨터 | 쉬움 · 시간 상한 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2528 | 오목 컴퓨터 | 쉬움 · 시간 상한 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2529 | 오목 컴퓨터 | 쉬움 · 거의 찬 판 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2530 | 오목 컴퓨터 | 쉬움 · 거의 찬 판 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2531 | 오목 컴퓨터 | 쉬움 · 거의 찬 판 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2532 | 오목 컴퓨터 | 쉬움 · 거의 찬 판 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2533 | 오목 컴퓨터 | 쉬움 · 빈 판이면 가운데 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2534 | 오목 컴퓨터 | 쉬움 · 빈 판이면 가운데 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2535 | 오목 컴퓨터 | 쉬움 · 빈 판이면 가운데 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2536 | 오목 컴퓨터 | 쉬움 · 빈 판이면 가운데 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2537 | 오목 컴퓨터 | 보통 · 늘 빈칸 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2538 | 오목 컴퓨터 | 보통 · 늘 빈칸 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2539 | 오목 컴퓨터 | 보통 · 늘 빈칸 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2540 | 오목 컴퓨터 | 보통 · 늘 빈칸 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2541 | 오목 컴퓨터 | 보통 · 엔진을 바꾸지 않음 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2542 | 오목 컴퓨터 | 보통 · 엔진을 바꾸지 않음 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2543 | 오목 컴퓨터 | 보통 · 엔진을 바꾸지 않음 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2544 | 오목 컴퓨터 | 보통 · 엔진을 바꾸지 않음 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2545 | 오목 컴퓨터 | 보통 · 같은 판·seed면 같은 수 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2546 | 오목 컴퓨터 | 보통 · 같은 판·seed면 같은 수 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2547 | 오목 컴퓨터 | 보통 · 같은 판·seed면 같은 수 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2548 | 오목 컴퓨터 | 보통 · 같은 판·seed면 같은 수 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2549 | 오목 컴퓨터 | 보통 · 기준 구현과 같은 수 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2550 | 오목 컴퓨터 | 보통 · 기준 구현과 같은 수 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2551 | 오목 컴퓨터 | 보통 · 기준 구현과 같은 수 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2552 | 오목 컴퓨터 | 보통 · 기준 구현과 같은 수 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2553 | 오목 컴퓨터 | 보통 · 바로 다섯 만들기 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2554 | 오목 컴퓨터 | 보통 · 바로 다섯 만들기 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2555 | 오목 컴퓨터 | 보통 · 바로 다섯 만들기 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2556 | 오목 컴퓨터 | 보통 · 바로 다섯 만들기 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2557 | 오목 컴퓨터 | 보통 · 상대 다섯 막기 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2558 | 오목 컴퓨터 | 보통 · 상대 다섯 막기 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2559 | 오목 컴퓨터 | 보통 · 상대 다섯 막기 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2560 | 오목 컴퓨터 | 보통 · 상대 다섯 막기 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2561 | 오목 컴퓨터 | 보통 · 시간 상한 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2562 | 오목 컴퓨터 | 보통 · 시간 상한 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2563 | 오목 컴퓨터 | 보통 · 시간 상한 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2564 | 오목 컴퓨터 | 보통 · 시간 상한 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2565 | 오목 컴퓨터 | 보통 · 거의 찬 판 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2566 | 오목 컴퓨터 | 보통 · 거의 찬 판 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2567 | 오목 컴퓨터 | 보통 · 거의 찬 판 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2568 | 오목 컴퓨터 | 보통 · 거의 찬 판 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2569 | 오목 컴퓨터 | 보통 · 빈 판이면 가운데 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2570 | 오목 컴퓨터 | 보통 · 빈 판이면 가운데 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2571 | 오목 컴퓨터 | 보통 · 빈 판이면 가운데 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2572 | 오목 컴퓨터 | 보통 · 빈 판이면 가운데 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2573 | 오목 컴퓨터 | 어려움 · 늘 빈칸 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2574 | 오목 컴퓨터 | 어려움 · 늘 빈칸 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2575 | 오목 컴퓨터 | 어려움 · 늘 빈칸 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2576 | 오목 컴퓨터 | 어려움 · 늘 빈칸 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2577 | 오목 컴퓨터 | 어려움 · 엔진을 바꾸지 않음 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2578 | 오목 컴퓨터 | 어려움 · 엔진을 바꾸지 않음 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2579 | 오목 컴퓨터 | 어려움 · 엔진을 바꾸지 않음 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2580 | 오목 컴퓨터 | 어려움 · 엔진을 바꾸지 않음 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2581 | 오목 컴퓨터 | 어려움 · 같은 판·seed면 같은 수 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2582 | 오목 컴퓨터 | 어려움 · 같은 판·seed면 같은 수 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2583 | 오목 컴퓨터 | 어려움 · 같은 판·seed면 같은 수 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2584 | 오목 컴퓨터 | 어려움 · 같은 판·seed면 같은 수 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2585 | 오목 컴퓨터 | 어려움 · 기준 구현과 같은 수 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2586 | 오목 컴퓨터 | 어려움 · 기준 구현과 같은 수 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2587 | 오목 컴퓨터 | 어려움 · 기준 구현과 같은 수 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2588 | 오목 컴퓨터 | 어려움 · 기준 구현과 같은 수 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2589 | 오목 컴퓨터 | 어려움 · 바로 다섯 만들기 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2590 | 오목 컴퓨터 | 어려움 · 바로 다섯 만들기 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2591 | 오목 컴퓨터 | 어려움 · 바로 다섯 만들기 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2592 | 오목 컴퓨터 | 어려움 · 바로 다섯 만들기 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2593 | 오목 컴퓨터 | 어려움 · 상대 다섯 막기 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2594 | 오목 컴퓨터 | 어려움 · 상대 다섯 막기 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2595 | 오목 컴퓨터 | 어려움 · 상대 다섯 막기 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2596 | 오목 컴퓨터 | 어려움 · 상대 다섯 막기 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2597 | 오목 컴퓨터 | 어려움 · 시간 상한 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2598 | 오목 컴퓨터 | 어려움 · 시간 상한 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2599 | 오목 컴퓨터 | 어려움 · 시간 상한 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2600 | 오목 컴퓨터 | 어려움 · 시간 상한 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2601 | 오목 컴퓨터 | 어려움 · 거의 찬 판 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2602 | 오목 컴퓨터 | 어려움 · 거의 찬 판 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2603 | 오목 컴퓨터 | 어려움 · 거의 찬 판 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2604 | 오목 컴퓨터 | 어려움 · 거의 찬 판 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2605 | 오목 컴퓨터 | 어려움 · 빈 판이면 가운데 · 초반 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2606 | 오목 컴퓨터 | 어려움 · 빈 판이면 가운데 · 중반 40~120 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2607 | 오목 컴퓨터 | 어려움 · 빈 판이면 가운데 · 막바지 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2608 | 오목 컴퓨터 | 어려움 · 빈 판이면 가운데 · 가장자리 근처 | chooseOmokMove | OK | omok_audit_test "컴퓨터 ↔ 기준 컴퓨터"(1500판 × 3난이도, 쉬움은 무작위 호출 순서까지 같음) + "바로 다섯·막기"(3000판 × seed 6) + 컴퓨터 대국 300판 + 시간(어려움 200판 평균<20ms 최대<100ms) |
| M4-2609 | 오목 판 입력 | 393 폭 · 칸 가운데 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2610 | 오목 판 입력 | 393 폭 · 칸 가운데 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2611 | 오목 판 입력 | 393 폭 · 칸 가운데 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2612 | 오목 판 입력 | 393 폭 · 칸 경계 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2613 | 오목 판 입력 | 393 폭 · 칸 경계 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2614 | 오목 판 입력 | 393 폭 · 칸 경계 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2615 | 오목 판 입력 | 393 폭 · 판 가장자리 0~11.5 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2616 | 오목 판 입력 | 393 폭 · 판 가장자리 0~11.5 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2617 | 오목 판 입력 | 393 폭 · 판 가장자리 0~11.5 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2618 | 오목 판 입력 | 393 폭 · 판 밖 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2619 | 오목 판 입력 | 393 폭 · 판 밖 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2620 | 오목 판 입력 | 393 폭 · 판 밖 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2621 | 오목 판 입력 | 393 폭 · 모서리 칸 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2622 | 오목 판 입력 | 393 폭 · 모서리 칸 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2623 | 오목 판 입력 | 393 폭 · 모서리 칸 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2624 | 오목 판 입력 | 375 폭 · 칸 가운데 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2625 | 오목 판 입력 | 375 폭 · 칸 가운데 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2626 | 오목 판 입력 | 375 폭 · 칸 가운데 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2627 | 오목 판 입력 | 375 폭 · 칸 경계 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2628 | 오목 판 입력 | 375 폭 · 칸 경계 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2629 | 오목 판 입력 | 375 폭 · 칸 경계 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2630 | 오목 판 입력 | 375 폭 · 판 가장자리 0~11.5 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2631 | 오목 판 입력 | 375 폭 · 판 가장자리 0~11.5 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2632 | 오목 판 입력 | 375 폭 · 판 가장자리 0~11.5 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2633 | 오목 판 입력 | 375 폭 · 판 밖 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2634 | 오목 판 입력 | 375 폭 · 판 밖 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2635 | 오목 판 입력 | 375 폭 · 판 밖 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2636 | 오목 판 입력 | 375 폭 · 모서리 칸 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2637 | 오목 판 입력 | 375 폭 · 모서리 칸 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2638 | 오목 판 입력 | 375 폭 · 모서리 칸 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2639 | 오목 판 입력 | 320 폭 · 칸 가운데 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2640 | 오목 판 입력 | 320 폭 · 칸 가운데 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2641 | 오목 판 입력 | 320 폭 · 칸 가운데 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2642 | 오목 판 입력 | 320 폭 · 칸 경계 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2643 | 오목 판 입력 | 320 폭 · 칸 경계 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2644 | 오목 판 입력 | 320 폭 · 칸 경계 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2645 | 오목 판 입력 | 320 폭 · 판 가장자리 0~11.5 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2646 | 오목 판 입력 | 320 폭 · 판 가장자리 0~11.5 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2647 | 오목 판 입력 | 320 폭 · 판 가장자리 0~11.5 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2648 | 오목 판 입력 | 320 폭 · 판 밖 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2649 | 오목 판 입력 | 320 폭 · 판 밖 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2650 | 오목 판 입력 | 320 폭 · 판 밖 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2651 | 오목 판 입력 | 320 폭 · 모서리 칸 · 칸 번호 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2652 | 오목 판 입력 | 320 폭 · 모서리 칸 · 두 번 눌러 두기 여부 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2653 | 오목 판 입력 | 320 폭 · 모서리 칸 · 시맨틱 칸 위치 | omokPointAt/OmokBoard | OK | 코드 계산(반올림 + 0~14 자르기, 시맨틱 사각형과 같은 칸) + omok_page_test 320/393/375 테스트 |
| M4-2654 | 오목 생각 타이머 | 멈춤 시트 → 계속하기 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2655 | 오목 생각 타이머 | 멈춤 시트 → 계속하기 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2656 | 오목 생각 타이머 | 멈춤 시트 → 계속하기 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2657 | 오목 생각 타이머 | 멈춤 시트 → 계속하기 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2658 | 오목 생각 타이머 | 멈춤 시트 → 계속하기 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2659 | 오목 생각 타이머 | 멈춤·계속하기 연타(350ms 안) × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2660 | 오목 생각 타이머 | 멈춤·계속하기 연타(350ms 안) × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2661 | 오목 생각 타이머 | 멈춤·계속하기 연타(350ms 안) × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2662 | 오목 생각 타이머 | 멈춤·계속하기 연타(350ms 안) × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2663 | 오목 생각 타이머 | 멈춤·계속하기 연타(350ms 안) × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2664 | 오목 생각 타이머 | 규칙 시트 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2665 | 오목 생각 타이머 | 규칙 시트 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2666 | 오목 생각 타이머 | 규칙 시트 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2667 | 오목 생각 타이머 | 규칙 시트 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2668 | 오목 생각 타이머 | 규칙 시트 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2669 | 오목 생각 타이머 | 앱 숨김 → 돌아옴 → 계속하기 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2670 | 오목 생각 타이머 | 앱 숨김 → 돌아옴 → 계속하기 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2671 | 오목 생각 타이머 | 앱 숨김 → 돌아옴 → 계속하기 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2672 | 오목 생각 타이머 | 앱 숨김 → 돌아옴 → 계속하기 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2673 | 오목 생각 타이머 | 앱 숨김 → 돌아옴 → 계속하기 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2674 | 오목 생각 타이머 | inactive만 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2675 | 오목 생각 타이머 | inactive만 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2676 | 오목 생각 타이머 | inactive만 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2677 | 오목 생각 타이머 | inactive만 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2678 | 오목 생각 타이머 | inactive만 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2679 | 오목 생각 타이머 | 뒤로 버튼 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2680 | 오목 생각 타이머 | 뒤로 버튼 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2681 | 오목 생각 타이머 | 뒤로 버튼 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2682 | 오목 생각 타이머 | 뒤로 버튼 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2683 | 오목 생각 타이머 | 뒤로 버튼 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2684 | 오목 생각 타이머 | 시스템 뒤로 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2685 | 오목 생각 타이머 | 시스템 뒤로 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2686 | 오목 생각 타이머 | 시스템 뒤로 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2687 | 오목 생각 타이머 | 시스템 뒤로 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2688 | 오목 생각 타이머 | 시스템 뒤로 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2689 | 오목 생각 타이머 | 멈춤 → 새 게임(05) × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2690 | 오목 생각 타이머 | 멈춤 → 새 게임(05) × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2691 | 오목 생각 타이머 | 멈춤 → 새 게임(05) × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2692 | 오목 생각 타이머 | 멈춤 → 새 게임(05) × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2693 | 오목 생각 타이머 | 멈춤 → 새 게임(05) × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2694 | 오목 생각 타이머 | 멈춤 → 새 게임 → 05 취소 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2695 | 오목 생각 타이머 | 멈춤 → 새 게임 → 05 취소 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2696 | 오목 생각 타이머 | 멈춤 → 새 게임 → 05 취소 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2697 | 오목 생각 타이머 | 멈춤 → 새 게임 → 05 취소 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2698 | 오목 생각 타이머 | 멈춤 → 새 게임 → 05 취소 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2699 | 오목 생각 타이머 | 멈춤 → 목록으로 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2700 | 오목 생각 타이머 | 멈춤 → 목록으로 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2701 | 오목 생각 타이머 | 멈춤 → 목록으로 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2702 | 오목 생각 타이머 | 멈춤 → 목록으로 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2703 | 오목 생각 타이머 | 멈춤 → 목록으로 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2704 | 오목 생각 타이머 | 홀수 저장 이어 하기 + 전환 중 멈춤 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2705 | 오목 생각 타이머 | 홀수 저장 이어 하기 + 전환 중 멈춤 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2706 | 오목 생각 타이머 | 홀수 저장 이어 하기 + 전환 중 멈춤 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2707 | 오목 생각 타이머 | 홀수 저장 이어 하기 + 전환 중 멈춤 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2708 | 오목 생각 타이머 | 홀수 저장 이어 하기 + 전환 중 멈춤 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2709 | 오목 생각 타이머 | dispose × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2710 | 오목 생각 타이머 | dispose × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2711 | 오목 생각 타이머 | dispose × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2712 | 오목 생각 타이머 | dispose × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2713 | 오목 생각 타이머 | dispose × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2714 | 오목 생각 타이머 | 멈춤 중 키보드 U·Backspace × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2715 | 오목 생각 타이머 | 멈춤 중 키보드 U·Backspace × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2716 | 오목 생각 타이머 | 멈춤 중 키보드 U·Backspace × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2717 | 오목 생각 타이머 | 멈춤 중 키보드 U·Backspace × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2718 | 오목 생각 타이머 | 멈춤 중 키보드 U·Backspace × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2719 | 오목 생각 타이머 | 멈춘 뒤 컴퓨터가 이기는 수 × 멈춘 동안 백이 두지 않음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2720 | 오목 생각 타이머 | 멈춘 뒤 컴퓨터가 이기는 수 × 다시 돌면 정확히 한 번 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2721 | 오목 생각 타이머 | 멈춘 뒤 컴퓨터가 이기는 수 × 저장 수 = 엔진 수 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2722 | 오목 생각 타이머 | 멈춘 뒤 컴퓨터가 이기는 수 × 기록 빠짐·두 번 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2723 | 오목 생각 타이머 | 멈춘 뒤 컴퓨터가 이기는 수 × 끝난 저장 부활 없음 | OmokPageState._thinkTimer | OK | m4_audit_page_test "오목 생각 타이머 × 사건" 9개 + omok_page_test 생각 중 ‖·?·숨김·뒤로 + 코드 읽기(_computerMove 문지기, dispose 취소) |
| M4-2724 | 결과 지연 타이머 | 오목 · 뒤로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2725 | 결과 지연 타이머 | 오목 · 뒤로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2726 | 결과 지연 타이머 | 오목 · 뒤로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2727 | 결과 지연 타이머 | 오목 · 뒤로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2728 | 결과 지연 타이머 | 오목 · 뒤로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2729 | 결과 지연 타이머 | 오목 · 숨김 중 시스템 뒤로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2730 | 결과 지연 타이머 | 오목 · 숨김 중 시스템 뒤로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2731 | 결과 지연 타이머 | 오목 · 숨김 중 시스템 뒤로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2732 | 결과 지연 타이머 | 오목 · 숨김 중 시스템 뒤로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2733 | 결과 지연 타이머 | 오목 · 숨김 중 시스템 뒤로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2734 | 결과 지연 타이머 | 오목 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2735 | 결과 지연 타이머 | 오목 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2736 | 결과 지연 타이머 | 오목 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2737 | 결과 지연 타이머 | 오목 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2738 | 결과 지연 타이머 | 오목 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2739 | 결과 지연 타이머 | 오목 · 숨김 → 일찍 돌아옴 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2740 | 결과 지연 타이머 | 오목 · 숨김 → 일찍 돌아옴 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2741 | 결과 지연 타이머 | 오목 · 숨김 → 일찍 돌아옴 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2742 | 결과 지연 타이머 | 오목 · 숨김 → 일찍 돌아옴 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2743 | 결과 지연 타이머 | 오목 · 숨김 → 일찍 돌아옴 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2744 | 결과 지연 타이머 | 오목 · inactive만 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2745 | 결과 지연 타이머 | 오목 · inactive만 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2746 | 결과 지연 타이머 | 오목 · inactive만 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2747 | 결과 지연 타이머 | 오목 · inactive만 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2748 | 결과 지연 타이머 | 오목 · inactive만 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2749 | 결과 지연 타이머 | 오목 · Esc·P 키 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2750 | 결과 지연 타이머 | 오목 · Esc·P 키 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2751 | 결과 지연 타이머 | 오목 · Esc·P 키 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2752 | 결과 지연 타이머 | 오목 · Esc·P 키 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2753 | 결과 지연 타이머 | 오목 · Esc·P 키 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2754 | 결과 지연 타이머 | 오목 · ‖ 버튼 연타 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2755 | 결과 지연 타이머 | 오목 · ‖ 버튼 연타 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2756 | 결과 지연 타이머 | 오목 · ‖ 버튼 연타 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2757 | 결과 지연 타이머 | 오목 · ‖ 버튼 연타 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2758 | 결과 지연 타이머 | 오목 · ‖ 버튼 연타 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2759 | 결과 지연 타이머 | 오목 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2760 | 결과 지연 타이머 | 오목 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2761 | 결과 지연 타이머 | 오목 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2762 | 결과 지연 타이머 | 오목 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2763 | 결과 지연 타이머 | 오목 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2764 | 결과 지연 타이머 | 오목 · 결과 카드 새 게임 → 곧바로 뒤로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2765 | 결과 지연 타이머 | 오목 · 결과 카드 새 게임 → 곧바로 뒤로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2766 | 결과 지연 타이머 | 오목 · 결과 카드 새 게임 → 곧바로 뒤로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2767 | 결과 지연 타이머 | 오목 · 결과 카드 새 게임 → 곧바로 뒤로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2768 | 결과 지연 타이머 | 오목 · 결과 카드 새 게임 → 곧바로 뒤로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2769 | 결과 지연 타이머 | 오목 · 결과 카드 목록으로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2770 | 결과 지연 타이머 | 오목 · 결과 카드 목록으로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2771 | 결과 지연 타이머 | 오목 · 결과 카드 목록으로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2772 | 결과 지연 타이머 | 오목 · 결과 카드 목록으로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2773 | 결과 지연 타이머 | 오목 · 결과 카드 목록으로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2774 | 결과 지연 타이머 | 솔리테어 · 뒤로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2775 | 결과 지연 타이머 | 솔리테어 · 뒤로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2776 | 결과 지연 타이머 | 솔리테어 · 뒤로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2777 | 결과 지연 타이머 | 솔리테어 · 뒤로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2778 | 결과 지연 타이머 | 솔리테어 · 뒤로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2779 | 결과 지연 타이머 | 솔리테어 · 숨김 중 시스템 뒤로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2780 | 결과 지연 타이머 | 솔리테어 · 숨김 중 시스템 뒤로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2781 | 결과 지연 타이머 | 솔리테어 · 숨김 중 시스템 뒤로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2782 | 결과 지연 타이머 | 솔리테어 · 숨김 중 시스템 뒤로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2783 | 결과 지연 타이머 | 솔리테어 · 숨김 중 시스템 뒤로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2784 | 결과 지연 타이머 | 솔리테어 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2785 | 결과 지연 타이머 | 솔리테어 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2786 | 결과 지연 타이머 | 솔리테어 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2787 | 결과 지연 타이머 | 솔리테어 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2788 | 결과 지연 타이머 | 솔리테어 · 숨김 → 숨은 동안 시간 다 감 → 돌아옴 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2789 | 결과 지연 타이머 | 솔리테어 · 숨김 → 일찍 돌아옴 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2790 | 결과 지연 타이머 | 솔리테어 · 숨김 → 일찍 돌아옴 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2791 | 결과 지연 타이머 | 솔리테어 · 숨김 → 일찍 돌아옴 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2792 | 결과 지연 타이머 | 솔리테어 · 숨김 → 일찍 돌아옴 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2793 | 결과 지연 타이머 | 솔리테어 · 숨김 → 일찍 돌아옴 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2794 | 결과 지연 타이머 | 솔리테어 · inactive만 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2795 | 결과 지연 타이머 | 솔리테어 · inactive만 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2796 | 결과 지연 타이머 | 솔리테어 · inactive만 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2797 | 결과 지연 타이머 | 솔리테어 · inactive만 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2798 | 결과 지연 타이머 | 솔리테어 · inactive만 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2799 | 결과 지연 타이머 | 솔리테어 · Esc·P 키 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2800 | 결과 지연 타이머 | 솔리테어 · Esc·P 키 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2801 | 결과 지연 타이머 | 솔리테어 · Esc·P 키 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2802 | 결과 지연 타이머 | 솔리테어 · Esc·P 키 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2803 | 결과 지연 타이머 | 솔리테어 · Esc·P 키 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2804 | 결과 지연 타이머 | 솔리테어 · ‖ 버튼 연타 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2805 | 결과 지연 타이머 | 솔리테어 · ‖ 버튼 연타 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2806 | 결과 지연 타이머 | 솔리테어 · ‖ 버튼 연타 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2807 | 결과 지연 타이머 | 솔리테어 · ‖ 버튼 연타 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2808 | 결과 지연 타이머 | 솔리테어 · ‖ 버튼 연타 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2809 | 결과 지연 타이머 | 솔리테어 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2810 | 결과 지연 타이머 | 솔리테어 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2811 | 결과 지연 타이머 | 솔리테어 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2812 | 결과 지연 타이머 | 솔리테어 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2813 | 결과 지연 타이머 | 솔리테어 · 규칙 시트 + 숨김·돌아옴 뒤 닫기 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2814 | 결과 지연 타이머 | 솔리테어 · 결과 카드 새 게임 → 곧바로 뒤로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2815 | 결과 지연 타이머 | 솔리테어 · 결과 카드 새 게임 → 곧바로 뒤로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2816 | 결과 지연 타이머 | 솔리테어 · 결과 카드 새 게임 → 곧바로 뒤로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2817 | 결과 지연 타이머 | 솔리테어 · 결과 카드 새 게임 → 곧바로 뒤로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2818 | 결과 지연 타이머 | 솔리테어 · 결과 카드 새 게임 → 곧바로 뒤로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2819 | 결과 지연 타이머 | 솔리테어 · 결과 카드 목록으로 × 기록 정확히 1번 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2820 | 결과 지연 타이머 | 솔리테어 · 결과 카드 목록으로 × 저장 지워짐·부활 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2821 | 결과 지연 타이머 | 솔리테어 · 결과 카드 목록으로 × 결과 카드 위 멈춤 시트 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2822 | 결과 지연 타이머 | 솔리테어 · 결과 카드 목록으로 × 결과 카드 한 번만 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2823 | 결과 지연 타이머 | 솔리테어 · 결과 카드 목록으로 × 홈에 이어 하기 카드 없음 | _end/_finish/dispose | OK | m4_audit_page_test "결과 지연(600ms) × 사건" 게임 2 × 8개 + 기존 페이지 테스트 |
| M4-2824 | 크기·글자 | 솔리테어 393×852 ×1.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2825 | 크기·글자 | 솔리테어 393×852 ×1.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2826 | 크기·글자 | 솔리테어 393×852 ×1.3 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2827 | 크기·글자 | 솔리테어 393×852 ×1.3 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2828 | 크기·글자 | 솔리테어 393×852 ×2.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2829 | 크기·글자 | 솔리테어 393×852 ×2.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2830 | 크기·글자 | 솔리테어 375×667 ×1.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2831 | 크기·글자 | 솔리테어 375×667 ×1.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2832 | 크기·글자 | 솔리테어 375×667 ×1.3 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2833 | 크기·글자 | 솔리테어 375×667 ×1.3 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2834 | 크기·글자 | 솔리테어 375×667 ×2.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2835 | 크기·글자 | 솔리테어 375×667 ×2.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2836 | 크기·글자 | 솔리테어 320×568 ×1.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2837 | 크기·글자 | 솔리테어 320×568 ×1.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2838 | 크기·글자 | 솔리테어 320×568 ×1.3 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2839 | 크기·글자 | 솔리테어 320×568 ×1.3 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2840 | 크기·글자 | 솔리테어 320×568 ×2.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2841 | 크기·글자 | 솔리테어 320×568 ×2.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2842 | 크기·글자 | 오목 393×852 ×1.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2843 | 크기·글자 | 오목 393×852 ×1.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2844 | 크기·글자 | 오목 393×852 ×1.3 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2845 | 크기·글자 | 오목 393×852 ×1.3 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2846 | 크기·글자 | 오목 393×852 ×2.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2847 | 크기·글자 | 오목 393×852 ×2.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2848 | 크기·글자 | 오목 375×667 ×1.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2849 | 크기·글자 | 오목 375×667 ×1.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2850 | 크기·글자 | 오목 375×667 ×1.3 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2851 | 크기·글자 | 오목 375×667 ×1.3 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2852 | 크기·글자 | 오목 375×667 ×2.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2853 | 크기·글자 | 오목 375×667 ×2.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2854 | 크기·글자 | 오목 320×568 ×1.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2855 | 크기·글자 | 오목 320×568 ×1.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2856 | 크기·글자 | 오목 320×568 ×1.3 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2857 | 크기·글자 | 오목 320×568 ×1.3 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2858 | 크기·글자 | 오목 320×568 ×2.0 ko 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2859 | 크기·글자 | 오목 320×568 ×2.0 en 넘침 없음 | page | OK | 기존 행렬 테스트(solitaire_page_test·omok_page_test "크기·글자 크기·언어") 실행 통과 |
| M4-2860 | l10n | solitaireName · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2861 | l10n | solitaireName · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2862 | l10n | solitaireName · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2863 | l10n | solitaireTagline · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2864 | l10n | solitaireTagline · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2865 | l10n | solitaireTagline · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2866 | l10n | solitaireRule1 · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2867 | l10n | solitaireRule1 · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2868 | l10n | solitaireRule1 · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2869 | l10n | solitaireRule2 · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2870 | l10n | solitaireRule2 · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2871 | l10n | solitaireRule2 · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2872 | l10n | solitaireRule3 · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2873 | l10n | solitaireRule3 · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2874 | l10n | solitaireRule3 · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2875 | l10n | omokName · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2876 | l10n | omokName · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2877 | l10n | omokName · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2878 | l10n | omokTagline · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2879 | l10n | omokTagline · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2880 | l10n | omokTagline · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2881 | l10n | omokRule1 · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2882 | l10n | omokRule1 · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2883 | l10n | omokRule1 · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2884 | l10n | omokRule2 · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2885 | l10n | omokRule2 · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2886 | l10n | omokRule2 · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2887 | l10n | omokRule3 · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2888 | l10n | omokRule3 · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2889 | l10n | omokRule3 · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2890 | l10n | omokHintEasy · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2891 | l10n | omokHintEasy · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2892 | l10n | omokHintEasy · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2893 | l10n | omokHintNormal · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2894 | l10n | omokHintNormal · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2895 | l10n | omokHintNormal · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2896 | l10n | omokHintHard · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2897 | l10n | omokHintHard · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2898 | l10n | omokHintHard · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2899 | l10n | solitaireMoves · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2900 | l10n | solitaireMoves · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2901 | l10n | solitaireMoves · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2902 | l10n | solitaireHint · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2903 | l10n | solitaireHint · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2904 | l10n | solitaireHint · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2905 | l10n | solitaireAutoFinish · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2906 | l10n | solitaireAutoFinish · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2907 | l10n | solitaireAutoFinish · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2908 | l10n | solitaireBoard · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2909 | l10n | solitaireBoard · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2910 | l10n | solitaireBoard · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2911 | l10n | solitaireStock · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2912 | l10n | solitaireStock · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2913 | l10n | solitaireStock · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2914 | l10n | solitaireRecycle · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2915 | l10n | solitaireRecycle · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2916 | l10n | solitaireRecycle · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2917 | l10n | solitaireWaste · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2918 | l10n | solitaireWaste · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2919 | l10n | solitaireWaste · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2920 | l10n | solitaireFoundation · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2921 | l10n | solitaireFoundation · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2922 | l10n | solitaireFoundation · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2923 | l10n | solitaireFoundationEmpty · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2924 | l10n | solitaireFoundationEmpty · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2925 | l10n | solitaireFoundationEmpty · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2926 | l10n | solitaireColumnEmpty · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2927 | l10n | solitaireColumnEmpty · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2928 | l10n | solitaireColumnEmpty · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2929 | l10n | solitaireFaceDown · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2930 | l10n | solitaireFaceDown · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2931 | l10n | solitaireFaceDown · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2932 | l10n | solitaireCard · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2933 | l10n | solitaireCard · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2934 | l10n | solitaireCard · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2935 | l10n | suitHeart · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2936 | l10n | suitHeart · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2937 | l10n | suitHeart · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2938 | l10n | suitSpade · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2939 | l10n | suitSpade · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2940 | l10n | suitSpade · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2941 | l10n | suitDiamond · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2942 | l10n | suitDiamond · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2943 | l10n | suitDiamond · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2944 | l10n | suitClub · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2945 | l10n | suitClub · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2946 | l10n | suitClub · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2947 | l10n | rankAce · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2948 | l10n | rankAce · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2949 | l10n | rankAce · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2950 | l10n | rankJack · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2951 | l10n | rankJack · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2952 | l10n | rankJack · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2953 | l10n | rankQueen · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2954 | l10n | rankQueen · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2955 | l10n | rankQueen · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2956 | l10n | rankKing · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2957 | l10n | rankKing · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2958 | l10n | rankKing · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2959 | l10n | solitaireResultDetail · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2960 | l10n | solitaireResultDetail · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2961 | l10n | solitaireResultDetail · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2962 | l10n | omokMe · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2963 | l10n | omokMe · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2964 | l10n | omokMe · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2965 | l10n | omokComputer · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2966 | l10n | omokComputer · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2967 | l10n | omokComputer · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2968 | l10n | omokYourTurn · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2969 | l10n | omokYourTurn · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2970 | l10n | omokYourTurn · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2971 | l10n | omokThinking · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2972 | l10n | omokThinking · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2973 | l10n | omokThinking · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2974 | l10n | omokHint · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2975 | l10n | omokHint · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2976 | l10n | omokHint · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2977 | l10n | omokHintConfirm · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2978 | l10n | omokHintConfirm · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2979 | l10n | omokHintConfirm · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2980 | l10n | omokBoard · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2981 | l10n | omokBoard · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2982 | l10n | omokBoard · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2983 | l10n | omokPointLabel · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2984 | l10n | omokPointLabel · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2985 | l10n | omokPointLabel · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2986 | l10n | omokPointEmpty · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2987 | l10n | omokPointEmpty · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2988 | l10n | omokPointEmpty · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2989 | l10n | omokPointBlack · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2990 | l10n | omokPointBlack · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2991 | l10n | omokPointBlack · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2992 | l10n | omokPointWhite · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2993 | l10n | omokPointWhite · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2994 | l10n | omokPointWhite · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2995 | l10n | omokPointLast · en 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2996 | l10n | omokPointLast · ko 있음 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2997 | l10n | omokPointLast · 자리표시 이름·형 일치 | app_*.arb | OK | 스크립트로 en/ko 키·자리표시 비교 + gen-l10n diff 없음 + l10n_test |
| M4-2998 | 디자인(Figma 14) | 정보 줄 "이동 N"·시간 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-2999 | 디자인(Figma 14) | 카드 46×66·피치 52.33 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3000 | 디자인(Figma 14) | 윗줄 덱·버림·빈칸·모으는 곳 순서 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3001 | 디자인(Figma 14) | 모으는 곳 무늬 순서 하트·스페이드·다이아·클로버 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3002 | 디자인(Figma 14) | 빈 모으는 곳 회색 무늬 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3003 | 디자인(Figma 14) | 뒷면 먹색+안쪽 선 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3004 | 디자인(Figma 14) | 앞면 숫자 왼쪽 위·작은 무늬 오른쪽 위 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3005 | 디자인(Figma 14) | 맨 위 카드만 큰 무늬 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3006 | 디자인(Figma 14) | 빨강 cardRed | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3007 | 디자인(Figma 14) | 열 간격 뒷면 12·앞면 24 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3008 | 디자인(Figma 14) | 되돌리기·안내 아래(판이 남은 높이 사용) | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3009 | 디자인(Figma 14) | 빈 덱 다시 뒤집기 아이콘 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3010 | 디자인(Figma 14) | 빈 열 회색 자리 | SolitaireBoard | OK | Figma 4:199 스크린샷과 앱 렌더(393×852, Inter) 비교 |
| M4-3011 | 디자인(Figma 15) | 정보 줄 ● 나 ○ 컴퓨터 · 난이도 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3012 | 디자인(Figma 15) | 차례 알약 76×30 먹색 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3013 | 디자인(Figma 15) | 판 360 회색·모서리 12 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3014 | 디자인(Figma 15) | 줄 15개 간격 24 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3015 | 디자인(Figma 15) | 화점 5개 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3016 | 디자인(Figma 15) | 흑·백 돌 지름 20 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3017 | 디자인(Figma 15) | 마지막 수 빨간 점 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3018 | 디자인(Figma 15) | 되돌리기 판 아래 38 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3019 | 디자인(Figma 15) | 안내 문구 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3020 | 디자인(Figma 15) | 시간 글자 없음 | OmokBoard/OmokInfoBar | OK | Figma 4:330 스크린샷과 앱 렌더 비교 |
| M4-3021 | 상표·보안·빌드 | lib·arb·생성 l10n에 ♠♥♦♣ 글자 없음 | 전체 | OK | grep + source_rules_test |
| M4-3022 | 상표·보안·빌드 | Klondike·클론다이크 글자 없음 | 전체 | OK | grep(lib·arb·integration_test) |
| M4-3023 | 상표·보안·빌드 | 렌주·Gomoku·다른 제품 이름 없음 | 전체 | OK | grep |
| M4-3024 | 상표·보안·빌드 | 초록 펠트·특정 OS 카드 뒷면 없음 | 전체 | OK | 렌더 확인(흰 바탕·먹색 뒷면) |
| M4-3025 | 상표·보안·빌드 | 엔진·AI에 flutter import 없음 | 전체 | OK | source_rules_test |
| M4-3026 | 상표·보안·빌드 | 네트워크 사용 없음 | 전체 | OK | grep http/socket 없음 |
| M4-3027 | 상표·보안·빌드 | 개인정보 수집 없음 | 전체 | OK | 저장은 판 상태·기록만 |
| M4-3028 | 상표·보안·빌드 | Color(0x 직접 사용 없음(테마 밖) | 전체 | OK | source_rules_test |
| M4-3029 | 상표·보안·빌드 | 새 패키지 없음 | 전체 | OK | pubspec diff 없음 |
| M4-3030 | 상표·보안·빌드 | 저장 최악 크기 < 16KB | 전체 | OK | solitaire_engine_test |
| M4-3031 | 상표·보안·빌드 | AI isolate·Stopwatch 예산 없음 | 전체 | OK | 코드 읽기 |
| M4-3032 | 상표·보안·빌드 | pumpAndSettle 가능(Ticker 고리 없음) | 전체 | OK | 테스트 실행 |
| M4-3033 | 상표·보안·빌드 | RepaintBoundary로 판 다시 그리기 묶음 | 전체 | OK | 코드 읽기 |
| M4-3034 | 상표·보안·빌드 | 오목 점 위젯 225개는 Semantics만(그림은 CustomPainter 하나) | 전체 | OK | 코드 읽기 |
| M4-3035 | 상표·보안·빌드 | 결과 화면 오목 최고 기록 알약 없음 | 전체 | OK | omok_page_test |
| M4-3036 | 상표·보안·빌드 | omokHintHard en 문구 고침 | 전체 | OK | arb 확인 |
| M4-3037 | 상표·보안·빌드 | dart format | 전체 | OK | 실행 |
| M4-3038 | 상표·보안·빌드 | flutter analyze No issues | 전체 | OK | 실행 |
| M4-3039 | 상표·보안·빌드 | flutter test 전부 | 전체 | OK | 실행 |
| M4-3040 | 상표·보안·빌드 | gen-l10n diff 없음 | 전체 | OK | 실행 |
| M4-3041 | 상표·보안·빌드 | 통합 테스트 solitaire_flow·omok_flow | 전체 | OK | xvfb 실행 |
| M4-3042 | 상표·보안·빌드 | 기존 통합 테스트 5개 | 전체 | OK | xvfb 실행 |
| M4-3043 | 상표·보안·빌드 | registry 6개 모두 켜짐 | 전체 | OK | registry_test·home_test |
| M4-3044 | 상표·보안·빌드 | GameScaffold infoBar assert | 전체 | OK | game_scaffold_test |
| M4-3045 | 상표·보안·빌드 | finishGame showNewBest false | 전체 | OK | result_dialog 테스트 |
| M4-3046 | 메모 | 끌기 중 다른 손가락으로 되돌리기·키보드 동작 | SolitaireBoard | NOTE | 엔진이 놓기를 다시 검사하므로 판이 망가지지 않음(잘못된 놓기는 무시). 끄는 묶음 그림만 잠깐 어긋날 수 있음 |
| M4-3047 | 메모 | 쉬움 컴퓨터의 실제 막기 비율 약 80%(계획 글 "막기 50%") | chooseOmokMove | NOTE | 계획 B-7 ③(위 3개 중 무작위)에 막는 칸이 대개 들어감. 계획 그대로 구현, 난이도 감각은 M5에서 볼 수 있음 |
| M4-3048 | 메모 | inactive(숨김 없이 잠깐 가려짐) 동안 컴퓨터가 둘 수 있음 | OmokPageState | NOTE | pauseOnInactive false(턴제). 저장은 맞게 됨(테스트로 확인) |
| M4-3049 | 메모 | 결과 카드 전(600ms) 앱 프로세스가 죽으면 그 판 기록은 없음 | _end | NOTE | M3와 같음. 되살아나는 것보다 안전 |
| M4-3050 | 메모 | 솔리테어 "더 옮길 카드 없음" 안내·짐 없음 | SolitairePage | NOTE | 계획 A-8 범위 밖 |
| M4-3051 | 메모 | 아주 낮은 화면(판 높이 < 약 300)에서 19장 열이 판 아래를 넘을 수 있음 | SolitaireLayout | NOTE | 앞면 간격 최소 2·뒷면 최소 cardH×4/66 하한 때문. 계획 A-6대로 M5 예외 |
| M4-3052 | 메모 | 오목 320 폭 두 번 눌러 두기, 칸 20.8 < 44 | OmokBoard | NOTE | 계획 A-5 M5 접근성 예외 |
| M4-3053 | 메모 | 화면 읽기로 끌기 대상 고르기 없음(탭 자동 이동만) | SolitaireBoard | NOTE | 계획 B-5 NOTE |
| M4-3054 | 메모 | GitHub Actions 결제 문제로 CI 안 돎 | ci | NOTE | 로컬 관문으로 대신 |
