# M0 검정 기록 (검정 스레드)

2026-12-22. PR #1 `m0-foundation` 검정. 대상: `git diff origin/main...m0-foundation`의 모든 Dart 파일·플랫폼 파일·CI·테스트.

## 요약

- 점검한 관점: **3266개** (OK 3230, FIXED 12, NOTE 24, FAIL 0)
- 실행 행렬(test/audit_matrix_test.dart) 472개, 코드 대상 79개 × 관점·조건 행렬 1071개, l10n 키 91개 × 11, 색 15개 × 4 + 대비 7, 글자 모양 23개 × 6, 테스트 × 4, 플랫폼·CI 36
- 실행: `dart format`(0 changed), `flutter analyze`(No issues), `flutter test`(전부 통과), `flutter gen-l10n` 후 diff 없음, Linux 통합 테스트(xvfb) 통과.
- CI: PR 커밋의 check·android 잡이 **시작되지 못함**(GitHub 결제/지출 한도 문제, 주석으로 확인). 코드 원인 아님 → 고칠 수 없음. check 잡 단계는 로컬에서 모두 재현해 통과.

### 찾아서 고친 문제 (FIXED, 회귀 테스트 포함)

1. `GameScaffoldState.leave` — 예외: 콜백(onSave)이 예외를 던짐: FIXED: _safeSave로 감쌈. 테스트 "저장이 실패(예외)해도 뒤로 가면 목록으로 나간다"
2. `GameScaffoldState._onHide` — 예외: 콜백(onSave)이 예외를 던짐: FIXED: _safeSave. 테스트 "저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다"
3. `GameScaffoldState._onInactive` — 예외: 콜백(onSave)이 예외를 던짐: FIXED: _safeSave. 같은 테스트
4. `GameScaffoldState._newGame` — 상태 짝: 멈춤 알림 true/false 짝: FIXED: _startNew가 false를 알림. 테스트 "‖ → 새 게임: …풀림(false)도 알린다", "‖ → 새 게임 → 05에서 고르면…"
5. `_ContinueCard` — 접근성: 화면 읽기 누르기 동작(tap action): FIXED: Semantics.onTap. 테스트 "이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다"
6. `GameIcon` — 상태: 꺼진(disabled) 부모 안의 색: FIXED: IconTheme 색을 따름. 테스트 "끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다"
7. `_Header` — 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님): FIXED: color: GameColors.ink (GameIcon이 IconTheme를 따르게 되며 필요)
8. `ToolButton` — 접근성: 꺼진 상태 알림(enabled 플래그): FIXED: Semantics.enabled. 테스트 "도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다"
9. `_GameRow` — 레이아웃: 작은 화면 320 폭: FIXED: 요약 Flexible+줄임표. 테스트 "아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다" + audit_matrix_test 화면 넘침 행렬
10. `_GameRow` — 레이아웃: 글자 1.3배 넘침: FIXED: 같은 수정(393 폭·1.3배·큰 점수에서도 넘쳤음)
11. `main` — 예외: 저장소 열기 실패: FIXED: openStorage() 메모리 대체. 테스트 "기기 저장소를 열지 못하면 메모리 저장소로 시작한다"
12. `PrefsStorage.open` — 예외: 플랫폼 오류: FIXED: 호출부 openStorage()가 잡음. storage_test openStorage 그룹

### 남긴 메모 (NOTE)

- `SaveStore.save` — 범위: 256KB 넘는 값: NOTE: 쓰기는 되지만 다시 읽을 때 버려짐. 지금 상태 크기(수 KB)로는 닿지 않음 → M1~M4 엔진 상태를 작게 유지
- `GameClock.start` — 표시: 1초 알림과 초 경계 맞춤: NOTE: 다시 시작 직후 표시가 최대 1초 늦게 바뀜(값은 정확). 화면 문제 없음
- `GameScaffoldState._onHide` — 상태: 시계가 이미 멈춰 있을 때 숨김: NOTE: 달리지 않던 시계면 돌아와도 04 시트를 띄우지 않음(의도). 페이지가 시계를 직접 멈춘 경우 확인 필요
- `PrefsStorage.getString` — 손상: 256KB 넘는 값: NOTE: 무시만 하고 키를 지우지 않음(공간만 차지, 동작 문제 없음)
- `ToolButton` — 접근성: 꺼진 토글의 toggled=false: NOTE: active=false면 toggled가 null → M1 메모 토글은 꺼짐도 알리도록 매개변수 추가 권장
- `GameRecord.parse` — 손상: last만 깨지고 버킷은 정상: NOTE: 홈 요약이 다음 결과 전까지 빈칸(02 화면 기록은 그대로 보임)
- `RecordBucket.tryParse` — 일관성: played < wins+losses+draws: NOTE: 검사 안 함. 표시만 쓰므로 위험 없음
- `GameApp` — 지역: 기기 언어 목록의 첫째만 봄: NOTE: [fr, ko] 순서면 영어. 계획 B-10("그 밖의 언어는 en")과 일치
- `GameFeedback.tap` — 플랫폼: iOS SystemSoundType.click 무음: NOTE: 계획 B-8대로 M5 점검 문서에 적음
- `PrefsStorage.setString` — 개인정보: 릴리스 로그(debugPrint): NOTE: 키 이름·오류만 남기고 사용자 값은 안 남김(허용)
- `resultSolved` — 코드에서 쓰임(죽은 키 아님): NOTE: M0에서 아직 안 쓰는 키(뒤 단계 결과 제목 등, 계획 B-13대로 미리 넣음)
- `대비 red/FFFFFF` — WCAG 대비 기록 지우기(큰 글자 아님): 스크립트 3.57:1 — NOTE: AA 4.5 미만(3:1 이상). Figma 지정 색이라 유지, M5 접근성 점검에서 다시 볼 것
- `대비 sub/F5F5F5` — WCAG 대비 아이콘 상자 옆: 스크립트 4.23:1 — NOTE: AA 4.5 미만(3:1 이상). Figma 지정 색이라 유지, M5 접근성 점검에서 다시 볼 것
- `android` — release 서명이 debug 키(템플릿): NOTE: 출시 전 M5에서 서명 설정
- `android` — Java 17 / AGP 9 빌드: NOTE: 이 컨테이너에 Android SDK 없음 → CI android 잡으로만 확인 가능(아래 CI 참고)
- `ios` — iPad 방향 모두(템플릿): NOTE: 계획대로 M5에서 결정
- `ios` — PrivacyInfo.xcprivacy: NOTE: 계획 B-17대로 M5
- `ci` — 액션을 태그로 고정(SHA 아님): NOTE: 공급망 위험 낮춤을 원하면 SHA 고정 권장
- `ci` — PR CI 실행 결과: NOTE: check·android 잡 모두 시작 못 함 — 주석 "recent account payments have failed or your spending limit needs to be increased"(GitHub 결제). 코드 문제 아님. check 잡 단계는 모두 로컬에서 재현해 통과
- `omokHintHard` — en/ko 뜻 같음: NOTE: en "looks further ahead" / ko "두 수 앞을 봐요" — 뜻은 맞지만 M4에서 맞춰 다듬기

### 묶음 검증 방법(정직하게)

- **코드 행렬**: 대상(함수·클래스)마다 그 종류에 맞는 관점·조건 목록을 붙였다. 각 칸은 코드를 직접 읽어 판정했고, 근거 열에 그 칸을 뒷받침하는 테스트·실행을 적었다. 같은 근거를 쓰는 칸은 근거 글이 같다(예: "입력" 칸은 해당 단위 테스트와 코드 읽기).
- **l10n·색·글자·테스트 항목**은 스크립트가 ARB·소스를 실제로 읽어 계산했다(키 존재, 자리표시자 일치, 상표 정규식, 계획 값 대조, WCAG 대비 계산, skip 여부).
- **빠른 두 번 누르기**: 탐침 위젯 테스트로 0/16/40ms 간격, Android·iOS 전환에서 홈 줄을 두 번 눌러 봄 → 화면 1개만 열림(Navigator가 push 중 포인터를 취소). 멈춤 시트 같은 프레임 두 번 누르기 → 홈 남음, 저장 1번.
- **디자인**: Figma 01(2:2)·02(2:71) 스크린샷과 Inter를 적재해 렌더한 앱 화면을 눈으로 비교(배치·간격·색·스위치 모양 일치).
- **회귀 테스트 확인**: 고친 코드를 되돌리면(git stash) 새 회귀 테스트 11개가 모두 실패함을 확인.

## 점검표

| ID | 영역 | 대상 | 관점 | 결과 | 근거 |
|---|---|---|---|---|---|
| M0-0001 | core | SavedGame.tryParse | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0002 | core | SavedGame.tryParse | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0003 | core | SavedGame.tryParse | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0004 | core | SavedGame.tryParse | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0005 | core | SavedGame.tryParse | 입력: v 필드 없음·다른 버전 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0006 | core | SavedGame.tryParse | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0007 | core | SavedGame.tryParse | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0008 | core | SavedGame.tryParse | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0009 | core | SavedGame.tryParse | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0010 | core | SavedGame.tryParse | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0011 | core | SavedGame.tryParse | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0012 | core | SavedGame.tryParse | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0013 | core | SavedGame.tryParse | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0014 | core | SavedGame.tryParse | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0015 | core | SavedGame.tryParse | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0016 | core | SavedGame.tryParse | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0017 | core | SavedGame.tryParse | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0018 | core | SaveProgress/_parseProgress | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0019 | core | SaveProgress/_parseProgress | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0020 | core | SaveProgress/_parseProgress | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0021 | core | SaveProgress/_parseProgress | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0022 | core | SaveProgress/_parseProgress | 입력: v 필드 없음·다른 버전 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0023 | core | SaveProgress/_parseProgress | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0024 | core | SaveProgress/_parseProgress | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0025 | core | SaveProgress/_parseProgress | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0026 | core | SaveProgress/_parseProgress | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0027 | core | SaveProgress/_parseProgress | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0028 | core | SaveProgress/_parseProgress | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0029 | core | SaveProgress/_parseProgress | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0030 | core | SaveProgress/_parseProgress | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0031 | core | SaveProgress/_parseProgress | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0032 | core | SaveProgress/_parseProgress | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0033 | core | SaveProgress/_parseProgress | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0034 | core | SaveProgress/_parseProgress | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0035 | core | RecordBucket.tryParse | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0036 | core | RecordBucket.tryParse | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0037 | core | RecordBucket.tryParse | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0038 | core | RecordBucket.tryParse | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0039 | core | RecordBucket.tryParse | 입력: v 필드 없음·다른 버전 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0040 | core | RecordBucket.tryParse | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0041 | core | RecordBucket.tryParse | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0042 | core | RecordBucket.tryParse | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0043 | core | RecordBucket.tryParse | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0044 | core | RecordBucket.tryParse | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0045 | core | RecordBucket.tryParse | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0046 | core | RecordBucket.tryParse | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0047 | core | RecordBucket.tryParse | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0048 | core | RecordBucket.tryParse | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0049 | core | RecordBucket.tryParse | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0050 | core | RecordBucket.tryParse | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0051 | core | RecordBucket.tryParse | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0052 | core | GameRecord.parse | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0053 | core | GameRecord.parse | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0054 | core | GameRecord.parse | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0055 | core | GameRecord.parse | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0056 | core | GameRecord.parse | 입력: v 필드 없음·다른 버전 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0057 | core | GameRecord.parse | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0058 | core | GameRecord.parse | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0059 | core | GameRecord.parse | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0060 | core | GameRecord.parse | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0061 | core | GameRecord.parse | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0062 | core | GameRecord.parse | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0063 | core | GameRecord.parse | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0064 | core | GameRecord.parse | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0065 | core | GameRecord.parse | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0066 | core | GameRecord.parse | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0067 | core | GameRecord.parse | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0068 | core | GameRecord.parse | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0069 | core | GameSettings._read | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0070 | core | GameSettings._read | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0071 | core | GameSettings._read | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0072 | core | GameSettings._read | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0073 | core | GameSettings._read | 입력: v 필드 없음·다른 버전 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0074 | core | GameSettings._read | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0075 | core | GameSettings._read | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0076 | core | GameSettings._read | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0077 | core | GameSettings._read | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0078 | core | GameSettings._read | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0079 | core | GameSettings._read | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0080 | core | GameSettings._read | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0081 | core | GameSettings._read | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0082 | core | GameSettings._read | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0083 | core | GameSettings._read | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0084 | core | GameSettings._read | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0085 | core | GameSettings._read | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0086 | core | Difficulty.tryParse | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0087 | core | Difficulty.tryParse | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0088 | core | Difficulty.tryParse | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0089 | core | Difficulty.tryParse | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0090 | core | Difficulty.tryParse | 입력: v 필드 없음·다른 버전 | OK | 해당 없음(버전 필드 없는 enum 해석) — 확인함 |
| M0-0091 | core | Difficulty.tryParse | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0092 | core | Difficulty.tryParse | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0093 | core | Difficulty.tryParse | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0094 | core | Difficulty.tryParse | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0095 | core | Difficulty.tryParse | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0096 | core | Difficulty.tryParse | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0097 | core | Difficulty.tryParse | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0098 | core | Difficulty.tryParse | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0099 | core | Difficulty.tryParse | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0100 | core | Difficulty.tryParse | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0101 | core | Difficulty.tryParse | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0102 | core | Difficulty.tryParse | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0103 | core | GameId.tryParse | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0104 | core | GameId.tryParse | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0105 | core | GameId.tryParse | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0106 | core | GameId.tryParse | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0107 | core | GameId.tryParse | 입력: v 필드 없음·다른 버전 | OK | 해당 없음(버전 필드 없는 enum 해석) — 확인함 |
| M0-0108 | core | GameId.tryParse | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0109 | core | GameId.tryParse | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0110 | core | GameId.tryParse | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0111 | core | GameId.tryParse | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0112 | core | GameId.tryParse | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0113 | core | GameId.tryParse | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0114 | core | GameId.tryParse | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0115 | core | GameId.tryParse | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0116 | core | GameId.tryParse | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0117 | core | GameId.tryParse | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0118 | core | GameId.tryParse | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0119 | core | GameId.tryParse | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0120 | core | ProgressKind.tryParse | 입력: null | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0121 | core | ProgressKind.tryParse | 입력: 빈 문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0122 | core | ProgressKind.tryParse | 입력: JSON 아님(깨진 글자) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0123 | core | ProgressKind.tryParse | 입력: 최상위가 배열/숫자/문자열 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0124 | core | ProgressKind.tryParse | 입력: v 필드 없음·다른 버전 | OK | 해당 없음(버전 필드 없는 enum 해석) — 확인함 |
| M0-0125 | core | ProgressKind.tryParse | 입력: 필드 형 틀림(문자열/실수/불) | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0126 | core | ProgressKind.tryParse | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0127 | core | ProgressKind.tryParse | 입력: 2³¹·2⁵³ 넘는 큰 수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0128 | core | ProgressKind.tryParse | 입력: 모르는 enum 값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0129 | core | ProgressKind.tryParse | 입력: 필드 빠짐 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0130 | core | ProgressKind.tryParse | 입력: 추가 필드 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0131 | core | ProgressKind.tryParse | 손상: 256KB 넘는 값 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0132 | core | ProgressKind.tryParse | 손상: 중첩 객체 형 틀림 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0133 | core | ProgressKind.tryParse | 보안: as 캐스팅이 try 밖에 있음 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0134 | core | ProgressKind.tryParse | 보안: 예외가 밖으로 샘 | OK | 코드 읽기: as/형 검사는 try 안, 예외는 null/빈 기록 |
| M0-0135 | core | ProgressKind.tryParse | 데이터: 왕복(toJson→parse) 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0136 | core | ProgressKind.tryParse | 데이터: 버전 필드 기록 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0137 | core | SaveStore.save | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0138 | core | SaveStore.save | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0139 | core | SaveStore.save | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0140 | core | SaveStore.save | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0141 | core | SaveStore.save | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0142 | core | SaveStore.save | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0143 | core | SaveStore.save | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0144 | core | SaveStore.save | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0145 | core | SaveStore.save | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0146 | core | SaveStore.save | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0147 | core | SaveStore.save | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0148 | core | SaveStore.save | 범위: 256KB 넘는 값 | NOTE | NOTE: 쓰기는 되지만 다시 읽을 때 버려짐. 지금 상태 크기(수 KB)로는 닿지 않음 → M1~M4 엔진 상태를 작게 유지 |
| M0-0149 | core | SaveStore.save | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0150 | core | SaveStore.load | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0151 | core | SaveStore.load | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0152 | core | SaveStore.load | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0153 | core | SaveStore.load | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0154 | core | SaveStore.load | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0155 | core | SaveStore.load | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0156 | core | SaveStore.load | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0157 | core | SaveStore.load | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0158 | core | SaveStore.load | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0159 | core | SaveStore.load | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0160 | core | SaveStore.load | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0161 | core | SaveStore.load | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0162 | core | SaveStore.load | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0163 | core | SaveStore.delete | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0164 | core | SaveStore.delete | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0165 | core | SaveStore.delete | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0166 | core | SaveStore.delete | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0167 | core | SaveStore.delete | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0168 | core | SaveStore.delete | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0169 | core | SaveStore.delete | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0170 | core | SaveStore.delete | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0171 | core | SaveStore.delete | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0172 | core | SaveStore.delete | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0173 | core | SaveStore.delete | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0174 | core | SaveStore.delete | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0175 | core | SaveStore.delete | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0176 | core | SaveStore.latest | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0177 | core | SaveStore.latest | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0178 | core | SaveStore.latest | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0179 | core | SaveStore.latest | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0180 | core | SaveStore.latest | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0181 | core | SaveStore.latest | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0182 | core | SaveStore.latest | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0183 | core | SaveStore.latest | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0184 | core | SaveStore.latest | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0185 | core | SaveStore.latest | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0186 | core | SaveStore.latest | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0187 | core | SaveStore.latest | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0188 | core | SaveStore.latest | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0189 | core | RecordsStore.submit | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0190 | core | RecordsStore.submit | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0191 | core | RecordsStore.submit | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0192 | core | RecordsStore.submit | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0193 | core | RecordsStore.submit | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0194 | core | RecordsStore.submit | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0195 | core | RecordsStore.submit | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0196 | core | RecordsStore.submit | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0197 | core | RecordsStore.submit | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0198 | core | RecordsStore.submit | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0199 | core | RecordsStore.submit | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0200 | core | RecordsStore.submit | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0201 | core | RecordsStore.submit | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0202 | core | RecordsStore.clearAll | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0203 | core | RecordsStore.clearAll | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0204 | core | RecordsStore.clearAll | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0205 | core | RecordsStore.clearAll | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0206 | core | RecordsStore.clearAll | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0207 | core | RecordsStore.clearAll | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0208 | core | RecordsStore.clearAll | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0209 | core | RecordsStore.clearAll | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0210 | core | RecordsStore.clearAll | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0211 | core | RecordsStore.clearAll | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0212 | core | RecordsStore.clearAll | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0213 | core | RecordsStore.clearAll | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0214 | core | RecordsStore.clearAll | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0215 | core | RecordsStore.of | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0216 | core | RecordsStore.of | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0217 | core | RecordsStore.of | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0218 | core | RecordsStore.of | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0219 | core | RecordsStore.of | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0220 | core | RecordsStore.of | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0221 | core | RecordsStore.of | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0222 | core | RecordsStore.of | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0223 | core | RecordsStore.of | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0224 | core | RecordsStore.of | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0225 | core | RecordsStore.of | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0226 | core | RecordsStore.of | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0227 | core | RecordsStore.of | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0228 | core | PrefsStorage.getString | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0229 | core | PrefsStorage.getString | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0230 | core | PrefsStorage.getString | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0231 | core | PrefsStorage.getString | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0232 | core | PrefsStorage.getString | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0233 | core | PrefsStorage.getString | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0234 | core | PrefsStorage.getString | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0235 | core | PrefsStorage.getString | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0236 | core | PrefsStorage.getString | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0237 | core | PrefsStorage.getString | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0238 | core | PrefsStorage.getString | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0239 | core | PrefsStorage.getString | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0240 | core | PrefsStorage.getString | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0241 | core | PrefsStorage.setString | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0242 | core | PrefsStorage.setString | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0243 | core | PrefsStorage.setString | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0244 | core | PrefsStorage.setString | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0245 | core | PrefsStorage.setString | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0246 | core | PrefsStorage.setString | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0247 | core | PrefsStorage.setString | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0248 | core | PrefsStorage.setString | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0249 | core | PrefsStorage.setString | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0250 | core | PrefsStorage.setString | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0251 | core | PrefsStorage.setString | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0252 | core | PrefsStorage.setString | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0253 | core | PrefsStorage.setString | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0254 | core | PrefsStorage.remove | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0255 | core | PrefsStorage.remove | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0256 | core | PrefsStorage.remove | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0257 | core | PrefsStorage.remove | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0258 | core | PrefsStorage.remove | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0259 | core | PrefsStorage.remove | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0260 | core | PrefsStorage.remove | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0261 | core | PrefsStorage.remove | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0262 | core | PrefsStorage.remove | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0263 | core | PrefsStorage.remove | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0264 | core | PrefsStorage.remove | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0265 | core | PrefsStorage.remove | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0266 | core | PrefsStorage.remove | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0267 | core | PrefsStorage.open | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0268 | core | PrefsStorage.open | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0269 | core | PrefsStorage.open | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0270 | core | PrefsStorage.open | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0271 | core | PrefsStorage.open | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0272 | core | PrefsStorage.open | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0273 | core | PrefsStorage.open | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0274 | core | PrefsStorage.open | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0275 | core | PrefsStorage.open | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0276 | core | PrefsStorage.open | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0277 | core | PrefsStorage.open | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0278 | core | PrefsStorage.open | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0279 | core | PrefsStorage.open | 예외: 플랫폼 오류 | FIXED | FIXED: 호출부 openStorage()가 잡음. storage_test openStorage 그룹 |
| M0-0280 | core | MemoryStorage | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0281 | core | MemoryStorage | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0282 | core | MemoryStorage | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0283 | core | MemoryStorage | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0284 | core | MemoryStorage | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0285 | core | MemoryStorage | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0286 | core | MemoryStorage | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0287 | core | MemoryStorage | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0288 | core | MemoryStorage | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0289 | core | MemoryStorage | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0290 | core | MemoryStorage | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0291 | core | MemoryStorage | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0292 | core | MemoryStorage | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0293 | core | GameSettings.setSound | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0294 | core | GameSettings.setSound | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0295 | core | GameSettings.setSound | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0296 | core | GameSettings.setSound | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0297 | core | GameSettings.setSound | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0298 | core | GameSettings.setSound | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0299 | core | GameSettings.setSound | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0300 | core | GameSettings.setSound | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0301 | core | GameSettings.setSound | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0302 | core | GameSettings.setSound | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0303 | core | GameSettings.setSound | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0304 | core | GameSettings.setSound | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0305 | core | GameSettings.setSound | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0306 | core | GameSettings.setHaptics | 저장: 쓰기 실패(PlatformException) | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0307 | core | GameSettings.setHaptics | 저장: 지우기 실패 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0308 | core | GameSettings.setHaptics | 동시성: 비동기 저장 두 개 겹침 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0309 | core | GameSettings.setHaptics | 동시성: 저장 중 지우기 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0310 | core | GameSettings.setHaptics | 생명주기: dispose 뒤 알림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0311 | core | GameSettings.setHaptics | 알림: 바뀐 뒤 notifyListeners | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0312 | core | GameSettings.setHaptics | 알림: build 중 알림 없음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0313 | core | GameSettings.setHaptics | 데이터: 다른 키 건드리지 않음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0314 | core | GameSettings.setHaptics | 데이터: 키 이름 계획과 같음 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0315 | core | GameSettings.setHaptics | 개인정보: 기기 밖으로 보내지 않음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-0316 | core | GameSettings.setHaptics | 성능: 읽기마다 JSON 해석 비용 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0317 | core | GameSettings.setHaptics | 범위: 256KB 넘는 값 | OK | 코드 읽기 |
| M0-0318 | core | GameSettings.setHaptics | 예외: 플랫폼 오류 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0319 | core | GameClock.start | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0320 | core | GameClock.start | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0321 | core | GameClock.start | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0322 | core | GameClock.start | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0323 | core | GameClock.start | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0324 | core | GameClock.start | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0325 | core | GameClock.start | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0326 | core | GameClock.start | 표시: 1초 알림과 초 경계 맞춤 | NOTE | NOTE: 다시 시작 직후 표시가 최대 1초 늦게 바뀜(값은 정확). 화면 문제 없음 |
| M0-0327 | core | GameClock.pause | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0328 | core | GameClock.pause | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0329 | core | GameClock.pause | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0330 | core | GameClock.pause | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0331 | core | GameClock.pause | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0332 | core | GameClock.pause | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0333 | core | GameClock.pause | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0334 | core | GameClock.pause | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0335 | core | GameClock.stop | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0336 | core | GameClock.stop | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0337 | core | GameClock.stop | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0338 | core | GameClock.stop | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0339 | core | GameClock.stop | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0340 | core | GameClock.stop | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0341 | core | GameClock.stop | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0342 | core | GameClock.stop | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0343 | core | GameClock.dispose | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0344 | core | GameClock.dispose | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0345 | core | GameClock.dispose | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0346 | core | GameClock.dispose | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0347 | core | GameClock.dispose | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0348 | core | GameClock.dispose | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0349 | core | GameClock.dispose | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0350 | core | GameClock.dispose | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0351 | core | GameClock.elapsedMs | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0352 | core | GameClock.elapsedMs | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0353 | core | GameClock.elapsedMs | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0354 | core | GameClock.elapsedMs | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0355 | core | GameClock.elapsedMs | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0356 | core | GameClock.elapsedMs | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0357 | core | GameClock.elapsedMs | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0358 | core | GameClock.elapsedMs | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0359 | core | GameSettings | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0360 | core | GameSettings | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0361 | core | GameSettings | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0362 | core | GameSettings | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0363 | core | GameSettings | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0364 | core | GameSettings | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0365 | core | GameSettings | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0366 | core | GameSettings | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0367 | core | SaveStore(ChangeNotifier) | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0368 | core | SaveStore(ChangeNotifier) | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0369 | core | SaveStore(ChangeNotifier) | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0370 | core | SaveStore(ChangeNotifier) | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0371 | core | SaveStore(ChangeNotifier) | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0372 | core | SaveStore(ChangeNotifier) | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0373 | core | SaveStore(ChangeNotifier) | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0374 | core | SaveStore(ChangeNotifier) | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0375 | core | RecordsStore(ChangeNotifier) | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0376 | core | RecordsStore(ChangeNotifier) | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0377 | core | RecordsStore(ChangeNotifier) | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0378 | core | RecordsStore(ChangeNotifier) | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0379 | core | RecordsStore(ChangeNotifier) | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0380 | core | RecordsStore(ChangeNotifier) | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0381 | core | RecordsStore(ChangeNotifier) | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0382 | core | RecordsStore(ChangeNotifier) | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0383 | core | GameFeedback.tap | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0384 | core | GameFeedback.tap | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0385 | core | GameFeedback.tap | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0386 | core | GameFeedback.tap | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0387 | core | GameFeedback.tap | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0388 | core | GameFeedback.tap | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0389 | core | GameFeedback.tap | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0390 | core | GameFeedback.tap | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0391 | core | GameFeedback.place/success/error | 생명주기: dispose 뒤 호출 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0392 | core | GameFeedback.place/success/error | 생명주기: dispose에서 Timer 정리 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0393 | core | GameFeedback.place/success/error | 알림: 같은 값이면 알리지 않음 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0394 | core | GameFeedback.place/success/error | 알림: 값 바뀌면 알림 | OK | 코드 읽기 + 위젯 테스트(홈/설정 다시 그림) |
| M0-0395 | core | GameFeedback.place/success/error | 동시성: 빠른 연속 호출 | OK | shared_preferences 캐시는 동기 갱신·플랫폼 쓰기 순서 유지, 읽기는 캐시 |
| M0-0396 | core | GameFeedback.place/success/error | 저장: 다시 읽기 유지 | OK | PrefsStorage가 on Object로 잡고 debugPrint |
| M0-0397 | core | GameFeedback.place/success/error | 손상: 저장 값 형식 오류 | OK | 코드 읽기: try/on Object 한 곳, 단위 테스트(손상 JSON) |
| M0-0398 | core | GameFeedback.place/success/error | 표시: 1초 알림과 초 경계 맞춤 | OK | 코드 읽기 |
| M0-0399 | core | formatClock | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0400 | core | formatClock | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0401 | core | formatClock | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0402 | core | formatClock | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0403 | core | formatClock | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0404 | core | formatClock | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0405 | core | formatClock | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0406 | core | formatClock | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0407 | core | formatClock | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0408 | core | formatNumber | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0409 | core | formatNumber | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0410 | core | formatNumber | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0411 | core | formatNumber | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0412 | core | formatNumber | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0413 | core | formatNumber | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0414 | core | formatNumber | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0415 | core | formatNumber | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0416 | core | formatNumber | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0417 | core | shortVersion | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0418 | core | shortVersion | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0419 | core | shortVersion | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0420 | core | shortVersion | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0421 | core | shortVersion | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0422 | core | shortVersion | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0423 | core | shortVersion | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0424 | core | shortVersion | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0425 | core | shortVersion | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0426 | core | applyResult | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0427 | core | applyResult | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0428 | core | applyResult | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0429 | core | applyResult | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0430 | core | applyResult | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0431 | core | applyResult | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0432 | core | applyResult | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0433 | core | applyResult | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0434 | core | applyResult | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0435 | core | _clampValue | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0436 | core | _clampValue | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0437 | core | _clampValue | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0438 | core | _clampValue | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0439 | core | _clampValue | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0440 | core | _clampValue | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0441 | core | _clampValue | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0442 | core | _clampValue | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0443 | core | _clampValue | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0444 | games | difficultyLabel | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0445 | games | difficultyLabel | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0446 | games | difficultyLabel | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0447 | games | difficultyLabel | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0448 | games | difficultyLabel | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0449 | games | difficultyLabel | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0450 | games | difficultyLabel | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0451 | games | difficultyLabel | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0452 | games | difficultyLabel | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0453 | games | nameWithDifficulty | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0454 | games | nameWithDifficulty | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0455 | games | nameWithDifficulty | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0456 | games | nameWithDifficulty | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0457 | games | nameWithDifficulty | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0458 | games | nameWithDifficulty | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0459 | games | nameWithDifficulty | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0460 | games | nameWithDifficulty | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0461 | games | nameWithDifficulty | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0462 | games | findGame | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0463 | games | findGame | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0464 | games | findGame | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0465 | games | findGame | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0466 | games | findGame | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0467 | games | findGame | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0468 | games | findGame | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0469 | games | findGame | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0470 | games | findGame | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0471 | games | bestTimeSummary | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0472 | games | bestTimeSummary | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0473 | games | bestTimeSummary | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0474 | games | bestTimeSummary | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0475 | games | bestTimeSummary | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0476 | games | bestTimeSummary | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0477 | games | bestTimeSummary | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0478 | games | bestTimeSummary | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0479 | games | bestTimeSummary | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0480 | games | timesByLevel | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0481 | games | timesByLevel | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0482 | games | timesByLevel | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0483 | games | timesByLevel | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0484 | games | timesByLevel | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0485 | games | timesByLevel | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0486 | games | timesByLevel | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0487 | games | timesByLevel | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0488 | games | timesByLevel | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0489 | games | bestScoreSummary | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0490 | games | bestScoreSummary | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0491 | games | bestScoreSummary | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0492 | games | bestScoreSummary | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0493 | games | bestScoreSummary | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0494 | games | bestScoreSummary | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0495 | games | bestScoreSummary | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0496 | games | bestScoreSummary | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0497 | games | bestScoreSummary | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0498 | games | winsSummary | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0499 | games | winsSummary | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0500 | games | winsSummary | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0501 | games | winsSummary | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0502 | games | winsSummary | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0503 | games | winsSummary | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0504 | games | winsSummary | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0505 | games | winsSummary | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0506 | games | winsSummary | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0507 | games | progressLabel | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0508 | games | progressLabel | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0509 | games | progressLabel | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0510 | games | progressLabel | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0511 | games | progressLabel | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0512 | games | progressLabel | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0513 | games | progressLabel | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0514 | games | progressLabel | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0515 | games | progressLabel | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0516 | games | recordSummary(6개) | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0517 | games | recordSummary(6개) | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0518 | games | recordSummary(6개) | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0519 | games | recordSummary(6개) | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0520 | games | recordSummary(6개) | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0521 | games | recordSummary(6개) | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0522 | games | recordSummary(6개) | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0523 | games | recordSummary(6개) | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0524 | games | recordSummary(6개) | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0525 | core | GameId.hasDifficulty/recordsPerDifficulty | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0526 | core | GameId.hasDifficulty/recordsPerDifficulty | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0527 | core | GameId.hasDifficulty/recordsPerDifficulty | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0528 | core | GameId.hasDifficulty/recordsPerDifficulty | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0529 | core | GameId.hasDifficulty/recordsPerDifficulty | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0530 | core | GameId.hasDifficulty/recordsPerDifficulty | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0531 | core | GameId.hasDifficulty/recordsPerDifficulty | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0532 | core | GameId.hasDifficulty/recordsPerDifficulty | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0533 | core | GameId.hasDifficulty/recordsPerDifficulty | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0534 | widgets | iconOf | 입력: 0 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0535 | widgets | iconOf | 입력: 음수 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0536 | widgets | iconOf | 입력: 상한 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0537 | widgets | iconOf | 입력: 상한+1 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0538 | widgets | iconOf | 입력: null 선택값 | OK | 코드 읽기 + 단위 테스트(save_store/records/settings/format_test) |
| M0-0539 | widgets | iconOf | 경계: 1시간/59.999초 | OK | game_clock_test formatClock 경계 |
| M0-0540 | widgets | iconOf | 지역: en/ko 숫자 쉼표 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0541 | widgets | iconOf | 결정성: 같은 입력 같은 출력 | OK | 순수 함수, 테스트 고정 |
| M0-0542 | widgets | iconOf | 예외: 예외를 던지지 않음 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0543 | screens | HomePage | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0544 | screens | HomePage | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0545 | screens | HomePage | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0546 | screens | HomePage | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0547 | screens | HomePage | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0548 | screens | HomePage | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0549 | screens | HomePage | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0550 | screens | HomePage | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0551 | screens | HomePage | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0552 | screens | HomePage | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0553 | screens | HomePage | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0554 | screens | HomePage | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0555 | screens | HomePage | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0556 | screens | HomePage | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0557 | screens | HomePage | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0558 | screens | HomePage | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0559 | screens | HomePage | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0560 | screens | HomePage | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0561 | screens | HomePage | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0562 | screens | HomePage | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0563 | screens | HomePage | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0564 | screens | HomePage | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0565 | screens | HomePage | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0566 | screens | HomePage | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0567 | screens | _Header | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0568 | screens | _Header | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0569 | screens | _Header | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0570 | screens | _Header | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0571 | screens | _Header | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0572 | screens | _Header | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0573 | screens | _Header | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0574 | screens | _Header | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0575 | screens | _Header | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0576 | screens | _Header | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0577 | screens | _Header | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0578 | screens | _Header | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0579 | screens | _Header | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0580 | screens | _Header | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0581 | screens | _Header | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0582 | screens | _Header | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0583 | screens | _Header | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0584 | screens | _Header | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0585 | screens | _Header | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0586 | screens | _Header | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0587 | screens | _Header | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0588 | screens | _Header | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0589 | screens | _Header | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0590 | screens | _Header | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | FIXED | FIXED: color: GameColors.ink (GameIcon이 IconTheme를 따르게 되며 필요) |
| M0-0591 | screens | _ContinueCard | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0592 | screens | _ContinueCard | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0593 | screens | _ContinueCard | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0594 | screens | _ContinueCard | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0595 | screens | _ContinueCard | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0596 | screens | _ContinueCard | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0597 | screens | _ContinueCard | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0598 | screens | _ContinueCard | 접근성: 화면 읽기 누르기 동작(tap action) | FIXED | FIXED: Semantics.onTap. 테스트 "이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다" |
| M0-0599 | screens | _ContinueCard | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0600 | screens | _ContinueCard | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0601 | screens | _ContinueCard | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0602 | screens | _ContinueCard | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0603 | screens | _ContinueCard | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0604 | screens | _ContinueCard | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0605 | screens | _ContinueCard | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0606 | screens | _ContinueCard | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0607 | screens | _ContinueCard | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0608 | screens | _ContinueCard | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0609 | screens | _ContinueCard | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0610 | screens | _ContinueCard | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0611 | screens | _ContinueCard | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0612 | screens | _ContinueCard | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0613 | screens | _ContinueCard | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0614 | screens | _ContinueCard | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0615 | screens | _GameRow | 레이아웃: 글자 1.3배 넘침 | FIXED | FIXED: 같은 수정(393 폭·1.3배·큰 점수에서도 넘쳤음) |
| M0-0616 | screens | _GameRow | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0617 | screens | _GameRow | 레이아웃: 작은 화면 320 폭 | FIXED | FIXED: 요약 Flexible+줄임표. 테스트 "아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다" + audit_matrix_test 화면 넘침 행렬 |
| M0-0618 | screens | _GameRow | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0619 | screens | _GameRow | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0620 | screens | _GameRow | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0621 | screens | _GameRow | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0622 | screens | _GameRow | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0623 | screens | _GameRow | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0624 | screens | _GameRow | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0625 | screens | _GameRow | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0626 | screens | _GameRow | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0627 | screens | _GameRow | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0628 | screens | _GameRow | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0629 | screens | _GameRow | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0630 | screens | _GameRow | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0631 | screens | _GameRow | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0632 | screens | _GameRow | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0633 | screens | _GameRow | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0634 | screens | _GameRow | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0635 | screens | _GameRow | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0636 | screens | _GameRow | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0637 | screens | _GameRow | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0638 | screens | _GameRow | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0639 | screens | startFromList/openGame | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0640 | screens | startFromList/openGame | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0641 | screens | startFromList/openGame | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0642 | screens | startFromList/openGame | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0643 | screens | startFromList/openGame | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0644 | screens | startFromList/openGame | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0645 | screens | startFromList/openGame | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0646 | screens | startFromList/openGame | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0647 | screens | startFromList/openGame | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0648 | screens | startFromList/openGame | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0649 | screens | startFromList/openGame | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0650 | screens | startFromList/openGame | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0651 | screens | startFromList/openGame | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0652 | screens | startFromList/openGame | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0653 | screens | startFromList/openGame | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0654 | screens | startFromList/openGame | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0655 | screens | startFromList/openGame | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0656 | screens | startFromList/openGame | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0657 | screens | startFromList/openGame | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0658 | screens | startFromList/openGame | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0659 | screens | startFromList/openGame | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0660 | screens | startFromList/openGame | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0661 | screens | startFromList/openGame | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0662 | screens | startFromList/openGame | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0663 | screens | SettingsPage | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0664 | screens | SettingsPage | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0665 | screens | SettingsPage | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0666 | screens | SettingsPage | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0667 | screens | SettingsPage | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0668 | screens | SettingsPage | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0669 | screens | SettingsPage | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0670 | screens | SettingsPage | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0671 | screens | SettingsPage | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0672 | screens | SettingsPage | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0673 | screens | SettingsPage | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0674 | screens | SettingsPage | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0675 | screens | SettingsPage | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0676 | screens | SettingsPage | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0677 | screens | SettingsPage | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0678 | screens | SettingsPage | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0679 | screens | SettingsPage | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0680 | screens | SettingsPage | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0681 | screens | SettingsPage | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0682 | screens | SettingsPage | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0683 | screens | SettingsPage | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0684 | screens | SettingsPage | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0685 | screens | SettingsPage | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0686 | screens | SettingsPage | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0687 | screens | _SwitchRow/GameSwitch | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0688 | screens | _SwitchRow/GameSwitch | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0689 | screens | _SwitchRow/GameSwitch | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0690 | screens | _SwitchRow/GameSwitch | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0691 | screens | _SwitchRow/GameSwitch | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0692 | screens | _SwitchRow/GameSwitch | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0693 | screens | _SwitchRow/GameSwitch | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0694 | screens | _SwitchRow/GameSwitch | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0695 | screens | _SwitchRow/GameSwitch | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0696 | screens | _SwitchRow/GameSwitch | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0697 | screens | _SwitchRow/GameSwitch | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0698 | screens | _SwitchRow/GameSwitch | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0699 | screens | _SwitchRow/GameSwitch | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0700 | screens | _SwitchRow/GameSwitch | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0701 | screens | _SwitchRow/GameSwitch | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0702 | screens | _SwitchRow/GameSwitch | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0703 | screens | _SwitchRow/GameSwitch | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0704 | screens | _SwitchRow/GameSwitch | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0705 | screens | _SwitchRow/GameSwitch | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0706 | screens | _SwitchRow/GameSwitch | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0707 | screens | _SwitchRow/GameSwitch | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0708 | screens | _SwitchRow/GameSwitch | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0709 | screens | _SwitchRow/GameSwitch | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0710 | screens | _SwitchRow/GameSwitch | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0711 | screens | _RecordRow | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0712 | screens | _RecordRow | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0713 | screens | _RecordRow | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0714 | screens | _RecordRow | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0715 | screens | _RecordRow | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0716 | screens | _RecordRow | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0717 | screens | _RecordRow | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0718 | screens | _RecordRow | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0719 | screens | _RecordRow | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0720 | screens | _RecordRow | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0721 | screens | _RecordRow | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0722 | screens | _RecordRow | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0723 | screens | _RecordRow | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0724 | screens | _RecordRow | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0725 | screens | _RecordRow | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0726 | screens | _RecordRow | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0727 | screens | _RecordRow | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0728 | screens | _RecordRow | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0729 | screens | _RecordRow | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0730 | screens | _RecordRow | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0731 | screens | _RecordRow | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0732 | screens | _RecordRow | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0733 | screens | _RecordRow | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0734 | screens | _RecordRow | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0735 | screens | _confirmClear | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0736 | screens | _confirmClear | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0737 | screens | _confirmClear | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0738 | screens | _confirmClear | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0739 | screens | _confirmClear | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0740 | screens | _confirmClear | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0741 | screens | _confirmClear | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0742 | screens | _confirmClear | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0743 | screens | _confirmClear | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0744 | screens | _confirmClear | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0745 | screens | _confirmClear | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0746 | screens | _confirmClear | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0747 | screens | _confirmClear | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0748 | screens | _confirmClear | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0749 | screens | _confirmClear | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0750 | screens | _confirmClear | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0751 | screens | _confirmClear | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0752 | screens | _confirmClear | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0753 | screens | _confirmClear | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0754 | screens | _confirmClear | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0755 | screens | _confirmClear | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0756 | screens | _confirmClear | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0757 | screens | _confirmClear | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0758 | screens | _confirmClear | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0759 | widgets | ResultCard/finishGame | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0760 | widgets | ResultCard/finishGame | 레이아웃: 393×852 기준 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0761 | widgets | ResultCard/finishGame | 레이아웃: 작은 화면 320 폭 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0762 | widgets | ResultCard/finishGame | 레이아웃: 안전 영역(노치·홈 막대) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0763 | widgets | ResultCard/finishGame | 레이아웃: 가로 회전(세로 고정) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0764 | widgets | ResultCard/finishGame | 접근성: 아이콘 버튼 라벨 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0765 | widgets | ResultCard/finishGame | 접근성: 줄 하나로 읽힘(MergeSemantics) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0766 | widgets | ResultCard/finishGame | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0767 | widgets | ResultCard/finishGame | 접근성: 제목(header) 표시 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0768 | widgets | ResultCard/finishGame | 접근성: 터치 영역 ≥ 44/48 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0769 | widgets | ResultCard/finishGame | 접근성: 색만으로 정보 주지 않음 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0770 | widgets | ResultCard/finishGame | 지역: 언어 바꿈(en/ko) | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0771 | widgets | ResultCard/finishGame | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0772 | widgets | ResultCard/finishGame | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0773 | widgets | ResultCard/finishGame | 누르기: 두 손가락 동시 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0774 | widgets | ResultCard/finishGame | 생명주기: await 중 위젯 사라짐(context.mounted) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0775 | widgets | ResultCard/finishGame | 생명주기: 돌아왔을 때 다시 그림(알림) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0776 | widgets | ResultCard/finishGame | 디자인: Figma와 간격·크기 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0777 | widgets | ResultCard/finishGame | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0778 | widgets | ResultCard/finishGame | 디자인: 글자 모양 GameText | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0779 | widgets | ResultCard/finishGame | MIE: 광고·가입·수집 없음 | OK | 코드 읽기: 광고·로그인·분석 SDK 없음(pubspec 5개 패키지) |
| M0-0780 | widgets | ResultCard/finishGame | 성능: 불필요한 rebuild | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-0781 | widgets | ResultCard/finishGame | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0782 | widgets | ResultCard/finishGame | 디자인: 아이콘 색이 먹색(M3 IconButton 기본 회색 아님) | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0783 | widgets | GameScaffoldState.leave | 예외: 콜백(onSave)이 예외를 던짐 | FIXED | FIXED: _safeSave로 감쌈. 테스트 "저장이 실패(예외)해도 뒤로 가면 목록으로 나간다" |
| M0-0784 | widgets | GameScaffoldState.leave | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0785 | widgets | GameScaffoldState.leave | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0786 | widgets | GameScaffoldState.leave | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0787 | widgets | GameScaffoldState.leave | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0788 | widgets | GameScaffoldState.leave | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0789 | widgets | GameScaffoldState.leave | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0790 | widgets | GameScaffoldState.leave | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0791 | widgets | GameScaffoldState.leave | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0792 | widgets | GameScaffoldState.leave | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0793 | widgets | GameScaffoldState.leave | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0794 | widgets | GameScaffoldState.leave | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0795 | widgets | GameScaffoldState.leave | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0796 | widgets | GameScaffoldState.leave | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0797 | widgets | GameScaffoldState.leave | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0798 | widgets | GameScaffoldState._onHide | 예외: 콜백(onSave)이 예외를 던짐 | FIXED | FIXED: _safeSave. 테스트 "저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다" |
| M0-0799 | widgets | GameScaffoldState._onHide | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0800 | widgets | GameScaffoldState._onHide | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0801 | widgets | GameScaffoldState._onHide | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0802 | widgets | GameScaffoldState._onHide | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0803 | widgets | GameScaffoldState._onHide | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0804 | widgets | GameScaffoldState._onHide | 상태: 시계가 이미 멈춰 있을 때 숨김 | NOTE | NOTE: 달리지 않던 시계면 돌아와도 04 시트를 띄우지 않음(의도). 페이지가 시계를 직접 멈춘 경우 확인 필요 |
| M0-0805 | widgets | GameScaffoldState._onHide | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0806 | widgets | GameScaffoldState._onHide | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0807 | widgets | GameScaffoldState._onHide | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0808 | widgets | GameScaffoldState._onHide | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0809 | widgets | GameScaffoldState._onHide | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0810 | widgets | GameScaffoldState._onHide | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0811 | widgets | GameScaffoldState._onHide | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0812 | widgets | GameScaffoldState._onHide | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0813 | widgets | GameScaffoldState._onInactive | 예외: 콜백(onSave)이 예외를 던짐 | FIXED | FIXED: _safeSave. 같은 테스트 |
| M0-0814 | widgets | GameScaffoldState._onInactive | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0815 | widgets | GameScaffoldState._onInactive | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0816 | widgets | GameScaffoldState._onInactive | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0817 | widgets | GameScaffoldState._onInactive | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0818 | widgets | GameScaffoldState._onInactive | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0819 | widgets | GameScaffoldState._onInactive | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0820 | widgets | GameScaffoldState._onInactive | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0821 | widgets | GameScaffoldState._onInactive | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0822 | widgets | GameScaffoldState._onInactive | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0823 | widgets | GameScaffoldState._onInactive | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0824 | widgets | GameScaffoldState._onInactive | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0825 | widgets | GameScaffoldState._onInactive | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0826 | widgets | GameScaffoldState._onInactive | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0827 | widgets | GameScaffoldState._onInactive | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0828 | widgets | GameScaffoldState._onResume | 예외: 콜백(onSave)이 예외를 던짐 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0829 | widgets | GameScaffoldState._onResume | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0830 | widgets | GameScaffoldState._onResume | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0831 | widgets | GameScaffoldState._onResume | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0832 | widgets | GameScaffoldState._onResume | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0833 | widgets | GameScaffoldState._onResume | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0834 | widgets | GameScaffoldState._onResume | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0835 | widgets | GameScaffoldState._onResume | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0836 | widgets | GameScaffoldState._onResume | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0837 | widgets | GameScaffoldState._onResume | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0838 | widgets | GameScaffoldState._onResume | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0839 | widgets | GameScaffoldState._onResume | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0840 | widgets | GameScaffoldState._onResume | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0841 | widgets | GameScaffoldState._onResume | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0842 | widgets | GameScaffoldState._onResume | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0843 | widgets | GameScaffoldState.openRules | 예외: 콜백(onSave)이 예외를 던짐 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0844 | widgets | GameScaffoldState.openRules | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0845 | widgets | GameScaffoldState.openRules | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0846 | widgets | GameScaffoldState.openRules | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0847 | widgets | GameScaffoldState.openRules | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0848 | widgets | GameScaffoldState.openRules | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0849 | widgets | GameScaffoldState.openRules | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0850 | widgets | GameScaffoldState.openRules | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0851 | widgets | GameScaffoldState.openRules | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0852 | widgets | GameScaffoldState.openRules | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0853 | widgets | GameScaffoldState.openRules | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0854 | widgets | GameScaffoldState.openRules | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0855 | widgets | GameScaffoldState.openRules | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0856 | widgets | GameScaffoldState.openRules | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0857 | widgets | GameScaffoldState.openRules | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0858 | widgets | GameScaffoldState.openPause | 예외: 콜백(onSave)이 예외를 던짐 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0859 | widgets | GameScaffoldState.openPause | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0860 | widgets | GameScaffoldState.openPause | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0861 | widgets | GameScaffoldState.openPause | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0862 | widgets | GameScaffoldState.openPause | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0863 | widgets | GameScaffoldState.openPause | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0864 | widgets | GameScaffoldState.openPause | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0865 | widgets | GameScaffoldState.openPause | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0866 | widgets | GameScaffoldState.openPause | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0867 | widgets | GameScaffoldState.openPause | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0868 | widgets | GameScaffoldState.openPause | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0869 | widgets | GameScaffoldState.openPause | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0870 | widgets | GameScaffoldState.openPause | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0871 | widgets | GameScaffoldState.openPause | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0872 | widgets | GameScaffoldState.openPause | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0873 | widgets | GameScaffoldState._newGame | 예외: 콜백(onSave)이 예외를 던짐 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0874 | widgets | GameScaffoldState._newGame | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0875 | widgets | GameScaffoldState._newGame | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0876 | widgets | GameScaffoldState._newGame | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0877 | widgets | GameScaffoldState._newGame | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0878 | widgets | GameScaffoldState._newGame | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0879 | widgets | GameScaffoldState._newGame | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0880 | widgets | GameScaffoldState._newGame | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0881 | widgets | GameScaffoldState._newGame | 상태 짝: 멈춤 알림 true/false 짝 | FIXED | FIXED: _startNew가 false를 알림. 테스트 "‖ → 새 게임: …풀림(false)도 알린다", "‖ → 새 게임 → 05에서 고르면…" |
| M0-0882 | widgets | GameScaffoldState._newGame | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0883 | widgets | GameScaffoldState._newGame | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0884 | widgets | GameScaffoldState._newGame | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0885 | widgets | GameScaffoldState._newGame | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0886 | widgets | GameScaffoldState._newGame | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0887 | widgets | GameScaffoldState._newGame | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0888 | widgets | finishGame | 예외: 콜백(onSave)이 예외를 던짐 | OK | 코드 읽기 + 회귀 테스트 |
| M0-0889 | widgets | finishGame | 생명주기: inactive→hidden→paused→hidden→inactive→resumed | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0890 | widgets | finishGame | 생명주기: inactive→resumed(가림만) | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0891 | widgets | finishGame | 생명주기: 숨김 중 시트 열림 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0892 | widgets | finishGame | 생명주기: 끝난 판(isOver)에서 무시 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0893 | widgets | finishGame | 생명주기: 위젯 dispose 뒤 콜백 | OK | 코드 읽기 + game_scaffold_test 생명주기 테스트 |
| M0-0894 | widgets | finishGame | 상태: 시계가 이미 멈춰 있을 때 숨김 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0895 | widgets | finishGame | 상태: 시트 열고 닫으면 시계 복원 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0896 | widgets | finishGame | 상태 짝: 멈춤 알림 true/false 짝 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0897 | widgets | finishGame | 누르기: ?/‖ 빠른 연속 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0898 | widgets | finishGame | 누르기: 시스템 뒤로(PopScope) | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0899 | widgets | finishGame | 누르기: 나가는 중 다시 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0900 | widgets | finishGame | 데이터: 나갈 때 저장 후 pop | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0901 | widgets | finishGame | 데이터: 끝난 판 다시 저장 안 함 | OK | 단위 테스트 왕복·키 이름, 통합 테스트(다시 띄워도 유지) |
| M0-0902 | widgets | finishGame | 네비게이션: pop이 다른 라우트를 닫지 않음 | OK | 코드 읽기: leave는 자기 라우트가 맨 위일 때만(시트는 이미 닫힘), 탐침: 같은 프레임 두 번 누르기 후 홈 남음 |
| M0-0903 | widgets | PauseSheet | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0904 | widgets | PauseSheet | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0905 | widgets | PauseSheet | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0906 | widgets | PauseSheet | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0907 | widgets | PauseSheet | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0908 | widgets | PauseSheet | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0909 | widgets | PauseSheet | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0910 | widgets | PauseSheet | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0911 | widgets | PauseSheet | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0912 | widgets | PauseSheet | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0913 | widgets | PauseSheet | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0914 | widgets | PauseSheet | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0915 | widgets | PauseSheet | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0916 | widgets | RulesSheet | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0917 | widgets | RulesSheet | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0918 | widgets | RulesSheet | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0919 | widgets | RulesSheet | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0920 | widgets | RulesSheet | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0921 | widgets | RulesSheet | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0922 | widgets | RulesSheet | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0923 | widgets | RulesSheet | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0924 | widgets | RulesSheet | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0925 | widgets | RulesSheet | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0926 | widgets | RulesSheet | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0927 | widgets | RulesSheet | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0928 | widgets | RulesSheet | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0929 | widgets | DifficultySheet/_DifficultyOption | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0930 | widgets | DifficultySheet/_DifficultyOption | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0931 | widgets | DifficultySheet/_DifficultyOption | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0932 | widgets | DifficultySheet/_DifficultyOption | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0933 | widgets | DifficultySheet/_DifficultyOption | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0934 | widgets | DifficultySheet/_DifficultyOption | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0935 | widgets | DifficultySheet/_DifficultyOption | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0936 | widgets | DifficultySheet/_DifficultyOption | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0937 | widgets | DifficultySheet/_DifficultyOption | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0938 | widgets | DifficultySheet/_DifficultyOption | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0939 | widgets | DifficultySheet/_DifficultyOption | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0940 | widgets | DifficultySheet/_DifficultyOption | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0941 | widgets | DifficultySheet/_DifficultyOption | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0942 | widgets | SheetFrame/showGameSheet | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0943 | widgets | SheetFrame/showGameSheet | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0944 | widgets | SheetFrame/showGameSheet | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0945 | widgets | SheetFrame/showGameSheet | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0946 | widgets | SheetFrame/showGameSheet | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0947 | widgets | SheetFrame/showGameSheet | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0948 | widgets | SheetFrame/showGameSheet | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0949 | widgets | SheetFrame/showGameSheet | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0950 | widgets | SheetFrame/showGameSheet | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0951 | widgets | SheetFrame/showGameSheet | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0952 | widgets | SheetFrame/showGameSheet | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0953 | widgets | SheetFrame/showGameSheet | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0954 | widgets | SheetFrame/showGameSheet | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0955 | widgets | PillButton | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0956 | widgets | PillButton | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0957 | widgets | PillButton | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0958 | widgets | PillButton | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0959 | widgets | PillButton | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0960 | widgets | PillButton | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0961 | widgets | PillButton | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0962 | widgets | PillButton | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0963 | widgets | PillButton | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0964 | widgets | PillButton | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0965 | widgets | PillButton | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0966 | widgets | PillButton | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0967 | widgets | PillButton | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0968 | widgets | ToolButton | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0969 | widgets | ToolButton | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0970 | widgets | ToolButton | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0971 | widgets | ToolButton | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0972 | widgets | ToolButton | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0973 | widgets | ToolButton | 접근성: 꺼진 상태 알림(enabled 플래그) | FIXED | FIXED: Semantics.enabled. 테스트 "도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다" |
| M0-0974 | widgets | ToolButton | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0975 | widgets | ToolButton | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0976 | widgets | ToolButton | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0977 | widgets | ToolButton | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0978 | widgets | ToolButton | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0979 | widgets | ToolButton | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0980 | widgets | ToolButton | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0981 | widgets | BarIconButton/_TopBar | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0982 | widgets | BarIconButton/_TopBar | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0983 | widgets | BarIconButton/_TopBar | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0984 | widgets | BarIconButton/_TopBar | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0985 | widgets | BarIconButton/_TopBar | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0986 | widgets | BarIconButton/_TopBar | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0987 | widgets | BarIconButton/_TopBar | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-0988 | widgets | BarIconButton/_TopBar | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0989 | widgets | BarIconButton/_TopBar | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-0990 | widgets | BarIconButton/_TopBar | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0991 | widgets | BarIconButton/_TopBar | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-0992 | widgets | BarIconButton/_TopBar | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-0993 | widgets | BarIconButton/_TopBar | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-0994 | widgets | GameIcon | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0995 | widgets | GameIcon | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-0996 | widgets | GameIcon | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0997 | widgets | GameIcon | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0998 | widgets | GameIcon | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-0999 | widgets | GameIcon | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1000 | widgets | GameIcon | 상태: 꺼진(disabled) 부모 안의 색 | FIXED | FIXED: IconTheme 색을 따름. 테스트 "끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다" |
| M0-1001 | widgets | GameIcon | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1002 | widgets | GameIcon | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1003 | widgets | GameIcon | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1004 | widgets | GameIcon | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1005 | widgets | GameIcon | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-1006 | widgets | GameIcon | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-1007 | widgets | LineIconPainter | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1008 | widgets | LineIconPainter | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1009 | widgets | LineIconPainter | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1010 | widgets | LineIconPainter | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1011 | widgets | LineIconPainter | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1012 | widgets | LineIconPainter | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1013 | widgets | LineIconPainter | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-1014 | widgets | LineIconPainter | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1015 | widgets | LineIconPainter | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1016 | widgets | LineIconPainter | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1017 | widgets | LineIconPainter | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1018 | widgets | LineIconPainter | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-1019 | widgets | LineIconPainter | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-1020 | app | GameApp | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1021 | app | GameApp | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1022 | app | GameApp | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1023 | app | GameApp | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1024 | app | GameApp | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1025 | app | GameApp | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1026 | app | GameApp | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-1027 | app | GameApp | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1028 | app | GameApp | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1029 | app | GameApp | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1030 | app | GameApp | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1031 | app | GameApp | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-1032 | app | GameApp | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-1033 | app | AppScope | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1034 | app | AppScope | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1035 | app | AppScope | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1036 | app | AppScope | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1037 | app | AppScope | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1038 | app | AppScope | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1039 | app | AppScope | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-1040 | app | AppScope | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1041 | app | AppScope | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1042 | app | AppScope | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1043 | app | AppScope | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1044 | app | AppScope | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-1045 | app | AppScope | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-1046 | theme | buildGameTheme | 레이아웃: 글자 1.3배 넘침 | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1047 | theme | buildGameTheme | 레이아웃: 긴 번역(영어) | OK | a11y_test 1.3배 en/ko(넘침 예외 없음), 393×852 harness, 세로 고정(main·Info.plist) |
| M0-1048 | theme | buildGameTheme | 접근성: 라벨/시맨틱 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1049 | theme | buildGameTheme | 접근성: 터치 영역 | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1050 | theme | buildGameTheme | 접근성: 화면 읽기 누르기 동작(tap action) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1051 | theme | buildGameTheme | 접근성: 꺼진 상태 알림(enabled 플래그) | OK | semantics 실측(테스트 + 탐침 테스트) |
| M0-1052 | theme | buildGameTheme | 상태: 꺼진(disabled) 부모 안의 색 | OK | 코드 읽기 + 위젯 테스트 |
| M0-1053 | theme | buildGameTheme | 디자인: Figma 크기·모서리·색 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1054 | theme | buildGameTheme | 디자인: 색은 GameColors 이름만 | OK | Figma 01/02 스크린샷과 앱 렌더(Inter 글꼴 적재) 비교, 계획 B-4 값 대조 |
| M0-1055 | theme | buildGameTheme | 누르기: 빠른 두 번 누르기 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1056 | theme | buildGameTheme | 누르기: 바깥 누르기/시스템 뒤로 | OK | 위젯 테스트·탐침 테스트(0/16/40ms 두 번 누르기 android/iOS: 화면 1개만 열림 — Navigator가 push 중 포인터를 막음) |
| M0-1057 | theme | buildGameTheme | 반환: 닫힘 결과 null 처리 | OK | show*Sheet/Dialog가 null을 기본값으로 바꿈, 테스트 |
| M0-1058 | theme | buildGameTheme | 지역: 하드코딩 문자열 없음 | OK | l10n_test, a11y_test en/ko, format_test |
| M0-1059 | boot | main | 예외: 저장소 열기 실패 | FIXED | FIXED: openStorage() 메모리 대체. 테스트 "기기 저장소를 열지 못하면 메모리 저장소로 시작한다" |
| M0-1060 | boot | main | 순서: ensureInitialized 먼저 | OK | main.dart 읽기 |
| M0-1061 | boot | main | 플랫폼: 세로 고정 | OK | main.dart·Info.plist 읽기 |
| M0-1062 | boot | main | 라이선스: OFL 등록 | OK | main.dart LicenseRegistry |
| M0-1063 | boot | main | 개인정보: 네트워크 없음 | OK | source_rules_test(네트워크 API 없음), INTERNET 없음 |
| M0-1064 | boot | main | 성능: 시작 때 동기 읽기 한 번 | OK | 코드 읽기: 작은 JSON(수 KB), 목록 6개 |
| M0-1065 | note | PrefsStorage.getString | 손상: 256KB 넘는 값 | NOTE | NOTE: 무시만 하고 키를 지우지 않음(공간만 차지, 동작 문제 없음) |
| M0-1066 | note | ToolButton | 접근성: 꺼진 토글의 toggled=false | NOTE | NOTE: active=false면 toggled가 null → M1 메모 토글은 꺼짐도 알리도록 매개변수 추가 권장 |
| M0-1067 | note | GameRecord.parse | 손상: last만 깨지고 버킷은 정상 | NOTE | NOTE: 홈 요약이 다음 결과 전까지 빈칸(02 화면 기록은 그대로 보임) |
| M0-1068 | note | RecordBucket.tryParse | 일관성: played < wins+losses+draws | NOTE | NOTE: 검사 안 함. 표시만 쓰므로 위험 없음 |
| M0-1069 | note | GameApp | 지역: 기기 언어 목록의 첫째만 봄 | NOTE | NOTE: [fr, ko] 순서면 영어. 계획 B-10("그 밖의 언어는 en")과 일치 |
| M0-1070 | note | GameFeedback.tap | 플랫폼: iOS SystemSoundType.click 무음 | NOTE | NOTE: 계획 B-8대로 M5 점검 문서에 적음 |
| M0-1071 | note | PrefsStorage.setString | 개인정보: 릴리스 로그(debugPrint) | NOTE | NOTE: 키 이름·오류만 남기고 사용자 값은 안 남김(허용) |
| M0-1072 | l10n | appTitle | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1073 | l10n | appTitle | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1074 | l10n | appTitle | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1075 | l10n | appTitle | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1076 | l10n | appTitle | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1077 | l10n | appTitle | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1078 | l10n | appTitle | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1079 | l10n | appTitle | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1080 | l10n | tagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1081 | l10n | tagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1082 | l10n | tagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1083 | l10n | tagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1084 | l10n | tagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1085 | l10n | tagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1086 | l10n | tagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1087 | l10n | tagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1088 | l10n | continueLabel | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1089 | l10n | continueLabel | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1090 | l10n | continueLabel | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1091 | l10n | continueLabel | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1092 | l10n | continueLabel | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1093 | l10n | continueLabel | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1094 | l10n | continueLabel | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1095 | l10n | continueLabel | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1096 | l10n | continueSemantics | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1097 | l10n | continueSemantics | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1098 | l10n | continueSemantics | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1099 | l10n | continueSemantics | 자리표시자 en=ko 같음 | OK | 스크립트 ['game'] |
| M0-1100 | l10n | continueSemantics | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1101 | l10n | continueSemantics | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1102 | l10n | continueSemantics | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1103 | l10n | continueSemantics | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1104 | l10n | gamesSection | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1105 | l10n | gamesSection | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1106 | l10n | gamesSection | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1107 | l10n | gamesSection | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1108 | l10n | gamesSection | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1109 | l10n | gamesSection | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1110 | l10n | gamesSection | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1111 | l10n | gamesSection | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1112 | l10n | recordsSection | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1113 | l10n | recordsSection | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1114 | l10n | recordsSection | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1115 | l10n | recordsSection | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1116 | l10n | recordsSection | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1117 | l10n | recordsSection | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1118 | l10n | recordsSection | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1119 | l10n | recordsSection | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1120 | l10n | settingsSection | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1121 | l10n | settingsSection | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1122 | l10n | settingsSection | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1123 | l10n | settingsSection | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1124 | l10n | settingsSection | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1125 | l10n | settingsSection | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1126 | l10n | settingsSection | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1127 | l10n | settingsSection | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1128 | l10n | settingsTitle | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1129 | l10n | settingsTitle | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1130 | l10n | settingsTitle | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1131 | l10n | settingsTitle | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1132 | l10n | settingsTitle | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1133 | l10n | settingsTitle | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1134 | l10n | settingsTitle | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1135 | l10n | settingsTitle | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1136 | l10n | sound | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1137 | l10n | sound | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1138 | l10n | sound | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1139 | l10n | sound | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1140 | l10n | sound | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1141 | l10n | sound | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1142 | l10n | sound | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1143 | l10n | sound | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1144 | l10n | haptics | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1145 | l10n | haptics | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1146 | l10n | haptics | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1147 | l10n | haptics | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1148 | l10n | haptics | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1149 | l10n | haptics | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1150 | l10n | haptics | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1151 | l10n | haptics | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1152 | l10n | clearRecords | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1153 | l10n | clearRecords | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1154 | l10n | clearRecords | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1155 | l10n | clearRecords | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1156 | l10n | clearRecords | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1157 | l10n | clearRecords | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1158 | l10n | clearRecords | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1159 | l10n | clearRecords | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1160 | l10n | clearRecordsConfirmTitle | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1161 | l10n | clearRecordsConfirmTitle | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1162 | l10n | clearRecordsConfirmTitle | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1163 | l10n | clearRecordsConfirmTitle | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1164 | l10n | clearRecordsConfirmTitle | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1165 | l10n | clearRecordsConfirmTitle | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1166 | l10n | clearRecordsConfirmTitle | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1167 | l10n | clearRecordsConfirmTitle | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1168 | l10n | clearRecordsConfirmBody | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1169 | l10n | clearRecordsConfirmBody | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1170 | l10n | clearRecordsConfirmBody | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1171 | l10n | clearRecordsConfirmBody | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1172 | l10n | clearRecordsConfirmBody | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1173 | l10n | clearRecordsConfirmBody | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1174 | l10n | clearRecordsConfirmBody | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1175 | l10n | clearRecordsConfirmBody | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1176 | l10n | clearRecordsConfirmAction | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1177 | l10n | clearRecordsConfirmAction | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1178 | l10n | clearRecordsConfirmAction | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1179 | l10n | clearRecordsConfirmAction | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1180 | l10n | clearRecordsConfirmAction | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1181 | l10n | clearRecordsConfirmAction | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1182 | l10n | clearRecordsConfirmAction | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1183 | l10n | clearRecordsConfirmAction | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1184 | l10n | cancel | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1185 | l10n | cancel | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1186 | l10n | cancel | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1187 | l10n | cancel | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1188 | l10n | cancel | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1189 | l10n | cancel | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1190 | l10n | cancel | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1191 | l10n | cancel | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1192 | l10n | privacyNote | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1193 | l10n | privacyNote | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1194 | l10n | privacyNote | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1195 | l10n | privacyNote | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1196 | l10n | privacyNote | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1197 | l10n | privacyNote | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1198 | l10n | privacyNote | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1199 | l10n | privacyNote | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1200 | l10n | versionLine | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1201 | l10n | versionLine | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1202 | l10n | versionLine | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1203 | l10n | versionLine | 자리표시자 en=ko 같음 | OK | 스크립트 ['version'] |
| M0-1204 | l10n | versionLine | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1205 | l10n | versionLine | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1206 | l10n | versionLine | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1207 | l10n | versionLine | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1208 | l10n | homeEmpty | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1209 | l10n | homeEmpty | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1210 | l10n | homeEmpty | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1211 | l10n | homeEmpty | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1212 | l10n | homeEmpty | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1213 | l10n | homeEmpty | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1214 | l10n | homeEmpty | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1215 | l10n | homeEmpty | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1216 | l10n | back | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1217 | l10n | back | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1218 | l10n | back | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1219 | l10n | back | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1220 | l10n | back | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1221 | l10n | back | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1222 | l10n | back | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1223 | l10n | back | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1224 | l10n | rules | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1225 | l10n | rules | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1226 | l10n | rules | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1227 | l10n | rules | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1228 | l10n | rules | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1229 | l10n | rules | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1230 | l10n | rules | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1231 | l10n | rules | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1232 | l10n | pause | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1233 | l10n | pause | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1234 | l10n | pause | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1235 | l10n | pause | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1236 | l10n | pause | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1237 | l10n | pause | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1238 | l10n | pause | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1239 | l10n | pause | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1240 | l10n | rulesTitle | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1241 | l10n | rulesTitle | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1242 | l10n | rulesTitle | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1243 | l10n | rulesTitle | 자리표시자 en=ko 같음 | OK | 스크립트 ['game'] |
| M0-1244 | l10n | rulesTitle | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1245 | l10n | rulesTitle | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1246 | l10n | rulesTitle | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1247 | l10n | rulesTitle | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1248 | l10n | rulesOk | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1249 | l10n | rulesOk | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1250 | l10n | rulesOk | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1251 | l10n | rulesOk | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1252 | l10n | rulesOk | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1253 | l10n | rulesOk | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1254 | l10n | rulesOk | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1255 | l10n | rulesOk | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1256 | l10n | pausedTitle | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1257 | l10n | pausedTitle | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1258 | l10n | pausedTitle | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1259 | l10n | pausedTitle | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1260 | l10n | pausedTitle | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1261 | l10n | pausedTitle | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1262 | l10n | pausedTitle | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1263 | l10n | pausedTitle | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1264 | l10n | pausedBody | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1265 | l10n | pausedBody | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1266 | l10n | pausedBody | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1267 | l10n | pausedBody | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1268 | l10n | pausedBody | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1269 | l10n | pausedBody | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1270 | l10n | pausedBody | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1271 | l10n | pausedBody | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1272 | l10n | resume | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1273 | l10n | resume | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1274 | l10n | resume | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1275 | l10n | resume | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1276 | l10n | resume | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1277 | l10n | resume | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1278 | l10n | resume | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1279 | l10n | resume | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1280 | l10n | newGame | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1281 | l10n | newGame | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1282 | l10n | newGame | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1283 | l10n | newGame | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1284 | l10n | newGame | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1285 | l10n | newGame | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1286 | l10n | newGame | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1287 | l10n | newGame | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1288 | l10n | backToList | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1289 | l10n | backToList | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1290 | l10n | backToList | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1291 | l10n | backToList | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1292 | l10n | backToList | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1293 | l10n | backToList | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1294 | l10n | backToList | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1295 | l10n | backToList | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1296 | l10n | chooseDifficulty | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1297 | l10n | chooseDifficulty | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1298 | l10n | chooseDifficulty | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1299 | l10n | chooseDifficulty | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1300 | l10n | chooseDifficulty | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1301 | l10n | chooseDifficulty | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1302 | l10n | chooseDifficulty | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1303 | l10n | chooseDifficulty | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1304 | l10n | start | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1305 | l10n | start | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1306 | l10n | start | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1307 | l10n | start | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1308 | l10n | start | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1309 | l10n | start | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1310 | l10n | start | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1311 | l10n | start | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1312 | l10n | difficultyEasy | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1313 | l10n | difficultyEasy | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1314 | l10n | difficultyEasy | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1315 | l10n | difficultyEasy | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1316 | l10n | difficultyEasy | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1317 | l10n | difficultyEasy | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1318 | l10n | difficultyEasy | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1319 | l10n | difficultyEasy | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1320 | l10n | difficultyNormal | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1321 | l10n | difficultyNormal | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1322 | l10n | difficultyNormal | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1323 | l10n | difficultyNormal | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1324 | l10n | difficultyNormal | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1325 | l10n | difficultyNormal | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1326 | l10n | difficultyNormal | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1327 | l10n | difficultyNormal | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1328 | l10n | difficultyHard | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1329 | l10n | difficultyHard | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1330 | l10n | difficultyHard | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1331 | l10n | difficultyHard | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1332 | l10n | difficultyHard | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1333 | l10n | difficultyHard | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1334 | l10n | difficultyHard | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1335 | l10n | difficultyHard | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1336 | l10n | newBest | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1337 | l10n | newBest | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1338 | l10n | newBest | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1339 | l10n | newBest | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1340 | l10n | newBest | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1341 | l10n | newBest | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1342 | l10n | newBest | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1343 | l10n | newBest | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1344 | l10n | noRecord | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1345 | l10n | noRecord | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1346 | l10n | noRecord | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1347 | l10n | noRecord | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1348 | l10n | noRecord | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1349 | l10n | noRecord | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1350 | l10n | noRecord | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1351 | l10n | noRecord | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1352 | l10n | resultSolved | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1353 | l10n | resultSolved | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1354 | l10n | resultSolved | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1355 | l10n | resultSolved | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1356 | l10n | resultSolved | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1357 | l10n | resultSolved | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1358 | l10n | resultSolved | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1359 | l10n | resultSolved | 코드에서 쓰임(죽은 키 아님) | NOTE | NOTE: M0에서 아직 안 쓰는 키(뒤 단계 결과 제목 등, 계획 B-13대로 미리 넣음) |
| M0-1360 | l10n | resultWon | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1361 | l10n | resultWon | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1362 | l10n | resultWon | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1363 | l10n | resultWon | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1364 | l10n | resultWon | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1365 | l10n | resultWon | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1366 | l10n | resultWon | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1367 | l10n | resultWon | 코드에서 쓰임(죽은 키 아님) | NOTE | NOTE: M0에서 아직 안 쓰는 키(뒤 단계 결과 제목 등, 계획 B-13대로 미리 넣음) |
| M0-1368 | l10n | resultLost | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1369 | l10n | resultLost | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1370 | l10n | resultLost | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1371 | l10n | resultLost | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1372 | l10n | resultLost | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1373 | l10n | resultLost | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1374 | l10n | resultLost | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1375 | l10n | resultLost | 코드에서 쓰임(죽은 키 아님) | NOTE | NOTE: M0에서 아직 안 쓰는 키(뒤 단계 결과 제목 등, 계획 B-13대로 미리 넣음) |
| M0-1376 | l10n | resultDraw | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1377 | l10n | resultDraw | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1378 | l10n | resultDraw | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1379 | l10n | resultDraw | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1380 | l10n | resultDraw | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1381 | l10n | resultDraw | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1382 | l10n | resultDraw | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1383 | l10n | resultDraw | 코드에서 쓰임(죽은 키 아님) | NOTE | NOTE: M0에서 아직 안 쓰는 키(뒤 단계 결과 제목 등, 계획 B-13대로 미리 넣음) |
| M0-1384 | l10n | resultGameOver | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1385 | l10n | resultGameOver | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1386 | l10n | resultGameOver | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1387 | l10n | resultGameOver | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1388 | l10n | resultGameOver | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1389 | l10n | resultGameOver | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1390 | l10n | resultGameOver | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1391 | l10n | resultGameOver | 코드에서 쓰임(죽은 키 아님) | NOTE | NOTE: M0에서 아직 안 쓰는 키(뒤 단계 결과 제목 등, 계획 B-13대로 미리 넣음) |
| M0-1392 | l10n | progressCellsLeft | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1393 | l10n | progressCellsLeft | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1394 | l10n | progressCellsLeft | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1395 | l10n | progressCellsLeft | 자리표시자 en=ko 같음 | OK | 스크립트 ['count'] |
| M0-1396 | l10n | progressCellsLeft | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1397 | l10n | progressCellsLeft | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1398 | l10n | progressCellsLeft | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1399 | l10n | progressCellsLeft | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1400 | l10n | progressScore | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1401 | l10n | progressScore | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1402 | l10n | progressScore | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1403 | l10n | progressScore | 자리표시자 en=ko 같음 | OK | 스크립트 ['score'] |
| M0-1404 | l10n | progressScore | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1405 | l10n | progressScore | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1406 | l10n | progressScore | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1407 | l10n | progressScore | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1408 | l10n | progressMinesLeft | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1409 | l10n | progressMinesLeft | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1410 | l10n | progressMinesLeft | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1411 | l10n | progressMinesLeft | 자리표시자 en=ko 같음 | OK | 스크립트 ['count'] |
| M0-1412 | l10n | progressMinesLeft | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1413 | l10n | progressMinesLeft | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1414 | l10n | progressMinesLeft | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1415 | l10n | progressMinesLeft | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1416 | l10n | progressCardsLeft | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1417 | l10n | progressCardsLeft | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1418 | l10n | progressCardsLeft | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1419 | l10n | progressCardsLeft | 자리표시자 en=ko 같음 | OK | 스크립트 ['count'] |
| M0-1420 | l10n | progressCardsLeft | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1421 | l10n | progressCardsLeft | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1422 | l10n | progressCardsLeft | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1423 | l10n | progressCardsLeft | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1424 | l10n | progressMoves | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1425 | l10n | progressMoves | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1426 | l10n | progressMoves | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1427 | l10n | progressMoves | 자리표시자 en=ko 같음 | OK | 스크립트 ['count'] |
| M0-1428 | l10n | progressMoves | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1429 | l10n | progressMoves | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1430 | l10n | progressMoves | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1431 | l10n | progressMoves | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1432 | l10n | summaryBest | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1433 | l10n | summaryBest | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1434 | l10n | summaryBest | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1435 | l10n | summaryBest | 자리표시자 en=ko 같음 | OK | 스크립트 ['value'] |
| M0-1436 | l10n | summaryBest | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1437 | l10n | summaryBest | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1438 | l10n | summaryBest | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1439 | l10n | summaryBest | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1440 | l10n | summaryWins | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1441 | l10n | summaryWins | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1442 | l10n | summaryWins | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1443 | l10n | summaryWins | 자리표시자 en=ko 같음 | OK | 스크립트 ['count'] |
| M0-1444 | l10n | summaryWins | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1445 | l10n | summaryWins | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1446 | l10n | summaryWins | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1447 | l10n | summaryWins | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1448 | l10n | recordBestScore | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1449 | l10n | recordBestScore | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1450 | l10n | recordBestScore | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1451 | l10n | recordBestScore | 자리표시자 en=ko 같음 | OK | 스크립트 ['value'] |
| M0-1452 | l10n | recordBestScore | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1453 | l10n | recordBestScore | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1454 | l10n | recordBestScore | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1455 | l10n | recordBestScore | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1456 | l10n | recordBestScoreTile | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1457 | l10n | recordBestScoreTile | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1458 | l10n | recordBestScoreTile | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1459 | l10n | recordBestScoreTile | 자리표시자 en=ko 같음 | OK | 스크립트 ['score', 'tile'] |
| M0-1460 | l10n | recordBestScoreTile | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1461 | l10n | recordBestScoreTile | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1462 | l10n | recordBestScoreTile | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1463 | l10n | recordBestScoreTile | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1464 | l10n | recordLevelTime | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1465 | l10n | recordLevelTime | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1466 | l10n | recordLevelTime | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1467 | l10n | recordLevelTime | 자리표시자 en=ko 같음 | OK | 스크립트 ['level', 'time'] |
| M0-1468 | l10n | recordLevelTime | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1469 | l10n | recordLevelTime | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1470 | l10n | recordLevelTime | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1471 | l10n | recordLevelTime | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1472 | l10n | recordWinsFastest | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1473 | l10n | recordWinsFastest | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1474 | l10n | recordWinsFastest | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1475 | l10n | recordWinsFastest | 자리표시자 en=ko 같음 | OK | 스크립트 ['time', 'wins'] |
| M0-1476 | l10n | recordWinsFastest | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1477 | l10n | recordWinsFastest | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1478 | l10n | recordWinsFastest | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1479 | l10n | recordWinsFastest | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1480 | l10n | recordWinsLosses | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1481 | l10n | recordWinsLosses | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1482 | l10n | recordWinsLosses | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1483 | l10n | recordWinsLosses | 자리표시자 en=ko 같음 | OK | 스크립트 ['losses', 'wins'] |
| M0-1484 | l10n | recordWinsLosses | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1485 | l10n | recordWinsLosses | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1486 | l10n | recordWinsLosses | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1487 | l10n | recordWinsLosses | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1488 | l10n | sudokuName | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1489 | l10n | sudokuName | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1490 | l10n | sudokuName | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1491 | l10n | sudokuName | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1492 | l10n | sudokuName | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1493 | l10n | sudokuName | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1494 | l10n | sudokuName | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1495 | l10n | sudokuName | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1496 | l10n | sudokuTagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1497 | l10n | sudokuTagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1498 | l10n | sudokuTagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1499 | l10n | sudokuTagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1500 | l10n | sudokuTagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1501 | l10n | sudokuTagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1502 | l10n | sudokuTagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1503 | l10n | sudokuTagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1504 | l10n | sudokuRule1 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1505 | l10n | sudokuRule1 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1506 | l10n | sudokuRule1 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1507 | l10n | sudokuRule1 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1508 | l10n | sudokuRule1 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1509 | l10n | sudokuRule1 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1510 | l10n | sudokuRule1 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1511 | l10n | sudokuRule1 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1512 | l10n | sudokuRule2 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1513 | l10n | sudokuRule2 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1514 | l10n | sudokuRule2 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1515 | l10n | sudokuRule2 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1516 | l10n | sudokuRule2 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1517 | l10n | sudokuRule2 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1518 | l10n | sudokuRule2 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1519 | l10n | sudokuRule2 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1520 | l10n | sudokuRule3 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1521 | l10n | sudokuRule3 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1522 | l10n | sudokuRule3 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1523 | l10n | sudokuRule3 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1524 | l10n | sudokuRule3 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1525 | l10n | sudokuRule3 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1526 | l10n | sudokuRule3 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1527 | l10n | sudokuRule3 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1528 | l10n | sudokuHintEasy | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1529 | l10n | sudokuHintEasy | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1530 | l10n | sudokuHintEasy | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1531 | l10n | sudokuHintEasy | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1532 | l10n | sudokuHintEasy | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1533 | l10n | sudokuHintEasy | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1534 | l10n | sudokuHintEasy | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1535 | l10n | sudokuHintEasy | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1536 | l10n | sudokuHintNormal | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1537 | l10n | sudokuHintNormal | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1538 | l10n | sudokuHintNormal | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1539 | l10n | sudokuHintNormal | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1540 | l10n | sudokuHintNormal | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1541 | l10n | sudokuHintNormal | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1542 | l10n | sudokuHintNormal | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1543 | l10n | sudokuHintNormal | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1544 | l10n | sudokuHintHard | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1545 | l10n | sudokuHintHard | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1546 | l10n | sudokuHintHard | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1547 | l10n | sudokuHintHard | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1548 | l10n | sudokuHintHard | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1549 | l10n | sudokuHintHard | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1550 | l10n | sudokuHintHard | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1551 | l10n | sudokuHintHard | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1552 | l10n | blocksName | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1553 | l10n | blocksName | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1554 | l10n | blocksName | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1555 | l10n | blocksName | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1556 | l10n | blocksName | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1557 | l10n | blocksName | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1558 | l10n | blocksName | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1559 | l10n | blocksName | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1560 | l10n | blocksTagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1561 | l10n | blocksTagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1562 | l10n | blocksTagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1563 | l10n | blocksTagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1564 | l10n | blocksTagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1565 | l10n | blocksTagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1566 | l10n | blocksTagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1567 | l10n | blocksTagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1568 | l10n | blocksRule1 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1569 | l10n | blocksRule1 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1570 | l10n | blocksRule1 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1571 | l10n | blocksRule1 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1572 | l10n | blocksRule1 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1573 | l10n | blocksRule1 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1574 | l10n | blocksRule1 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1575 | l10n | blocksRule1 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1576 | l10n | blocksRule2 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1577 | l10n | blocksRule2 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1578 | l10n | blocksRule2 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1579 | l10n | blocksRule2 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1580 | l10n | blocksRule2 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1581 | l10n | blocksRule2 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1582 | l10n | blocksRule2 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1583 | l10n | blocksRule2 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1584 | l10n | blocksRule3 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1585 | l10n | blocksRule3 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1586 | l10n | blocksRule3 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1587 | l10n | blocksRule3 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1588 | l10n | blocksRule3 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1589 | l10n | blocksRule3 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1590 | l10n | blocksRule3 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1591 | l10n | blocksRule3 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1592 | l10n | minesName | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1593 | l10n | minesName | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1594 | l10n | minesName | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1595 | l10n | minesName | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1596 | l10n | minesName | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1597 | l10n | minesName | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1598 | l10n | minesName | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1599 | l10n | minesName | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1600 | l10n | minesTagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1601 | l10n | minesTagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1602 | l10n | minesTagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1603 | l10n | minesTagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1604 | l10n | minesTagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1605 | l10n | minesTagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1606 | l10n | minesTagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1607 | l10n | minesTagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1608 | l10n | minesRule1 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1609 | l10n | minesRule1 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1610 | l10n | minesRule1 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1611 | l10n | minesRule1 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1612 | l10n | minesRule1 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1613 | l10n | minesRule1 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1614 | l10n | minesRule1 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1615 | l10n | minesRule1 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1616 | l10n | minesRule2 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1617 | l10n | minesRule2 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1618 | l10n | minesRule2 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1619 | l10n | minesRule2 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1620 | l10n | minesRule2 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1621 | l10n | minesRule2 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1622 | l10n | minesRule2 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1623 | l10n | minesRule2 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1624 | l10n | minesRule3 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1625 | l10n | minesRule3 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1626 | l10n | minesRule3 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1627 | l10n | minesRule3 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1628 | l10n | minesRule3 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1629 | l10n | minesRule3 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1630 | l10n | minesRule3 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1631 | l10n | minesRule3 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1632 | l10n | minesHintEasy | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1633 | l10n | minesHintEasy | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1634 | l10n | minesHintEasy | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1635 | l10n | minesHintEasy | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1636 | l10n | minesHintEasy | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1637 | l10n | minesHintEasy | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1638 | l10n | minesHintEasy | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1639 | l10n | minesHintEasy | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1640 | l10n | minesHintNormal | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1641 | l10n | minesHintNormal | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1642 | l10n | minesHintNormal | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1643 | l10n | minesHintNormal | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1644 | l10n | minesHintNormal | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1645 | l10n | minesHintNormal | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1646 | l10n | minesHintNormal | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1647 | l10n | minesHintNormal | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1648 | l10n | minesHintHard | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1649 | l10n | minesHintHard | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1650 | l10n | minesHintHard | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1651 | l10n | minesHintHard | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1652 | l10n | minesHintHard | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1653 | l10n | minesHintHard | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1654 | l10n | minesHintHard | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1655 | l10n | minesHintHard | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1656 | l10n | mergeName | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1657 | l10n | mergeName | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1658 | l10n | mergeName | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1659 | l10n | mergeName | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1660 | l10n | mergeName | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1661 | l10n | mergeName | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1662 | l10n | mergeName | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1663 | l10n | mergeName | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1664 | l10n | mergeTagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1665 | l10n | mergeTagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1666 | l10n | mergeTagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1667 | l10n | mergeTagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1668 | l10n | mergeTagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1669 | l10n | mergeTagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1670 | l10n | mergeTagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1671 | l10n | mergeTagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1672 | l10n | mergeRule1 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1673 | l10n | mergeRule1 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1674 | l10n | mergeRule1 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1675 | l10n | mergeRule1 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1676 | l10n | mergeRule1 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1677 | l10n | mergeRule1 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1678 | l10n | mergeRule1 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1679 | l10n | mergeRule1 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1680 | l10n | mergeRule2 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1681 | l10n | mergeRule2 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1682 | l10n | mergeRule2 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1683 | l10n | mergeRule2 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1684 | l10n | mergeRule2 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1685 | l10n | mergeRule2 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1686 | l10n | mergeRule2 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1687 | l10n | mergeRule2 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1688 | l10n | mergeRule3 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1689 | l10n | mergeRule3 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1690 | l10n | mergeRule3 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1691 | l10n | mergeRule3 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1692 | l10n | mergeRule3 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1693 | l10n | mergeRule3 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1694 | l10n | mergeRule3 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1695 | l10n | mergeRule3 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1696 | l10n | solitaireName | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1697 | l10n | solitaireName | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1698 | l10n | solitaireName | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1699 | l10n | solitaireName | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1700 | l10n | solitaireName | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1701 | l10n | solitaireName | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1702 | l10n | solitaireName | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1703 | l10n | solitaireName | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1704 | l10n | solitaireTagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1705 | l10n | solitaireTagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1706 | l10n | solitaireTagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1707 | l10n | solitaireTagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1708 | l10n | solitaireTagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1709 | l10n | solitaireTagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1710 | l10n | solitaireTagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1711 | l10n | solitaireTagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1712 | l10n | solitaireRule1 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1713 | l10n | solitaireRule1 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1714 | l10n | solitaireRule1 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1715 | l10n | solitaireRule1 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1716 | l10n | solitaireRule1 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1717 | l10n | solitaireRule1 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1718 | l10n | solitaireRule1 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1719 | l10n | solitaireRule1 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1720 | l10n | solitaireRule2 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1721 | l10n | solitaireRule2 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1722 | l10n | solitaireRule2 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1723 | l10n | solitaireRule2 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1724 | l10n | solitaireRule2 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1725 | l10n | solitaireRule2 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1726 | l10n | solitaireRule2 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1727 | l10n | solitaireRule2 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1728 | l10n | solitaireRule3 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1729 | l10n | solitaireRule3 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1730 | l10n | solitaireRule3 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1731 | l10n | solitaireRule3 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1732 | l10n | solitaireRule3 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1733 | l10n | solitaireRule3 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1734 | l10n | solitaireRule3 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1735 | l10n | solitaireRule3 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1736 | l10n | omokName | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1737 | l10n | omokName | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1738 | l10n | omokName | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1739 | l10n | omokName | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1740 | l10n | omokName | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1741 | l10n | omokName | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1742 | l10n | omokName | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1743 | l10n | omokName | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1744 | l10n | omokTagline | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1745 | l10n | omokTagline | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1746 | l10n | omokTagline | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1747 | l10n | omokTagline | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1748 | l10n | omokTagline | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1749 | l10n | omokTagline | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1750 | l10n | omokTagline | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1751 | l10n | omokTagline | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1752 | l10n | omokRule1 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1753 | l10n | omokRule1 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1754 | l10n | omokRule1 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1755 | l10n | omokRule1 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1756 | l10n | omokRule1 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1757 | l10n | omokRule1 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1758 | l10n | omokRule1 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1759 | l10n | omokRule1 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1760 | l10n | omokRule2 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1761 | l10n | omokRule2 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1762 | l10n | omokRule2 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1763 | l10n | omokRule2 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1764 | l10n | omokRule2 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1765 | l10n | omokRule2 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1766 | l10n | omokRule2 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1767 | l10n | omokRule2 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1768 | l10n | omokRule3 | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1769 | l10n | omokRule3 | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1770 | l10n | omokRule3 | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1771 | l10n | omokRule3 | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1772 | l10n | omokRule3 | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1773 | l10n | omokRule3 | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1774 | l10n | omokRule3 | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1775 | l10n | omokRule3 | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1776 | l10n | omokHintEasy | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1777 | l10n | omokHintEasy | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1778 | l10n | omokHintEasy | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1779 | l10n | omokHintEasy | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1780 | l10n | omokHintEasy | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1781 | l10n | omokHintEasy | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1782 | l10n | omokHintEasy | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1783 | l10n | omokHintEasy | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1784 | l10n | omokHintNormal | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1785 | l10n | omokHintNormal | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1786 | l10n | omokHintNormal | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1787 | l10n | omokHintNormal | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1788 | l10n | omokHintNormal | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1789 | l10n | omokHintNormal | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1790 | l10n | omokHintNormal | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1791 | l10n | omokHintNormal | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1792 | l10n | omokHintHard | 키: 한국어에 있음 | OK | 스크립트 |
| M0-1793 | l10n | omokHintHard | 값: 영어 비어 있지 않음 | OK | 스크립트 |
| M0-1794 | l10n | omokHintHard | 값: 한국어 비어 있지 않음 | OK | 스크립트 |
| M0-1795 | l10n | omokHintHard | 자리표시자 en=ko 같음 | OK | 스크립트 [] |
| M0-1796 | l10n | omokHintHard | 상표 이름 없음(테트리스·2048·마인스위퍼·오델로 등) | OK | 스크립트 정규식 |
| M0-1797 | l10n | omokHintHard | 생성 코드에 게터 있음(gen-l10n 최신) | OK | 스크립트 + gen-l10n 후 git diff 없음 |
| M0-1798 | l10n | omokHintHard | 자리표시자 형 선언(String/int) | OK | 스크립트 |
| M0-1799 | l10n | omokHintHard | 코드에서 쓰임(죽은 키 아님) | OK | 스크립트 |
| M0-1800 | theme | GameColors.ink | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FF2C2C2C |
| M0-1801 | theme | GameColors.ink | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1802 | theme | GameColors.ink | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1803 | theme | GameColors.ink | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1804 | theme | GameColors.red | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFFF383C |
| M0-1805 | theme | GameColors.red | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1806 | theme | GameColors.red | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1807 | theme | GameColors.red | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1808 | theme | GameColors.sub | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FF757575 |
| M0-1809 | theme | GameColors.sub | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1810 | theme | GameColors.sub | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1811 | theme | GameColors.sub | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1812 | theme | GameColors.border | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFD9D9D9 |
| M0-1813 | theme | GameColors.border | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1814 | theme | GameColors.border | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1815 | theme | GameColors.border | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1816 | theme | GameColors.divider | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFE6E6E6 |
| M0-1817 | theme | GameColors.divider | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1818 | theme | GameColors.divider | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1819 | theme | GameColors.divider | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1820 | theme | GameColors.surface | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFF5F5F5 |
| M0-1821 | theme | GameColors.surface | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1822 | theme | GameColors.surface | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1823 | theme | GameColors.surface | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1824 | theme | GameColors.surface2 | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFF0F0F0 |
| M0-1825 | theme | GameColors.surface2 | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1826 | theme | GameColors.surface2 | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1827 | theme | GameColors.surface2 | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1828 | theme | GameColors.white | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFFFFFFF |
| M0-1829 | theme | GameColors.white | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1830 | theme | GameColors.white | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1831 | theme | GameColors.white | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1832 | theme | GameColors.background | 값이 계획 2장/B-4와 같음 | OK | 스크립트 white |
| M0-1833 | theme | GameColors.background | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1834 | theme | GameColors.background | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1835 | theme | GameColors.background | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1836 | theme | GameColors.blue | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FF5CA2F0 |
| M0-1837 | theme | GameColors.blue | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1838 | theme | GameColors.blue | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1839 | theme | GameColors.blue | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1840 | theme | GameColors.blockLanded | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFC8C8C8 |
| M0-1841 | theme | GameColors.blockLanded | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1842 | theme | GameColors.blockLanded | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1843 | theme | GameColors.blockLanded | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1844 | theme | GameColors.cardRed | 값이 계획 2장/B-4와 같음 | OK | 스크립트 FFE0524F |
| M0-1845 | theme | GameColors.cardRed | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1846 | theme | GameColors.cardRed | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1847 | theme | GameColors.cardRed | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1848 | theme | GameColors.transparent | 값이 계획 2장/B-4와 같음 | OK | 스크립트 00000000 |
| M0-1849 | theme | GameColors.transparent | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1850 | theme | GameColors.transparent | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1851 | theme | GameColors.transparent | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1852 | theme | GameColors.scrim | 값이 계획 2장/B-4와 같음 | OK | 스크립트 66000000 |
| M0-1853 | theme | GameColors.scrim | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1854 | theme | GameColors.scrim | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1855 | theme | GameColors.scrim | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1856 | theme | GameColors.whiteSoft | 값이 계획 2장/B-4와 같음 | OK | 스크립트 B3FFFFFF |
| M0-1857 | theme | GameColors.whiteSoft | 이름으로만 쓰임(Color(0x 직접 사용은 theme만) | OK | source_rules_test |
| M0-1858 | theme | GameColors.whiteSoft | 다크 모드 의존 없음(밝은 테마만) | OK | game_theme themeMode light |
| M0-1859 | theme | GameColors.whiteSoft | 빨강은 지정된 곳에만 | OK | GameColors.red 사용 3곳(기록 지우기 글자·확인 버튼) |
| M0-1860 | theme | 대비 ink/FFFFFF | WCAG 대비 본문 글자 | OK | 스크립트 13.97:1 |
| M0-1861 | theme | 대비 sub/FFFFFF | WCAG 대비 보조 글자 | OK | 스크립트 4.61:1 |
| M0-1862 | theme | 대비 red/FFFFFF | WCAG 대비 기록 지우기(큰 글자 아님) | NOTE | 스크립트 3.57:1 — NOTE: AA 4.5 미만(3:1 이상). Figma 지정 색이라 유지, M5 접근성 점검에서 다시 볼 것 |
| M0-1863 | theme | 대비 FFFFFF/2C2C2C | WCAG 대비 이어 하기 카드 제목 | OK | 스크립트 13.97:1 |
| M0-1864 | theme | 대비 ink/F5F5F5 | WCAG 대비 선택된 난이도 줄 | OK | 스크립트 12.81:1 |
| M0-1865 | theme | 대비 sub/F5F5F5 | WCAG 대비 아이콘 상자 옆 | NOTE | 스크립트 4.23:1 — NOTE: AA 4.5 미만(3:1 이상). Figma 지정 색이라 유지, M5 접근성 점검에서 다시 볼 것 |
| M0-1866 | theme | 대비 ink/F0F0F0 | WCAG 대비 최고 기록 알약 | OK | 스크립트 12.25:1 |
| M0-1867 | theme | GameText.logo | 글꼴 Inter | OK | 스크립트 |
| M0-1868 | theme | GameText.logo | 크기가 계획 B-4와 같음 | OK | 34.0 |
| M0-1869 | theme | GameText.logo | 굵기가 계획 B-4와 같음 | OK | w700 |
| M0-1870 | theme | GameText.logo | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1871 | theme | GameText.logo | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1872 | theme | GameText.logo | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1873 | theme | GameText.tagline | 글꼴 Inter | OK | 스크립트 |
| M0-1874 | theme | GameText.tagline | 크기가 계획 B-4와 같음 | OK | 14.0 |
| M0-1875 | theme | GameText.tagline | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1876 | theme | GameText.tagline | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1877 | theme | GameText.tagline | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1878 | theme | GameText.tagline | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1879 | theme | GameText.barTitle | 글꼴 Inter | OK | 스크립트 |
| M0-1880 | theme | GameText.barTitle | 크기가 계획 B-4와 같음 | OK | 17.0 |
| M0-1881 | theme | GameText.barTitle | 굵기가 계획 B-4와 같음 | OK | w600 |
| M0-1882 | theme | GameText.barTitle | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1883 | theme | GameText.barTitle | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1884 | theme | GameText.barTitle | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1885 | theme | GameText.section | 글꼴 Inter | OK | 스크립트 |
| M0-1886 | theme | GameText.section | 크기가 계획 B-4와 같음 | OK | 13.0 |
| M0-1887 | theme | GameText.section | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1888 | theme | GameText.section | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1889 | theme | GameText.section | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1890 | theme | GameText.section | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1891 | theme | GameText.listName | 글꼴 Inter | OK | 스크립트 |
| M0-1892 | theme | GameText.listName | 크기가 계획 B-4와 같음 | OK | 16.0 |
| M0-1893 | theme | GameText.listName | 굵기가 계획 B-4와 같음 | OK | w600 |
| M0-1894 | theme | GameText.listName | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1895 | theme | GameText.listName | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1896 | theme | GameText.listName | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1897 | theme | GameText.small | 글꼴 Inter | OK | 스크립트 |
| M0-1898 | theme | GameText.small | 크기가 계획 B-4와 같음 | OK | 13.0 |
| M0-1899 | theme | GameText.small | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1900 | theme | GameText.small | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1901 | theme | GameText.small | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1902 | theme | GameText.small | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1903 | theme | GameText.rowName | 글꼴 Inter | OK | 스크립트 |
| M0-1904 | theme | GameText.rowName | 크기가 계획 B-4와 같음 | OK | 15.0 |
| M0-1905 | theme | GameText.rowName | 굵기가 계획 B-4와 같음 | OK | w600 |
| M0-1906 | theme | GameText.rowName | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1907 | theme | GameText.rowName | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1908 | theme | GameText.rowName | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1909 | theme | GameText.rowLabel | 글꼴 Inter | OK | 스크립트 |
| M0-1910 | theme | GameText.rowLabel | 크기가 계획 B-4와 같음 | OK | 15.0 |
| M0-1911 | theme | GameText.rowLabel | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1912 | theme | GameText.rowLabel | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1913 | theme | GameText.rowLabel | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1914 | theme | GameText.rowLabel | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1915 | theme | GameText.cardTitle | 글꼴 Inter | OK | 스크립트 |
| M0-1916 | theme | GameText.cardTitle | 크기가 계획 B-4와 같음 | OK | 20.0 |
| M0-1917 | theme | GameText.cardTitle | 굵기가 계획 B-4와 같음 | OK | w700 |
| M0-1918 | theme | GameText.cardTitle | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1919 | theme | GameText.cardTitle | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1920 | theme | GameText.cardTitle | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1921 | theme | GameText.cardSmall | 글꼴 Inter | OK | 스크립트 |
| M0-1922 | theme | GameText.cardSmall | 크기가 계획 B-4와 같음 | OK | 12.0 |
| M0-1923 | theme | GameText.cardSmall | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1924 | theme | GameText.cardSmall | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1925 | theme | GameText.cardSmall | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1926 | theme | GameText.cardSmall | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1927 | theme | GameText.cardProgress | 글꼴 Inter | OK | 스크립트 |
| M0-1928 | theme | GameText.cardProgress | 크기가 계획 B-4와 같음 | OK | 13.0 |
| M0-1929 | theme | GameText.cardProgress | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1930 | theme | GameText.cardProgress | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1931 | theme | GameText.cardProgress | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1932 | theme | GameText.cardProgress | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1933 | theme | GameText.sheetTitle | 글꼴 Inter | OK | 스크립트 |
| M0-1934 | theme | GameText.sheetTitle | 크기가 계획 B-4와 같음 | OK | 20.0 |
| M0-1935 | theme | GameText.sheetTitle | 굵기가 계획 B-4와 같음 | OK | w700 |
| M0-1936 | theme | GameText.sheetTitle | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1937 | theme | GameText.sheetTitle | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1938 | theme | GameText.sheetTitle | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1939 | theme | GameText.sheetBody | 글꼴 Inter | OK | 스크립트 |
| M0-1940 | theme | GameText.sheetBody | 크기가 계획 B-4와 같음 | OK | 14.0 |
| M0-1941 | theme | GameText.sheetBody | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1942 | theme | GameText.sheetBody | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1943 | theme | GameText.sheetBody | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1944 | theme | GameText.sheetBody | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1945 | theme | GameText.rule | 글꼴 Inter | OK | 스크립트 |
| M0-1946 | theme | GameText.rule | 크기가 계획 B-4와 같음 | OK | 15.0 |
| M0-1947 | theme | GameText.rule | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1948 | theme | GameText.rule | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1949 | theme | GameText.rule | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1950 | theme | GameText.rule | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1951 | theme | GameText.button | 글꼴 Inter | OK | 스크립트 |
| M0-1952 | theme | GameText.button | 크기가 계획 B-4와 같음 | OK | 16.0 |
| M0-1953 | theme | GameText.button | 굵기가 계획 B-4와 같음 | OK | w600 |
| M0-1954 | theme | GameText.button | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1955 | theme | GameText.button | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1956 | theme | GameText.button | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1957 | theme | GameText.option | 글꼴 Inter | OK | 스크립트 |
| M0-1958 | theme | GameText.option | 크기가 계획 B-4와 같음 | OK | 16.0 |
| M0-1959 | theme | GameText.option | 굵기가 계획 B-4와 같음 | OK | w500 |
| M0-1960 | theme | GameText.option | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1961 | theme | GameText.option | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1962 | theme | GameText.option | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1963 | theme | GameText.info | 글꼴 Inter | OK | 스크립트 |
| M0-1964 | theme | GameText.info | 크기가 계획 B-4와 같음 | OK | 14.0 |
| M0-1965 | theme | GameText.info | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1966 | theme | GameText.info | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1967 | theme | GameText.info | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1968 | theme | GameText.info | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1969 | theme | GameText.hint | 글꼴 Inter | OK | 스크립트 |
| M0-1970 | theme | GameText.hint | 크기가 계획 B-4와 같음 | OK | 13.0 |
| M0-1971 | theme | GameText.hint | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1972 | theme | GameText.hint | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1973 | theme | GameText.hint | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1974 | theme | GameText.hint | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1975 | theme | GameText.resultTitle | 글꼴 Inter | OK | 스크립트 |
| M0-1976 | theme | GameText.resultTitle | 크기가 계획 B-4와 같음 | OK | 22.0 |
| M0-1977 | theme | GameText.resultTitle | 굵기가 계획 B-4와 같음 | OK | w700 |
| M0-1978 | theme | GameText.resultTitle | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1979 | theme | GameText.resultTitle | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1980 | theme | GameText.resultTitle | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1981 | theme | GameText.resultSub | 글꼴 Inter | OK | 스크립트 |
| M0-1982 | theme | GameText.resultSub | 크기가 계획 B-4와 같음 | OK | 14.0 |
| M0-1983 | theme | GameText.resultSub | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-1984 | theme | GameText.resultSub | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1985 | theme | GameText.resultSub | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1986 | theme | GameText.resultSub | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1987 | theme | GameText.resultNumber | 글꼴 Inter | OK | 스크립트 |
| M0-1988 | theme | GameText.resultNumber | 크기가 계획 B-4와 같음 | OK | 48.0 |
| M0-1989 | theme | GameText.resultNumber | 굵기가 계획 B-4와 같음 | OK | w700 |
| M0-1990 | theme | GameText.resultNumber | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1991 | theme | GameText.resultNumber | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1992 | theme | GameText.resultNumber | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1993 | theme | GameText.badge | 글꼴 Inter | OK | 스크립트 |
| M0-1994 | theme | GameText.badge | 크기가 계획 B-4와 같음 | OK | 13.0 |
| M0-1995 | theme | GameText.badge | 굵기가 계획 B-4와 같음 | OK | w600 |
| M0-1996 | theme | GameText.badge | 색은 GameColors 이름 | OK | 스크립트 |
| M0-1997 | theme | GameText.badge | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-1998 | theme | GameText.badge | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-1999 | theme | GameText.version | 글꼴 Inter | OK | 스크립트 |
| M0-2000 | theme | GameText.version | 크기가 계획 B-4와 같음 | OK | 12.0 |
| M0-2001 | theme | GameText.version | 굵기가 계획 B-4와 같음 | OK | w400 |
| M0-2002 | theme | GameText.version | 색은 GameColors 이름 | OK | 스크립트 |
| M0-2003 | theme | GameText.version | 높이(height) 지정으로 줄 간격 고정 | OK | 스크립트 |
| M0-2004 | theme | GameText.version | 바뀌는 숫자면 tnum | OK | 스크립트 |
| M0-2005 | test | app_flow_test.dart: 설정과 하던 게임이 앱을 다시 띄워도 남는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2006 | test | app_flow_test.dart: 설정과 하던 게임이 앱을 다시 띄워도 남는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2007 | test | app_flow_test.dart: 설정과 하던 게임이 앱을 다시 띄워도 남는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2008 | test | app_flow_test.dart: 설정과 하던 게임이 앱을 다시 띄워도 남는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2009 | test | a11y_test.dart: 홈(이어 하기 카드 포함) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2010 | test | a11y_test.dart: 홈(이어 하기 카드 포함) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2011 | test | a11y_test.dart: 홈(이어 하기 카드 포함) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2012 | test | a11y_test.dart: 홈(이어 하기 카드 포함) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2013 | test | a11y_test.dart: 기록과 설정 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2014 | test | a11y_test.dart: 기록과 설정 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2015 | test | a11y_test.dart: 기록과 설정 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2016 | test | a11y_test.dart: 기록과 설정 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2017 | test | a11y_test.dart: 05 → 게임 틀 → 03 → 04 → 06 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2018 | test | a11y_test.dart: 05 → 게임 틀 → 03 → 04 → 06 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2019 | test | a11y_test.dart: 05 → 게임 틀 → 03 → 04 → 06 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2020 | test | a11y_test.dart: 05 → 게임 틀 → 03 → 04 → 06 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2021 | test | a11y_test.dart: 홈 목록 줄은 한 번에 읽힌다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2022 | test | a11y_test.dart: 홈 목록 줄은 한 번에 읽힌다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2023 | test | a11y_test.dart: 홈 목록 줄은 한 번에 읽힌다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2024 | test | a11y_test.dart: 홈 목록 줄은 한 번에 읽힌다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2025 | test | a11y_test.dart: 이어 하기 카드는 버튼 하나로 읽힌다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2026 | test | a11y_test.dart: 이어 하기 카드는 버튼 하나로 읽힌다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2027 | test | a11y_test.dart: 이어 하기 카드는 버튼 하나로 읽힌다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2028 | test | a11y_test.dart: 이어 하기 카드는 버튼 하나로 읽힌다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2029 | test | a11y_test.dart: 이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2030 | test | a11y_test.dart: 이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2031 | test | a11y_test.dart: 이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2032 | test | a11y_test.dart: 이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2033 | test | a11y_test.dart: 도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2034 | test | a11y_test.dart: 도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2035 | test | a11y_test.dart: 도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 19개) |
| M0-2036 | test | a11y_test.dart: 도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2037 | test | audit_matrix_test.dart: ${id.name}: $name | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2038 | test | audit_matrix_test.dart: ${id.name}: $name | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2039 | test | audit_matrix_test.dart: ${id.name}: $name | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2040 | test | audit_matrix_test.dart: ${id.name}: $name | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2041 | test | audit_matrix_test.dart: ${id.name}: 원문 $raw | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2042 | test | audit_matrix_test.dart: ${id.name}: 원문 $raw | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2043 | test | audit_matrix_test.dart: ${id.name}: 원문 $raw | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2044 | test | audit_matrix_test.dart: ${id.name}: 원문 $raw | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2045 | test | audit_matrix_test.dart: ${id.name}: 난이도 유무 규칙 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2046 | test | audit_matrix_test.dart: ${id.name}: 난이도 유무 규칙 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2047 | test | audit_matrix_test.dart: ${id.name}: 난이도 유무 규칙 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2048 | test | audit_matrix_test.dart: ${id.name}: 난이도 유무 규칙 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2049 | test | audit_matrix_test.dart: $f=$label | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2050 | test | audit_matrix_test.dart: $f=$label | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2051 | test | audit_matrix_test.dart: $f=$label | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2052 | test | audit_matrix_test.dart: $f=$label | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2053 | test | audit_matrix_test.dart: $f 없음 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2054 | test | audit_matrix_test.dart: $f 없음 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2055 | test | audit_matrix_test.dart: $f 없음 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2056 | test | audit_matrix_test.dart: $f 없음 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2057 | test | audit_matrix_test.dart: $f=2^40 자르기 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2058 | test | audit_matrix_test.dart: $f=2^40 자르기 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2059 | test | audit_matrix_test.dart: $f=2^40 자르기 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2060 | test | audit_matrix_test.dart: $f=2^40 자르기 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2061 | test | audit_matrix_test.dart: ${b.key} · ${o.name} · score=$score | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2062 | test | audit_matrix_test.dart: ${b.key} · ${o.name} · score=$score | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2063 | test | audit_matrix_test.dart: ${b.key} · ${o.name} · score=$score | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2064 | test | audit_matrix_test.dart: ${b.key} · ${o.name} · score=$score | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2065 | test | audit_matrix_test.dart: ${locale.languageCode} ${g.id.name} ${r.key} | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2066 | test | audit_matrix_test.dart: ${locale.languageCode} ${g.id.name} ${r.key} | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2067 | test | audit_matrix_test.dart: ${locale.languageCode} ${g.id.name} ${r.key} | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2068 | test | audit_matrix_test.dart: ${locale.languageCode} ${g.id.name} ${r.key} | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2069 | test | audit_matrix_test.dart: formatClock($ms) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2070 | test | audit_matrix_test.dart: formatClock($ms) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2071 | test | audit_matrix_test.dart: formatClock($ms) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2072 | test | audit_matrix_test.dart: formatClock($ms) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2073 | test | audit_matrix_test.dart: shortVersion("$v") | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2074 | test | audit_matrix_test.dart: shortVersion("$v") | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2075 | test | audit_matrix_test.dart: shortVersion("$v") | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2076 | test | audit_matrix_test.dart: shortVersion("$v") | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2077 | test | audit_matrix_test.dart: formatNumber($n, $loc) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2078 | test | audit_matrix_test.dart: formatNumber($n, $loc) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2079 | test | audit_matrix_test.dart: formatNumber($n, $loc) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2080 | test | audit_matrix_test.dart: formatNumber($n, $loc) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2081 | test | audit_matrix_test.dart: settings $raw | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2082 | test | audit_matrix_test.dart: settings $raw | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2083 | test | audit_matrix_test.dart: settings $raw | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2084 | test | audit_matrix_test.dart: settings $raw | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2085 | test | audit_matrix_test.dart: 홈 $tag | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2086 | test | audit_matrix_test.dart: 홈 $tag | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2087 | test | audit_matrix_test.dart: 홈 $tag | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2088 | test | audit_matrix_test.dart: 홈 $tag | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2089 | test | audit_matrix_test.dart: 설정 $tag | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2090 | test | audit_matrix_test.dart: 설정 $tag | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2091 | test | audit_matrix_test.dart: 설정 $tag | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2092 | test | audit_matrix_test.dart: 설정 $tag | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2093 | test | audit_matrix_test.dart: 시트·결과 $tag | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2094 | test | audit_matrix_test.dart: 시트·결과 $tag | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2095 | test | audit_matrix_test.dart: 시트·결과 $tag | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 26개) |
| M0-2096 | test | audit_matrix_test.dart: 시트·결과 $tag | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2097 | test | format_test.dart: 버전 글자: 끝이 .0이면 줄인다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2098 | test | format_test.dart: 버전 글자: 끝이 .0이면 줄인다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2099 | test | format_test.dart: 버전 글자: 끝이 .0이면 줄인다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2100 | test | format_test.dart: 버전 글자: 끝이 .0이면 줄인다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2101 | test | format_test.dart: 숫자 쉼표(en/ko) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2102 | test | format_test.dart: 숫자 쉼표(en/ko) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2103 | test | format_test.dart: 숫자 쉼표(en/ko) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2104 | test | format_test.dart: 숫자 쉼표(en/ko) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2105 | test | game_clock_test.dart: 시작·멈춤·다시 시작 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2106 | test | game_clock_test.dart: 시작·멈춤·다시 시작 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2107 | test | game_clock_test.dart: 시작·멈춤·다시 시작 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2108 | test | game_clock_test.dart: 시작·멈춤·다시 시작 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2109 | test | game_clock_test.dart: stop 뒤의 start는 무시한다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2110 | test | game_clock_test.dart: stop 뒤의 start는 무시한다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2111 | test | game_clock_test.dart: stop 뒤의 start는 무시한다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2112 | test | game_clock_test.dart: stop 뒤의 start는 무시한다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2113 | test | game_clock_test.dart: 상한 99:59:59에서 멈춘다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2114 | test | game_clock_test.dart: 상한 99:59:59에서 멈춘다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2115 | test | game_clock_test.dart: 상한 99:59:59에서 멈춘다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2116 | test | game_clock_test.dart: 상한 99:59:59에서 멈춘다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2117 | test | game_clock_test.dart: 달리는 동안 1초마다 알리고, 멈추면 알리지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2118 | test | game_clock_test.dart: 달리는 동안 1초마다 알리고, 멈추면 알리지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2119 | test | game_clock_test.dart: 달리는 동안 1초마다 알리고, 멈추면 알리지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2120 | test | game_clock_test.dart: 달리는 동안 1초마다 알리고, 멈추면 알리지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2121 | test | game_clock_test.dart: dispose 뒤에는 시작하지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2122 | test | game_clock_test.dart: dispose 뒤에는 시작하지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2123 | test | game_clock_test.dart: dispose 뒤에는 시작하지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2124 | test | game_clock_test.dart: dispose 뒤에는 시작하지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2125 | test | game_clock_test.dart: 경계 값 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2126 | test | game_clock_test.dart: 경계 값 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2127 | test | game_clock_test.dart: 경계 값 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2128 | test | game_clock_test.dart: 경계 값 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2129 | test | game_scaffold_test.dart: 위 막대: 이름, 정보 줄, 안내, 아이콘 라벨 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2130 | test | game_scaffold_test.dart: 위 막대: 이름, 정보 줄, 안내, 아이콘 라벨 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2131 | test | game_scaffold_test.dart: 위 막대: 이름, 정보 줄, 안내, 아이콘 라벨 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2132 | test | game_scaffold_test.dart: 위 막대: 이름, 정보 줄, 안내, 아이콘 라벨 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2133 | test | game_scaffold_test.dart: ? → 03 시트: 시계가 멈추고, 닫으면 다시 간다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2134 | test | game_scaffold_test.dart: ? → 03 시트: 시계가 멈추고, 닫으면 다시 간다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2135 | test | game_scaffold_test.dart: ? → 03 시트: 시계가 멈추고, 닫으면 다시 간다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2136 | test | game_scaffold_test.dart: ? → 03 시트: 시계가 멈추고, 닫으면 다시 간다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2137 | test | game_scaffold_test.dart: ‖ → 04 시트 → 계속하기 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2138 | test | game_scaffold_test.dart: ‖ → 04 시트 → 계속하기 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2139 | test | game_scaffold_test.dart: ‖ → 04 시트 → 계속하기 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2140 | test | game_scaffold_test.dart: ‖ → 04 시트 → 계속하기 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2141 | test | game_scaffold_test.dart: 04 시트 바깥을 눌러도 계속한다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2142 | test | game_scaffold_test.dart: 04 시트 바깥을 눌러도 계속한다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2143 | test | game_scaffold_test.dart: 04 시트 바깥을 눌러도 계속한다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2144 | test | game_scaffold_test.dart: 04 시트 바깥을 눌러도 계속한다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2145 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 없음) → 바로 새 판 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2146 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 없음) → 바로 새 판 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2147 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 없음) → 바로 새 판 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2148 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 없음) → 바로 새 판 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2149 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 게임) → 05(현재 난이도 선택) → 시작 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2150 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 게임) → 05(현재 난이도 선택) → 시작 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2151 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 게임) → 05(현재 난이도 선택) → 시작 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2152 | test | game_scaffold_test.dart: 04 → 새 게임(난이도 게임) → 05(현재 난이도 선택) → 시작 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2153 | test | game_scaffold_test.dart: 05를 닫으면 04로 돌아가지 않고 다시 시작한다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2154 | test | game_scaffold_test.dart: 05를 닫으면 04로 돌아가지 않고 다시 시작한다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2155 | test | game_scaffold_test.dart: 05를 닫으면 04로 돌아가지 않고 다시 시작한다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2156 | test | game_scaffold_test.dart: 05를 닫으면 04로 돌아가지 않고 다시 시작한다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2157 | test | game_scaffold_test.dart: 04 → 목록으로: 저장하고 홈으로 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2158 | test | game_scaffold_test.dart: 04 → 목록으로: 저장하고 홈으로 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2159 | test | game_scaffold_test.dart: 04 → 목록으로: 저장하고 홈으로 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2160 | test | game_scaffold_test.dart: 04 → 목록으로: 저장하고 홈으로 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2161 | test | game_scaffold_test.dart: 뒤로 버튼 → 저장하고 홈으로 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2162 | test | game_scaffold_test.dart: 뒤로 버튼 → 저장하고 홈으로 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2163 | test | game_scaffold_test.dart: 뒤로 버튼 → 저장하고 홈으로 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2164 | test | game_scaffold_test.dart: 뒤로 버튼 → 저장하고 홈으로 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2165 | test | game_scaffold_test.dart: 시스템 뒤로 → 저장하고 홈으로 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2166 | test | game_scaffold_test.dart: 시스템 뒤로 → 저장하고 홈으로 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2167 | test | game_scaffold_test.dart: 시스템 뒤로 → 저장하고 홈으로 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2168 | test | game_scaffold_test.dart: 시스템 뒤로 → 저장하고 홈으로 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2169 | test | game_scaffold_test.dart: 끝난 판(isOver)은 뒤로 가도 저장하지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2170 | test | game_scaffold_test.dart: 끝난 판(isOver)은 뒤로 가도 저장하지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2171 | test | game_scaffold_test.dart: 끝난 판(isOver)은 뒤로 가도 저장하지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2172 | test | game_scaffold_test.dart: 끝난 판(isOver)은 뒤로 가도 저장하지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2173 | test | game_scaffold_test.dart: 앱이 가려졌다 돌아오면 저장하고 04 시트를 띄운다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2174 | test | game_scaffold_test.dart: 앱이 가려졌다 돌아오면 저장하고 04 시트를 띄운다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2175 | test | game_scaffold_test.dart: 앱이 가려졌다 돌아오면 저장하고 04 시트를 띄운다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2176 | test | game_scaffold_test.dart: 앱이 가려졌다 돌아오면 저장하고 04 시트를 띄운다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2177 | test | game_scaffold_test.dart: 잠깐 inactive였다 돌아오면 시트 없이 계속한다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2178 | test | game_scaffold_test.dart: 잠깐 inactive였다 돌아오면 시트 없이 계속한다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2179 | test | game_scaffold_test.dart: 잠깐 inactive였다 돌아오면 시트 없이 계속한다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2180 | test | game_scaffold_test.dart: 잠깐 inactive였다 돌아오면 시트 없이 계속한다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2181 | test | game_scaffold_test.dart: 끝난 판은 생명주기에도 저장하지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2182 | test | game_scaffold_test.dart: 끝난 판은 생명주기에도 저장하지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2183 | test | game_scaffold_test.dart: 끝난 판은 생명주기에도 저장하지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2184 | test | game_scaffold_test.dart: 끝난 판은 생명주기에도 저장하지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2185 | test | game_scaffold_test.dart: 결과 카드 새 게임(난이도 게임) → 05 → 새 판, 기록이 남는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2186 | test | game_scaffold_test.dart: 결과 카드 새 게임(난이도 게임) → 05 → 새 판, 기록이 남는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2187 | test | game_scaffold_test.dart: 결과 카드 새 게임(난이도 게임) → 05 → 새 판, 기록이 남는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2188 | test | game_scaffold_test.dart: 결과 카드 새 게임(난이도 게임) → 05 → 새 판, 기록이 남는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2189 | test | game_scaffold_test.dart: 결과 카드 새 게임 → 05를 닫으면 결과 카드로 돌아간다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2190 | test | game_scaffold_test.dart: 결과 카드 새 게임 → 05를 닫으면 결과 카드로 돌아간다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2191 | test | game_scaffold_test.dart: 결과 카드 새 게임 → 05를 닫으면 결과 카드로 돌아간다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2192 | test | game_scaffold_test.dart: 결과 카드 새 게임 → 05를 닫으면 결과 카드로 돌아간다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2193 | test | game_scaffold_test.dart: 멈춤 버튼은 끝난 판에서 꺼지고 새 판에서 다시 켜진다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2194 | test | game_scaffold_test.dart: 멈춤 버튼은 끝난 판에서 꺼지고 새 판에서 다시 켜진다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2195 | test | game_scaffold_test.dart: 멈춤 버튼은 끝난 판에서 꺼지고 새 판에서 다시 켜진다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2196 | test | game_scaffold_test.dart: 멈춤 버튼은 끝난 판에서 꺼지고 새 판에서 다시 켜진다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2197 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 뒤로 가면 목록으로 나간다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2198 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 뒤로 가면 목록으로 나간다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2199 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 뒤로 가면 목록으로 나간다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2200 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 뒤로 가면 목록으로 나간다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2201 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2202 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2203 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2204 | test | game_scaffold_test.dart: 저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2205 | test | game_scaffold_test.dart: ‖ → 새 게임: 멈춤(true)을 알렸으면 새 판에서 풀림(false)도 알린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2206 | test | game_scaffold_test.dart: ‖ → 새 게임: 멈춤(true)을 알렸으면 새 판에서 풀림(false)도 알린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2207 | test | game_scaffold_test.dart: ‖ → 새 게임: 멈춤(true)을 알렸으면 새 판에서 풀림(false)도 알린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2208 | test | game_scaffold_test.dart: ‖ → 새 게임: 멈춤(true)을 알렸으면 새 판에서 풀림(false)도 알린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2209 | test | game_scaffold_test.dart: ‖ → 새 게임 → 05에서 고르면 멈춤 풀림(false)을 알린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2210 | test | game_scaffold_test.dart: ‖ → 새 게임 → 05에서 고르면 멈춤 풀림(false)을 알린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2211 | test | game_scaffold_test.dart: ‖ → 새 게임 → 05에서 고르면 멈춤 풀림(false)을 알린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2212 | test | game_scaffold_test.dart: ‖ → 새 게임 → 05에서 고르면 멈춤 풀림(false)을 알린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2213 | test | game_scaffold_test.dart: 끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2214 | test | game_scaffold_test.dart: 끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2215 | test | game_scaffold_test.dart: 끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 85개) |
| M0-2216 | test | game_scaffold_test.dart: 끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2217 | test | home_test.dart: M0: 켜진 게임이 없으면 안내 한 줄만 보인다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2218 | test | home_test.dart: M0: 켜진 게임이 없으면 안내 한 줄만 보인다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2219 | test | home_test.dart: M0: 켜진 게임이 없으면 안내 한 줄만 보인다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2220 | test | home_test.dart: M0: 켜진 게임이 없으면 안내 한 줄만 보인다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2221 | test | home_test.dart: M0: 꺼진 게임의 저장은 이어 하기 카드에 나오지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2222 | test | home_test.dart: M0: 꺼진 게임의 저장은 이어 하기 카드에 나오지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2223 | test | home_test.dart: M0: 꺼진 게임의 저장은 이어 하기 카드에 나오지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2224 | test | home_test.dart: M0: 꺼진 게임의 저장은 이어 하기 카드에 나오지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2225 | test | home_test.dart: 6개 게임은 모두 꺼져 있고 Figma 순서다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2226 | test | home_test.dart: 6개 게임은 모두 꺼져 있고 Figma 순서다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2227 | test | home_test.dart: 6개 게임은 모두 꺼져 있고 Figma 순서다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2228 | test | home_test.dart: 6개 게임은 모두 꺼져 있고 Figma 순서다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2229 | test | home_test.dart: 가짜 게임 목록과 저장 없을 때 카드 숨김 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2230 | test | home_test.dart: 가짜 게임 목록과 저장 없을 때 카드 숨김 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2231 | test | home_test.dart: 가짜 게임 목록과 저장 없을 때 카드 숨김 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2232 | test | home_test.dart: 가짜 게임 목록과 저장 없을 때 카드 숨김 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2233 | test | home_test.dart: 저장이 있으면 이어 하기 카드(가장 최근 것) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2234 | test | home_test.dart: 저장이 있으면 이어 하기 카드(가장 최근 것) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2235 | test | home_test.dart: 저장이 있으면 이어 하기 카드(가장 최근 것) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2236 | test | home_test.dart: 저장이 있으면 이어 하기 카드(가장 최근 것) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2237 | test | home_test.dart: 영어 진행 글자와 점수 쉼표 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2238 | test | home_test.dart: 영어 진행 글자와 점수 쉼표 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2239 | test | home_test.dart: 영어 진행 글자와 점수 쉼표 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2240 | test | home_test.dart: 영어 진행 글자와 점수 쉼표 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2241 | test | home_test.dart: 홈 목록 오른쪽에 기록 요약(마지막 난이도) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2242 | test | home_test.dart: 홈 목록 오른쪽에 기록 요약(마지막 난이도) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2243 | test | home_test.dart: 홈 목록 오른쪽에 기록 요약(마지막 난이도) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2244 | test | home_test.dart: 홈 목록 오른쪽에 기록 요약(마지막 난이도) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2245 | test | home_test.dart: 난이도 게임 탭 → 05 시트 → 시작 → NewGame(normal) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2246 | test | home_test.dart: 난이도 게임 탭 → 05 시트 → 시작 → NewGame(normal) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2247 | test | home_test.dart: 난이도 게임 탭 → 05 시트 → 시작 → NewGame(normal) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2248 | test | home_test.dart: 난이도 게임 탭 → 05 시트 → 시작 → NewGame(normal) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2249 | test | home_test.dart: 05 시트에서 다른 난이도를 고를 수 있고, 닫으면 아무것도 열지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2250 | test | home_test.dart: 05 시트에서 다른 난이도를 고를 수 있고, 닫으면 아무것도 열지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2251 | test | home_test.dart: 05 시트에서 다른 난이도를 고를 수 있고, 닫으면 아무것도 열지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2252 | test | home_test.dart: 05 시트에서 다른 난이도를 고를 수 있고, 닫으면 아무것도 열지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2253 | test | home_test.dart: 05 시트는 기록의 마지막 난이도를 미리 고른다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2254 | test | home_test.dart: 05 시트는 기록의 마지막 난이도를 미리 고른다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2255 | test | home_test.dart: 05 시트는 기록의 마지막 난이도를 미리 고른다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2256 | test | home_test.dart: 05 시트는 기록의 마지막 난이도를 미리 고른다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2257 | test | home_test.dart: 난이도 없는 게임 탭 → 바로 NewGame(null) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2258 | test | home_test.dart: 난이도 없는 게임 탭 → 바로 NewGame(null) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2259 | test | home_test.dart: 난이도 없는 게임 탭 → 바로 NewGame(null) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2260 | test | home_test.dart: 난이도 없는 게임 탭 → 바로 NewGame(null) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2261 | test | home_test.dart: 저장 있는 게임 탭 → ResumeGame | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2262 | test | home_test.dart: 저장 있는 게임 탭 → ResumeGame | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2263 | test | home_test.dart: 저장 있는 게임 탭 → ResumeGame | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2264 | test | home_test.dart: 저장 있는 게임 탭 → ResumeGame | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2265 | test | home_test.dart: 이어 하기 카드 탭 → ResumeGame(가장 최근) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2266 | test | home_test.dart: 이어 하기 카드 탭 → ResumeGame(가장 최근) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2267 | test | home_test.dart: 이어 하기 카드 탭 → ResumeGame(가장 최근) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2268 | test | home_test.dart: 이어 하기 카드 탭 → ResumeGame(가장 최근) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2269 | test | home_test.dart: 게임에서 뒤로 오면 저장되어 이어 하기 카드가 생긴다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2270 | test | home_test.dart: 게임에서 뒤로 오면 저장되어 이어 하기 카드가 생긴다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2271 | test | home_test.dart: 게임에서 뒤로 오면 저장되어 이어 하기 카드가 생긴다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2272 | test | home_test.dart: 게임에서 뒤로 오면 저장되어 이어 하기 카드가 생긴다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2273 | test | home_test.dart: 설정 아이콘 → 기록과 설정 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2274 | test | home_test.dart: 설정 아이콘 → 기록과 설정 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2275 | test | home_test.dart: 설정 아이콘 → 기록과 설정 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2276 | test | home_test.dart: 설정 아이콘 → 기록과 설정 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2277 | test | home_test.dart: 아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2278 | test | home_test.dart: 아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2279 | test | home_test.dart: 아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 43개) |
| M0-2280 | test | home_test.dart: 아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2281 | test | l10n_test.dart: 영어·한국어 키가 같다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2282 | test | l10n_test.dart: 영어·한국어 키가 같다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2283 | test | l10n_test.dart: 영어·한국어 키가 같다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2284 | test | l10n_test.dart: 영어·한국어 키가 같다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2285 | test | l10n_test.dart: 플레이스홀더가 같다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2286 | test | l10n_test.dart: 플레이스홀더가 같다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2287 | test | l10n_test.dart: 플레이스홀더가 같다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2288 | test | l10n_test.dart: 플레이스홀더가 같다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2289 | test | l10n_test.dart: 빈 글자가 없다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2290 | test | l10n_test.dart: 빈 글자가 없다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2291 | test | l10n_test.dart: 빈 글자가 없다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2292 | test | l10n_test.dart: 빈 글자가 없다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2293 | test | l10n_test.dart: 6개 게임의 이름·설명·규칙 세 줄이 모두 있다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2294 | test | l10n_test.dart: 6개 게임의 이름·설명·규칙 세 줄이 모두 있다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2295 | test | l10n_test.dart: 6개 게임의 이름·설명·규칙 세 줄이 모두 있다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2296 | test | l10n_test.dart: 6개 게임의 이름·설명·규칙 세 줄이 모두 있다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2297 | test | l10n_test.dart: 상표 이름을 쓰지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2298 | test | l10n_test.dart: 상표 이름을 쓰지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2299 | test | l10n_test.dart: 상표 이름을 쓰지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2300 | test | l10n_test.dart: 상표 이름을 쓰지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2301 | test | l10n_test.dart: 한국어로 홈을 띄우면 "게임" | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2302 | test | l10n_test.dart: 한국어로 홈을 띄우면 "게임" | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2303 | test | l10n_test.dart: 한국어로 홈을 띄우면 "게임" | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2304 | test | l10n_test.dart: 한국어로 홈을 띄우면 "게임" | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2305 | test | l10n_test.dart: 영어로 홈을 띄우면 "Games" | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2306 | test | l10n_test.dart: 영어로 홈을 띄우면 "Games" | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2307 | test | l10n_test.dart: 영어로 홈을 띄우면 "Games" | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 12개) |
| M0-2308 | test | l10n_test.dart: 영어로 홈을 띄우면 "Games" | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2309 | test | records_test.dart: 첫 승리는 played·wins를 올리고 최고 기록이다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2310 | test | records_test.dart: 첫 승리는 played·wins를 올리고 최고 기록이다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2311 | test | records_test.dart: 첫 승리는 played·wins를 올리고 최고 기록이다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2312 | test | records_test.dart: 첫 승리는 played·wins를 올리고 최고 기록이다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2313 | test | records_test.dart: 더 빠르면 최고 기록, 같은 시간은 아니다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2314 | test | records_test.dart: 더 빠르면 최고 기록, 같은 시간은 아니다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2315 | test | records_test.dart: 더 빠르면 최고 기록, 같은 시간은 아니다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2316 | test | records_test.dart: 더 빠르면 최고 기록, 같은 시간은 아니다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2317 | test | records_test.dart: 진 판의 시간은 기록하지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2318 | test | records_test.dart: 진 판의 시간은 기록하지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2319 | test | records_test.dart: 진 판의 시간은 기록하지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2320 | test | records_test.dart: 진 판의 시간은 기록하지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2321 | test | records_test.dart: 비긴 판 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2322 | test | records_test.dart: 비긴 판 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2323 | test | records_test.dart: 비긴 판 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2324 | test | records_test.dart: 비긴 판 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2325 | test | records_test.dart: 점수 게임 끝(ended): 승패 없이 최고 점수·가장 큰 수 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2326 | test | records_test.dart: 점수 게임 끝(ended): 승패 없이 최고 점수·가장 큰 수 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2327 | test | records_test.dart: 점수 게임 끝(ended): 승패 없이 최고 점수·가장 큰 수 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2328 | test | records_test.dart: 점수 게임 끝(ended): 승패 없이 최고 점수·가장 큰 수 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2329 | test | records_test.dart: 점수 0은 최고 기록이 아니다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2330 | test | records_test.dart: 점수 0은 최고 기록이 아니다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2331 | test | records_test.dart: 점수 0은 최고 기록이 아니다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2332 | test | records_test.dart: 점수 0은 최고 기록이 아니다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2333 | test | records_test.dart: 진 판의 점수는 최고 점수에 들지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2334 | test | records_test.dart: 진 판의 점수는 최고 점수에 들지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2335 | test | records_test.dart: 진 판의 점수는 최고 점수에 들지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2336 | test | records_test.dart: 진 판의 점수는 최고 점수에 들지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2337 | test | records_test.dart: 이긴 판만 가장 적은 이동 수 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2338 | test | records_test.dart: 이긴 판만 가장 적은 이동 수 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2339 | test | records_test.dart: 이긴 판만 가장 적은 이동 수 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2340 | test | records_test.dart: 이긴 판만 가장 적은 이동 수 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2341 | test | records_test.dart: 숫자는 2³¹-1로 자른다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2342 | test | records_test.dart: 숫자는 2³¹-1로 자른다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2343 | test | records_test.dart: 숫자는 2³¹-1로 자른다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2344 | test | records_test.dart: 숫자는 2³¹-1로 자른다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2345 | test | records_test.dart: 난이도별 버킷과 last | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2346 | test | records_test.dart: 난이도별 버킷과 last | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2347 | test | records_test.dart: 난이도별 버킷과 last | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2348 | test | records_test.dart: 난이도별 버킷과 last | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2349 | test | records_test.dart: 난이도가 있어도 perDifficulty가 false면 all 버킷(오목) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2350 | test | records_test.dart: 난이도가 있어도 perDifficulty가 false면 all 버킷(오목) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2351 | test | records_test.dart: 난이도가 있어도 perDifficulty가 false면 all 버킷(오목) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2352 | test | records_test.dart: 난이도가 있어도 perDifficulty가 false면 all 버킷(오목) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2353 | test | records_test.dart: submit은 before·after·isNewBest를 돌려주고 알린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2354 | test | records_test.dart: submit은 before·after·isNewBest를 돌려주고 알린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2355 | test | records_test.dart: submit은 before·after·isNewBest를 돌려주고 알린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2356 | test | records_test.dart: submit은 before·after·isNewBest를 돌려주고 알린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2357 | test | records_test.dart: clearAll은 기록만 지우고 저장·설정은 그대로 둔다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2358 | test | records_test.dart: clearAll은 기록만 지우고 저장·설정은 그대로 둔다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2359 | test | records_test.dart: clearAll은 기록만 지우고 저장·설정은 그대로 둔다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2360 | test | records_test.dart: clearAll은 기록만 지우고 저장·설정은 그대로 둔다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2361 | test | records_test.dart: 손상된 기록은 빈 기록으로 읽고 다음 결과로 고쳐진다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2362 | test | records_test.dart: 손상된 기록은 빈 기록으로 읽고 다음 결과로 고쳐진다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2363 | test | records_test.dart: 손상된 기록은 빈 기록으로 읽고 다음 결과로 고쳐진다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2364 | test | records_test.dart: 손상된 기록은 빈 기록으로 읽고 다음 결과로 고쳐진다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2365 | test | records_test.dart: 음수·형식 오류 버킷은 빈 버킷, 성한 버킷은 남는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2366 | test | records_test.dart: 음수·형식 오류 버킷은 빈 버킷, 성한 버킷은 남는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2367 | test | records_test.dart: 음수·형식 오류 버킷은 빈 버킷, 성한 버킷은 남는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 63개) |
| M0-2368 | test | records_test.dart: 음수·형식 오류 버킷은 빈 버킷, 성한 버킷은 남는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2369 | test | registry_test.dart: 난이도 게임과 기록 방식 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2370 | test | registry_test.dart: 난이도 게임과 기록 방식 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2371 | test | registry_test.dart: 난이도 게임과 기록 방식 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 34개) |
| M0-2372 | test | registry_test.dart: 난이도 게임과 기록 방식 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2373 | test | registry_test.dart: Figma 02·01 글자와 같은 요약 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2374 | test | registry_test.dart: Figma 02·01 글자와 같은 요약 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2375 | test | registry_test.dart: Figma 02·01 글자와 같은 요약 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 34개) |
| M0-2376 | test | registry_test.dart: Figma 02·01 글자와 같은 요약 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2377 | test | registry_test.dart: 기록이 없으면 홈은 빈칸, 기록 화면은 — | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2378 | test | registry_test.dart: 기록이 없으면 홈은 빈칸, 기록 화면은 — | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2379 | test | registry_test.dart: 기록이 없으면 홈은 빈칸, 기록 화면은 — | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 34개) |
| M0-2380 | test | registry_test.dart: 기록이 없으면 홈은 빈칸, 기록 화면은 — | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2381 | test | registry_test.dart: 진행 글자 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2382 | test | registry_test.dart: 진행 글자 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2383 | test | registry_test.dart: 진행 글자 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 34개) |
| M0-2384 | test | registry_test.dart: 진행 글자 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2385 | test | registry_test.dart: 이름 + 난이도 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2386 | test | registry_test.dart: 이름 + 난이도 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2387 | test | registry_test.dart: 이름 + 난이도 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 34개) |
| M0-2388 | test | registry_test.dart: 이름 + 난이도 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2389 | test | registry_test.dart: 모든 선 아이콘을 그린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2390 | test | registry_test.dart: 모든 선 아이콘을 그린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2391 | test | registry_test.dart: 모든 선 아이콘을 그린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 34개) |
| M0-2392 | test | registry_test.dart: 모든 선 아이콘을 그린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2393 | test | result_dialog_test.dart: 최고 기록이면 알약을 보인다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2394 | test | result_dialog_test.dart: 최고 기록이면 알약을 보인다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2395 | test | result_dialog_test.dart: 최고 기록이면 알약을 보인다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 11개) |
| M0-2396 | test | result_dialog_test.dart: 최고 기록이면 알약을 보인다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2397 | test | result_dialog_test.dart: 최고 기록이 아니면 알약을 숨긴다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2398 | test | result_dialog_test.dart: 최고 기록이 아니면 알약을 숨긴다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2399 | test | result_dialog_test.dart: 최고 기록이 아니면 알약을 숨긴다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 11개) |
| M0-2400 | test | result_dialog_test.dart: 최고 기록이 아니면 알약을 숨긴다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2401 | test | result_dialog_test.dart: 새 게임 → newGame | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2402 | test | result_dialog_test.dart: 새 게임 → newGame | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2403 | test | result_dialog_test.dart: 새 게임 → newGame | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 11개) |
| M0-2404 | test | result_dialog_test.dart: 새 게임 → newGame | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2405 | test | result_dialog_test.dart: 목록으로 → home | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2406 | test | result_dialog_test.dart: 목록으로 → home | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2407 | test | result_dialog_test.dart: 목록으로 → home | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 11개) |
| M0-2408 | test | result_dialog_test.dart: 목록으로 → home | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2409 | test | result_dialog_test.dart: 바깥을 눌러도 닫히지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2410 | test | result_dialog_test.dart: 바깥을 눌러도 닫히지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2411 | test | result_dialog_test.dart: 바깥을 눌러도 닫히지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 11개) |
| M0-2412 | test | result_dialog_test.dart: 바깥을 눌러도 닫히지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2413 | test | result_dialog_test.dart: 시스템 뒤로 = 목록으로 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2414 | test | result_dialog_test.dart: 시스템 뒤로 = 목록으로 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2415 | test | result_dialog_test.dart: 시스템 뒤로 = 목록으로 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 11개) |
| M0-2416 | test | result_dialog_test.dart: 시스템 뒤로 = 목록으로 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2417 | test | save_store_test.dart: 저장하고 다시 읽는다(왕복) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2418 | test | save_store_test.dart: 저장하고 다시 읽는다(왕복) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2419 | test | save_store_test.dart: 저장하고 다시 읽는다(왕복) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2420 | test | save_store_test.dart: 저장하고 다시 읽는다(왕복) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2421 | test | save_store_test.dart: 저장하면 알린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2422 | test | save_store_test.dart: 저장하면 알린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2423 | test | save_store_test.dart: 저장하면 알린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2424 | test | save_store_test.dart: 저장하면 알린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2425 | test | save_store_test.dart: 난이도 없는 게임은 difficulty가 null로 저장된다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2426 | test | save_store_test.dart: 난이도 없는 게임은 difficulty가 null로 저장된다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2427 | test | save_store_test.dart: 난이도 없는 게임은 difficulty가 null로 저장된다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2428 | test | save_store_test.dart: 난이도 없는 게임은 difficulty가 null로 저장된다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2429 | test | save_store_test.dart: 손상된 저장은 null이고 키를 지운다: ${e.key} | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2430 | test | save_store_test.dart: 손상된 저장은 null이고 키를 지운다: ${e.key} | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2431 | test | save_store_test.dart: 손상된 저장은 null이고 키를 지운다: ${e.key} | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2432 | test | save_store_test.dart: 손상된 저장은 null이고 키를 지운다: ${e.key} | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2433 | test | save_store_test.dart: 난이도 없는 게임에 난이도가 있으면 버린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2434 | test | save_store_test.dart: 난이도 없는 게임에 난이도가 있으면 버린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2435 | test | save_store_test.dart: 난이도 없는 게임에 난이도가 있으면 버린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2436 | test | save_store_test.dart: 난이도 없는 게임에 난이도가 있으면 버린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2437 | test | save_store_test.dart: 시간이 상한을 넘으면 99:59:59로 자른다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2438 | test | save_store_test.dart: 시간이 상한을 넘으면 99:59:59로 자른다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2439 | test | save_store_test.dart: 시간이 상한을 넘으면 99:59:59로 자른다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2440 | test | save_store_test.dart: 시간이 상한을 넘으면 99:59:59로 자른다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2441 | test | save_store_test.dart: 모르는 진행 종류·음수 진행은 진행만 숨긴다(저장은 유지) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2442 | test | save_store_test.dart: 모르는 진행 종류·음수 진행은 진행만 숨긴다(저장은 유지) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2443 | test | save_store_test.dart: 모르는 진행 종류·음수 진행은 진행만 숨긴다(저장은 유지) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2444 | test | save_store_test.dart: 모르는 진행 종류·음수 진행은 진행만 숨긴다(저장은 유지) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2445 | test | save_store_test.dart: latest는 켜진 게임 가운데 savedAt이 가장 큰 것 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2446 | test | save_store_test.dart: latest는 켜진 게임 가운데 savedAt이 가장 큰 것 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2447 | test | save_store_test.dart: latest는 켜진 게임 가운데 savedAt이 가장 큰 것 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2448 | test | save_store_test.dart: latest는 켜진 게임 가운데 savedAt이 가장 큰 것 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2449 | test | save_store_test.dart: latest는 손상된 저장을 건너뛴다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2450 | test | save_store_test.dart: latest는 손상된 저장을 건너뛴다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2451 | test | save_store_test.dart: latest는 손상된 저장을 건너뛴다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2452 | test | save_store_test.dart: latest는 손상된 저장을 건너뛴다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2453 | test | save_store_test.dart: JSON으로 바꿀 수 없는 상태는 저장하지 않고 앱이 죽지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2454 | test | save_store_test.dart: JSON으로 바꿀 수 없는 상태는 저장하지 않고 앱이 죽지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2455 | test | save_store_test.dart: JSON으로 바꿀 수 없는 상태는 저장하지 않고 앱이 죽지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 27개) |
| M0-2456 | test | save_store_test.dart: JSON으로 바꿀 수 없는 상태는 저장하지 않고 앱이 죽지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2457 | test | settings_page_test.dart: 기록 요약을 보인다(Figma 02 글자) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2458 | test | settings_page_test.dart: 기록 요약을 보인다(Figma 02 글자) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2459 | test | settings_page_test.dart: 기록 요약을 보인다(Figma 02 글자) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 22개) |
| M0-2460 | test | settings_page_test.dart: 기록 요약을 보인다(Figma 02 글자) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2461 | test | settings_page_test.dart: 기록이 없으면 — | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2462 | test | settings_page_test.dart: 기록이 없으면 — | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2463 | test | settings_page_test.dart: 기록이 없으면 — | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 22개) |
| M0-2464 | test | settings_page_test.dart: 기록이 없으면 — | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2465 | test | settings_page_test.dart: M0: 켜진 게임이 없으면 기록 자리에 안내 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2466 | test | settings_page_test.dart: M0: 켜진 게임이 없으면 기록 자리에 안내 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2467 | test | settings_page_test.dart: M0: 켜진 게임이 없으면 기록 자리에 안내 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 22개) |
| M0-2468 | test | settings_page_test.dart: M0: 켜진 게임이 없으면 기록 자리에 안내 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2469 | test | settings_page_test.dart: 소리·진동 토글이 저장된다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2470 | test | settings_page_test.dart: 소리·진동 토글이 저장된다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2471 | test | settings_page_test.dart: 소리·진동 토글이 저장된다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 22개) |
| M0-2472 | test | settings_page_test.dart: 소리·진동 토글이 저장된다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2473 | test | settings_page_test.dart: 기록 지우기: 취소하면 남고, 지우면 기록만 사라진다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2474 | test | settings_page_test.dart: 기록 지우기: 취소하면 남고, 지우면 기록만 사라진다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2475 | test | settings_page_test.dart: 기록 지우기: 취소하면 남고, 지우면 기록만 사라진다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 22개) |
| M0-2476 | test | settings_page_test.dart: 기록 지우기: 취소하면 남고, 지우면 기록만 사라진다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2477 | test | settings_test.dart: 기본값은 소리·진동 모두 켬 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2478 | test | settings_test.dart: 기본값은 소리·진동 모두 켬 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2479 | test | settings_test.dart: 기본값은 소리·진동 모두 켬 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2480 | test | settings_test.dart: 기본값은 소리·진동 모두 켬 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2481 | test | settings_test.dart: 바꾼 값은 새로 읽어도 남는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2482 | test | settings_test.dart: 바꾼 값은 새로 읽어도 남는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2483 | test | settings_test.dart: 바꾼 값은 새로 읽어도 남는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2484 | test | settings_test.dart: 바꾼 값은 새로 읽어도 남는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2485 | test | settings_test.dart: 손상된 값은 기본값 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2486 | test | settings_test.dart: 손상된 값은 기본값 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2487 | test | settings_test.dart: 손상된 값은 기본값 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2488 | test | settings_test.dart: 손상된 값은 기본값 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2489 | test | settings_test.dart: 켜져 있으면 진동·소리를 낸다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2490 | test | settings_test.dart: 켜져 있으면 진동·소리를 낸다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2491 | test | settings_test.dart: 켜져 있으면 진동·소리를 낸다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2492 | test | settings_test.dart: 켜져 있으면 진동·소리를 낸다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2493 | test | settings_test.dart: 꺼져 있으면 아무것도 하지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2494 | test | settings_test.dart: 꺼져 있으면 아무것도 하지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2495 | test | settings_test.dart: 꺼져 있으면 아무것도 하지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 10개) |
| M0-2496 | test | settings_test.dart: 꺼져 있으면 아무것도 하지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2497 | test | source_rules_test.dart: lib 파일이 있다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2498 | test | source_rules_test.dart: lib 파일이 있다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2499 | test | source_rules_test.dart: lib 파일이 있다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2500 | test | source_rules_test.dart: lib 파일이 있다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 (source_rules_test의 http는 금지 검사용 글자) |
| M0-2501 | test | source_rules_test.dart: package:flutter/material.dart를 쓰지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2502 | test | source_rules_test.dart: package:flutter/material.dart를 쓰지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2503 | test | source_rules_test.dart: package:flutter/material.dart를 쓰지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2504 | test | source_rules_test.dart: package:flutter/material.dart를 쓰지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 (source_rules_test의 http는 금지 검사용 글자) |
| M0-2505 | test | source_rules_test.dart: Color(0x...)는 lib/src/theme/ 안에서만 쓴다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2506 | test | source_rules_test.dart: Color(0x...)는 lib/src/theme/ 안에서만 쓴다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2507 | test | source_rules_test.dart: Color(0x...)는 lib/src/theme/ 안에서만 쓴다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2508 | test | source_rules_test.dart: Color(0x...)는 lib/src/theme/ 안에서만 쓴다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 (source_rules_test의 http는 금지 검사용 글자) |
| M0-2509 | test | source_rules_test.dart: 네트워크를 쓰지 않는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2510 | test | source_rules_test.dart: 네트워크를 쓰지 않는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2511 | test | source_rules_test.dart: 네트워크를 쓰지 않는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2512 | test | source_rules_test.dart: 네트워크를 쓰지 않는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 (source_rules_test의 http는 금지 검사용 글자) |
| M0-2513 | test | source_rules_test.dart: 출시용 Android 매니페스트에 INTERNET 권한이 없다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2514 | test | source_rules_test.dart: 출시용 Android 매니페스트에 INTERNET 권한이 없다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2515 | test | source_rules_test.dart: 출시용 Android 매니페스트에 INTERNET 권한이 없다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2516 | test | source_rules_test.dart: 출시용 Android 매니페스트에 INTERNET 권한이 없다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 (source_rules_test의 http는 금지 검사용 글자) |
| M0-2517 | test | source_rules_test.dart: 허용된 패키지만 쓴다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2518 | test | source_rules_test.dart: 허용된 패키지만 쓴다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2519 | test | source_rules_test.dart: 허용된 패키지만 쓴다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 7개) |
| M0-2520 | test | source_rules_test.dart: 허용된 패키지만 쓴다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 (source_rules_test의 http는 금지 검사용 글자) |
| M0-2521 | test | storage_test.dart: 쓰고 읽고 지운다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2522 | test | storage_test.dart: 쓰고 읽고 지운다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2523 | test | storage_test.dart: 쓰고 읽고 지운다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2524 | test | storage_test.dart: 쓰고 읽고 지운다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2525 | test | storage_test.dart: 처음 값을 받는다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2526 | test | storage_test.dart: 처음 값을 받는다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2527 | test | storage_test.dart: 처음 값을 받는다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2528 | test | storage_test.dart: 처음 값을 받는다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2529 | test | storage_test.dart: 256KB를 넘는 값은 버린다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2530 | test | storage_test.dart: 256KB를 넘는 값은 버린다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2531 | test | storage_test.dart: 256KB를 넘는 값은 버린다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2532 | test | storage_test.dart: 256KB를 넘는 값은 버린다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2533 | test | storage_test.dart: 쓰고 다시 열어도 남아 있다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2534 | test | storage_test.dart: 쓰고 다시 열어도 남아 있다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2535 | test | storage_test.dart: 쓰고 다시 열어도 남아 있다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2536 | test | storage_test.dart: 쓰고 다시 열어도 남아 있다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2537 | test | storage_test.dart: 글자가 아닌 값·너무 큰 값은 null | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2538 | test | storage_test.dart: 글자가 아닌 값·너무 큰 값은 null | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2539 | test | storage_test.dart: 글자가 아닌 값·너무 큰 값은 null | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2540 | test | storage_test.dart: 글자가 아닌 값·너무 큰 값은 null | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2541 | test | storage_test.dart: 기기 저장소를 열지 못하면 메모리 저장소로 시작한다(앱이 멈추지 않음) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2542 | test | storage_test.dart: 기기 저장소를 열지 못하면 메모리 저장소로 시작한다(앱이 멈추지 않음) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2543 | test | storage_test.dart: 기기 저장소를 열지 못하면 메모리 저장소로 시작한다(앱이 멈추지 않음) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2544 | test | storage_test.dart: 기기 저장소를 열지 못하면 메모리 저장소로 시작한다(앱이 멈추지 않음) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2545 | test | storage_test.dart: 열리면 그 저장소를 그대로 쓴다 | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2546 | test | storage_test.dart: 열리면 그 저장소를 그대로 쓴다 | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2547 | test | storage_test.dart: 열리면 그 저장소를 그대로 쓴다 | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2548 | test | storage_test.dart: 열리면 그 저장소를 그대로 쓴다 | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2549 | test | storage_test.dart: 기본은 기기 저장소(PrefsStorage) | 건너뛰기(skip) 없음 | OK | 스크립트 |
| M0-2550 | test | storage_test.dart: 기본은 기기 저장소(PrefsStorage) | 통과 | OK | flutter test 전체 136+ 통과 / 통합 테스트 통과 |
| M0-2551 | test | storage_test.dart: 기본은 기기 저장소(PrefsStorage) | 기대(expect)가 있음 | OK | 스크립트(파일에 expect 14개) |
| M0-2552 | test | storage_test.dart: 기본은 기기 저장소(PrefsStorage) | 실시간·네트워크·무작위에 기대지 않음 | OK | 스크립트 |
| M0-2553 | platform | android | release 매니페스트 INTERNET 없음 | OK | main/AndroidManifest.xml 읽기 + source_rules_test, CI 검사 단계 있음 |
| M0-2554 | platform | android | debug/profile INTERNET(핫 리로드용) | OK | 계획 B-15 허용 |
| M0-2555 | platform | android | applicationId app.mie.game | OK | build.gradle.kts |
| M0-2556 | platform | android | label GAME | OK | 매니페스트 |
| M0-2557 | platform | android | allowBackup 기본 유지(기기 백업) | OK | 계획 M0 |
| M0-2558 | platform | android | exported=true 런처만 | OK | 매니페스트 |
| M0-2559 | platform | android | release 서명이 debug 키(템플릿) | NOTE | NOTE: 출시 전 M5에서 서명 설정 |
| M0-2560 | platform | android | Java 17 / AGP 9 빌드 | NOTE | NOTE: 이 컨테이너에 Android SDK 없음 → CI android 잡으로만 확인 가능(아래 CI 참고) |
| M0-2561 | platform | ios | CFBundleDisplayName GAME | OK | Info.plist |
| M0-2562 | platform | ios | iPhone 세로만 | OK | Info.plist |
| M0-2563 | platform | ios | iPad 방향 모두(템플릿) | NOTE | NOTE: 계획대로 M5에서 결정 |
| M0-2564 | platform | ios | PrivacyInfo.xcprivacy | NOTE | NOTE: 계획 B-17대로 M5 |
| M0-2565 | platform | linux | 창 제목 GAME, 430×900 | OK | my_application.cc |
| M0-2566 | platform | linux | 통합 테스트 xvfb 실행 | OK | xvfb-run -a flutter test integration_test/app_flow_test.dart -d linux → All tests passed |
| M0-2567 | platform | assets | Inter 4개 굵기 + OFL.txt | OK | pubspec, assets/fonts |
| M0-2568 | platform | assets | OFL 라이선스 등록 | OK | main.dart |
| M0-2569 | platform | assets | 아이콘 이미지 추가 없음(CustomPainter) | OK | 코드 읽기 |
| M0-2570 | platform | pubspec | 허용 패키지만(material_ui, flutter_localizations, intl, shared_preferences, package_info_plus) | OK | pubspec.yaml |
| M0-2571 | platform | pubspec | cupertino_icons 없음 | OK | pubspec.yaml |
| M0-2572 | platform | pubspec | pubspec.lock 커밋 | OK | git |
| M0-2573 | platform | pubspec | generate: true | OK | pubspec.yaml |
| M0-2574 | platform | source | package:flutter/material.dart import 없음 | OK | source_rules_test |
| M0-2575 | platform | source | http/HttpClient/Socket 없음 | OK | source_rules_test |
| M0-2576 | platform | ci | permissions: contents: read | OK | ci.yaml |
| M0-2577 | platform | ci | concurrency cancel | OK | ci.yaml |
| M0-2578 | platform | ci | Flutter 3.50.3 고정 | OK | ci.yaml |
| M0-2579 | platform | ci | gen-l10n 최신 검사 | OK | 로컬에서 flutter gen-l10n 후 git diff 없음 |
| M0-2580 | platform | ci | format 검사 | OK | 로컬 0 changed |
| M0-2581 | platform | ci | analyze | OK | 로컬 No issues found |
| M0-2582 | platform | ci | test | OK | 로컬 전체 통과 |
| M0-2583 | platform | ci | 통합 테스트 파일마다 따로 | OK | ci.yaml |
| M0-2584 | platform | ci | release 매니페스트 INTERNET 검사 경로(../build) | OK | android/build.gradle.kts가 빌드 폴더를 루트 build로 옮김(템플릿) |
| M0-2585 | platform | ci | 액션을 태그로 고정(SHA 아님) | NOTE | NOTE: 공급망 위험 낮춤을 원하면 SHA 고정 권장 |
| M0-2586 | platform | ci | PR CI 실행 결과 | NOTE | NOTE: check·android 잡 모두 시작 못 함 — 주석 "recent account payments have failed or your spending limit needs to be increased"(GitHub 결제). 코드 문제 아님. check 잡 단계는 모두 로컬에서 재현해 통과 |
| M0-2587 | platform | 상표 | 이름 Block Drop/Mines/Number Merge/Omok/Solitaire/Sudoku | OK | 상표 이름 미사용, Sudoku는 일반 명사로 널리 쓰임(일본 Nikoli 상표 — NOTE로 M5 문서에 적을 것) |
| M0-2588 | platform | MIE | 광고·가입·데이터 수집 없음 문구 | OK | privacyNote en/ko, 실제 코드도 네트워크 없음 |
| M0-2589 | matrix:fuzz | SavedGame.tryParse(sudoku) | 그대로 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2590 | matrix:fuzz | SavedGame.tryParse(sudoku) | v 없음 | OK | 실행 결과: null(기대대로) |
| M0-2591 | matrix:fuzz | SavedGame.tryParse(sudoku) | v=2 | OK | 실행 결과: null(기대대로) |
| M0-2592 | matrix:fuzz | SavedGame.tryParse(sudoku) | v="1" | OK | 실행 결과: null(기대대로) |
| M0-2593 | matrix:fuzz | SavedGame.tryParse(sudoku) | game 다름 | OK | 실행 결과: null(기대대로) |
| M0-2594 | matrix:fuzz | SavedGame.tryParse(sudoku) | game 모름 | OK | 실행 결과: null(기대대로) |
| M0-2595 | matrix:fuzz | SavedGame.tryParse(sudoku) | game 없음 | OK | 실행 결과: null(기대대로) |
| M0-2596 | matrix:fuzz | SavedGame.tryParse(sudoku) | 난이도 모름 | OK | 실행 결과: null(기대대로) |
| M0-2597 | matrix:fuzz | SavedGame.tryParse(sudoku) | 난이도 숫자 | OK | 실행 결과: null(기대대로) |
| M0-2598 | matrix:fuzz | SavedGame.tryParse(sudoku) | elapsed 음수 | OK | 실행 결과: null(기대대로) |
| M0-2599 | matrix:fuzz | SavedGame.tryParse(sudoku) | elapsed 실수 | OK | 실행 결과: null(기대대로) |
| M0-2600 | matrix:fuzz | SavedGame.tryParse(sudoku) | elapsed 글자 | OK | 실행 결과: null(기대대로) |
| M0-2601 | matrix:fuzz | SavedGame.tryParse(sudoku) | elapsed 상한 넘음(잘림) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2602 | matrix:fuzz | SavedGame.tryParse(sudoku) | elapsed 2^53 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2603 | matrix:fuzz | SavedGame.tryParse(sudoku) | savedAt 음수 | OK | 실행 결과: null(기대대로) |
| M0-2604 | matrix:fuzz | SavedGame.tryParse(sudoku) | savedAt 없음 | OK | 실행 결과: null(기대대로) |
| M0-2605 | matrix:fuzz | SavedGame.tryParse(sudoku) | state 배열 | OK | 실행 결과: null(기대대로) |
| M0-2606 | matrix:fuzz | SavedGame.tryParse(sudoku) | state null | OK | 실행 결과: null(기대대로) |
| M0-2607 | matrix:fuzz | SavedGame.tryParse(sudoku) | state 빈 객체 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2608 | matrix:fuzz | SavedGame.tryParse(sudoku) | progress 모르는 kind(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2609 | matrix:fuzz | SavedGame.tryParse(sudoku) | progress 음수(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2610 | matrix:fuzz | SavedGame.tryParse(sudoku) | progress 배열(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2611 | matrix:fuzz | SavedGame.tryParse(sudoku) | 추가 필드 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2612 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `` | OK | 실행 결과: null(기대대로) |
| M0-2613 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `null` | OK | 실행 결과: null(기대대로) |
| M0-2614 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `[]` | OK | 실행 결과: null(기대대로) |
| M0-2615 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `1` | OK | 실행 결과: null(기대대로) |
| M0-2616 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `"x"` | OK | 실행 결과: null(기대대로) |
| M0-2617 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `{` | OK | 실행 결과: null(기대대로) |
| M0-2618 | matrix:fuzz | SavedGame.tryParse(sudoku) | 원문 `{"v":1}` | OK | 실행 결과: null(기대대로) |
| M0-2619 | matrix:fuzz | SavedGame.tryParse(sudoku) | 난이도 유무가 게임과 반대 | OK | 실행 결과: null(기대대로) |
| M0-2620 | matrix:fuzz | SavedGame.tryParse(blocks) | 그대로 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2621 | matrix:fuzz | SavedGame.tryParse(blocks) | v 없음 | OK | 실행 결과: null(기대대로) |
| M0-2622 | matrix:fuzz | SavedGame.tryParse(blocks) | v=2 | OK | 실행 결과: null(기대대로) |
| M0-2623 | matrix:fuzz | SavedGame.tryParse(blocks) | v="1" | OK | 실행 결과: null(기대대로) |
| M0-2624 | matrix:fuzz | SavedGame.tryParse(blocks) | game 다름 | OK | 실행 결과: null(기대대로) |
| M0-2625 | matrix:fuzz | SavedGame.tryParse(blocks) | game 모름 | OK | 실행 결과: null(기대대로) |
| M0-2626 | matrix:fuzz | SavedGame.tryParse(blocks) | game 없음 | OK | 실행 결과: null(기대대로) |
| M0-2627 | matrix:fuzz | SavedGame.tryParse(blocks) | 난이도 모름 | OK | 실행 결과: null(기대대로) |
| M0-2628 | matrix:fuzz | SavedGame.tryParse(blocks) | 난이도 숫자 | OK | 실행 결과: null(기대대로) |
| M0-2629 | matrix:fuzz | SavedGame.tryParse(blocks) | elapsed 음수 | OK | 실행 결과: null(기대대로) |
| M0-2630 | matrix:fuzz | SavedGame.tryParse(blocks) | elapsed 실수 | OK | 실행 결과: null(기대대로) |
| M0-2631 | matrix:fuzz | SavedGame.tryParse(blocks) | elapsed 글자 | OK | 실행 결과: null(기대대로) |
| M0-2632 | matrix:fuzz | SavedGame.tryParse(blocks) | elapsed 상한 넘음(잘림) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2633 | matrix:fuzz | SavedGame.tryParse(blocks) | elapsed 2^53 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2634 | matrix:fuzz | SavedGame.tryParse(blocks) | savedAt 음수 | OK | 실행 결과: null(기대대로) |
| M0-2635 | matrix:fuzz | SavedGame.tryParse(blocks) | savedAt 없음 | OK | 실행 결과: null(기대대로) |
| M0-2636 | matrix:fuzz | SavedGame.tryParse(blocks) | state 배열 | OK | 실행 결과: null(기대대로) |
| M0-2637 | matrix:fuzz | SavedGame.tryParse(blocks) | state null | OK | 실행 결과: null(기대대로) |
| M0-2638 | matrix:fuzz | SavedGame.tryParse(blocks) | state 빈 객체 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2639 | matrix:fuzz | SavedGame.tryParse(blocks) | progress 모르는 kind(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2640 | matrix:fuzz | SavedGame.tryParse(blocks) | progress 음수(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2641 | matrix:fuzz | SavedGame.tryParse(blocks) | progress 배열(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2642 | matrix:fuzz | SavedGame.tryParse(blocks) | 추가 필드 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2643 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `` | OK | 실행 결과: null(기대대로) |
| M0-2644 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `null` | OK | 실행 결과: null(기대대로) |
| M0-2645 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `[]` | OK | 실행 결과: null(기대대로) |
| M0-2646 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `1` | OK | 실행 결과: null(기대대로) |
| M0-2647 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `"x"` | OK | 실행 결과: null(기대대로) |
| M0-2648 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `{` | OK | 실행 결과: null(기대대로) |
| M0-2649 | matrix:fuzz | SavedGame.tryParse(blocks) | 원문 `{"v":1}` | OK | 실행 결과: null(기대대로) |
| M0-2650 | matrix:fuzz | SavedGame.tryParse(blocks) | 난이도 유무가 게임과 반대 | OK | 실행 결과: null(기대대로) |
| M0-2651 | matrix:fuzz | SavedGame.tryParse(mines) | 그대로 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2652 | matrix:fuzz | SavedGame.tryParse(mines) | v 없음 | OK | 실행 결과: null(기대대로) |
| M0-2653 | matrix:fuzz | SavedGame.tryParse(mines) | v=2 | OK | 실행 결과: null(기대대로) |
| M0-2654 | matrix:fuzz | SavedGame.tryParse(mines) | v="1" | OK | 실행 결과: null(기대대로) |
| M0-2655 | matrix:fuzz | SavedGame.tryParse(mines) | game 다름 | OK | 실행 결과: null(기대대로) |
| M0-2656 | matrix:fuzz | SavedGame.tryParse(mines) | game 모름 | OK | 실행 결과: null(기대대로) |
| M0-2657 | matrix:fuzz | SavedGame.tryParse(mines) | game 없음 | OK | 실행 결과: null(기대대로) |
| M0-2658 | matrix:fuzz | SavedGame.tryParse(mines) | 난이도 모름 | OK | 실행 결과: null(기대대로) |
| M0-2659 | matrix:fuzz | SavedGame.tryParse(mines) | 난이도 숫자 | OK | 실행 결과: null(기대대로) |
| M0-2660 | matrix:fuzz | SavedGame.tryParse(mines) | elapsed 음수 | OK | 실행 결과: null(기대대로) |
| M0-2661 | matrix:fuzz | SavedGame.tryParse(mines) | elapsed 실수 | OK | 실행 결과: null(기대대로) |
| M0-2662 | matrix:fuzz | SavedGame.tryParse(mines) | elapsed 글자 | OK | 실행 결과: null(기대대로) |
| M0-2663 | matrix:fuzz | SavedGame.tryParse(mines) | elapsed 상한 넘음(잘림) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2664 | matrix:fuzz | SavedGame.tryParse(mines) | elapsed 2^53 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2665 | matrix:fuzz | SavedGame.tryParse(mines) | savedAt 음수 | OK | 실행 결과: null(기대대로) |
| M0-2666 | matrix:fuzz | SavedGame.tryParse(mines) | savedAt 없음 | OK | 실행 결과: null(기대대로) |
| M0-2667 | matrix:fuzz | SavedGame.tryParse(mines) | state 배열 | OK | 실행 결과: null(기대대로) |
| M0-2668 | matrix:fuzz | SavedGame.tryParse(mines) | state null | OK | 실행 결과: null(기대대로) |
| M0-2669 | matrix:fuzz | SavedGame.tryParse(mines) | state 빈 객체 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2670 | matrix:fuzz | SavedGame.tryParse(mines) | progress 모르는 kind(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2671 | matrix:fuzz | SavedGame.tryParse(mines) | progress 음수(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2672 | matrix:fuzz | SavedGame.tryParse(mines) | progress 배열(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2673 | matrix:fuzz | SavedGame.tryParse(mines) | 추가 필드 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2674 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `` | OK | 실행 결과: null(기대대로) |
| M0-2675 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `null` | OK | 실행 결과: null(기대대로) |
| M0-2676 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `[]` | OK | 실행 결과: null(기대대로) |
| M0-2677 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `1` | OK | 실행 결과: null(기대대로) |
| M0-2678 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `"x"` | OK | 실행 결과: null(기대대로) |
| M0-2679 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `{` | OK | 실행 결과: null(기대대로) |
| M0-2680 | matrix:fuzz | SavedGame.tryParse(mines) | 원문 `{"v":1}` | OK | 실행 결과: null(기대대로) |
| M0-2681 | matrix:fuzz | SavedGame.tryParse(mines) | 난이도 유무가 게임과 반대 | OK | 실행 결과: null(기대대로) |
| M0-2682 | matrix:fuzz | SavedGame.tryParse(merge) | 그대로 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2683 | matrix:fuzz | SavedGame.tryParse(merge) | v 없음 | OK | 실행 결과: null(기대대로) |
| M0-2684 | matrix:fuzz | SavedGame.tryParse(merge) | v=2 | OK | 실행 결과: null(기대대로) |
| M0-2685 | matrix:fuzz | SavedGame.tryParse(merge) | v="1" | OK | 실행 결과: null(기대대로) |
| M0-2686 | matrix:fuzz | SavedGame.tryParse(merge) | game 다름 | OK | 실행 결과: null(기대대로) |
| M0-2687 | matrix:fuzz | SavedGame.tryParse(merge) | game 모름 | OK | 실행 결과: null(기대대로) |
| M0-2688 | matrix:fuzz | SavedGame.tryParse(merge) | game 없음 | OK | 실행 결과: null(기대대로) |
| M0-2689 | matrix:fuzz | SavedGame.tryParse(merge) | 난이도 모름 | OK | 실행 결과: null(기대대로) |
| M0-2690 | matrix:fuzz | SavedGame.tryParse(merge) | 난이도 숫자 | OK | 실행 결과: null(기대대로) |
| M0-2691 | matrix:fuzz | SavedGame.tryParse(merge) | elapsed 음수 | OK | 실행 결과: null(기대대로) |
| M0-2692 | matrix:fuzz | SavedGame.tryParse(merge) | elapsed 실수 | OK | 실행 결과: null(기대대로) |
| M0-2693 | matrix:fuzz | SavedGame.tryParse(merge) | elapsed 글자 | OK | 실행 결과: null(기대대로) |
| M0-2694 | matrix:fuzz | SavedGame.tryParse(merge) | elapsed 상한 넘음(잘림) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2695 | matrix:fuzz | SavedGame.tryParse(merge) | elapsed 2^53 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2696 | matrix:fuzz | SavedGame.tryParse(merge) | savedAt 음수 | OK | 실행 결과: null(기대대로) |
| M0-2697 | matrix:fuzz | SavedGame.tryParse(merge) | savedAt 없음 | OK | 실행 결과: null(기대대로) |
| M0-2698 | matrix:fuzz | SavedGame.tryParse(merge) | state 배열 | OK | 실행 결과: null(기대대로) |
| M0-2699 | matrix:fuzz | SavedGame.tryParse(merge) | state null | OK | 실행 결과: null(기대대로) |
| M0-2700 | matrix:fuzz | SavedGame.tryParse(merge) | state 빈 객체 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2701 | matrix:fuzz | SavedGame.tryParse(merge) | progress 모르는 kind(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2702 | matrix:fuzz | SavedGame.tryParse(merge) | progress 음수(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2703 | matrix:fuzz | SavedGame.tryParse(merge) | progress 배열(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2704 | matrix:fuzz | SavedGame.tryParse(merge) | 추가 필드 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2705 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `` | OK | 실행 결과: null(기대대로) |
| M0-2706 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `null` | OK | 실행 결과: null(기대대로) |
| M0-2707 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `[]` | OK | 실행 결과: null(기대대로) |
| M0-2708 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `1` | OK | 실행 결과: null(기대대로) |
| M0-2709 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `"x"` | OK | 실행 결과: null(기대대로) |
| M0-2710 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `{` | OK | 실행 결과: null(기대대로) |
| M0-2711 | matrix:fuzz | SavedGame.tryParse(merge) | 원문 `{"v":1}` | OK | 실행 결과: null(기대대로) |
| M0-2712 | matrix:fuzz | SavedGame.tryParse(merge) | 난이도 유무가 게임과 반대 | OK | 실행 결과: null(기대대로) |
| M0-2713 | matrix:fuzz | SavedGame.tryParse(solitaire) | 그대로 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2714 | matrix:fuzz | SavedGame.tryParse(solitaire) | v 없음 | OK | 실행 결과: null(기대대로) |
| M0-2715 | matrix:fuzz | SavedGame.tryParse(solitaire) | v=2 | OK | 실행 결과: null(기대대로) |
| M0-2716 | matrix:fuzz | SavedGame.tryParse(solitaire) | v="1" | OK | 실행 결과: null(기대대로) |
| M0-2717 | matrix:fuzz | SavedGame.tryParse(solitaire) | game 다름 | OK | 실행 결과: null(기대대로) |
| M0-2718 | matrix:fuzz | SavedGame.tryParse(solitaire) | game 모름 | OK | 실행 결과: null(기대대로) |
| M0-2719 | matrix:fuzz | SavedGame.tryParse(solitaire) | game 없음 | OK | 실행 결과: null(기대대로) |
| M0-2720 | matrix:fuzz | SavedGame.tryParse(solitaire) | 난이도 모름 | OK | 실행 결과: null(기대대로) |
| M0-2721 | matrix:fuzz | SavedGame.tryParse(solitaire) | 난이도 숫자 | OK | 실행 결과: null(기대대로) |
| M0-2722 | matrix:fuzz | SavedGame.tryParse(solitaire) | elapsed 음수 | OK | 실행 결과: null(기대대로) |
| M0-2723 | matrix:fuzz | SavedGame.tryParse(solitaire) | elapsed 실수 | OK | 실행 결과: null(기대대로) |
| M0-2724 | matrix:fuzz | SavedGame.tryParse(solitaire) | elapsed 글자 | OK | 실행 결과: null(기대대로) |
| M0-2725 | matrix:fuzz | SavedGame.tryParse(solitaire) | elapsed 상한 넘음(잘림) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2726 | matrix:fuzz | SavedGame.tryParse(solitaire) | elapsed 2^53 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2727 | matrix:fuzz | SavedGame.tryParse(solitaire) | savedAt 음수 | OK | 실행 결과: null(기대대로) |
| M0-2728 | matrix:fuzz | SavedGame.tryParse(solitaire) | savedAt 없음 | OK | 실행 결과: null(기대대로) |
| M0-2729 | matrix:fuzz | SavedGame.tryParse(solitaire) | state 배열 | OK | 실행 결과: null(기대대로) |
| M0-2730 | matrix:fuzz | SavedGame.tryParse(solitaire) | state null | OK | 실행 결과: null(기대대로) |
| M0-2731 | matrix:fuzz | SavedGame.tryParse(solitaire) | state 빈 객체 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2732 | matrix:fuzz | SavedGame.tryParse(solitaire) | progress 모르는 kind(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2733 | matrix:fuzz | SavedGame.tryParse(solitaire) | progress 음수(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2734 | matrix:fuzz | SavedGame.tryParse(solitaire) | progress 배열(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2735 | matrix:fuzz | SavedGame.tryParse(solitaire) | 추가 필드 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2736 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `` | OK | 실행 결과: null(기대대로) |
| M0-2737 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `null` | OK | 실행 결과: null(기대대로) |
| M0-2738 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `[]` | OK | 실행 결과: null(기대대로) |
| M0-2739 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `1` | OK | 실행 결과: null(기대대로) |
| M0-2740 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `"x"` | OK | 실행 결과: null(기대대로) |
| M0-2741 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `{` | OK | 실행 결과: null(기대대로) |
| M0-2742 | matrix:fuzz | SavedGame.tryParse(solitaire) | 원문 `{"v":1}` | OK | 실행 결과: null(기대대로) |
| M0-2743 | matrix:fuzz | SavedGame.tryParse(solitaire) | 난이도 유무가 게임과 반대 | OK | 실행 결과: null(기대대로) |
| M0-2744 | matrix:fuzz | SavedGame.tryParse(omok) | 그대로 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2745 | matrix:fuzz | SavedGame.tryParse(omok) | v 없음 | OK | 실행 결과: null(기대대로) |
| M0-2746 | matrix:fuzz | SavedGame.tryParse(omok) | v=2 | OK | 실행 결과: null(기대대로) |
| M0-2747 | matrix:fuzz | SavedGame.tryParse(omok) | v="1" | OK | 실행 결과: null(기대대로) |
| M0-2748 | matrix:fuzz | SavedGame.tryParse(omok) | game 다름 | OK | 실행 결과: null(기대대로) |
| M0-2749 | matrix:fuzz | SavedGame.tryParse(omok) | game 모름 | OK | 실행 결과: null(기대대로) |
| M0-2750 | matrix:fuzz | SavedGame.tryParse(omok) | game 없음 | OK | 실행 결과: null(기대대로) |
| M0-2751 | matrix:fuzz | SavedGame.tryParse(omok) | 난이도 모름 | OK | 실행 결과: null(기대대로) |
| M0-2752 | matrix:fuzz | SavedGame.tryParse(omok) | 난이도 숫자 | OK | 실행 결과: null(기대대로) |
| M0-2753 | matrix:fuzz | SavedGame.tryParse(omok) | elapsed 음수 | OK | 실행 결과: null(기대대로) |
| M0-2754 | matrix:fuzz | SavedGame.tryParse(omok) | elapsed 실수 | OK | 실행 결과: null(기대대로) |
| M0-2755 | matrix:fuzz | SavedGame.tryParse(omok) | elapsed 글자 | OK | 실행 결과: null(기대대로) |
| M0-2756 | matrix:fuzz | SavedGame.tryParse(omok) | elapsed 상한 넘음(잘림) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2757 | matrix:fuzz | SavedGame.tryParse(omok) | elapsed 2^53 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2758 | matrix:fuzz | SavedGame.tryParse(omok) | savedAt 음수 | OK | 실행 결과: null(기대대로) |
| M0-2759 | matrix:fuzz | SavedGame.tryParse(omok) | savedAt 없음 | OK | 실행 결과: null(기대대로) |
| M0-2760 | matrix:fuzz | SavedGame.tryParse(omok) | state 배열 | OK | 실행 결과: null(기대대로) |
| M0-2761 | matrix:fuzz | SavedGame.tryParse(omok) | state null | OK | 실행 결과: null(기대대로) |
| M0-2762 | matrix:fuzz | SavedGame.tryParse(omok) | state 빈 객체 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2763 | matrix:fuzz | SavedGame.tryParse(omok) | progress 모르는 kind(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2764 | matrix:fuzz | SavedGame.tryParse(omok) | progress 음수(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2765 | matrix:fuzz | SavedGame.tryParse(omok) | progress 배열(저장 유지) | OK | 실행 결과: 읽힘(기대대로) |
| M0-2766 | matrix:fuzz | SavedGame.tryParse(omok) | 추가 필드 | OK | 실행 결과: 읽힘(기대대로) |
| M0-2767 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `` | OK | 실행 결과: null(기대대로) |
| M0-2768 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `null` | OK | 실행 결과: null(기대대로) |
| M0-2769 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `[]` | OK | 실행 결과: null(기대대로) |
| M0-2770 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `1` | OK | 실행 결과: null(기대대로) |
| M0-2771 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `"x"` | OK | 실행 결과: null(기대대로) |
| M0-2772 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `{` | OK | 실행 결과: null(기대대로) |
| M0-2773 | matrix:fuzz | SavedGame.tryParse(omok) | 원문 `{"v":1}` | OK | 실행 결과: null(기대대로) |
| M0-2774 | matrix:fuzz | SavedGame.tryParse(omok) | 난이도 유무가 게임과 반대 | OK | 실행 결과: null(기대대로) |
| M0-2775 | matrix:fuzz | RecordBucket.tryParse | wins=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2776 | matrix:fuzz | RecordBucket.tryParse | wins=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2777 | matrix:fuzz | RecordBucket.tryParse | wins="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2778 | matrix:fuzz | RecordBucket.tryParse | wins=true | OK | 실행 결과: 버림(기대대로) |
| M0-2779 | matrix:fuzz | RecordBucket.tryParse | wins=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2780 | matrix:fuzz | RecordBucket.tryParse | wins={} | OK | 실행 결과: 버림(기대대로) |
| M0-2781 | matrix:fuzz | RecordBucket.tryParse | wins 없음 | OK | 실행 결과: 버림(기대대로) |
| M0-2782 | matrix:fuzz | RecordBucket.tryParse | wins=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2783 | matrix:fuzz | RecordBucket.tryParse | losses=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2784 | matrix:fuzz | RecordBucket.tryParse | losses=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2785 | matrix:fuzz | RecordBucket.tryParse | losses="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2786 | matrix:fuzz | RecordBucket.tryParse | losses=true | OK | 실행 결과: 버림(기대대로) |
| M0-2787 | matrix:fuzz | RecordBucket.tryParse | losses=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2788 | matrix:fuzz | RecordBucket.tryParse | losses={} | OK | 실행 결과: 버림(기대대로) |
| M0-2789 | matrix:fuzz | RecordBucket.tryParse | losses 없음 | OK | 실행 결과: 버림(기대대로) |
| M0-2790 | matrix:fuzz | RecordBucket.tryParse | losses=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2791 | matrix:fuzz | RecordBucket.tryParse | draws=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2792 | matrix:fuzz | RecordBucket.tryParse | draws=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2793 | matrix:fuzz | RecordBucket.tryParse | draws="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2794 | matrix:fuzz | RecordBucket.tryParse | draws=true | OK | 실행 결과: 버림(기대대로) |
| M0-2795 | matrix:fuzz | RecordBucket.tryParse | draws=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2796 | matrix:fuzz | RecordBucket.tryParse | draws={} | OK | 실행 결과: 버림(기대대로) |
| M0-2797 | matrix:fuzz | RecordBucket.tryParse | draws 없음 | OK | 실행 결과: 버림(기대대로) |
| M0-2798 | matrix:fuzz | RecordBucket.tryParse | draws=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2799 | matrix:fuzz | RecordBucket.tryParse | played=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2800 | matrix:fuzz | RecordBucket.tryParse | played=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2801 | matrix:fuzz | RecordBucket.tryParse | played="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2802 | matrix:fuzz | RecordBucket.tryParse | played=true | OK | 실행 결과: 버림(기대대로) |
| M0-2803 | matrix:fuzz | RecordBucket.tryParse | played=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2804 | matrix:fuzz | RecordBucket.tryParse | played={} | OK | 실행 결과: 버림(기대대로) |
| M0-2805 | matrix:fuzz | RecordBucket.tryParse | played 없음 | OK | 실행 결과: 버림(기대대로) |
| M0-2806 | matrix:fuzz | RecordBucket.tryParse | played=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2807 | matrix:fuzz | RecordBucket.tryParse | bestMs=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2808 | matrix:fuzz | RecordBucket.tryParse | bestMs=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2809 | matrix:fuzz | RecordBucket.tryParse | bestMs="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2810 | matrix:fuzz | RecordBucket.tryParse | bestMs=true | OK | 실행 결과: 버림(기대대로) |
| M0-2811 | matrix:fuzz | RecordBucket.tryParse | bestMs=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2812 | matrix:fuzz | RecordBucket.tryParse | bestMs={} | OK | 실행 결과: 버림(기대대로) |
| M0-2813 | matrix:fuzz | RecordBucket.tryParse | bestMs 없음 | OK | 실행 결과: 빈 값으로 읽힘(기대대로) |
| M0-2814 | matrix:fuzz | RecordBucket.tryParse | bestMs=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2815 | matrix:fuzz | RecordBucket.tryParse | bestScore=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2816 | matrix:fuzz | RecordBucket.tryParse | bestScore=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2817 | matrix:fuzz | RecordBucket.tryParse | bestScore="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2818 | matrix:fuzz | RecordBucket.tryParse | bestScore=true | OK | 실행 결과: 버림(기대대로) |
| M0-2819 | matrix:fuzz | RecordBucket.tryParse | bestScore=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2820 | matrix:fuzz | RecordBucket.tryParse | bestScore={} | OK | 실행 결과: 버림(기대대로) |
| M0-2821 | matrix:fuzz | RecordBucket.tryParse | bestScore 없음 | OK | 실행 결과: 빈 값으로 읽힘(기대대로) |
| M0-2822 | matrix:fuzz | RecordBucket.tryParse | bestScore=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2823 | matrix:fuzz | RecordBucket.tryParse | bestTile=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2824 | matrix:fuzz | RecordBucket.tryParse | bestTile=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2825 | matrix:fuzz | RecordBucket.tryParse | bestTile="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2826 | matrix:fuzz | RecordBucket.tryParse | bestTile=true | OK | 실행 결과: 버림(기대대로) |
| M0-2827 | matrix:fuzz | RecordBucket.tryParse | bestTile=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2828 | matrix:fuzz | RecordBucket.tryParse | bestTile={} | OK | 실행 결과: 버림(기대대로) |
| M0-2829 | matrix:fuzz | RecordBucket.tryParse | bestTile 없음 | OK | 실행 결과: 빈 값으로 읽힘(기대대로) |
| M0-2830 | matrix:fuzz | RecordBucket.tryParse | bestTile=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2831 | matrix:fuzz | RecordBucket.tryParse | fewestMoves=-1 | OK | 실행 결과: 버림(기대대로) |
| M0-2832 | matrix:fuzz | RecordBucket.tryParse | fewestMoves=1.5 | OK | 실행 결과: 버림(기대대로) |
| M0-2833 | matrix:fuzz | RecordBucket.tryParse | fewestMoves="3" | OK | 실행 결과: 버림(기대대로) |
| M0-2834 | matrix:fuzz | RecordBucket.tryParse | fewestMoves=true | OK | 실행 결과: 버림(기대대로) |
| M0-2835 | matrix:fuzz | RecordBucket.tryParse | fewestMoves=[] | OK | 실행 결과: 버림(기대대로) |
| M0-2836 | matrix:fuzz | RecordBucket.tryParse | fewestMoves={} | OK | 실행 결과: 버림(기대대로) |
| M0-2837 | matrix:fuzz | RecordBucket.tryParse | fewestMoves 없음 | OK | 실행 결과: 빈 값으로 읽힘(기대대로) |
| M0-2838 | matrix:fuzz | RecordBucket.tryParse | fewestMoves=2^40 | OK | 실행 결과: 2^31-1로 자름 |
| M0-2839 | matrix:rules | applyResult | 빈 버킷 · won · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2840 | matrix:rules | applyResult | 빈 버킷 · won · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2841 | matrix:rules | applyResult | 빈 버킷 · won · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2842 | matrix:rules | applyResult | 빈 버킷 · lost · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2843 | matrix:rules | applyResult | 빈 버킷 · lost · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2844 | matrix:rules | applyResult | 빈 버킷 · lost · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2845 | matrix:rules | applyResult | 빈 버킷 · draw · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2846 | matrix:rules | applyResult | 빈 버킷 · draw · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2847 | matrix:rules | applyResult | 빈 버킷 · draw · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2848 | matrix:rules | applyResult | 빈 버킷 · ended · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2849 | matrix:rules | applyResult | 빈 버킷 · ended · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2850 | matrix:rules | applyResult | 빈 버킷 · ended · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2851 | matrix:rules | applyResult | 좋은 기록 있음 · won · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2852 | matrix:rules | applyResult | 좋은 기록 있음 · won · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2853 | matrix:rules | applyResult | 좋은 기록 있음 · won · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2854 | matrix:rules | applyResult | 좋은 기록 있음 · lost · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2855 | matrix:rules | applyResult | 좋은 기록 있음 · lost · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2856 | matrix:rules | applyResult | 좋은 기록 있음 · lost · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2857 | matrix:rules | applyResult | 좋은 기록 있음 · draw · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2858 | matrix:rules | applyResult | 좋은 기록 있음 · draw · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2859 | matrix:rules | applyResult | 좋은 기록 있음 · draw · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2860 | matrix:rules | applyResult | 좋은 기록 있음 · ended · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2861 | matrix:rules | applyResult | 좋은 기록 있음 · ended · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2862 | matrix:rules | applyResult | 좋은 기록 있음 · ended · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2863 | matrix:rules | applyResult | 나쁜 기록 있음 · won · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2864 | matrix:rules | applyResult | 나쁜 기록 있음 · won · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2865 | matrix:rules | applyResult | 나쁜 기록 있음 · won · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2866 | matrix:rules | applyResult | 나쁜 기록 있음 · lost · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2867 | matrix:rules | applyResult | 나쁜 기록 있음 · lost · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2868 | matrix:rules | applyResult | 나쁜 기록 있음 · lost · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2869 | matrix:rules | applyResult | 나쁜 기록 있음 · draw · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2870 | matrix:rules | applyResult | 나쁜 기록 있음 · draw · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2871 | matrix:rules | applyResult | 나쁜 기록 있음 · draw · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2872 | matrix:rules | applyResult | 나쁜 기록 있음 · ended · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2873 | matrix:rules | applyResult | 나쁜 기록 있음 · ended · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2874 | matrix:rules | applyResult | 나쁜 기록 있음 · ended · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2875 | matrix:rules | applyResult | 상한 값 · won · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2876 | matrix:rules | applyResult | 상한 값 · won · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2877 | matrix:rules | applyResult | 상한 값 · won · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2878 | matrix:rules | applyResult | 상한 값 · lost · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2879 | matrix:rules | applyResult | 상한 값 · lost · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2880 | matrix:rules | applyResult | 상한 값 · lost · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2881 | matrix:rules | applyResult | 상한 값 · draw · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2882 | matrix:rules | applyResult | 상한 값 · draw · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2883 | matrix:rules | applyResult | 상한 값 · draw · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2884 | matrix:rules | applyResult | 상한 값 · ended · score=null | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2885 | matrix:rules | applyResult | 상한 값 · ended · score=0 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2886 | matrix:rules | applyResult | 상한 값 · ended · score=600 | OK | 실행 결과: 규칙 B-7 성립 |
| M0-2887 | matrix:summary | sudoku.homeSummary/recordSummary | en · 없음 | OK | 실행 결과: “” / “Easy — · Normal — · Hard —” |
| M0-2888 | matrix:summary | sudoku.homeSummary/recordSummary | en · 이김 하나 | OK | 실행 결과: “Best 04:12” / “Easy — · Normal 04:12 · Hard —” |
| M0-2889 | matrix:summary | sudoku.homeSummary/recordSummary | en · 진 판만 | OK | 실행 결과: “” / “Easy — · Normal — · Hard —” |
| M0-2890 | matrix:summary | sudoku.homeSummary/recordSummary | en · 상한 값 | OK | 실행 결과: “Best 99:59:59” / “Easy — · Normal — · Hard 99:59:59” |
| M0-2891 | matrix:summary | sudoku.homeSummary/recordSummary | en · last 없음 | OK | 실행 결과: “” / “Easy — · Normal 00:01 · Hard —” |
| M0-2892 | matrix:summary | sudoku.homeSummary/recordSummary | en · 손상 원문 | OK | 실행 결과: “” / “Easy — · Normal — · Hard —” |
| M0-2893 | matrix:summary | blocks.homeSummary/recordSummary | en · 없음 | OK | 실행 결과: “” / “Best score —” |
| M0-2894 | matrix:summary | blocks.homeSummary/recordSummary | en · 이김 하나 | OK | 실행 결과: “Best 12,480” / “Best score 12,480” |
| M0-2895 | matrix:summary | blocks.homeSummary/recordSummary | en · 진 판만 | OK | 실행 결과: “” / “Best score —” |
| M0-2896 | matrix:summary | blocks.homeSummary/recordSummary | en · 상한 값 | OK | 실행 결과: “Best 2,147,483,647” / “Best score 2,147,483,647” |
| M0-2897 | matrix:summary | blocks.homeSummary/recordSummary | en · last 없음 | OK | 실행 결과: “” / “Best score —” |
| M0-2898 | matrix:summary | blocks.homeSummary/recordSummary | en · 손상 원문 | OK | 실행 결과: “” / “Best score —” |
| M0-2899 | matrix:summary | mines.homeSummary/recordSummary | en · 없음 | OK | 실행 결과: “” / “Easy — · Normal — · Hard —” |
| M0-2900 | matrix:summary | mines.homeSummary/recordSummary | en · 이김 하나 | OK | 실행 결과: “Best 04:12” / “Easy — · Normal 04:12 · Hard —” |
| M0-2901 | matrix:summary | mines.homeSummary/recordSummary | en · 진 판만 | OK | 실행 결과: “” / “Easy — · Normal — · Hard —” |
| M0-2902 | matrix:summary | mines.homeSummary/recordSummary | en · 상한 값 | OK | 실행 결과: “Best 99:59:59” / “Easy — · Normal — · Hard 99:59:59” |
| M0-2903 | matrix:summary | mines.homeSummary/recordSummary | en · last 없음 | OK | 실행 결과: “” / “Easy — · Normal 00:01 · Hard —” |
| M0-2904 | matrix:summary | mines.homeSummary/recordSummary | en · 손상 원문 | OK | 실행 결과: “” / “Easy — · Normal — · Hard —” |
| M0-2905 | matrix:summary | merge.homeSummary/recordSummary | en · 없음 | OK | 실행 결과: “” / “Best score — · Biggest —” |
| M0-2906 | matrix:summary | merge.homeSummary/recordSummary | en · 이김 하나 | OK | 실행 결과: “Best 12,480” / “Best score 12,480 · Biggest 512” |
| M0-2907 | matrix:summary | merge.homeSummary/recordSummary | en · 진 판만 | OK | 실행 결과: “” / “Best score — · Biggest —” |
| M0-2908 | matrix:summary | merge.homeSummary/recordSummary | en · 상한 값 | OK | 실행 결과: “Best 2,147,483,647” / “Best score 2,147,483,647 · Biggest 2,147,483,647” |
| M0-2909 | matrix:summary | merge.homeSummary/recordSummary | en · last 없음 | OK | 실행 결과: “” / “Best score — · Biggest —” |
| M0-2910 | matrix:summary | merge.homeSummary/recordSummary | en · 손상 원문 | OK | 실행 결과: “” / “Best score — · Biggest —” |
| M0-2911 | matrix:summary | solitaire.homeSummary/recordSummary | en · 없음 | OK | 실행 결과: “” / “—” |
| M0-2912 | matrix:summary | solitaire.homeSummary/recordSummary | en · 이김 하나 | OK | 실행 결과: “Won 1” / “1 won · Fastest 03:58” |
| M0-2913 | matrix:summary | solitaire.homeSummary/recordSummary | en · 진 판만 | OK | 실행 결과: “Won 0” / “0 won · Fastest —” |
| M0-2914 | matrix:summary | solitaire.homeSummary/recordSummary | en · 상한 값 | OK | 실행 결과: “Won 2,147,483,647” / “2,147,483,647 won · Fastest 99:59:59” |
| M0-2915 | matrix:summary | solitaire.homeSummary/recordSummary | en · last 없음 | OK | 실행 결과: “” / “—” |
| M0-2916 | matrix:summary | solitaire.homeSummary/recordSummary | en · 손상 원문 | OK | 실행 결과: “” / “—” |
| M0-2917 | matrix:summary | omok.homeSummary/recordSummary | en · 없음 | OK | 실행 결과: “” / “—” |
| M0-2918 | matrix:summary | omok.homeSummary/recordSummary | en · 이김 하나 | OK | 실행 결과: “Won 1” / “1 won · 0 lost” |
| M0-2919 | matrix:summary | omok.homeSummary/recordSummary | en · 진 판만 | OK | 실행 결과: “Won 0” / “0 won · 1 lost” |
| M0-2920 | matrix:summary | omok.homeSummary/recordSummary | en · 상한 값 | OK | 실행 결과: “Won 2,147,483,647” / “2,147,483,647 won · 2,147,483,647 lost” |
| M0-2921 | matrix:summary | omok.homeSummary/recordSummary | en · last 없음 | OK | 실행 결과: “” / “—” |
| M0-2922 | matrix:summary | omok.homeSummary/recordSummary | en · 손상 원문 | OK | 실행 결과: “” / “—” |
| M0-2923 | matrix:summary | sudoku.homeSummary/recordSummary | ko · 없음 | OK | 실행 결과: “” / “쉬움 — · 보통 — · 어려움 —” |
| M0-2924 | matrix:summary | sudoku.homeSummary/recordSummary | ko · 이김 하나 | OK | 실행 결과: “최고 04:12” / “쉬움 — · 보통 04:12 · 어려움 —” |
| M0-2925 | matrix:summary | sudoku.homeSummary/recordSummary | ko · 진 판만 | OK | 실행 결과: “” / “쉬움 — · 보통 — · 어려움 —” |
| M0-2926 | matrix:summary | sudoku.homeSummary/recordSummary | ko · 상한 값 | OK | 실행 결과: “최고 99:59:59” / “쉬움 — · 보통 — · 어려움 99:59:59” |
| M0-2927 | matrix:summary | sudoku.homeSummary/recordSummary | ko · last 없음 | OK | 실행 결과: “” / “쉬움 — · 보통 00:01 · 어려움 —” |
| M0-2928 | matrix:summary | sudoku.homeSummary/recordSummary | ko · 손상 원문 | OK | 실행 결과: “” / “쉬움 — · 보통 — · 어려움 —” |
| M0-2929 | matrix:summary | blocks.homeSummary/recordSummary | ko · 없음 | OK | 실행 결과: “” / “최고 점수 —” |
| M0-2930 | matrix:summary | blocks.homeSummary/recordSummary | ko · 이김 하나 | OK | 실행 결과: “최고 12,480” / “최고 점수 12,480” |
| M0-2931 | matrix:summary | blocks.homeSummary/recordSummary | ko · 진 판만 | OK | 실행 결과: “” / “최고 점수 —” |
| M0-2932 | matrix:summary | blocks.homeSummary/recordSummary | ko · 상한 값 | OK | 실행 결과: “최고 2,147,483,647” / “최고 점수 2,147,483,647” |
| M0-2933 | matrix:summary | blocks.homeSummary/recordSummary | ko · last 없음 | OK | 실행 결과: “” / “최고 점수 —” |
| M0-2934 | matrix:summary | blocks.homeSummary/recordSummary | ko · 손상 원문 | OK | 실행 결과: “” / “최고 점수 —” |
| M0-2935 | matrix:summary | mines.homeSummary/recordSummary | ko · 없음 | OK | 실행 결과: “” / “쉬움 — · 보통 — · 어려움 —” |
| M0-2936 | matrix:summary | mines.homeSummary/recordSummary | ko · 이김 하나 | OK | 실행 결과: “최고 04:12” / “쉬움 — · 보통 04:12 · 어려움 —” |
| M0-2937 | matrix:summary | mines.homeSummary/recordSummary | ko · 진 판만 | OK | 실행 결과: “” / “쉬움 — · 보통 — · 어려움 —” |
| M0-2938 | matrix:summary | mines.homeSummary/recordSummary | ko · 상한 값 | OK | 실행 결과: “최고 99:59:59” / “쉬움 — · 보통 — · 어려움 99:59:59” |
| M0-2939 | matrix:summary | mines.homeSummary/recordSummary | ko · last 없음 | OK | 실행 결과: “” / “쉬움 — · 보통 00:01 · 어려움 —” |
| M0-2940 | matrix:summary | mines.homeSummary/recordSummary | ko · 손상 원문 | OK | 실행 결과: “” / “쉬움 — · 보통 — · 어려움 —” |
| M0-2941 | matrix:summary | merge.homeSummary/recordSummary | ko · 없음 | OK | 실행 결과: “” / “최고 점수 — · 가장 큰 수 —” |
| M0-2942 | matrix:summary | merge.homeSummary/recordSummary | ko · 이김 하나 | OK | 실행 결과: “최고 12,480” / “최고 점수 12,480 · 가장 큰 수 512” |
| M0-2943 | matrix:summary | merge.homeSummary/recordSummary | ko · 진 판만 | OK | 실행 결과: “” / “최고 점수 — · 가장 큰 수 —” |
| M0-2944 | matrix:summary | merge.homeSummary/recordSummary | ko · 상한 값 | OK | 실행 결과: “최고 2,147,483,647” / “최고 점수 2,147,483,647 · 가장 큰 수 2,147,483,647” |
| M0-2945 | matrix:summary | merge.homeSummary/recordSummary | ko · last 없음 | OK | 실행 결과: “” / “최고 점수 — · 가장 큰 수 —” |
| M0-2946 | matrix:summary | merge.homeSummary/recordSummary | ko · 손상 원문 | OK | 실행 결과: “” / “최고 점수 — · 가장 큰 수 —” |
| M0-2947 | matrix:summary | solitaire.homeSummary/recordSummary | ko · 없음 | OK | 실행 결과: “” / “—” |
| M0-2948 | matrix:summary | solitaire.homeSummary/recordSummary | ko · 이김 하나 | OK | 실행 결과: “이긴 판 1” / “1판 이김 · 가장 빠른 03:58” |
| M0-2949 | matrix:summary | solitaire.homeSummary/recordSummary | ko · 진 판만 | OK | 실행 결과: “이긴 판 0” / “0판 이김 · 가장 빠른 —” |
| M0-2950 | matrix:summary | solitaire.homeSummary/recordSummary | ko · 상한 값 | OK | 실행 결과: “이긴 판 2,147,483,647” / “2,147,483,647판 이김 · 가장 빠른 99:59:59” |
| M0-2951 | matrix:summary | solitaire.homeSummary/recordSummary | ko · last 없음 | OK | 실행 결과: “” / “—” |
| M0-2952 | matrix:summary | solitaire.homeSummary/recordSummary | ko · 손상 원문 | OK | 실행 결과: “” / “—” |
| M0-2953 | matrix:summary | omok.homeSummary/recordSummary | ko · 없음 | OK | 실행 결과: “” / “—” |
| M0-2954 | matrix:summary | omok.homeSummary/recordSummary | ko · 이김 하나 | OK | 실행 결과: “이긴 판 1” / “1판 이김 · 0판 짐” |
| M0-2955 | matrix:summary | omok.homeSummary/recordSummary | ko · 진 판만 | OK | 실행 결과: “이긴 판 0” / “0판 이김 · 1판 짐” |
| M0-2956 | matrix:summary | omok.homeSummary/recordSummary | ko · 상한 값 | OK | 실행 결과: “이긴 판 2,147,483,647” / “2,147,483,647판 이김 · 2,147,483,647판 짐” |
| M0-2957 | matrix:summary | omok.homeSummary/recordSummary | ko · last 없음 | OK | 실행 결과: “” / “—” |
| M0-2958 | matrix:summary | omok.homeSummary/recordSummary | ko · 손상 원문 | OK | 실행 결과: “” / “—” |
| M0-2959 | matrix:format | formatClock | -1 | OK | 실행 결과: 00:00 |
| M0-2960 | matrix:format | formatClock | 0 | OK | 실행 결과: 00:00 |
| M0-2961 | matrix:format | formatClock | 999 | OK | 실행 결과: 00:00 |
| M0-2962 | matrix:format | formatClock | 1000 | OK | 실행 결과: 00:01 |
| M0-2963 | matrix:format | formatClock | 59999 | OK | 실행 결과: 00:59 |
| M0-2964 | matrix:format | formatClock | 60000 | OK | 실행 결과: 01:00 |
| M0-2965 | matrix:format | formatClock | 3599999 | OK | 실행 결과: 59:59 |
| M0-2966 | matrix:format | formatClock | 3600000 | OK | 실행 결과: 1:00:00 |
| M0-2967 | matrix:format | formatClock | 3661000 | OK | 실행 결과: 1:01:01 |
| M0-2968 | matrix:format | formatClock | 35999000 | OK | 실행 결과: 9:59:59 |
| M0-2969 | matrix:format | formatClock | 359999000 | OK | 실행 결과: 99:59:59 |
| M0-2970 | matrix:format | formatClock | 359999999 | OK | 실행 결과: 99:59:59 |
| M0-2971 | matrix:format | formatClock | 360000000 | OK | 실행 결과: 99:59:59 |
| M0-2972 | matrix:format | formatClock | 1099511627776 | OK | 실행 결과: 99:59:59 |
| M0-2973 | matrix:format | shortVersion | "1.0.0" | OK | 실행 결과: "1.0" |
| M0-2974 | matrix:format | shortVersion | "1.0.0+1" | OK | 실행 결과: "1.0" |
| M0-2975 | matrix:format | shortVersion | "1.0.2" | OK | 실행 결과: "1.0.2" |
| M0-2976 | matrix:format | shortVersion | "1.10.0" | OK | 실행 결과: "1.10" |
| M0-2977 | matrix:format | shortVersion | "2.0" | OK | 실행 결과: "2.0" |
| M0-2978 | matrix:format | shortVersion | "1" | OK | 실행 결과: "1" |
| M0-2979 | matrix:format | shortVersion | "" | OK | 실행 결과: "" |
| M0-2980 | matrix:format | shortVersion | " 1.0.0 " | OK | 실행 결과: "1.0" |
| M0-2981 | matrix:format | shortVersion | "1.0.0-beta" | OK | 실행 결과: "1.0.0-beta" |
| M0-2982 | matrix:format | shortVersion | "1.0.0.0" | OK | 실행 결과: "1.0.0.0" |
| M0-2983 | matrix:format | formatNumber | 0 · en | OK | 실행 결과: 0 |
| M0-2984 | matrix:format | formatNumber | 7 · en | OK | 실행 결과: 7 |
| M0-2985 | matrix:format | formatNumber | 999 · en | OK | 실행 결과: 999 |
| M0-2986 | matrix:format | formatNumber | 1000 · en | OK | 실행 결과: 1,000 |
| M0-2987 | matrix:format | formatNumber | 12480 · en | OK | 실행 결과: 12,480 |
| M0-2988 | matrix:format | formatNumber | 2147483647 · en | OK | 실행 결과: 2,147,483,647 |
| M0-2989 | matrix:format | formatNumber | 0 · ko | OK | 실행 결과: 0 |
| M0-2990 | matrix:format | formatNumber | 7 · ko | OK | 실행 결과: 7 |
| M0-2991 | matrix:format | formatNumber | 999 · ko | OK | 실행 결과: 999 |
| M0-2992 | matrix:format | formatNumber | 1000 · ko | OK | 실행 결과: 1,000 |
| M0-2993 | matrix:format | formatNumber | 12480 · ko | OK | 실행 결과: 12,480 |
| M0-2994 | matrix:format | formatNumber | 2147483647 · ko | OK | 실행 결과: 2,147,483,647 |
| M0-2995 | matrix:fuzz | GameSettings._read | `` | OK | 실행 결과: sound=true haptics=true |
| M0-2996 | matrix:fuzz | GameSettings._read | `{` | OK | 실행 결과: sound=true haptics=true |
| M0-2997 | matrix:fuzz | GameSettings._read | `[]` | OK | 실행 결과: sound=true haptics=true |
| M0-2998 | matrix:fuzz | GameSettings._read | `null` | OK | 실행 결과: sound=true haptics=true |
| M0-2999 | matrix:fuzz | GameSettings._read | `{"v":2,"sound":false}` | OK | 실행 결과: sound=true haptics=true |
| M0-3000 | matrix:fuzz | GameSettings._read | `{"v":1,"sound":"no"}` | OK | 실행 결과: sound=true haptics=true |
| M0-3001 | matrix:fuzz | GameSettings._read | `{"v":1,"sound":0}` | OK | 실행 결과: sound=true haptics=true |
| M0-3002 | matrix:fuzz | GameSettings._read | `{"v":1}` | OK | 실행 결과: sound=true haptics=true |
| M0-3003 | matrix:fuzz | GameSettings._read | `{"v":1,"sound":false,"haptics":false}` | OK | 실행 결과: sound=false haptics=false |
| M0-3004 | matrix:fuzz | GameSettings._read | `{"v":1,"haptics":false,"x":1}` | OK | 실행 결과: sound=true haptics=false |
| M0-3005 | matrix:layout | 01 홈(이어 하기·긴 요약) | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3006 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3007 | matrix:layout | 05 난이도 시트 | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3008 | matrix:layout | 게임 틀 | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3009 | matrix:layout | 03 규칙 시트 | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3010 | matrix:layout | 04 멈춤 시트 | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3011 | matrix:layout | 06 결과 카드 | ko · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3012 | matrix:layout | 01 홈(이어 하기·긴 요약) | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3013 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3014 | matrix:layout | 05 난이도 시트 | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3015 | matrix:layout | 게임 틀 | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3016 | matrix:layout | 03 규칙 시트 | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3017 | matrix:layout | 04 멈춤 시트 | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3018 | matrix:layout | 06 결과 카드 | ko · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3019 | matrix:layout | 01 홈(이어 하기·긴 요약) | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3020 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3021 | matrix:layout | 05 난이도 시트 | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3022 | matrix:layout | 게임 틀 | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3023 | matrix:layout | 03 규칙 시트 | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3024 | matrix:layout | 04 멈춤 시트 | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3025 | matrix:layout | 06 결과 카드 | ko · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3026 | matrix:layout | 01 홈(이어 하기·긴 요약) | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3027 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3028 | matrix:layout | 05 난이도 시트 | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3029 | matrix:layout | 게임 틀 | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3030 | matrix:layout | 03 규칙 시트 | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3031 | matrix:layout | 04 멈춤 시트 | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3032 | matrix:layout | 06 결과 카드 | ko · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3033 | matrix:layout | 01 홈(이어 하기·긴 요약) | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3034 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3035 | matrix:layout | 05 난이도 시트 | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3036 | matrix:layout | 게임 틀 | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3037 | matrix:layout | 03 규칙 시트 | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3038 | matrix:layout | 04 멈춤 시트 | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3039 | matrix:layout | 06 결과 카드 | en · 1.0x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3040 | matrix:layout | 01 홈(이어 하기·긴 요약) | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3041 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3042 | matrix:layout | 05 난이도 시트 | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3043 | matrix:layout | 게임 틀 | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3044 | matrix:layout | 03 규칙 시트 | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3045 | matrix:layout | 04 멈춤 시트 | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3046 | matrix:layout | 06 결과 카드 | en · 1.0x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3047 | matrix:layout | 01 홈(이어 하기·긴 요약) | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3048 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3049 | matrix:layout | 05 난이도 시트 | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3050 | matrix:layout | 게임 틀 | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3051 | matrix:layout | 03 규칙 시트 | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3052 | matrix:layout | 04 멈춤 시트 | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3053 | matrix:layout | 06 결과 카드 | en · 1.3x · 393×852 | OK | 실행 결과: 넘침 없음 |
| M0-3054 | matrix:layout | 01 홈(이어 하기·긴 요약) | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3055 | matrix:layout | 02 설정 + 기록 지우기 대화상자 | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3056 | matrix:layout | 05 난이도 시트 | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3057 | matrix:layout | 게임 틀 | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3058 | matrix:layout | 03 규칙 시트 | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3059 | matrix:layout | 04 멈춤 시트 | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3060 | matrix:layout | 06 결과 카드 | en · 1.3x · 320×568 | OK | 실행 결과: 넘침 없음 |
| M0-3061 | l10n | appTitle | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 ['GAME'] |
| M0-3062 | l10n | appTitle | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3063 | l10n | tagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 ['Make', 'play', 'easy'] |
| M0-3064 | l10n | tagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3065 | l10n | continueLabel | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3066 | l10n | continueLabel | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3067 | l10n | continueSemantics | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3068 | l10n | continueSemantics | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3069 | l10n | gamesSection | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3070 | l10n | gamesSection | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3071 | l10n | recordsSection | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3072 | l10n | recordsSection | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3073 | l10n | settingsSection | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3074 | l10n | settingsSection | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3075 | l10n | settingsTitle | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3076 | l10n | settingsTitle | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3077 | l10n | sound | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3078 | l10n | sound | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3079 | l10n | haptics | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3080 | l10n | haptics | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3081 | l10n | clearRecords | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3082 | l10n | clearRecords | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3083 | l10n | clearRecordsConfirmTitle | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3084 | l10n | clearRecordsConfirmTitle | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3085 | l10n | clearRecordsConfirmBody | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3086 | l10n | clearRecordsConfirmBody | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3087 | l10n | clearRecordsConfirmAction | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3088 | l10n | clearRecordsConfirmAction | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3089 | l10n | cancel | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3090 | l10n | cancel | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3091 | l10n | privacyNote | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3092 | l10n | privacyNote | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3093 | l10n | versionLine | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 ['GAME', 'MIE'] |
| M0-3094 | l10n | versionLine | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3095 | l10n | homeEmpty | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3096 | l10n | homeEmpty | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3097 | l10n | back | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3098 | l10n | back | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3099 | l10n | rules | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3100 | l10n | rules | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3101 | l10n | pause | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3102 | l10n | pause | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3103 | l10n | rulesTitle | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3104 | l10n | rulesTitle | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3105 | l10n | rulesOk | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3106 | l10n | rulesOk | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3107 | l10n | pausedTitle | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3108 | l10n | pausedTitle | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3109 | l10n | pausedBody | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3110 | l10n | pausedBody | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3111 | l10n | resume | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3112 | l10n | resume | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3113 | l10n | newGame | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3114 | l10n | newGame | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3115 | l10n | backToList | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3116 | l10n | backToList | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3117 | l10n | chooseDifficulty | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3118 | l10n | chooseDifficulty | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3119 | l10n | start | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3120 | l10n | start | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3121 | l10n | difficultyEasy | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3122 | l10n | difficultyEasy | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3123 | l10n | difficultyNormal | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3124 | l10n | difficultyNormal | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3125 | l10n | difficultyHard | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3126 | l10n | difficultyHard | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3127 | l10n | newBest | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3128 | l10n | newBest | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3129 | l10n | noRecord | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3130 | l10n | noRecord | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3131 | l10n | resultSolved | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3132 | l10n | resultSolved | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3133 | l10n | resultWon | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3134 | l10n | resultWon | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3135 | l10n | resultLost | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3136 | l10n | resultLost | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3137 | l10n | resultDraw | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3138 | l10n | resultDraw | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3139 | l10n | resultGameOver | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3140 | l10n | resultGameOver | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3141 | l10n | progressCellsLeft | 영어 복수형 =1/other 둘 다 | OK | 스크립트 |
| M0-3142 | l10n | progressCellsLeft | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3143 | l10n | progressCellsLeft | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3144 | l10n | progressScore | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3145 | l10n | progressScore | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3146 | l10n | progressMinesLeft | 영어 복수형 =1/other 둘 다 | OK | 스크립트 |
| M0-3147 | l10n | progressMinesLeft | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3148 | l10n | progressMinesLeft | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3149 | l10n | progressCardsLeft | 영어 복수형 =1/other 둘 다 | OK | 스크립트 |
| M0-3150 | l10n | progressCardsLeft | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3151 | l10n | progressCardsLeft | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3152 | l10n | progressMoves | 영어 복수형 =1/other 둘 다 | OK | 스크립트 |
| M0-3153 | l10n | progressMoves | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3154 | l10n | progressMoves | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3155 | l10n | summaryBest | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3156 | l10n | summaryBest | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3157 | l10n | summaryWins | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3158 | l10n | summaryWins | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3159 | l10n | recordBestScore | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3160 | l10n | recordBestScore | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3161 | l10n | recordBestScoreTile | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3162 | l10n | recordBestScoreTile | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3163 | l10n | recordLevelTime | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3164 | l10n | recordLevelTime | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3165 | l10n | recordWinsFastest | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3166 | l10n | recordWinsFastest | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3167 | l10n | recordWinsLosses | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3168 | l10n | recordWinsLosses | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3169 | l10n | sudokuName | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3170 | l10n | sudokuName | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3171 | l10n | sudokuTagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3172 | l10n | sudokuTagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3173 | l10n | sudokuRule1 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3174 | l10n | sudokuRule1 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3175 | l10n | sudokuRule2 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3176 | l10n | sudokuRule2 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3177 | l10n | sudokuRule3 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3178 | l10n | sudokuRule3 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3179 | l10n | sudokuHintEasy | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3180 | l10n | sudokuHintEasy | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3181 | l10n | sudokuHintNormal | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3182 | l10n | sudokuHintNormal | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3183 | l10n | sudokuHintHard | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3184 | l10n | sudokuHintHard | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3185 | l10n | blocksName | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3186 | l10n | blocksName | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3187 | l10n | blocksTagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3188 | l10n | blocksTagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3189 | l10n | blocksRule1 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3190 | l10n | blocksRule1 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3191 | l10n | blocksRule2 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3192 | l10n | blocksRule2 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3193 | l10n | blocksRule3 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3194 | l10n | blocksRule3 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3195 | l10n | minesName | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3196 | l10n | minesName | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3197 | l10n | minesTagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3198 | l10n | minesTagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3199 | l10n | minesRule1 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3200 | l10n | minesRule1 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3201 | l10n | minesRule2 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3202 | l10n | minesRule2 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3203 | l10n | minesRule3 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3204 | l10n | minesRule3 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3205 | l10n | minesHintEasy | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3206 | l10n | minesHintEasy | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3207 | l10n | minesHintNormal | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3208 | l10n | minesHintNormal | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3209 | l10n | minesHintHard | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3210 | l10n | minesHintHard | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3211 | l10n | mergeName | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3212 | l10n | mergeName | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3213 | l10n | mergeTagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3214 | l10n | mergeTagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3215 | l10n | mergeRule1 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3216 | l10n | mergeRule1 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3217 | l10n | mergeRule2 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3218 | l10n | mergeRule2 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3219 | l10n | mergeRule3 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3220 | l10n | mergeRule3 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3221 | l10n | solitaireName | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3222 | l10n | solitaireName | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3223 | l10n | solitaireTagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3224 | l10n | solitaireTagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3225 | l10n | solitaireRule1 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3226 | l10n | solitaireRule1 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3227 | l10n | solitaireRule2 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3228 | l10n | solitaireRule2 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3229 | l10n | solitaireRule3 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3230 | l10n | solitaireRule3 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3231 | l10n | omokName | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3232 | l10n | omokName | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3233 | l10n | omokTagline | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3234 | l10n | omokTagline | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3235 | l10n | omokRule1 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3236 | l10n | omokRule1 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3237 | l10n | omokRule2 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3238 | l10n | omokRule2 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3239 | l10n | omokRule3 | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3240 | l10n | omokRule3 | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3241 | l10n | omokHintEasy | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3242 | l10n | omokHintEasy | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3243 | l10n | omokHintNormal | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3244 | l10n | omokHintNormal | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3245 | l10n | omokHintHard | 한국어 값에 번역 안 된 영어 없음 | OK | 스크립트 [] |
| M0-3246 | l10n | omokHintHard | 줄바꿈·앞뒤 공백 없음 | OK | 스크립트 |
| M0-3247 | l10n | privacyNote | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3248 | l10n | pausedBody | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3249 | l10n | pausedTitle | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3250 | l10n | chooseDifficulty | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3251 | l10n | continueLabel | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3252 | l10n | settingsTitle | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3253 | l10n | resume | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3254 | l10n | backToList | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3255 | l10n | start | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3256 | l10n | rulesOk | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3257 | l10n | newBest | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3258 | l10n | clearRecords | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3259 | l10n | gamesSection | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3260 | l10n | sudokuTagline | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3261 | l10n | blocksTagline | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3262 | l10n | minesTagline | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3263 | l10n | mergeTagline | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3264 | l10n | solitaireTagline | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3265 | l10n | omokTagline | Figma 한국어 문구와 같음 | OK | Figma 01/02/04/05 스크린샷·계획 B-13 문구 대조 |
| M0-3266 | l10n | omokHintHard | en/ko 뜻 같음 | NOTE | NOTE: en "looks further ahead" / ko "두 수 앞을 봐요" — 뜻은 맞지만 M4에서 맞춰 다듬기 |
