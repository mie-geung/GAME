# GAME

**Make play easy** — MIE가 만든 고전 게임 모음 앱.
광고 없음 · 가입 없음 · 데이터 수집 없음 · 인터넷 없이 동작. 기록과 설정은 휴대폰 안에만 남는다.

## 게임 8개

| 게임 | 한 줄 |
|---|---|
| Unknown (홈의 첫 게임) | 문을 지날 때마다 고전 게임들이 새로운 놀이가 돼요. 일곱 문과 마지막 판, 다섯 바퀴 |
| 스도쿠 (Sudoku) | 숫자 1~9로 칸을 채워요. 쉬움·보통·어려움, 메모·되돌리기 |
| 블록 내리기 (Block Drop) | 떨어지는 블록으로 줄을 채워요. 9×16 판, 3~5칸 조각 9종 |
| 지뢰 찾기 (Mines) | 숫자를 보고 지뢰를 피해요. 열기/깃발 모드 |
| 숫자 합치기 (Number Merge) | 같은 숫자를 밀어서 합쳐요. 목표 숫자 도전 |
| 솔리테어 (Solitaire) | 클론다이크, 한 장 뒤집기. 탭 자동 이동 |
| 오목 (Omok) | 컴퓨터와 다섯 줄 만들기. 세 단계 실력 |
| 비행기 슈팅 (Plane Shooter) | 총알을 피하며 비행기를 맞혀요. 밀어서 움직이고 총알은 저절로, 폭탄, 단계마다 대장 |

## 화면 원칙

- 첫 화면: 게임 하나가 화면 가득, 옆으로 밀면 다음 게임, 가운데 **START**. 하던 판이 있으면 START 아래 "이어서 해요" 한 줄.
- 흰 바탕, 먹색 글자, 회색 단계. 빨강은 틀림·깃발·오목 마지막 수·적 총알·마지막 게임의 위험·기록 지우기에만.
- 하던 판은 저절로 저장. 앱을 다시 열면 가장 최근에 한 게임부터.
- 디자인: Figma `GAME` 파일, 페이지 `G0 디자인` — https://www.figma.com/design/wBVDfO5SCn7n6MHzjtJ0Wr

## 폴더

```
lib/
  main.dart              앱 시작(저장소 열기 → GameApp)
  src/app.dart           테마·언어·홈
  src/core/              저장(SaveStore)·기록(Records)·설정·시계·피드백
  src/screens/           홈(넘기는 페이지)·홈 그림·기록과 설정
  src/widgets/           게임 화면 틀·시트(규칙·멈춤·난이도)·결과 카드·버튼
  src/games/<게임>/      *_engine.dart(규칙, 순수 Dart) + 화면
  src/l10n/              영어(원본)·한국어 글
  src/theme/             색(GameColors)·글자(GameText)
test/                    단위·위젯 테스트
integration_test/        Linux 데스크톱으로 띄우는 통합 테스트
tool/make_icons.py       앱·스토어 아이콘 만들기
store/                   스토어용 그림(앱에는 안 들어감)
docs/                    계획·점검 기록·출시 문서
```

## 개발 준비

- Flutter 3.50.3 (stable). 새 패키지는 꼭 필요할 때만.
- `package:flutter/material.dart` 대신 `package:material_ui/material_ui.dart`를 쓴다.

```sh
flutter pub get
flutter run              # 연결된 기기
flutter run -d linux     # Linux 데스크톱(개발·테스트용)
```

## 검사 (PR마다 CI도 같은 것을 돌린다)

```sh
flutter gen-l10n && git diff --exit-code -- lib/src/l10n
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
for f in integration_test/*_test.dart; do xvfb-run -a flutter test "$f" -d linux; done
```

## 아이콘 다시 만들기

```sh
python3 tool/make_icons.py   # Python 3 + Pillow
```

Figma `07 앱 아이콘`과 같은 모양(흰 바탕 + GAME + 밑줄)을 iOS·Android·스토어 크기로 만든다. 만든 PNG는 커밋한다.

## 문서

- [구현 계획](docs/IMPLEMENTATION_PLAN.md) · [점검 기록](docs/qa/)
- [출시 순서(사용자 할 일)](docs/release.md) · [스토어 글](docs/store.md) · [개인정보 처리방침](docs/privacy.md)
- [상표 점검](docs/trademark-check.md) · [접근성](docs/accessibility.md)
