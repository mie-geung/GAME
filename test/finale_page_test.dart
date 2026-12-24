import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/finale/finale_page.dart';
import 'package:game/src/games/finale/finale_panels.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_scene.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/finale_text.dart';
import 'package:game/src/games/finale/stage_blocks.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/games/finale/stage_plane.dart';
import 'package:game/src/games/finale/stage_sudoku.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

FinalePageState pageOf(WidgetTester t) =>
    t.state<FinalePageState>(find.byType(FinalePage));

/// 씨앗을 고정한 마지막 게임 하나만 있는 앱.
List<GameInfo> seeded([int seed = 3]) {
  final base = findGame(gameRegistry, GameId.finale)!;
  return [
    GameInfo(
      id: base.id,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) => FinalePage(launch: launch, random: Random(seed)),
    ),
  ];
}

Future<void> frames(WidgetTester t, int n, [int ms = 16]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(Duration(milliseconds: ms));
  }
}

Future<MemoryStorage> openFinale(
  WidgetTester t, {
  Map<String, String> values = const {},
  Locale locale = const Locale('ko'),
  double textScale = 1,
  Size size = const Size(393, 852),
}) async {
  final storage = MemoryStorage(Map.of(values));
  await pumpGameApp(
    t,
    storage: storage,
    games: seeded(),
    locale: locale,
    textScale: textScale,
  );
  t.view.physicalSize = size * 3;
  await t.pumpAndSettle();
  final start = find.byKey(const ValueKey('home-start-finale'));
  await t.ensureVisible(start);
  await t.tap(start);
  await frames(t, 30);
  expect(find.byType(FinalePage), findsOneWidget);
  return storage;
}

String saveAt(int lap, StageId stage, {int fails = 0, int ms = 60000}) =>
    saveJson(
      'finale',
      elapsedMs: ms,
      progress: {'kind': 'stage', 'value': lap * 10 + stage.index + 1},
      state: {'lap': lap, 'stage': stage.name, 'fails': fails},
    );

String records({
  int? lap1,
  int? lap2,
  int? lap3,
  int? lap4,
  int? lap5,
  int? far,
}) {
  Map<String, Object?> b({int? ms, int? score}) => RecordBucket(
    played: 1,
    wins: ms == null ? 0 : 1,
    bestMs: ms,
    bestScore: score,
  ).toJson();
  return jsonEncode({
    'v': 1,
    'last': null,
    'b': {
      if (lap1 != null) 'easy': b(ms: lap1),
      if (lap2 != null) 'normal': b(ms: lap2),
      if (lap3 != null) 'hard': b(ms: lap3),
      if (lap4 != null) 'lap4': b(ms: lap4),
      if (lap5 != null) 'lap5': b(ms: lap5),
      if (far != null) 'all': b(score: far),
    },
  });
}

Map<String, Object?> savedState(MemoryStorage s) =>
    (jsonDecode(s.values['save.finale']!) as Map<String, Object?>)['state']!
        as Map<String, Object?>;

/// 연습 시간이 지난 것으로 하고 잡히게 한다.
Future<void> catchHero(WidgetTester t) async {
  final p = pageOf(t);
  p.stage.time = graceSeconds + 1;
  expect(p.stage.fail(), isTrue);
  await frames(t, 50);
}

void main() {
  testWidgets('새로 시작하면 1바퀴 첫 스테이지, 섞은 순서 저장과 가장 멀리 간 기록이 생긴다', (t) async {
    final s = await openFinale(t);
    final p = pageOf(t);
    expect(p.phase, FinalePhase.play);
    expect(p.run.order.toSet(), plainOrder.toSet());
    expect(p.stage.id, p.run.order.first);
    final l = await AppLocalizations.delegate.load(const Locale('ko'));
    expect(find.text(stageName(l, p.stage.id)), findsOneWidget);
    expect(find.text(stageGuide(l, p.stage.id)), findsOneWidget);
    expect(savedState(s), {
      'lap': 1,
      'stage': p.stage.id.name,
      'fails': 0,
      'order': [for (final id in p.run.order) id.name],
    });
    expect(
      GameRecord.parse(s.values['records.finale']).bucket(null).bestScore,
      11,
    );
    await unmount(t);
  });

  testWidgets('문을 지나면 화면이 돌고 다음 스테이지: 여덟 스테이지를 섞은 순서로', (t) async {
    final s = await openFinale(t);
    final p = pageOf(t);
    final order = [...p.run.order, StageId.last];
    expect(order.take(7), isNot(plainOrder), reason: '씨앗 3은 섞인 순서');
    for (var i = 0; i < 7; i++) {
      expect(p.stage.id, order[i]);
      p.stage.clear();
      await frames(t, 3);
      expect(p.phase, FinalePhase.door, reason: '$i');
      expect(find.text('도는 동안은 다치지 않아요'), findsOneWidget);
      // 도는 동안 스테이지 시간은 흐르지 않는다.
      expect(p.stage.time, 0);
      await frames(t, 45);
      expect(p.stage.time, 0);
      await frames(t, 60);
      expect(p.phase, FinalePhase.play, reason: '$i');
      expect(savedState(s)['stage'], order[i + 1].name);
    }
    expect(p.stage.id, StageId.last);
    p.stage.clear();
    await frames(t, 5);
    expect(p.phase, FinalePhase.lapDone);
    expect(find.text('1바퀴를 돌았어요'), findsOneWidget);
    expect(find.text('2바퀴 시작'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    expect(savedState(s)['lap'], 2);
    expect(savedState(s)['stage'], p.run.order.first.name);
    expect(p.run.order.first, isNot(order[6]));
    expect(
      GameRecord.parse(s.values['records.finale']).bucket(null).bestScore,
      18,
    );
    expect(
      GameRecord.parse(s.values['records.finale']).buckets['easy']!.wins,
      1,
    );
    await t.tap(find.byKey(const ValueKey('finale-next')));
    await frames(t, 4);
    expect(p.run.lap, 2);
    expect(p.stage.lap, 2);
    expect(p.clock.elapsedMs, lessThan(1000));
    final l = await AppLocalizations.delegate.load(const Locale('ko'));
    expect(find.text(stageLapRule(l, p.stage.id, 2)!), findsOneWidget);
    await unmount(t);
  });

  testWidgets('섞인 순서로 하다 나갔다 와도 같은 순서로 이어진다', (t) async {
    final s = await openFinale(t);
    final order = pageOf(t).run.order;
    pageOf(t).stage.clear();
    await frames(t, 110);
    await t.tap(find.byTooltip('뒤로'));
    await t.pumpAndSettle();
    expect(find.textContaining('1바퀴, 스테이지 2'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('home-start-finale')));
    await frames(t, 30);
    final p = pageOf(t);
    expect(p.run.order, order);
    expect(p.stage.id, order[1]);
    p.stage.clear();
    await frames(t, 110);
    expect(p.stage.id, order[2]);
    expect(savedState(s)['stage'], order[2].name);
    await unmount(t);
  });

  testWidgets('잡히면 같은 스테이지부터: 버튼, 저장, 시간은 멈춤', (t) async {
    final s = await openFinale(
      t,
      values: {'save.finale': saveAt(1, StageId.mines)},
    );
    final p = pageOf(t);
    expect(p.stage.id, StageId.mines);
    expect(p.clock.elapsedMs, greaterThanOrEqualTo(60000));
    final before = p.stage;
    await catchHero(t);
    expect(p.phase, FinalePhase.failed);
    expect(find.text('3 / 7'), findsOneWidget);
    expect(find.text('가장 멀리 간 곳: 1바퀴, 스테이지 3'), findsOneWidget);
    expect(p.clock.isRunning, isFalse);
    expect(savedState(s)['fails'], 1);
    expect(t.getSize(find.byType(FinaleFailedPanel)).height, greaterThan(300));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('finale-retry')));
    await frames(t, 4);
    expect(p.phase, FinalePhase.play);
    expect(p.stage.id, StageId.mines);
    expect(identical(p.stage, before), isFalse);
    expect(p.clock.isRunning, isTrue);
    await unmount(t);
  });

  testWidgets('잡힌 직후 0.45초 동안은 눌러도 아무 일이 없다', (t) async {
    await openFinale(t);
    final p = pageOf(t);
    p.stage.time = 6;
    p.stage.fail();
    await frames(t, 2);
    expect(p.phase, FinalePhase.failed);
    await t.tapAt(const Offset(196, 700));
    await frames(t, 4);
    expect(p.phase, FinalePhase.failed);
    await unmount(t);
  });

  testWidgets('두 번 이어서 잡히면 조금 느려지고, 문을 지나면 돌아온다', (t) async {
    await openFinale(t);
    final p = pageOf(t);
    for (var i = 0; i < 2; i++) {
      expect(p.stage.pace, 1);
      await catchHero(t);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await frames(t, 3);
    }
    expect(p.stage.pace, lessThan(1));
    p.stage.clear();
    await frames(t, 110);
    expect(p.stage.pace, 1);
    await unmount(t);
  });

  testWidgets('잡힌 화면에서 처음으로 나갔다 오면 그 스테이지부터', (t) async {
    await openFinale(t, values: {'save.finale': saveAt(2, StageId.cards)});
    await catchHero(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('finale-home')));
    await t.pumpAndSettle();
    expect(find.byType(FinalePage), findsNothing);
    expect(find.textContaining('이어서 해요 · 01:00 · 2바퀴, 스테이지 5'), findsOneWidget);
    expect(find.text('2바퀴, 스테이지 5까지 갔어요'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('home-start-finale')));
    await frames(t, 30);
    expect(pageOf(t).stage, isA<CardsStage>());
    expect(pageOf(t).run.fails, 1);
    await unmount(t);
  });

  testWidgets('5바퀴를 끝내면 저장이 지워지고 스테이지 고르기가 열린다', (t) async {
    final s = await openFinale(
      t,
      values: {
        'save.finale': saveAt(5, StageId.last),
        'records.finale': records(
          lap1: 400000,
          lap2: 500000,
          lap3: 600000,
          lap4: 700000,
          far: 58,
        ),
      },
    );
    final p = pageOf(t);
    p.stage.clear();
    await frames(t, 5);
    expect(find.text('5바퀴를 돌았어요'), findsOneWidget);
    expect(find.text('이제 스테이지를 골라서 할 수 있어요'), findsOneWidget);
    expect(s.values.containsKey('save.finale'), isFalse);
    await t.tap(find.byKey(const ValueKey('finale-next')));
    await frames(t, 3);
    expect(p.phase, FinalePhase.pick);
    expect(find.byType(FinalePicker), findsOneWidget);
    // 2바퀴의 오목을 골라 해 본다: 저장·기록 없음.
    final before = s.values['records.finale'];
    await t.tap(find.byKey(const ValueKey('finale-lap-2')));
    await t.pump();
    expect(find.text('새 규칙: 돌 12개, 두 개씩 놓여요'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('finale-pick-omok')));
    await frames(t, 5);
    expect(p.practice, isTrue);
    expect(p.stage, isA<OmokStage>());
    expect(p.stage.lap, 2);
    await catchHero(t);
    expect(find.byKey(const ValueKey('finale-repick')), findsOneWidget);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('finale-retry')));
    await frames(t, 3);
    p.stage.clear();
    await frames(t, 3);
    expect(p.phase, FinalePhase.pick);
    expect(s.values.containsKey('save.finale'), isFalse);
    expect(s.values['records.finale'], before);
    await unmount(t);
  });

  testWidgets('3바퀴까지 끝낸 기록만 있으면 4바퀴로 이어 간다', (t) async {
    // 바퀴가 셋이던 때에 다 끝낸 사람도 새 바퀴로 바로 갈 수 있어야 한다.
    final s = await openFinale(t, values: {'records.finale': records(lap3: 9)});
    final p = pageOf(t);
    expect(p.phase, FinalePhase.pick);
    expect(find.byKey(const ValueKey('finale-lap-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('finale-lap-4')), findsNothing);
    await t.tap(find.text('4바퀴 시작'));
    await frames(t, 4);
    expect(p.phase, FinalePhase.play);
    expect(p.practice, isFalse);
    expect((p.run.lap, p.run.place), (4, 1));
    expect(savedState(s)['lap'], 4);
    await unmount(t);
  });

  testWidgets('3바퀴를 끝내면 4바퀴로 이어지고, 4바퀴 기록은 새 칸에 남는다', (t) async {
    final s = await openFinale(
      t,
      values: {'save.finale': saveAt(3, StageId.last)},
    );
    final p = pageOf(t);
    p.stage.clear();
    await frames(t, 5);
    expect(find.text('4바퀴 시작'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('finale-next')));
    await frames(t, 5);
    expect((p.run.lap, p.phase), (4, FinalePhase.play));
    p.run = const FinaleRun(lap: 4, stage: StageId.last);
    p.stage.clear();
    await frames(t, 5);
    final r = GameRecord.parse(s.values['records.finale']);
    expect(r.named('hard').wins, 1);
    expect(r.named('lap4').wins, 1);
    expect(r.named('lap4').bestMs, isNotNull);
    await unmount(t);
  });

  testWidgets('다섯 바퀴를 다 끝냈으면 다섯 바퀴를 모두 고를 수 있다', (t) async {
    await openFinale(
      t,
      values: {'records.finale': records(lap3: 9, lap4: 9, lap5: 9)},
    );
    expect(find.byKey(const ValueKey('finale-next-lap')), findsNothing);
    await t.tap(find.byKey(const ValueKey('finale-lap-5')));
    await t.pump();
    expect(find.text('새 규칙: 가장 큰 미로에서 내 둘레만 보여요'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('finale-pick-blocks')));
    await frames(t, 4);
    expect((pageOf(t).stage as BlocksStage).cols, 22);
    await unmount(t);
  });

  testWidgets('3바퀴 기록이 있으면 START가 고르기를 열고, 1바퀴부터도 할 수 있다', (t) async {
    final s = await openFinale(t, values: {'records.finale': records(lap3: 9)});
    final p = pageOf(t);
    expect(p.phase, FinalePhase.pick);
    expect(s.values.containsKey('save.finale'), isFalse);
    await t.tap(find.byKey(const ValueKey('finale-from-start')));
    await frames(t, 4);
    expect(p.phase, FinalePhase.play);
    expect(p.practice, isFalse);
    expect(savedState(s)['lap'], 1);
    await unmount(t);
  });

  testWidgets('손상된 저장은 지우고 1바퀴 처음부터', (t) async {
    for (final state in <Map<String, Object?>>[
      {},
      {'lap': 0, 'stage': 'blocks', 'fails': 0},
      {'lap': 6, 'stage': 'blocks', 'fails': 0},
      {'lap': 1, 'stage': 'nope', 'fails': 0},
      {'lap': 1, 'stage': 'omok', 'fails': -1},
      {'lap': '1', 'stage': 'omok', 'fails': 0},
    ]) {
      await openFinale(
        t,
        values: {'save.finale': saveJson('finale', state: state)},
      );
      expect(pageOf(t).run.reached, 11, reason: '$state');
      expect(t.takeException(), isNull);
      await unmount(t);
    }
  });

  testWidgets('멈춤: 시계와 스테이지가 함께 서고, 이어 하면 다시 흐른다', (t) async {
    await openFinale(t);
    final p = pageOf(t);
    await t.tap(find.byTooltip('멈춤'));
    await t.pumpAndSettle();
    final at = p.stage.time;
    await frames(t, 30);
    expect(p.stage.time, at);
    expect(p.clock.isRunning, isFalse);
    await t.tap(find.text('계속하기'));
    await frames(t, 40);
    expect(p.stage.time, greaterThan(at));
    // 문을 지나는 중에도 멈출 수 있다.
    p.stage.clear();
    await frames(t, 10);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(p.phase, FinalePhase.door);
    final turned = p.scene.t;
    await frames(t, 20);
    expect(p.scene.t, turned);
    await t.tap(find.text('계속하기'));
    await frames(t, 130);
    expect(p.phase, FinalePhase.play);
    await unmount(t);
  });

  testWidgets('멈춤에서 새 게임: 1바퀴 처음부터', (t) async {
    final s = await openFinale(
      t,
      values: {'save.finale': saveAt(2, StageId.omok)},
    );
    await t.tap(find.byTooltip('멈춤'));
    await t.pumpAndSettle();
    await t.tap(find.text('새 게임'));
    await frames(t, 30);
    final p = pageOf(t);
    expect(p.run.reached, 11);
    expect(p.clock.isRunning, isTrue);
    expect(p.stage.time, greaterThan(0));
    expect(savedState(s)['stage'], p.run.order.first.name);
    await unmount(t);
  });

  testWidgets('앱이 가려지면 멈추고, 돌아오면 멈춤 시트', (t) async {
    await openFinale(t);
    final p = pageOf(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(p.clock.isRunning, isFalse);
    final at = p.stage.time;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('계속하기'), findsOneWidget);
    expect(p.stage.time, at);
    await unmount(t);
  });

  testWidgets('규칙 시트는 지금 스테이지의 조작과 새 규칙을 알려 준다', (t) async {
    await openFinale(t, values: {'save.finale': saveAt(3, StageId.plane)});
    await t.tap(find.byTooltip('규칙 보기'));
    await t.pumpAndSettle();
    expect(find.text('밀면 기울어요. 총알을 피해 빛나는 문까지 날아요'), findsOneWidget);
    expect(find.text('새 규칙: 60초, 빨간 원에서 벗어나요'), findsWidgets);
    await unmount(t);
  });

  testWidgets('움직임 줄이기: 돌지 않고 0.6초 만에 바뀐다', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openFinale(t);
    final p = pageOf(t);
    expect(p.scene.still, isTrue);
    p.stage.clear();
    await frames(t, 5);
    expect(p.phase, FinalePhase.door);
    expect(find.text('도는 동안은 다치지 않아요'), findsNothing);
    await frames(t, 40);
    expect(p.phase, FinalePhase.play);
    await unmount(t);
  });

  testWidgets('손가락: 밀면 달리고, 누르면 옮기고, 두 번째 손가락은 무시', (t) async {
    await openFinale(t, values: {'save.finale': saveAt(1, StageId.sudoku)});
    final maze = pageOf(t).stage as SudokuStage;
    final d = maze.exits(maze.at).first;
    final g = await t.startGesture(const Offset(200, 600));
    await g.moveBy(Offset(d.dx * 30.0, d.dy * 30.0));
    final second = await t.startGesture(const Offset(100, 500));
    await second.moveBy(const Offset(-60, 0));
    await second.up();
    await frames(t, 12);
    expect(maze.trail.length, greaterThan(1));
    await g.up();
    await unmount(t);

    await openFinale(t, values: {'save.finale': saveAt(1, StageId.cards)});
    final cards = pageOf(t).stage as CardsStage;
    final right = cards.isRight(1);
    await t.tapAt(Offset(right ? 300 : 90, 600));
    await frames(t, 20);
    expect(cards.row, 1);
    expect(cards.side, right ? 1 : 0);
    await unmount(t);
  });

  testWidgets('키보드: 화살표와 Space로 한다', (t) async {
    await openFinale(t, values: {'save.finale': saveAt(1, StageId.omok)});
    final s = pageOf(t).stage as OmokStage;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(s.aim, isNotNull);
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await frames(t, 3);
    expect(s.ready, isFalse);
    await unmount(t);
  });

  testWidgets('놀이 중에는 매 프레임 화면을 새로 만들지 않는다', (t) async {
    await openFinale(t);
    final p = pageOf(t);
    final before = p.buildCount;
    await frames(t, 60);
    expect(p.buildCount, before);
    await unmount(t);
  });

  for (final size in const [
    Size(393, 852),
    Size(320, 568),
    Size(430, 932),
    Size(800, 600),
    Size(360, 800),
  ]) {
    for (final scale in const [1.0, 1.3, 2.0]) {
      for (final code in const ['ko', 'en']) {
        testWidgets('넘침 없음 ${size.width}×${size.height} ×$scale $code', (
          t,
        ) async {
          await openFinale(
            t,
            locale: Locale(code),
            textScale: scale,
            size: size,
          );
          final l = await AppLocalizations.delegate.load(Locale(code));
          final p = pageOf(t);
          for (final id in StageId.values) {
            p
              ..run = FinaleRun(lap: finaleLaps, stage: id)
              // ignore: invalid_use_of_protected_member
              ..setState(() {});
            await frames(t, 2);
            expect(t.takeException(), isNull, reason: id.name);
          }
          await catchHero(t);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '잡힘');
          await t.ensureVisible(find.text(l.backToHome));
          await t.ensureVisible(find.text(l.finaleRetry));
          await t.pumpAndSettle();
          await t.tap(find.text(l.finaleRetry));
          await frames(t, 3);
          p.stage.clear();
          await frames(t, 5);
          expect(p.phase, FinalePhase.lapDone);
          expect(t.takeException(), isNull, reason: '한 바퀴');
          await t.ensureVisible(find.text(l.finalePick));
          await t.pumpAndSettle();
          await t.tap(find.text(l.finalePick));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '고르기');
          await unmount(t);
        });
      }
    }
  }

  group('검정에서 나온 버그', () {
    Offset at(WidgetTester t, double x) =>
        t.getTopLeft(find.byKey(const ValueKey('finale-board'))) +
        Offset(x, 600);

    testWidgets('블록: 두 엄지를 번갈아 눌러도 나중 손가락을 따르고, 떼면 남은 쪽으로', (t) async {
      await openFinale(t, values: {'save.finale': saveAt(1, StageId.blocks)});
      final s = pageOf(t).stage as BlocksStage;
      final left = await t.startGesture(at(t, 40), pointer: 11);
      await frames(t, 2);
      final right = await t.startGesture(at(t, 350), pointer: 12);
      var x = s.heroX;
      await frames(t, 5);
      expect(s.heroX, greaterThan(x));
      await left.up();
      x = s.heroX;
      await frames(t, 5);
      expect(s.heroX, greaterThan(x));
      final again = await t.startGesture(at(t, 40), pointer: 13);
      await frames(t, 3);
      await again.up();
      x = s.heroX;
      await frames(t, 5);
      expect(s.heroX, greaterThan(x), reason: '남은 오른손');
      await right.up();
      await frames(t, 2);
      expect(s.moving, isFalse);
    });

    testWidgets('솔리테어: 앞 손가락을 떼기 전에 눌러도 뛴다', (t) async {
      await openFinale(t, values: {'save.finale': saveAt(1, StageId.cards)});
      final s = pageOf(t).stage as CardsStage;
      Future<TestGesture> right(int id) =>
          t.startGesture(at(t, s.isRight(0) ? 40 : 350), pointer: id);
      final a = await right(21);
      await frames(t, 25);
      expect(s.row, 1);
      final b = await right(22);
      await frames(t, 25);
      expect(s.row, 2);
      await b.up();
      await a.up();
      await frames(t, 25);
      expect(s.row, 2, reason: '떼는 것만으로는 뛰지 않는다');
    });

    testWidgets('문이 도는 동안 누른 손가락도 이어진다', (t) async {
      await openFinale(t, values: {'save.finale': saveAt(1, StageId.omok)});
      final p = pageOf(t);
      p.stage.clear();
      await frames(t, 5);
      expect(p.phase, FinalePhase.door);
      final g = await t.startGesture(at(t, 150), pointer: 31);
      await frames(t, 110);
      expect(p.phase, FinalePhase.play);
      await g.moveBy(const Offset(100, 0));
      await frames(t, 20);
      expect((p.stage as PlaneStage).x, greaterThan(0));
      await g.up();
    });

    testWidgets('나오면 위 상태 글자가 다시 어두운 색', (t) async {
      await openFinale(t, values: {'save.finale': saveAt(1, StageId.cards)});
      await frames(t, 3);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );
      await t.tap(find.byTooltip('뒤로'));
      await t.pumpAndSettle();
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.dark,
      );
    });
  });
}
