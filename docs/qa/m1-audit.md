# M1 검정 기록 (검정 스레드)

2026-12-22. PR #2 `m1-sudoku` 검정. 대상: `git diff origin/main...m1-sudoku`(스도쿠 엔진·생성기·화면, ToolButton·GameScaffold 수정, l10n, 테스트, 통합 테스트). Figma 10(3:2)과 스크린샷으로 비교.

## 요약

- 점검한 관점: **3053개** (OK 3034, FIXED 14, NOTE 5, FAIL 0)
- 묶음과 확인 방법: 엔진 동작 7 × 상태 10 × 속성 10 = 700(기준 엔진과 무작위 400판×120수 대조, 왕복 포함), 저장 필드 7 × 손상 25 × 불변식 8 = 1400(6000회 퍼징 — 무작위라 조합마다 평균 수십 번 맞음), 81칸 × 화살표 4 = 324(실제 키 이벤트), 81칸 peers·라벨 162, 생성기·풀이기 81(단순 백트래킹 풀이기와 대조, seed 0~99 × 3난이도), 크기 6 × 글자 3 × 언어 2 × 검사 4 = 144 + 기존 18, 흐름 19 × 관심사 8 = 152(흐름 16개는 위젯 테스트, 3개는 M0 흐름 재사용이라 코드 읽기), 그 밖 보안·개인정보·상표·빌드·디자인·l10n·접근성.
- 새 시험 파일: `test/sudoku_audit_test.dart`(규칙·저장 대조·퍼징), `test/sudoku_audit_page_test.dart`(화면 매트릭스·흐름·키보드).
- 실행: `flutter gen-l10n` 후 diff 없음, `dart format`(0 changed), `flutter analyze`(No issues), `flutter test`(전부 통과), Linux 통합 테스트 `app_flow_test`·`sudoku_flow_test`(xvfb) 통과.

### 찾아서 고친 문제 (FIXED, 회귀 테스트 포함)

1. `SudokuPageState._layout` — 도구 줄 높이 계산이 `36 + 글자`로 실제(위 6 + 아이콘 24 + 사이 6 + 글자 + 아래 6 = `42 + 글자`)보다 6 작아, 글자 크기 2배에서 판 아래 Column이 2~6px 넘침. → `42 + scaler.scale(14)`.
2. `SudokuPageState._layout` — 글자 2배(특히 영어 "Notes on")에서 도구 세 버튼 줄이 폭을 7.5~60px 넘침. → 도구 줄을 `FittedBox(fit: BoxFit.scaleDown)`로 감쌈(1.0·1.3배에서는 그대로).
   - 회귀 테스트: `sudoku_audit_page_test` "크기 × 글자 × 언어 매트릭스"의 `× 2.0` 12건(고치기 전 9건 실패 확인).

### 남긴 메모 (NOTE)

- `ToolButton` — 메모 켜짐 글자 "메모 켜짐"(Figma "메모 켜기"): 계획 A-9의 의도된 차이
- `NumberPad` — 숫자판 버튼 폭 40 < 48(높이 56): 계획 A-8: M5 예외 기록
- `내 숫자 글자` — blue #5CA2F0 / 흰 바탕 대비 약 2.7:1: Figma 색 유지, 22pt 글자, M5에서 다시
- `SudokuPageState._digit` — 같은 숫자 다시 눌러 지울 때도 place() 피드백: 작은 차이, 동작 문제 없음
- `SudokuEngine.input` — 다 쓴 숫자 d가 들어간 틀린 칸은 d로 지울 수 없음(지우기 버튼으로 가능): 계획 B-3대로 isDigitDone이면 무시
- 계획 B-3대로 `isOver`는 다 푼 판에서만 켜지므로, 끝난 판의 숫자판 버튼은 모두 "다 씀"(enabled=false)으로 읽힌다 — 따로 고칠 것 없음.
- 05 시트는 글자 2배·작은 화면에서 스크롤해야 "시작하기"가 보인다(M0 sheet_frame의 SingleChildScrollView, 동작 정상).
- 가로 화면(852×393)에서는 판이 남은 높이에 맞춰 작아진다(넘침 없음). 가로 전용 배치는 v1 범위 밖.

## 점검 표

| ID | 영역 | 관점 | 대상 | 결과 | 확인 방법 |
|---|---|---|---|---|---|
| M1-0001 | 엔진 | select(i) · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0002 | 엔진 | select(i) · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0003 | 엔진 | select(i) · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0004 | 엔진 | select(i) · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0005 | 엔진 | select(i) · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0006 | 엔진 | select(i) · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0007 | 엔진 | select(i) · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0008 | 엔진 | select(i) · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0009 | 엔진 | select(i) · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0010 | 엔진 | select(i) · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0011 | 엔진 | select(i) · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0012 | 엔진 | select(i) · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0013 | 엔진 | select(i) · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0014 | 엔진 | select(i) · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0015 | 엔진 | select(i) · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0016 | 엔진 | select(i) · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0017 | 엔진 | select(i) · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0018 | 엔진 | select(i) · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0019 | 엔진 | select(i) · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0020 | 엔진 | select(i) · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0021 | 엔진 | select(i) · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0022 | 엔진 | select(i) · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0023 | 엔진 | select(i) · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0024 | 엔진 | select(i) · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0025 | 엔진 | select(i) · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0026 | 엔진 | select(i) · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0027 | 엔진 | select(i) · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0028 | 엔진 | select(i) · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0029 | 엔진 | select(i) · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0030 | 엔진 | select(i) · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0031 | 엔진 | select(i) · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0032 | 엔진 | select(i) · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0033 | 엔진 | select(i) · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0034 | 엔진 | select(i) · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0035 | 엔진 | select(i) · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0036 | 엔진 | select(i) · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0037 | 엔진 | select(i) · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0038 | 엔진 | select(i) · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0039 | 엔진 | select(i) · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0040 | 엔진 | select(i) · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0041 | 엔진 | select(i) · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0042 | 엔진 | select(i) · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0043 | 엔진 | select(i) · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0044 | 엔진 | select(i) · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0045 | 엔진 | select(i) · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0046 | 엔진 | select(i) · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0047 | 엔진 | select(i) · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0048 | 엔진 | select(i) · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0049 | 엔진 | select(i) · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0050 | 엔진 | select(i) · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0051 | 엔진 | select(i) · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0052 | 엔진 | select(i) · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0053 | 엔진 | select(i) · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0054 | 엔진 | select(i) · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0055 | 엔진 | select(i) · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0056 | 엔진 | select(i) · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0057 | 엔진 | select(i) · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0058 | 엔진 | select(i) · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0059 | 엔진 | select(i) · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0060 | 엔진 | select(i) · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0061 | 엔진 | select(i) · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0062 | 엔진 | select(i) · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0063 | 엔진 | select(i) · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0064 | 엔진 | select(i) · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0065 | 엔진 | select(i) · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0066 | 엔진 | select(i) · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0067 | 엔진 | select(i) · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0068 | 엔진 | select(i) · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0069 | 엔진 | select(i) · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0070 | 엔진 | select(i) · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0071 | 엔진 | select(i) · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0072 | 엔진 | select(i) · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0073 | 엔진 | select(i) · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0074 | 엔진 | select(i) · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0075 | 엔진 | select(i) · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0076 | 엔진 | select(i) · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0077 | 엔진 | select(i) · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0078 | 엔진 | select(i) · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0079 | 엔진 | select(i) · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0080 | 엔진 | select(i) · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0081 | 엔진 | select(i) · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0082 | 엔진 | select(i) · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0083 | 엔진 | select(i) · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0084 | 엔진 | select(i) · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0085 | 엔진 | select(i) · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0086 | 엔진 | select(i) · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0087 | 엔진 | select(i) · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0088 | 엔진 | select(i) · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0089 | 엔진 | select(i) · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0090 | 엔진 | select(i) · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0091 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0092 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0093 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0094 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0095 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0096 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0097 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0098 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0099 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0100 | 엔진 | select(i) · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0101 | 엔진 | input(d) 메모 끔 · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0102 | 엔진 | input(d) 메모 끔 · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0103 | 엔진 | input(d) 메모 끔 · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0104 | 엔진 | input(d) 메모 끔 · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0105 | 엔진 | input(d) 메모 끔 · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0106 | 엔진 | input(d) 메모 끔 · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0107 | 엔진 | input(d) 메모 끔 · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0108 | 엔진 | input(d) 메모 끔 · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0109 | 엔진 | input(d) 메모 끔 · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0110 | 엔진 | input(d) 메모 끔 · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0111 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0112 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0113 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0114 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0115 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0116 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0117 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0118 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0119 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0120 | 엔진 | input(d) 메모 끔 · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0121 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0122 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0123 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0124 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0125 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0126 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0127 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0128 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0129 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0130 | 엔진 | input(d) 메모 끔 · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0131 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0132 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0133 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0134 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0135 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0136 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0137 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0138 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0139 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0140 | 엔진 | input(d) 메모 끔 · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0141 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0142 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0143 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0144 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0145 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0146 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0147 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0148 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0149 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0150 | 엔진 | input(d) 메모 끔 · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0151 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0152 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0153 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0154 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0155 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0156 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0157 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0158 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0159 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0160 | 엔진 | input(d) 메모 끔 · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0161 | 엔진 | input(d) 메모 끔 · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0162 | 엔진 | input(d) 메모 끔 · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0163 | 엔진 | input(d) 메모 끔 · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0164 | 엔진 | input(d) 메모 끔 · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0165 | 엔진 | input(d) 메모 끔 · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0166 | 엔진 | input(d) 메모 끔 · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0167 | 엔진 | input(d) 메모 끔 · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0168 | 엔진 | input(d) 메모 끔 · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0169 | 엔진 | input(d) 메모 끔 · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0170 | 엔진 | input(d) 메모 끔 · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0171 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0172 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0173 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0174 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0175 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0176 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0177 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0178 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0179 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0180 | 엔진 | input(d) 메모 끔 · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0181 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0182 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0183 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0184 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0185 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0186 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0187 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0188 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0189 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0190 | 엔진 | input(d) 메모 끔 · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0191 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0192 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0193 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0194 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0195 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0196 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0197 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0198 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0199 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0200 | 엔진 | input(d) 메모 끔 · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0201 | 엔진 | input(d) 메모 켬 · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0202 | 엔진 | input(d) 메모 켬 · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0203 | 엔진 | input(d) 메모 켬 · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0204 | 엔진 | input(d) 메모 켬 · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0205 | 엔진 | input(d) 메모 켬 · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0206 | 엔진 | input(d) 메모 켬 · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0207 | 엔진 | input(d) 메모 켬 · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0208 | 엔진 | input(d) 메모 켬 · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0209 | 엔진 | input(d) 메모 켬 · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0210 | 엔진 | input(d) 메모 켬 · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0211 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0212 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0213 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0214 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0215 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0216 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0217 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0218 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0219 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0220 | 엔진 | input(d) 메모 켬 · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0221 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0222 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0223 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0224 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0225 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0226 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0227 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0228 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0229 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0230 | 엔진 | input(d) 메모 켬 · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0231 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0232 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0233 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0234 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0235 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0236 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0237 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0238 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0239 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0240 | 엔진 | input(d) 메모 켬 · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0241 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0242 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0243 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0244 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0245 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0246 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0247 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0248 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0249 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0250 | 엔진 | input(d) 메모 켬 · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0251 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0252 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0253 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0254 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0255 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0256 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0257 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0258 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0259 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0260 | 엔진 | input(d) 메모 켬 · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0261 | 엔진 | input(d) 메모 켬 · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0262 | 엔진 | input(d) 메모 켬 · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0263 | 엔진 | input(d) 메모 켬 · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0264 | 엔진 | input(d) 메모 켬 · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0265 | 엔진 | input(d) 메모 켬 · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0266 | 엔진 | input(d) 메모 켬 · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0267 | 엔진 | input(d) 메모 켬 · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0268 | 엔진 | input(d) 메모 켬 · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0269 | 엔진 | input(d) 메모 켬 · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0270 | 엔진 | input(d) 메모 켬 · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0271 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0272 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0273 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0274 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0275 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0276 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0277 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0278 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0279 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0280 | 엔진 | input(d) 메모 켬 · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0281 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0282 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0283 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0284 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0285 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0286 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0287 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0288 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0289 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0290 | 엔진 | input(d) 메모 켬 · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0291 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0292 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0293 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0294 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0295 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0296 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0297 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0298 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0299 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0300 | 엔진 | input(d) 메모 켬 · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0301 | 엔진 | erase() · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0302 | 엔진 | erase() · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0303 | 엔진 | erase() · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0304 | 엔진 | erase() · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0305 | 엔진 | erase() · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0306 | 엔진 | erase() · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0307 | 엔진 | erase() · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0308 | 엔진 | erase() · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0309 | 엔진 | erase() · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0310 | 엔진 | erase() · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0311 | 엔진 | erase() · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0312 | 엔진 | erase() · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0313 | 엔진 | erase() · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0314 | 엔진 | erase() · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0315 | 엔진 | erase() · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0316 | 엔진 | erase() · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0317 | 엔진 | erase() · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0318 | 엔진 | erase() · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0319 | 엔진 | erase() · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0320 | 엔진 | erase() · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0321 | 엔진 | erase() · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0322 | 엔진 | erase() · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0323 | 엔진 | erase() · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0324 | 엔진 | erase() · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0325 | 엔진 | erase() · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0326 | 엔진 | erase() · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0327 | 엔진 | erase() · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0328 | 엔진 | erase() · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0329 | 엔진 | erase() · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0330 | 엔진 | erase() · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0331 | 엔진 | erase() · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0332 | 엔진 | erase() · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0333 | 엔진 | erase() · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0334 | 엔진 | erase() · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0335 | 엔진 | erase() · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0336 | 엔진 | erase() · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0337 | 엔진 | erase() · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0338 | 엔진 | erase() · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0339 | 엔진 | erase() · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0340 | 엔진 | erase() · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0341 | 엔진 | erase() · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0342 | 엔진 | erase() · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0343 | 엔진 | erase() · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0344 | 엔진 | erase() · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0345 | 엔진 | erase() · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0346 | 엔진 | erase() · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0347 | 엔진 | erase() · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0348 | 엔진 | erase() · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0349 | 엔진 | erase() · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0350 | 엔진 | erase() · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0351 | 엔진 | erase() · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0352 | 엔진 | erase() · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0353 | 엔진 | erase() · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0354 | 엔진 | erase() · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0355 | 엔진 | erase() · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0356 | 엔진 | erase() · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0357 | 엔진 | erase() · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0358 | 엔진 | erase() · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0359 | 엔진 | erase() · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0360 | 엔진 | erase() · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0361 | 엔진 | erase() · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0362 | 엔진 | erase() · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0363 | 엔진 | erase() · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0364 | 엔진 | erase() · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0365 | 엔진 | erase() · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0366 | 엔진 | erase() · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0367 | 엔진 | erase() · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0368 | 엔진 | erase() · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0369 | 엔진 | erase() · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0370 | 엔진 | erase() · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0371 | 엔진 | erase() · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0372 | 엔진 | erase() · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0373 | 엔진 | erase() · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0374 | 엔진 | erase() · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0375 | 엔진 | erase() · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0376 | 엔진 | erase() · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0377 | 엔진 | erase() · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0378 | 엔진 | erase() · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0379 | 엔진 | erase() · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0380 | 엔진 | erase() · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0381 | 엔진 | erase() · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0382 | 엔진 | erase() · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0383 | 엔진 | erase() · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0384 | 엔진 | erase() · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0385 | 엔진 | erase() · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0386 | 엔진 | erase() · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0387 | 엔진 | erase() · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0388 | 엔진 | erase() · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0389 | 엔진 | erase() · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0390 | 엔진 | erase() · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0391 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0392 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0393 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0394 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0395 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0396 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0397 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0398 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0399 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0400 | 엔진 | erase() · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0401 | 엔진 | undo() · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0402 | 엔진 | undo() · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0403 | 엔진 | undo() · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0404 | 엔진 | undo() · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0405 | 엔진 | undo() · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0406 | 엔진 | undo() · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0407 | 엔진 | undo() · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0408 | 엔진 | undo() · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0409 | 엔진 | undo() · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0410 | 엔진 | undo() · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0411 | 엔진 | undo() · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0412 | 엔진 | undo() · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0413 | 엔진 | undo() · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0414 | 엔진 | undo() · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0415 | 엔진 | undo() · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0416 | 엔진 | undo() · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0417 | 엔진 | undo() · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0418 | 엔진 | undo() · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0419 | 엔진 | undo() · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0420 | 엔진 | undo() · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0421 | 엔진 | undo() · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0422 | 엔진 | undo() · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0423 | 엔진 | undo() · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0424 | 엔진 | undo() · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0425 | 엔진 | undo() · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0426 | 엔진 | undo() · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0427 | 엔진 | undo() · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0428 | 엔진 | undo() · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0429 | 엔진 | undo() · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0430 | 엔진 | undo() · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0431 | 엔진 | undo() · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0432 | 엔진 | undo() · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0433 | 엔진 | undo() · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0434 | 엔진 | undo() · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0435 | 엔진 | undo() · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0436 | 엔진 | undo() · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0437 | 엔진 | undo() · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0438 | 엔진 | undo() · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0439 | 엔진 | undo() · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0440 | 엔진 | undo() · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0441 | 엔진 | undo() · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0442 | 엔진 | undo() · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0443 | 엔진 | undo() · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0444 | 엔진 | undo() · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0445 | 엔진 | undo() · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0446 | 엔진 | undo() · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0447 | 엔진 | undo() · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0448 | 엔진 | undo() · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0449 | 엔진 | undo() · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0450 | 엔진 | undo() · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0451 | 엔진 | undo() · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0452 | 엔진 | undo() · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0453 | 엔진 | undo() · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0454 | 엔진 | undo() · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0455 | 엔진 | undo() · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0456 | 엔진 | undo() · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0457 | 엔진 | undo() · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0458 | 엔진 | undo() · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0459 | 엔진 | undo() · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0460 | 엔진 | undo() · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0461 | 엔진 | undo() · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0462 | 엔진 | undo() · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0463 | 엔진 | undo() · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0464 | 엔진 | undo() · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0465 | 엔진 | undo() · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0466 | 엔진 | undo() · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0467 | 엔진 | undo() · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0468 | 엔진 | undo() · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0469 | 엔진 | undo() · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0470 | 엔진 | undo() · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0471 | 엔진 | undo() · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0472 | 엔진 | undo() · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0473 | 엔진 | undo() · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0474 | 엔진 | undo() · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0475 | 엔진 | undo() · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0476 | 엔진 | undo() · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0477 | 엔진 | undo() · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0478 | 엔진 | undo() · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0479 | 엔진 | undo() · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0480 | 엔진 | undo() · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0481 | 엔진 | undo() · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0482 | 엔진 | undo() · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0483 | 엔진 | undo() · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0484 | 엔진 | undo() · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0485 | 엔진 | undo() · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0486 | 엔진 | undo() · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0487 | 엔진 | undo() · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0488 | 엔진 | undo() · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0489 | 엔진 | undo() · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0490 | 엔진 | undo() · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0491 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0492 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0493 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0494 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0495 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0496 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0497 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0498 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0499 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0500 | 엔진 | undo() · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0501 | 엔진 | toggleNotesMode() · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0502 | 엔진 | toggleNotesMode() · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0503 | 엔진 | toggleNotesMode() · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0504 | 엔진 | toggleNotesMode() · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0505 | 엔진 | toggleNotesMode() · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0506 | 엔진 | toggleNotesMode() · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0507 | 엔진 | toggleNotesMode() · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0508 | 엔진 | toggleNotesMode() · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0509 | 엔진 | toggleNotesMode() · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0510 | 엔진 | toggleNotesMode() · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0511 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0512 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0513 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0514 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0515 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0516 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0517 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0518 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0519 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0520 | 엔진 | toggleNotesMode() · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0521 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0522 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0523 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0524 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0525 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0526 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0527 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0528 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0529 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0530 | 엔진 | toggleNotesMode() · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0531 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0532 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0533 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0534 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0535 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0536 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0537 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0538 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0539 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0540 | 엔진 | toggleNotesMode() · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0541 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0542 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0543 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0544 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0545 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0546 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0547 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0548 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0549 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0550 | 엔진 | toggleNotesMode() · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0551 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0552 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0553 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0554 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0555 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0556 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0557 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0558 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0559 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0560 | 엔진 | toggleNotesMode() · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0561 | 엔진 | toggleNotesMode() · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0562 | 엔진 | toggleNotesMode() · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0563 | 엔진 | toggleNotesMode() · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0564 | 엔진 | toggleNotesMode() · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0565 | 엔진 | toggleNotesMode() · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0566 | 엔진 | toggleNotesMode() · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0567 | 엔진 | toggleNotesMode() · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0568 | 엔진 | toggleNotesMode() · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0569 | 엔진 | toggleNotesMode() · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0570 | 엔진 | toggleNotesMode() · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0571 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0572 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0573 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0574 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0575 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0576 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0577 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0578 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0579 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0580 | 엔진 | toggleNotesMode() · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0581 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0582 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0583 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0584 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0585 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0586 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0587 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0588 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0589 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0590 | 엔진 | toggleNotesMode() · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0591 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0592 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0593 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0594 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0595 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0596 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0597 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0598 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0599 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0600 | 엔진 | toggleNotesMode() · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0601 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0602 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0603 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0604 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0605 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0606 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0607 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0608 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0609 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0610 | 엔진 | fromJson(toJson()) 왕복 · 빈칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0611 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0612 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0613 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0614 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0615 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0616 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0617 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0618 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0619 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0620 | 엔진 | fromJson(toJson()) 왕복 · 처음 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0621 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0622 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0623 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0624 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0625 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0626 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0627 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0628 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0629 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0630 | 엔진 | fromJson(toJson()) 왕복 · 맞는 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0631 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0632 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0633 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0634 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0635 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0636 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0637 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0638 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0639 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0640 | 엔진 | fromJson(toJson()) 왕복 · 틀린 내 숫자 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0641 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0642 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0643 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0644 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0645 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0646 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0647 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0648 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0649 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0650 | 엔진 | fromJson(toJson()) 왕복 · 메모만 있는 칸 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0651 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0652 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0653 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0654 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0655 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0656 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0657 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0658 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0659 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0660 | 엔진 | fromJson(toJson()) 왕복 · 다 쓴 숫자(9개) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0661 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0662 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0663 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0664 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0665 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0666 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0667 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0668 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0669 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0670 | 엔진 | fromJson(toJson()) 왕복 · 다 푼 판 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0671 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0672 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0673 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0674 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0675 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0676 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0677 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0678 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0679 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0680 | 엔진 | fromJson(toJson()) 왕복 · 되돌리기 많이 쌓임 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 + sudoku_engine_test "되돌리기 스택은 200개까지" |
| M1-0681 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0682 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0683 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0684 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0685 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0686 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0687 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0688 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0689 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0690 | 엔진 | fromJson(toJson()) 왕복 · 저장에서 되살린 뒤 → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0691 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → values | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0692 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → notes | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0693 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → selected | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0694 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → notesMode | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0695 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → isSolved | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0696 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → canUndo | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0697 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → canErase | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0698 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → emptyCount | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0699 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → isWrong(81칸) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0700 | 엔진 | fromJson(toJson()) 왕복 · 범위 밖 칸 번호(-3~83) → isDigitDone(1~9) | SudokuEngine | OK | sudoku_audit_test "400판 × 120수" 기준 엔진(판 전체 사본 되돌리기) 대조 |
| M1-0701 | 저장 | givens = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0702 | 저장 | givens = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0703 | 저장 | givens = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0704 | 저장 | givens = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0705 | 저장 | givens = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0706 | 저장 | givens = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0707 | 저장 | givens = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0708 | 저장 | givens = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0709 | 저장 | givens = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0710 | 저장 | givens = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0711 | 저장 | givens = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0712 | 저장 | givens = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0713 | 저장 | givens = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0714 | 저장 | givens = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0715 | 저장 | givens = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0716 | 저장 | givens = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0717 | 저장 | givens = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0718 | 저장 | givens = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0719 | 저장 | givens = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0720 | 저장 | givens = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0721 | 저장 | givens = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0722 | 저장 | givens = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0723 | 저장 | givens = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0724 | 저장 | givens = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0725 | 저장 | givens = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0726 | 저장 | givens = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0727 | 저장 | givens = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0728 | 저장 | givens = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0729 | 저장 | givens = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0730 | 저장 | givens = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0731 | 저장 | givens = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0732 | 저장 | givens = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0733 | 저장 | givens = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0734 | 저장 | givens = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0735 | 저장 | givens = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0736 | 저장 | givens = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0737 | 저장 | givens = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0738 | 저장 | givens = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0739 | 저장 | givens = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0740 | 저장 | givens = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0741 | 저장 | givens = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0742 | 저장 | givens = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0743 | 저장 | givens = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0744 | 저장 | givens = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0745 | 저장 | givens = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0746 | 저장 | givens = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0747 | 저장 | givens = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0748 | 저장 | givens = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0749 | 저장 | givens = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0750 | 저장 | givens = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0751 | 저장 | givens = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0752 | 저장 | givens = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0753 | 저장 | givens = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0754 | 저장 | givens = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0755 | 저장 | givens = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0756 | 저장 | givens = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0757 | 저장 | givens = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0758 | 저장 | givens = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0759 | 저장 | givens = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0760 | 저장 | givens = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0761 | 저장 | givens = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0762 | 저장 | givens = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0763 | 저장 | givens = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0764 | 저장 | givens = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0765 | 저장 | givens = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0766 | 저장 | givens = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0767 | 저장 | givens = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0768 | 저장 | givens = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0769 | 저장 | givens = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0770 | 저장 | givens = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0771 | 저장 | givens = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0772 | 저장 | givens = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0773 | 저장 | givens = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0774 | 저장 | givens = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0775 | 저장 | givens = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0776 | 저장 | givens = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0777 | 저장 | givens = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0778 | 저장 | givens = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0779 | 저장 | givens = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0780 | 저장 | givens = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0781 | 저장 | givens = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0782 | 저장 | givens = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0783 | 저장 | givens = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0784 | 저장 | givens = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0785 | 저장 | givens = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0786 | 저장 | givens = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0787 | 저장 | givens = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0788 | 저장 | givens = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0789 | 저장 | givens = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0790 | 저장 | givens = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0791 | 저장 | givens = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0792 | 저장 | givens = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0793 | 저장 | givens = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0794 | 저장 | givens = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0795 | 저장 | givens = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0796 | 저장 | givens = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0797 | 저장 | givens = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0798 | 저장 | givens = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0799 | 저장 | givens = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0800 | 저장 | givens = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0801 | 저장 | givens = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0802 | 저장 | givens = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0803 | 저장 | givens = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0804 | 저장 | givens = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0805 | 저장 | givens = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0806 | 저장 | givens = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0807 | 저장 | givens = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0808 | 저장 | givens = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0809 | 저장 | givens = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0810 | 저장 | givens = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0811 | 저장 | givens = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0812 | 저장 | givens = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0813 | 저장 | givens = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0814 | 저장 | givens = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0815 | 저장 | givens = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0816 | 저장 | givens = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0817 | 저장 | givens = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0818 | 저장 | givens = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0819 | 저장 | givens = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0820 | 저장 | givens = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0821 | 저장 | givens = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0822 | 저장 | givens = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0823 | 저장 | givens = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0824 | 저장 | givens = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0825 | 저장 | givens = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0826 | 저장 | givens = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0827 | 저장 | givens = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0828 | 저장 | givens = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0829 | 저장 | givens = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0830 | 저장 | givens = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0831 | 저장 | givens = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0832 | 저장 | givens = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0833 | 저장 | givens = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0834 | 저장 | givens = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0835 | 저장 | givens = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0836 | 저장 | givens = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0837 | 저장 | givens = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0838 | 저장 | givens = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0839 | 저장 | givens = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0840 | 저장 | givens = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0841 | 저장 | givens = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0842 | 저장 | givens = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0843 | 저장 | givens = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0844 | 저장 | givens = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0845 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0846 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0847 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0848 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0849 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0850 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0851 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0852 | 저장 | givens = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0853 | 저장 | givens = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0854 | 저장 | givens = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0855 | 저장 | givens = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0856 | 저장 | givens = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0857 | 저장 | givens = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0858 | 저장 | givens = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0859 | 저장 | givens = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0860 | 저장 | givens = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0861 | 저장 | givens = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0862 | 저장 | givens = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0863 | 저장 | givens = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0864 | 저장 | givens = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0865 | 저장 | givens = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0866 | 저장 | givens = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0867 | 저장 | givens = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0868 | 저장 | givens = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0869 | 저장 | givens = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0870 | 저장 | givens = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0871 | 저장 | givens = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0872 | 저장 | givens = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0873 | 저장 | givens = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0874 | 저장 | givens = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0875 | 저장 | givens = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0876 | 저장 | givens = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0877 | 저장 | givens = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0878 | 저장 | givens = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0879 | 저장 | givens = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0880 | 저장 | givens = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0881 | 저장 | givens = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0882 | 저장 | givens = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0883 | 저장 | givens = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0884 | 저장 | givens = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0885 | 저장 | givens = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0886 | 저장 | givens = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0887 | 저장 | givens = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0888 | 저장 | givens = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0889 | 저장 | givens = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0890 | 저장 | givens = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0891 | 저장 | givens = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0892 | 저장 | givens = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0893 | 저장 | givens = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0894 | 저장 | givens = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0895 | 저장 | givens = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0896 | 저장 | givens = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0897 | 저장 | givens = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0898 | 저장 | givens = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0899 | 저장 | givens = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0900 | 저장 | givens = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0901 | 저장 | solution = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0902 | 저장 | solution = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0903 | 저장 | solution = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0904 | 저장 | solution = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0905 | 저장 | solution = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0906 | 저장 | solution = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0907 | 저장 | solution = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0908 | 저장 | solution = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0909 | 저장 | solution = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0910 | 저장 | solution = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0911 | 저장 | solution = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0912 | 저장 | solution = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0913 | 저장 | solution = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0914 | 저장 | solution = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0915 | 저장 | solution = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0916 | 저장 | solution = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0917 | 저장 | solution = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0918 | 저장 | solution = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0919 | 저장 | solution = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0920 | 저장 | solution = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0921 | 저장 | solution = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0922 | 저장 | solution = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0923 | 저장 | solution = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0924 | 저장 | solution = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0925 | 저장 | solution = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0926 | 저장 | solution = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0927 | 저장 | solution = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0928 | 저장 | solution = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0929 | 저장 | solution = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0930 | 저장 | solution = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0931 | 저장 | solution = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0932 | 저장 | solution = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0933 | 저장 | solution = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0934 | 저장 | solution = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0935 | 저장 | solution = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0936 | 저장 | solution = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0937 | 저장 | solution = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0938 | 저장 | solution = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0939 | 저장 | solution = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0940 | 저장 | solution = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0941 | 저장 | solution = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0942 | 저장 | solution = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0943 | 저장 | solution = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0944 | 저장 | solution = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0945 | 저장 | solution = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0946 | 저장 | solution = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0947 | 저장 | solution = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0948 | 저장 | solution = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0949 | 저장 | solution = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0950 | 저장 | solution = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0951 | 저장 | solution = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0952 | 저장 | solution = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0953 | 저장 | solution = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0954 | 저장 | solution = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0955 | 저장 | solution = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0956 | 저장 | solution = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0957 | 저장 | solution = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0958 | 저장 | solution = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0959 | 저장 | solution = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0960 | 저장 | solution = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0961 | 저장 | solution = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0962 | 저장 | solution = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0963 | 저장 | solution = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0964 | 저장 | solution = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0965 | 저장 | solution = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0966 | 저장 | solution = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0967 | 저장 | solution = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0968 | 저장 | solution = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0969 | 저장 | solution = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0970 | 저장 | solution = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0971 | 저장 | solution = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0972 | 저장 | solution = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0973 | 저장 | solution = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0974 | 저장 | solution = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0975 | 저장 | solution = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0976 | 저장 | solution = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0977 | 저장 | solution = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0978 | 저장 | solution = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0979 | 저장 | solution = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0980 | 저장 | solution = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0981 | 저장 | solution = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0982 | 저장 | solution = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0983 | 저장 | solution = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0984 | 저장 | solution = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0985 | 저장 | solution = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0986 | 저장 | solution = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0987 | 저장 | solution = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0988 | 저장 | solution = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0989 | 저장 | solution = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0990 | 저장 | solution = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0991 | 저장 | solution = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0992 | 저장 | solution = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0993 | 저장 | solution = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0994 | 저장 | solution = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0995 | 저장 | solution = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0996 | 저장 | solution = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0997 | 저장 | solution = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0998 | 저장 | solution = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-0999 | 저장 | solution = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1000 | 저장 | solution = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1001 | 저장 | solution = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1002 | 저장 | solution = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1003 | 저장 | solution = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1004 | 저장 | solution = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1005 | 저장 | solution = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1006 | 저장 | solution = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1007 | 저장 | solution = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1008 | 저장 | solution = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1009 | 저장 | solution = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1010 | 저장 | solution = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1011 | 저장 | solution = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1012 | 저장 | solution = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1013 | 저장 | solution = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1014 | 저장 | solution = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1015 | 저장 | solution = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1016 | 저장 | solution = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1017 | 저장 | solution = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1018 | 저장 | solution = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1019 | 저장 | solution = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1020 | 저장 | solution = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1021 | 저장 | solution = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1022 | 저장 | solution = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1023 | 저장 | solution = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1024 | 저장 | solution = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1025 | 저장 | solution = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1026 | 저장 | solution = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1027 | 저장 | solution = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1028 | 저장 | solution = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1029 | 저장 | solution = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1030 | 저장 | solution = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1031 | 저장 | solution = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1032 | 저장 | solution = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1033 | 저장 | solution = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1034 | 저장 | solution = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1035 | 저장 | solution = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1036 | 저장 | solution = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1037 | 저장 | solution = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1038 | 저장 | solution = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1039 | 저장 | solution = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1040 | 저장 | solution = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1041 | 저장 | solution = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1042 | 저장 | solution = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1043 | 저장 | solution = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1044 | 저장 | solution = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1045 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1046 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1047 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1048 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1049 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1050 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1051 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1052 | 저장 | solution = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1053 | 저장 | solution = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1054 | 저장 | solution = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1055 | 저장 | solution = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1056 | 저장 | solution = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1057 | 저장 | solution = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1058 | 저장 | solution = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1059 | 저장 | solution = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1060 | 저장 | solution = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1061 | 저장 | solution = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1062 | 저장 | solution = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1063 | 저장 | solution = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1064 | 저장 | solution = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1065 | 저장 | solution = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1066 | 저장 | solution = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1067 | 저장 | solution = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1068 | 저장 | solution = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1069 | 저장 | solution = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1070 | 저장 | solution = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1071 | 저장 | solution = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1072 | 저장 | solution = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1073 | 저장 | solution = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1074 | 저장 | solution = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1075 | 저장 | solution = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1076 | 저장 | solution = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1077 | 저장 | solution = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1078 | 저장 | solution = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1079 | 저장 | solution = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1080 | 저장 | solution = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1081 | 저장 | solution = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1082 | 저장 | solution = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1083 | 저장 | solution = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1084 | 저장 | solution = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1085 | 저장 | solution = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1086 | 저장 | solution = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1087 | 저장 | solution = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1088 | 저장 | solution = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1089 | 저장 | solution = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1090 | 저장 | solution = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1091 | 저장 | solution = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1092 | 저장 | solution = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1093 | 저장 | solution = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1094 | 저장 | solution = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1095 | 저장 | solution = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1096 | 저장 | solution = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1097 | 저장 | solution = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1098 | 저장 | solution = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1099 | 저장 | solution = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1100 | 저장 | solution = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1101 | 저장 | values = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1102 | 저장 | values = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1103 | 저장 | values = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1104 | 저장 | values = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1105 | 저장 | values = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1106 | 저장 | values = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1107 | 저장 | values = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1108 | 저장 | values = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1109 | 저장 | values = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1110 | 저장 | values = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1111 | 저장 | values = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1112 | 저장 | values = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1113 | 저장 | values = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1114 | 저장 | values = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1115 | 저장 | values = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1116 | 저장 | values = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1117 | 저장 | values = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1118 | 저장 | values = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1119 | 저장 | values = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1120 | 저장 | values = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1121 | 저장 | values = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1122 | 저장 | values = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1123 | 저장 | values = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1124 | 저장 | values = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1125 | 저장 | values = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1126 | 저장 | values = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1127 | 저장 | values = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1128 | 저장 | values = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1129 | 저장 | values = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1130 | 저장 | values = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1131 | 저장 | values = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1132 | 저장 | values = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1133 | 저장 | values = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1134 | 저장 | values = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1135 | 저장 | values = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1136 | 저장 | values = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1137 | 저장 | values = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1138 | 저장 | values = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1139 | 저장 | values = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1140 | 저장 | values = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1141 | 저장 | values = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1142 | 저장 | values = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1143 | 저장 | values = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1144 | 저장 | values = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1145 | 저장 | values = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1146 | 저장 | values = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1147 | 저장 | values = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1148 | 저장 | values = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1149 | 저장 | values = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1150 | 저장 | values = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1151 | 저장 | values = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1152 | 저장 | values = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1153 | 저장 | values = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1154 | 저장 | values = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1155 | 저장 | values = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1156 | 저장 | values = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1157 | 저장 | values = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1158 | 저장 | values = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1159 | 저장 | values = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1160 | 저장 | values = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1161 | 저장 | values = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1162 | 저장 | values = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1163 | 저장 | values = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1164 | 저장 | values = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1165 | 저장 | values = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1166 | 저장 | values = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1167 | 저장 | values = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1168 | 저장 | values = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1169 | 저장 | values = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1170 | 저장 | values = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1171 | 저장 | values = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1172 | 저장 | values = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1173 | 저장 | values = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1174 | 저장 | values = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1175 | 저장 | values = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1176 | 저장 | values = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1177 | 저장 | values = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1178 | 저장 | values = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1179 | 저장 | values = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1180 | 저장 | values = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1181 | 저장 | values = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1182 | 저장 | values = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1183 | 저장 | values = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1184 | 저장 | values = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1185 | 저장 | values = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1186 | 저장 | values = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1187 | 저장 | values = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1188 | 저장 | values = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1189 | 저장 | values = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1190 | 저장 | values = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1191 | 저장 | values = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1192 | 저장 | values = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1193 | 저장 | values = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1194 | 저장 | values = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1195 | 저장 | values = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1196 | 저장 | values = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1197 | 저장 | values = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1198 | 저장 | values = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1199 | 저장 | values = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1200 | 저장 | values = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1201 | 저장 | values = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1202 | 저장 | values = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1203 | 저장 | values = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1204 | 저장 | values = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1205 | 저장 | values = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1206 | 저장 | values = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1207 | 저장 | values = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1208 | 저장 | values = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1209 | 저장 | values = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1210 | 저장 | values = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1211 | 저장 | values = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1212 | 저장 | values = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1213 | 저장 | values = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1214 | 저장 | values = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1215 | 저장 | values = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1216 | 저장 | values = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1217 | 저장 | values = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1218 | 저장 | values = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1219 | 저장 | values = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1220 | 저장 | values = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1221 | 저장 | values = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1222 | 저장 | values = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1223 | 저장 | values = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1224 | 저장 | values = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1225 | 저장 | values = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1226 | 저장 | values = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1227 | 저장 | values = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1228 | 저장 | values = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1229 | 저장 | values = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1230 | 저장 | values = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1231 | 저장 | values = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1232 | 저장 | values = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1233 | 저장 | values = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1234 | 저장 | values = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1235 | 저장 | values = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1236 | 저장 | values = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1237 | 저장 | values = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1238 | 저장 | values = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1239 | 저장 | values = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1240 | 저장 | values = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1241 | 저장 | values = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1242 | 저장 | values = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1243 | 저장 | values = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1244 | 저장 | values = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1245 | 저장 | values = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1246 | 저장 | values = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1247 | 저장 | values = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1248 | 저장 | values = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1249 | 저장 | values = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1250 | 저장 | values = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1251 | 저장 | values = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1252 | 저장 | values = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1253 | 저장 | values = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1254 | 저장 | values = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1255 | 저장 | values = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1256 | 저장 | values = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1257 | 저장 | values = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1258 | 저장 | values = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1259 | 저장 | values = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1260 | 저장 | values = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1261 | 저장 | values = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1262 | 저장 | values = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1263 | 저장 | values = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1264 | 저장 | values = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1265 | 저장 | values = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1266 | 저장 | values = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1267 | 저장 | values = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1268 | 저장 | values = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1269 | 저장 | values = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1270 | 저장 | values = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1271 | 저장 | values = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1272 | 저장 | values = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1273 | 저장 | values = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1274 | 저장 | values = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1275 | 저장 | values = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1276 | 저장 | values = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1277 | 저장 | values = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1278 | 저장 | values = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1279 | 저장 | values = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1280 | 저장 | values = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1281 | 저장 | values = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1282 | 저장 | values = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1283 | 저장 | values = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1284 | 저장 | values = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1285 | 저장 | values = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1286 | 저장 | values = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1287 | 저장 | values = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1288 | 저장 | values = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1289 | 저장 | values = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1290 | 저장 | values = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1291 | 저장 | values = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1292 | 저장 | values = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1293 | 저장 | values = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1294 | 저장 | values = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1295 | 저장 | values = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1296 | 저장 | values = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1297 | 저장 | values = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1298 | 저장 | values = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1299 | 저장 | values = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1300 | 저장 | values = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1301 | 저장 | notes = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1302 | 저장 | notes = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1303 | 저장 | notes = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1304 | 저장 | notes = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1305 | 저장 | notes = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1306 | 저장 | notes = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1307 | 저장 | notes = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1308 | 저장 | notes = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1309 | 저장 | notes = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1310 | 저장 | notes = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1311 | 저장 | notes = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1312 | 저장 | notes = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1313 | 저장 | notes = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1314 | 저장 | notes = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1315 | 저장 | notes = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1316 | 저장 | notes = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1317 | 저장 | notes = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1318 | 저장 | notes = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1319 | 저장 | notes = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1320 | 저장 | notes = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1321 | 저장 | notes = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1322 | 저장 | notes = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1323 | 저장 | notes = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1324 | 저장 | notes = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1325 | 저장 | notes = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1326 | 저장 | notes = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1327 | 저장 | notes = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1328 | 저장 | notes = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1329 | 저장 | notes = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1330 | 저장 | notes = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1331 | 저장 | notes = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1332 | 저장 | notes = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1333 | 저장 | notes = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1334 | 저장 | notes = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1335 | 저장 | notes = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1336 | 저장 | notes = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1337 | 저장 | notes = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1338 | 저장 | notes = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1339 | 저장 | notes = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1340 | 저장 | notes = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1341 | 저장 | notes = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1342 | 저장 | notes = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1343 | 저장 | notes = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1344 | 저장 | notes = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1345 | 저장 | notes = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1346 | 저장 | notes = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1347 | 저장 | notes = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1348 | 저장 | notes = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1349 | 저장 | notes = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1350 | 저장 | notes = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1351 | 저장 | notes = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1352 | 저장 | notes = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1353 | 저장 | notes = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1354 | 저장 | notes = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1355 | 저장 | notes = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1356 | 저장 | notes = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1357 | 저장 | notes = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1358 | 저장 | notes = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1359 | 저장 | notes = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1360 | 저장 | notes = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1361 | 저장 | notes = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1362 | 저장 | notes = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1363 | 저장 | notes = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1364 | 저장 | notes = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1365 | 저장 | notes = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1366 | 저장 | notes = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1367 | 저장 | notes = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1368 | 저장 | notes = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1369 | 저장 | notes = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1370 | 저장 | notes = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1371 | 저장 | notes = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1372 | 저장 | notes = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1373 | 저장 | notes = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1374 | 저장 | notes = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1375 | 저장 | notes = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1376 | 저장 | notes = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1377 | 저장 | notes = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1378 | 저장 | notes = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1379 | 저장 | notes = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1380 | 저장 | notes = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1381 | 저장 | notes = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1382 | 저장 | notes = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1383 | 저장 | notes = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1384 | 저장 | notes = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1385 | 저장 | notes = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1386 | 저장 | notes = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1387 | 저장 | notes = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1388 | 저장 | notes = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1389 | 저장 | notes = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1390 | 저장 | notes = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1391 | 저장 | notes = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1392 | 저장 | notes = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1393 | 저장 | notes = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1394 | 저장 | notes = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1395 | 저장 | notes = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1396 | 저장 | notes = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1397 | 저장 | notes = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1398 | 저장 | notes = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1399 | 저장 | notes = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1400 | 저장 | notes = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1401 | 저장 | notes = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1402 | 저장 | notes = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1403 | 저장 | notes = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1404 | 저장 | notes = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1405 | 저장 | notes = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1406 | 저장 | notes = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1407 | 저장 | notes = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1408 | 저장 | notes = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1409 | 저장 | notes = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1410 | 저장 | notes = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1411 | 저장 | notes = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1412 | 저장 | notes = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1413 | 저장 | notes = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1414 | 저장 | notes = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1415 | 저장 | notes = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1416 | 저장 | notes = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1417 | 저장 | notes = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1418 | 저장 | notes = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1419 | 저장 | notes = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1420 | 저장 | notes = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1421 | 저장 | notes = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1422 | 저장 | notes = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1423 | 저장 | notes = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1424 | 저장 | notes = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1425 | 저장 | notes = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1426 | 저장 | notes = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1427 | 저장 | notes = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1428 | 저장 | notes = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1429 | 저장 | notes = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1430 | 저장 | notes = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1431 | 저장 | notes = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1432 | 저장 | notes = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1433 | 저장 | notes = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1434 | 저장 | notes = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1435 | 저장 | notes = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1436 | 저장 | notes = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1437 | 저장 | notes = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1438 | 저장 | notes = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1439 | 저장 | notes = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1440 | 저장 | notes = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1441 | 저장 | notes = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1442 | 저장 | notes = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1443 | 저장 | notes = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1444 | 저장 | notes = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1445 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1446 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1447 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1448 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1449 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1450 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1451 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1452 | 저장 | notes = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1453 | 저장 | notes = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1454 | 저장 | notes = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1455 | 저장 | notes = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1456 | 저장 | notes = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1457 | 저장 | notes = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1458 | 저장 | notes = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1459 | 저장 | notes = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1460 | 저장 | notes = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1461 | 저장 | notes = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1462 | 저장 | notes = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1463 | 저장 | notes = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1464 | 저장 | notes = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1465 | 저장 | notes = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1466 | 저장 | notes = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1467 | 저장 | notes = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1468 | 저장 | notes = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1469 | 저장 | notes = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1470 | 저장 | notes = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1471 | 저장 | notes = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1472 | 저장 | notes = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1473 | 저장 | notes = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1474 | 저장 | notes = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1475 | 저장 | notes = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1476 | 저장 | notes = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1477 | 저장 | notes = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1478 | 저장 | notes = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1479 | 저장 | notes = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1480 | 저장 | notes = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1481 | 저장 | notes = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1482 | 저장 | notes = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1483 | 저장 | notes = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1484 | 저장 | notes = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1485 | 저장 | notes = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1486 | 저장 | notes = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1487 | 저장 | notes = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1488 | 저장 | notes = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1489 | 저장 | notes = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1490 | 저장 | notes = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1491 | 저장 | notes = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1492 | 저장 | notes = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1493 | 저장 | notes = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1494 | 저장 | notes = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1495 | 저장 | notes = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1496 | 저장 | notes = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1497 | 저장 | notes = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1498 | 저장 | notes = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1499 | 저장 | notes = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1500 | 저장 | notes = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1501 | 저장 | selected = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1502 | 저장 | selected = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1503 | 저장 | selected = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1504 | 저장 | selected = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1505 | 저장 | selected = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1506 | 저장 | selected = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1507 | 저장 | selected = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1508 | 저장 | selected = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1509 | 저장 | selected = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1510 | 저장 | selected = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1511 | 저장 | selected = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1512 | 저장 | selected = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1513 | 저장 | selected = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1514 | 저장 | selected = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1515 | 저장 | selected = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1516 | 저장 | selected = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1517 | 저장 | selected = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1518 | 저장 | selected = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1519 | 저장 | selected = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1520 | 저장 | selected = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1521 | 저장 | selected = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1522 | 저장 | selected = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1523 | 저장 | selected = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1524 | 저장 | selected = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1525 | 저장 | selected = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1526 | 저장 | selected = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1527 | 저장 | selected = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1528 | 저장 | selected = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1529 | 저장 | selected = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1530 | 저장 | selected = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1531 | 저장 | selected = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1532 | 저장 | selected = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1533 | 저장 | selected = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1534 | 저장 | selected = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1535 | 저장 | selected = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1536 | 저장 | selected = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1537 | 저장 | selected = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1538 | 저장 | selected = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1539 | 저장 | selected = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1540 | 저장 | selected = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1541 | 저장 | selected = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1542 | 저장 | selected = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1543 | 저장 | selected = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1544 | 저장 | selected = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1545 | 저장 | selected = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1546 | 저장 | selected = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1547 | 저장 | selected = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1548 | 저장 | selected = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1549 | 저장 | selected = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1550 | 저장 | selected = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1551 | 저장 | selected = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1552 | 저장 | selected = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1553 | 저장 | selected = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1554 | 저장 | selected = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1555 | 저장 | selected = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1556 | 저장 | selected = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1557 | 저장 | selected = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1558 | 저장 | selected = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1559 | 저장 | selected = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1560 | 저장 | selected = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1561 | 저장 | selected = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1562 | 저장 | selected = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1563 | 저장 | selected = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1564 | 저장 | selected = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1565 | 저장 | selected = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1566 | 저장 | selected = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1567 | 저장 | selected = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1568 | 저장 | selected = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1569 | 저장 | selected = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1570 | 저장 | selected = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1571 | 저장 | selected = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1572 | 저장 | selected = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1573 | 저장 | selected = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1574 | 저장 | selected = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1575 | 저장 | selected = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1576 | 저장 | selected = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1577 | 저장 | selected = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1578 | 저장 | selected = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1579 | 저장 | selected = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1580 | 저장 | selected = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1581 | 저장 | selected = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1582 | 저장 | selected = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1583 | 저장 | selected = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1584 | 저장 | selected = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1585 | 저장 | selected = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1586 | 저장 | selected = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1587 | 저장 | selected = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1588 | 저장 | selected = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1589 | 저장 | selected = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1590 | 저장 | selected = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1591 | 저장 | selected = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1592 | 저장 | selected = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1593 | 저장 | selected = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1594 | 저장 | selected = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1595 | 저장 | selected = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1596 | 저장 | selected = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1597 | 저장 | selected = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1598 | 저장 | selected = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1599 | 저장 | selected = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1600 | 저장 | selected = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1601 | 저장 | selected = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1602 | 저장 | selected = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1603 | 저장 | selected = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1604 | 저장 | selected = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1605 | 저장 | selected = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1606 | 저장 | selected = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1607 | 저장 | selected = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1608 | 저장 | selected = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1609 | 저장 | selected = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1610 | 저장 | selected = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1611 | 저장 | selected = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1612 | 저장 | selected = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1613 | 저장 | selected = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1614 | 저장 | selected = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1615 | 저장 | selected = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1616 | 저장 | selected = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1617 | 저장 | selected = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1618 | 저장 | selected = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1619 | 저장 | selected = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1620 | 저장 | selected = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1621 | 저장 | selected = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1622 | 저장 | selected = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1623 | 저장 | selected = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1624 | 저장 | selected = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1625 | 저장 | selected = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1626 | 저장 | selected = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1627 | 저장 | selected = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1628 | 저장 | selected = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1629 | 저장 | selected = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1630 | 저장 | selected = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1631 | 저장 | selected = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1632 | 저장 | selected = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1633 | 저장 | selected = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1634 | 저장 | selected = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1635 | 저장 | selected = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1636 | 저장 | selected = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1637 | 저장 | selected = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1638 | 저장 | selected = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1639 | 저장 | selected = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1640 | 저장 | selected = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1641 | 저장 | selected = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1642 | 저장 | selected = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1643 | 저장 | selected = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1644 | 저장 | selected = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1645 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1646 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1647 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1648 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1649 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1650 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1651 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1652 | 저장 | selected = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1653 | 저장 | selected = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1654 | 저장 | selected = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1655 | 저장 | selected = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1656 | 저장 | selected = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1657 | 저장 | selected = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1658 | 저장 | selected = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1659 | 저장 | selected = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1660 | 저장 | selected = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1661 | 저장 | selected = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1662 | 저장 | selected = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1663 | 저장 | selected = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1664 | 저장 | selected = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1665 | 저장 | selected = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1666 | 저장 | selected = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1667 | 저장 | selected = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1668 | 저장 | selected = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1669 | 저장 | selected = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1670 | 저장 | selected = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1671 | 저장 | selected = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1672 | 저장 | selected = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1673 | 저장 | selected = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1674 | 저장 | selected = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1675 | 저장 | selected = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1676 | 저장 | selected = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1677 | 저장 | selected = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1678 | 저장 | selected = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1679 | 저장 | selected = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1680 | 저장 | selected = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1681 | 저장 | selected = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1682 | 저장 | selected = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1683 | 저장 | selected = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1684 | 저장 | selected = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1685 | 저장 | selected = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1686 | 저장 | selected = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1687 | 저장 | selected = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1688 | 저장 | selected = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1689 | 저장 | selected = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1690 | 저장 | selected = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1691 | 저장 | selected = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1692 | 저장 | selected = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1693 | 저장 | selected = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1694 | 저장 | selected = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1695 | 저장 | selected = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1696 | 저장 | selected = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1697 | 저장 | selected = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1698 | 저장 | selected = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1699 | 저장 | selected = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1700 | 저장 | selected = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1701 | 저장 | notesMode = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1702 | 저장 | notesMode = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1703 | 저장 | notesMode = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1704 | 저장 | notesMode = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1705 | 저장 | notesMode = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1706 | 저장 | notesMode = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1707 | 저장 | notesMode = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1708 | 저장 | notesMode = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1709 | 저장 | notesMode = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1710 | 저장 | notesMode = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1711 | 저장 | notesMode = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1712 | 저장 | notesMode = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1713 | 저장 | notesMode = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1714 | 저장 | notesMode = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1715 | 저장 | notesMode = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1716 | 저장 | notesMode = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1717 | 저장 | notesMode = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1718 | 저장 | notesMode = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1719 | 저장 | notesMode = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1720 | 저장 | notesMode = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1721 | 저장 | notesMode = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1722 | 저장 | notesMode = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1723 | 저장 | notesMode = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1724 | 저장 | notesMode = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1725 | 저장 | notesMode = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1726 | 저장 | notesMode = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1727 | 저장 | notesMode = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1728 | 저장 | notesMode = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1729 | 저장 | notesMode = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1730 | 저장 | notesMode = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1731 | 저장 | notesMode = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1732 | 저장 | notesMode = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1733 | 저장 | notesMode = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1734 | 저장 | notesMode = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1735 | 저장 | notesMode = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1736 | 저장 | notesMode = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1737 | 저장 | notesMode = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1738 | 저장 | notesMode = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1739 | 저장 | notesMode = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1740 | 저장 | notesMode = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1741 | 저장 | notesMode = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1742 | 저장 | notesMode = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1743 | 저장 | notesMode = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1744 | 저장 | notesMode = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1745 | 저장 | notesMode = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1746 | 저장 | notesMode = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1747 | 저장 | notesMode = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1748 | 저장 | notesMode = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1749 | 저장 | notesMode = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1750 | 저장 | notesMode = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1751 | 저장 | notesMode = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1752 | 저장 | notesMode = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1753 | 저장 | notesMode = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1754 | 저장 | notesMode = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1755 | 저장 | notesMode = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1756 | 저장 | notesMode = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1757 | 저장 | notesMode = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1758 | 저장 | notesMode = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1759 | 저장 | notesMode = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1760 | 저장 | notesMode = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1761 | 저장 | notesMode = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1762 | 저장 | notesMode = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1763 | 저장 | notesMode = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1764 | 저장 | notesMode = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1765 | 저장 | notesMode = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1766 | 저장 | notesMode = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1767 | 저장 | notesMode = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1768 | 저장 | notesMode = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1769 | 저장 | notesMode = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1770 | 저장 | notesMode = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1771 | 저장 | notesMode = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1772 | 저장 | notesMode = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1773 | 저장 | notesMode = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1774 | 저장 | notesMode = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1775 | 저장 | notesMode = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1776 | 저장 | notesMode = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1777 | 저장 | notesMode = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1778 | 저장 | notesMode = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1779 | 저장 | notesMode = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1780 | 저장 | notesMode = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1781 | 저장 | notesMode = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1782 | 저장 | notesMode = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1783 | 저장 | notesMode = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1784 | 저장 | notesMode = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1785 | 저장 | notesMode = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1786 | 저장 | notesMode = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1787 | 저장 | notesMode = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1788 | 저장 | notesMode = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1789 | 저장 | notesMode = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1790 | 저장 | notesMode = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1791 | 저장 | notesMode = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1792 | 저장 | notesMode = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1793 | 저장 | notesMode = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1794 | 저장 | notesMode = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1795 | 저장 | notesMode = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1796 | 저장 | notesMode = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1797 | 저장 | notesMode = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1798 | 저장 | notesMode = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1799 | 저장 | notesMode = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1800 | 저장 | notesMode = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1801 | 저장 | notesMode = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1802 | 저장 | notesMode = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1803 | 저장 | notesMode = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1804 | 저장 | notesMode = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1805 | 저장 | notesMode = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1806 | 저장 | notesMode = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1807 | 저장 | notesMode = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1808 | 저장 | notesMode = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1809 | 저장 | notesMode = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1810 | 저장 | notesMode = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1811 | 저장 | notesMode = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1812 | 저장 | notesMode = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1813 | 저장 | notesMode = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1814 | 저장 | notesMode = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1815 | 저장 | notesMode = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1816 | 저장 | notesMode = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1817 | 저장 | notesMode = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1818 | 저장 | notesMode = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1819 | 저장 | notesMode = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1820 | 저장 | notesMode = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1821 | 저장 | notesMode = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1822 | 저장 | notesMode = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1823 | 저장 | notesMode = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1824 | 저장 | notesMode = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1825 | 저장 | notesMode = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1826 | 저장 | notesMode = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1827 | 저장 | notesMode = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1828 | 저장 | notesMode = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1829 | 저장 | notesMode = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1830 | 저장 | notesMode = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1831 | 저장 | notesMode = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1832 | 저장 | notesMode = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1833 | 저장 | notesMode = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1834 | 저장 | notesMode = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1835 | 저장 | notesMode = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1836 | 저장 | notesMode = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1837 | 저장 | notesMode = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1838 | 저장 | notesMode = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1839 | 저장 | notesMode = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1840 | 저장 | notesMode = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1841 | 저장 | notesMode = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1842 | 저장 | notesMode = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1843 | 저장 | notesMode = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1844 | 저장 | notesMode = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1845 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1846 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1847 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1848 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1849 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1850 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1851 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1852 | 저장 | notesMode = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1853 | 저장 | notesMode = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1854 | 저장 | notesMode = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1855 | 저장 | notesMode = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1856 | 저장 | notesMode = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1857 | 저장 | notesMode = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1858 | 저장 | notesMode = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1859 | 저장 | notesMode = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1860 | 저장 | notesMode = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1861 | 저장 | notesMode = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1862 | 저장 | notesMode = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1863 | 저장 | notesMode = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1864 | 저장 | notesMode = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1865 | 저장 | notesMode = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1866 | 저장 | notesMode = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1867 | 저장 | notesMode = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1868 | 저장 | notesMode = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1869 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1870 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1871 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1872 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1873 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1874 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1875 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1876 | 저장 | notesMode = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1877 | 저장 | notesMode = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1878 | 저장 | notesMode = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1879 | 저장 | notesMode = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1880 | 저장 | notesMode = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1881 | 저장 | notesMode = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1882 | 저장 | notesMode = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1883 | 저장 | notesMode = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1884 | 저장 | notesMode = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1885 | 저장 | notesMode = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1886 | 저장 | notesMode = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1887 | 저장 | notesMode = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1888 | 저장 | notesMode = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1889 | 저장 | notesMode = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1890 | 저장 | notesMode = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1891 | 저장 | notesMode = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1892 | 저장 | notesMode = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1893 | 저장 | notesMode = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1894 | 저장 | notesMode = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1895 | 저장 | notesMode = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1896 | 저장 | notesMode = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1897 | 저장 | notesMode = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1898 | 저장 | notesMode = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1899 | 저장 | notesMode = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1900 | 저장 | notesMode = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1901 | 저장 | undo = 키 없음 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1902 | 저장 | undo = 키 없음 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1903 | 저장 | undo = 키 없음 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1904 | 저장 | undo = 키 없음 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1905 | 저장 | undo = 키 없음 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1906 | 저장 | undo = 키 없음 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1907 | 저장 | undo = 키 없음 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1908 | 저장 | undo = 키 없음 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1909 | 저장 | undo = null → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1910 | 저장 | undo = null → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1911 | 저장 | undo = null → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1912 | 저장 | undo = null → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1913 | 저장 | undo = null → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1914 | 저장 | undo = null → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1915 | 저장 | undo = null → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1916 | 저장 | undo = null → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1917 | 저장 | undo = -1 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1918 | 저장 | undo = -1 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1919 | 저장 | undo = -1 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1920 | 저장 | undo = -1 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1921 | 저장 | undo = -1 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1922 | 저장 | undo = -1 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1923 | 저장 | undo = -1 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1924 | 저장 | undo = -1 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1925 | 저장 | undo = 2^40 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1926 | 저장 | undo = 2^40 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1927 | 저장 | undo = 2^40 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1928 | 저장 | undo = 2^40 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1929 | 저장 | undo = 2^40 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1930 | 저장 | undo = 2^40 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1931 | 저장 | undo = 2^40 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1932 | 저장 | undo = 2^40 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1933 | 저장 | undo = 1.5 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1934 | 저장 | undo = 1.5 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1935 | 저장 | undo = 1.5 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1936 | 저장 | undo = 1.5 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1937 | 저장 | undo = 1.5 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1938 | 저장 | undo = 1.5 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1939 | 저장 | undo = 1.5 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1940 | 저장 | undo = 1.5 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1941 | 저장 | undo = NaN → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1942 | 저장 | undo = NaN → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1943 | 저장 | undo = NaN → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1944 | 저장 | undo = NaN → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1945 | 저장 | undo = NaN → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1946 | 저장 | undo = NaN → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1947 | 저장 | undo = NaN → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1948 | 저장 | undo = NaN → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1949 | 저장 | undo = true → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1950 | 저장 | undo = true → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1951 | 저장 | undo = true → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1952 | 저장 | undo = true → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1953 | 저장 | undo = true → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1954 | 저장 | undo = true → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1955 | 저장 | undo = true → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1956 | 저장 | undo = true → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1957 | 저장 | undo = 빈 글자 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1958 | 저장 | undo = 빈 글자 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1959 | 저장 | undo = 빈 글자 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1960 | 저장 | undo = 빈 글자 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1961 | 저장 | undo = 빈 글자 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1962 | 저장 | undo = 빈 글자 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1963 | 저장 | undo = 빈 글자 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1964 | 저장 | undo = 빈 글자 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1965 | 저장 | undo = "9"×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1966 | 저장 | undo = "9"×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1967 | 저장 | undo = "9"×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1968 | 저장 | undo = "9"×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1969 | 저장 | undo = "9"×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1970 | 저장 | undo = "9"×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1971 | 저장 | undo = "9"×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1972 | 저장 | undo = "9"×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1973 | 저장 | undo = 아랍 숫자 글자 81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1974 | 저장 | undo = 아랍 숫자 글자 81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1975 | 저장 | undo = 아랍 숫자 글자 81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1976 | 저장 | undo = 아랍 숫자 글자 81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1977 | 저장 | undo = 아랍 숫자 글자 81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1978 | 저장 | undo = 아랍 숫자 글자 81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1979 | 저장 | undo = 아랍 숫자 글자 81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1980 | 저장 | undo = 아랍 숫자 글자 81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1981 | 저장 | undo = "0"×80 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1982 | 저장 | undo = "0"×80 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1983 | 저장 | undo = "0"×80 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1984 | 저장 | undo = "0"×80 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1985 | 저장 | undo = "0"×80 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1986 | 저장 | undo = "0"×80 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1987 | 저장 | undo = "0"×80 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1988 | 저장 | undo = "0"×80 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1989 | 저장 | undo = "0"×82 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1990 | 저장 | undo = "0"×82 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1991 | 저장 | undo = "0"×82 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1992 | 저장 | undo = "0"×82 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1993 | 저장 | undo = "0"×82 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1994 | 저장 | undo = "0"×82 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1995 | 저장 | undo = "0"×82 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1996 | 저장 | undo = "0"×82 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1997 | 저장 | undo = [] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1998 | 저장 | undo = [] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-1999 | 저장 | undo = [] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2000 | 저장 | undo = [] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2001 | 저장 | undo = [] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2002 | 저장 | undo = [] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2003 | 저장 | undo = [] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2004 | 저장 | undo = [] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2005 | 저장 | undo = [null] → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2006 | 저장 | undo = [null] → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2007 | 저장 | undo = [null] → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2008 | 저장 | undo = [null] → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2009 | 저장 | undo = [null] → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2010 | 저장 | undo = [null] → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2011 | 저장 | undo = [null] → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2012 | 저장 | undo = [null] → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2013 | 저장 | undo = 0×81 목록 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2014 | 저장 | undo = 0×81 목록 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2015 | 저장 | undo = 0×81 목록 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2016 | 저장 | undo = 0×81 목록 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2017 | 저장 | undo = 0×81 목록 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2018 | 저장 | undo = 0×81 목록 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2019 | 저장 | undo = 0×81 목록 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2020 | 저장 | undo = 0×81 목록 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2021 | 저장 | undo = 512×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2022 | 저장 | undo = 512×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2023 | 저장 | undo = 512×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2024 | 저장 | undo = 512×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2025 | 저장 | undo = 512×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2026 | 저장 | undo = 512×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2027 | 저장 | undo = 512×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2028 | 저장 | undo = 512×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2029 | 저장 | undo = -1×81 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2030 | 저장 | undo = -1×81 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2031 | 저장 | undo = -1×81 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2032 | 저장 | undo = -1×81 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2033 | 저장 | undo = -1×81 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2034 | 저장 | undo = -1×81 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2035 | 저장 | undo = -1×81 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2036 | 저장 | undo = -1×81 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2037 | 저장 | undo = 맵 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2038 | 저장 | undo = 맵 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2039 | 저장 | undo = 맵 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2040 | 저장 | undo = 맵 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2041 | 저장 | undo = 맵 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2042 | 저장 | undo = 맵 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2043 | 저장 | undo = 맵 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2044 | 저장 | undo = 맵 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2045 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2046 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2047 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2048 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2049 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2050 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2051 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2052 | 저장 | undo = undo [0,0,0](처음 숫자 칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2053 | 저장 | undo = undo 길이 2 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2054 | 저장 | undo = undo 길이 2 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2055 | 저장 | undo = undo 길이 2 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2056 | 저장 | undo = undo 길이 2 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2057 | 저장 | undo = undo 길이 2 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2058 | 저장 | undo = undo 길이 2 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2059 | 저장 | undo = undo 길이 2 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2060 | 저장 | undo = undo 길이 2 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2061 | 저장 | undo = undo 값 10 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2062 | 저장 | undo = undo 값 10 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2063 | 저장 | undo = undo 값 10 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2064 | 저장 | undo = undo 값 10 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2065 | 저장 | undo = undo 값 10 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2066 | 저장 | undo = undo 값 10 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2067 | 저장 | undo = undo 값 10 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2068 | 저장 | undo = undo 값 10 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2069 | 저장 | undo = undo 처음 숫자 칸 바꿈 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2070 | 저장 | undo = undo 처음 숫자 칸 바꿈 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2071 | 저장 | undo = undo 처음 숫자 칸 바꿈 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2072 | 저장 | undo = undo 처음 숫자 칸 바꿈 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2073 | 저장 | undo = undo 처음 숫자 칸 바꿈 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2074 | 저장 | undo = undo 처음 숫자 칸 바꿈 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2075 | 저장 | undo = undo 처음 숫자 칸 바꿈 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2076 | 저장 | undo = undo 처음 숫자 칸 바꿈 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2077 | 저장 | undo = undo 66개(22칸) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2078 | 저장 | undo = undo 66개(22칸) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2079 | 저장 | undo = undo 66개(22칸) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2080 | 저장 | undo = undo 66개(22칸) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2081 | 저장 | undo = undo 66개(22칸) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2082 | 저장 | undo = undo 66개(22칸) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2083 | 저장 | undo = undo 66개(22칸) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2084 | 저장 | undo = undo 66개(22칸) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2085 | 저장 | undo = undo 300단위 → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2086 | 저장 | undo = undo 300단위 → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2087 | 저장 | undo = undo 300단위 → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2088 | 저장 | undo = undo 300단위 → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2089 | 저장 | undo = undo 300단위 → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2090 | 저장 | undo = undo 300단위 → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2091 | 저장 | undo = undo 300단위 → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2092 | 저장 | undo = undo 300단위 → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2093 | 저장 | undo = 글자 하나 바꿈(/~:) → 던지지 않음 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2094 | 저장 | undo = 글자 하나 바꿈(/~:) → null 또는 올바른 엔진 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2095 | 저장 | undo = 글자 하나 바꿈(/~:) → 처음 숫자 칸 값 = givens = solution | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2096 | 저장 | undo = 글자 하나 바꿈(/~:) → 값 0~9 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2097 | 저장 | undo = 글자 하나 바꿈(/~:) → 메모 0~511 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2098 | 저장 | undo = 글자 하나 바꿈(/~:) → 값 있는 칸 메모 0 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2099 | 저장 | undo = 글자 하나 바꿈(/~:) → selected 0~80 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2100 | 저장 | undo = 글자 하나 바꿈(/~:) → 다 푼 판이 아님 | SudokuEngine.fromJson | OK | sudoku_audit_test "fromJson 손상 퍼징" 6000회(필드 1~3개 무작위 손상) + 되돌리기 끝까지 후 다시 검사 |
| M1-2101 | 생성기 | easy: 단순 풀이기로 해 1개 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2102 | 생성기 | easy: countSolutions로 해 1개 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2103 | 생성기 | easy: 칸 수 ≥ min | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2104 | 생성기 | easy: 칸 수 ≤ max | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2105 | 생성기 | easy: 180° 대칭 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2106 | 생성기 | easy: givens ⊂ solution | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2107 | 생성기 | easy: solution 올바름 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2108 | 생성기 | easy: 같은 seed 같은 결과 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2109 | 생성기 | easy: 한 판 < 250ms(seed 0~99 최댓값) | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2110 | 생성기 | easy: 예산 0이어도 유일해 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2111 | 생성기 | easy: 가짜 시계(이미 지남)도 끝남 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2112 | 생성기 | easy: 시도 200번 상한으로 반드시 끝남 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2113 | 생성기 | normal: 단순 풀이기로 해 1개 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2114 | 생성기 | normal: countSolutions로 해 1개 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2115 | 생성기 | normal: 칸 수 ≥ min | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2116 | 생성기 | normal: 칸 수 ≤ max | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2117 | 생성기 | normal: 180° 대칭 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2118 | 생성기 | normal: givens ⊂ solution | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2119 | 생성기 | normal: solution 올바름 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2120 | 생성기 | normal: 같은 seed 같은 결과 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2121 | 생성기 | normal: 한 판 < 250ms(seed 0~99 최댓값) | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2122 | 생성기 | normal: 예산 0이어도 유일해 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2123 | 생성기 | normal: 가짜 시계(이미 지남)도 끝남 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2124 | 생성기 | normal: 시도 200번 상한으로 반드시 끝남 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2125 | 생성기 | hard: 단순 풀이기로 해 1개 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2126 | 생성기 | hard: countSolutions로 해 1개 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2127 | 생성기 | hard: 칸 수 ≥ min | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2128 | 생성기 | hard: 칸 수 ≤ max | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2129 | 생성기 | hard: 180° 대칭 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2130 | 생성기 | hard: givens ⊂ solution | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2131 | 생성기 | hard: solution 올바름 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2132 | 생성기 | hard: 같은 seed 같은 결과 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2133 | 생성기 | hard: 한 판 < 250ms(seed 0~99 최댓값) | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2134 | 생성기 | hard: 예산 0이어도 유일해 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2135 | 생성기 | hard: 가짜 시계(이미 지남)도 끝남 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2136 | 생성기 | hard: 시도 200번 상한으로 반드시 끝남 | generateSudoku | OK | sudoku_audit_test seed 0~99 / sudoku_generator_test / 코드 읽기(for 200, 지우기 41번 이하) |
| M1-2137 | 생성기 | limit 0 · 빈 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2138 | 생성기 | limit 0 · 완성판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2139 | 생성기 | limit 0 · 줄 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2140 | 생성기 | limit 0 · 열 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2141 | 생성기 | limit 0 · 상자 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2142 | 생성기 | limit 0 · 0~9 밖 값 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2143 | 생성기 | limit 0 · 80·82칸 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2144 | 생성기 | limit 0 · 무작위 빈칸 20~58(일부 충돌) | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2145 | 생성기 | limit 0 · 해 2개 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2146 | 생성기 | limit -1 · 빈 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2147 | 생성기 | limit -1 · 완성판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2148 | 생성기 | limit -1 · 줄 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2149 | 생성기 | limit -1 · 열 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2150 | 생성기 | limit -1 · 상자 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2151 | 생성기 | limit -1 · 0~9 밖 값 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2152 | 생성기 | limit -1 · 80·82칸 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2153 | 생성기 | limit -1 · 무작위 빈칸 20~58(일부 충돌) | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2154 | 생성기 | limit -1 · 해 2개 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2155 | 생성기 | limit 1 · 빈 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2156 | 생성기 | limit 1 · 완성판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2157 | 생성기 | limit 1 · 줄 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2158 | 생성기 | limit 1 · 열 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2159 | 생성기 | limit 1 · 상자 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2160 | 생성기 | limit 1 · 0~9 밖 값 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2161 | 생성기 | limit 1 · 80·82칸 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2162 | 생성기 | limit 1 · 무작위 빈칸 20~58(일부 충돌) | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2163 | 생성기 | limit 1 · 해 2개 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2164 | 생성기 | limit 2 · 빈 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2165 | 생성기 | limit 2 · 완성판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2166 | 생성기 | limit 2 · 줄 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2167 | 생성기 | limit 2 · 열 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2168 | 생성기 | limit 2 · 상자 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2169 | 생성기 | limit 2 · 0~9 밖 값 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2170 | 생성기 | limit 2 · 80·82칸 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2171 | 생성기 | limit 2 · 무작위 빈칸 20~58(일부 충돌) | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2172 | 생성기 | limit 2 · 해 2개 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2173 | 생성기 | limit 3 · 빈 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2174 | 생성기 | limit 3 · 완성판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2175 | 생성기 | limit 3 · 줄 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2176 | 생성기 | limit 3 · 열 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2177 | 생성기 | limit 3 · 상자 중복 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2178 | 생성기 | limit 3 · 0~9 밖 값 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2179 | 생성기 | limit 3 · 80·82칸 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2180 | 생성기 | limit 3 · 무작위 빈칸 20~58(일부 충돌) | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2181 | 생성기 | limit 3 · 해 2개 판 | countSolutions | OK | sudoku_audit_test 단순 풀이기 대조 300판×limit 1/2/3 + 경계 사례, sudoku_generator_test |
| M1-2182 | 레이아웃 | 360×640 × 글자 1.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2183 | 레이아웃 | 360×640 × 글자 1.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2184 | 레이아웃 | 360×640 × 글자 1.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2185 | 레이아웃 | 360×640 × 글자 1.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2186 | 레이아웃 | 360×640 × 글자 1.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2187 | 레이아웃 | 360×640 × 글자 1.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2188 | 레이아웃 | 360×640 × 글자 1.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2189 | 레이아웃 | 360×640 × 글자 1.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2190 | 레이아웃 | 360×640 × 글자 1.3 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2191 | 레이아웃 | 360×640 × 글자 1.3 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2192 | 레이아웃 | 360×640 × 글자 1.3 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2193 | 레이아웃 | 360×640 × 글자 1.3 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2194 | 레이아웃 | 360×640 × 글자 1.3 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2195 | 레이아웃 | 360×640 × 글자 1.3 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2196 | 레이아웃 | 360×640 × 글자 1.3 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2197 | 레이아웃 | 360×640 × 글자 1.3 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2198 | 레이아웃 | 360×640 × 글자 2.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2199 | 레이아웃 | 360×640 × 글자 2.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2200 | 레이아웃 | 360×640 × 글자 2.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2201 | 레이아웃 | 360×640 × 글자 2.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2202 | 레이아웃 | 360×640 × 글자 2.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2203 | 레이아웃 | 360×640 × 글자 2.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2204 | 레이아웃 | 360×640 × 글자 2.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2205 | 레이아웃 | 360×640 × 글자 2.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2206 | 레이아웃 | 412×915 × 글자 1.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2207 | 레이아웃 | 412×915 × 글자 1.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2208 | 레이아웃 | 412×915 × 글자 1.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2209 | 레이아웃 | 412×915 × 글자 1.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2210 | 레이아웃 | 412×915 × 글자 1.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2211 | 레이아웃 | 412×915 × 글자 1.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2212 | 레이아웃 | 412×915 × 글자 1.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2213 | 레이아웃 | 412×915 × 글자 1.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2214 | 레이아웃 | 412×915 × 글자 1.3 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2215 | 레이아웃 | 412×915 × 글자 1.3 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2216 | 레이아웃 | 412×915 × 글자 1.3 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2217 | 레이아웃 | 412×915 × 글자 1.3 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2218 | 레이아웃 | 412×915 × 글자 1.3 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2219 | 레이아웃 | 412×915 × 글자 1.3 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2220 | 레이아웃 | 412×915 × 글자 1.3 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2221 | 레이아웃 | 412×915 × 글자 1.3 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2222 | 레이아웃 | 412×915 × 글자 2.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2223 | 레이아웃 | 412×915 × 글자 2.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2224 | 레이아웃 | 412×915 × 글자 2.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2225 | 레이아웃 | 412×915 × 글자 2.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2226 | 레이아웃 | 412×915 × 글자 2.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2227 | 레이아웃 | 412×915 × 글자 2.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2228 | 레이아웃 | 412×915 × 글자 2.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2229 | 레이아웃 | 412×915 × 글자 2.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2230 | 레이아웃 | 768×1024 × 글자 1.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2231 | 레이아웃 | 768×1024 × 글자 1.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2232 | 레이아웃 | 768×1024 × 글자 1.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2233 | 레이아웃 | 768×1024 × 글자 1.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2234 | 레이아웃 | 768×1024 × 글자 1.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2235 | 레이아웃 | 768×1024 × 글자 1.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2236 | 레이아웃 | 768×1024 × 글자 1.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2237 | 레이아웃 | 768×1024 × 글자 1.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2238 | 레이아웃 | 768×1024 × 글자 1.3 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2239 | 레이아웃 | 768×1024 × 글자 1.3 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2240 | 레이아웃 | 768×1024 × 글자 1.3 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2241 | 레이아웃 | 768×1024 × 글자 1.3 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2242 | 레이아웃 | 768×1024 × 글자 1.3 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2243 | 레이아웃 | 768×1024 × 글자 1.3 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2244 | 레이아웃 | 768×1024 × 글자 1.3 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2245 | 레이아웃 | 768×1024 × 글자 1.3 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2246 | 레이아웃 | 768×1024 × 글자 2.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2247 | 레이아웃 | 768×1024 × 글자 2.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2248 | 레이아웃 | 768×1024 × 글자 2.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2249 | 레이아웃 | 768×1024 × 글자 2.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2250 | 레이아웃 | 768×1024 × 글자 2.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2251 | 레이아웃 | 768×1024 × 글자 2.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2252 | 레이아웃 | 768×1024 × 글자 2.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2253 | 레이아웃 | 768×1024 × 글자 2.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2254 | 레이아웃 | 1024×768 × 글자 1.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2255 | 레이아웃 | 1024×768 × 글자 1.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2256 | 레이아웃 | 1024×768 × 글자 1.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2257 | 레이아웃 | 1024×768 × 글자 1.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2258 | 레이아웃 | 1024×768 × 글자 1.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2259 | 레이아웃 | 1024×768 × 글자 1.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2260 | 레이아웃 | 1024×768 × 글자 1.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2261 | 레이아웃 | 1024×768 × 글자 1.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2262 | 레이아웃 | 1024×768 × 글자 1.3 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2263 | 레이아웃 | 1024×768 × 글자 1.3 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2264 | 레이아웃 | 1024×768 × 글자 1.3 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2265 | 레이아웃 | 1024×768 × 글자 1.3 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2266 | 레이아웃 | 1024×768 × 글자 1.3 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2267 | 레이아웃 | 1024×768 × 글자 1.3 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2268 | 레이아웃 | 1024×768 × 글자 1.3 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2269 | 레이아웃 | 1024×768 × 글자 1.3 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2270 | 레이아웃 | 1024×768 × 글자 2.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2271 | 레이아웃 | 1024×768 × 글자 2.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2272 | 레이아웃 | 1024×768 × 글자 2.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2273 | 레이아웃 | 1024×768 × 글자 2.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2274 | 레이아웃 | 1024×768 × 글자 2.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2275 | 레이아웃 | 1024×768 × 글자 2.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2276 | 레이아웃 | 1024×768 × 글자 2.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2277 | 레이아웃 | 1024×768 × 글자 2.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2278 | 레이아웃 | 852×393 가로 × 글자 1.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2279 | 레이아웃 | 852×393 가로 × 글자 1.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2280 | 레이아웃 | 852×393 가로 × 글자 1.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2281 | 레이아웃 | 852×393 가로 × 글자 1.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2282 | 레이아웃 | 852×393 가로 × 글자 1.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2283 | 레이아웃 | 852×393 가로 × 글자 1.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2284 | 레이아웃 | 852×393 가로 × 글자 1.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2285 | 레이아웃 | 852×393 가로 × 글자 1.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2286 | 레이아웃 | 852×393 가로 × 글자 1.3 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2287 | 레이아웃 | 852×393 가로 × 글자 1.3 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2288 | 레이아웃 | 852×393 가로 × 글자 1.3 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2289 | 레이아웃 | 852×393 가로 × 글자 1.3 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2290 | 레이아웃 | 852×393 가로 × 글자 1.3 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2291 | 레이아웃 | 852×393 가로 × 글자 1.3 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2292 | 레이아웃 | 852×393 가로 × 글자 1.3 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2293 | 레이아웃 | 852×393 가로 × 글자 1.3 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2294 | 레이아웃 | 852×393 가로 × 글자 2.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2295 | 레이아웃 | 852×393 가로 × 글자 2.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2296 | 레이아웃 | 852×393 가로 × 글자 2.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2297 | 레이아웃 | 852×393 가로 × 글자 2.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2298 | 레이아웃 | 852×393 가로 × 글자 2.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2299 | 레이아웃 | 852×393 가로 × 글자 2.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2300 | 레이아웃 | 852×393 가로 × 글자 2.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2301 | 레이아웃 | 852×393 가로 × 글자 2.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2302 | 레이아웃 | 667×375 가로 × 글자 1.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2303 | 레이아웃 | 667×375 가로 × 글자 1.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2304 | 레이아웃 | 667×375 가로 × 글자 1.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2305 | 레이아웃 | 667×375 가로 × 글자 1.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2306 | 레이아웃 | 667×375 가로 × 글자 1.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2307 | 레이아웃 | 667×375 가로 × 글자 1.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2308 | 레이아웃 | 667×375 가로 × 글자 1.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2309 | 레이아웃 | 667×375 가로 × 글자 1.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2310 | 레이아웃 | 667×375 가로 × 글자 1.3 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2311 | 레이아웃 | 667×375 가로 × 글자 1.3 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2312 | 레이아웃 | 667×375 가로 × 글자 1.3 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2313 | 레이아웃 | 667×375 가로 × 글자 1.3 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2314 | 레이아웃 | 667×375 가로 × 글자 1.3 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2315 | 레이아웃 | 667×375 가로 × 글자 1.3 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2316 | 레이아웃 | 667×375 가로 × 글자 1.3 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2317 | 레이아웃 | 667×375 가로 × 글자 1.3 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2318 | 레이아웃 | 667×375 가로 × 글자 2.0 × ko · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2319 | 레이아웃 | 667×375 가로 × 글자 2.0 × ko · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2320 | 레이아웃 | 667×375 가로 × 글자 2.0 × ko · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2321 | 레이아웃 | 667×375 가로 × 글자 2.0 × ko · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2322 | 레이아웃 | 667×375 가로 × 글자 2.0 × en · 메모 켜짐: 넘침 예외 없음 | SudokuPageState._layout | FIXED | sudoku_audit_page_test 매트릭스 (고치기 전 2배 12건 중 9건 넘침) |
| M1-2323 | 레이아웃 | 667×375 가로 × 글자 2.0 × en · 메모 켜짐: 판 ≤ 폭-32 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2324 | 레이아웃 | 667×375 가로 × 글자 2.0 × en · 메모 켜짐: 마지막 칸이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2325 | 레이아웃 | 667×375 가로 × 글자 2.0 × en · 메모 켜짐: 숫자판이 화면 안 | SudokuPageState._layout | OK | sudoku_audit_page_test 매트릭스 |
| M1-2326 | 레이아웃 | 393×852 × 1.0: 넘침 없음 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2327 | 레이아웃 | 393×852 × 1.0: 판 폭 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2328 | 레이아웃 | 393×852 × 1.0: 숫자판 화면 안 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2329 | 레이아웃 | 393×852 × 1.3: 넘침 없음 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2330 | 레이아웃 | 393×852 × 1.3: 판 폭 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2331 | 레이아웃 | 393×852 × 1.3: 숫자판 화면 안 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2332 | 레이아웃 | 375×667 × 1.0: 넘침 없음 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2333 | 레이아웃 | 375×667 × 1.0: 판 폭 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2334 | 레이아웃 | 375×667 × 1.0: 숫자판 화면 안 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2335 | 레이아웃 | 375×667 × 1.3: 넘침 없음 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2336 | 레이아웃 | 375×667 × 1.3: 판 폭 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2337 | 레이아웃 | 375×667 × 1.3: 숫자판 화면 안 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2338 | 레이아웃 | 320×568 × 1.0: 넘침 없음 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2339 | 레이아웃 | 320×568 × 1.0: 판 폭 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2340 | 레이아웃 | 320×568 × 1.0: 숫자판 화면 안 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2341 | 레이아웃 | 320×568 × 1.3: 넘침 없음 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2342 | 레이아웃 | 320×568 × 1.3: 판 폭 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2343 | 레이아웃 | 320×568 × 1.3: 숫자판 화면 안 | SudokuPageState._layout | OK | sudoku_page_test 크기 그룹 |
| M1-2344 | 접근성 | 칸 0 (1행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2345 | 엔진 | 칸 0 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2346 | 키보드 | 칸 0에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2347 | 키보드 | 칸 0에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2348 | 키보드 | 칸 0에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2349 | 키보드 | 칸 0에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2350 | 접근성 | 칸 1 (1행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2351 | 엔진 | 칸 1 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2352 | 키보드 | 칸 1에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2353 | 키보드 | 칸 1에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2354 | 키보드 | 칸 1에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2355 | 키보드 | 칸 1에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2356 | 접근성 | 칸 2 (1행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2357 | 엔진 | 칸 2 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2358 | 키보드 | 칸 2에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2359 | 키보드 | 칸 2에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2360 | 키보드 | 칸 2에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2361 | 키보드 | 칸 2에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2362 | 접근성 | 칸 3 (1행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2363 | 엔진 | 칸 3 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2364 | 키보드 | 칸 3에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2365 | 키보드 | 칸 3에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2366 | 키보드 | 칸 3에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2367 | 키보드 | 칸 3에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2368 | 접근성 | 칸 4 (1행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2369 | 엔진 | 칸 4 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2370 | 키보드 | 칸 4에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2371 | 키보드 | 칸 4에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2372 | 키보드 | 칸 4에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2373 | 키보드 | 칸 4에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2374 | 접근성 | 칸 5 (1행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2375 | 엔진 | 칸 5 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2376 | 키보드 | 칸 5에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2377 | 키보드 | 칸 5에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2378 | 키보드 | 칸 5에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2379 | 키보드 | 칸 5에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2380 | 접근성 | 칸 6 (1행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2381 | 엔진 | 칸 6 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2382 | 키보드 | 칸 6에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2383 | 키보드 | 칸 6에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2384 | 키보드 | 칸 6에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2385 | 키보드 | 칸 6에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2386 | 접근성 | 칸 7 (1행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2387 | 엔진 | 칸 7 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2388 | 키보드 | 칸 7에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2389 | 키보드 | 칸 7에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2390 | 키보드 | 칸 7에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2391 | 키보드 | 칸 7에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2392 | 접근성 | 칸 8 (1행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2393 | 엔진 | 칸 8 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2394 | 키보드 | 칸 8에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2395 | 키보드 | 칸 8에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2396 | 키보드 | 칸 8에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2397 | 키보드 | 칸 8에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2398 | 접근성 | 칸 9 (2행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2399 | 엔진 | 칸 9 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2400 | 키보드 | 칸 9에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2401 | 키보드 | 칸 9에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2402 | 키보드 | 칸 9에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2403 | 키보드 | 칸 9에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2404 | 접근성 | 칸 10 (2행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2405 | 엔진 | 칸 10 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2406 | 키보드 | 칸 10에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2407 | 키보드 | 칸 10에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2408 | 키보드 | 칸 10에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2409 | 키보드 | 칸 10에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2410 | 접근성 | 칸 11 (2행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2411 | 엔진 | 칸 11 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2412 | 키보드 | 칸 11에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2413 | 키보드 | 칸 11에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2414 | 키보드 | 칸 11에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2415 | 키보드 | 칸 11에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2416 | 접근성 | 칸 12 (2행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2417 | 엔진 | 칸 12 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2418 | 키보드 | 칸 12에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2419 | 키보드 | 칸 12에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2420 | 키보드 | 칸 12에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2421 | 키보드 | 칸 12에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2422 | 접근성 | 칸 13 (2행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2423 | 엔진 | 칸 13 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2424 | 키보드 | 칸 13에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2425 | 키보드 | 칸 13에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2426 | 키보드 | 칸 13에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2427 | 키보드 | 칸 13에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2428 | 접근성 | 칸 14 (2행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2429 | 엔진 | 칸 14 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2430 | 키보드 | 칸 14에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2431 | 키보드 | 칸 14에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2432 | 키보드 | 칸 14에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2433 | 키보드 | 칸 14에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2434 | 접근성 | 칸 15 (2행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2435 | 엔진 | 칸 15 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2436 | 키보드 | 칸 15에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2437 | 키보드 | 칸 15에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2438 | 키보드 | 칸 15에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2439 | 키보드 | 칸 15에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2440 | 접근성 | 칸 16 (2행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2441 | 엔진 | 칸 16 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2442 | 키보드 | 칸 16에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2443 | 키보드 | 칸 16에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2444 | 키보드 | 칸 16에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2445 | 키보드 | 칸 16에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2446 | 접근성 | 칸 17 (2행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2447 | 엔진 | 칸 17 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2448 | 키보드 | 칸 17에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2449 | 키보드 | 칸 17에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2450 | 키보드 | 칸 17에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2451 | 키보드 | 칸 17에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2452 | 접근성 | 칸 18 (3행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2453 | 엔진 | 칸 18 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2454 | 키보드 | 칸 18에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2455 | 키보드 | 칸 18에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2456 | 키보드 | 칸 18에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2457 | 키보드 | 칸 18에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2458 | 접근성 | 칸 19 (3행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2459 | 엔진 | 칸 19 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2460 | 키보드 | 칸 19에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2461 | 키보드 | 칸 19에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2462 | 키보드 | 칸 19에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2463 | 키보드 | 칸 19에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2464 | 접근성 | 칸 20 (3행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2465 | 엔진 | 칸 20 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2466 | 키보드 | 칸 20에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2467 | 키보드 | 칸 20에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2468 | 키보드 | 칸 20에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2469 | 키보드 | 칸 20에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2470 | 접근성 | 칸 21 (3행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2471 | 엔진 | 칸 21 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2472 | 키보드 | 칸 21에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2473 | 키보드 | 칸 21에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2474 | 키보드 | 칸 21에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2475 | 키보드 | 칸 21에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2476 | 접근성 | 칸 22 (3행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2477 | 엔진 | 칸 22 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2478 | 키보드 | 칸 22에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2479 | 키보드 | 칸 22에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2480 | 키보드 | 칸 22에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2481 | 키보드 | 칸 22에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2482 | 접근성 | 칸 23 (3행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2483 | 엔진 | 칸 23 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2484 | 키보드 | 칸 23에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2485 | 키보드 | 칸 23에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2486 | 키보드 | 칸 23에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2487 | 키보드 | 칸 23에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2488 | 접근성 | 칸 24 (3행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2489 | 엔진 | 칸 24 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2490 | 키보드 | 칸 24에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2491 | 키보드 | 칸 24에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2492 | 키보드 | 칸 24에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2493 | 키보드 | 칸 24에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2494 | 접근성 | 칸 25 (3행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2495 | 엔진 | 칸 25 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2496 | 키보드 | 칸 25에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2497 | 키보드 | 칸 25에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2498 | 키보드 | 칸 25에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2499 | 키보드 | 칸 25에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2500 | 접근성 | 칸 26 (3행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2501 | 엔진 | 칸 26 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2502 | 키보드 | 칸 26에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2503 | 키보드 | 칸 26에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2504 | 키보드 | 칸 26에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2505 | 키보드 | 칸 26에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2506 | 접근성 | 칸 27 (4행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2507 | 엔진 | 칸 27 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2508 | 키보드 | 칸 27에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2509 | 키보드 | 칸 27에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2510 | 키보드 | 칸 27에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2511 | 키보드 | 칸 27에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2512 | 접근성 | 칸 28 (4행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2513 | 엔진 | 칸 28 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2514 | 키보드 | 칸 28에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2515 | 키보드 | 칸 28에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2516 | 키보드 | 칸 28에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2517 | 키보드 | 칸 28에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2518 | 접근성 | 칸 29 (4행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2519 | 엔진 | 칸 29 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2520 | 키보드 | 칸 29에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2521 | 키보드 | 칸 29에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2522 | 키보드 | 칸 29에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2523 | 키보드 | 칸 29에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2524 | 접근성 | 칸 30 (4행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2525 | 엔진 | 칸 30 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2526 | 키보드 | 칸 30에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2527 | 키보드 | 칸 30에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2528 | 키보드 | 칸 30에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2529 | 키보드 | 칸 30에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2530 | 접근성 | 칸 31 (4행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2531 | 엔진 | 칸 31 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2532 | 키보드 | 칸 31에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2533 | 키보드 | 칸 31에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2534 | 키보드 | 칸 31에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2535 | 키보드 | 칸 31에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2536 | 접근성 | 칸 32 (4행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2537 | 엔진 | 칸 32 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2538 | 키보드 | 칸 32에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2539 | 키보드 | 칸 32에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2540 | 키보드 | 칸 32에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2541 | 키보드 | 칸 32에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2542 | 접근성 | 칸 33 (4행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2543 | 엔진 | 칸 33 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2544 | 키보드 | 칸 33에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2545 | 키보드 | 칸 33에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2546 | 키보드 | 칸 33에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2547 | 키보드 | 칸 33에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2548 | 접근성 | 칸 34 (4행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2549 | 엔진 | 칸 34 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2550 | 키보드 | 칸 34에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2551 | 키보드 | 칸 34에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2552 | 키보드 | 칸 34에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2553 | 키보드 | 칸 34에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2554 | 접근성 | 칸 35 (4행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2555 | 엔진 | 칸 35 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2556 | 키보드 | 칸 35에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2557 | 키보드 | 칸 35에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2558 | 키보드 | 칸 35에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2559 | 키보드 | 칸 35에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2560 | 접근성 | 칸 36 (5행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2561 | 엔진 | 칸 36 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2562 | 키보드 | 칸 36에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2563 | 키보드 | 칸 36에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2564 | 키보드 | 칸 36에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2565 | 키보드 | 칸 36에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2566 | 접근성 | 칸 37 (5행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2567 | 엔진 | 칸 37 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2568 | 키보드 | 칸 37에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2569 | 키보드 | 칸 37에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2570 | 키보드 | 칸 37에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2571 | 키보드 | 칸 37에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2572 | 접근성 | 칸 38 (5행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2573 | 엔진 | 칸 38 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2574 | 키보드 | 칸 38에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2575 | 키보드 | 칸 38에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2576 | 키보드 | 칸 38에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2577 | 키보드 | 칸 38에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2578 | 접근성 | 칸 39 (5행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2579 | 엔진 | 칸 39 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2580 | 키보드 | 칸 39에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2581 | 키보드 | 칸 39에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2582 | 키보드 | 칸 39에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2583 | 키보드 | 칸 39에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2584 | 접근성 | 칸 40 (5행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2585 | 엔진 | 칸 40 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2586 | 키보드 | 칸 40에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2587 | 키보드 | 칸 40에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2588 | 키보드 | 칸 40에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2589 | 키보드 | 칸 40에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2590 | 접근성 | 칸 41 (5행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2591 | 엔진 | 칸 41 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2592 | 키보드 | 칸 41에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2593 | 키보드 | 칸 41에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2594 | 키보드 | 칸 41에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2595 | 키보드 | 칸 41에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2596 | 접근성 | 칸 42 (5행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2597 | 엔진 | 칸 42 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2598 | 키보드 | 칸 42에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2599 | 키보드 | 칸 42에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2600 | 키보드 | 칸 42에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2601 | 키보드 | 칸 42에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2602 | 접근성 | 칸 43 (5행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2603 | 엔진 | 칸 43 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2604 | 키보드 | 칸 43에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2605 | 키보드 | 칸 43에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2606 | 키보드 | 칸 43에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2607 | 키보드 | 칸 43에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2608 | 접근성 | 칸 44 (5행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2609 | 엔진 | 칸 44 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2610 | 키보드 | 칸 44에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2611 | 키보드 | 칸 44에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2612 | 키보드 | 칸 44에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2613 | 키보드 | 칸 44에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2614 | 접근성 | 칸 45 (6행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2615 | 엔진 | 칸 45 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2616 | 키보드 | 칸 45에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2617 | 키보드 | 칸 45에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2618 | 키보드 | 칸 45에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2619 | 키보드 | 칸 45에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2620 | 접근성 | 칸 46 (6행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2621 | 엔진 | 칸 46 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2622 | 키보드 | 칸 46에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2623 | 키보드 | 칸 46에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2624 | 키보드 | 칸 46에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2625 | 키보드 | 칸 46에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2626 | 접근성 | 칸 47 (6행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2627 | 엔진 | 칸 47 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2628 | 키보드 | 칸 47에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2629 | 키보드 | 칸 47에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2630 | 키보드 | 칸 47에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2631 | 키보드 | 칸 47에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2632 | 접근성 | 칸 48 (6행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2633 | 엔진 | 칸 48 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2634 | 키보드 | 칸 48에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2635 | 키보드 | 칸 48에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2636 | 키보드 | 칸 48에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2637 | 키보드 | 칸 48에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2638 | 접근성 | 칸 49 (6행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2639 | 엔진 | 칸 49 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2640 | 키보드 | 칸 49에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2641 | 키보드 | 칸 49에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2642 | 키보드 | 칸 49에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2643 | 키보드 | 칸 49에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2644 | 접근성 | 칸 50 (6행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2645 | 엔진 | 칸 50 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2646 | 키보드 | 칸 50에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2647 | 키보드 | 칸 50에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2648 | 키보드 | 칸 50에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2649 | 키보드 | 칸 50에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2650 | 접근성 | 칸 51 (6행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2651 | 엔진 | 칸 51 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2652 | 키보드 | 칸 51에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2653 | 키보드 | 칸 51에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2654 | 키보드 | 칸 51에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2655 | 키보드 | 칸 51에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2656 | 접근성 | 칸 52 (6행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2657 | 엔진 | 칸 52 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2658 | 키보드 | 칸 52에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2659 | 키보드 | 칸 52에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2660 | 키보드 | 칸 52에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2661 | 키보드 | 칸 52에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2662 | 접근성 | 칸 53 (6행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2663 | 엔진 | 칸 53 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2664 | 키보드 | 칸 53에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2665 | 키보드 | 칸 53에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2666 | 키보드 | 칸 53에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2667 | 키보드 | 칸 53에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2668 | 접근성 | 칸 54 (7행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2669 | 엔진 | 칸 54 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2670 | 키보드 | 칸 54에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2671 | 키보드 | 칸 54에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2672 | 키보드 | 칸 54에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2673 | 키보드 | 칸 54에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2674 | 접근성 | 칸 55 (7행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2675 | 엔진 | 칸 55 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2676 | 키보드 | 칸 55에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2677 | 키보드 | 칸 55에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2678 | 키보드 | 칸 55에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2679 | 키보드 | 칸 55에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2680 | 접근성 | 칸 56 (7행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2681 | 엔진 | 칸 56 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2682 | 키보드 | 칸 56에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2683 | 키보드 | 칸 56에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2684 | 키보드 | 칸 56에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2685 | 키보드 | 칸 56에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2686 | 접근성 | 칸 57 (7행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2687 | 엔진 | 칸 57 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2688 | 키보드 | 칸 57에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2689 | 키보드 | 칸 57에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2690 | 키보드 | 칸 57에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2691 | 키보드 | 칸 57에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2692 | 접근성 | 칸 58 (7행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2693 | 엔진 | 칸 58 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2694 | 키보드 | 칸 58에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2695 | 키보드 | 칸 58에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2696 | 키보드 | 칸 58에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2697 | 키보드 | 칸 58에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2698 | 접근성 | 칸 59 (7행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2699 | 엔진 | 칸 59 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2700 | 키보드 | 칸 59에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2701 | 키보드 | 칸 59에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2702 | 키보드 | 칸 59에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2703 | 키보드 | 칸 59에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2704 | 접근성 | 칸 60 (7행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2705 | 엔진 | 칸 60 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2706 | 키보드 | 칸 60에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2707 | 키보드 | 칸 60에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2708 | 키보드 | 칸 60에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2709 | 키보드 | 칸 60에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2710 | 접근성 | 칸 61 (7행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2711 | 엔진 | 칸 61 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2712 | 키보드 | 칸 61에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2713 | 키보드 | 칸 61에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2714 | 키보드 | 칸 61에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2715 | 키보드 | 칸 61에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2716 | 접근성 | 칸 62 (7행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2717 | 엔진 | 칸 62 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2718 | 키보드 | 칸 62에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2719 | 키보드 | 칸 62에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2720 | 키보드 | 칸 62에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2721 | 키보드 | 칸 62에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2722 | 접근성 | 칸 63 (8행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2723 | 엔진 | 칸 63 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2724 | 키보드 | 칸 63에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2725 | 키보드 | 칸 63에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2726 | 키보드 | 칸 63에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2727 | 키보드 | 칸 63에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2728 | 접근성 | 칸 64 (8행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2729 | 엔진 | 칸 64 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2730 | 키보드 | 칸 64에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2731 | 키보드 | 칸 64에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2732 | 키보드 | 칸 64에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2733 | 키보드 | 칸 64에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2734 | 접근성 | 칸 65 (8행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2735 | 엔진 | 칸 65 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2736 | 키보드 | 칸 65에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2737 | 키보드 | 칸 65에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2738 | 키보드 | 칸 65에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2739 | 키보드 | 칸 65에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2740 | 접근성 | 칸 66 (8행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2741 | 엔진 | 칸 66 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2742 | 키보드 | 칸 66에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2743 | 키보드 | 칸 66에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2744 | 키보드 | 칸 66에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2745 | 키보드 | 칸 66에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2746 | 접근성 | 칸 67 (8행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2747 | 엔진 | 칸 67 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2748 | 키보드 | 칸 67에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2749 | 키보드 | 칸 67에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2750 | 키보드 | 칸 67에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2751 | 키보드 | 칸 67에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2752 | 접근성 | 칸 68 (8행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2753 | 엔진 | 칸 68 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2754 | 키보드 | 칸 68에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2755 | 키보드 | 칸 68에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2756 | 키보드 | 칸 68에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2757 | 키보드 | 칸 68에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2758 | 접근성 | 칸 69 (8행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2759 | 엔진 | 칸 69 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2760 | 키보드 | 칸 69에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2761 | 키보드 | 칸 69에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2762 | 키보드 | 칸 69에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2763 | 키보드 | 칸 69에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2764 | 접근성 | 칸 70 (8행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2765 | 엔진 | 칸 70 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2766 | 키보드 | 칸 70에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2767 | 키보드 | 칸 70에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2768 | 키보드 | 칸 70에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2769 | 키보드 | 칸 70에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2770 | 접근성 | 칸 71 (8행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2771 | 엔진 | 칸 71 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2772 | 키보드 | 칸 71에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2773 | 키보드 | 칸 71에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2774 | 키보드 | 칸 71에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2775 | 키보드 | 칸 71에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2776 | 접근성 | 칸 72 (9행 1열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2777 | 엔진 | 칸 72 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2778 | 키보드 | 칸 72에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2779 | 키보드 | 칸 72에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2780 | 키보드 | 칸 72에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2781 | 키보드 | 칸 72에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2782 | 접근성 | 칸 73 (9행 2열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2783 | 엔진 | 칸 73 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2784 | 키보드 | 칸 73에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2785 | 키보드 | 칸 73에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2786 | 키보드 | 칸 73에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2787 | 키보드 | 칸 73에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2788 | 접근성 | 칸 74 (9행 3열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2789 | 엔진 | 칸 74 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2790 | 키보드 | 칸 74에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2791 | 키보드 | 칸 74에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2792 | 키보드 | 칸 74에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2793 | 키보드 | 칸 74에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2794 | 접근성 | 칸 75 (9행 4열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2795 | 엔진 | 칸 75 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2796 | 키보드 | 칸 75에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2797 | 키보드 | 칸 75에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2798 | 키보드 | 칸 75에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2799 | 키보드 | 칸 75에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2800 | 접근성 | 칸 76 (9행 5열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2801 | 엔진 | 칸 76 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2802 | 키보드 | 칸 76에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2803 | 키보드 | 칸 76에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2804 | 키보드 | 칸 76에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2805 | 키보드 | 칸 76에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2806 | 접근성 | 칸 77 (9행 6열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2807 | 엔진 | 칸 77 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2808 | 키보드 | 칸 77에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2809 | 키보드 | 칸 77에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2810 | 키보드 | 칸 77에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2811 | 키보드 | 칸 77에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2812 | 접근성 | 칸 78 (9행 7열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2813 | 엔진 | 칸 78 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2814 | 키보드 | 칸 78에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2815 | 키보드 | 칸 78에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2816 | 키보드 | 칸 78에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2817 | 키보드 | 칸 78에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2818 | 접근성 | 칸 79 (9행 8열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2819 | 엔진 | 칸 79 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2820 | 키보드 | 칸 79에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2821 | 키보드 | 칸 79에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2822 | 키보드 | 칸 79에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2823 | 키보드 | 칸 79에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2824 | 접근성 | 칸 80 (9행 9열) 라벨 존재·행열 번호 | _Cell Semantics | OK | sudoku_page_test "칸 81개 모두 화면 읽기 라벨" |
| M1-2825 | 엔진 | 칸 80 boxOf·peers 20칸 = 단순 정의 | sudokuPeers | OK | sudoku_audit_test "81칸 모두 boxOf·sudokuPeers" |
| M1-2826 | 키보드 | 칸 80에서 ↑: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2827 | 키보드 | 칸 80에서 ↓: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2828 | 키보드 | 칸 80에서 ←: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2829 | 키보드 | 칸 80에서 →: 한 칸 이동/가장자리 멈춤 | SudokuPageState._onKey | OK | sudoku_audit_page_test "81칸 × 4방향" |
| M1-2830 | 접근성 | 칸 내용 "처음 숫자" 라벨 (ko) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2831 | 접근성 | 칸 내용 "처음 숫자" 라벨 (en) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2832 | 접근성 | 칸 내용 "내 숫자" 라벨 (ko) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2833 | 접근성 | 칸 내용 "내 숫자" 라벨 (en) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2834 | 접근성 | 칸 내용 "틀린 숫자" 라벨 (ko) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2835 | 접근성 | 칸 내용 "틀린 숫자" 라벨 (en) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2836 | 접근성 | 칸 내용 "빈칸" 라벨 (ko) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2837 | 접근성 | 칸 내용 "빈칸" 라벨 (en) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2838 | 접근성 | 칸 내용 "메모" 라벨 (ko) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2839 | 접근성 | 칸 내용 "메모" 라벨 (en) | sudokuCellSemantics | OK | sudoku_page_test(ko/영어 라벨) + 코드 읽기 |
| M1-2840 | 접근성 | 숫자판 1 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2841 | 접근성 | 숫자판 1 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2842 | 접근성 | 숫자판 2 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2843 | 접근성 | 숫자판 2 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2844 | 접근성 | 숫자판 3 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2845 | 접근성 | 숫자판 3 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2846 | 접근성 | 숫자판 4 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2847 | 접근성 | 숫자판 4 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2848 | 접근성 | 숫자판 5 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2849 | 접근성 | 숫자판 5 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2850 | 접근성 | 숫자판 6 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2851 | 접근성 | 숫자판 6 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2852 | 접근성 | 숫자판 7 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2853 | 접근성 | 숫자판 7 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2854 | 접근성 | 숫자판 8 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2855 | 접근성 | 숫자판 8 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2856 | 접근성 | 숫자판 9 라벨(넣기), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2857 | 접근성 | 숫자판 9 라벨(메모), 다 쓰면 enabled=false | NumberPad | OK | sudoku_page_test 메모/다 쓴 숫자 + 코드 읽기 |
| M1-2858 | 흐름 | 새 게임(05 시작): 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2859 | 흐름 | 새 게임(05 시작): 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2860 | 흐름 | 새 게임(05 시작): 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2861 | 흐름 | 새 게임(05 시작): 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2862 | 흐름 | 새 게임(05 시작): 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2863 | 흐름 | 새 게임(05 시작): 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2864 | 흐름 | 새 게임(05 시작): 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2865 | 흐름 | 새 게임(05 시작): l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2866 | 흐름 | 이어 하기: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2867 | 흐름 | 이어 하기: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2868 | 흐름 | 이어 하기: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2869 | 흐름 | 이어 하기: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2870 | 흐름 | 이어 하기: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2871 | 흐름 | 이어 하기: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2872 | 흐름 | 이어 하기: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2873 | 흐름 | 이어 하기: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2874 | 흐름 | 손상 저장 이어 하기: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2875 | 흐름 | 손상 저장 이어 하기: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2876 | 흐름 | 손상 저장 이어 하기: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2877 | 흐름 | 손상 저장 이어 하기: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2878 | 흐름 | 손상 저장 이어 하기: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2879 | 흐름 | 손상 저장 이어 하기: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2880 | 흐름 | 손상 저장 이어 하기: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2881 | 흐름 | 손상 저장 이어 하기: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2882 | 흐름 | 뒤로: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2883 | 흐름 | 뒤로: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2884 | 흐름 | 뒤로: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2885 | 흐름 | 뒤로: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2886 | 흐름 | 뒤로: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2887 | 흐름 | 뒤로: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2888 | 흐름 | 뒤로: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2889 | 흐름 | 뒤로: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2890 | 흐름 | ‖ → 계속하기: 저장 내용 = 엔진 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2891 | 흐름 | ‖ → 계속하기: 시계 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2892 | 흐름 | ‖ → 계속하기: 예외 없음 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2893 | 흐름 | ‖ → 계속하기: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2894 | 흐름 | ‖ → 계속하기: 피드백 호출 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2895 | 흐름 | ‖ → 계속하기: 기록 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2896 | 흐름 | ‖ → 계속하기: 접근성 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2897 | 흐름 | ‖ → 계속하기: l10n | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2898 | 흐름 | ‖ → 새 게임 → 05: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2899 | 흐름 | ‖ → 새 게임 → 05: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2900 | 흐름 | ‖ → 새 게임 → 05: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2901 | 흐름 | ‖ → 새 게임 → 05: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2902 | 흐름 | ‖ → 새 게임 → 05: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2903 | 흐름 | ‖ → 새 게임 → 05: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2904 | 흐름 | ‖ → 새 게임 → 05: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2905 | 흐름 | ‖ → 새 게임 → 05: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2906 | 흐름 | ‖ → 목록으로: 저장 내용 = 엔진 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2907 | 흐름 | ‖ → 목록으로: 시계 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2908 | 흐름 | ‖ → 목록으로: 예외 없음 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2909 | 흐름 | ‖ → 목록으로: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2910 | 흐름 | ‖ → 목록으로: 피드백 호출 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2911 | 흐름 | ‖ → 목록으로: 기록 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2912 | 흐름 | ‖ → 목록으로: 접근성 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2913 | 흐름 | ‖ → 목록으로: l10n | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2914 | 흐름 | 결과 → 목록으로: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2915 | 흐름 | 결과 → 목록으로: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2916 | 흐름 | 결과 → 목록으로: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2917 | 흐름 | 결과 → 목록으로: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2918 | 흐름 | 결과 → 목록으로: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2919 | 흐름 | 결과 → 목록으로: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2920 | 흐름 | 결과 → 목록으로: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2921 | 흐름 | 결과 → 목록으로: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2922 | 흐름 | 결과 → 새 게임 → 05: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2923 | 흐름 | 결과 → 새 게임 → 05: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2924 | 흐름 | 결과 → 새 게임 → 05: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2925 | 흐름 | 결과 → 새 게임 → 05: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2926 | 흐름 | 결과 → 새 게임 → 05: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2927 | 흐름 | 결과 → 새 게임 → 05: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2928 | 흐름 | 결과 → 새 게임 → 05: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2929 | 흐름 | 결과 → 새 게임 → 05: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2930 | 흐름 | 앱 숨김: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2931 | 흐름 | 앱 숨김: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2932 | 흐름 | 앱 숨김: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2933 | 흐름 | 앱 숨김: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2934 | 흐름 | 앱 숨김: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2935 | 흐름 | 앱 숨김: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2936 | 흐름 | 앱 숨김: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2937 | 흐름 | 앱 숨김: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2938 | 흐름 | 앱 돌아옴(04): 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2939 | 흐름 | 앱 돌아옴(04): 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2940 | 흐름 | 앱 돌아옴(04): 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2941 | 흐름 | 앱 돌아옴(04): 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2942 | 흐름 | 앱 돌아옴(04): 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2943 | 흐름 | 앱 돌아옴(04): 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2944 | 흐름 | 앱 돌아옴(04): 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2945 | 흐름 | 앱 돌아옴(04): l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2946 | 흐름 | 빠른 연타(pump 없이 40번): 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2947 | 흐름 | 빠른 연타(pump 없이 40번): 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2948 | 흐름 | 빠른 연타(pump 없이 40번): 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2949 | 흐름 | 빠른 연타(pump 없이 40번): 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2950 | 흐름 | 빠른 연타(pump 없이 40번): 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2951 | 흐름 | 빠른 연타(pump 없이 40번): 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2952 | 흐름 | 빠른 연타(pump 없이 40번): 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2953 | 흐름 | 빠른 연타(pump 없이 40번): l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2954 | 흐름 | 키보드 숫자: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2955 | 흐름 | 키보드 숫자: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2956 | 흐름 | 키보드 숫자: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2957 | 흐름 | 키보드 숫자: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2958 | 흐름 | 키보드 숫자: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2959 | 흐름 | 키보드 숫자: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2960 | 흐름 | 키보드 숫자: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2961 | 흐름 | 키보드 숫자: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2962 | 흐름 | 키보드 Backspace/Delete: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2963 | 흐름 | 키보드 Backspace/Delete: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2964 | 흐름 | 키보드 Backspace/Delete: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2965 | 흐름 | 키보드 Backspace/Delete: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2966 | 흐름 | 키보드 Backspace/Delete: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2967 | 흐름 | 키보드 Backspace/Delete: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2968 | 흐름 | 키보드 Backspace/Delete: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2969 | 흐름 | 키보드 Backspace/Delete: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2970 | 흐름 | 키 반복(KeyRepeat): 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2971 | 흐름 | 키 반복(KeyRepeat): 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2972 | 흐름 | 키 반복(KeyRepeat): 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2973 | 흐름 | 키 반복(KeyRepeat): 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2974 | 흐름 | 키 반복(KeyRepeat): 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2975 | 흐름 | 키 반복(KeyRepeat): 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2976 | 흐름 | 키 반복(KeyRepeat): 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2977 | 흐름 | 키 반복(KeyRepeat): l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2978 | 흐름 | 메모 모드 키보드: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2979 | 흐름 | 메모 모드 키보드: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2980 | 흐름 | 메모 모드 키보드: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2981 | 흐름 | 메모 모드 키보드: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2982 | 흐름 | 메모 모드 키보드: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2983 | 흐름 | 메모 모드 키보드: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2984 | 흐름 | 메모 모드 키보드: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2985 | 흐름 | 메모 모드 키보드: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2986 | 흐름 | 규칙 시트(?): 저장 내용 = 엔진 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2987 | 흐름 | 규칙 시트(?): 시계 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2988 | 흐름 | 규칙 시트(?): 예외 없음 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2989 | 흐름 | 규칙 시트(?): 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2990 | 흐름 | 규칙 시트(?): 피드백 호출 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2991 | 흐름 | 규칙 시트(?): 기록 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2992 | 흐름 | 규칙 시트(?): 접근성 | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2993 | 흐름 | 규칙 시트(?): l10n | SudokuPage | OK | 코드 읽기(GameScaffold M0 흐름 재사용, M0 테스트로 고정) |
| M1-2994 | 흐름 | 결과 카드 중 앱 숨김: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2995 | 흐름 | 결과 카드 중 앱 숨김: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2996 | 흐름 | 결과 카드 중 앱 숨김: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2997 | 흐름 | 결과 카드 중 앱 숨김: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2998 | 흐름 | 결과 카드 중 앱 숨김: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-2999 | 흐름 | 결과 카드 중 앱 숨김: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3000 | 흐름 | 결과 카드 중 앱 숨김: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3001 | 흐름 | 결과 카드 중 앱 숨김: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3002 | 흐름 | 언어 en: 저장 내용 = 엔진 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3003 | 흐름 | 언어 en: 시계 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3004 | 흐름 | 언어 en: 예외 없음 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3005 | 흐름 | 언어 en: 끝난 판 입력 막힘(isOver) | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3006 | 흐름 | 언어 en: 피드백 호출 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3007 | 흐름 | 언어 en: 기록 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3008 | 흐름 | 언어 en: 접근성 | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3009 | 흐름 | 언어 en: l10n | SudokuPage | OK | 위젯 테스트(sudoku_page_test/sudoku_audit_page_test) |
| M1-3010 | 보안 | 네트워크·http 사용 없음 | lib/src/games/sudoku | OK | grep http/Socket 없음 |
| M1-3011 | 보안 | 새 패키지 없음(pubspec 변경 없음) | pubspec.yaml | OK | git diff |
| M1-3012 | 보안 | 저장 JSON 크기 최악 < 64KB(256KB 한도 안) | toJson | OK | sudoku_engine_test 최악 크기 2건 |
| M1-3013 | 보안 | undo 300단위 저장 → 최근 200만(메모리 폭주 없음) | _parseUndo | OK | 엔진 테스트 + 퍼징 |
| M1-3014 | 보안 | fromJson 모든 형 검사/try 안 | fromJson | OK | 코드 읽기 + 퍼징 |
| M1-3015 | 보안 | 재귀 깊이 ≤ 81(풀이기·완성판) | countSolutions/randomSolution | OK | 코드 읽기 |
| M1-3016 | 보안 | Random seed 범위 nextInt(1<<32) 허용 최댓값 | SudokuPageState._start | OK | dart:math 문서(1..2^32) |
| M1-3017 | 개인정보 | 저장에 개인 정보 없음(판·시간만) | SavedGame.state | OK | 코드 읽기 |
| M1-3018 | 개인정보 | debugPrint에 판 내용 없음 | sudoku/* | OK | grep debugPrint 없음 |
| M1-3019 | MIE | 광고·가입·추적 없음 | diff 전체 | OK | 코드 읽기 |
| M1-3020 | 상표 | 다른 게임 상표 이름 없음(스도쿠는 일반 이름) | diff 전체 | OK | grep 테트리스/2048/마인스위퍼/오델로 |
| M1-3021 | 상표 | 숫자 퍼즐 고유 그림·로고 없음 | sudoku_board | OK | 코드 읽기 |
| M1-3022 | 빌드 | dart format 0 changed | lib test integration_test | OK | 실행 |
| M1-3023 | 빌드 | flutter analyze No issues | 전체 | OK | 실행 |
| M1-3024 | 빌드 | flutter gen-l10n 후 diff 없음 | l10n | OK | 실행 |
| M1-3025 | 빌드 | flutter test 전부 통과 | test | OK | 실행 |
| M1-3026 | 빌드 | Linux 통합 테스트 2개 통과(xvfb) | integration_test | OK | 실행 |
| M1-3027 | 빌드 | 엔진·생성기 flutter import 없음 | source_rules_test | OK | 테스트 |
| M1-3028 | 빌드 | Color(0x..) 직접 사용 없음 | sudoku/* | OK | grep + source_rules_test |
| M1-3029 | l10n | 새 키 13개 en/ko 같음 | arb | OK | l10n_test |
| M1-3030 | l10n | 자리표시자 형(int/String) 계획 B-8과 같음 | arb | OK | 코드 읽기 |
| M1-3031 | 디자인 | 판 x 16.5, 폭 360, 칸 40 | Figma 10 3:2 | OK | sudoku_audit_page_test 배치 + get_screenshot 비교 |
| M1-3032 | 디자인 | 판→도구 22, 도구→숫자판 29, 숫자판 높이 56 | Figma 10 | OK | sudoku_audit_page_test 배치 |
| M1-3033 | 디자인 | 선택 칸 divider, 같은 줄·열·상자 surface, 같은 숫자 강조 없음 | Figma 10 | OK | sudoku_page_test + 스크린샷 |
| M1-3034 | 디자인 | 처음 숫자 ink, 내 숫자 blue, 틀림 red | Figma 10 | OK | sudoku_page_test |
| M1-3035 | 디자인 | 메모 3×3 자리(2 위 가운데, 5 가운데, 7 왼쪽 아래) | Figma 10 (7,3) 칸 | OK | 스크린샷 + 코드 읽기 |
| M1-3036 | 디자인 | 굵은 선 1.5 ink, 얇은 선 0.5 border, 바깥 모서리 2 | _GridPainter | OK | 코드 읽기 + 스크린샷 |
| M1-3037 | 디자인 | 메모 켜짐 surface 바탕 + 먹색 글자 | ToolButton | OK | a11y_test + sudoku_page_test |
| M1-3038 | 디자인 | 다 쓴 숫자 border 색 | NumberPad | OK | sudoku_page_test |
| M1-3039 | 디자인 | 안내 문구 13 sub, 2줄 줄임 | GameScaffold.hint | OK | 코드 읽기 |
| M1-3040 | 디자인 | 시트 03~06 문구·흐름(M0 위젯 재사용) | Figma 5:2/5:133/5:262/5:347 | OK | M0 테스트 + 흐름 테스트 |
| M1-3041 | 디자인 | 메모 켜짐 글자 "메모 켜짐"(Figma "메모 켜기") | ToolButton | NOTE | 계획 A-9의 의도된 차이 |
| M1-3042 | 성능 | 판 RepaintBoundary, 선은 painter 하나 | SudokuBoard | OK | 코드 읽기 |
| M1-3043 | 성능 | 생성 메인 isolate 동기, 최악 < 250ms | generateSudoku | OK | seed 0~99 측정 |
| M1-3044 | 접근성 | 숫자판 버튼 폭 40 < 48(높이 56) | NumberPad | NOTE | 계획 A-8: M5 예외 기록 |
| M1-3045 | 접근성 | blue #5CA2F0 / 흰 바탕 대비 약 2.7:1 | 내 숫자 글자 | NOTE | Figma 색 유지, 22pt 글자, M5에서 다시 |
| M1-3046 | 접근성 | 틀림을 색만으로 알리지 않음(라벨 "틀림") | sudokuCellSemantics | OK | sudoku_page_test |
| M1-3047 | 접근성 | 도구 버튼 Semantics enabled/toggled | ToolButton | OK | a11y_test |
| M1-3048 | 버그 | 같은 숫자 다시 눌러 지울 때도 place() 피드백 | SudokuPageState._digit | NOTE | 작은 차이, 동작 문제 없음 |
| M1-3049 | 버그 | 다 쓴 숫자 d가 들어간 틀린 칸은 d로 지울 수 없음(지우기 버튼으로 가능) | SudokuEngine.input | NOTE | 계획 B-3대로 isDigitDone이면 무시 |
| M1-3050 | 버그 | 결과 전 저장과 delete 순서(저장 먼저 시작) | _finish | OK | SaveStore.save가 setString을 바로 부름 + 결과 카드 중 숨김 테스트 |
| M1-3051 | 버그 | 되살린 판의 undo 칸이 처음 숫자 칸이면 undo만 비움 | _parseUndo | OK | 엔진 테스트 + 퍼징 |
| M1-3052 | 버그 | 도구 줄 높이 계산이 실제보다 6 작음(36+글자 → 42+글자) | _layout | FIXED | 글자 2배에서 넘침, sudoku_audit_page_test "× 2.0" |
| M1-3053 | 버그 | 도구 줄이 큰 글자에서 폭 넘침 | _layout | FIXED | FittedBox(scaleDown), sudoku_audit_page_test "× 2.0" |
