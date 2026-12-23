# 출시 순서 (사용자가 직접 할 일)

코드·아이콘·문서·자동 검사는 저장소에 다 들어 있다. 아래는 **계정·비밀 값·실기기·공개 주소처럼 사용자만 할 수 있는 일**을 순서대로 적은 것이다.
(제안) 표시는 사용자가 정한다.

## 0. 시작 전 확인

- [ ] `main`의 CI(check·android)가 초록.
- [ ] 버전: `pubspec.yaml`의 `version: 1.0.0+2`. 앞(1.0.0)은 사용자에게 보이는 버전, 뒤(+1)는 빌드 번호. **스토어에 올릴 때마다 뒤 숫자를 1씩 올린다**(같은 번호는 다시 올릴 수 없다). 기능이 바뀌면 앞 숫자도 올린다(예: `1.0.1+2`).
- [x] 스토어 이름: `GAME: Make it easy` (사용자 확정, 2026-12-23) — `docs/store.md`. 기기 홈 화면 이름은 `GAME` 그대로.

## 1. iPhone (App Store)

1. **Apple Developer Program**: DAY를 올린 개인 계정을 그대로 쓴다(앱마다 새로 가입하지 않음). 서명 팀은 프로젝트에 넣어 두었다.
2. **App Store Connect → 앱 → 새로운 앱**: 플랫폼 iOS, 이름(위 스토어 이름), 기본 언어 영어(미국), 번들 ID `app.mie.game`(Certificates, Identifiers & Profiles에서 먼저 등록), SKU 아무 값(예: `game-ios`).
3. **Mac에서 첫 빌드** (이 저장소의 CI는 iOS를 빌드하지 않는다 — macOS 러너를 쓰지 않음):
   ```sh
   flutter pub get
   open ios/Runner.xcworkspace
   ```
   - Xcode → Runner 타깃 → Signing & Capabilities → Team이 DAY와 같은 팀인지, "Automatically manage signing"이 켜져 있는지 확인.
   - Runner 타깃 → Build Phases → **Copy Bundle Resources**에 `PrivacyInfo.xcprivacy`가 있는지 확인(저장소에서 손으로 등록했으므로 한 번 눈으로 확인).
   - General → Supported Destinations가 **iPhone만**인지 확인(iPad에서는 iPhone 호환 모드로 돈다).
   - 실기기를 연결해 한 번 실행(아래 '실기기 확인').
4. **올리기**:
   ```sh
   flutter build ipa --release
   ```
   만들어진 `build/ios/ipa/*.ipa`를 Transporter 앱이나 Xcode Organizer로 올린다.
5. **TestFlight**로 내 기기에서 한 번 더 확인.
6. **앱 정보 채우기**: `docs/store.md`의 부제·홍보 문구·설명·키워드(en/ko), 카테고리, 연령(4+ 예상, 비행기 슈팅은 사실대로 답하기), 스크린샷(1206×2622).
   - **App Privacy**: "데이터를 수집하지 않음".
   - 수출 규정(암호화): `Info.plist`에 `ITSAppUsesNonExemptEncryption = NO`가 있어서 묻지 않는다.
   - 개인정보 처리방침 URL: 4단계에서 만든 주소.
7. 심사 제출.

## 2. Android (Google Play)

1. **Google Play Console** 개발자 계정(1회 등록비). 새 앱: 이름(위 스토어 이름), 기본 언어 한국어, 게임, 무료.
2. **업로드 키 만들기**(내 컴퓨터, 한 번만):
   ```sh
   keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   - 비밀번호와 `.jks` 파일은 **안전한 곳에 백업**한다(잃으면 Play 지원으로 업로드 키를 바꿔야 한다).
   - **절대 저장소에 올리지 않는다**(`android/.gitignore`가 `key.properties`·`*.jks`를 막는다).
3. **`android/key.properties` 만들기**: `android/key.properties.example`을 복사해 값을 채운다.
   ```
   storePassword=…
   keyPassword=…
   keyAlias=upload
   storeFile=/Users/나/upload-keystore.jks
   ```
   이 파일이 있으면 출시 빌드가 이 키로 서명된다(없으면 debug 키 — 스토어에 올릴 수 없음).
4. **번들 만들기**:
   ```sh
   flutter build appbundle --release
   ```
   결과: `build/app/outputs/bundle/release/app-release.aab`.
5. Play Console → **Play 앱 서명** 사용(기본값). 처음 올린 업로드 키가 등록된다.
6. **내부 테스트** 트랙에 aab를 올려 내 기기에서 확인 → 프로덕션.
7. **스토어 등록정보**: `docs/store.md`의 짧은 설명·설명(en/ko), 아이콘 `store/icon-512.png`, 대표 그림 `store/feature-graphic.png`, 휴대폰 스크린샷 2장 이상.
   - **데이터 보안**: 수집 없음·공유 없음.
   - **콘텐츠 등급**(IARC 설문): 도박·구매·채팅 없음. 비행기 슈팅이 있으니 폭력 문항은 사실대로(도형 비행기를 쏨, 사람·피 없음) 답한다 → 전체 이용가 예상, 답에 따라 올라갈 수 있음(`docs/store.md` 연령 등급).
   - **타깃층**: 13세 이상 권장(어린이 대상 앱 정책을 피하려면). 앱 자체는 어린이에게도 안전.
   - **광고**: 없음.
   - 개인정보 처리방침 URL: 4단계에서 만든 주소.

## 3. 실기기 확인 (iPhone 1대 + Android 1대)

- [ ] 8개 게임을 한 판씩: 시작 → 몇 수 → 뒤로 → 홈에 "이어서 해요" 줄 → START로 같은 판.
- [ ] 게임 중 다른 앱으로 갔다 오면 멈춤 시트(04)가 뜨고, 시간이 멈춰 있었다.
- [ ] 비행기 슈팅: 한 손가락으로 밀면서 다른 손가락으로 폭탄이 눌린다. 화면 왼쪽·오른쪽 끝에서 밀 때 뒤로 가기(Android)가 잘못 걸리는지, 1분 동안 끊김 없이 움직이는지 본다.
- [ ] 앱을 완전히 닫았다 열면 가장 최근에 한 게임 페이지가 처음에 보인다.
- [ ] 효과음·음악·진동 켜기/끄기가 따로 동작한다. 무음 스위치(iOS)를 켜면 효과음과 음악이 나지 않는다.
- [ ] 게임을 열면 음악이 서서히 나고, 멈춤 시트·다른 앱·뒤로에서 그친다. 다른 앱으로 음악을 들으며 열면 그 음악이 끊기지 않는다.
- [ ] 효과음이 누르자마자 나고, 비행기 슈팅에서 소리가 많이 겹쳐도 화면이 끊기지 않는다. 음악과 효과음의 크기가 알맞다.
- [ ] 스도쿠를 6분 넘게 켜 두면 다음 곡으로 넘어간다. 게임 중 알람이 울렸다 꺼지면 음악이 다시 난다.
- [ ] VoiceOver(iOS)·TalkBack(Android)으로 홈을 넘기고(세 손가락 쓸기 또는 동작 메뉴의 다음/이전 게임), START를 두 번 탭해 게임을 연다.
- [ ] 설정에서 글자 크기를 가장 크게: 홈·게임 화면이 잘리지 않는다.
- [ ] **다크 모드**에서 앱을 열 때 시작 화면이 흰색이다(검정 깜빡임 없음).
- [ ] **비행기 모드**에서도 모든 것이 그대로 된다.
- [ ] 홈 화면 아이콘이 흰 바탕 + GAME + 밑줄이다. iPhone 다크 모드에서는 어두운 바탕에 흰 글자로 DAY와 같아 보인다(Android 13+ 테마 아이콘도 확인).

## 4. 개인정보 처리방침 공개 주소 만들기

스토어 두 곳 모두 개인정보 처리방침 **URL**이 필요하다. 이 저장소는 비공개라 그대로는 쓸 수 없다.

- (제안) 공개 저장소 하나(예: `game-support`)를 만들어 `docs/privacy.md` 내용을 `index.md`로 올리고 **GitHub Pages**를 켠다 → `https://<계정>.github.io/game-support/`.
- 올리기 전에 `[문의 이메일]` / `[contact email]`을 실제 문의 주소로 바꾼다(이 저장소의 `docs/privacy.md`에는 실제 주소를 넣지 않는다).
- 방침이 바뀌면 두 곳을 같이 고치고 시행일을 바꾼다.

## 5. 성능 재기 (선택, 기기에서)

자동 테스트는 엔진 속도와 '다시 그리기 횟수'만 본다(`test/m5_perf_test.dart`, `blocks_page_test`). 실제 프레임은 기기에서 잰다.

1. 기기를 연결하고 `flutter run --profile`.
2. 터미널에 나온 DevTools 주소를 열고 **Performance** 탭.
3. 블록 내리기를 1분 동안 하고(좌우·돌리기·떨어뜨리기), 홈을 여러 번 넘긴다.
4. 16ms(60Hz 기기) 넘는 프레임 비율을 본다. 5% 아래면 충분하다. 넘으면 그 프레임의 build/raster 중 어느 쪽이 긴지 적어 다음 버전 이슈로 남긴다.

## 6. 아이콘을 바꾸고 싶을 때

`python3 tool/make_icons.py`(Python 3 + Pillow)로 iOS·Android·스토어 아이콘을 모두 다시 만든다. 모양 값은 Figma `07 앱 아이콘`과 스크립트 맨 위 `FIGMA` 값. 바꾼 PNG를 커밋한다.

## 다음 버전 후보

- 솔리테어: 더 둘 곳이 없을 때 알려 주기.
- iPad 전용 배치(지금은 iPhone 전용, iPad에서는 호환 모드).
- 스도쿠 파랑을 더 짙게(대비 4.5:1) — Figma부터 바꿀 때.
- 게임 더하기(계획의 v1 이후 후보).
