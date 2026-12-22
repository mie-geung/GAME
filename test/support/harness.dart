import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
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

/// 앱을 띄운다. 기본은 가짜 게임 2개, 한국어.
Future<void> pumpGameApp(
  WidgetTester tester, {
  required GameStorage storage,
  List<GameInfo>? games,
  Locale locale = const Locale('ko'),
  double textScale = 1.0,
}) async {
  usePhoneSize(tester, textScale: textScale);
  await tester.pumpWidget(
    GameApp(
      storage: storage,
      games: games,
      locale: locale,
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
