# 스토어 글 (App Store · Google Play)

> (제안) 표시는 사용자가 등록할 때 확정한다. 글자 수는 `python3`로 센 값(공백 포함).
> 다른 게임의 상표 이름은 넣지 않는다(`docs/trademark-check.md`, 자동 검사 `test/source_rules_test.dart`).

## 공통

| 항목 | 값 |
|---|---|
| 앱 이름(기기 홈 화면) | `GAME` |
| 스토어 이름 (확정, 2026-12-23) | `GAME: Make it easy` (18자, en/ko 같음 — iOS·Play 한도 30). DAY의 'DAY: Make it easy'와 같은 형식 |
| 기본 언어 | 영어(미국), 한국어 추가 (MIE 앱 공통) |
| 번들 ID / 패키지 이름 | `app.mie.game` |
| 카테고리 | iOS: 게임 › 퍼즐 (보조: 보드) / Play: 게임 › 퍼즐 |
| 연령 등급 | iOS 4+ / Play 전체 이용가 (예상). 설문에서 도박·구매·채팅은 '없음'. 비행기 슈팅이 있으므로 폭력 문항은 '없음'으로 넘기지 말고 사실대로 답한다: 도형으로 그린 비행기를 쏘아 맞히는 놀이이고, 사람·피·다침은 나오지 않는다. 답에 따라 등급이 한 단계 올라갈 수 있다 |
| 가격 | 무료, 앱 내 구매 없음, 광고 없음 |
| App Privacy (iOS) | "데이터를 수집하지 않음 / Data Not Collected" |
| 데이터 보안 (Play) | 수집하는 데이터 없음, 공유하는 데이터 없음, 전송 중 암호화 해당 없음(네트워크 안 씀), 데이터 삭제 요청: 앱 삭제로 모두 지워짐 |
| 개인정보 처리방침 URL | `docs/privacy.md`를 공개한 주소(`docs/release.md` 4단계) |
| 지원 URL | (사용자가 정함) 처리방침과 같은 공개 저장소의 페이지 |

> 맨 앞에 나오는 게임(2026-12-23 사용자 결정으로 마지막에서 맨 앞으로 옮김)의 이름은 지금 'Unknown'인데 바뀔 수 있어 스토어 글에는 이름 없이 '첫 게임'으로만 적었다.

## 한국어

**부제 (iOS, 30자 한도)**: `Make play easy` (14자 — MIE 브랜드 문구라 두 언어 모두 영어 그대로)

**홍보 문구 (iOS, 170자 한도)** — 99자:

> 문을 지날 때마다 고전 게임들이 새로워지는 첫 게임 하나, 그리고 그대로 즐기는 고전 게임 7개. 광고도 가입도 없고, 인터넷 없이 바로 시작해요. 기록은 내 휴대폰에만 남아요.

**짧은 설명 (Play, 80자 한도)** — 37자:

> 광고·가입 없이 바로 하는 고전 게임 7개. 기록은 내 휴대폰에만.

**설명 (iOS·Play 공통, 4000자 한도)**:

> GAME은 오래 사랑받은 게임 7개를 조용하고 깔끔한 화면에 모았어요.
> 옆으로 넘겨 게임을 고르고, 가운데 START를 누르면 바로 시작해요. 하던 판은 저절로 저장돼서 언제든 이어서 할 수 있어요.
>
> • 첫 게임 — 문을 지날 때마다 아래의 게임들이 새로운 모습으로 나타나요.
> • 스도쿠 — 숫자 1~9로 칸을 채워요. 쉬움·보통·어려움, 메모와 되돌리기.
> • 블록 내리기 — 떨어지는 블록으로 줄을 채워요. 3~5칸짜리 조각 9가지.
> • 지뢰 찾기 — 숫자를 보고 지뢰를 피해요. 깃발 모드로 정확하게.
> • 숫자 합치기 — 같은 숫자를 밀어서 합쳐요. 목표 숫자에 도전하세요.
> • 솔리테어 — 카드를 무늬별로 모아요. 탭 한 번으로 알맞은 자리로.
> • 오목 — 컴퓨터와 다섯 줄 만들기. 세 단계 실력.
> • 비행기 슈팅 — 총알을 피하며 비행기를 맞혀요. 밀어서 움직이면 돼요.
>
> 이렇게 만들었어요
> • 광고 없음, 가입 없음, 앱 내 구매 없음
> • 데이터를 모으지 않아요. 기록과 설정은 내 휴대폰에만 남아요
> • 인터넷 없이 동작해요(비행기 모드에서도)
> • 큰 글자·화면 읽기(VoiceOver/TalkBack)를 지원해요
>
> Make play easy — MIE

**키워드 (iOS, 100자 한도, 쉼표 구분·공백 없음)** — 59자:

`스도쿠,블록,퍼즐,지뢰찾기,숫자,합치기,솔리테어,카드,오목,보드게임,고전게임,광고없음,오프라인,두뇌,MIE`

## English

**Subtitle (iOS, 30 max)**: `Make play easy` (14)

**Promotional text (iOS, 170 max)** — 155:

> One game that turns the classics into something new, plus seven classics to play as they are. No ads, no sign-up. Play offline; records stay on your phone.

**Short description (Play, 80 max)** — 68:

> Seven classic games. No ads, no sign-up. Records stay on your phone.

**Description (iOS & Play, 4000 max)**:

> GAME brings seven well-loved games together on one calm, clean screen.
> Swipe to pick a game and tap START in the middle to play. Your game saves itself, so you can pick it up any time.
>
> • The first game — Go through each door and the classics below come back in a new form.
> • Sudoku — Fill the grid with 1 to 9. Easy, Normal and Hard, with notes and undo.
> • Block Drop — Fill rows with falling blocks. Nine pieces of three to five cells.
> • Mines — Read numbers, dodge mines. Flag mode for precise taps.
> • Number Merge — Slide and merge numbers and reach the target.
> • Solitaire — Sort the cards by suit. One tap sends a card where it fits.
> • Omok — Five in a row vs. computer, at three levels.
> • Plane Shooter — Dodge shots and hit planes. Just slide to fly.
>
> How it's made
> • No ads, no sign-up, no in-app purchases
> • No data collected. Records and settings stay on your phone
> • Works without the internet (even in airplane mode)
> • Supports large text and screen readers (VoiceOver/TalkBack)
>
> Make play easy — MIE

**Keywords (iOS, 100 max, comma-separated, no spaces)** — 96:

`sudoku,blocks,puzzle,mines,numbers,merge,solitaire,cards,omok,gomoku,board,classic,offline,brain`

## 스크린샷 규격 메모

- iPhone: 앱스토어에 올리는 1206×2622(6.3형) 그림은 `store/screenshots/ko`, `store/screenshots/en`에 10장씩 있다(실제 앱 화면을 그대로 그린 것). DAY를 올릴 때는 1206×2622가 통과했고 1320×2868(6.9형)은 거절됐다. iPhone 전용 앱이라 iPad 스크린샷은 필요 없다. 화면이 바뀌면 다시 만든다.
- Play 휴대폰: 최소 2장, 16:9 또는 9:16, 한 변 320~3840px(예: 1080×1920 또는 1080×2400).
- Play 대표 그림 1024×500: `store/feature-graphic.png`. Play 아이콘 512×512: `store/icon-512.png` (`python3 tool/make_icons.py`로 다시 만듦).
- 권장 장면(6~8장): 홈(첫 게임 페이지), 첫 게임, 스도쿠, 블록 내리기, 지뢰 찾기, 숫자 합치기, 솔리테어, 오목, 비행기 슈팅, 기록과 설정. 화면에 실제 개인정보가 보이지 않게.
