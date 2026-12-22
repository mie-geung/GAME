import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/merge/merge_board.dart';
import 'package:game/src/games/merge/merge_engine.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

/// 숫자 합치기만 켠 게임 목록. 새 타일은 [seed]로 고정한다.
List<GameInfo> mergeGames({int seed = 1}) {
  final base = findGame(gameRegistry, GameId.merge)!;
  return [
    GameInfo(
      id: GameId.merge,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) => MergePage(launch: launch, random: Random(seed)),
    ),
  ];
}

Future<MemoryStorage> startGame(
  WidgetTester tester, {
  int seed = 1,
  MemoryStorage? storage,
  Locale locale = const Locale('ko'),
}) async {
  final s = storage ?? MemoryStorage();
  await pumpGameApp(
    tester,
    storage: s,
    games: mergeGames(seed: seed),
    locale: locale,
  );
  await tester.tap(
    find.text(locale.languageCode == 'ko' ? '숫자 합치기' : 'Number Merge').first,
  );
  await tester.pumpAndSettle();
  return s;
}

MergePageState page(WidgetTester tester) =>
    tester.state<MergePageState>(find.byType(MergePage));

MergeEngine engineOf(WidgetTester tester) => page(tester).engine;

List<int> valuesOf(MergeEngine e) => [
  for (var i = 0; i < 16; i++) e.valueAt(i),
];

final Finder board = find.byKey(const ValueKey('merge-board'));

/// 저장 JSON(숫자 합치기).
String mergeSave(
  List<int> grid, {
  int score = 0,
  bool target = false,
  int elapsedMs = 30000,
}) => saveJson(
  'merge',
  elapsedMs: elapsedMs,
  progress: {'kind': 'score', 'value': score},
  state: {'grid': grid, 'score': score, 'target': target},
);

Map<String, Object?>? savedState(MemoryStorage s) {
  final raw = s.values['save.merge'];
  if (raw == null) return null;
  return ((jsonDecode(raw) as Map)['state'] as Map).cast<String, Object?>();
}

/// 저장으로 시작해 이어 하기.
Future<MemoryStorage> resumeWith(
  WidgetTester tester,
  String save, {
  int seed = 1,
  Map<String, String> extra = const {},
  Locale locale = const Locale('ko'),
}) async {
  final storage = MemoryStorage({'save.merge': save, ...extra});
  await pumpGameApp(
    tester,
    storage: storage,
    games: mergeGames(seed: seed),
    locale: locale,
  );
  await tester.tap(find.byKey(const ValueKey('continue-card')));
  await tester.pumpAndSettle();
  return storage;
}

/// 가운데 칸 하나에만 2가 있는 판.
final List<int> single = [0, 0, 0, 0, 0, 2, 0, 0, ...List.filled(8, 0)];

/// 오른쪽으로 밀면 마지막 빈칸(0번)에 새 타일이 나오는 거의 막힌 판.
final List<int> almostOver = [
  4, 8, 16, 0, //
  32, 64, 128, 256,
  512, 1024, 2048, 4096,
  8192, 16384, 32768, 65536,
];

/// [almostOver]에서 오른쪽으로 밀 때 새 타일이 2(→ 끝)가 되는 seed.
int overSeed() {
  for (var seed = 0; ; seed++) {
    final r = Random(seed);
    r.nextInt(1);
    if (r.nextInt(10) != 0) return seed;
  }
}

VoidCallback? undoTap(WidgetTester tester) => tester
    .widget<InkWell>(
      find.descendant(
        of: find.byKey(const ValueKey('merge-undo')),
        matching: find.byType(InkWell),
      ),
    )
    .onTap;

/// 판 가운데에서 [step]씩 5번(5ms 간격) 빠르게 밀고 뗀다(짧은 튕기기).
Future<void> flick(WidgetTester tester, Offset step) async {
  final g = await tester.startGesture(tester.getCenter(board));
  for (var k = 1; k <= 5; k++) {
    await g.moveBy(step, timeStamp: Duration(milliseconds: 5 * k));
  }
  await g.up(timeStamp: const Duration(milliseconds: 26));
}

/// 카드가 뜰 때까지 기다린다.
Future<void> waitCard(WidgetTester tester) async {
  await tester.pump(mergeCardDelay);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('새 판: Figma 13 구성(카드·판·되돌리기·안내), 바로 저장', (tester) async {
    final storage = await startGame(tester);
    expect(find.byType(MergePage), findsOneWidget);
    expect(find.text('점수'), findsOneWidget);
    expect(find.text('최고'), findsOneWidget);
    expect(find.text('되돌리기'), findsOneWidget);
    expect(find.text('밀어서 같은 숫자를 합쳐요'), findsOneWidget);
    expect(tester.getSize(board), const Size(361, 361));
    expect(tester.getTopLeft(board).dx, 16);
    final card = tester.getSize(find.byKey(const ValueKey('merge-card-0')));
    expect(card.height, 64);
    expect(card.width, closeTo(174.5, 0.01));
    expect(valuesOf(engineOf(tester)).where((v) => v != 0).length, 2);
    expect(undoTap(tester), isNull);
    final save = jsonDecode(storage.values['save.merge']!) as Map;
    expect(save['difficulty'], isNull);
    expect(save['progress'], {'kind': 'score', 'value': 0});
    expect(page(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('실제 레지스트리로도 열린다', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage());
    await tester.tap(find.text('숫자 합치기'));
    await tester.pumpAndSettle();
    expect(find.byType(MergePage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('타일 색·글자: 회색 단계, 16 이상 흰 글자, 2는 테두리', (tester) async {
    await resumeWith(
      tester,
      mergeSave([2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 0, 0, 0, 0, 0, 0]),
    );
    BoxDecoration deco(int v) =>
        tester
                .widget<Container>(
                  find
                      .ancestor(
                        of: find.text('$v'),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    Text text(int v) => tester.widget<Text>(find.text('$v'));
    for (final v in [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024]) {
      expect(deco(v).color, GameColors.mergeTile(v), reason: '$v');
      expect(text(v).style!.color, v >= 16 ? GameColors.white : GameColors.ink);
    }
    expect(deco(2).border, isNotNull);
    expect(deco(4).border, isNull);
    expect(GameColors.mergeTile(4096), GameColors.ink);
    // 타일 크기 361 판에서 ≈79, 글자 크기는 자리 수로.
    expect(text(2).style!.fontSize, closeTo(30 * 78.97 / 78.75, 0.1));
    expect(text(128).style!.fontSize, closeTo(26 * 78.97 / 78.75, 0.1));
    expect(text(1024).style!.fontSize, closeTo(22 * 78.97 / 78.75, 0.1));
    expect(MergeTileView.fontSizeFor(16384, 78.75), 18);
    await unmount(tester);
  });

  testWidgets('스와이프 4방향(24px 넘게 끌기) + 되돌리기 버튼', (tester) async {
    await resumeWith(tester, mergeSave(single));
    final expected = {
      const Offset(-80, 0): 4,
      const Offset(80, 0): 7,
      const Offset(0, -80): 1,
      const Offset(0, 80): 13,
    };
    for (final entry in expected.entries) {
      await tester.drag(board, entry.key);
      await tester.pumpAndSettle();
      final e = engineOf(tester);
      expect(e.valueAt(entry.value), 2, reason: '${entry.key}');
      expect((e.toJson()['prev'] as Map)['grid'], single);
      expect(valuesOf(e).where((v) => v != 0).length, 2);
      expect(undoTap(tester), isNotNull);
      await tester.tap(find.byKey(const ValueKey('merge-undo')));
      await tester.pumpAndSettle();
      expect(valuesOf(engineOf(tester)), single);
      expect(undoTap(tester), isNull);
    }
    await unmount(tester);
  });

  testWidgets('짧고 빠른 튕기기 = 한 수, 짧고 느린 끌기 = 무시, 대각은 큰 축', (tester) async {
    await resumeWith(tester, mergeSave(single));
    await tester.timedDrag(
      board,
      const Offset(-20, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(valuesOf(engineOf(tester)), single);
    await flick(tester, const Offset(0, 4)); // 20px, 5ms마다 4px = 800px/s
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(13), 2);
    await tester.tap(find.byKey(const ValueKey('merge-undo')));
    await tester.pumpAndSettle();
    await tester.drag(board, const Offset(-80, 40));
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(4), 2);
    await unmount(tester);
  });

  testWidgets('한 번 끌기에 한 수만', (tester) async {
    await resumeWith(tester, mergeSave([2, 2, 4, 8, ...List.filled(12, 0)]));
    await tester.drag(board, const Offset(-300, 0));
    await tester.pumpAndSettle();
    final e = engineOf(tester);
    expect(valuesOf(e).sublist(0, 3), [4, 4, 8]);
    expect(e.score, 4);
    await unmount(tester);
  });

  testWidgets('키보드: 화살표·Backspace·U·Ctrl+Z 되돌리기, Esc 멈춤', (tester) async {
    await resumeWith(tester, mergeSave(single));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(7), 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(valuesOf(engineOf(tester)), single);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(13), 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyU);
    await tester.pumpAndSettle();
    expect(valuesOf(engineOf(tester)), single);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(1), 2);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(valuesOf(engineOf(tester)), single);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(4), 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('점수·최고 카드: 최고 = max(기록, 지금 점수)', (tester) async {
    final records = jsonEncode({
      'v': 1,
      'b': {
        'all': {
          'wins': 0,
          'losses': 0,
          'draws': 0,
          'played': 2,
          'bestScore': 8420,
          'bestTile': 512,
        },
      },
    });
    await resumeWith(
      tester,
      mergeSave([2, 2, 0, 0, ...List.filled(12, 0)], score: 2148),
      extra: {'records.merge': records},
    );
    expect(find.text('2,148'), findsOneWidget);
    expect(find.text('8,420'), findsOneWidget);
    await unmount(tester);
    await resumeWith(
      tester,
      mergeSave([2, 2, 0, 0, ...List.filled(12, 0)], score: 9000),
      extra: {'records.merge': records},
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('9,004'), findsNWidgets(2));
    await unmount(tester);
  });

  testWidgets('애니메이션은 250ms 안에 끝나고, 도중의 새 수도 바로 처리한다', (tester) async {
    await resumeWith(tester, mergeSave([2, 2, 0, 0, ...List.filled(12, 0)]));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
    // 미끄러지는 중: 옛 타일 둘이 그려진다.
    expect(find.text('2'), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    final e = engineOf(tester);
    expect(e.valueAt(0), 4);
    // 250ms(+ 시작 프레임 하나) 뒤에는 애니메이션이 없다.
    await tester.pump(const Duration(milliseconds: 266));
    expect(tester.hasRunningAnimations, isFalse);
    // 끝난 그림 = 엔진 상태.
    for (var i = 0; i < 16; i++) {
      final v = e.valueAt(i);
      if (v != 0) expect(find.text('$v'), findsWidgets);
    }
    await unmount(tester);
  });

  testWidgets('애니메이션 줄이기 설정이면 바로 그린다', (tester) async {
    await resumeWith(tester, mergeSave(single));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(engineOf(tester).valueAt(7), 2);
    await unmount(tester);
  });

  testWidgets('목표 숫자 → 카드 → 계속하기 → 계속 둘 수 있고 다시 안 뜸', (tester) async {
    final storage = await resumeWith(
      tester,
      mergeSave([1024, 1024, 0, 0, 2, ...List.filled(11, 0)]),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    // 카드 전에는 입력이 막힌다.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(engineOf(tester).valueAt(0), 2048);
    await waitCard(tester);
    expect(find.text('목표 숫자를 만들었어요'), findsOneWidget);
    expect(find.text('계속해서 더 큰 수를 만들어 봐요'), findsOneWidget);
    expect(find.text('계속하기'), findsOneWidget);
    expect(find.text('여기서 끝내기'), findsOneWidget);
    expect(page(tester).clock.isRunning, isFalse);
    expect((savedState(storage)!)['target'], isTrue);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    expect(find.text('목표 숫자를 만들었어요'), findsNothing);
    expect(page(tester).clock.isRunning, isTrue);
    final before = engineOf(tester).toJson()['grid'];
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(engineOf(tester).toJson()['grid'], isNot(before));
    expect(engineOf(tester).maxTile, 2048);
    await waitCard(tester);
    expect(find.text('목표 숫자를 만들었어요'), findsNothing);
    await unmount(tester);
  });

  testWidgets('목표 카드 전에 멈춤 시트를 열면 계속하기 뒤에 카드가 뜬다', (tester) async {
    await resumeWith(
      tester,
      mergeSave([1024, 1024, 0, 0, 2, ...List.filled(11, 0)]),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.pump(mergeCardDelay * 3);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    expect(find.text('목표 숫자를 만들었어요'), findsNothing);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    await waitCard(tester);
    expect(find.text('목표 숫자를 만들었어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('목표 카드에서 시스템 뒤로 = 계속하기', (tester) async {
    await resumeWith(
      tester,
      mergeSave([1024, 1024, 0, 0, 2, ...List.filled(11, 0)]),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await waitCard(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('목표 숫자를 만들었어요'), findsNothing);
    expect(find.byType(MergePage), findsOneWidget);
    expect(page(tester).isOver, isFalse);
    expect(page(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('여기서 끝내기 → 결과 카드 + 기록 bestScore·bestTile', (tester) async {
    final storage = await resumeWith(
      tester,
      mergeSave([1024, 1024, 0, 0, 2, ...List.filled(11, 0)], score: 100),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await waitCard(tester);
    await tester.tap(find.text('여기서 끝내기'));
    await tester.pumpAndSettle();
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    expect(find.text('2,148'), findsWidgets);
    expect(find.text('최고 점수 2,148 · 가장 큰 수 2,048'), findsOneWidget);
    expect(find.text('다시 하기'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    expect(storage.values.containsKey('save.merge'), isFalse);
    final rec = jsonDecode(storage.values['records.merge']!) as Map;
    final all = (rec['b'] as Map)['all'] as Map;
    expect(all['bestScore'], 2148);
    expect(all['bestTile'], 2048);
    expect(all['played'], 1);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    expect(find.text('이어 하기'), findsNothing);
    expect(find.text('최고 2,148'), findsOneWidget);
  });

  testWidgets('끝 → 300ms 뒤 "게임이 끝났어요" + detail + 다시 하기, 저장 부활 없음', (
    tester,
  ) async {
    final storage = await resumeWith(
      tester,
      mergeSave(almostOver, score: 50),
      seed: overSeed(),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(engineOf(tester).isOver, isTrue);
    expect(page(tester).isOver, isTrue);
    expect(page(tester).clock.isRunning, isFalse);
    await tester.pump();
    expect(storage.values.containsKey('save.merge'), isFalse);
    expect(find.text('게임이 끝났어요'), findsNothing);
    await waitCard(tester);
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    expect(find.text('최고 점수 50 · 가장 큰 수 65,536'), findsOneWidget);
    expect(find.text('다시 하기'), findsOneWidget);
    // 생명주기에도 저장이 살아나지 않는다.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(storage.values.containsKey('save.merge'), isFalse);
    await tester.tap(find.text('다시 하기'));
    await tester.pumpAndSettle();
    final p = page(tester);
    expect(p.isOver, isFalse);
    expect(p.engine.isOver, isFalse);
    expect(p.engine.score, 0);
    expect(p.clock.isRunning, isTrue);
    expect(storage.values.containsKey('save.merge'), isTrue);
    await unmount(tester);
  });

  testWidgets('결과 전(300ms 안)에 뒤로 나가도 기록은 남고 저장은 없다', (tester) async {
    final storage = await resumeWith(
      tester,
      mergeSave(almostOver, score: 50),
      seed: overSeed(),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pump(mergeCardDelay);
    await tester.pumpAndSettle();
    expect(find.byType(MergePage), findsNothing);
    expect(find.text('게임이 끝났어요'), findsNothing);
    expect(storage.values.containsKey('save.merge'), isFalse);
    final rec = jsonDecode(storage.values['records.merge']!) as Map;
    expect(((rec['b'] as Map)['all'] as Map)['bestScore'], 50);
  });

  testWidgets('뒤로 → 저장 → 홈 카드 "· N점" → 이어 하기로 같은 판', (tester) async {
    final storage = await resumeWith(
      tester,
      mergeSave([2, 2, 4, 4, ...List.filled(12, 0)], score: 10),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    final state = engineOf(tester).toJson();
    expect(engineOf(tester).score, 22);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(MergePage), findsNothing);
    expect(savedState(storage), state);
    expect(find.textContaining('22점'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('continue-card')));
    await tester.pumpAndSettle();
    expect(engineOf(tester).toJson(), state);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(page(tester).clock.isRunning, isTrue);
    // 되돌리기 상태도 이어진다.
    expect(undoTap(tester), isNotNull);
    await unmount(tester);
  });

  testWidgets('손상된 저장 → 새 판 + 옛 키 덮어씀', (tester) async {
    final storage = await resumeWith(
      tester,
      mergeSave([
        2, 4, 2, 4, //
        4, 2, 4, 2,
        2, 4, 2, 4,
        4, 2, 4, 2,
      ], score: 100),
    );
    expect(engineOf(tester).score, 0);
    expect(valuesOf(engineOf(tester)).where((v) => v != 0).length, 2);
    final saved = savedState(storage);
    expect(saved, isNotNull);
    expect(MergeEngine.fromJson(saved, random: Random(0)), isNotNull);
    expect(saved!['score'], 0);
    await unmount(tester);
  });

  testWidgets('화면 읽기: 판 value 4줄, 4방향 동작으로 수 두기, 점수 카드 한 번에', (tester) async {
    final handle = tester.ensureSemantics();
    await resumeWith(tester, mergeSave(single));
    final node = tester.getSemantics(find.bySemanticsLabel('숫자 판'));
    final data = node.getSemanticsData();
    expect(
      data.value,
      '1줄: 빈칸, 빈칸, 빈칸, 빈칸\n2줄: 빈칸, 2, 빈칸, 빈칸\n'
      '3줄: 빈칸, 빈칸, 빈칸, 빈칸\n4줄: 빈칸, 빈칸, 빈칸, 빈칸',
    );
    expect(data.customSemanticsActionIds, hasLength(4));
    final id = CustomSemanticsAction.getIdentifier(
      const CustomSemanticsAction(label: '오른쪽으로 밀기'),
    );
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.customAction,
      id,
    );
    await tester.pumpAndSettle();
    expect(engineOf(tester).valueAt(7), 2);
    expect(find.bySemanticsLabel(RegExp(r'^점수\n0$')), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('"2048"이라는 글자가 l10n·화면 어디에도 없다(타일 숫자 제외)', (tester) async {
    for (final f in ['lib/src/l10n/app_en.arb', 'lib/src/l10n/app_ko.arb']) {
      final arb = jsonDecode(File(f).readAsStringSync()) as Map;
      for (final e in arb.entries) {
        if (e.key.startsWith('@')) continue;
        expect('${e.value}'.contains('2048'), isFalse, reason: e.key);
      }
    }
    await resumeWith(
      tester,
      mergeSave([1024, 1024, 0, 0, 2, ...List.filled(11, 0)]),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await waitCard(tester);
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .where((s) => s.contains('2048') || s.contains('2,048'));
    // 타일 하나("2048")와 카드의 점수("2,048")만.
    expect(texts.toSet(), {'2048', '2,048'});
    await unmount(tester);
  });

  testWidgets('영어: 카드 글자와 판 라벨', (tester) async {
    final handle = tester.ensureSemantics();
    await resumeWith(tester, mergeSave(single), locale: const Locale('en'));
    expect(find.text('Score'), findsOneWidget);
    expect(find.text('Best'), findsOneWidget);
    expect(find.text('Swipe to merge equal numbers'), findsOneWidget);
    expect(find.bySemanticsLabel('Number board'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  group('크기·글자 크기·언어에서 넘침 없음', () {
    for (final size in const [Size(393, 852), Size(375, 667), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          testWidgets(
            '${size.width.toInt()}×${size.height.toInt()} ×$scale ${locale.languageCode}',
            (tester) async {
              await pumpGameApp(
                tester,
                storage: MemoryStorage({
                  'save.merge': mergeSave([
                    2, 4, 8, 16, //
                    32, 64, 128, 256,
                    512, 1024, 2048, 4096,
                    8192, 16384, 0, 0,
                  ], score: 123456789),
                }),
                games: mergeGames(),
                locale: locale,
                textScale: scale,
              );
              tester.view.physicalSize = size * 3;
              await tester.pumpAndSettle();
              await tester.ensureVisible(
                find.byKey(const ValueKey('continue-card')),
              );
              await tester.pumpAndSettle();
              await tester.tap(find.byKey(const ValueKey('continue-card')));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              final b = tester.getRect(board);
              expect(b.width, closeTo(b.height, 0.001));
              expect(b.right, lessThanOrEqualTo(size.width));
              expect(
                tester.getRect(find.byKey(const ValueKey('merge-undo'))).bottom,
                lessThanOrEqualTo(size.height),
              );
              await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              await unmount(tester);
            },
          );
        }
      }
    }
  });

  test('판 크기 계산: 360 → 여백 9·간격 9·타일 78.75', () {
    final g = mergeGeometry(360);
    expect(g.pad, 9);
    expect(g.gap, 9);
    expect(g.tile, 78.75);
  });
}
