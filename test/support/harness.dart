import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/app_scope.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/sound.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_game.dart';

/// Figma와 같은 393×852 폰 크기로 맞춘다.
void usePhoneSize(WidgetTester tester, {double textScale = 1.0}) {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// 쓰고 지우는 데 60ms 걸리는 저장소(느린 휴대폰, 저장 중의 경쟁 확인용).
class SlowStorage extends MemoryStorage {
  SlowStorage([super.initial]);

  static const _wait = Duration(milliseconds: 60);

  @override
  Future<void> setString(String key, String value) async {
    await Future<void>.delayed(_wait);
    await super.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await Future<void>.delayed(_wait);
    await super.remove(key);
  }
}

/// 앱을 띄운다. 기본은 가짜 게임 2개, 한국어.
Future<void> pumpGameApp(
  WidgetTester tester, {
  required GameStorage storage,
  List<GameInfo>? games,
  Locale locale = const Locale('ko'),
  double textScale = 1.0,
  SoundPlayer? sound,
}) async {
  usePhoneSize(tester, textScale: textScale);
  await tester.pumpWidget(
    GameApp(
      storage: storage,
      games: games,
      locale: locale,
      sound: sound,
      versionLoader: () async => '1.0.0',
    ),
  );
  await tester.pumpAndSettle();
}

/// 앱을 내려서 시계 타이머를 정리한다(테스트 끝에 부른다).
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// 저장 JSON 하나 만들기.
String saveJson(
  String game, {
  String? difficulty,
  int elapsedMs = 754000,
  int savedAt = 100,
  Map<String, Object?>? progress = const {'kind': 'cellsLeft', 'value': 47},
  Map<String, Object?> state = const {'moves': 3},
}) => jsonEncode({
  'v': 1,
  'game': game,
  'difficulty': difficulty,
  'elapsedMs': elapsedMs,
  'savedAt': savedAt,
  'progress': ?progress,
  'state': state,
});

/// 가짜 게임 화면의 상태.
FakeGamePageState fakePage(WidgetTester tester) =>
    tester.state<FakeGamePageState>(find.byType(FakeGamePage));

/// 홈 PageView를 [id] 게임 페이지로 옮긴다(jumpToPage + pumpAndSettle).
Future<void> showHomeGame(WidgetTester tester, GameId id) async {
  final pager = find.byKey(const ValueKey('home-pager'));
  expect(pager, findsOneWidget, reason: '홈 화면이 보여야 해요');
  final games = AppScope.of(tester.element(pager)).enabledGames;
  final index = games.indexWhere((g) => g.id == id);
  expect(index, isNot(-1), reason: '${id.name} 게임이 켜져 있어야 해요');
  tester.widget<PageView>(pager).controller!.jumpToPage(index);
  await tester.pumpAndSettle();
}

/// [id] 게임 페이지의 START를 누른다(showHomeGame + 탭 + pumpAndSettle).
/// [settle]이 false면 누르기만 하고 프레임은 테스트가 직접 넘긴다
/// (누르자마자 시간이 흐르는 화면을 정확히 재고 싶을 때).
Future<void> tapHomeStart(
  WidgetTester tester,
  GameId id, {
  bool settle = true,
}) async {
  await showHomeGame(tester, id);
  final start = find.byKey(ValueKey('home-start-${id.name}'));
  await tester.ensureVisible(start);
  await tester.pumpAndSettle();
  await tester.tap(start);
  if (settle) await tester.pumpAndSettle();
}

/// 지금 홈에 보이는(가운데) 게임 페이지의 id.
GameId currentHomeGame(WidgetTester tester) {
  final pager = find.byKey(const ValueKey('home-pager'));
  final games = AppScope.of(tester.element(pager)).enabledGames;
  final page = tester.widget<PageView>(pager).controller!.page!.round();
  return games[page].id;
}

/// 옛 '이어 하기 카드' 탭 대신: [id] 페이지에 이어서 줄이 있는지 확인하고
/// START를 눌러 저장된 판으로 들어간다.
Future<void> tapHomeResume(
  WidgetTester tester,
  GameId id, {
  bool settle = true,
}) async {
  await showHomeGame(tester, id);
  expect(
    find.byKey(ValueKey('home-resume-${id.name}')),
    findsOneWidget,
    reason: '${id.name} 이어서 줄이 있어야 해요',
  );
  await tapHomeStart(tester, id, settle: settle);
}
