# M2 검정 기록 (검정 스레드)

2026-12-22. PR #3 `m2-blocks` 검정. 대상: `git diff origin/main...m2-blocks`(블록 내리기 조각·엔진·반복 입력·화면, GameScaffold `showInfo`, finishGame `subtitle/detail/newGameLabel`, 떨어뜨리기 아이콘, l10n, 테스트, 통합 테스트). Figma 11(3:121)·16(5:476) 스크린샷과 앱 렌더(393×852, Inter 글꼴 실음)를 비교했다.

## 요약

- 점검한 관점: **3649개** (OK 3638, FIXED 1, NOTE 10, FAIL 0)
- 묶음과 확인 방법:
  - 엔진 동작 6 × 상태 7 × 속성 13 = 546: 계획 글만 보고 따로 짠 **기준 엔진**(`RefEngine`, 조각은 표가 아니라 0번 회전에 공식을 직접 적용, 줄 지우기는 다른 방식)과 120판 × 1500수 무작위 대조. 무작위 수가 각 상태를 실제로 지나갔는지 `덮임` 테스트로 셈(42칸 모두 > 0, 처음엔 "줄 지운 뒤"·"끝난 판"이 0이라 거의 찬 판 60개와 끝난 뒤 입력 대조를 더함). + 높은 단계 78, 저장 왕복 78.
  - 조각 155(표 ↔ 공식, 나오는 자리, 9종 서로 다름, 상표 거리), 줄 지우기 16 × 9 × 3 = 432, 가방 6, 놓임 지연 끌기 봇 200 + 1, 단계·간격 286 + 점수 2.
  - 저장 손상: 필드 10 × 나쁜 값 16 × 확인 9 = 1440(나쁜 값이면 null, 살리면 불변식 9개) + 무작위 퍼징 20000번 + 9종×4회전×(19×25 자리) 36 + 크기 1.
  - AutoRepeat 41, 게임 고리 상태 16 × 관심사 8 = 128, 입력 16 × 조건 5 = 80, 크기 3 × 글자 3 × 언어 2 × 검사 4 = 72, 그 밖 보안·개인정보·상표·디자인·l10n·접근성·빌드·성능 66.
  - 게임 고리·입력 매트릭스의 일부 칸은 같은 성격(모든 입력이 `act()`/`_canPlay` 한 문을 지남)이라 대표 테스트 + 코드 읽기로 확인했다(표의 "확인 방법"에 그대로 적음).
- 새 시험 파일: `test/blocks_audit_test.dart`(기준 엔진 대조·덮임·줄 지우기 조합·가방·끌기 봇·퍼징·성능), `test/blocks_audit_page_test.dart`(누르고 있기 + 멈춤/생명주기, 늦은 저장소에서 뒤로·게임 끝, 여러 손가락, 제스처 충돌, 키 반복·포커스, Ticker 프레임 요청).
- 실행: `flutter gen-l10n` 후 diff 없음, `dart format`(0 changed), `flutter analyze`(No issues), `flutter test`(전부 통과), Linux 통합 테스트 `app_flow_test`·`blocks_flow_test`·`sudoku_flow_test`(xvfb) 통과.

### 찾아서 고친 문제 (FIXED)

- `BlocksEngine.rotate` / `wallKicks` — (처음엔 NOTE) i3(3칸 막대)가 나온 줄에서 돌아가지 않음(세로 윗칸이 -1행, 아래 차기 없음) → **FIXED**: 벽 차기 끝에 '아래로 1' `(0,1)` 추가(한 칸 내려간 것으로 보고 `_afterDown`, 점수 없음). 기준 엔진(`RefEngine`)에도 같은 규칙을 넣었고, 고치기 전 기준 엔진으로는 무작위 대조가 49건 실패함을 확인. 회귀 테스트(`blocks_engine_test` '회전·벽 차기'): "나온 자리에서 바로 돌린다: 빈 판에서 모든 조각", "나온 i3는 아래로 1 차기로 선다(판 위로 나가지 않음)", "나온 줄에서 벽에 붙여도 돌린다(왼쪽·오른쪽 벽)", "아래로 차기는 쌓인 칸으로 밀고 들어가지 않는다", "아래로 차기로 시간을 끌 수 없다(돌리기만 해도 결국 놓인다)".
- 그 밖에는 없음. 엔진은 기준 엔진과 무작위 수만 번(빈 판·거의 찬 판·높은 단계·왕복) 한 번도 어긋나지 않았고, 게임 고리(멈춤·시트·생명주기·뒤로 저장 대기·끝)에서 조각이 움직이거나 끝난 판 저장이 되살아나는 경우를 찾지 못했다.
- 의심했다가 아님을 확인한 것: "끄는 중 멈춤 → 계속하면 멈춘 동안 끈 거리만큼 튐" — 시트를 열 때 Navigator가 진행 중인 포인터를 취소해 끌기가 끝나므로 생기지 않는다(`blocks_audit_page_test` "끌던 중 멈춤"으로 고정, 고치기 전 코드에서도 통과 확인).

### 남긴 메모 (NOTE)

- `_PiecePainter` — _PiecePainter가 그릴 때마다 Paint 하나 만듦: 다음 조각이 바뀔 때만 그려 무시할 만함
- `BlocksPageState._onTick` — 뒤로 저장 대기 중 Ticker는 돌지만 아무것도 안 함(계획 A-5): 저장이 끝날 때까지 빈 프레임 요청. 의도된 설계
- `_ControlButton/_pan*` — Navigator가 시트를 열면 누르던 손가락·끌기가 취소됨: 멈춤 뒤 반복·끌기가 이어지지 않는 쪽으로 안전
- `BlocksEngine.tick` — 놓임 지연 15번 다 쓴 뒤 공중에서도 누적 유지(계획은 "공중이면 0"): 무한 끌기 막기(계획 D 메모). 기준 엔진에 같은 규칙 넣어 대조
- `BlocksEngine.rotate` — 위로 차기는 15번 뒤 막힘, 공중 위로 차기도 1번으로 셈: 계획 D "위로 차기로 무한히 오르기 불가"의 구현. 기준 엔진 같은 규칙
- `lineScores` — 점수 표(100/300/500/800 × 단계, 내리기 1·떨어뜨리기 2): 장르 공통 규칙(상표·외관 아님). 이름·모양·색·판 크기는 독자
- `NextPreview` — Figma 11 둘째 미리보기 4칸 일자 → 우리 9종 조각: 계획 A-3 의도된 차이
- `BlocksEngine.level` — Figma 11 "줄 18 · 단계 3" 예시 → 공식으로는 단계 2: Figma 숫자는 예시. 계획 공식(1+줄÷10) 유지
- `GameScaffold/_onKey` — 데스크톱: Tab으로 위 막대 버튼에 포커스를 두면 Space가 그 버튼을 누름: 코드 읽기(실행 안 함): 위 막대 IconButton은 판 Focus의 자식이 아니라 키가 그쪽으로 감. 휴대폰 앱에서는 해당 없음
- `ci` — GitHub Actions 결제 문제로 CI 안 돎: M0부터 같은 상황. 로컬 관문으로 대신

## 점검 표

| ID | 영역 | 관점 | 대상 | 결과 | 확인 방법 |
|---|---|---|---|---|---|
| M2-0001 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0002 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0003 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0004 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0005 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0006 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0007 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0008 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0009 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0010 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0011 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0012 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0013 | 엔진 | moveLeft · 왼쪽이 막힘(벽·쌓인 칸) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0014 | 엔진 | moveLeft · 오른쪽이 막힘 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0015 | 엔진 | moveLeft · 오른쪽이 막힘 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0016 | 엔진 | moveLeft · 오른쪽이 막힘 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0017 | 엔진 | moveLeft · 오른쪽이 막힘 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0018 | 엔진 | moveLeft · 오른쪽이 막힘 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0019 | 엔진 | moveLeft · 오른쪽이 막힘 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0020 | 엔진 | moveLeft · 오른쪽이 막힘 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0021 | 엔진 | moveLeft · 오른쪽이 막힘 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0022 | 엔진 | moveLeft · 오른쪽이 막힘 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0023 | 엔진 | moveLeft · 오른쪽이 막힘 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0024 | 엔진 | moveLeft · 오른쪽이 막힘 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0025 | 엔진 | moveLeft · 오른쪽이 막힘 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0026 | 엔진 | moveLeft · 오른쪽이 막힘 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0027 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0028 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0029 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0030 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0031 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0032 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0033 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0034 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0035 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0036 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0037 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0038 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0039 | 엔진 | moveLeft · 바닥에 닿음(놓임 지연 중) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0040 | 엔진 | moveLeft · 공중 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0041 | 엔진 | moveLeft · 공중 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0042 | 엔진 | moveLeft · 공중 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0043 | 엔진 | moveLeft · 공중 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0044 | 엔진 | moveLeft · 공중 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0045 | 엔진 | moveLeft · 공중 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0046 | 엔진 | moveLeft · 공중 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0047 | 엔진 | moveLeft · 공중 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0048 | 엔진 | moveLeft · 공중 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0049 | 엔진 | moveLeft · 공중 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0050 | 엔진 | moveLeft · 공중 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0051 | 엔진 | moveLeft · 공중 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0052 | 엔진 | moveLeft · 공중 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0053 | 엔진 | moveLeft · 줄 지운 직후 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0054 | 엔진 | moveLeft · 줄 지운 직후 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0055 | 엔진 | moveLeft · 줄 지운 직후 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0056 | 엔진 | moveLeft · 줄 지운 직후 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0057 | 엔진 | moveLeft · 줄 지운 직후 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0058 | 엔진 | moveLeft · 줄 지운 직후 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0059 | 엔진 | moveLeft · 줄 지운 직후 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0060 | 엔진 | moveLeft · 줄 지운 직후 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0061 | 엔진 | moveLeft · 줄 지운 직후 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0062 | 엔진 | moveLeft · 줄 지운 직후 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0063 | 엔진 | moveLeft · 줄 지운 직후 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0064 | 엔진 | moveLeft · 줄 지운 직후 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0065 | 엔진 | moveLeft · 줄 지운 직후 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0066 | 엔진 | moveLeft · 맨 위 0~1행 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0067 | 엔진 | moveLeft · 맨 위 0~1행 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0068 | 엔진 | moveLeft · 맨 위 0~1행 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0069 | 엔진 | moveLeft · 맨 위 0~1행 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0070 | 엔진 | moveLeft · 맨 위 0~1행 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0071 | 엔진 | moveLeft · 맨 위 0~1행 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0072 | 엔진 | moveLeft · 맨 위 0~1행 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0073 | 엔진 | moveLeft · 맨 위 0~1행 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0074 | 엔진 | moveLeft · 맨 위 0~1행 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0075 | 엔진 | moveLeft · 맨 위 0~1행 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0076 | 엔진 | moveLeft · 맨 위 0~1행 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0077 | 엔진 | moveLeft · 맨 위 0~1행 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0078 | 엔진 | moveLeft · 맨 위 0~1행 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0079 | 엔진 | moveLeft · 끝난 판 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0080 | 엔진 | moveLeft · 끝난 판 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0081 | 엔진 | moveLeft · 끝난 판 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0082 | 엔진 | moveLeft · 끝난 판 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0083 | 엔진 | moveLeft · 끝난 판 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0084 | 엔진 | moveLeft · 끝난 판 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0085 | 엔진 | moveLeft · 끝난 판 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0086 | 엔진 | moveLeft · 끝난 판 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0087 | 엔진 | moveLeft · 끝난 판 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0088 | 엔진 | moveLeft · 끝난 판 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0089 | 엔진 | moveLeft · 끝난 판 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0090 | 엔진 | moveLeft · 끝난 판 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0091 | 엔진 | moveLeft · 끝난 판 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0092 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0093 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0094 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0095 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0096 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0097 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0098 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0099 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0100 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0101 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0102 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0103 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0104 | 엔진 | moveRight · 왼쪽이 막힘(벽·쌓인 칸) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0105 | 엔진 | moveRight · 오른쪽이 막힘 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0106 | 엔진 | moveRight · 오른쪽이 막힘 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0107 | 엔진 | moveRight · 오른쪽이 막힘 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0108 | 엔진 | moveRight · 오른쪽이 막힘 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0109 | 엔진 | moveRight · 오른쪽이 막힘 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0110 | 엔진 | moveRight · 오른쪽이 막힘 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0111 | 엔진 | moveRight · 오른쪽이 막힘 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0112 | 엔진 | moveRight · 오른쪽이 막힘 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0113 | 엔진 | moveRight · 오른쪽이 막힘 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0114 | 엔진 | moveRight · 오른쪽이 막힘 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0115 | 엔진 | moveRight · 오른쪽이 막힘 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0116 | 엔진 | moveRight · 오른쪽이 막힘 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0117 | 엔진 | moveRight · 오른쪽이 막힘 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0118 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0119 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0120 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0121 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0122 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0123 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0124 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0125 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0126 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0127 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0128 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0129 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0130 | 엔진 | moveRight · 바닥에 닿음(놓임 지연 중) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0131 | 엔진 | moveRight · 공중 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0132 | 엔진 | moveRight · 공중 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0133 | 엔진 | moveRight · 공중 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0134 | 엔진 | moveRight · 공중 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0135 | 엔진 | moveRight · 공중 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0136 | 엔진 | moveRight · 공중 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0137 | 엔진 | moveRight · 공중 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0138 | 엔진 | moveRight · 공중 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0139 | 엔진 | moveRight · 공중 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0140 | 엔진 | moveRight · 공중 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0141 | 엔진 | moveRight · 공중 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0142 | 엔진 | moveRight · 공중 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0143 | 엔진 | moveRight · 공중 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0144 | 엔진 | moveRight · 줄 지운 직후 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0145 | 엔진 | moveRight · 줄 지운 직후 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0146 | 엔진 | moveRight · 줄 지운 직후 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0147 | 엔진 | moveRight · 줄 지운 직후 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0148 | 엔진 | moveRight · 줄 지운 직후 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0149 | 엔진 | moveRight · 줄 지운 직후 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0150 | 엔진 | moveRight · 줄 지운 직후 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0151 | 엔진 | moveRight · 줄 지운 직후 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0152 | 엔진 | moveRight · 줄 지운 직후 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0153 | 엔진 | moveRight · 줄 지운 직후 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0154 | 엔진 | moveRight · 줄 지운 직후 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0155 | 엔진 | moveRight · 줄 지운 직후 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0156 | 엔진 | moveRight · 줄 지운 직후 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0157 | 엔진 | moveRight · 맨 위 0~1행 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0158 | 엔진 | moveRight · 맨 위 0~1행 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0159 | 엔진 | moveRight · 맨 위 0~1행 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0160 | 엔진 | moveRight · 맨 위 0~1행 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0161 | 엔진 | moveRight · 맨 위 0~1행 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0162 | 엔진 | moveRight · 맨 위 0~1행 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0163 | 엔진 | moveRight · 맨 위 0~1행 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0164 | 엔진 | moveRight · 맨 위 0~1행 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0165 | 엔진 | moveRight · 맨 위 0~1행 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0166 | 엔진 | moveRight · 맨 위 0~1행 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0167 | 엔진 | moveRight · 맨 위 0~1행 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0168 | 엔진 | moveRight · 맨 위 0~1행 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0169 | 엔진 | moveRight · 맨 위 0~1행 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0170 | 엔진 | moveRight · 끝난 판 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0171 | 엔진 | moveRight · 끝난 판 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0172 | 엔진 | moveRight · 끝난 판 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0173 | 엔진 | moveRight · 끝난 판 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0174 | 엔진 | moveRight · 끝난 판 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0175 | 엔진 | moveRight · 끝난 판 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0176 | 엔진 | moveRight · 끝난 판 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0177 | 엔진 | moveRight · 끝난 판 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0178 | 엔진 | moveRight · 끝난 판 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0179 | 엔진 | moveRight · 끝난 판 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0180 | 엔진 | moveRight · 끝난 판 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0181 | 엔진 | moveRight · 끝난 판 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0182 | 엔진 | moveRight · 끝난 판 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0183 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0184 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0185 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0186 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0187 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0188 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0189 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0190 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0191 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0192 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0193 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0194 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0195 | 엔진 | rotate · 왼쪽이 막힘(벽·쌓인 칸) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0196 | 엔진 | rotate · 오른쪽이 막힘 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0197 | 엔진 | rotate · 오른쪽이 막힘 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0198 | 엔진 | rotate · 오른쪽이 막힘 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0199 | 엔진 | rotate · 오른쪽이 막힘 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0200 | 엔진 | rotate · 오른쪽이 막힘 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0201 | 엔진 | rotate · 오른쪽이 막힘 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0202 | 엔진 | rotate · 오른쪽이 막힘 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0203 | 엔진 | rotate · 오른쪽이 막힘 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0204 | 엔진 | rotate · 오른쪽이 막힘 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0205 | 엔진 | rotate · 오른쪽이 막힘 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0206 | 엔진 | rotate · 오른쪽이 막힘 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0207 | 엔진 | rotate · 오른쪽이 막힘 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0208 | 엔진 | rotate · 오른쪽이 막힘 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0209 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0210 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0211 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0212 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0213 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0214 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0215 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0216 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0217 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0218 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0219 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0220 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0221 | 엔진 | rotate · 바닥에 닿음(놓임 지연 중) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0222 | 엔진 | rotate · 공중 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0223 | 엔진 | rotate · 공중 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0224 | 엔진 | rotate · 공중 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0225 | 엔진 | rotate · 공중 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0226 | 엔진 | rotate · 공중 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0227 | 엔진 | rotate · 공중 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0228 | 엔진 | rotate · 공중 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0229 | 엔진 | rotate · 공중 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0230 | 엔진 | rotate · 공중 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0231 | 엔진 | rotate · 공중 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0232 | 엔진 | rotate · 공중 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0233 | 엔진 | rotate · 공중 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0234 | 엔진 | rotate · 공중 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0235 | 엔진 | rotate · 줄 지운 직후 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0236 | 엔진 | rotate · 줄 지운 직후 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0237 | 엔진 | rotate · 줄 지운 직후 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0238 | 엔진 | rotate · 줄 지운 직후 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0239 | 엔진 | rotate · 줄 지운 직후 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0240 | 엔진 | rotate · 줄 지운 직후 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0241 | 엔진 | rotate · 줄 지운 직후 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0242 | 엔진 | rotate · 줄 지운 직후 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0243 | 엔진 | rotate · 줄 지운 직후 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0244 | 엔진 | rotate · 줄 지운 직후 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0245 | 엔진 | rotate · 줄 지운 직후 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0246 | 엔진 | rotate · 줄 지운 직후 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0247 | 엔진 | rotate · 줄 지운 직후 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0248 | 엔진 | rotate · 맨 위 0~1행 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0249 | 엔진 | rotate · 맨 위 0~1행 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0250 | 엔진 | rotate · 맨 위 0~1행 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0251 | 엔진 | rotate · 맨 위 0~1행 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0252 | 엔진 | rotate · 맨 위 0~1행 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0253 | 엔진 | rotate · 맨 위 0~1행 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0254 | 엔진 | rotate · 맨 위 0~1행 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0255 | 엔진 | rotate · 맨 위 0~1행 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0256 | 엔진 | rotate · 맨 위 0~1행 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0257 | 엔진 | rotate · 맨 위 0~1행 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0258 | 엔진 | rotate · 맨 위 0~1행 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0259 | 엔진 | rotate · 맨 위 0~1행 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0260 | 엔진 | rotate · 맨 위 0~1행 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0261 | 엔진 | rotate · 끝난 판 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0262 | 엔진 | rotate · 끝난 판 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0263 | 엔진 | rotate · 끝난 판 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0264 | 엔진 | rotate · 끝난 판 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0265 | 엔진 | rotate · 끝난 판 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0266 | 엔진 | rotate · 끝난 판 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0267 | 엔진 | rotate · 끝난 판 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0268 | 엔진 | rotate · 끝난 판 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0269 | 엔진 | rotate · 끝난 판 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0270 | 엔진 | rotate · 끝난 판 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0271 | 엔진 | rotate · 끝난 판 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0272 | 엔진 | rotate · 끝난 판 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0273 | 엔진 | rotate · 끝난 판 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0274 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0275 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0276 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0277 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0278 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0279 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0280 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0281 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0282 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0283 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0284 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0285 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0286 | 엔진 | softDrop · 왼쪽이 막힘(벽·쌓인 칸) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0287 | 엔진 | softDrop · 오른쪽이 막힘 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0288 | 엔진 | softDrop · 오른쪽이 막힘 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0289 | 엔진 | softDrop · 오른쪽이 막힘 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0290 | 엔진 | softDrop · 오른쪽이 막힘 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0291 | 엔진 | softDrop · 오른쪽이 막힘 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0292 | 엔진 | softDrop · 오른쪽이 막힘 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0293 | 엔진 | softDrop · 오른쪽이 막힘 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0294 | 엔진 | softDrop · 오른쪽이 막힘 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0295 | 엔진 | softDrop · 오른쪽이 막힘 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0296 | 엔진 | softDrop · 오른쪽이 막힘 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0297 | 엔진 | softDrop · 오른쪽이 막힘 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0298 | 엔진 | softDrop · 오른쪽이 막힘 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0299 | 엔진 | softDrop · 오른쪽이 막힘 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0300 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0301 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0302 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0303 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0304 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0305 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0306 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0307 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0308 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0309 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0310 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0311 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0312 | 엔진 | softDrop · 바닥에 닿음(놓임 지연 중) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0313 | 엔진 | softDrop · 공중 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0314 | 엔진 | softDrop · 공중 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0315 | 엔진 | softDrop · 공중 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0316 | 엔진 | softDrop · 공중 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0317 | 엔진 | softDrop · 공중 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0318 | 엔진 | softDrop · 공중 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0319 | 엔진 | softDrop · 공중 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0320 | 엔진 | softDrop · 공중 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0321 | 엔진 | softDrop · 공중 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0322 | 엔진 | softDrop · 공중 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0323 | 엔진 | softDrop · 공중 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0324 | 엔진 | softDrop · 공중 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0325 | 엔진 | softDrop · 공중 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0326 | 엔진 | softDrop · 줄 지운 직후 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0327 | 엔진 | softDrop · 줄 지운 직후 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0328 | 엔진 | softDrop · 줄 지운 직후 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0329 | 엔진 | softDrop · 줄 지운 직후 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0330 | 엔진 | softDrop · 줄 지운 직후 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0331 | 엔진 | softDrop · 줄 지운 직후 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0332 | 엔진 | softDrop · 줄 지운 직후 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0333 | 엔진 | softDrop · 줄 지운 직후 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0334 | 엔진 | softDrop · 줄 지운 직후 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0335 | 엔진 | softDrop · 줄 지운 직후 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0336 | 엔진 | softDrop · 줄 지운 직후 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0337 | 엔진 | softDrop · 줄 지운 직후 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0338 | 엔진 | softDrop · 줄 지운 직후 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0339 | 엔진 | softDrop · 맨 위 0~1행 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0340 | 엔진 | softDrop · 맨 위 0~1행 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0341 | 엔진 | softDrop · 맨 위 0~1행 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0342 | 엔진 | softDrop · 맨 위 0~1행 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0343 | 엔진 | softDrop · 맨 위 0~1행 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0344 | 엔진 | softDrop · 맨 위 0~1행 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0345 | 엔진 | softDrop · 맨 위 0~1행 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0346 | 엔진 | softDrop · 맨 위 0~1행 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0347 | 엔진 | softDrop · 맨 위 0~1행 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0348 | 엔진 | softDrop · 맨 위 0~1행 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0349 | 엔진 | softDrop · 맨 위 0~1행 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0350 | 엔진 | softDrop · 맨 위 0~1행 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0351 | 엔진 | softDrop · 맨 위 0~1행 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0352 | 엔진 | softDrop · 끝난 판 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0353 | 엔진 | softDrop · 끝난 판 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0354 | 엔진 | softDrop · 끝난 판 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0355 | 엔진 | softDrop · 끝난 판 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0356 | 엔진 | softDrop · 끝난 판 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0357 | 엔진 | softDrop · 끝난 판 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0358 | 엔진 | softDrop · 끝난 판 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0359 | 엔진 | softDrop · 끝난 판 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0360 | 엔진 | softDrop · 끝난 판 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0361 | 엔진 | softDrop · 끝난 판 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0362 | 엔진 | softDrop · 끝난 판 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0363 | 엔진 | softDrop · 끝난 판 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0364 | 엔진 | softDrop · 끝난 판 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0365 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0366 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0367 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0368 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0369 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0370 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0371 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0372 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0373 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0374 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0375 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0376 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0377 | 엔진 | hardDrop · 왼쪽이 막힘(벽·쌓인 칸) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0378 | 엔진 | hardDrop · 오른쪽이 막힘 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0379 | 엔진 | hardDrop · 오른쪽이 막힘 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0380 | 엔진 | hardDrop · 오른쪽이 막힘 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0381 | 엔진 | hardDrop · 오른쪽이 막힘 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0382 | 엔진 | hardDrop · 오른쪽이 막힘 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0383 | 엔진 | hardDrop · 오른쪽이 막힘 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0384 | 엔진 | hardDrop · 오른쪽이 막힘 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0385 | 엔진 | hardDrop · 오른쪽이 막힘 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0386 | 엔진 | hardDrop · 오른쪽이 막힘 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0387 | 엔진 | hardDrop · 오른쪽이 막힘 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0388 | 엔진 | hardDrop · 오른쪽이 막힘 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0389 | 엔진 | hardDrop · 오른쪽이 막힘 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0390 | 엔진 | hardDrop · 오른쪽이 막힘 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0391 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0392 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0393 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0394 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0395 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0396 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0397 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0398 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0399 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0400 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0401 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0402 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0403 | 엔진 | hardDrop · 바닥에 닿음(놓임 지연 중) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0404 | 엔진 | hardDrop · 공중 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0405 | 엔진 | hardDrop · 공중 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0406 | 엔진 | hardDrop · 공중 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0407 | 엔진 | hardDrop · 공중 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0408 | 엔진 | hardDrop · 공중 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0409 | 엔진 | hardDrop · 공중 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0410 | 엔진 | hardDrop · 공중 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0411 | 엔진 | hardDrop · 공중 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0412 | 엔진 | hardDrop · 공중 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0413 | 엔진 | hardDrop · 공중 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0414 | 엔진 | hardDrop · 공중 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0415 | 엔진 | hardDrop · 공중 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0416 | 엔진 | hardDrop · 공중 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0417 | 엔진 | hardDrop · 줄 지운 직후 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0418 | 엔진 | hardDrop · 줄 지운 직후 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0419 | 엔진 | hardDrop · 줄 지운 직후 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0420 | 엔진 | hardDrop · 줄 지운 직후 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0421 | 엔진 | hardDrop · 줄 지운 직후 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0422 | 엔진 | hardDrop · 줄 지운 직후 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0423 | 엔진 | hardDrop · 줄 지운 직후 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0424 | 엔진 | hardDrop · 줄 지운 직후 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0425 | 엔진 | hardDrop · 줄 지운 직후 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0426 | 엔진 | hardDrop · 줄 지운 직후 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0427 | 엔진 | hardDrop · 줄 지운 직후 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0428 | 엔진 | hardDrop · 줄 지운 직후 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0429 | 엔진 | hardDrop · 줄 지운 직후 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0430 | 엔진 | hardDrop · 맨 위 0~1행 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0431 | 엔진 | hardDrop · 맨 위 0~1행 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0432 | 엔진 | hardDrop · 맨 위 0~1행 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0433 | 엔진 | hardDrop · 맨 위 0~1행 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0434 | 엔진 | hardDrop · 맨 위 0~1행 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0435 | 엔진 | hardDrop · 맨 위 0~1행 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0436 | 엔진 | hardDrop · 맨 위 0~1행 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0437 | 엔진 | hardDrop · 맨 위 0~1행 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0438 | 엔진 | hardDrop · 맨 위 0~1행 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0439 | 엔진 | hardDrop · 맨 위 0~1행 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0440 | 엔진 | hardDrop · 맨 위 0~1행 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0441 | 엔진 | hardDrop · 맨 위 0~1행 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0442 | 엔진 | hardDrop · 맨 위 0~1행 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0443 | 엔진 | hardDrop · 끝난 판 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0444 | 엔진 | hardDrop · 끝난 판 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0445 | 엔진 | hardDrop · 끝난 판 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0446 | 엔진 | hardDrop · 끝난 판 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0447 | 엔진 | hardDrop · 끝난 판 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0448 | 엔진 | hardDrop · 끝난 판 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0449 | 엔진 | hardDrop · 끝난 판 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0450 | 엔진 | hardDrop · 끝난 판 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0451 | 엔진 | hardDrop · 끝난 판 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0452 | 엔진 | hardDrop · 끝난 판 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0453 | 엔진 | hardDrop · 끝난 판 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0454 | 엔진 | hardDrop · 끝난 판 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0455 | 엔진 | hardDrop · 끝난 판 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0456 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0457 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0458 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0459 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0460 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0461 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0462 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0463 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0464 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0465 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0466 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0467 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0468 | 엔진 | tick(dt) · 왼쪽이 막힘(벽·쌓인 칸) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0469 | 엔진 | tick(dt) · 오른쪽이 막힘 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0470 | 엔진 | tick(dt) · 오른쪽이 막힘 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0471 | 엔진 | tick(dt) · 오른쪽이 막힘 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0472 | 엔진 | tick(dt) · 오른쪽이 막힘 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0473 | 엔진 | tick(dt) · 오른쪽이 막힘 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0474 | 엔진 | tick(dt) · 오른쪽이 막힘 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0475 | 엔진 | tick(dt) · 오른쪽이 막힘 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0476 | 엔진 | tick(dt) · 오른쪽이 막힘 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0477 | 엔진 | tick(dt) · 오른쪽이 막힘 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0478 | 엔진 | tick(dt) · 오른쪽이 막힘 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0479 | 엔진 | tick(dt) · 오른쪽이 막힘 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0480 | 엔진 | tick(dt) · 오른쪽이 막힘 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0481 | 엔진 | tick(dt) · 오른쪽이 막힘 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0482 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0483 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0484 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0485 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0486 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0487 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0488 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0489 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0490 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0491 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0492 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0493 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0494 | 엔진 | tick(dt) · 바닥에 닿음(놓임 지연 중) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0495 | 엔진 | tick(dt) · 공중 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0496 | 엔진 | tick(dt) · 공중 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0497 | 엔진 | tick(dt) · 공중 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0498 | 엔진 | tick(dt) · 공중 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0499 | 엔진 | tick(dt) · 공중 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0500 | 엔진 | tick(dt) · 공중 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0501 | 엔진 | tick(dt) · 공중 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0502 | 엔진 | tick(dt) · 공중 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0503 | 엔진 | tick(dt) · 공중 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0504 | 엔진 | tick(dt) · 공중 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0505 | 엔진 | tick(dt) · 공중 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0506 | 엔진 | tick(dt) · 공중 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0507 | 엔진 | tick(dt) · 공중 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0508 | 엔진 | tick(dt) · 줄 지운 직후 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0509 | 엔진 | tick(dt) · 줄 지운 직후 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0510 | 엔진 | tick(dt) · 줄 지운 직후 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0511 | 엔진 | tick(dt) · 줄 지운 직후 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0512 | 엔진 | tick(dt) · 줄 지운 직후 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0513 | 엔진 | tick(dt) · 줄 지운 직후 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0514 | 엔진 | tick(dt) · 줄 지운 직후 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0515 | 엔진 | tick(dt) · 줄 지운 직후 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0516 | 엔진 | tick(dt) · 줄 지운 직후 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0517 | 엔진 | tick(dt) · 줄 지운 직후 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0518 | 엔진 | tick(dt) · 줄 지운 직후 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0519 | 엔진 | tick(dt) · 줄 지운 직후 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0520 | 엔진 | tick(dt) · 줄 지운 직후 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0521 | 엔진 | tick(dt) · 맨 위 0~1행 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0522 | 엔진 | tick(dt) · 맨 위 0~1행 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0523 | 엔진 | tick(dt) · 맨 위 0~1행 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0524 | 엔진 | tick(dt) · 맨 위 0~1행 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0525 | 엔진 | tick(dt) · 맨 위 0~1행 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0526 | 엔진 | tick(dt) · 맨 위 0~1행 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0527 | 엔진 | tick(dt) · 맨 위 0~1행 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0528 | 엔진 | tick(dt) · 맨 위 0~1행 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0529 | 엔진 | tick(dt) · 맨 위 0~1행 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0530 | 엔진 | tick(dt) · 맨 위 0~1행 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0531 | 엔진 | tick(dt) · 맨 위 0~1행 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0532 | 엔진 | tick(dt) · 맨 위 0~1행 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0533 | 엔진 | tick(dt) · 맨 위 0~1행 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0534 | 엔진 | tick(dt) · 끝난 판 → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0535 | 엔진 | tick(dt) · 끝난 판 → 조각 종류 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0536 | 엔진 | tick(dt) · 끝난 판 → 회전 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0537 | 엔진 | tick(dt) · 끝난 판 → x | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0538 | 엔진 | tick(dt) · 끝난 판 → y | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0539 | 엔진 | tick(dt) · 끝난 판 → 점수 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0540 | 엔진 | tick(dt) · 끝난 판 → 줄 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0541 | 엔진 | tick(dt) · 끝난 판 → 단계 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0542 | 엔진 | tick(dt) · 끝난 판 → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0543 | 엔진 | tick(dt) · 끝난 판 → isOver | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0544 | 엔진 | tick(dt) · 끝난 판 → 다음 2개 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0545 | 엔진 | tick(dt) · 끝난 판 → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0546 | 엔진 | tick(dt) · 끝난 판 → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "엔진 ↔ 기준 엔진"(60 seed 빈 판 + 60 seed 거의 찬 판 × 1500수, 매 수 13가지 상태 비교) + "덮임" 테스트로 이 상태를 실제로 지나감 확인 |
| M2-0547 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0548 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0549 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 회전 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0550 | 엔진 | moveLeft · 높은 단계(줄 95~855) → x | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0551 | 엔진 | moveLeft · 높은 단계(줄 95~855) → y | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0552 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 점수 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0553 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 줄 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0554 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 단계 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0555 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0556 | 엔진 | moveLeft · 높은 단계(줄 95~855) → isOver | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0557 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0558 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0559 | 엔진 | moveLeft · 높은 단계(줄 95~855) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0560 | 엔진 | moveRight · 높은 단계(줄 95~855) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0561 | 엔진 | moveRight · 높은 단계(줄 95~855) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0562 | 엔진 | moveRight · 높은 단계(줄 95~855) → 회전 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0563 | 엔진 | moveRight · 높은 단계(줄 95~855) → x | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0564 | 엔진 | moveRight · 높은 단계(줄 95~855) → y | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0565 | 엔진 | moveRight · 높은 단계(줄 95~855) → 점수 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0566 | 엔진 | moveRight · 높은 단계(줄 95~855) → 줄 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0567 | 엔진 | moveRight · 높은 단계(줄 95~855) → 단계 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0568 | 엔진 | moveRight · 높은 단계(줄 95~855) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0569 | 엔진 | moveRight · 높은 단계(줄 95~855) → isOver | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0570 | 엔진 | moveRight · 높은 단계(줄 95~855) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0571 | 엔진 | moveRight · 높은 단계(줄 95~855) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0572 | 엔진 | moveRight · 높은 단계(줄 95~855) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0573 | 엔진 | rotate · 높은 단계(줄 95~855) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0574 | 엔진 | rotate · 높은 단계(줄 95~855) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0575 | 엔진 | rotate · 높은 단계(줄 95~855) → 회전 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0576 | 엔진 | rotate · 높은 단계(줄 95~855) → x | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0577 | 엔진 | rotate · 높은 단계(줄 95~855) → y | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0578 | 엔진 | rotate · 높은 단계(줄 95~855) → 점수 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0579 | 엔진 | rotate · 높은 단계(줄 95~855) → 줄 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0580 | 엔진 | rotate · 높은 단계(줄 95~855) → 단계 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0581 | 엔진 | rotate · 높은 단계(줄 95~855) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0582 | 엔진 | rotate · 높은 단계(줄 95~855) → isOver | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0583 | 엔진 | rotate · 높은 단계(줄 95~855) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0584 | 엔진 | rotate · 높은 단계(줄 95~855) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0585 | 엔진 | rotate · 높은 단계(줄 95~855) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0586 | 엔진 | softDrop · 높은 단계(줄 95~855) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0587 | 엔진 | softDrop · 높은 단계(줄 95~855) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0588 | 엔진 | softDrop · 높은 단계(줄 95~855) → 회전 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0589 | 엔진 | softDrop · 높은 단계(줄 95~855) → x | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0590 | 엔진 | softDrop · 높은 단계(줄 95~855) → y | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0591 | 엔진 | softDrop · 높은 단계(줄 95~855) → 점수 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0592 | 엔진 | softDrop · 높은 단계(줄 95~855) → 줄 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0593 | 엔진 | softDrop · 높은 단계(줄 95~855) → 단계 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0594 | 엔진 | softDrop · 높은 단계(줄 95~855) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0595 | 엔진 | softDrop · 높은 단계(줄 95~855) → isOver | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0596 | 엔진 | softDrop · 높은 단계(줄 95~855) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0597 | 엔진 | softDrop · 높은 단계(줄 95~855) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0598 | 엔진 | softDrop · 높은 단계(줄 95~855) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0599 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0600 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0601 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 회전 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0602 | 엔진 | hardDrop · 높은 단계(줄 95~855) → x | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0603 | 엔진 | hardDrop · 높은 단계(줄 95~855) → y | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0604 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 점수 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0605 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 줄 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0606 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 단계 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0607 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0608 | 엔진 | hardDrop · 높은 단계(줄 95~855) → isOver | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0609 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0610 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0611 | 엔진 | hardDrop · 높은 단계(줄 95~855) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0612 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 쌓인 칸 144개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0613 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 조각 종류 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0614 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 회전 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0615 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → x | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0616 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → y | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0617 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 점수 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0618 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 줄 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0619 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 단계 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0620 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 낙하 간격 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0621 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → isOver | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0622 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 다음 2개 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0623 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 바닥 여부 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0624 | 엔진 | tick(dt) · 높은 단계(줄 95~855) → 조각 판 좌표 | BlocksEngine | OK | blocks_audit_test "높은 단계" 20판 × 800수 기준 엔진 대조 |
| M2-0625 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 쌓인 칸 144개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0626 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 조각 종류 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0627 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 회전 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0628 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → x | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0629 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → y | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0630 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 점수 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0631 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 줄 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0632 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 단계 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0633 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 낙하 간격 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0634 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → isOver | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0635 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0636 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 바닥 여부 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0637 | 엔진 | moveLeft · 저장 왕복으로 되살린 판 → 조각 판 좌표 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0638 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 쌓인 칸 144개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0639 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 조각 종류 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0640 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 회전 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0641 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → x | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0642 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → y | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0643 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 점수 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0644 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 줄 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0645 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 단계 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0646 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 낙하 간격 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0647 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → isOver | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0648 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0649 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 바닥 여부 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0650 | 엔진 | moveRight · 저장 왕복으로 되살린 판 → 조각 판 좌표 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0651 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 쌓인 칸 144개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0652 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 조각 종류 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0653 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 회전 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0654 | 엔진 | rotate · 저장 왕복으로 되살린 판 → x | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0655 | 엔진 | rotate · 저장 왕복으로 되살린 판 → y | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0656 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 점수 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0657 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 줄 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0658 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 단계 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0659 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 낙하 간격 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0660 | 엔진 | rotate · 저장 왕복으로 되살린 판 → isOver | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0661 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0662 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 바닥 여부 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0663 | 엔진 | rotate · 저장 왕복으로 되살린 판 → 조각 판 좌표 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0664 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 쌓인 칸 144개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0665 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 조각 종류 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0666 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 회전 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0667 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → x | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0668 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → y | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0669 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 점수 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0670 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 줄 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0671 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 단계 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0672 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 낙하 간격 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0673 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → isOver | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0674 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0675 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 바닥 여부 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0676 | 엔진 | softDrop · 저장 왕복으로 되살린 판 → 조각 판 좌표 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0677 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 쌓인 칸 144개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0678 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 조각 종류 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0679 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 회전 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0680 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → x | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0681 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → y | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0682 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 점수 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0683 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 줄 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0684 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 단계 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0685 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 낙하 간격 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0686 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → isOver | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0687 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0688 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 바닥 여부 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0689 | 엔진 | hardDrop · 저장 왕복으로 되살린 판 → 조각 판 좌표 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0690 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 쌓인 칸 144개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0691 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 조각 종류 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0692 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 회전 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0693 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → x | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0694 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → y | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0695 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 점수 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0696 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 줄 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0697 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 단계 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0698 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 낙하 간격 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0699 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → isOver | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0700 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0701 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 바닥 여부 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0702 | 엔진 | tick(dt) · 저장 왕복으로 되살린 판 → 조각 판 좌표 | BlocksEngine.fromJson | OK | blocks_audit_test "저장 왕복 후에도 같은 흐름" 30판 × 300수 기준 엔진 대조 |
| M2-0703 | 조각 | i3 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0704 | 조각 | i3 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0705 | 조각 | i3 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0706 | 조각 | i3 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0707 | 조각 | i3 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0708 | 조각 | i3 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0709 | 조각 | i3 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0710 | 조각 | i3 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0711 | 조각 | i3 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0712 | 조각 | i3 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0713 | 조각 | i3 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0714 | 조각 | i3 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0715 | 조각 | l3 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0716 | 조각 | l3 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0717 | 조각 | l3 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0718 | 조각 | l3 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0719 | 조각 | l3 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0720 | 조각 | l3 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0721 | 조각 | l3 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0722 | 조각 | l3 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0723 | 조각 | l3 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0724 | 조각 | l3 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0725 | 조각 | l3 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0726 | 조각 | l3 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0727 | 조각 | o 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0728 | 조각 | o 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0729 | 조각 | o 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0730 | 조각 | o 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0731 | 조각 | o 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0732 | 조각 | o 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0733 | 조각 | o 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0734 | 조각 | o 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0735 | 조각 | o 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0736 | 조각 | o 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0737 | 조각 | o 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0738 | 조각 | o 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0739 | 조각 | t 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0740 | 조각 | t 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0741 | 조각 | t 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0742 | 조각 | t 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0743 | 조각 | t 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0744 | 조각 | t 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0745 | 조각 | t 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0746 | 조각 | t 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0747 | 조각 | t 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0748 | 조각 | t 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0749 | 조각 | t 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0750 | 조각 | t 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0751 | 조각 | s 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0752 | 조각 | s 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0753 | 조각 | s 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0754 | 조각 | s 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0755 | 조각 | s 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0756 | 조각 | s 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0757 | 조각 | s 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0758 | 조각 | s 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0759 | 조각 | s 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0760 | 조각 | s 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0761 | 조각 | s 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0762 | 조각 | s 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0763 | 조각 | l4 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0764 | 조각 | l4 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0765 | 조각 | l4 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0766 | 조각 | l4 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0767 | 조각 | l4 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0768 | 조각 | l4 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0769 | 조각 | l4 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0770 | 조각 | l4 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0771 | 조각 | l4 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0772 | 조각 | l4 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0773 | 조각 | l4 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0774 | 조각 | l4 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0775 | 조각 | plus 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0776 | 조각 | plus 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0777 | 조각 | plus 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0778 | 조각 | plus 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0779 | 조각 | plus 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0780 | 조각 | plus 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0781 | 조각 | plus 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0782 | 조각 | plus 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0783 | 조각 | plus 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0784 | 조각 | plus 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0785 | 조각 | plus 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0786 | 조각 | plus 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0787 | 조각 | u 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0788 | 조각 | u 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0789 | 조각 | u 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0790 | 조각 | u 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0791 | 조각 | u 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0792 | 조각 | u 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0793 | 조각 | u 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0794 | 조각 | u 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0795 | 조각 | u 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0796 | 조각 | u 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0797 | 조각 | u 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0798 | 조각 | u 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0799 | 조각 | l5 회전 0: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0800 | 조각 | l5 회전 0: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0801 | 조각 | l5 회전 0: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0802 | 조각 | l5 회전 1: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0803 | 조각 | l5 회전 1: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0804 | 조각 | l5 회전 1: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0805 | 조각 | l5 회전 2: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0806 | 조각 | l5 회전 2: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0807 | 조각 | l5 회전 2: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0808 | 조각 | l5 회전 3: 칸 집합 = 계획 공식 (x,y)→(N-1-y,x) | pieceCellsOf | OK | blocks_audit_test "조각 표 ↔ 계획 공식" |
| M2-0809 | 조각 | l5 회전 3: 칸 수 | pieceCellsOf | OK | 같은 테스트 |
| M2-0810 | 조각 | l5 회전 3: N×N 상자 안 | pieceCellsOf | OK | 같은 테스트 |
| M2-0811 | 조각 | i3 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0812 | 조각 | l3 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0813 | 조각 | o 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0814 | 조각 | t 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0815 | 조각 | s 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0816 | 조각 | l4 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0817 | 조각 | plus 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0818 | 조각 | u 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0819 | 조각 | l5 나오는 자리 = 가운데·맨 윗줄 0행 | spawnOf | OK | blocks_audit_test 나오는 자리 |
| M2-0820 | 상표 | i3/l3 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0821 | 상표 | i3/o 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0822 | 상표 | i3/t 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0823 | 상표 | i3/s 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0824 | 상표 | i3/l4 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0825 | 상표 | i3/plus 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0826 | 상표 | i3/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0827 | 상표 | i3/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0828 | 상표 | l3/o 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0829 | 상표 | l3/t 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0830 | 상표 | l3/s 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0831 | 상표 | l3/l4 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0832 | 상표 | l3/plus 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0833 | 상표 | l3/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0834 | 상표 | l3/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0835 | 상표 | o/t 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0836 | 상표 | o/s 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0837 | 상표 | o/l4 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0838 | 상표 | o/plus 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0839 | 상표 | o/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0840 | 상표 | o/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0841 | 상표 | t/s 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0842 | 상표 | t/l4 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0843 | 상표 | t/plus 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0844 | 상표 | t/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0845 | 상표 | t/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0846 | 상표 | s/l4 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0847 | 상표 | s/plus 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0848 | 상표 | s/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0849 | 상표 | s/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0850 | 상표 | l4/plus 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0851 | 상표 | l4/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0852 | 상표 | l4/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0853 | 상표 | plus/u 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0854 | 상표 | plus/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0855 | 상표 | u/l5 돌려도 같은 모양 없음(9종 모두 다름) | pieceCellsOf | OK | blocks_audit_test "9종 모두 서로 다른 모양" |
| M2-0856 | 상표 | 4칸 조각은 O·T·S·L 4종뿐 | PieceKind | OK | blocks_audit_test 상표 거리 |
| M2-0857 | 상표 | 4칸 일자(1×4)가 어떤 회전에도 없음 | PieceKind | OK | blocks_audit_test 상표 거리 |
| M2-0858 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0859 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0860 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0861 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0862 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0863 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0864 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0865 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0866 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0867 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0868 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0869 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0870 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0871 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0872 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0873 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0874 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0875 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0876 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0877 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0878 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0879 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0880 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0881 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0882 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0883 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0884 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0000 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0885 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0886 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0887 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0888 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0889 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0890 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0891 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0892 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0893 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0894 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0895 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0896 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0897 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0898 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0899 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0900 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0901 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0902 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0903 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0904 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0905 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0906 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0907 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0908 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0909 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0910 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0911 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0001 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0912 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0913 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0914 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0915 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0916 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0917 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0918 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0919 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0920 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0921 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0922 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0923 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0924 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0925 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0926 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0927 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0928 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0929 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0930 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0931 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0932 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0933 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0934 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0935 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0936 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0937 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0938 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0010 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0939 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0940 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0941 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0942 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0943 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0944 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0945 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0946 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0947 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0948 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0949 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0950 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0951 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0952 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0953 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0954 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0955 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0956 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0957 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0958 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0959 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0960 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0961 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0962 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0963 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0964 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0965 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0011 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0966 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0967 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0968 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0969 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0970 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0971 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0972 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0973 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0974 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0975 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0976 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0977 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0978 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0979 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0980 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0981 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0982 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0983 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0984 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0985 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0986 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0987 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0988 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0989 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0990 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0991 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0992 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0100 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0993 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0994 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0995 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0996 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0997 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0998 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-0999 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1000 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1001 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1002 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1003 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1004 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1005 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1006 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1007 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1008 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1009 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1010 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1011 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1012 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1013 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1014 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1015 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1016 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1017 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1018 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1019 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0101 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1020 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1021 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1022 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1023 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1024 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1025 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1026 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1027 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1028 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1029 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1030 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1031 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1032 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1033 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1034 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1035 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1036 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1037 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1038 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1039 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1040 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1041 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1042 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1043 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1044 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1045 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1046 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0110 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1047 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1048 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1049 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1050 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1051 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1052 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1053 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1054 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1055 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1056 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1057 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1058 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1059 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1060 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1061 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1062 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1063 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1064 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1065 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1066 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1067 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1068 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1069 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1070 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1071 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1072 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1073 | 줄 지우기 | 아래 4줄 꽉 참 묶음 0111 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1074 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1075 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1076 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1077 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1078 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1079 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1080 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1081 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1082 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1083 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1084 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1085 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1086 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1087 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1088 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1089 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1090 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1091 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1092 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1093 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1094 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1095 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1096 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1097 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1098 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1099 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1100 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1000 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1101 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1102 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1103 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1104 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1105 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1106 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1107 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1108 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1109 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1110 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1111 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1112 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1113 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1114 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1115 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1116 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1117 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1118 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1119 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1120 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1121 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1122 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1123 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1124 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1125 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1126 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1127 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1001 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1128 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1129 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1130 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1131 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1132 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1133 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1134 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1135 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1136 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1137 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1138 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1139 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1140 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1141 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1142 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1143 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1144 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1145 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1146 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1147 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1148 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1149 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1150 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1151 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1152 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1153 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1154 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1010 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1155 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1156 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1157 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1158 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1159 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1160 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1161 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1162 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1163 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1164 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1165 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1166 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1167 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1168 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1169 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1170 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1171 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1172 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1173 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1174 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1175 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1176 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1177 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1178 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1179 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1180 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1181 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1011 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1182 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1183 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1184 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1185 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1186 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1187 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1188 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1189 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1190 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1191 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1192 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1193 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1194 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1195 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1196 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1197 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1198 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1199 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1200 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1201 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1202 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1203 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1204 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1205 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1206 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1207 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1208 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1100 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1209 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1210 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1211 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1212 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1213 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1214 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1215 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1216 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1217 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1218 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1219 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1220 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1221 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1222 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1223 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1224 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1225 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1226 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1227 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1228 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1229 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1230 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1231 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1232 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1233 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1234 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1235 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1101 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1236 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1237 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1238 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1239 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1240 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1241 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1242 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1243 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1244 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1245 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1246 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1247 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1248 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1249 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1250 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1251 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1252 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1253 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1254 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1255 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1256 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1257 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1258 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1259 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1260 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1261 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1262 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1110 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1263 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 0 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1264 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 0 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1265 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 0 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1266 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 1 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1267 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 1 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1268 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 1 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1269 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 2 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1270 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 2 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1271 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 2 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1272 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 3 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1273 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 3 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1274 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 3 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1275 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 4 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1276 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 4 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1277 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 4 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1278 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 5 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1279 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 5 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1280 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 5 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1281 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 6 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1282 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 6 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1283 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 6 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1284 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 7 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1285 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 7 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1286 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 7 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1287 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 8 → 남은 판 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1288 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 8 → 지운 줄 수(lastCleared) | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1289 | 줄 지우기 | 아래 4줄 꽉 참 묶음 1111 · 구멍 열 8 → 점수 | BlocksEngine._clearLines | OK | blocks_audit_test "줄 지우기 모든 조합" 기준 엔진(새 판에 남는 줄만 모으는 다른 방식) 대조 |
| M2-1290 | 가방 | 2000 seed × 100묶음: 9개씩 언제나 순열 | PieceBag | OK | blocks_audit_test 가방 공정성 / blocks_engine_test |
| M2-1291 | 가방 | 같은 종류 사이 간격 ≤ 17, 같은 조각 3연속 없음 | PieceBag | OK | blocks_audit_test 가방 공정성 / blocks_engine_test |
| M2-1292 | 가방 | 첫 조각 분포(9000 seed) 카이제곱 < 30 | BlocksEngine | OK | blocks_audit_test 가방 공정성 / blocks_engine_test |
| M2-1293 | 가방 | 되살린 가방: 남은 것부터 꺼내고 그다음 새 순열 | PieceBag | OK | blocks_audit_test 가방 공정성 / blocks_engine_test |
| M2-1294 | 가방 | 엔진: 저장한 가방 순서대로 다음에 들어옴 | BlocksEngine.fromJson | OK | blocks_audit_test 가방 공정성 / blocks_engine_test |
| M2-1295 | 가방 | 같은 seed → 같은 순서(재현) | BlocksEngine | OK | blocks_audit_test 가방 공정성 / blocks_engine_test |
| M2-1296 | 놓임 지연 | 끌기 봇 seed 0(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1297 | 놓임 지연 | 끌기 봇 seed 1(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1298 | 놓임 지연 | 끌기 봇 seed 2(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1299 | 놓임 지연 | 끌기 봇 seed 3(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1300 | 놓임 지연 | 끌기 봇 seed 4(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1301 | 놓임 지연 | 끌기 봇 seed 5(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1302 | 놓임 지연 | 끌기 봇 seed 6(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1303 | 놓임 지연 | 끌기 봇 seed 7(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1304 | 놓임 지연 | 끌기 봇 seed 8(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1305 | 놓임 지연 | 끌기 봇 seed 9(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1306 | 놓임 지연 | 끌기 봇 seed 10(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1307 | 놓임 지연 | 끌기 봇 seed 11(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1308 | 놓임 지연 | 끌기 봇 seed 12(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1309 | 놓임 지연 | 끌기 봇 seed 13(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1310 | 놓임 지연 | 끌기 봇 seed 14(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1311 | 놓임 지연 | 끌기 봇 seed 15(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1312 | 놓임 지연 | 끌기 봇 seed 16(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1313 | 놓임 지연 | 끌기 봇 seed 17(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1314 | 놓임 지연 | 끌기 봇 seed 18(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1315 | 놓임 지연 | 끌기 봇 seed 19(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1316 | 놓임 지연 | 끌기 봇 seed 20(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1317 | 놓임 지연 | 끌기 봇 seed 21(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1318 | 놓임 지연 | 끌기 봇 seed 22(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1319 | 놓임 지연 | 끌기 봇 seed 23(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1320 | 놓임 지연 | 끌기 봇 seed 24(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1321 | 놓임 지연 | 끌기 봇 seed 25(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1322 | 놓임 지연 | 끌기 봇 seed 26(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1323 | 놓임 지연 | 끌기 봇 seed 27(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1324 | 놓임 지연 | 끌기 봇 seed 28(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1325 | 놓임 지연 | 끌기 봇 seed 29(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1326 | 놓임 지연 | 끌기 봇 seed 30(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1327 | 놓임 지연 | 끌기 봇 seed 31(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1328 | 놓임 지연 | 끌기 봇 seed 32(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1329 | 놓임 지연 | 끌기 봇 seed 33(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1330 | 놓임 지연 | 끌기 봇 seed 34(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1331 | 놓임 지연 | 끌기 봇 seed 35(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1332 | 놓임 지연 | 끌기 봇 seed 36(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1333 | 놓임 지연 | 끌기 봇 seed 37(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1334 | 놓임 지연 | 끌기 봇 seed 38(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1335 | 놓임 지연 | 끌기 봇 seed 39(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1336 | 놓임 지연 | 끌기 봇 seed 40(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1337 | 놓임 지연 | 끌기 봇 seed 41(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1338 | 놓임 지연 | 끌기 봇 seed 42(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1339 | 놓임 지연 | 끌기 봇 seed 43(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1340 | 놓임 지연 | 끌기 봇 seed 44(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1341 | 놓임 지연 | 끌기 봇 seed 45(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1342 | 놓임 지연 | 끌기 봇 seed 46(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1343 | 놓임 지연 | 끌기 봇 seed 47(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1344 | 놓임 지연 | 끌기 봇 seed 48(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1345 | 놓임 지연 | 끌기 봇 seed 49(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1346 | 놓임 지연 | 끌기 봇 seed 50(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1347 | 놓임 지연 | 끌기 봇 seed 51(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1348 | 놓임 지연 | 끌기 봇 seed 52(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1349 | 놓임 지연 | 끌기 봇 seed 53(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1350 | 놓임 지연 | 끌기 봇 seed 54(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1351 | 놓임 지연 | 끌기 봇 seed 55(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1352 | 놓임 지연 | 끌기 봇 seed 56(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1353 | 놓임 지연 | 끌기 봇 seed 57(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1354 | 놓임 지연 | 끌기 봇 seed 58(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1355 | 놓임 지연 | 끌기 봇 seed 59(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1356 | 놓임 지연 | 끌기 봇 seed 60(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1357 | 놓임 지연 | 끌기 봇 seed 61(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1358 | 놓임 지연 | 끌기 봇 seed 62(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1359 | 놓임 지연 | 끌기 봇 seed 63(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1360 | 놓임 지연 | 끌기 봇 seed 64(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1361 | 놓임 지연 | 끌기 봇 seed 65(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1362 | 놓임 지연 | 끌기 봇 seed 66(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1363 | 놓임 지연 | 끌기 봇 seed 67(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1364 | 놓임 지연 | 끌기 봇 seed 68(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1365 | 놓임 지연 | 끌기 봇 seed 69(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1366 | 놓임 지연 | 끌기 봇 seed 70(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1367 | 놓임 지연 | 끌기 봇 seed 71(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1368 | 놓임 지연 | 끌기 봇 seed 72(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1369 | 놓임 지연 | 끌기 봇 seed 73(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1370 | 놓임 지연 | 끌기 봇 seed 74(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1371 | 놓임 지연 | 끌기 봇 seed 75(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1372 | 놓임 지연 | 끌기 봇 seed 76(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1373 | 놓임 지연 | 끌기 봇 seed 77(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1374 | 놓임 지연 | 끌기 봇 seed 78(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1375 | 놓임 지연 | 끌기 봇 seed 79(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1376 | 놓임 지연 | 끌기 봇 seed 80(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1377 | 놓임 지연 | 끌기 봇 seed 81(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1378 | 놓임 지연 | 끌기 봇 seed 82(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1379 | 놓임 지연 | 끌기 봇 seed 83(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1380 | 놓임 지연 | 끌기 봇 seed 84(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1381 | 놓임 지연 | 끌기 봇 seed 85(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1382 | 놓임 지연 | 끌기 봇 seed 86(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1383 | 놓임 지연 | 끌기 봇 seed 87(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1384 | 놓임 지연 | 끌기 봇 seed 88(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1385 | 놓임 지연 | 끌기 봇 seed 89(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1386 | 놓임 지연 | 끌기 봇 seed 90(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1387 | 놓임 지연 | 끌기 봇 seed 91(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1388 | 놓임 지연 | 끌기 봇 seed 92(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1389 | 놓임 지연 | 끌기 봇 seed 93(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1390 | 놓임 지연 | 끌기 봇 seed 94(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1391 | 놓임 지연 | 끌기 봇 seed 95(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1392 | 놓임 지연 | 끌기 봇 seed 96(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1393 | 놓임 지연 | 끌기 봇 seed 97(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1394 | 놓임 지연 | 끌기 봇 seed 98(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1395 | 놓임 지연 | 끌기 봇 seed 99(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1396 | 놓임 지연 | 끌기 봇 seed 100(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1397 | 놓임 지연 | 끌기 봇 seed 101(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1398 | 놓임 지연 | 끌기 봇 seed 102(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1399 | 놓임 지연 | 끌기 봇 seed 103(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1400 | 놓임 지연 | 끌기 봇 seed 104(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1401 | 놓임 지연 | 끌기 봇 seed 105(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1402 | 놓임 지연 | 끌기 봇 seed 106(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1403 | 놓임 지연 | 끌기 봇 seed 107(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1404 | 놓임 지연 | 끌기 봇 seed 108(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1405 | 놓임 지연 | 끌기 봇 seed 109(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1406 | 놓임 지연 | 끌기 봇 seed 110(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1407 | 놓임 지연 | 끌기 봇 seed 111(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1408 | 놓임 지연 | 끌기 봇 seed 112(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1409 | 놓임 지연 | 끌기 봇 seed 113(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1410 | 놓임 지연 | 끌기 봇 seed 114(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1411 | 놓임 지연 | 끌기 봇 seed 115(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1412 | 놓임 지연 | 끌기 봇 seed 116(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1413 | 놓임 지연 | 끌기 봇 seed 117(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1414 | 놓임 지연 | 끌기 봇 seed 118(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1415 | 놓임 지연 | 끌기 봇 seed 119(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1416 | 놓임 지연 | 끌기 봇 seed 120(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1417 | 놓임 지연 | 끌기 봇 seed 121(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1418 | 놓임 지연 | 끌기 봇 seed 122(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1419 | 놓임 지연 | 끌기 봇 seed 123(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1420 | 놓임 지연 | 끌기 봇 seed 124(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1421 | 놓임 지연 | 끌기 봇 seed 125(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1422 | 놓임 지연 | 끌기 봇 seed 126(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1423 | 놓임 지연 | 끌기 봇 seed 127(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1424 | 놓임 지연 | 끌기 봇 seed 128(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1425 | 놓임 지연 | 끌기 봇 seed 129(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1426 | 놓임 지연 | 끌기 봇 seed 130(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1427 | 놓임 지연 | 끌기 봇 seed 131(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1428 | 놓임 지연 | 끌기 봇 seed 132(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1429 | 놓임 지연 | 끌기 봇 seed 133(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1430 | 놓임 지연 | 끌기 봇 seed 134(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1431 | 놓임 지연 | 끌기 봇 seed 135(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1432 | 놓임 지연 | 끌기 봇 seed 136(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1433 | 놓임 지연 | 끌기 봇 seed 137(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1434 | 놓임 지연 | 끌기 봇 seed 138(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1435 | 놓임 지연 | 끌기 봇 seed 139(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1436 | 놓임 지연 | 끌기 봇 seed 140(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1437 | 놓임 지연 | 끌기 봇 seed 141(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1438 | 놓임 지연 | 끌기 봇 seed 142(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1439 | 놓임 지연 | 끌기 봇 seed 143(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1440 | 놓임 지연 | 끌기 봇 seed 144(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1441 | 놓임 지연 | 끌기 봇 seed 145(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1442 | 놓임 지연 | 끌기 봇 seed 146(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1443 | 놓임 지연 | 끌기 봇 seed 147(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1444 | 놓임 지연 | 끌기 봇 seed 148(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1445 | 놓임 지연 | 끌기 봇 seed 149(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1446 | 놓임 지연 | 끌기 봇 seed 150(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1447 | 놓임 지연 | 끌기 봇 seed 151(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1448 | 놓임 지연 | 끌기 봇 seed 152(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1449 | 놓임 지연 | 끌기 봇 seed 153(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1450 | 놓임 지연 | 끌기 봇 seed 154(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1451 | 놓임 지연 | 끌기 봇 seed 155(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1452 | 놓임 지연 | 끌기 봇 seed 156(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1453 | 놓임 지연 | 끌기 봇 seed 157(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1454 | 놓임 지연 | 끌기 봇 seed 158(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1455 | 놓임 지연 | 끌기 봇 seed 159(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1456 | 놓임 지연 | 끌기 봇 seed 160(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1457 | 놓임 지연 | 끌기 봇 seed 161(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1458 | 놓임 지연 | 끌기 봇 seed 162(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1459 | 놓임 지연 | 끌기 봇 seed 163(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1460 | 놓임 지연 | 끌기 봇 seed 164(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1461 | 놓임 지연 | 끌기 봇 seed 165(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1462 | 놓임 지연 | 끌기 봇 seed 166(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1463 | 놓임 지연 | 끌기 봇 seed 167(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1464 | 놓임 지연 | 끌기 봇 seed 168(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1465 | 놓임 지연 | 끌기 봇 seed 169(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1466 | 놓임 지연 | 끌기 봇 seed 170(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1467 | 놓임 지연 | 끌기 봇 seed 171(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1468 | 놓임 지연 | 끌기 봇 seed 172(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1469 | 놓임 지연 | 끌기 봇 seed 173(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1470 | 놓임 지연 | 끌기 봇 seed 174(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1471 | 놓임 지연 | 끌기 봇 seed 175(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1472 | 놓임 지연 | 끌기 봇 seed 176(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1473 | 놓임 지연 | 끌기 봇 seed 177(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1474 | 놓임 지연 | 끌기 봇 seed 178(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1475 | 놓임 지연 | 끌기 봇 seed 179(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1476 | 놓임 지연 | 끌기 봇 seed 180(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1477 | 놓임 지연 | 끌기 봇 seed 181(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1478 | 놓임 지연 | 끌기 봇 seed 182(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1479 | 놓임 지연 | 끌기 봇 seed 183(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1480 | 놓임 지연 | 끌기 봇 seed 184(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1481 | 놓임 지연 | 끌기 봇 seed 185(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1482 | 놓임 지연 | 끌기 봇 seed 186(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1483 | 놓임 지연 | 끌기 봇 seed 187(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1484 | 놓임 지연 | 끌기 봇 seed 188(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1485 | 놓임 지연 | 끌기 봇 seed 189(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1486 | 놓임 지연 | 끌기 봇 seed 190(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1487 | 놓임 지연 | 끌기 봇 seed 191(o, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1488 | 놓임 지연 | 끌기 봇 seed 192(t, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1489 | 놓임 지연 | 끌기 봇 seed 193(s, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1490 | 놓임 지연 | 끌기 봇 seed 194(l4, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1491 | 놓임 지연 | 끌기 봇 seed 195(plus, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1492 | 놓임 지연 | 끌기 봇 seed 196(u, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1493 | 놓임 지연 | 끌기 봇 seed 197(l5, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1494 | 놓임 지연 | 끌기 봇 seed 198(i3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1495 | 놓임 지연 | 끌기 봇 seed 199(l3, 16ms마다 3번 옮기기·돌리기) → 유한 시간 안에 놓임 | BlocksEngine.tick/_afterMove | OK | blocks_audit_test "놓임 지연을 끝없이 끌 수 없다" |
| M2-1496 | 놓임 지연 | 우물에서 위로 차기 반복 → 최대 15칸만 오름 | BlocksEngine.rotate | OK | blocks_audit_test "위로 차기는 횟수를 다 쓰면 막힌다" |
| M2-1497 | 단계 | 줄 0 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1498 | 단계 | 줄 0 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1499 | 단계 | 줄 7 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1500 | 단계 | 줄 7 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1501 | 단계 | 줄 14 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1502 | 단계 | 줄 14 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1503 | 단계 | 줄 21 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1504 | 단계 | 줄 21 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1505 | 단계 | 줄 28 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1506 | 단계 | 줄 28 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1507 | 단계 | 줄 35 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1508 | 단계 | 줄 35 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1509 | 단계 | 줄 42 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1510 | 단계 | 줄 42 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1511 | 단계 | 줄 49 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1512 | 단계 | 줄 49 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1513 | 단계 | 줄 56 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1514 | 단계 | 줄 56 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1515 | 단계 | 줄 63 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1516 | 단계 | 줄 63 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1517 | 단계 | 줄 70 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1518 | 단계 | 줄 70 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1519 | 단계 | 줄 77 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1520 | 단계 | 줄 77 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1521 | 단계 | 줄 84 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1522 | 단계 | 줄 84 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1523 | 단계 | 줄 91 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1524 | 단계 | 줄 91 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1525 | 단계 | 줄 98 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1526 | 단계 | 줄 98 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1527 | 단계 | 줄 105 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1528 | 단계 | 줄 105 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1529 | 단계 | 줄 112 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1530 | 단계 | 줄 112 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1531 | 단계 | 줄 119 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1532 | 단계 | 줄 119 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1533 | 단계 | 줄 126 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1534 | 단계 | 줄 126 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1535 | 단계 | 줄 133 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1536 | 단계 | 줄 133 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1537 | 단계 | 줄 140 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1538 | 단계 | 줄 140 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1539 | 단계 | 줄 147 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1540 | 단계 | 줄 147 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1541 | 단계 | 줄 154 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1542 | 단계 | 줄 154 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1543 | 단계 | 줄 161 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1544 | 단계 | 줄 161 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1545 | 단계 | 줄 168 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1546 | 단계 | 줄 168 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1547 | 단계 | 줄 175 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1548 | 단계 | 줄 175 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1549 | 단계 | 줄 182 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1550 | 단계 | 줄 182 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1551 | 단계 | 줄 189 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1552 | 단계 | 줄 189 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1553 | 단계 | 줄 196 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1554 | 단계 | 줄 196 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1555 | 단계 | 줄 203 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1556 | 단계 | 줄 203 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1557 | 단계 | 줄 210 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1558 | 단계 | 줄 210 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1559 | 단계 | 줄 217 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1560 | 단계 | 줄 217 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1561 | 단계 | 줄 224 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1562 | 단계 | 줄 224 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1563 | 단계 | 줄 231 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1564 | 단계 | 줄 231 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1565 | 단계 | 줄 238 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1566 | 단계 | 줄 238 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1567 | 단계 | 줄 245 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1568 | 단계 | 줄 245 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1569 | 단계 | 줄 252 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1570 | 단계 | 줄 252 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1571 | 단계 | 줄 259 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1572 | 단계 | 줄 259 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1573 | 단계 | 줄 266 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1574 | 단계 | 줄 266 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1575 | 단계 | 줄 273 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1576 | 단계 | 줄 273 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1577 | 단계 | 줄 280 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1578 | 단계 | 줄 280 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1579 | 단계 | 줄 287 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1580 | 단계 | 줄 287 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1581 | 단계 | 줄 294 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1582 | 단계 | 줄 294 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1583 | 단계 | 줄 301 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1584 | 단계 | 줄 301 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1585 | 단계 | 줄 308 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1586 | 단계 | 줄 308 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1587 | 단계 | 줄 315 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1588 | 단계 | 줄 315 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1589 | 단계 | 줄 322 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1590 | 단계 | 줄 322 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1591 | 단계 | 줄 329 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1592 | 단계 | 줄 329 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1593 | 단계 | 줄 336 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1594 | 단계 | 줄 336 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1595 | 단계 | 줄 343 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1596 | 단계 | 줄 343 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1597 | 단계 | 줄 350 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1598 | 단계 | 줄 350 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1599 | 단계 | 줄 357 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1600 | 단계 | 줄 357 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1601 | 단계 | 줄 364 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1602 | 단계 | 줄 364 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1603 | 단계 | 줄 371 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1604 | 단계 | 줄 371 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1605 | 단계 | 줄 378 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1606 | 단계 | 줄 378 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1607 | 단계 | 줄 385 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1608 | 단계 | 줄 385 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1609 | 단계 | 줄 392 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1610 | 단계 | 줄 392 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1611 | 단계 | 줄 399 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1612 | 단계 | 줄 399 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1613 | 단계 | 줄 406 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1614 | 단계 | 줄 406 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1615 | 단계 | 줄 413 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1616 | 단계 | 줄 413 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1617 | 단계 | 줄 420 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1618 | 단계 | 줄 420 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1619 | 단계 | 줄 427 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1620 | 단계 | 줄 427 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1621 | 단계 | 줄 434 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1622 | 단계 | 줄 434 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1623 | 단계 | 줄 441 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1624 | 단계 | 줄 441 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1625 | 단계 | 줄 448 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1626 | 단계 | 줄 448 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1627 | 단계 | 줄 455 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1628 | 단계 | 줄 455 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1629 | 단계 | 줄 462 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1630 | 단계 | 줄 462 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1631 | 단계 | 줄 469 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1632 | 단계 | 줄 469 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1633 | 단계 | 줄 476 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1634 | 단계 | 줄 476 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1635 | 단계 | 줄 483 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1636 | 단계 | 줄 483 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1637 | 단계 | 줄 490 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1638 | 단계 | 줄 490 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1639 | 단계 | 줄 497 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1640 | 단계 | 줄 497 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1641 | 단계 | 줄 504 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1642 | 단계 | 줄 504 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1643 | 단계 | 줄 511 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1644 | 단계 | 줄 511 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1645 | 단계 | 줄 518 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1646 | 단계 | 줄 518 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1647 | 단계 | 줄 525 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1648 | 단계 | 줄 525 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1649 | 단계 | 줄 532 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1650 | 단계 | 줄 532 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1651 | 단계 | 줄 539 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1652 | 단계 | 줄 539 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1653 | 단계 | 줄 546 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1654 | 단계 | 줄 546 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1655 | 단계 | 줄 553 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1656 | 단계 | 줄 553 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1657 | 단계 | 줄 560 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1658 | 단계 | 줄 560 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1659 | 단계 | 줄 567 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1660 | 단계 | 줄 567 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1661 | 단계 | 줄 574 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1662 | 단계 | 줄 574 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1663 | 단계 | 줄 581 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1664 | 단계 | 줄 581 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1665 | 단계 | 줄 588 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1666 | 단계 | 줄 588 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1667 | 단계 | 줄 595 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1668 | 단계 | 줄 595 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1669 | 단계 | 줄 602 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1670 | 단계 | 줄 602 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1671 | 단계 | 줄 609 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1672 | 단계 | 줄 609 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1673 | 단계 | 줄 616 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1674 | 단계 | 줄 616 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1675 | 단계 | 줄 623 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1676 | 단계 | 줄 623 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1677 | 단계 | 줄 630 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1678 | 단계 | 줄 630 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1679 | 단계 | 줄 637 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1680 | 단계 | 줄 637 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1681 | 단계 | 줄 644 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1682 | 단계 | 줄 644 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1683 | 단계 | 줄 651 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1684 | 단계 | 줄 651 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1685 | 단계 | 줄 658 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1686 | 단계 | 줄 658 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1687 | 단계 | 줄 665 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1688 | 단계 | 줄 665 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1689 | 단계 | 줄 672 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1690 | 단계 | 줄 672 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1691 | 단계 | 줄 679 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1692 | 단계 | 줄 679 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1693 | 단계 | 줄 686 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1694 | 단계 | 줄 686 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1695 | 단계 | 줄 693 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1696 | 단계 | 줄 693 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1697 | 단계 | 줄 700 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1698 | 단계 | 줄 700 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1699 | 단계 | 줄 707 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1700 | 단계 | 줄 707 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1701 | 단계 | 줄 714 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1702 | 단계 | 줄 714 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1703 | 단계 | 줄 721 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1704 | 단계 | 줄 721 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1705 | 단계 | 줄 728 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1706 | 단계 | 줄 728 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1707 | 단계 | 줄 735 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1708 | 단계 | 줄 735 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1709 | 단계 | 줄 742 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1710 | 단계 | 줄 742 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1711 | 단계 | 줄 749 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1712 | 단계 | 줄 749 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1713 | 단계 | 줄 756 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1714 | 단계 | 줄 756 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1715 | 단계 | 줄 763 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1716 | 단계 | 줄 763 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1717 | 단계 | 줄 770 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1718 | 단계 | 줄 770 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1719 | 단계 | 줄 777 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1720 | 단계 | 줄 777 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1721 | 단계 | 줄 784 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1722 | 단계 | 줄 784 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1723 | 단계 | 줄 791 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1724 | 단계 | 줄 791 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1725 | 단계 | 줄 798 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1726 | 단계 | 줄 798 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1727 | 단계 | 줄 805 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1728 | 단계 | 줄 805 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1729 | 단계 | 줄 812 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1730 | 단계 | 줄 812 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1731 | 단계 | 줄 819 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1732 | 단계 | 줄 819 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1733 | 단계 | 줄 826 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1734 | 단계 | 줄 826 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1735 | 단계 | 줄 833 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1736 | 단계 | 줄 833 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1737 | 단계 | 줄 840 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1738 | 단계 | 줄 840 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1739 | 단계 | 줄 847 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1740 | 단계 | 줄 847 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1741 | 단계 | 줄 854 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1742 | 단계 | 줄 854 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1743 | 단계 | 줄 861 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1744 | 단계 | 줄 861 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1745 | 단계 | 줄 868 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1746 | 단계 | 줄 868 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1747 | 단계 | 줄 875 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1748 | 단계 | 줄 875 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1749 | 단계 | 줄 882 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1750 | 단계 | 줄 882 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1751 | 단계 | 줄 889 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1752 | 단계 | 줄 889 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1753 | 단계 | 줄 896 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1754 | 단계 | 줄 896 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1755 | 단계 | 줄 903 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1756 | 단계 | 줄 903 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1757 | 단계 | 줄 910 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1758 | 단계 | 줄 910 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1759 | 단계 | 줄 917 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1760 | 단계 | 줄 917 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1761 | 단계 | 줄 924 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1762 | 단계 | 줄 924 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1763 | 단계 | 줄 931 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1764 | 단계 | 줄 931 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1765 | 단계 | 줄 938 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1766 | 단계 | 줄 938 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1767 | 단계 | 줄 945 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1768 | 단계 | 줄 945 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1769 | 단계 | 줄 952 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1770 | 단계 | 줄 952 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1771 | 단계 | 줄 959 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1772 | 단계 | 줄 959 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1773 | 단계 | 줄 966 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1774 | 단계 | 줄 966 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1775 | 단계 | 줄 973 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1776 | 단계 | 줄 973 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1777 | 단계 | 줄 980 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1778 | 단계 | 줄 980 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1779 | 단계 | 줄 987 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1780 | 단계 | 줄 987 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1781 | 단계 | 줄 994 → 단계 min(99, 1+줄÷10) | BlocksEngine.level | OK | blocks_audit_test 점수·단계 경계 |
| M2-1782 | 단계 | 줄 994 → 낙하 간격 max(100, 800-(단계-1)×70) | BlocksEngine.fallIntervalMs | OK | 같은 테스트 |
| M2-1783 | 점수 | 점수 2³¹-1 근처 떨어뜨리기·내리기 → 넘치지 않음 | BlocksEngine._addScore | OK | blocks_audit_test 점수 상한 |
| M2-1784 | 점수 | 단계 99에서 4줄 = 800×99 + 2×칸 | BlocksEngine._lock | OK | blocks_audit_test 줄 상한 |
| M2-1785 | 저장 | grid = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1786 | 저장 | grid = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1787 | 저장 | grid = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1788 | 저장 | grid = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1789 | 저장 | grid = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1790 | 저장 | grid = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1791 | 저장 | grid = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1792 | 저장 | grid = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1793 | 저장 | grid = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1794 | 저장 | grid = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1795 | 저장 | grid = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1796 | 저장 | grid = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1797 | 저장 | grid = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1798 | 저장 | grid = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1799 | 저장 | grid = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1800 | 저장 | grid = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1801 | 저장 | grid = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1802 | 저장 | grid = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1803 | 저장 | grid = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1804 | 저장 | grid = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1805 | 저장 | grid = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1806 | 저장 | grid = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1807 | 저장 | grid = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1808 | 저장 | grid = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1809 | 저장 | grid = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1810 | 저장 | grid = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1811 | 저장 | grid = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1812 | 저장 | grid = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1813 | 저장 | grid = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1814 | 저장 | grid = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1815 | 저장 | grid = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1816 | 저장 | grid = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1817 | 저장 | grid = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1818 | 저장 | grid = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1819 | 저장 | grid = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1820 | 저장 | grid = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1821 | 저장 | grid = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1822 | 저장 | grid = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1823 | 저장 | grid = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1824 | 저장 | grid = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1825 | 저장 | grid = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1826 | 저장 | grid = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1827 | 저장 | grid = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1828 | 저장 | grid = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1829 | 저장 | grid = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1830 | 저장 | grid = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1831 | 저장 | grid = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1832 | 저장 | grid = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1833 | 저장 | grid = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1834 | 저장 | grid = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1835 | 저장 | grid = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1836 | 저장 | grid = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1837 | 저장 | grid = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1838 | 저장 | grid = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1839 | 저장 | grid = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1840 | 저장 | grid = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1841 | 저장 | grid = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1842 | 저장 | grid = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1843 | 저장 | grid = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1844 | 저장 | grid = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1845 | 저장 | grid = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1846 | 저장 | grid = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1847 | 저장 | grid = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1848 | 저장 | grid = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1849 | 저장 | grid = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1850 | 저장 | grid = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1851 | 저장 | grid = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1852 | 저장 | grid = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1853 | 저장 | grid = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1854 | 저장 | grid = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1855 | 저장 | grid = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1856 | 저장 | grid = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1857 | 저장 | grid = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1858 | 저장 | grid = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1859 | 저장 | grid = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1860 | 저장 | grid = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1861 | 저장 | grid = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1862 | 저장 | grid = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1863 | 저장 | grid = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1864 | 저장 | grid = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1865 | 저장 | grid = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1866 | 저장 | grid = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1867 | 저장 | grid = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1868 | 저장 | grid = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1869 | 저장 | grid = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1870 | 저장 | grid = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1871 | 저장 | grid = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1872 | 저장 | grid = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1873 | 저장 | grid = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1874 | 저장 | grid = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1875 | 저장 | grid = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1876 | 저장 | grid = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1877 | 저장 | grid = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1878 | 저장 | grid = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1879 | 저장 | grid = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1880 | 저장 | grid = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1881 | 저장 | grid = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1882 | 저장 | grid = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1883 | 저장 | grid = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1884 | 저장 | grid = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1885 | 저장 | grid = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1886 | 저장 | grid = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1887 | 저장 | grid = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1888 | 저장 | grid = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1889 | 저장 | grid = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1890 | 저장 | grid = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1891 | 저장 | grid = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1892 | 저장 | grid = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1893 | 저장 | grid = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1894 | 저장 | grid = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1895 | 저장 | grid = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1896 | 저장 | grid = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1897 | 저장 | grid = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1898 | 저장 | grid = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1899 | 저장 | grid = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1900 | 저장 | grid = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1901 | 저장 | grid = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1902 | 저장 | grid = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1903 | 저장 | grid = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1904 | 저장 | grid = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1905 | 저장 | grid = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1906 | 저장 | grid = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1907 | 저장 | grid = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1908 | 저장 | grid = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1909 | 저장 | grid = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1910 | 저장 | grid = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1911 | 저장 | grid = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1912 | 저장 | grid = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1913 | 저장 | grid = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1914 | 저장 | grid = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1915 | 저장 | grid = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1916 | 저장 | grid = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1917 | 저장 | grid = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1918 | 저장 | grid = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1919 | 저장 | grid = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1920 | 저장 | grid = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1921 | 저장 | grid = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1922 | 저장 | grid = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1923 | 저장 | grid = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1924 | 저장 | grid = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1925 | 저장 | grid = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1926 | 저장 | grid = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1927 | 저장 | grid = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1928 | 저장 | grid = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1929 | 저장 | piece = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1930 | 저장 | piece = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1931 | 저장 | piece = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1932 | 저장 | piece = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1933 | 저장 | piece = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1934 | 저장 | piece = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1935 | 저장 | piece = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1936 | 저장 | piece = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1937 | 저장 | piece = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1938 | 저장 | piece = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1939 | 저장 | piece = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1940 | 저장 | piece = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1941 | 저장 | piece = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1942 | 저장 | piece = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1943 | 저장 | piece = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1944 | 저장 | piece = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1945 | 저장 | piece = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1946 | 저장 | piece = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1947 | 저장 | piece = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1948 | 저장 | piece = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1949 | 저장 | piece = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1950 | 저장 | piece = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1951 | 저장 | piece = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1952 | 저장 | piece = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1953 | 저장 | piece = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1954 | 저장 | piece = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1955 | 저장 | piece = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1956 | 저장 | piece = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1957 | 저장 | piece = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1958 | 저장 | piece = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1959 | 저장 | piece = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1960 | 저장 | piece = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1961 | 저장 | piece = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1962 | 저장 | piece = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1963 | 저장 | piece = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1964 | 저장 | piece = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1965 | 저장 | piece = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1966 | 저장 | piece = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1967 | 저장 | piece = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1968 | 저장 | piece = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1969 | 저장 | piece = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1970 | 저장 | piece = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1971 | 저장 | piece = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1972 | 저장 | piece = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1973 | 저장 | piece = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1974 | 저장 | piece = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1975 | 저장 | piece = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1976 | 저장 | piece = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1977 | 저장 | piece = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1978 | 저장 | piece = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1979 | 저장 | piece = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1980 | 저장 | piece = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1981 | 저장 | piece = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1982 | 저장 | piece = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1983 | 저장 | piece = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1984 | 저장 | piece = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1985 | 저장 | piece = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1986 | 저장 | piece = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1987 | 저장 | piece = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1988 | 저장 | piece = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1989 | 저장 | piece = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1990 | 저장 | piece = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1991 | 저장 | piece = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1992 | 저장 | piece = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1993 | 저장 | piece = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1994 | 저장 | piece = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1995 | 저장 | piece = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1996 | 저장 | piece = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1997 | 저장 | piece = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1998 | 저장 | piece = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-1999 | 저장 | piece = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2000 | 저장 | piece = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2001 | 저장 | piece = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2002 | 저장 | piece = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2003 | 저장 | piece = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2004 | 저장 | piece = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2005 | 저장 | piece = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2006 | 저장 | piece = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2007 | 저장 | piece = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2008 | 저장 | piece = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2009 | 저장 | piece = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2010 | 저장 | piece = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2011 | 저장 | piece = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2012 | 저장 | piece = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2013 | 저장 | piece = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2014 | 저장 | piece = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2015 | 저장 | piece = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2016 | 저장 | piece = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2017 | 저장 | piece = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2018 | 저장 | piece = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2019 | 저장 | piece = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2020 | 저장 | piece = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2021 | 저장 | piece = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2022 | 저장 | piece = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2023 | 저장 | piece = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2024 | 저장 | piece = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2025 | 저장 | piece = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2026 | 저장 | piece = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2027 | 저장 | piece = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2028 | 저장 | piece = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2029 | 저장 | piece = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2030 | 저장 | piece = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2031 | 저장 | piece = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2032 | 저장 | piece = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2033 | 저장 | piece = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2034 | 저장 | piece = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2035 | 저장 | piece = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2036 | 저장 | piece = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2037 | 저장 | piece = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2038 | 저장 | piece = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2039 | 저장 | piece = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2040 | 저장 | piece = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2041 | 저장 | piece = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2042 | 저장 | piece = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2043 | 저장 | piece = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2044 | 저장 | piece = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2045 | 저장 | piece = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2046 | 저장 | piece = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2047 | 저장 | piece = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2048 | 저장 | piece = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2049 | 저장 | piece = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2050 | 저장 | piece = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2051 | 저장 | piece = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2052 | 저장 | piece = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2053 | 저장 | piece = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2054 | 저장 | piece = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2055 | 저장 | piece = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2056 | 저장 | piece = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2057 | 저장 | piece = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2058 | 저장 | piece = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2059 | 저장 | piece = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2060 | 저장 | piece = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2061 | 저장 | piece = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2062 | 저장 | piece = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2063 | 저장 | piece = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2064 | 저장 | piece = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2065 | 저장 | piece = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2066 | 저장 | piece = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2067 | 저장 | piece = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2068 | 저장 | piece = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2069 | 저장 | piece = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2070 | 저장 | piece = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2071 | 저장 | piece = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2072 | 저장 | piece = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2073 | 저장 | next = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2074 | 저장 | next = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2075 | 저장 | next = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2076 | 저장 | next = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2077 | 저장 | next = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2078 | 저장 | next = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2079 | 저장 | next = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2080 | 저장 | next = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2081 | 저장 | next = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2082 | 저장 | next = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2083 | 저장 | next = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2084 | 저장 | next = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2085 | 저장 | next = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2086 | 저장 | next = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2087 | 저장 | next = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2088 | 저장 | next = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2089 | 저장 | next = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2090 | 저장 | next = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2091 | 저장 | next = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2092 | 저장 | next = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2093 | 저장 | next = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2094 | 저장 | next = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2095 | 저장 | next = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2096 | 저장 | next = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2097 | 저장 | next = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2098 | 저장 | next = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2099 | 저장 | next = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2100 | 저장 | next = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2101 | 저장 | next = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2102 | 저장 | next = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2103 | 저장 | next = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2104 | 저장 | next = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2105 | 저장 | next = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2106 | 저장 | next = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2107 | 저장 | next = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2108 | 저장 | next = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2109 | 저장 | next = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2110 | 저장 | next = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2111 | 저장 | next = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2112 | 저장 | next = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2113 | 저장 | next = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2114 | 저장 | next = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2115 | 저장 | next = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2116 | 저장 | next = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2117 | 저장 | next = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2118 | 저장 | next = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2119 | 저장 | next = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2120 | 저장 | next = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2121 | 저장 | next = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2122 | 저장 | next = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2123 | 저장 | next = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2124 | 저장 | next = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2125 | 저장 | next = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2126 | 저장 | next = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2127 | 저장 | next = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2128 | 저장 | next = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2129 | 저장 | next = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2130 | 저장 | next = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2131 | 저장 | next = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2132 | 저장 | next = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2133 | 저장 | next = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2134 | 저장 | next = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2135 | 저장 | next = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2136 | 저장 | next = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2137 | 저장 | next = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2138 | 저장 | next = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2139 | 저장 | next = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2140 | 저장 | next = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2141 | 저장 | next = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2142 | 저장 | next = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2143 | 저장 | next = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2144 | 저장 | next = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2145 | 저장 | next = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2146 | 저장 | next = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2147 | 저장 | next = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2148 | 저장 | next = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2149 | 저장 | next = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2150 | 저장 | next = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2151 | 저장 | next = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2152 | 저장 | next = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2153 | 저장 | next = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2154 | 저장 | next = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2155 | 저장 | next = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2156 | 저장 | next = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2157 | 저장 | next = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2158 | 저장 | next = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2159 | 저장 | next = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2160 | 저장 | next = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2161 | 저장 | next = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2162 | 저장 | next = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2163 | 저장 | next = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2164 | 저장 | next = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2165 | 저장 | next = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2166 | 저장 | next = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2167 | 저장 | next = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2168 | 저장 | next = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2169 | 저장 | next = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2170 | 저장 | next = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2171 | 저장 | next = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2172 | 저장 | next = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2173 | 저장 | next = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2174 | 저장 | next = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2175 | 저장 | next = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2176 | 저장 | next = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2177 | 저장 | next = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2178 | 저장 | next = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2179 | 저장 | next = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2180 | 저장 | next = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2181 | 저장 | next = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2182 | 저장 | next = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2183 | 저장 | next = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2184 | 저장 | next = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2185 | 저장 | next = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2186 | 저장 | next = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2187 | 저장 | next = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2188 | 저장 | next = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2189 | 저장 | next = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2190 | 저장 | next = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2191 | 저장 | next = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2192 | 저장 | next = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2193 | 저장 | next = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2194 | 저장 | next = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2195 | 저장 | next = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2196 | 저장 | next = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2197 | 저장 | next = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2198 | 저장 | next = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2199 | 저장 | next = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2200 | 저장 | next = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2201 | 저장 | next = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2202 | 저장 | next = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2203 | 저장 | next = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2204 | 저장 | next = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2205 | 저장 | next = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2206 | 저장 | next = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2207 | 저장 | next = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2208 | 저장 | next = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2209 | 저장 | next = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2210 | 저장 | next = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2211 | 저장 | next = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2212 | 저장 | next = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2213 | 저장 | next = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2214 | 저장 | next = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2215 | 저장 | next = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2216 | 저장 | next = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2217 | 저장 | bag = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2218 | 저장 | bag = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2219 | 저장 | bag = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2220 | 저장 | bag = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2221 | 저장 | bag = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2222 | 저장 | bag = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2223 | 저장 | bag = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2224 | 저장 | bag = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2225 | 저장 | bag = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2226 | 저장 | bag = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2227 | 저장 | bag = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2228 | 저장 | bag = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2229 | 저장 | bag = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2230 | 저장 | bag = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2231 | 저장 | bag = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2232 | 저장 | bag = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2233 | 저장 | bag = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2234 | 저장 | bag = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2235 | 저장 | bag = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2236 | 저장 | bag = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2237 | 저장 | bag = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2238 | 저장 | bag = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2239 | 저장 | bag = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2240 | 저장 | bag = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2241 | 저장 | bag = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2242 | 저장 | bag = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2243 | 저장 | bag = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2244 | 저장 | bag = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2245 | 저장 | bag = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2246 | 저장 | bag = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2247 | 저장 | bag = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2248 | 저장 | bag = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2249 | 저장 | bag = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2250 | 저장 | bag = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2251 | 저장 | bag = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2252 | 저장 | bag = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2253 | 저장 | bag = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2254 | 저장 | bag = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2255 | 저장 | bag = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2256 | 저장 | bag = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2257 | 저장 | bag = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2258 | 저장 | bag = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2259 | 저장 | bag = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2260 | 저장 | bag = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2261 | 저장 | bag = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2262 | 저장 | bag = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2263 | 저장 | bag = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2264 | 저장 | bag = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2265 | 저장 | bag = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2266 | 저장 | bag = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2267 | 저장 | bag = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2268 | 저장 | bag = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2269 | 저장 | bag = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2270 | 저장 | bag = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2271 | 저장 | bag = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2272 | 저장 | bag = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2273 | 저장 | bag = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2274 | 저장 | bag = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2275 | 저장 | bag = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2276 | 저장 | bag = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2277 | 저장 | bag = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2278 | 저장 | bag = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2279 | 저장 | bag = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2280 | 저장 | bag = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2281 | 저장 | bag = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2282 | 저장 | bag = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2283 | 저장 | bag = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2284 | 저장 | bag = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2285 | 저장 | bag = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2286 | 저장 | bag = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2287 | 저장 | bag = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2288 | 저장 | bag = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2289 | 저장 | bag = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2290 | 저장 | bag = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2291 | 저장 | bag = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2292 | 저장 | bag = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2293 | 저장 | bag = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2294 | 저장 | bag = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2295 | 저장 | bag = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2296 | 저장 | bag = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2297 | 저장 | bag = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2298 | 저장 | bag = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2299 | 저장 | bag = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2300 | 저장 | bag = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2301 | 저장 | bag = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2302 | 저장 | bag = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2303 | 저장 | bag = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2304 | 저장 | bag = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2305 | 저장 | bag = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2306 | 저장 | bag = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2307 | 저장 | bag = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2308 | 저장 | bag = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2309 | 저장 | bag = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2310 | 저장 | bag = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2311 | 저장 | bag = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2312 | 저장 | bag = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2313 | 저장 | bag = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2314 | 저장 | bag = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2315 | 저장 | bag = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2316 | 저장 | bag = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2317 | 저장 | bag = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2318 | 저장 | bag = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2319 | 저장 | bag = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2320 | 저장 | bag = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2321 | 저장 | bag = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2322 | 저장 | bag = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2323 | 저장 | bag = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2324 | 저장 | bag = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2325 | 저장 | bag = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2326 | 저장 | bag = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2327 | 저장 | bag = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2328 | 저장 | bag = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2329 | 저장 | bag = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2330 | 저장 | bag = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2331 | 저장 | bag = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2332 | 저장 | bag = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2333 | 저장 | bag = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2334 | 저장 | bag = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2335 | 저장 | bag = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2336 | 저장 | bag = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2337 | 저장 | bag = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2338 | 저장 | bag = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2339 | 저장 | bag = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2340 | 저장 | bag = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2341 | 저장 | bag = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2342 | 저장 | bag = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2343 | 저장 | bag = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2344 | 저장 | bag = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2345 | 저장 | bag = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2346 | 저장 | bag = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2347 | 저장 | bag = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2348 | 저장 | bag = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2349 | 저장 | bag = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2350 | 저장 | bag = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2351 | 저장 | bag = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2352 | 저장 | bag = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2353 | 저장 | bag = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2354 | 저장 | bag = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2355 | 저장 | bag = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2356 | 저장 | bag = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2357 | 저장 | bag = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2358 | 저장 | bag = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2359 | 저장 | bag = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2360 | 저장 | bag = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2361 | 저장 | score = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2362 | 저장 | score = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2363 | 저장 | score = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2364 | 저장 | score = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2365 | 저장 | score = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2366 | 저장 | score = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2367 | 저장 | score = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2368 | 저장 | score = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2369 | 저장 | score = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2370 | 저장 | score = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2371 | 저장 | score = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2372 | 저장 | score = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2373 | 저장 | score = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2374 | 저장 | score = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2375 | 저장 | score = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2376 | 저장 | score = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2377 | 저장 | score = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2378 | 저장 | score = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2379 | 저장 | score = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2380 | 저장 | score = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2381 | 저장 | score = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2382 | 저장 | score = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2383 | 저장 | score = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2384 | 저장 | score = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2385 | 저장 | score = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2386 | 저장 | score = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2387 | 저장 | score = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2388 | 저장 | score = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2389 | 저장 | score = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2390 | 저장 | score = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2391 | 저장 | score = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2392 | 저장 | score = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2393 | 저장 | score = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2394 | 저장 | score = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2395 | 저장 | score = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2396 | 저장 | score = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2397 | 저장 | score = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2398 | 저장 | score = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2399 | 저장 | score = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2400 | 저장 | score = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2401 | 저장 | score = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2402 | 저장 | score = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2403 | 저장 | score = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2404 | 저장 | score = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2405 | 저장 | score = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2406 | 저장 | score = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2407 | 저장 | score = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2408 | 저장 | score = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2409 | 저장 | score = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2410 | 저장 | score = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2411 | 저장 | score = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2412 | 저장 | score = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2413 | 저장 | score = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2414 | 저장 | score = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2415 | 저장 | score = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2416 | 저장 | score = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2417 | 저장 | score = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2418 | 저장 | score = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2419 | 저장 | score = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2420 | 저장 | score = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2421 | 저장 | score = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2422 | 저장 | score = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2423 | 저장 | score = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2424 | 저장 | score = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2425 | 저장 | score = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2426 | 저장 | score = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2427 | 저장 | score = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2428 | 저장 | score = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2429 | 저장 | score = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2430 | 저장 | score = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2431 | 저장 | score = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2432 | 저장 | score = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2433 | 저장 | score = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2434 | 저장 | score = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2435 | 저장 | score = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2436 | 저장 | score = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2437 | 저장 | score = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2438 | 저장 | score = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2439 | 저장 | score = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2440 | 저장 | score = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2441 | 저장 | score = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2442 | 저장 | score = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2443 | 저장 | score = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2444 | 저장 | score = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2445 | 저장 | score = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2446 | 저장 | score = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2447 | 저장 | score = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2448 | 저장 | score = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2449 | 저장 | score = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2450 | 저장 | score = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2451 | 저장 | score = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2452 | 저장 | score = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2453 | 저장 | score = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2454 | 저장 | score = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2455 | 저장 | score = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2456 | 저장 | score = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2457 | 저장 | score = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2458 | 저장 | score = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2459 | 저장 | score = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2460 | 저장 | score = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2461 | 저장 | score = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2462 | 저장 | score = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2463 | 저장 | score = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2464 | 저장 | score = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2465 | 저장 | score = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2466 | 저장 | score = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2467 | 저장 | score = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2468 | 저장 | score = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2469 | 저장 | score = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2470 | 저장 | score = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2471 | 저장 | score = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2472 | 저장 | score = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2473 | 저장 | score = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2474 | 저장 | score = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2475 | 저장 | score = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2476 | 저장 | score = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2477 | 저장 | score = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2478 | 저장 | score = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2479 | 저장 | score = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2480 | 저장 | score = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2481 | 저장 | score = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2482 | 저장 | score = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2483 | 저장 | score = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2484 | 저장 | score = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2485 | 저장 | score = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2486 | 저장 | score = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2487 | 저장 | score = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2488 | 저장 | score = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2489 | 저장 | score = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2490 | 저장 | score = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2491 | 저장 | score = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2492 | 저장 | score = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2493 | 저장 | score = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2494 | 저장 | score = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2495 | 저장 | score = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2496 | 저장 | score = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2497 | 저장 | score = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2498 | 저장 | score = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2499 | 저장 | score = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2500 | 저장 | score = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2501 | 저장 | score = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2502 | 저장 | score = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2503 | 저장 | score = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2504 | 저장 | score = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2505 | 저장 | lines = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2506 | 저장 | lines = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2507 | 저장 | lines = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2508 | 저장 | lines = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2509 | 저장 | lines = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2510 | 저장 | lines = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2511 | 저장 | lines = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2512 | 저장 | lines = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2513 | 저장 | lines = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2514 | 저장 | lines = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2515 | 저장 | lines = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2516 | 저장 | lines = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2517 | 저장 | lines = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2518 | 저장 | lines = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2519 | 저장 | lines = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2520 | 저장 | lines = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2521 | 저장 | lines = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2522 | 저장 | lines = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2523 | 저장 | lines = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2524 | 저장 | lines = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2525 | 저장 | lines = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2526 | 저장 | lines = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2527 | 저장 | lines = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2528 | 저장 | lines = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2529 | 저장 | lines = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2530 | 저장 | lines = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2531 | 저장 | lines = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2532 | 저장 | lines = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2533 | 저장 | lines = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2534 | 저장 | lines = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2535 | 저장 | lines = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2536 | 저장 | lines = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2537 | 저장 | lines = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2538 | 저장 | lines = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2539 | 저장 | lines = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2540 | 저장 | lines = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2541 | 저장 | lines = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2542 | 저장 | lines = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2543 | 저장 | lines = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2544 | 저장 | lines = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2545 | 저장 | lines = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2546 | 저장 | lines = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2547 | 저장 | lines = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2548 | 저장 | lines = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2549 | 저장 | lines = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2550 | 저장 | lines = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2551 | 저장 | lines = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2552 | 저장 | lines = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2553 | 저장 | lines = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2554 | 저장 | lines = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2555 | 저장 | lines = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2556 | 저장 | lines = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2557 | 저장 | lines = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2558 | 저장 | lines = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2559 | 저장 | lines = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2560 | 저장 | lines = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2561 | 저장 | lines = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2562 | 저장 | lines = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2563 | 저장 | lines = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2564 | 저장 | lines = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2565 | 저장 | lines = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2566 | 저장 | lines = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2567 | 저장 | lines = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2568 | 저장 | lines = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2569 | 저장 | lines = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2570 | 저장 | lines = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2571 | 저장 | lines = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2572 | 저장 | lines = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2573 | 저장 | lines = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2574 | 저장 | lines = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2575 | 저장 | lines = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2576 | 저장 | lines = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2577 | 저장 | lines = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2578 | 저장 | lines = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2579 | 저장 | lines = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2580 | 저장 | lines = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2581 | 저장 | lines = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2582 | 저장 | lines = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2583 | 저장 | lines = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2584 | 저장 | lines = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2585 | 저장 | lines = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2586 | 저장 | lines = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2587 | 저장 | lines = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2588 | 저장 | lines = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2589 | 저장 | lines = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2590 | 저장 | lines = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2591 | 저장 | lines = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2592 | 저장 | lines = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2593 | 저장 | lines = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2594 | 저장 | lines = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2595 | 저장 | lines = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2596 | 저장 | lines = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2597 | 저장 | lines = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2598 | 저장 | lines = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2599 | 저장 | lines = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2600 | 저장 | lines = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2601 | 저장 | lines = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2602 | 저장 | lines = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2603 | 저장 | lines = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2604 | 저장 | lines = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2605 | 저장 | lines = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2606 | 저장 | lines = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2607 | 저장 | lines = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2608 | 저장 | lines = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2609 | 저장 | lines = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2610 | 저장 | lines = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2611 | 저장 | lines = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2612 | 저장 | lines = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2613 | 저장 | lines = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2614 | 저장 | lines = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2615 | 저장 | lines = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2616 | 저장 | lines = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2617 | 저장 | lines = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2618 | 저장 | lines = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2619 | 저장 | lines = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2620 | 저장 | lines = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2621 | 저장 | lines = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2622 | 저장 | lines = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2623 | 저장 | lines = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2624 | 저장 | lines = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2625 | 저장 | lines = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2626 | 저장 | lines = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2627 | 저장 | lines = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2628 | 저장 | lines = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2629 | 저장 | lines = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2630 | 저장 | lines = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2631 | 저장 | lines = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2632 | 저장 | lines = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2633 | 저장 | lines = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2634 | 저장 | lines = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2635 | 저장 | lines = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2636 | 저장 | lines = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2637 | 저장 | lines = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2638 | 저장 | lines = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2639 | 저장 | lines = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2640 | 저장 | lines = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2641 | 저장 | lines = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2642 | 저장 | lines = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2643 | 저장 | lines = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2644 | 저장 | lines = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2645 | 저장 | lines = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2646 | 저장 | lines = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2647 | 저장 | lines = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2648 | 저장 | lines = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2649 | 저장 | piece.k = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2650 | 저장 | piece.k = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2651 | 저장 | piece.k = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2652 | 저장 | piece.k = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2653 | 저장 | piece.k = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2654 | 저장 | piece.k = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2655 | 저장 | piece.k = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2656 | 저장 | piece.k = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2657 | 저장 | piece.k = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2658 | 저장 | piece.k = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2659 | 저장 | piece.k = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2660 | 저장 | piece.k = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2661 | 저장 | piece.k = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2662 | 저장 | piece.k = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2663 | 저장 | piece.k = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2664 | 저장 | piece.k = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2665 | 저장 | piece.k = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2666 | 저장 | piece.k = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2667 | 저장 | piece.k = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2668 | 저장 | piece.k = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2669 | 저장 | piece.k = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2670 | 저장 | piece.k = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2671 | 저장 | piece.k = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2672 | 저장 | piece.k = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2673 | 저장 | piece.k = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2674 | 저장 | piece.k = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2675 | 저장 | piece.k = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2676 | 저장 | piece.k = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2677 | 저장 | piece.k = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2678 | 저장 | piece.k = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2679 | 저장 | piece.k = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2680 | 저장 | piece.k = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2681 | 저장 | piece.k = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2682 | 저장 | piece.k = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2683 | 저장 | piece.k = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2684 | 저장 | piece.k = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2685 | 저장 | piece.k = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2686 | 저장 | piece.k = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2687 | 저장 | piece.k = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2688 | 저장 | piece.k = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2689 | 저장 | piece.k = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2690 | 저장 | piece.k = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2691 | 저장 | piece.k = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2692 | 저장 | piece.k = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2693 | 저장 | piece.k = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2694 | 저장 | piece.k = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2695 | 저장 | piece.k = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2696 | 저장 | piece.k = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2697 | 저장 | piece.k = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2698 | 저장 | piece.k = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2699 | 저장 | piece.k = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2700 | 저장 | piece.k = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2701 | 저장 | piece.k = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2702 | 저장 | piece.k = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2703 | 저장 | piece.k = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2704 | 저장 | piece.k = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2705 | 저장 | piece.k = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2706 | 저장 | piece.k = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2707 | 저장 | piece.k = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2708 | 저장 | piece.k = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2709 | 저장 | piece.k = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2710 | 저장 | piece.k = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2711 | 저장 | piece.k = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2712 | 저장 | piece.k = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2713 | 저장 | piece.k = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2714 | 저장 | piece.k = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2715 | 저장 | piece.k = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2716 | 저장 | piece.k = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2717 | 저장 | piece.k = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2718 | 저장 | piece.k = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2719 | 저장 | piece.k = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2720 | 저장 | piece.k = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2721 | 저장 | piece.k = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2722 | 저장 | piece.k = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2723 | 저장 | piece.k = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2724 | 저장 | piece.k = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2725 | 저장 | piece.k = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2726 | 저장 | piece.k = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2727 | 저장 | piece.k = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2728 | 저장 | piece.k = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2729 | 저장 | piece.k = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2730 | 저장 | piece.k = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2731 | 저장 | piece.k = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2732 | 저장 | piece.k = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2733 | 저장 | piece.k = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2734 | 저장 | piece.k = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2735 | 저장 | piece.k = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2736 | 저장 | piece.k = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2737 | 저장 | piece.k = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2738 | 저장 | piece.k = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2739 | 저장 | piece.k = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2740 | 저장 | piece.k = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2741 | 저장 | piece.k = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2742 | 저장 | piece.k = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2743 | 저장 | piece.k = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2744 | 저장 | piece.k = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2745 | 저장 | piece.k = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2746 | 저장 | piece.k = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2747 | 저장 | piece.k = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2748 | 저장 | piece.k = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2749 | 저장 | piece.k = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2750 | 저장 | piece.k = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2751 | 저장 | piece.k = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2752 | 저장 | piece.k = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2753 | 저장 | piece.k = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2754 | 저장 | piece.k = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2755 | 저장 | piece.k = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2756 | 저장 | piece.k = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2757 | 저장 | piece.k = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2758 | 저장 | piece.k = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2759 | 저장 | piece.k = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2760 | 저장 | piece.k = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2761 | 저장 | piece.k = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2762 | 저장 | piece.k = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2763 | 저장 | piece.k = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2764 | 저장 | piece.k = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2765 | 저장 | piece.k = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2766 | 저장 | piece.k = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2767 | 저장 | piece.k = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2768 | 저장 | piece.k = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2769 | 저장 | piece.k = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2770 | 저장 | piece.k = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2771 | 저장 | piece.k = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2772 | 저장 | piece.k = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2773 | 저장 | piece.k = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2774 | 저장 | piece.k = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2775 | 저장 | piece.k = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2776 | 저장 | piece.k = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2777 | 저장 | piece.k = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2778 | 저장 | piece.k = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2779 | 저장 | piece.k = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2780 | 저장 | piece.k = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2781 | 저장 | piece.k = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2782 | 저장 | piece.k = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2783 | 저장 | piece.k = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2784 | 저장 | piece.k = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2785 | 저장 | piece.k = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2786 | 저장 | piece.k = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2787 | 저장 | piece.k = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2788 | 저장 | piece.k = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2789 | 저장 | piece.k = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2790 | 저장 | piece.k = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2791 | 저장 | piece.k = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2792 | 저장 | piece.k = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2793 | 저장 | piece.r = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2794 | 저장 | piece.r = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2795 | 저장 | piece.r = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2796 | 저장 | piece.r = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2797 | 저장 | piece.r = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2798 | 저장 | piece.r = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2799 | 저장 | piece.r = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2800 | 저장 | piece.r = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2801 | 저장 | piece.r = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2802 | 저장 | piece.r = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2803 | 저장 | piece.r = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2804 | 저장 | piece.r = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2805 | 저장 | piece.r = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2806 | 저장 | piece.r = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2807 | 저장 | piece.r = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2808 | 저장 | piece.r = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2809 | 저장 | piece.r = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2810 | 저장 | piece.r = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2811 | 저장 | piece.r = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2812 | 저장 | piece.r = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2813 | 저장 | piece.r = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2814 | 저장 | piece.r = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2815 | 저장 | piece.r = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2816 | 저장 | piece.r = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2817 | 저장 | piece.r = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2818 | 저장 | piece.r = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2819 | 저장 | piece.r = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2820 | 저장 | piece.r = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2821 | 저장 | piece.r = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2822 | 저장 | piece.r = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2823 | 저장 | piece.r = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2824 | 저장 | piece.r = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2825 | 저장 | piece.r = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2826 | 저장 | piece.r = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2827 | 저장 | piece.r = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2828 | 저장 | piece.r = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2829 | 저장 | piece.r = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2830 | 저장 | piece.r = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2831 | 저장 | piece.r = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2832 | 저장 | piece.r = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2833 | 저장 | piece.r = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2834 | 저장 | piece.r = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2835 | 저장 | piece.r = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2836 | 저장 | piece.r = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2837 | 저장 | piece.r = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2838 | 저장 | piece.r = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2839 | 저장 | piece.r = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2840 | 저장 | piece.r = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2841 | 저장 | piece.r = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2842 | 저장 | piece.r = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2843 | 저장 | piece.r = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2844 | 저장 | piece.r = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2845 | 저장 | piece.r = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2846 | 저장 | piece.r = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2847 | 저장 | piece.r = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2848 | 저장 | piece.r = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2849 | 저장 | piece.r = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2850 | 저장 | piece.r = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2851 | 저장 | piece.r = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2852 | 저장 | piece.r = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2853 | 저장 | piece.r = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2854 | 저장 | piece.r = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2855 | 저장 | piece.r = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2856 | 저장 | piece.r = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2857 | 저장 | piece.r = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2858 | 저장 | piece.r = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2859 | 저장 | piece.r = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2860 | 저장 | piece.r = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2861 | 저장 | piece.r = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2862 | 저장 | piece.r = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2863 | 저장 | piece.r = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2864 | 저장 | piece.r = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2865 | 저장 | piece.r = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2866 | 저장 | piece.r = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2867 | 저장 | piece.r = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2868 | 저장 | piece.r = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2869 | 저장 | piece.r = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2870 | 저장 | piece.r = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2871 | 저장 | piece.r = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2872 | 저장 | piece.r = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2873 | 저장 | piece.r = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2874 | 저장 | piece.r = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2875 | 저장 | piece.r = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2876 | 저장 | piece.r = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2877 | 저장 | piece.r = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2878 | 저장 | piece.r = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2879 | 저장 | piece.r = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2880 | 저장 | piece.r = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2881 | 저장 | piece.r = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2882 | 저장 | piece.r = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2883 | 저장 | piece.r = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2884 | 저장 | piece.r = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2885 | 저장 | piece.r = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2886 | 저장 | piece.r = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2887 | 저장 | piece.r = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2888 | 저장 | piece.r = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2889 | 저장 | piece.r = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2890 | 저장 | piece.r = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2891 | 저장 | piece.r = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2892 | 저장 | piece.r = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2893 | 저장 | piece.r = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2894 | 저장 | piece.r = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2895 | 저장 | piece.r = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2896 | 저장 | piece.r = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2897 | 저장 | piece.r = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2898 | 저장 | piece.r = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2899 | 저장 | piece.r = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2900 | 저장 | piece.r = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2901 | 저장 | piece.r = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2902 | 저장 | piece.r = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2903 | 저장 | piece.r = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2904 | 저장 | piece.r = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2905 | 저장 | piece.r = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2906 | 저장 | piece.r = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2907 | 저장 | piece.r = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2908 | 저장 | piece.r = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2909 | 저장 | piece.r = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2910 | 저장 | piece.r = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2911 | 저장 | piece.r = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2912 | 저장 | piece.r = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2913 | 저장 | piece.r = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2914 | 저장 | piece.r = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2915 | 저장 | piece.r = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2916 | 저장 | piece.r = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2917 | 저장 | piece.r = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2918 | 저장 | piece.r = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2919 | 저장 | piece.r = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2920 | 저장 | piece.r = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2921 | 저장 | piece.r = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2922 | 저장 | piece.r = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2923 | 저장 | piece.r = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2924 | 저장 | piece.r = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2925 | 저장 | piece.r = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2926 | 저장 | piece.r = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2927 | 저장 | piece.r = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2928 | 저장 | piece.r = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2929 | 저장 | piece.r = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2930 | 저장 | piece.r = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2931 | 저장 | piece.r = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2932 | 저장 | piece.r = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2933 | 저장 | piece.r = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2934 | 저장 | piece.r = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2935 | 저장 | piece.r = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2936 | 저장 | piece.r = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2937 | 저장 | piece.x = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2938 | 저장 | piece.x = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2939 | 저장 | piece.x = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2940 | 저장 | piece.x = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2941 | 저장 | piece.x = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2942 | 저장 | piece.x = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2943 | 저장 | piece.x = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2944 | 저장 | piece.x = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2945 | 저장 | piece.x = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2946 | 저장 | piece.x = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2947 | 저장 | piece.x = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2948 | 저장 | piece.x = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2949 | 저장 | piece.x = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2950 | 저장 | piece.x = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2951 | 저장 | piece.x = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2952 | 저장 | piece.x = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2953 | 저장 | piece.x = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2954 | 저장 | piece.x = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2955 | 저장 | piece.x = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2956 | 저장 | piece.x = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2957 | 저장 | piece.x = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2958 | 저장 | piece.x = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2959 | 저장 | piece.x = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2960 | 저장 | piece.x = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2961 | 저장 | piece.x = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2962 | 저장 | piece.x = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2963 | 저장 | piece.x = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2964 | 저장 | piece.x = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2965 | 저장 | piece.x = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2966 | 저장 | piece.x = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2967 | 저장 | piece.x = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2968 | 저장 | piece.x = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2969 | 저장 | piece.x = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2970 | 저장 | piece.x = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2971 | 저장 | piece.x = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2972 | 저장 | piece.x = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2973 | 저장 | piece.x = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2974 | 저장 | piece.x = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2975 | 저장 | piece.x = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2976 | 저장 | piece.x = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2977 | 저장 | piece.x = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2978 | 저장 | piece.x = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2979 | 저장 | piece.x = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2980 | 저장 | piece.x = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2981 | 저장 | piece.x = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2982 | 저장 | piece.x = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2983 | 저장 | piece.x = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2984 | 저장 | piece.x = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2985 | 저장 | piece.x = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2986 | 저장 | piece.x = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2987 | 저장 | piece.x = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2988 | 저장 | piece.x = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2989 | 저장 | piece.x = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2990 | 저장 | piece.x = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2991 | 저장 | piece.x = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2992 | 저장 | piece.x = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2993 | 저장 | piece.x = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2994 | 저장 | piece.x = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2995 | 저장 | piece.x = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2996 | 저장 | piece.x = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2997 | 저장 | piece.x = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2998 | 저장 | piece.x = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-2999 | 저장 | piece.x = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3000 | 저장 | piece.x = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3001 | 저장 | piece.x = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3002 | 저장 | piece.x = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3003 | 저장 | piece.x = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3004 | 저장 | piece.x = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3005 | 저장 | piece.x = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3006 | 저장 | piece.x = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3007 | 저장 | piece.x = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3008 | 저장 | piece.x = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3009 | 저장 | piece.x = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3010 | 저장 | piece.x = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3011 | 저장 | piece.x = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3012 | 저장 | piece.x = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3013 | 저장 | piece.x = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3014 | 저장 | piece.x = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3015 | 저장 | piece.x = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3016 | 저장 | piece.x = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3017 | 저장 | piece.x = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3018 | 저장 | piece.x = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3019 | 저장 | piece.x = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3020 | 저장 | piece.x = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3021 | 저장 | piece.x = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3022 | 저장 | piece.x = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3023 | 저장 | piece.x = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3024 | 저장 | piece.x = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3025 | 저장 | piece.x = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3026 | 저장 | piece.x = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3027 | 저장 | piece.x = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3028 | 저장 | piece.x = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3029 | 저장 | piece.x = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3030 | 저장 | piece.x = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3031 | 저장 | piece.x = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3032 | 저장 | piece.x = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3033 | 저장 | piece.x = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3034 | 저장 | piece.x = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3035 | 저장 | piece.x = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3036 | 저장 | piece.x = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3037 | 저장 | piece.x = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3038 | 저장 | piece.x = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3039 | 저장 | piece.x = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3040 | 저장 | piece.x = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3041 | 저장 | piece.x = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3042 | 저장 | piece.x = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3043 | 저장 | piece.x = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3044 | 저장 | piece.x = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3045 | 저장 | piece.x = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3046 | 저장 | piece.x = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3047 | 저장 | piece.x = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3048 | 저장 | piece.x = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3049 | 저장 | piece.x = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3050 | 저장 | piece.x = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3051 | 저장 | piece.x = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3052 | 저장 | piece.x = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3053 | 저장 | piece.x = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3054 | 저장 | piece.x = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3055 | 저장 | piece.x = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3056 | 저장 | piece.x = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3057 | 저장 | piece.x = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3058 | 저장 | piece.x = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3059 | 저장 | piece.x = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3060 | 저장 | piece.x = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3061 | 저장 | piece.x = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3062 | 저장 | piece.x = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3063 | 저장 | piece.x = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3064 | 저장 | piece.x = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3065 | 저장 | piece.x = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3066 | 저장 | piece.x = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3067 | 저장 | piece.x = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3068 | 저장 | piece.x = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3069 | 저장 | piece.x = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3070 | 저장 | piece.x = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3071 | 저장 | piece.x = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3072 | 저장 | piece.x = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3073 | 저장 | piece.x = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3074 | 저장 | piece.x = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3075 | 저장 | piece.x = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3076 | 저장 | piece.x = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3077 | 저장 | piece.x = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3078 | 저장 | piece.x = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3079 | 저장 | piece.x = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3080 | 저장 | piece.x = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3081 | 저장 | piece.y = null → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3082 | 저장 | piece.y = null → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3083 | 저장 | piece.y = null → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3084 | 저장 | piece.y = null → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3085 | 저장 | piece.y = null → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3086 | 저장 | piece.y = null → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3087 | 저장 | piece.y = null → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3088 | 저장 | piece.y = null → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3089 | 저장 | piece.y = null → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3090 | 저장 | piece.y = true → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3091 | 저장 | piece.y = true → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3092 | 저장 | piece.y = true → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3093 | 저장 | piece.y = true → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3094 | 저장 | piece.y = true → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3095 | 저장 | piece.y = true → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3096 | 저장 | piece.y = true → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3097 | 저장 | piece.y = true → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3098 | 저장 | piece.y = true → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3099 | 저장 | piece.y = 0 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3100 | 저장 | piece.y = 0 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3101 | 저장 | piece.y = 0 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3102 | 저장 | piece.y = 0 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3103 | 저장 | piece.y = 0 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3104 | 저장 | piece.y = 0 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3105 | 저장 | piece.y = 0 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3106 | 저장 | piece.y = 0 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3107 | 저장 | piece.y = 0 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3108 | 저장 | piece.y = -1 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3109 | 저장 | piece.y = -1 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3110 | 저장 | piece.y = -1 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3111 | 저장 | piece.y = -1 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3112 | 저장 | piece.y = -1 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3113 | 저장 | piece.y = -1 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3114 | 저장 | piece.y = -1 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3115 | 저장 | piece.y = -1 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3116 | 저장 | piece.y = -1 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3117 | 저장 | piece.y = 1.5 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3118 | 저장 | piece.y = 1.5 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3119 | 저장 | piece.y = 1.5 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3120 | 저장 | piece.y = 1.5 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3121 | 저장 | piece.y = 1.5 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3122 | 저장 | piece.y = 1.5 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3123 | 저장 | piece.y = 1.5 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3124 | 저장 | piece.y = 1.5 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3125 | 저장 | piece.y = 1.5 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3126 | 저장 | piece.y = NaN → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3127 | 저장 | piece.y = NaN → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3128 | 저장 | piece.y = NaN → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3129 | 저장 | piece.y = NaN → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3130 | 저장 | piece.y = NaN → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3131 | 저장 | piece.y = NaN → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3132 | 저장 | piece.y = NaN → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3133 | 저장 | piece.y = NaN → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3134 | 저장 | piece.y = NaN → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3135 | 저장 | piece.y = 빈 글자 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3136 | 저장 | piece.y = 빈 글자 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3137 | 저장 | piece.y = 빈 글자 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3138 | 저장 | piece.y = 빈 글자 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3139 | 저장 | piece.y = 빈 글자 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3140 | 저장 | piece.y = 빈 글자 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3141 | 저장 | piece.y = 빈 글자 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3142 | 저장 | piece.y = 빈 글자 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3143 | 저장 | piece.y = 빈 글자 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3144 | 저장 | piece.y = "0" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3145 | 저장 | piece.y = "0" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3146 | 저장 | piece.y = "0" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3147 | 저장 | piece.y = "0" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3148 | 저장 | piece.y = "0" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3149 | 저장 | piece.y = "0" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3150 | 저장 | piece.y = "0" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3151 | 저장 | piece.y = "0" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3152 | 저장 | piece.y = "0" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3153 | 저장 | piece.y = "plus" → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3154 | 저장 | piece.y = "plus" → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3155 | 저장 | piece.y = "plus" → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3156 | 저장 | piece.y = "plus" → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3157 | 저장 | piece.y = "plus" → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3158 | 저장 | piece.y = "plus" → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3159 | 저장 | piece.y = "plus" → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3160 | 저장 | piece.y = "plus" → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3161 | 저장 | piece.y = "plus" → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3162 | 저장 | piece.y = [] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3163 | 저장 | piece.y = [] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3164 | 저장 | piece.y = [] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3165 | 저장 | piece.y = [] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3166 | 저장 | piece.y = [] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3167 | 저장 | piece.y = [] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3168 | 저장 | piece.y = [] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3169 | 저장 | piece.y = [] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3170 | 저장 | piece.y = [] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3171 | 저장 | piece.y = ["l3"] → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3172 | 저장 | piece.y = ["l3"] → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3173 | 저장 | piece.y = ["l3"] → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3174 | 저장 | piece.y = ["l3"] → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3175 | 저장 | piece.y = ["l3"] → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3176 | 저장 | piece.y = ["l3"] → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3177 | 저장 | piece.y = ["l3"] → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3178 | 저장 | piece.y = ["l3"] → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3179 | 저장 | piece.y = ["l3"] → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3180 | 저장 | piece.y = {} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3181 | 저장 | piece.y = {} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3182 | 저장 | piece.y = {} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3183 | 저장 | piece.y = {} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3184 | 저장 | piece.y = {} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3185 | 저장 | piece.y = {} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3186 | 저장 | piece.y = {} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3187 | 저장 | piece.y = {} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3188 | 저장 | piece.y = {} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3189 | 저장 | piece.y = {"k":"o"} → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3190 | 저장 | piece.y = {"k":"o"} → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3191 | 저장 | piece.y = {"k":"o"} → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3192 | 저장 | piece.y = {"k":"o"} → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3193 | 저장 | piece.y = {"k":"o"} → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3194 | 저장 | piece.y = {"k":"o"} → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3195 | 저장 | piece.y = {"k":"o"} → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3196 | 저장 | piece.y = {"k":"o"} → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3197 | 저장 | piece.y = {"k":"o"} → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3198 | 저장 | piece.y = 2⁴⁰ → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3199 | 저장 | piece.y = 2⁴⁰ → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3200 | 저장 | piece.y = 2⁴⁰ → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3201 | 저장 | piece.y = 2⁴⁰ → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3202 | 저장 | piece.y = 2⁴⁰ → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3203 | 저장 | piece.y = 2⁴⁰ → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3204 | 저장 | piece.y = 2⁴⁰ → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3205 | 저장 | piece.y = 2⁴⁰ → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3206 | 저장 | piece.y = 2⁴⁰ → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3207 | 저장 | piece.y = "1"×144 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3208 | 저장 | piece.y = "1"×144 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3209 | 저장 | piece.y = "1"×144 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3210 | 저장 | piece.y = "1"×144 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3211 | 저장 | piece.y = "1"×144 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3212 | 저장 | piece.y = "1"×144 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3213 | 저장 | piece.y = "1"×144 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3214 | 저장 | piece.y = "1"×144 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3215 | 저장 | piece.y = "1"×144 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3216 | 저장 | piece.y = "0"×145 → 던지지 않음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3217 | 저장 | piece.y = "0"×145 → 꽉 찬 줄 없음 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3218 | 저장 | piece.y = "0"×145 → 조각이 판 안 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3219 | 저장 | piece.y = "0"×145 → 조각이 쌓인 칸과 안 겹침 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3220 | 저장 | piece.y = "0"×145 → 다음 2개 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3221 | 저장 | piece.y = "0"×145 → 점수 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3222 | 저장 | piece.y = "0"×145 → 줄 범위 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3223 | 저장 | piece.y = "0"×145 → 단계 1~99 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3224 | 저장 | piece.y = "0"×145 → 가방 ≤ 8 + 다시 저장·읽기 가능 | BlocksEngine.fromJson | OK | blocks_audit_test "fromJson 손상 퍼징"(null이면 새 판, 살리면 _checkInvariants) |
| M2-3225 | 저장 | 무작위 글자 뒤집기 20000번 → 던지지 않음, 살린 판으로 놀아도 안전 | BlocksEngine.fromJson | OK | blocks_audit_test 무작위 퍼징 |
| M2-3226 | 저장 | i3 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3227 | 저장 | i3 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3228 | 저장 | i3 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3229 | 저장 | i3 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3230 | 저장 | l3 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3231 | 저장 | l3 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3232 | 저장 | l3 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3233 | 저장 | l3 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3234 | 저장 | o 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3235 | 저장 | o 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3236 | 저장 | o 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3237 | 저장 | o 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3238 | 저장 | t 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3239 | 저장 | t 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3240 | 저장 | t 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3241 | 저장 | t 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3242 | 저장 | s 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3243 | 저장 | s 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3244 | 저장 | s 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3245 | 저장 | s 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3246 | 저장 | l4 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3247 | 저장 | l4 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3248 | 저장 | l4 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3249 | 저장 | l4 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3250 | 저장 | plus 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3251 | 저장 | plus 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3252 | 저장 | plus 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3253 | 저장 | plus 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3254 | 저장 | u 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3255 | 저장 | u 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3256 | 저장 | u 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3257 | 저장 | u 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3258 | 저장 | l5 회전 0: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3259 | 저장 | l5 회전 1: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3260 | 저장 | l5 회전 2: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3261 | 저장 | l5 회전 3: x -5~13 × y -5~19 모든 자리 → 판 밖·겹침이면 null, 아니면 살림 | BlocksEngine.fromJson | OK | blocks_audit_test "조각이 판 밖(모든 x·y·r 조합)" |
| M2-3262 | 저장 | 최악 저장 크기 < 1KB | BlocksEngine.toJson | OK | blocks_audit_test 최악 저장 크기 |
| M2-3263 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 0: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3264 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 1: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3265 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 2: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3266 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 3: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3267 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 4: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3268 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 5: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3269 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 6: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3270 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 7: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3271 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 8: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3272 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 9: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3273 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 10: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3274 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 11: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3275 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 12: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3276 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 13: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3277 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 14: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3278 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 15: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3279 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 16: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3280 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 17: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3281 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 18: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3282 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 19: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3283 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 20: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3284 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 21: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3285 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 22: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3286 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 23: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3287 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 24: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3288 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 25: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3289 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 26: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3290 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 27: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3291 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 28: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3292 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 29: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3293 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 30: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3294 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 31: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3295 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 32: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3296 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 33: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3297 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 34: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3298 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 35: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3299 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 36: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3300 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 37: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3301 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 38: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3302 | 입력 | AutoRepeat 무작위 dt(음수 포함) seed 39: 누적 횟수 = 기준 공식, 한 번에 0~5 | AutoRepeat.advance | OK | blocks_audit_test AutoRepeat 기준 대조 |
| M2-3303 | 입력 | 다른 버튼 뗌은 무시, 새로 누른 버튼이 이김 | AutoRepeat | OK | blocks_audit_test |
| M2-3304 | 게임 고리 | 달리는 중 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3305 | 게임 고리 | 달리는 중 · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3306 | 게임 고리 | 달리는 중 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3307 | 게임 고리 | 달리는 중 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3308 | 게임 고리 | 달리는 중 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3309 | 게임 고리 | 달리는 중 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3310 | 게임 고리 | 달리는 중 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3311 | 게임 고리 | 달리는 중 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test 중력·버튼·키·build 테스트 |
| M2-3312 | 게임 고리 | ‖ 04 시트 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3313 | 게임 고리 | ‖ 04 시트 · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3314 | 게임 고리 | ‖ 04 시트 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3315 | 게임 고리 | ‖ 04 시트 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3316 | 게임 고리 | ‖ 04 시트 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3317 | 게임 고리 | ‖ 04 시트 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3318 | 게임 고리 | ‖ 04 시트 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3319 | 게임 고리 | ‖ 04 시트 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 04 시트" + blocks_audit_page_test "왼쪽을 누른 채 ‖" |
| M2-3320 | 게임 고리 | ? 03 시트 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3321 | 게임 고리 | ? 03 시트 · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3322 | 게임 고리 | ? 03 시트 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3323 | 게임 고리 | ? 03 시트 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3324 | 게임 고리 | ? 03 시트 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3325 | 게임 고리 | ? 03 시트 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3326 | 게임 고리 | ? 03 시트 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3327 | 게임 고리 | ? 03 시트 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test "? 규칙 시트" + blocks_audit_page_test "Ticker 꺼짐" |
| M2-3328 | 게임 고리 | 이어 하기 04 시트 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3329 | 게임 고리 | 이어 하기 04 시트 · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3330 | 게임 고리 | 이어 하기 04 시트 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3331 | 게임 고리 | 이어 하기 04 시트 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3332 | 게임 고리 | 이어 하기 04 시트 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3333 | 게임 고리 | 이어 하기 04 시트 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3334 | 게임 고리 | 이어 하기 04 시트 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3335 | 게임 고리 | 이어 하기 04 시트 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "이어 하기: 04 시트 동안" |
| M2-3336 | 게임 고리 | 앱 inactive · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3337 | 게임 고리 | 앱 inactive · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3338 | 게임 고리 | 앱 inactive · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3339 | 게임 고리 | 앱 inactive · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3340 | 게임 고리 | 앱 inactive · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3341 | 게임 고리 | 앱 inactive · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3342 | 게임 고리 | 앱 inactive · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3343 | 게임 고리 | 앱 inactive · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "누른 채 앱 inactive" |
| M2-3344 | 게임 고리 | 앱 hidden · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3345 | 게임 고리 | 앱 hidden · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3346 | 게임 고리 | 앱 hidden · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3347 | 게임 고리 | 앱 hidden · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3348 | 게임 고리 | 앱 hidden · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3349 | 게임 고리 | 앱 hidden · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3350 | 게임 고리 | 앱 hidden · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3351 | 게임 고리 | 앱 hidden · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test "생명주기 hidden" |
| M2-3352 | 게임 고리 | resumed 후 04 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3353 | 게임 고리 | resumed 후 04 · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3354 | 게임 고리 | resumed 후 04 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3355 | 게임 고리 | resumed 후 04 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3356 | 게임 고리 | resumed 후 04 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3357 | 게임 고리 | resumed 후 04 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3358 | 게임 고리 | resumed 후 04 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3359 | 게임 고리 | resumed 후 04 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test 생명주기 테스트 |
| M2-3360 | 게임 고리 | 뒤로(저장 대기) · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3361 | 게임 고리 | 뒤로(저장 대기) · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3362 | 게임 고리 | 뒤로(저장 대기) · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3363 | 게임 고리 | 뒤로(저장 대기) · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3364 | 게임 고리 | 뒤로(저장 대기) · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3365 | 게임 고리 | 뒤로(저장 대기) · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3366 | 게임 고리 | 뒤로(저장 대기) · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3367 | 게임 고리 | 뒤로(저장 대기) · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로: 저장이 늦게 끝나도"(SlowStorage) |
| M2-3368 | 게임 고리 | 목록으로 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3369 | 게임 고리 | 목록으로 · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3370 | 게임 고리 | 목록으로 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3371 | 게임 고리 | 목록으로 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3372 | 게임 고리 | 목록으로 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3373 | 게임 고리 | 목록으로 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3374 | 게임 고리 | 목록으로 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3375 | 게임 고리 | 목록으로 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test "게임 끝 → 목록으로" + 코드 읽기(GameScaffold.leave) |
| M2-3376 | 게임 고리 | 04 → 새 게임 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3377 | 게임 고리 | 04 → 새 게임 · 시계 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3378 | 게임 고리 | 04 → 새 게임 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3379 | 게임 고리 | 04 → 새 게임 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3380 | 게임 고리 | 04 → 새 게임 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3381 | 게임 고리 | 04 → 새 게임 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3382 | 게임 고리 | 04 → 새 게임 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3383 | 게임 고리 | 04 → 새 게임 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_page_test "‖ → 새 게임" |
| M2-3384 | 게임 고리 | 결과 카드(16) · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3385 | 게임 고리 | 결과 카드(16) · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3386 | 게임 고리 | 결과 카드(16) · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3387 | 게임 고리 | 결과 카드(16) · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3388 | 게임 고리 | 결과 카드(16) · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3389 | 게임 고리 | 결과 카드(16) · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3390 | 게임 고리 | 결과 카드(16) · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3391 | 게임 고리 | 결과 카드(16) · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "게임 끝: 늦은 저장소에서도" |
| M2-3392 | 게임 고리 | 다시 하기 직후 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3393 | 게임 고리 | 다시 하기 직후 · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3394 | 게임 고리 | 다시 하기 직후 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3395 | 게임 고리 | 다시 하기 직후 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3396 | 게임 고리 | 다시 하기 직후 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3397 | 게임 고리 | 다시 하기 직후 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3398 | 게임 고리 | 다시 하기 직후 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3399 | 게임 고리 | 다시 하기 직후 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "다시 하기 직후 홈으로" |
| M2-3400 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3401 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3402 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3403 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3404 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3405 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3406 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3407 | 게임 고리 | 끝 감지 ~ 결과 카드 사이 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 끝나기 직전 연타(떨어뜨리기+Space) + 코드 읽기(_process가 같은 프레임에 isOver) |
| M2-3408 | 게임 고리 | 페이지 dispose 후 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3409 | 게임 고리 | 페이지 dispose 후 · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3410 | 게임 고리 | 페이지 dispose 후 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3411 | 게임 고리 | 페이지 dispose 후 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3412 | 게임 고리 | 페이지 dispose 후 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3413 | 게임 고리 | 페이지 dispose 후 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3414 | 게임 고리 | 페이지 dispose 후 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3415 | 게임 고리 | 페이지 dispose 후 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "뒤로" hasScheduledFrame=false + 모든 테스트 끝 Timer 없음(flutter_test 검사) |
| M2-3416 | 게임 고리 | 버튼 누르고 있는 중 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3417 | 게임 고리 | 버튼 누르고 있는 중 · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3418 | 게임 고리 | 버튼 누르고 있는 중 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3419 | 게임 고리 | 버튼 누르고 있는 중 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3420 | 게임 고리 | 버튼 누르고 있는 중 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3421 | 게임 고리 | 버튼 누르고 있는 중 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3422 | 게임 고리 | 버튼 누르고 있는 중 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3423 | 게임 고리 | 버튼 누르고 있는 중 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test 두 손가락·왼/오 겹침·build 수 |
| M2-3424 | 게임 고리 | 판 끄는 중 · Ticker(프레임 요청) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3425 | 게임 고리 | 판 끄는 중 · 시계 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3426 | 게임 고리 | 판 끄는 중 · 조각·판 변화 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3427 | 게임 고리 | 판 끄는 중 · 입력 문지기(_canPlay) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3428 | 게임 고리 | 판 끄는 중 · 반복 입력 해제 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3429 | 게임 고리 | 판 끄는 중 · 저장(끝난 판 부활 없음) | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3430 | 게임 고리 | 판 끄는 중 · 포커스·키 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3431 | 게임 고리 | 판 끄는 중 · 페이지 build 수 | BlocksPageState/GameScaffold | OK | blocks_audit_page_test "끌던 중 멈춤"(Navigator가 시트를 열 때 끌기 취소) |
| M2-3432 | 입력 | 왼쪽 버튼 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3433 | 입력 | 왼쪽 버튼 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3434 | 입력 | 왼쪽 버튼 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3435 | 입력 | 왼쪽 버튼 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3436 | 입력 | 왼쪽 버튼 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3437 | 입력 | 돌리기 버튼 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3438 | 입력 | 돌리기 버튼 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3439 | 입력 | 돌리기 버튼 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3440 | 입력 | 돌리기 버튼 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3441 | 입력 | 돌리기 버튼 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3442 | 입력 | 오른쪽 버튼 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3443 | 입력 | 오른쪽 버튼 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3444 | 입력 | 오른쪽 버튼 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3445 | 입력 | 오른쪽 버튼 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3446 | 입력 | 오른쪽 버튼 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3447 | 입력 | 내리기 버튼 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3448 | 입력 | 내리기 버튼 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3449 | 입력 | 내리기 버튼 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3450 | 입력 | 내리기 버튼 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3451 | 입력 | 내리기 버튼 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3452 | 입력 | 떨어뜨리기 버튼 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3453 | 입력 | 떨어뜨리기 버튼 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3454 | 입력 | 떨어뜨리기 버튼 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3455 | 입력 | 떨어뜨리기 버튼 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3456 | 입력 | 떨어뜨리기 버튼 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3457 | 입력 | 판 탭 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3458 | 입력 | 판 탭 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3459 | 입력 | 판 탭 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3460 | 입력 | 판 탭 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3461 | 입력 | 판 탭 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3462 | 입력 | 판 가로 끌기 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3463 | 입력 | 판 가로 끌기 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3464 | 입력 | 판 가로 끌기 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3465 | 입력 | 판 가로 끌기 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3466 | 입력 | 판 가로 끌기 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3467 | 입력 | 판 아래 튕기기 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3468 | 입력 | 판 아래 튕기기 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3469 | 입력 | 판 아래 튕기기 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3470 | 입력 | 판 아래 튕기기 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3471 | 입력 | 판 아래 튕기기 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3472 | 입력 | ← → · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3473 | 입력 | ← → · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3474 | 입력 | ← → · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3475 | 입력 | ← → · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3476 | 입력 | ← → · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3477 | 입력 | ↑ / X · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3478 | 입력 | ↑ / X · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3479 | 입력 | ↑ / X · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3480 | 입력 | ↑ / X · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3481 | 입력 | ↑ / X · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3482 | 입력 | ↓ · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3483 | 입력 | ↓ · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3484 | 입력 | ↓ · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3485 | 입력 | ↓ · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3486 | 입력 | ↓ · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3487 | 입력 | Space · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3488 | 입력 | Space · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3489 | 입력 | Space · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3490 | 입력 | Space · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3491 | 입력 | Space · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3492 | 입력 | Esc / P · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3493 | 입력 | Esc / P · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3494 | 입력 | Esc / P · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3495 | 입력 | Esc / P · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3496 | 입력 | Esc / P · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3497 | 입력 | 화면 읽기 두 번 탭 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3498 | 입력 | 화면 읽기 두 번 탭 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3499 | 입력 | 화면 읽기 두 번 탭 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3500 | 입력 | 화면 읽기 두 번 탭 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3501 | 입력 | 화면 읽기 두 번 탭 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3502 | 입력 | 두 손가락 같은 버튼 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3503 | 입력 | 두 손가락 같은 버튼 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3504 | 입력 | 두 손가락 같은 버튼 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3505 | 입력 | 두 손가락 같은 버튼 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3506 | 입력 | 두 손가락 같은 버튼 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3507 | 입력 | 버튼 줄에서 끌기 · 달리는 중 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3508 | 입력 | 버튼 줄에서 끌기 · 멈춤(시트) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3509 | 입력 | 버튼 줄에서 끌기 · 끝난 판 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3510 | 입력 | 버튼 줄에서 끌기 · 키·누름 반복 | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3511 | 입력 | 버튼 줄에서 끌기 · 저장 대기(뒤로) | BlocksPageState._press/act/_onKey/_pan* | OK | blocks_page_test·blocks_audit_page_test(입력·제스처·키 테스트) + 코드 읽기(모두 act()/_canPlay 한 문으로 들어감) |
| M2-3512 | 크기 | 393×852 × 글자 1.0 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3513 | 크기 | 393×852 × 글자 1.0 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3514 | 크기 | 393×852 × 글자 1.0 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3515 | 크기 | 393×852 × 글자 1.0 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3516 | 크기 | 393×852 × 글자 1.0 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3517 | 크기 | 393×852 × 글자 1.0 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3518 | 크기 | 393×852 × 글자 1.0 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3519 | 크기 | 393×852 × 글자 1.0 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3520 | 크기 | 393×852 × 글자 1.3 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3521 | 크기 | 393×852 × 글자 1.3 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3522 | 크기 | 393×852 × 글자 1.3 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3523 | 크기 | 393×852 × 글자 1.3 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3524 | 크기 | 393×852 × 글자 1.3 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3525 | 크기 | 393×852 × 글자 1.3 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3526 | 크기 | 393×852 × 글자 1.3 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3527 | 크기 | 393×852 × 글자 1.3 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3528 | 크기 | 393×852 × 글자 2.0 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3529 | 크기 | 393×852 × 글자 2.0 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3530 | 크기 | 393×852 × 글자 2.0 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3531 | 크기 | 393×852 × 글자 2.0 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3532 | 크기 | 393×852 × 글자 2.0 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3533 | 크기 | 393×852 × 글자 2.0 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3534 | 크기 | 393×852 × 글자 2.0 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3535 | 크기 | 393×852 × 글자 2.0 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3536 | 크기 | 375×667 × 글자 1.0 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3537 | 크기 | 375×667 × 글자 1.0 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3538 | 크기 | 375×667 × 글자 1.0 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3539 | 크기 | 375×667 × 글자 1.0 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3540 | 크기 | 375×667 × 글자 1.0 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3541 | 크기 | 375×667 × 글자 1.0 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3542 | 크기 | 375×667 × 글자 1.0 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3543 | 크기 | 375×667 × 글자 1.0 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3544 | 크기 | 375×667 × 글자 1.3 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3545 | 크기 | 375×667 × 글자 1.3 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3546 | 크기 | 375×667 × 글자 1.3 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3547 | 크기 | 375×667 × 글자 1.3 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3548 | 크기 | 375×667 × 글자 1.3 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3549 | 크기 | 375×667 × 글자 1.3 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3550 | 크기 | 375×667 × 글자 1.3 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3551 | 크기 | 375×667 × 글자 1.3 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3552 | 크기 | 375×667 × 글자 2.0 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3553 | 크기 | 375×667 × 글자 2.0 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3554 | 크기 | 375×667 × 글자 2.0 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3555 | 크기 | 375×667 × 글자 2.0 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3556 | 크기 | 375×667 × 글자 2.0 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3557 | 크기 | 375×667 × 글자 2.0 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3558 | 크기 | 375×667 × 글자 2.0 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3559 | 크기 | 375×667 × 글자 2.0 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3560 | 크기 | 320×568 × 글자 1.0 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3561 | 크기 | 320×568 × 글자 1.0 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3562 | 크기 | 320×568 × 글자 1.0 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3563 | 크기 | 320×568 × 글자 1.0 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3564 | 크기 | 320×568 × 글자 1.0 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3565 | 크기 | 320×568 × 글자 1.0 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3566 | 크기 | 320×568 × 글자 1.0 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3567 | 크기 | 320×568 × 글자 1.0 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3568 | 크기 | 320×568 × 글자 1.3 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3569 | 크기 | 320×568 × 글자 1.3 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3570 | 크기 | 320×568 × 글자 1.3 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3571 | 크기 | 320×568 × 글자 1.3 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3572 | 크기 | 320×568 × 글자 1.3 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3573 | 크기 | 320×568 × 글자 1.3 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3574 | 크기 | 320×568 × 글자 1.3 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3575 | 크기 | 320×568 × 글자 1.3 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3576 | 크기 | 320×568 × 글자 2.0 × ko → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3577 | 크기 | 320×568 × 글자 2.0 × ko → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3578 | 크기 | 320×568 × 글자 2.0 × ko → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3579 | 크기 | 320×568 × 글자 2.0 × ko → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3580 | 크기 | 320×568 × 글자 2.0 × en → 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3581 | 크기 | 320×568 × 글자 2.0 × en → 판 9:16 비율·칸 ≥ 8 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3582 | 크기 | 320×568 × 글자 2.0 × en → 버튼이 화면 안 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3583 | 크기 | 320×568 × 글자 2.0 × en → 04 시트 넘침 없음 | BlocksPageState._layout | OK | blocks_page_test 크기·글자·언어 매트릭스 |
| M2-3584 | 성능 | 엔진 tick + 그리기 읽기 10만 프레임: 프레임당 < 0.5ms | BlocksEngine | OK | blocks_audit_test 성능 |
| M2-3585 | 성능 | 떨어지기만 할 때 페이지 build 없음 | BlocksPageState | OK | blocks_page_test build 횟수 |
| M2-3586 | 성능 | 누르고 있기 반복 중 build 없음 | BlocksPageState | OK | blocks_audit_page_test |
| M2-3587 | 성능 | 판은 CustomPainter(repaint: Listenable) 하나, 칸 위젯 없음 | BlocksBoardPainter | OK | 코드 읽기 |
| M2-3588 | 성능 | RepaintBoundary 3곳(판·옆 칸·버튼 줄) | BlocksPageState._layout | OK | 코드 읽기 |
| M2-3589 | 성능 | shouldRepaint는 engine·cell 바뀔 때만 | BlocksBoardPainter | OK | 코드 읽기 |
| M2-3590 | 성능 | Paint 객체를 static으로 재사용 | BlocksBoardPainter | OK | 코드 읽기 |
| M2-3591 | 성능 | _PiecePainter가 그릴 때마다 Paint 하나 만듦 | _PiecePainter | NOTE | 다음 조각이 바뀔 때만 그려 무시할 만함 |
| M2-3592 | 성능 | Timer 없음(반복도 Ticker 안에서) | AutoRepeat | OK | 코드 읽기 + 테스트 끝 Timer 검사 |
| M2-3593 | 성능 | 긴 멈칫(dt 큰 프레임) → 엔진 250ms로 자름, 반복 5번 상한 | BlocksEngine.tick/AutoRepeat | OK | blocks_engine_test·blocks_audit_test |
| M2-3594 | 게임 고리 | dispose 순서: Ticker → 시계 → 신호 | BlocksPageState.dispose | OK | 코드 읽기 + unmount 테스트 |
| M2-3595 | 게임 고리 | 결과 카드를 Ticker 콜백 안에서 열지 않음(post-frame) | BlocksPageState._process | OK | 코드 읽기 |
| M2-3596 | 게임 고리 | 같은 프레임 떨어뜨리기 두 번 → 결과 카드 한 번 | BlocksPageState._finishing | OK | blocks_audit_page_test 연타 |
| M2-3597 | 게임 고리 | 저장 순서: 놓일 때 저장 → 끝의 delete가 뒤(shared_preferences 캐시는 부른 순서대로 바뀜) | SaveStore | OK | blocks_audit_page_test SlowStorage(값은 바로, Future는 늦게) |
| M2-3598 | 게임 고리 | 뒤로 저장 대기 중 Ticker는 돌지만 아무것도 안 함(계획 A-5) | BlocksPageState._onTick | NOTE | 저장이 끝날 때까지 빈 프레임 요청. 의도된 설계 |
| M2-3599 | 게임 고리 | Navigator가 시트를 열면 누르던 손가락·끌기가 취소됨 | _ControlButton/_pan* | NOTE | 멈춤 뒤 반복·끌기가 이어지지 않는 쪽으로 안전 |
| M2-3600 | 규칙 | i3(3칸 막대)는 나온 줄(0행)에서 돌릴 수 없음: 세로가 판 위(-1행)로 나가고 차기 표에 아래 차기가 없음 | BlocksEngine.rotate | FIXED | 벽 차기 끝에 아래로 1 `(0,1)` 추가(계획 B-2 갱신). blocks_engine_test "나온 자리에서 바로 돌린다: 빈 판에서 모든 조각" 외 4개, 기준 엔진 같은 규칙 |
| M2-3601 | 규칙 | 놓임 지연 15번 다 쓴 뒤 공중에서도 누적 유지(계획은 "공중이면 0") | BlocksEngine.tick | NOTE | 무한 끌기 막기(계획 D 메모). 기준 엔진에 같은 규칙 넣어 대조 |
| M2-3602 | 규칙 | 위로 차기는 15번 뒤 막힘, 공중 위로 차기도 1번으로 셈 | BlocksEngine.rotate | NOTE | 계획 D "위로 차기로 무한히 오르기 불가"의 구현. 기준 엔진 같은 규칙 |
| M2-3603 | 규칙 | 점수 표(100/300/500/800 × 단계, 내리기 1·떨어뜨리기 2) | lineScores | NOTE | 장르 공통 규칙(상표·외관 아님). 이름·모양·색·판 크기는 독자 |
| M2-3604 | 상표 | "테트리스"·tetris·tetromino 글자 없음(코드·글·문서 diff) | 전체 | OK | git diff grep |
| M2-3605 | 상표 | 그림자 조각(떨어질 자리 미리 보기) 없음 | BlocksBoardPainter | OK | 코드 읽기 |
| M2-3606 | 상표 | 보관(hold) 기능 없음 | BlocksEngine | OK | 코드 읽기 |
| M2-3607 | 상표 | 한 색(먹색) 조각 + 쌓인 칸 회색, 조각별 색 없음 | BlocksBoardPainter | OK | 코드 읽기 + 화면 렌더 확인 |
| M2-3608 | 상표 | 판 9×16(10×20 아님), 숨은 줄 없음 | BlocksEngine | OK | blocks_engine_test |
| M2-3609 | 디자인 | 판 270×480, x 16, 위 막대 아래 20, 바탕 surface 모서리 8 | BlocksPageState._layout | OK | 393×852 렌더(Inter 글꼴 실어 PNG)와 Figma 11 비교 |
| M2-3610 | 디자인 | 칸 26×26(안쪽 2), 모서리 3, 쌓인 칸 #C8C8C8, 조각 ink | BlocksBoardPainter | OK | 렌더 비교 |
| M2-3611 | 디자인 | 옆 칸: 다음 12 sub, 상자 75×75/75×60, 점수·줄·단계 12/20 Bold tnum | BlocksSidePanel | OK | 렌더 비교 |
| M2-3612 | 디자인 | 버튼 지름 60, 판 아래 48, 글자 11 sub, 떨어뜨리기 아이콘(꺾쇠+밑줄) | BlocksControls | OK | 렌더 비교 |
| M2-3613 | 디자인 | 안내 "판을 밀거나 눌러도 움직여요" 아래쪽 | GameScaffold.hint | OK | 렌더 비교 |
| M2-3614 | 디자인 | 정보 줄(시간) 없음, 빈칸 20 | GameScaffold.showInfo | OK | game_scaffold_test·blocks_page_test |
| M2-3615 | 디자인 | Figma 11 둘째 미리보기 4칸 일자 → 우리 9종 조각 | NextPreview | NOTE | 계획 A-3 의도된 차이 |
| M2-3616 | 디자인 | Figma 11 "줄 18 · 단계 3" 예시 → 공식으로는 단계 2 | BlocksEngine.level | NOTE | Figma 숫자는 예시. 계획 공식(1+줄÷10) 유지 |
| M2-3617 | 디자인 | 16 결과 카드: 제목·"점수"·큰 숫자·"최고 점수 · 줄"·다시 하기/목록으로 | finishGame | OK | blocks_page_test·result_dialog_test |
| M2-3618 | 디자인 | 16: 동점이면 최고 기록 알약 없음 | ResultCard | OK | blocks_page_test 동점 |
| M2-3619 | 디자인 | 색은 GameColors 이름만(Color(0x 없음) | lib/src/games/blocks | OK | source_rules_test |
| M2-3620 | l10n | 새 키 14개 en/ko 모두, 자리표시자 같음 | app_*.arb | OK | l10n_test + flutter gen-l10n diff 없음 |
| M2-3621 | l10n | resultGameOver ko "게임이 끝났어요" | app_ko.arb | OK | blocks_page_test |
| M2-3622 | l10n | 숫자 쉼표 locale별(NumberFormat) | formatNumber | OK | blocks_page_test·format_test |
| M2-3623 | l10n | 영어 버튼 글자 짧음(Down/Drop), FittedBox로 넘침 없음 | BlocksControls | OK | 크기 매트릭스 en |
| M2-3624 | 접근성 | 버튼 5개 라벨·onTap 시맨틱 | _ControlButton | OK | blocks_page_test 화면 읽기 |
| M2-3625 | 접근성 | 판 라벨 "블록 판" | BlocksPageState._layout | OK | blocks_page_test |
| M2-3626 | 접근성 | 옆 칸 "점수, 1,240" 한 번에 읽힘(container label) | BlocksSidePanel | OK | blocks_page_test |
| M2-3627 | 접근성 | 320 폭에서도 버튼 지름 ≥ 51(터치 ≥ 44) | BlocksPageState._layout | OK | 계산 (320-64)/5 + 매트릭스 |
| M2-3628 | 접근성 | 꺼진 버튼(끝난 판) enabled=false, 누름 표시·실행 없음 | _ControlButton | OK | blocks_audit_page_test BlocksControls |
| M2-3629 | 접근성 | 움직임·돌리기 진동 없음(너무 잦음), 놓기·줄·끝만 | GameFeedback | OK | 코드 읽기(계획 B-8) |
| M2-3630 | 입력 | 데스크톱: Tab으로 위 막대 버튼에 포커스를 두면 Space가 그 버튼을 누름 | GameScaffold/_onKey | NOTE | 코드 읽기(실행 안 함): 위 막대 IconButton은 판 Focus의 자식이 아니라 키가 그쪽으로 감. 휴대폰 앱에서는 해당 없음 |
| M2-3631 | 입력 | 키 반복: Space·↑ 무시, ←→↓ 반복 | BlocksPageState._onKey | OK | blocks_audit_page_test 키 반복 |
| M2-3632 | 입력 | P로 멈췄다 계속하면 포커스가 판으로 돌아옴, 시트 위 P는 겹치지 않음 | Focus(autofocus) | OK | blocks_audit_page_test |
| M2-3633 | 보안 | 네트워크·파일·dart:io 사용 없음 | lib/src/games/blocks | OK | source_rules_test + grep |
| M2-3634 | 보안 | 저장 JSON 모든 형 검사 try 안, 손상 → 키 삭제 후 새 판 | BlocksEngine.fromJson/BlocksPage | OK | blocks_page_test 손상 저장 + 퍼징 |
| M2-3635 | 보안 | 저장 크기 상한(256KB)과 거리 큼(< 1KB) | SaveStore | OK | blocks_audit_test |
| M2-3636 | 개인정보 | 수집·기록하는 개인 정보 없음, 로그에 사용자 값 없음 | BlocksPage | OK | 코드 읽기 |
| M2-3637 | MIE 원칙 | 광고·가입·데이터 수집 없음 | 전체 | OK | 코드 읽기 + pubspec 새 패키지 없음 |
| M2-3638 | 빌드 | blocks_pieces/engine/input에 flutter import 없음 | source_rules_test | OK | flutter test |
| M2-3639 | 빌드 | package:flutter/material.dart 없음(material_ui) | lib | OK | source_rules_test |
| M2-3640 | 빌드 | flutter gen-l10n 후 diff 없음 | l10n | OK | 실행 |
| M2-3641 | 빌드 | dart format 0 changed | lib test integration_test | OK | 실행 |
| M2-3642 | 빌드 | flutter analyze No issues | 전체 | OK | 실행 |
| M2-3643 | 빌드 | flutter test 전부 통과 | 전체 | OK | 실행 |
| M2-3644 | 빌드 | 통합 테스트 3개(xvfb Linux) 통과 | integration_test | OK | 실행 |
| M2-3645 | 빌드 | GitHub Actions 결제 문제로 CI 안 돎 | ci | NOTE | M0부터 같은 상황. 로컬 관문으로 대신 |
| M2-3646 | 테스트 품질 | pumpAndSettle은 시트가 Ticker를 멈춘 뒤에만 | blocks_page_test | OK | 코드 읽기(계획 A-4) |
| M2-3647 | 테스트 품질 | 테스트마다 unmount로 Ticker·시계 정리 | blocks_*_test | OK | 코드 읽기 |
| M2-3648 | 테스트 품질 | Random(seed) 주입으로 재현 가능 | BlocksPage.random | OK | 코드 읽기 |
| M2-3649 | 테스트 품질 | 기존 테스트를 약하게 하거나 건너뛰지 않음 | test | OK | diff 확인 |
