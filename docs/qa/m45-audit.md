# M4.5 검정 기록 (검정 스레드)

2026-12-22. PR #6 `m45-home-pager` 검정. 대상: `git diff origin/main...m45-home-pager`(새 첫 화면 `HomePage`(가로로 넘기는 전체 화면 홈 + 가운데 START), `HomeMemory`(키 `home`), `HomeArt` 그림 6개, `AppScope.home`, `GameText` 새 글꼴, l10n 키 추가·삭제, 홈을 거치는 테스트 전부와 통합 테스트 다시 쓰기). Figma `01 홈 v2` 8:2 스크린샷·메모 8:225(`get_metadata`)를 읽기만 해서 대조했다(Figma 쓰기·AI 기능 쓰지 않음).

## 요약

- 점검한 관점: **3,928개** (OK 3,907, FIXED 14, NOTE 7, FAIL 0 — 아래 표 '건수' 합). FIXED 14건은 아래 문제 다섯 개(코드 4 + 글 1)의 여러 면이다.
- 묶음과 확인 방법(모두 실제로 돌림):
  - **처음 페이지 규칙 2,400** = 무작위 600가지 상황 × 검사 4(보이는 페이지 = 기준, 꺼진 게임 페이지 없음, 아무 게임도 저절로 안 열림, 예외 없음). 상황마다 6개 게임 저장을 없음/손상/올바름(savedAt 1~4라 동점이 자주 나옴)으로, 기억 `home`을 14가지(없음, 올바른 6개, `v:2`, 모르는 id `chess`, 숫자 page, `v` 없음, JSON 배열, JSON 아님, 숫자)로, 꺼진 게임을 없음/무작위 하나로 섞었다. 화면 코드와 따로 짠 **기준 함수**(`_oracle`: 켜진 게임 순서대로 올바른 저장 중 savedAt 최대(같으면 앞) → 켜진 게임 기억 → 첫 게임)와 600번 모두 같았다. (`test/m45_audit_matrix_test.dart`)
  - **START 매핑 216** = 게임 6 × 저장(없음/있음/손상) × (난이도 게임이고 저장이 없거나 손상이면 쉬움/보통/어려움/시트 닫기) = 36가지 × 검사 6(맞는 시작 방법: 이어 하기·`NewGame(null)`·`NewGame(고른 난이도)`·닫으면 아무것도 안 열림 / 빠르게 두 번 눌러도 화면·시트 하나 / 손상 저장은 지워짐 / 돌아오면 같은 페이지 / 문지기가 풀려 다시 누를 수 있음 / 기억 `home` = 누른 게임). (`test/m45_audit_matrix_test.dart`)
  - **크기·글자·언어 1,091** = 393×852·375×667·320×568 × 글자 1.0·1.3·2.0 × ko·en × 저장 있음/없음(36) × 6페이지 × 검사 5(넘침 없음, 이어서 줄 있음/없음, 점 화면 안, 설정 아이콘 화면 안, START 좌우 여백 24 안) + 작은 화면 단독 테스트 11 = 1,091. 개발 스레드의 `home_test` 매트릭스를 읽고, 고친 코드로 다시 돌렸다. 저장은 최악 값(시계 99:59:59, 점수 2,147,483,647).
  - **키보드·포커스 34**, **화면 읽기 26**, **l10n 34**, **옛 테스트 의도 대조 48**, **디자인 22**, **코드 읽기(생명주기·비동기·저장) 40**, **상표·보안·개인정보·빌드 17** — 아래 표. 같은 성격으로 묶은 줄은 "확인 방법"에 어떻게 봤는지 적었다.
- 새 시험 파일: `test/m45_audit_home_test.dart`(회귀 6개), `test/m45_audit_matrix_test.dart`(37개). `test/l10n_test.dart`에 1개 추가.
- 실행: `flutter gen-l10n` 후 diff 없음, `dart format`(0 changed), `flutter analyze`(No issues), `flutter test`(2,333개 전부 통과), Linux 통합 테스트 8개(`app_flow`·`blocks_flow`·`home_pager_flow`·`merge_flow`·`mines_flow`·`omok_flow`·`solitaire_flow`·`sudoku_flow`, xvfb) 통과.

### 찾아서 고친 문제 (FIXED)

1. **설정 아이콘에 키보드 포커스가 있을 때 Enter·Space를 누르면 설정이 아니라 게임이 열렸다.** 홈의 `Focus.onKeyEvent`가 포커스된 버튼보다 위에서(앱의 Shortcuts보다 먼저) Enter·Space를 받아 지금 페이지 START로 바꿔 버렸다.
   → Enter·Space는 홈 `Focus` 자신이 포커스일 때만 START로 쓴다(`node.hasPrimaryFocus`). 버튼에 포커스가 있으면 그 버튼이 눌린다.
   회귀: `m45_audit_home_test` "설정 아이콘에 포커스가 있을 때 Enter/Space → 설정이 열리고 게임은 안 열림"(고치기 전 실패 확인).
2. **Tab 포커스가 옆 페이지의 안 보이는 START로 갔다.** `allowImplicitScrolling`으로 미리 만든 옆 페이지 START가 포커스 순서에 들어 있어, 블록 페이지에서 Tab 두 번이면 화면에 없는 스도쿠 START에 포커스가 가고 Enter를 누르면 안 보이는 게임이 열렸다.
   → 지금 페이지가 아닌 페이지는 `ExcludeFocus`로 감싼다. 화면 읽기는 포커스가 아니라 시맨틱을 쓰므로 옆 페이지로 넘어가기는 그대로(a11y 테스트 통과).
   회귀: "Tab은 지금 페이지의 START에만 간다"(가운데 지뢰 페이지에서 Tab 12번, 고치기 전 실패 확인).
3. **START에 포커스가 있을 때 → / ←로 넘기면 포커스가 설정 아이콘으로 튀었다**(2를 고치면서 드러난 것; 그 상태에서 Enter = 설정 열기). 
   → START마다 `FocusNode`를 두고, 넘기기 전 START에 포커스가 있었으면 다음 프레임에 새 페이지 START로 옮긴다. 
   회귀: "START에 포커스가 있을 때 → 로 넘기면 포커스가 새 페이지 START로, Enter로 그 게임", "게임에서 돌아온 뒤에도 → 키와 Enter가 된다".
4. **기록이 없는 페이지의 빈 요약 자리(`' '`)가 화면 읽기에 빈 칸 노드로 잡혔다**(VoiceOver/TalkBack이 아무 말 없는 칸에 멈춤).
   → 요약이 비면 그 자리를 `ExcludeSemantics`로 뺀다(높이는 그대로 남아 START 위치 같음).
   회귀: "기록이 없을 때 빈 요약 자리는 화면 읽기에 빈 칸으로 잡히지 않는다"(고치기 전 실패 확인).
5. (글 고침, 요청 사항) **"목록으로 / Back to list"가 이제 틀린 말이다** — 홈이 더 이상 목록이 아니다. 멈춤 시트(04)·결과 카드(06)의 아래 버튼 글을 **"처음으로" / "Home"**으로 바꿨다. 키 이름도 `backToList` → `backToHome`, `PauseAction.backToList` → `PauseAction.backToHome`, 주석의 '목록으로'도 함께. 테스트 32곳의 `find.text('목록으로')`를 '처음으로'로. 숫자 합치기의 "여기서 끝내기"(`homeLabel`)는 그대로.
   회귀: `l10n_test` "M4.5 검정: 홈은 더 이상 목록이 아니라서 '목록으로' 글이 없다(처음으로 / Home)".

- 그 밖에는 없음. 처음 페이지 규칙은 600가지 모두 기준과 같았고(손상된 `home`·손상 저장·꺼진 게임 저장·동점 포함), START는 36가지 모두 맞게 이어졌다.
- 의심했다가 아님을 확인한 것: "게임에서 돌아오면 저장 시각이 바뀌어 페이지가 튐" — 컨트롤러를 처음 한 번만 만듦(테스트). "05 시트가 열린 채 넘기기" — 모달 장벽이 막음, 키보드도 `ModalRoute.isCurrent`가 막음. "320×568 글자 2배에서 세로로 끌면 페이지가 넘어감" — 축이 달라 안 넘어감(테스트). "손상 저장을 `load`가 지울 때 그리는 중 알림" — 알림 없이 지움(기존 설계). "`latest`가 꺼진 게임 저장을 봄" — 켜진 id만 넘김(매트릭스).

### 남긴 메모 (NOTE)

- 04·06 Figma 화면(M0 이전 그림)의 버튼 글은 아직 "목록으로"다. 앱 글은 "처음으로"로 바꿨으니, 나중에 Figma를 고칠 일이 있으면 같이(검정 스레드는 Figma 쓰기 금지).
- 화살표 키는 포커스가 설정 아이콘에 있어도 페이지를 넘긴다(방향 포커스 이동 대신). 홈에 포커스 갈 곳이 둘뿐이라 문제 없음.
- 넘긴 뒤 알림은 `accessibleNavigation`일 때만: iOS VoiceOver는 이 값이 켜지지만, 일부 안드로이드 화면 읽기에서는 꺼져 있을 수 있음 → 그때는 페이지 라벨(포커스 이동 시 읽힘)로 충분.
- 홈을 거치는 게임별 테스트는 이제 `tapHomeResume`이 `jumpToPage`로 옮겨 가서 누른다. 옛 '이어 하기 카드' 탭이 덤으로 확인하던 "앱을 다시 띄우면 그 게임이 처음에 보임"은 `home_test` '처음 페이지' 묶음 + 이 매트릭스 + `home_pager_flow_test` + 각 통합 테스트가 맡는다(게임별 위젯 테스트에서는 빠짐 — 뜻은 다른 곳에서 확인되므로 NOTE).
- 오목 페이지 테스트 한 곳이 옛 카드 부제 `'오목 · 쉬움'` 대신 `'이어서 해요 · 쉬움 · '` + `home-resume-omok` 키로 바뀜 — 게임 이름은 키로 확인되니 같은 뜻.
- 그림 6개는 위젯 테스트(Ahem 글꼴)라 픽셀 대조 대신 좌표·크기 값을 계획 B-6·Figma 메타데이터와 코드에서 대조, 스도쿠 8:2 스크린샷과 배치를 눈으로 비교.
- `continueSemantics`의 arb 설명이 아직 "continue card"(번역에는 안 보임).
- CI(GitHub Actions)는 결제 문제로 안 돎 → 로컬 관문으로 대신.
- (M5에서 바로잡음) GitHub 결제가 풀려 CI가 다시 돈다 — M4.5 머지 후 main의 check·android 초록.

## 표

결과: OK / FIXED / NOTE. "건수"는 그 줄이 묶은 관점 수.

| ID | 관점 | 대상 | 확인 방법 | 건수 | 결과 |
|---|---|---|---|---|---|
| FP-1 | 처음 페이지 = 기준(600가지) | `_initialPage` | 매트릭스 | 600 | OK |
| FP-2 | 꺼진 게임 페이지 없음(600) | `PageView` | 매트릭스 | 600 | OK |
| FP-3 | 홈만 띄웠는데 게임이 열리지 않음(600) | `HomePage` | 매트릭스 | 600 | OK |
| FP-4 | 예외 없음(600) | 전체 | 매트릭스 | 600 | OK |
| ST-1 | 시작 방법(36) | `startGame` | 매트릭스 | 36 | OK |
| ST-2 | 두 번 눌러도 하나(36) | `_starting` | 매트릭스 | 36 | OK |
| ST-3 | 손상 저장 지움·없음 영향(36) | `SaveStore.load` | 매트릭스 | 36 | OK |
| ST-4 | 돌아오면 같은 페이지(36) | `PageController` | 매트릭스 | 36 | OK |
| ST-5 | 문지기 풀림(36) | `_start` finally | 매트릭스 | 36 | OK |
| ST-6 | 기억 = 누른 게임(36) | `setLastViewed` | 매트릭스 | 36 | OK |
| LY-1 | 넘침 없음 36구성 × 6페이지 | `_GamePage` | `home_test` 매트릭스 | 216 | OK |
| LY-2 | 이어서 줄 있음/없음 | 〃 | 〃 | 216 | OK |
| LY-3 | 점 화면 안 | `_PageDots` | 〃 | 216 | OK |
| LY-4 | 설정 아이콘 화면 안 | `_TopBar` | 〃 | 216 | OK |
| LY-5 | START 여백 24 안 | `_StartButton` | 〃 | 216 | OK |
| LY-6 | 320×568×2.0 START 스크롤해 누름 | 세로 스크롤 | 테스트 | 1 | OK |
| LY-7 | 세로 끌기 ≠ 넘기기, 가로는 넘김 | 축 분리 | 테스트 | 3 | OK |
| LY-8 | 요약 비어도 START 높이 같음 | Spacer | 테스트 | 1 | OK |
| LY-9 | Figma 위치 ±4(로고·그림·이름·START·점) | 393×852 | 테스트 | 5 | OK |
| LY-10 | 아주 큰 요약 말줄임 | 요약 | 테스트 | 1 | OK |
| KB-1 | 설정 포커스 + Enter/Space | `_onKey` | 회귀 테스트 | 2 | FIXED |
| KB-2 | Tab이 옆 페이지 START로 | `ExcludeFocus` | 회귀 테스트 | 2 | FIXED |
| KB-3 | 포커스 START + →/← 후 포커스 | `_startFocus` | 회귀 테스트 | 2 | FIXED |
| KB-4 | → / ← 넘김, 끝에서 무시(첫·끝 × 방향) | `_goTo` | 테스트 | 4 | OK |
| KB-5 | Enter = START, 탭과 겹쳐도 하나 | `_onKey` | 테스트 | 2 | OK |
| KB-6 | NumpadEnter·Space(홈 포커스) | `_onKey` | 코드 읽기 | 2 | OK |
| KB-7 | 키 올림(KeyUp) 무시, 반복은 화살표만 | `_onKey` | 코드 읽기 | 3 | OK |
| KB-8 | 시트·설정·게임 화면 위에서 키 무시 | `isCurrent` | 코드 읽기 + 탐색 테스트 | 3 | OK |
| KB-9 | 게임·설정에서 돌아온 뒤 키 동작 | 포커스 복원 | 회귀 테스트 + 탐색 | 2 | OK |
| KB-10 | 애니메이션 끄기면 `jumpToPage` | `_goTo` | 코드 읽기 | 1 | OK |
| KB-11 | 화살표 키는 설정 포커스에서도 넘김 | `_onKey` | 탐색 | 1 | NOTE |
| KB-12 | 마우스·트랙패드·스타일러스 끌기 | `ScrollConfiguration` | 코드 읽기 | 4 | OK |
| KB-13 | 컨트롤러 `hasClients` 없을 때 | `_goTo` | 코드 읽기 | 1 | OK |
| KB-14 | 범위 밖 페이지 무시 | `_goTo`, `_onPageChanged` | 코드 읽기 | 2 | OK |
| KB-15 | 포커스 노드 정리 | `dispose` | 코드 읽기 | 2 | OK |
| KB-16 | 게임 0개에서 키 무시 | `_onKey` | 코드 읽기 | 1 | OK |
| A11Y-1 | 빈 요약 빈 노드 | 요약 | 회귀 테스트 | 2 | FIXED |
| A11Y-2 | START 라벨(저장 없음/있음) | `_StartButton` | a11y 테스트 | 2 | OK |
| A11Y-3 | 글자 START만 읽히지 않음 | excludeSemantics | a11y 테스트 | 1 | OK |
| A11Y-4 | 시맨틱 onTap으로 열림(저장 있음·없음) | 〃 | a11y 테스트 | 2 | OK |
| A11Y-5 | 페이지 라벨 "6개 중 n번째" | `_GamePage` | a11y 테스트 | 6 | OK |
| A11Y-6 | 다음/이전 동작, 첫 페이지 이전 없음, 끝 다음 없음 | 〃 | a11y 테스트 + 코드 | 3 | OK |
| A11Y-7 | 알림: 켜짐 하나, 꺼짐 없음 | `sendAnnouncement` | a11y 테스트 | 2 | OK |
| A11Y-8 | 알림 범위(안드로이드) | 〃 | 코드 읽기 | 1 | NOTE |
| A11Y-9 | 이름 header, 그림·점 시맨틱 없음 | 〃 | a11y·art 테스트 | 3 | OK |
| A11Y-10 | 터치 영역 START ≥ 48, 설정 48 | 〃 | a11y 테스트 | 2 | OK |
| A11Y-11 | ExcludeFocus가 시맨틱 넘기기를 막지 않음 | 〃 | a11y 테스트 재실행 | 2 | OK |
| L10N-1 | "목록으로/Back to list" → "처음으로/Home" | arb, 04, 06 | l10n 테스트 + 32곳 | 6 | FIXED |
| L10N-2 | 키 이름 `backToHome`·enum 맞춤 | 코드 | analyze | 2 | OK |
| L10N-3 | 새 키 6개 en/ko·플레이스홀더 int | arb | l10n 테스트 | 12 | OK |
| L10N-4 | 지운 키 3개 쓰는 곳 없음 | lib·test | grep + analyze | 3 | OK |
| L10N-5 | gen-l10n diff 없음 | 생성 파일 | 실행 | 1 | OK |
| L10N-6 | en 이어서 줄 "Continue · Normal · 12:34 · …" | 〃 | 테스트 | 2 | OK |
| L10N-7 | 홈 START 라벨 "스도쿠 시작"/"Start Sudoku" | 〃 | 테스트 | 2 | OK |
| L10N-8 | arb 설명 "continue card" | arb | 읽기 | 1 | NOTE |
| L10N-9 | 숫자 합치기 "여기서 끝내기" 유지 | `homeLabel` | 테스트 | 1 | OK |
| L10N-10 | "목록으로" 남은 곳 없음(엔진 주석의 "정수 목록으로"는 다른 뜻) | 전체 | grep | 4 | OK |
| TI-1~36 | 옛 홈 테스트 16개 · a11y 4개 · l10n 2개의 뜻이 새 테스트에 있음 | 테스트 | 옛/새 이름·본문 대조 | 22 | OK |
| TI-37 | `continue-card`·`game-<id>`·'이어 하기' 약 70곳이 도우미로 바뀜, 지운 테스트 없음 | 13+7 파일 | diff 읽기 | 20 | OK |
| TI-38 | 게임별 테스트의 "다시 띄우면 그 게임이 처음" 덤 확인 | 도우미 | 읽기 | 1 | NOTE |
| TI-39 | 오목 부제 검사 바뀜 | omok 테스트 | 읽기 | 1 | NOTE |
| TI-40 | 통합 테스트 8개 | integration | xvfb 실행 | 4 | OK |
| DS-1 | 393×852 위치 ±4 | 화면 | 테스트 | 5 | OK |
| DS-2 | 점 18×6/6×6, 간격 8, 250ms easeOutCubic | `_PageDots` | 코드 + 테스트 | 4 | OK |
| DS-3 | START 200×60 모서리 30 먹색, 글자 흰색 | `_StartButton` | 코드 + 테스트 | 3 | OK |
| DS-4 | 그림 6개 좌표·색 = 계획 B-6 | `home_art.dart` | 코드 대조 + 8:2 스크린샷 | 6 | OK |
| DS-5 | 메모 8:225 문장 6개(새 판은 게임 안 04, 마지막 게임부터) | 동작 | 테스트 | 3 | OK |
| DS-6 | 04·06 Figma 글 "목록으로" | Figma | 읽기 | 1 | NOTE |
| CR-1 | `_initialPage` 한 번(didChangeDependencies) | 상태 | 코드 + 테스트 | 2 | OK |
| CR-2 | `_start`의 `mounted` 확인, 시트 뒤 `context.mounted` | 비동기 | 코드 읽기 | 3 | OK |
| CR-3 | 넘기는 중 `setLastViewed` 여러 번 → 같은 값이면 안 씀 | HomeMemory | 테스트 | 2 | OK |
| CR-4 | `home` 쓰기 실패 삼킴 | GameStorage | 코드 읽기 | 1 | OK |
| CR-5 | `clearAll`이 `home` 안 건드림 | Records | 테스트 | 1 | OK |
| CR-6 | `AppScope.updateShouldNotify`에 home | scope | 코드 읽기 | 1 | OK |
| CR-7 | 페이지별 `ListenableBuilder`로 줄·요약 갱신, 결과로 지워지면 사라짐 | `_GamePage` | 테스트 | 4 | OK |
| CR-8 | 게임 0개: 막대 + 안내, 점·PageView 없음 / 1개: 점 없음 | 경계 | 테스트 | 3 | OK |
| CR-9 | 손상 `home` 7형태 + 모르는 id | HomeMemory | 테스트 + 매트릭스 | 8 | OK |
| CR-10 | 동점 savedAt(목록 앞 게임) | latest | 매트릭스 | 1 | OK |
| CR-11 | 끝 넘기기 무한 아님 | PageView | 테스트 | 2 | OK |
| CR-12 | 넘기기 후 점·`_page` | 상태 | 테스트 | 2 | OK |
| CR-13 | 넘긴 뒤 포커스 옮김이 dispose 뒤 안 불림 | post-frame `mounted` | 코드 읽기 | 1 | OK |
| CR-14 | 시트 열린 채 넘기기 불가 | 모달 | 코드 읽기 | 2 | OK |
| CR-15 | 생명주기(숨김·돌아옴) 홈엔 시계 없음 | 홈 | 코드 읽기 | 2 | OK |
| CR-16 | 이어서 줄 = 이름 없음·난이도(있을 때)·시계·진행(알 때) | 줄 | 테스트 | 4 | OK |
| CR-17 | 진행 모름이면 진행 없이 | 줄 | 테스트 | 1 | OK |
| SEC-1 | 상표 이름·'2048' 글자·노랑 계열 없음 | lib·arb·그림 | source_rules + grep | 6 | OK |
| SEC-2 | 그림에 이미지 자산·네트워크 없음 | home_art | source_rules | 3 | OK |
| SEC-3 | 새 저장 키 `home`엔 게임 이름만(개인정보 없음) | 저장 | 코드 읽기 | 2 | OK |
| SEC-4 | 새 권한·패키지 없음 | pubspec | diff | 2 | OK |
| SEC-5 | CI 안 돎 | GitHub | — | 1 | NOTE |
| SEC-6 | Figma AI·쓰기 안 씀 | 검정 | — | 3 | OK |
