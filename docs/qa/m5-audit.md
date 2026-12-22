# M5 검정 기록 (검정 스레드)

2026-12-22. PR #7 `m5-release-prep` 검정. 대상: `git diff origin/main...m5-release-prep`(앱 코드 6가지 — sub 색, 블록 바깥 Focus, 지뢰 칸 시맨틱, 오목 쉬움, 영어 설명 3개, arb 설명; 아이콘·시작 화면·iOS 개인정보 파일·iPhone 전용·Android 서명 자리·CI SHA 고정; 문서 5개·README; 테스트 6개 파일·통합 테스트 1개). 마지막 단계라 **앱 전체 출시 점검**도 했다: 보안·개인정보(네트워크·분석·권한·비밀 값), 모든 게임의 저장 안전(손상·앞 단계 저장 호환), 접근성 문서 대 실제, 스토어·방침·상표 문서의 사실, 아이콘 파일, CI. Figma는 `07 앱 아이콘`(12:2) 메타데이터를 읽기만 했다(쓰기·AI 기능 안 씀).

## 요약

- 점검한 관점: **4,048개** (OK 4,033, FIXED 8, NOTE 7, FAIL 0 — 아래 표 '건수' 합). 묶은 줄은 '확인 방법'에 어떻게 봤는지 적었다. 이와 별도로 B-1 처리표 34줄과 앞 단계 NOTE 69개를 하나씩 다시 대조했다(아래 두 표, 건수에 넣지 않음).
- 앱 코드의 실제 버그는 **찾지 못했다.** M5 코드 변경 4곳(블록 키, 지뢰 시맨틱, 오목 쉬움, 색)은 매트릭스·독립 기준과 모두 같았고, M1~M4.5 코드가 쓴 저장은 모두 그대로 이어졌다.
- 묶음과 확인 방법(모두 실제로 돌림):
  - **저장 안전 1,078**: M4.5(main 3476dcc) 코드로 Linux 앱을 실제로 띄워 6게임을 한 저장(`shared_preferences.json`)과 M4.5 코드의 `RecordsStore`/`GameSettings`가 쓴 기록·설정을 고정 자료 `test/fixtures/m45_storage.json`으로 남기고, M5 코드가 읽어 6게임 모두 같은 판으로 이어지는지 + 손상 상태 429가지 + 화면 수준 손상 31가지 + 봉투 손상 13가지 (`test/m5_audit_compat_test.dart`). 저장 코드는 처음 만든 단계 뒤로 바뀌지 않아(git log) 이 자료가 M1~M4 저장과 같은 형식이다.
  - **오목 쉬움 2,455**: 흑 다섯 위협이 있는 무작위 판 1,000개를 판을 그대로 훑는 기준(다섯 판정·후보·위협 칸을 엔진 코드 없이 구함)과 대조 (`test/m5_audit_omok_test.dart`). 막기 비율 45~55%.
  - **블록 키 87**: 포커스 4곳 × 키 10개 매트릭스 40 (`blocks_page_test` 'M5 검정: 포커스 × 키 매트릭스').
  - **지뢰 시맨틱 35**: 칸 4종 × 모드 2 × 동작 2 — 동작이 보이면 실제로 판이 바뀌고, 안 보이면 안 바뀜 (`mines_page_test` 'M5 검정: 지뢰 칸 화면 읽기 동작 = 실제 결과').
  - **출시 파일·문서 나머지**: 아이콘 PNG 31개를 열어 크기·색 형식을 보고 스크립트를 다시 돌려 바이트가 같은지, CI 액션 SHA를 `git ls-remote`로 태그와 대조, iOS plist를 `plistlib`로 읽기, 스토어 글 글자 수를 다시 셈, 문서 문장을 arb·코드와 대조.
- 새·바뀐 테스트: `test/m5_audit_compat_test.dart`(16개) + `test/fixtures/m45_storage.json`, `test/m5_audit_omok_test.dart`(1개, 1,000판), `test/blocks_page_test.dart`(매트릭스 40 + 약한 검사 고침), `test/mines_page_test.dart`(매트릭스 16), `test/m5_a11y_test.dart`(06 ko·en 2개, 테스트 이름 바로잡음).

### 찾아서 고친 문제 (FIXED) — 테스트·문서의 빈틈

1. **접근성 테스트가 06(이긴 결과 카드)을 보지 않았다.** `m5_a11y_test`의 두 테스트 이름에 '06'이 있었지만 실제로는 05·03·04와 16(블록 끝)만 검사했다(계획 B-15는 06 + 최고 기록 알약을 요구). `docs/accessibility.md` 표도 06을 빼고 적혀 있었다.
   → 지뢰 찾기 마지막 한 칸을 열어 진짜 06(이겼어요 + 최고 기록)을 띄우고 라벨·44×44·글자 대비를 ko·en에서 검사하는 테스트 '06 이긴 결과(최고 기록 알약): 라벨·44·대비'를 더했다(통과 — 앱 문제는 아님). 테스트 이름을 실제 검사에 맞게 고치고 문서 표에 06을 넣었다.
2. **블록 B-3 테스트의 '규칙 시트가 안 열림' 검사가 늘 참이었다.** `expect(find.text('규칙'), findsNothing)` — 규칙 시트에는 '규칙'이라는 글자가 없어서(버튼 글은 '규칙 보기', 시트 버튼은 '알겠어요') 시트가 열려도 통과했다.
   → 시트에만 있는 '알겠어요'로 바꿨다(`blocks_page_test` '규칙 버튼 포커스 + 화살표 → 조각 이동'). 매트릭스 40가지도 같은 글로 시트를 찾는다.

- 의심했다가 아님을 확인한 것: "바깥 Focus가 시트 안 키를 먹음" — 시트는 다른 route라 조상이 아님(매트릭스 Enter→멈춤 시트, 개발 테스트의 시트 Space). "Tab이 막힘" — Tab은 처리하지 않아 포커스 이동 그대로(KB-1). "지뢰 시맨틱만 바꿔서 손가락 동작과 어긋남" — 손가락은 판 전체 RawGestureDetector가 같은 페이지 규칙을 부르고, 없어진 동작은 원래 아무 일도 안 하던 것(MS-2). "오목 안 막기 쪽이 다른 위협 칸을 고름" — 위협 칸 전부를 뺌(OM-2, 위협 둘인 판 포함). "아이콘 스크립트가 시간·무작위에 따라 달라짐" — 다시 돌려도 바이트 같음.

### 남긴 메모 (NOTE)

- **Android 서명(AN-3)**: `key.properties`에 키 하나가 빠지면 `as String` 형 변환 오류로 빌드가 멈춘다(조용히 잘못 서명되지는 않음). `storeFile`의 상대 경로는 `android/app` 기준이라 예시처럼 절대 경로가 안전. `FileInputStream`을 닫지 않는 것은 Flutter 공식 예시와 같음.
- **iOS(IO-4)**: AppIcon `Contents.json`에 iPad 크기 항목이 남아 있다(iPhone 전용이라 쓰이지 않을 뿐). iOS 빌드는 이 컨테이너·CI에서 할 수 없어 첫 Xcode 빌드는 `docs/release.md` 사용자 단계.
- **CI(CI-3)**: `subosito/flutter-action` 안에서 부르는 `actions/cache@v5`는 그 액션이 태그로 부른다(우리 쪽에서 고정 불가). `gradle/actions`의 `v4` 태그는 지금 v4.4.4보다 뒤 커밋이지만 우리는 v4.4.4 SHA로 고정했으므로 문제 없음.
- **개인정보 방침(DC-5)**: '다른 회사의 SDK 없음' 문장 — 앱은 Flutter 팀의 플러그인 2개(`shared_preferences`, `package_info_plus`)를 쓰지만 둘 다 기기 안에서만 동작하고 아무것도 보내지 않는다. 문장의 뜻(데이터를 다루는 외부 SDK 없음)과 맞아 그대로 둠.
- **Figma sub 색**: `#757575` → `#6B6B6B` Figma 반영은 오케스트레이터 몫(이 스레드는 Figma 쓰기 금지)이라 확인하지 않았다. `docs/accessibility.md`의 'Figma도 같이 바꿨다' 문장은 그 작업이 끝났다는 전제.
- 지뢰 열린 숫자 칸의 탭(코드)은 깃발 수가 모자라 아무 일도 안 할 때도 화면 읽기 동작으로 보인다 — 계획 B-6의 결정 그대로.

## 실행

- `flutter gen-l10n` 후 `git status` 깨끗, `dart format --output=none --set-exit-if-changed lib test integration_test` 0 changed, `flutter analyze` No issues, `flutter test` 전부 통과(검정 전 2,396개 → 검정 후 2,471개).
- Linux 통합 테스트 9개(`all_games_flow`·`app_flow`·`blocks_flow`·`home_pager_flow`·`merge_flow`·`mines_flow`·`omok_flow`·`solitaire_flow`·`sudoku_flow`, xvfb) 모두 통과. 같은 `all_games_flow_test`를 main(M4.5) 코드에서도 돌려 통과(고정 자료를 만든 실행).
- PR CI(머리 0763470): check 성공, android 성공(출시 매니페스트 INTERNET 없음 단계 포함). main(3476dcc)도 둘 다 성공.

## 표

결과: OK / FIXED / NOTE. "건수"는 그 줄이 묶은 관점 수.

| ID | 관점 | 대상 | 확인 방법 | 건수 | 결과 |
|---|---|---|---|---|---|
| DS-1 | M4.5 코드가 쓴 저장 6개: 봉투 읽힘 · 엔진 되살림 · toJson 왕복 같음 | SaveStore·엔진 6개 fromJson | `m5_audit_compat_test` (고정 자료 `test/fixtures/m45_storage.json`) | 18 | OK |
| DS-2 | M4.5 코드가 쓴 기록 6개(난이도별 칸)·설정(소리·진동 끔) 그대로 | RecordsStore·GameSettings | 같은 테스트 | 9 | OK |
| DS-3 | 앱으로 열기: 처음 페이지 = 가장 최근 저장 + 6게임 × (예외 없음 · 05 시트 없음 · 같은 판 · 나와도 저장 남음) | HomePage·게임 페이지 6개 | 같은 테스트(화면) | 25 | OK |
| DS-4 | 손상된 엔진 상태 429가지(키 빠짐 · 값 8종 바꿈 · 목록 첫 칸 8종 · 목록 길이 ±1 · 첫 값 겹침 · 글자 길이 ±1 · 이상한 글자) × (죽지 않음 · 버리거나 받아들인 값이 다시 읽어도 같음) | 엔진 6개 fromJson | 같은 테스트(순수 Dart) — 게임별 받아들임 < 절반 확인 | 858 | OK |
| DS-5 | 화면 수준: 상태 키 31개마다 틀린 타입 × (예외 없음 · 새 게임 쪽(05 시트 또는 새 판) · 남은 저장은 없거나 읽힘) | 게임 페이지 6개 복원 | 같은 테스트(화면) | 93 | OK |
| DS-6 | 봉투 손상 13가지(v 2/'1', 다른 게임, 난이도 없음/모름, 시간 음수/소수, savedAt 글자, state 배열, 잘린 JSON, [], null, 빈 글자) × (홈 뜸 · 이어서 줄 없음 · 저장 지워짐 · 다른 게임 저장 그대로) | SaveStore.load·HomePage | 같은 테스트(화면) | 52 | OK |
| DS-7 | 저장 형식 코드가 처음 만든 단계 뒤로 바뀌지 않음(엔진 6 · 페이지 6 · save_store/records/settings/storage) | git log origin/main | `git log --format=%s -- <파일>` 16개: 엔진·페이지는 만든 단계 커밋 하나뿐(합치기 페이지 M4.5 변경은 주석 한 줄) → M1~M4 코드가 쓴 저장 = 고정 자료와 같은 형식 | 16 | OK |
| DS-8 | M5 diff가 저장 형식을 건드리지 않음 | lib 변경 7파일 | diff 읽기(색·블록 Focus·지뢰 시맨틱·오목 AI·l10n) | 7 | OK |
| OM-1 | 오목 쉬움: 흑 다섯 위협 무작위 판 1,000개 — 고른 칸이 빈칸 | chooseOmokMove | `m5_audit_omok_test`(판 훑기 기준, 엔진 코드 안 씀) | 1,000 | OK |
| OM-2 | 같은 1,000판 — nextBool true면 위협 칸 중 하나, false면 위협 칸 아님 | chooseOmokMove | 같은 테스트 | 1,000 | OK |
| OM-3 | 안 막는 판(450판 이상) — 위협 칸을 뺀 후보(체비셰프 2 이내)의 점수 순 위 3개 안 | chooseOmokMove | 같은 테스트(후보·위협 따로 구함) | 450 | OK |
| OM-4 | 전체 막기 비율 45~55% | chooseOmokMove | 같은 테스트 | 1 | OK |
| OM-5 | 코드 읽기: ① 내 다섯 먼저 · 위협 없을 때 무작위 호출 순서 같음 · rest 비면 막기 · min(3, 길이) | omok_ai.dart | 읽기 + 개발 테스트 `_easyBefore` | 4 | OK |
| KB-1 | 블록: 포커스 4곳(판·뒤로·규칙·멈춤) × 키 10개(←→↓↑ X Space Esc P Enter Tab) — 기대 동작 | BlocksPageState 바깥 Focus | `blocks_page_test` 'M5 검정: 포커스 × 키 매트릭스' 40개 | 40 | OK |
| KB-2 | 같은 40가지 — 게임 키가 버튼을 누르지 않음(시트·나가기 없음), Tab은 게임 동작 없음 | 같음 | 같은 매트릭스 | 40 | OK |
| KB-3 | 코드 읽기: Enter 처리 안 함 · 시트는 다른 route · 끝난 판 Esc/P 무시 · 키 반복 규칙 그대로 · canRequestFocus false/skipTraversal · 판 Focus onKeyEvent 뺌(두 번 처리 없음) | blocks_page.dart | 읽기 | 6 | OK |
| KB-4 | 개발 테스트 '규칙 버튼 포커스 + 화살표'의 `find.text('규칙')` 검사가 늘 참(규칙 시트에 그 글자가 없음) | test/blocks_page_test.dart | 읽기 + arb 확인 | 1 | FIXED |
| MS-1 | 지뢰 칸 4종(닫힘·깃발·열린 숫자·열린 빈칸) × 모드 2 × 동작 2 — 화면 읽기 동작 있음 ⟺ 실제로 판이 바뀜(열린 칸 탭은 계획대로 늘 있음) | MinesBoard 시맨틱 | `mines_page_test` 'M5 검정: 지뢰 칸 화면 읽기 동작 = 실제 결과' 16개 | 16 | OK |
| MS-2 | 같은 16가지 — 실제 동작(tapCell/longPressCell) 결과를 엔진 JSON으로 비교 | MinesPageState | 같은 매트릭스 | 16 | OK |
| MS-3 | 코드 읽기: 손가락 제스처는 판 RawGestureDetector 그대로 · 끝난 판 null · 힌트 글 모드별 | mines_board.dart | 읽기 | 3 | OK |
| AX-1 | 06(이긴 결과 + 최고 기록 알약) 라벨·44·대비 — 계획 B-15에 있는데 테스트 이름에만 '06'이 있고 실제로는 16만 봄 | test/m5_a11y_test.dart | 새 테스트 '06 이긴 결과' ko·en × 3 기준 | 6 | FIXED |
| AX-2 | `docs/accessibility.md` 확인 표에 06 넣음(테스트와 맞춤) | docs/accessibility.md | 읽기 | 1 | FIXED |
| AX-3 | 대비 다시 재기: sub 757575/6B6B6B · red · blue · ink × 흰/F5/F0/E6 | B-2 표·accessibility.md | 스크립트(WCAG 식) — 표 값 모두 같음 | 20 | OK |
| AX-4 | accessibility.md 줄마다 사실 확인(확인 표 8 · 대비 예외 3 · 터치 예외 6 · 그 밖 4 · 측정값 293/335/350 출처) | docs/accessibility.md | 테스트 이름·코드와 대조 | 22 | OK |
| IC-1 | 아이콘 31개(iOS 18 · Android 10 · 스토어 2 · 1024 원본 포함) × (픽셀 크기 · 색 형식 RGB/RGBA · 스크립트 다시 돌려 바이트 같음 · Figma 07 값) | tool/make_icons.py·PNG | Pillow로 열기, 스크립트 재실행 후 `git status` 깨끗, Figma 12:2 메타데이터(글자 상자 102.5,312.5 · 밑줄 819×26)와 FIGMA 값 같음 | 124 | OK |
| IC-2 | 적응형 앞면이 안전 영역(지름 264/432) 안 · Android 12 시작 화면 마스크(지름 288/432) 안 | ic_launcher_foreground | 알파 범위 (113,176)-(319,256), 가운데서 최대 110.5px | 2 | OK |
| IC-3 | ic_launcher.xml background·foreground·monochrome, colors.xml 흰색, 매니페스트 @mipmap/ic_launcher | res | 읽기 | 5 | OK |
| IO-1 | PrivacyInfo: 형식(plistlib) · Tracking false · Domains 빈 · Collected 빈 · UserDefaults CA92.1 · 다른 이유 API 안 씀 | ios/Runner/PrivacyInfo.xcprivacy | plistlib + lib grep | 7 | OK |
| IO-2 | pbxproj: BuildFile · FileReference · Runner 그룹 · Resources 단계 4곳 · 새 ID 두 개 유일(2/3번 나옴) · TARGETED_DEVICE_FAMILY = 1 세 곳 · 괄호 짝 | project.pbxproj | grep + `release_files_test` | 10 | OK |
| IO-3 | Info.plist: 표시 이름 GAME · 암호화 false · ~ipad 키 없음 · 세로만 | Info.plist | plistlib | 4 | OK |
| IO-4 | AppIcon Contents.json에 iPad 항목(76·83.5)이 남음 | Contents.json | 읽기 — iPhone 전용이라 안 쓰일 뿐 빌드 문제 없음 | 1 | NOTE |
| AN-1 | 권한: main 매니페스트 없음 · debug/profile INTERNET은 개발용 · 출시 합친 매니페스트 INTERNET 없음(CI) · shared_preferences·package_info_plus 매니페스트 권한 없음 | AndroidManifest | 읽기 + CI android 로그 | 5 | OK |
| AN-2 | 서명: key.properties 없음 → debug 키(CI 빌드 초록) · 있음 → release · .gitignore가 key.properties/*.jks/*.keystore 막음(git check-ignore) · 예시 파일에 실제 값 없음 | build.gradle.kts | 읽기 + check-ignore | 6 | OK |
| AN-3 | 서명 대체 경로의 거친 곳: 키 하나 빠지면 형 변환 오류로 빌드 멈춤 · storeFile 상대 경로는 android/app 기준 · FileInputStream 안 닫음(Flutter 문서 예시와 같음) | build.gradle.kts | 읽기 | 3 | NOTE |
| AN-4 | 시작 화면: values-night 삭제 → 밝은 테마만 · launch_background 흰색 · NormalTheme 밝은 바탕 | res | 읽기 | 3 | OK |
| CI-1 | 액션 6곳 × (SHA 40자 · 그 SHA = 주석 태그 · 같은 큰 버전의 최신 패치) | ci.yaml | `git ls-remote --tags` (gh api는 남의 저장소 막힘) | 18 | OK |
| CI-2 | permissions contents: read · concurrency · 단계 순서 그대로 | ci.yaml | 읽기 | 3 | OK |
| CI-3 | flutter-action 안에서 쓰는 actions/cache@v5는 태그(우리가 고정할 수 없음) · gradle/actions의 v4 태그는 지금 v4.4.4 뒤 커밋을 가리킴(우리는 v4.4.4로 고정, 문제 없음) | ci.yaml | CI 로그·ls-remote | 2 | NOTE |
| CI-4 | PR 머리 커밋 0763470의 check·android 초록, main(3476dcc) 초록 | GitHub check-runs | `gh api .../check-runs` | 4 | OK |
| SP-1 | 네트워크·분석·광고 없음: lib에 dart:io/HttpClient/Socket/url_launcher/firebase/analytics 없음 · 의존성 5개 허용 목록 안 | lib·pubspec | grep | 6 | OK |
| SP-2 | 비밀 값·개인 정보: key.properties/jks/keystore/p12/mobileprovision/.env 없음 · DEVELOPMENT_TEAM 없음 · 이메일 주소 없음(noreply 빼고) · README·docs에 사람 이름 없음 · privacy.md 연락처는 자리 글 | 저장소 전체 | git ls-files·git grep | 7 | OK |
| DC-1 | store.md 글자 수 9곳(이름 · ko/en 홍보 · 짧은 설명 · 키워드 · 부제) 한도 안 | docs/store.md | python3로 셈 — 문서의 수와 같음(키워드 한국어 59자) | 9 | OK |
| DC-2 | store.md 사실: 게임 6 × 2언어 설명이 앱과 같음(조각 9종 3~5칸, 메모·되돌리기, 깃발 모드, 한 장 뒤집기 탭 이동, 3단계) · 원칙 4 × 2 · 이름이 arb와 같음 · 카테고리/연령/가격/App Privacy/데이터 보안 | docs/store.md | arb·엔진과 대조 | 27 | OK |
| DC-3 | 상표 이름 없음(arb·store·privacy·README·lib·ios·android) · 'Make play easy' 들어감 | 저장소 | git grep(합치기 엔진 목표 상수와 keytool 2048비트만 — 화면 글 아님) | 3 | OK |
| DC-4 | privacy.md 9항목 × 2언어가 앱과 맞음(인터넷 권한 없음·백업·'기록 지우기'는 기록만·메뉴 이름 arb와 같음) | docs/privacy.md | arb·매니페스트·RecordsStore.clearAll 대조 | 18 | OK |
| DC-5 | privacy.md '다른 회사의 SDK 없음' — 앱은 Flutter 팀 플러그인 2개(shared_preferences·package_info_plus)를 쓰지만 데이터를 모으거나 보내지 않음 | docs/privacy.md | pubspec 대조 | 1 | NOTE |
| DC-6 | trademark-check.md 6게임 × (피한 이름 · 피한 모양 · 판단) + 앱 이름 · 글꼴 라이선스(LicenseRegistry) · 그림 직접 · 자동 검사 | docs/trademark-check.md | 코드와 대조 | 22 | OK |
| DC-7 | release.md 단계(iOS 7 · Android 7 · 실기기 9 · 공개 주소 3 · 성능 4 · 아이콘 1)와 저장소 사실(.gitignore 위치, ITSAppUses…, 파일 경로) 맞음 | docs/release.md | 읽기·대조 | 31 | OK |
| DC-8 | README: 게임 6줄 사실 · 폴더 구조 · 명령 · 링크 7개 파일 있음 | README.md | 읽기·ls | 10 | OK |
| GT-1 | 로컬 관문: gen-l10n diff 없음 · dart format · analyze · flutter test 전체 · 통합 테스트 9개(xvfb) | 전체 | 실행(아래 '실행') | 13 | OK |
| | **합** | | | **4,048** | |

## M5 계획 B-1 처리표 대조

| 항목 | 결정 | 확인한 것 |
|---|---|---|
| 보조 글자 대비 4.23 (M0-1865) | 고침 | GameColors.sub = 6B6B6B, 대비 다시 잼(AX-3) |
| 빨강 대비 3.57 (M0-1862) | 예외 | accessibility.md 대비 절에 이유 |
| 스도쿠 파랑 2.66 (M1-3045) | 예외 | accessibility.md, release.md 다음 버전 후보 |
| 데스크톱 Tab+Space (M2-3630) | 고침 | KB-1~3 매트릭스 40 |
| 오목 쉬움 실제 막기 약 80% (M4-2521~2524·3047) | 고침 | OM-1~4 기준 대조 1,000판 |
| 영어 홈 설명 두 줄 | 고침 | arb 3개 바뀜, home_tagline_test(Inter로 잼) 통과 |
| 지뢰 깃발 칸 '길게 누르기: 열기' (M3-3008) | 고침 | MS-1~2 매트릭스 16 |
| arb continueSemantics 설명 (L10N-8) | 고침 | 설명 'Screen reader label for the home START button…' 확인 |
| m45-audit SEC-5 'CI 안 돎' | 고침(글) | m45-audit 끝에 한 줄, main CI 초록 확인(CI-4) |
| 계획 글 15번 뒤 지연 누적 (M2-3601) | 고침(글) | 계획 본문 M2 줄 확인 |
| iOS PrivacyInfo (M0-2564) | 고침 | IO-1~2 |
| iPad 방향 (M0-2563) | 고침 | IO-2·IO-3 |
| 릴리스 서명 debug 키 (M0-2559) | 고침(자리) | AN-2·AN-3 |
| Actions 태그 고정 (M0-2585) | 고침 | CI-1 |
| 앱 아이콘·스플래시 | 고침 | IC-1~3·AN-4 |
| iOS 클릭 소리 (M0-1070) | 예외(문서) | release.md 실기기 목록·accessibility.md |
| 스도쿠 숫자판 폭 40 (M1-3044) | 예외 | accessibility.md 터치 표 |
| 지뢰 어려움 320 칸 19 (M3-3007) | 예외 | accessibility.md |
| 오목 320 칸 20.8 (M4-3052) | 예외 | accessibility.md |
| 솔리테어 낮은 화면 19장 (M4-3051) | 예외 | accessibility.md(293/335/350 잼) |
| 스도쿠 다 쓴 숫자 메모 막힘 · M1-3049 | 예외(그대로) | 코드 그대로 확인 |
| 256KB 넘는 키 (M0-0148·1065) | 예외 | 그대로 |
| 결과 카드 지연 중 종료 (M3-3002·M4-3049) | 예외 | 그대로 |
| 합치기 목표 카드 대기 중 나감 | 예외 | 그대로 |
| 오목 inactive 동안 둠 (M4-3048) | 예외 | 그대로 |
| 솔리테어 '더 둘 곳 없음' (M4-3050) | 범위 밖 | release.md 다음 버전 후보에 있음 |
| 화면 읽기 솔리테어 끌기 (M4-3053) | 예외 | accessibility.md |
| 홈 화살표·안드로이드 알림 (KB-11·A11Y-8) | 예외 | accessibility.md |
| Figma 04·06 '목록으로' (DS-6) | 오케스트레이터 | 앱은 '처음으로'(확인), Figma는 오케스트레이터 몫 |
| 그 밖의 NOTE | 예외(그대로) | 아래 '앞 단계 NOTE 다시 적기' |
| omokHintHard en/ko (M0-3266) | 이미 고쳐짐 | en 'The computer looks two moves ahead' / ko '두 수 앞을 봐요' 확인 |
| sub 색 Figma 반영 | 오케스트레이터 | Figma 쓰기 금지라 이 스레드는 확인만 하지 않음(NOTE) |
| 새 패키지 없음 (A-1) | 확인 | pubspec 의존성 5개 그대로 |
| iOS는 여기서 빌드 불가 (A-2) | 확인 | release.md 첫 Xcode 빌드 단계·Copy Bundle Resources 확인 글 |

## 앞 단계 NOTE 다시 적기 (M0~M4.5, 69개)

| ID | 단계 | 내용 | 처리 결과 (M5) |
|---|---|---|---|
| M0-0148 | M0 | SaveStore.save — 범위: 256KB 넘는 값 | 예외(B-1) 그대로 — 상태는 수 KB |
| M0-0326 | M0 | GameClock.start — 표시: 1초 알림과 초 경계 맞춤 | 그대로(값 정확) |
| M0-0804 | M0 | GameScaffoldState._onHide — 상태: 시계가 이미 멈춰 있을 때 숨김 | 의도된 동작 그대로 |
| M0-1065 | M0 | PrefsStorage.getString — 손상: 256KB 넘는 값 | 예외(B-1) 그대로 |
| M0-1066 | M0 | ToolButton — 접근성: 꺼진 토글의 toggled=false | M1에서 고침 — ToolButton에 toggled 매개변수 있음(확인) |
| M0-1067 | M0 | GameRecord.parse — 손상: last만 깨지고 버킷은 정상 | 그대로 |
| M0-1068 | M0 | RecordBucket.tryParse — 일관성: played < wins+losses+draws | 그대로 |
| M0-1069 | M0 | GameApp — 지역: 기기 언어 목록의 첫째만 봄 | 그대로(계획과 같음) |
| M0-1070 | M0 | GameFeedback.tap — 플랫폼: iOS SystemSoundType.click 무음 | 예외 — release.md 실기기 목록·accessibility.md |
| M0-1071 | M0 | PrefsStorage.setString — 개인정보: 릴리스 로그(debugPrint) | 그대로(값 안 남김) |
| M0-1359 | M0 | resultSolved — 코드에서 쓰임(죽은 키 아님) | 지금은 lib에서 쓰임(grep 1곳 이상) |
| M0-1367 | M0 | resultWon — 코드에서 쓰임(죽은 키 아님) | 지금은 쓰임 |
| M0-1375 | M0 | resultLost — 코드에서 쓰임(죽은 키 아님) | 지금은 쓰임 |
| M0-1383 | M0 | resultDraw — 코드에서 쓰임(죽은 키 아님) | 지금은 쓰임 |
| M0-1391 | M0 | resultGameOver — 코드에서 쓰임(죽은 키 아님) | 지금은 쓰임 |
| M0-1862 | M0 | 대비 red/FFFFFF — WCAG 대비 기록 지우기(큰 글자 아님) | 예외 — accessibility.md |
| M0-1865 | M0 | 대비 sub/F5F5F5 — WCAG 대비 아이콘 상자 옆 | 고침 — sub 6B6B6B (4.89) |
| M0-2559 | M0 | android — release 서명이 debug 키(템플릿) | 고침(자리) — key.properties 서명 |
| M0-2560 | M0 | android — Java 17 / AGP 9 빌드 | CI android 잡 초록으로 확인 |
| M0-2563 | M0 | ios — iPad 방향 모두(템플릿) | 고침 — iPhone 전용 |
| M0-2564 | M0 | ios — PrivacyInfo.xcprivacy | 고침 — PrivacyInfo 등록 |
| M0-2585 | M0 | ci — 액션을 태그로 고정(SHA 아님) | 고침 — SHA 고정 |
| M0-2586 | M0 | ci — PR CI 실행 결과 | 해결 — CI 다시 돎(초록) |
| M0-3266 | M0 | omokHintHard — en/ko 뜻 같음 | 고쳐짐(M4) 확인 |
| M1-3041 | M1 | 메모 켜짐 글자 "메모 켜짐"(Figma "메모 켜기") | 디자인 의도 그대로 |
| M1-3044 | M1 | 숫자판 버튼 폭 40 < 48(높이 56) | 예외 — accessibility.md |
| M1-3045 | M1 | blue #5CA2F0 / 흰 바탕 대비 약 2.7:1 | 예외 — accessibility.md |
| M1-3048 | M1 | 같은 숫자 다시 눌러 지울 때도 place() 피드백 | 그대로 |
| M1-3049 | M1 | 다 쓴 숫자 d가 들어간 틀린 칸은 d로 지울 수 없음(지우기 버튼으로 가능) | 그대로(B-1) |
| M2-3591 | M2 | _PiecePainter가 그릴 때마다 Paint 하나 만듦 | 그대로 |
| M2-3598 | M2 | 뒤로 저장 대기 중 Ticker는 돌지만 아무것도 안 함(계획 A-5) | 그대로 |
| M2-3599 | M2 | Navigator가 시트를 열면 누르던 손가락·끌기가 취소됨 | 그대로 |
| M2-3601 | M2 | 놓임 지연 15번 다 쓴 뒤 공중에서도 누적 유지(계획은 "공중이면 0") | 계획 글 고침 |
| M2-3602 | M2 | 위로 차기는 15번 뒤 막힘, 공중 위로 차기도 1번으로 셈 | 그대로 |
| M2-3603 | M2 | 점수 표(100/300/500/800 × 단계, 내리기 1·떨어뜨리기 2) | 그대로 |
| M2-3615 | M2 | Figma 11 둘째 미리보기 4칸 일자 → 우리 9종 조각 | 디자인 의도 그대로 |
| M2-3616 | M2 | Figma 11 "줄 18 · 단계 3" 예시 → 공식으로는 단계 2 | 그대로 |
| M2-3630 | M2 | 데스크톱: Tab으로 위 막대 버튼에 포커스를 두면 Space가 그 버튼을 누름 | 고침 — B-3, 매트릭스 40(KB-1) |
| M2-3645 | M2 | GitHub Actions 결제 문제로 CI 안 돎 | 해결 — CI 돎 |
| M3-3001 | M3 | 지뢰: 첫 열기로 바로 이기면(퍼짐이 판 전체) 시계가 돌지 않아 기록 00:00 | 그대로 |
| M3-3002 | M3 | 결과 카드 전(600/300ms) 앱 프로세스가 죽으면 그 판 기록은 남지 않음(저장은 이미 지움) | 예외 그대로 |
| M3-3003 | M3 | GameApp 전체가 dispose된 뒤 기록을 넣으면 RecordsStore.notifyListeners가 디버그 단언 | 그대로 |
| M3-3004 | M3 | 손으로 만든 저장에 131072 두 개가 붙어 있으면 합쳐도 131072(값 상한) | 그대로 |
| M3-3005 | M3 | 합치기 되돌리기 후 같은 수 → 새 타일 다시 뽑기 | 그대로 |
| M3-3006 | M3 | 첫 탭 전 꽂은 깃발은 나가면 사라짐 | 그대로 |
| M3-3007 | M3 | 지뢰 어려움 320 폭 칸 ≈19(<44) | 예외 — accessibility.md |
| M3-3008 | M3 | 깃발 모드에서 깃발 칸의 화면 읽기 '길게 누르기: 열기' 힌트는 실제로 아무것도 안 함 | 고침 — B-6, 매트릭스 16(MS-1) |
| M3-3009 | M3 | 데스크톱 마우스 오른쪽 클릭 깃발 없음 | 그대로(휴대폰 앱) |
| M3-3010 | M3 | GitHub Actions 결제 문제로 CI 안 돎 | 해결 — CI 돎 |
| M4-2521 | M4 | 쉬움 · 쉬움 · 상대 다섯 막기 · 초반 | 고침 — B-4, 1,000판 대조(OM) |
| M4-2522 | M4 | 쉬움 · 쉬움 · 상대 다섯 막기 · 중반 40~120 | 고침 — B-4 |
| M4-2523 | M4 | 쉬움 · 쉬움 · 상대 다섯 막기 · 막바지 | 고침 — B-4 |
| M4-2524 | M4 | 쉬움 · 쉬움 · 상대 다섯 막기 · 가장자리 근처 | 고침 — B-4 |
| M4-3046 | M4 | 끌기 중 다른 손가락으로 되돌리기·키보드 동작 | 그대로 |
| M4-3047 | M4 | 쉬움 컴퓨터의 실제 막기 비율 약 80%(계획 글 "막기 50%") | 고침 — B-4 |
| M4-3048 | M4 | inactive(숨김 없이 잠깐 가려짐) 동안 컴퓨터가 둘 수 있음 | 예외 그대로 |
| M4-3049 | M4 | 결과 카드 전(600ms) 앱 프로세스가 죽으면 그 판 기록은 없음 | 예외 그대로 |
| M4-3050 | M4 | 솔리테어 "더 옮길 카드 없음" 안내·짐 없음 | release.md 다음 버전 후보 |
| M4-3051 | M4 | 아주 낮은 화면(판 높이 < 약 300)에서 19장 열이 판 아래를 넘을 수 있음 | 예외 — accessibility.md(판 높이 잼) |
| M4-3052 | M4 | 오목 320 폭 두 번 눌러 두기, 칸 20.8 < 44 | 예외 — accessibility.md |
| M4-3053 | M4 | 화면 읽기로 끌기 대상 고르기 없음(탭 자동 이동만) | 예외 — accessibility.md |
| M4-3054 | M4 | GitHub Actions 결제 문제로 CI 안 돎 | 해결 — CI 돎 |
| KB-11 | M45 | 화살표 키는 설정 포커스에서도 넘김 | 예외 — accessibility.md |
| A11Y-8 | M45 | 알림 범위(안드로이드) | 예외 — accessibility.md |
| L10N-8 | M45 | arb 설명 "continue card" | 고침 — arb 설명 |
| TI-38 | M45 | 게임별 테스트의 "다시 띄우면 그 게임이 처음" 덤 확인 | 그대로(다른 테스트가 맡음) |
| TI-39 | M45 | 오목 부제 검사 바뀜 | 그대로 |
| DS-6 | M45 | 04·06 Figma 글 "목록으로" | 앱은 '처음으로', Figma는 오케스트레이터 몫 |
| SEC-5 | M45 | CI 안 돎 | 고침(글) — m45-audit 끝 한 줄 |
