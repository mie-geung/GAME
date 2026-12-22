import 'dart:convert';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/games/solitaire/cards.dart';
import 'package:game/src/games/solitaire/solitaire_board.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/solitaire_fixtures.dart';

/// 솔리테어만 켠 게임 목록. 섞기는 [seed]로 고정한다.
List<GameInfo> solitaireGames({int seed = 1}) {
  final base = findGame(gameRegistry, GameId.solitaire)!;
  return [
    GameInfo(
      id: GameId.solitaire,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) =>
          SolitairePage(launch: launch, random: Random(seed)),
    ),
  ];
}

SolitairePageState page(WidgetTester tester) =>
    tester.state<SolitairePageState>(find.byType(SolitairePage));

SolitaireEngine engineOf(WidgetTester tester) => page(tester).engine;

Finder cardFinder(int id) => find.byKey(Key('card-$id'));

Finder pileFinder(int pile) => find.byKey(Key('pile-$pile'));

Map<String, Object?>? savedJson(MemoryStorage s) {
  final raw = s.values['save.solitaire'];
  if (raw == null) return null;
  return (jsonDecode(raw) as Map).cast<String, Object?>();
}

/// 카드의 보이는 윗부분(가려지지 않은 곳)을 누른다.
Future<void> tapCard(WidgetTester tester, int id) async {
  final r = tester.getRect(cardFinder(id));
  await tester.tapAt(Offset(r.center.dx, r.top + 5));
  await tester.pumpAndSettle();
}

Future<MemoryStorage> startNew(WidgetTester tester, {int seed = 1}) async {
  final storage = MemoryStorage();
  await pumpGameApp(
    tester,
    storage: storage,
    games: solitaireGames(seed: seed),
  );
  await tester.tap(find.text('솔리테어').first);
  await tester.pumpAndSettle();
  return storage;
}

Future<MemoryStorage> startSaved(
  WidgetTester tester,
  Map<String, Object?> state, {
  int elapsedMs = 61000,
  double textScale = 1.0,
}) async {
  final storage = MemoryStorage({
    'save.solitaire': saveJson(
      'solitaire',
      elapsedMs: elapsedMs,
      progress: {'kind': 'cardsLeft', 'value': 40},
      state: state,
    ),
  });
  await pumpGameApp(
    tester,
    storage: storage,
    games: solitaireGames(),
    textScale: textScale,
  );
  await tester.tap(find.byKey(const ValueKey('continue-card')));
  await tester.pumpAndSettle();
  return storage;
}

/// 뒷면 없는 거의 끝난 판(자동 정리 가능): 클로버 Q·K만 남음.
Map<String, Object?> nearlyWon() => solitaireState(
  cols: ['Kc', '', '', '', '', '', ''],
  found: [13, 13, 13, 11],
  stock: '',
  waste: 'Qc',
  moves: 90,
);

void main() {
  testWidgets('새 판: 정보 줄 "이동 0", 시간, 안내, 카드 52장, 저장', (tester) async {
    final storage = await startNew(tester);
    expect(find.text('이동 0'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('카드를 누르면 갈 수 있는 곳으로 옮겨요'), findsOneWidget);
    for (var id = 0; id < 52; id++) {
      expect(cardFinder(id), findsOneWidget);
    }
    expect(page(tester).clock.isRunning, isTrue);
    final save = savedJson(storage)!;
    expect(save['difficulty'], isNull);
    expect(save['progress'], {'kind': 'cardsLeft', 'value': 52});
    expect(
      (save['state']! as Map)['cols'],
      jsonDecode(jsonEncode(engineOf(tester).toJson()['cols'])),
    );
    // 자동 정리 버튼은 뒷면이 있으니 없다. 되돌리기는 꺼져 있다.
    expect(find.text('자동 정리'), findsNothing);
    final undo = tester.widget<InkWell>(
      find.descendant(
        of: find.byKey(const ValueKey('solitaire-undo')),
        matching: find.byType(InkWell),
      ),
    );
    expect(undo.onTap, isNull);
    await unmount(tester);
  });

  testWidgets('실제 레지스트리로도 열린다(난이도 시트 없음)', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage());
    await tester.tap(find.text('솔리테어').first);
    await tester.pumpAndSettle();
    expect(find.byType(SolitairePage), findsOneWidget);
    expect(find.text('시작하기'), findsNothing);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('Figma 14 크기: 393 폭 카드 ≈46×66, 열 x 16, 열 간격', (tester) async {
    await startNew(tester);
    final e = engineOf(tester);
    final c0 = tester.getRect(cardFinder(e.column(0).first));
    expect(c0.width, closeTo(46.13, 0.05));
    expect(c0.height, closeTo(66.2, 0.1));
    expect(c0.left, closeTo(16, 0.01));
    final c1 = tester.getRect(cardFinder(e.column(1).first));
    expect(c1.left - c0.right, closeTo(6.35, 0.05));
    // 열 6: 뒷면 간격 12, 앞면(맨 위)은 6번째 뒷면 아래 12.
    final col6 = e.column(6);
    final y0 = tester.getTopLeft(cardFinder(col6[0])).dy;
    final y1 = tester.getTopLeft(cardFinder(col6[1])).dy;
    expect(y1 - y0, closeTo(12.04, 0.05));
    // 윗줄과 열 사이 24.
    final stockRect = tester.getRect(pileFinder(SolitaireEngine.stock));
    expect(y0 - stockRect.bottom, closeTo(24.07, 0.05));
    // 모으는 곳은 3~6번 자리.
    final f0 = tester.getRect(pileFinder(SolitaireEngine.foundation0));
    expect(f0.left, closeTo(c0.left + 3 * (c1.left - c0.left), 0.01));
    await unmount(tester);
  });

  testWidgets('덱 탭 → 버림 + 이동 +1 + 저장, 빈 덱 탭 → 다시 뒤집기', (tester) async {
    final storage = await startNew(tester);
    final e = engineOf(tester);
    final top = e.stockCards.last;
    await tester.tapAt(tester.getCenter(pileFinder(SolitaireEngine.stock)));
    await tester.pumpAndSettle();
    expect(e.wasteCards, [top]);
    expect(find.text('이동 1'), findsOneWidget);
    expect((savedJson(storage)!['state']! as Map)['waste'], [top]);
    // 버림 자리에 그 카드가 있다.
    expect(
      tester.getRect(cardFinder(top)),
      tester.getRect(pileFinder(SolitaireEngine.waste)),
    );
    for (var i = 0; i < 23; i++) {
      page(tester).drawStock();
    }
    await tester.pumpAndSettle();
    expect(e.stockCards, isEmpty);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    await tester.tapAt(tester.getCenter(pileFinder(SolitaireEngine.stock)));
    await tester.pumpAndSettle();
    expect(e.wasteCards, isEmpty);
    expect(e.stockCards.length, 24);
    expect(find.text('이동 25'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('카드 탭 → 모으는 곳으로 자동 이동 + 저장(progress cardsLeft)', (tester) async {
    final storage = await startSaved(
      tester,
      solitaireState(cols: ['9c', 'Ah', '', '', '', '', '']),
    );
    await tapCard(tester, card('Ah'));
    final e = engineOf(tester);
    expect(e.foundationCount(Suit.heart), 1);
    expect(
      tester.getRect(cardFinder(card('Ah'))),
      tester.getRect(pileFinder(fnd(Suit.heart))),
    );
    expect(savedJson(storage)!['progress'], {'kind': 'cardsLeft', 'value': 51});
    expect(find.text('이동 1'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('카드 탭 → 열로 자동 이동, 대상 없으면 그대로', (tester) async {
    final storage = await startSaved(
      tester,
      solitaireState(cols: ['9c', '8h', '3s', '', '', '', '']),
    );
    final before = storage.values['save.solitaire'];
    await tapCard(tester, card('3s'));
    expect(storage.values['save.solitaire'], before);
    expect(find.text('이동 0'), findsOneWidget);
    await tapCard(tester, card('8h'));
    expect(engineOf(tester).column(0), cards('9c 8h'));
    expect(find.text('이동 1'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('끌어서 놓기: 맞는 열이면 옮기고, 틀린 곳이면 제자리', (tester) async {
    await startSaved(
      tester,
      solitaireState(cols: ['9c', '8h', '5s', '', '', '', '']),
    );
    final e = engineOf(tester);
    final start = tester.getRect(cardFinder(card('8h')));
    // 틀린 곳(5s 위) → 제자리로 돌아감.
    final to5 = tester.getRect(cardFinder(card('5s'))).center - start.center;
    await tester.dragFrom(start.center, to5);
    await tester.pumpAndSettle();
    expect(e.column(1), cards('8h'));
    expect(tester.getRect(cardFinder(card('8h'))), start);
    // 맞는 곳(9c 위) → 옮김.
    final to9 = tester.getRect(cardFinder(card('9c'))).center - start.center;
    await tester.dragFrom(start.center, to9 + const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(e.column(0), cards('9c 8h'));
    expect(e.moves, 1);
    // 놓인 자리: 9c 아래 24.
    expect(
      tester.getTopLeft(cardFinder(card('8h'))).dy -
          tester.getTopLeft(cardFinder(card('9c'))).dy,
      closeTo(24.07, 0.05),
    );
    await unmount(tester);
  });

  testWidgets('모으는 곳에서 끌어 열로(끌기로만)', (tester) async {
    await startSaved(
      tester,
      solitaireState(cols: ['3c', '', '', '', '', '', ''], found: [2, 0, 0, 0]),
    );
    final e = engineOf(tester);
    final from = tester.getRect(cardFinder(card('2h'))).center;
    final to =
        tester.getRect(cardFinder(card('3c'))).center + const Offset(0, 20);
    await tester.dragFrom(from, to - from);
    await tester.pumpAndSettle();
    expect(e.column(0), cards('3c 2h'));
    expect(e.foundationCount(Suit.heart), 1);
    // 모으는 곳 카드 탭은 아무 일 없음.
    await tester.tapAt(tester.getCenter(pileFinder(fnd(Suit.heart))));
    await tester.pumpAndSettle();
    expect(e.foundationCount(Suit.heart), 1);
    await unmount(tester);
  });

  testWidgets('되돌리기: 켜짐/꺼짐, 누르면 이전 상태 + 저장', (tester) async {
    final storage = await startNew(tester);
    final e = engineOf(tester);
    final before = jsonEncode(e.toJson()['stock']);
    await tester.tapAt(tester.getCenter(pileFinder(SolitaireEngine.stock)));
    await tester.pumpAndSettle();
    expect(e.canUndo, isTrue);
    await tester.tap(find.byKey(const ValueKey('solitaire-undo')));
    await tester.pumpAndSettle();
    expect(jsonEncode(e.toJson()['stock']), before);
    expect(e.wasteCards, isEmpty);
    expect(find.text('이동 1'), findsOneWidget); // 이동 수는 그대로
    expect(jsonEncode((savedJson(storage)!['state']! as Map)['stock']), before);
    expect(e.canUndo, isFalse);
    // 키보드 U/덱 D
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pumpAndSettle();
    expect(e.wasteCards.length, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyU);
    await tester.pumpAndSettle();
    expect(e.wasteCards, isEmpty);
    await unmount(tester);
  });

  testWidgets('자동 정리: 버튼 → 600ms 뒤 "이겼어요" + 기록 + 저장 삭제', (tester) async {
    final storage = await startSaved(tester, nearlyWon(), elapsedMs: 300000);
    expect(find.text('자동 정리'), findsOneWidget);
    await tester.tap(find.text('자동 정리'));
    await tester.pump();
    expect(page(tester).isOver, isTrue);
    expect(storage.values.containsKey('save.solitaire'), isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('이겼어요'), findsNothing);
    await tester.pump(solitaireResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    final rec = jsonDecode(storage.values['records.solitaire']!) as Map;
    final b = (rec['b'] as Map)['all'] as Map;
    expect(b['wins'], 1);
    expect(b['bestMs'], greaterThanOrEqualTo(300000));
    expect(b['fewestMoves'], 92);
    expect(find.textContaining('이동 92 · 가장 빠른'), findsOneWidget);
    // 결과 '새 게임' → 바로 새 판(05 시트 없음).
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('시작하기'), findsNothing);
    expect(page(tester).isOver, isFalse);
    expect(engineOf(tester).cardsLeft, 52);
    expect(find.text('이동 0'), findsOneWidget);
    expect(savedJson(storage), isNotNull);
    await unmount(tester);
  });

  testWidgets('마지막 카드를 탭해 이겨도 결과가 뜬다, 끝난 판은 저장되지 않음', (tester) async {
    final storage = await startSaved(
      tester,
      solitaireState(
        cols: ['Kc', '', '', '', '', '', ''],
        found: [13, 13, 13, 12],
        stock: '',
      ),
    );
    await tapCard(tester, card('Kc'));
    expect(page(tester).isOver, isTrue);
    expect(storage.values.containsKey('save.solitaire'), isFalse);
    // 앱이 가려져도 끝난 판은 저장되지 않는다.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(storage.values.containsKey('save.solitaire'), isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(solitaireResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsOneWidget);
    expect(find.text('멈춤'), findsNothing);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    expect(find.byType(SolitairePage), findsNothing);
    expect(find.text('이어 하기'), findsNothing);
    await unmount(tester);
  });

  testWidgets('결과 지연 중 뒤로 → 카드 없이 기록만', (tester) async {
    final storage = await startSaved(tester, nearlyWon());
    await tester.tap(find.text('자동 정리'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pump(solitaireResultDelay);
    await tester.pumpAndSettle();
    expect(find.byType(SolitairePage), findsNothing);
    expect(find.text('이겼어요'), findsNothing);
    final rec = jsonDecode(storage.values['records.solitaire']!) as Map;
    expect(((rec['b'] as Map)['all'] as Map)['wins'], 1);
    expect(storage.values.containsKey('save.solitaire'), isFalse);
    await unmount(tester);
  });

  testWidgets('결과 지연 중 규칙 시트가 열리면 닫힌 뒤 결과 카드', (tester) async {
    await startSaved(tester, nearlyWon());
    await tester.tap(find.text('자동 정리'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    await tester.pump(solitaireResultDelay * 2);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsNothing);
    await tester.tapAt(const Offset(200, 100)); // 시트 바깥
    await tester.pumpAndSettle();
    await tester.pump(solitaireResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsOneWidget);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    await unmount(tester);
  });

  testWidgets('뒤로 → 저장 → 홈 카드 "남은 카드 N장" → 이어 하면 같은 판', (tester) async {
    final storage = await startNew(tester);
    await tester.tapAt(tester.getCenter(pileFinder(SolitaireEngine.stock)));
    await tester.pumpAndSettle();
    final cols = jsonEncode(engineOf(tester).toJson());
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.text('이어 하기'), findsOneWidget);
    expect(find.textContaining('남은 카드 52장'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('continue-card')));
    await tester.pumpAndSettle();
    expect(jsonEncode(engineOf(tester).toJson()), cols);
    expect(find.text('이동 1'), findsOneWidget);
    expect(page(tester).clock.isRunning, isTrue);
    expect(savedJson(storage), isNotNull);
    await unmount(tester);
  });

  testWidgets('손상된 저장 → 지우고 새 판', (tester) async {
    final bad = solitaireState(cols: ['9c', '', '', '', '', '', ''])
      ..['found'] = [14, 0, 0, 0];
    final storage = await startSaved(tester, bad);
    expect(find.byType(SolitairePage), findsOneWidget);
    expect(engineOf(tester).cardsLeft, 52);
    expect(engineOf(tester).stockCards.length, 24);
    final save = savedJson(storage)!;
    expect(save['progress'], {'kind': 'cardsLeft', 'value': 52});
    expect(save['elapsedMs'], lessThan(61000));
    await unmount(tester);
  });

  testWidgets('19장 열(뒷면 6 + K~A)이 판 안에 들어간다(375×667, 글자 1.3)', (tester) async {
    final storage = MemoryStorage({
      'save.solitaire': saveJson(
        'solitaire',
        progress: null,
        state: solitaireState(
          cols: [
            '',
            '',
            '',
            '',
            '',
            '',
            '2c 3c 4c 5c 6c 7c Kh Qs Jh 10s 9h 8s 7h 6s 5h 4s 3h 2s Ah',
          ],
          down: [0, 0, 0, 0, 0, 0, 6],
        ),
      ),
    });
    for (final (w, h) in [(393.0, 852.0), (375.0, 667.0), (320.0, 568.0)]) {
      await pumpGameApp(
        tester,
        storage: storage,
        games: solitaireGames(),
        textScale: 1.3,
      );
      tester.view.physicalSize = Size(w * 3, h * 3);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('continue-card')));
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(SolitaireBoard));
      final last = tester.getRect(cardFinder(card('Ah')));
      expect(last.bottom, lessThanOrEqualTo(board.bottom + 0.01), reason: '$w');
      // 숫자가 보이게 위 카드 간격은 2 이상.
      final y1 = tester.getTopLeft(cardFinder(card('2s'))).dy;
      expect(last.top - y1, greaterThanOrEqualTo(2), reason: '$w');
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      await unmount(tester);
    }
  });

  testWidgets('화면 읽기: 카드·자리 라벨과 onTap', (tester) async {
    final handle = tester.ensureSemantics();
    await startSaved(
      tester,
      solitaireState(
        cols: ['9c', 'Ah', '3d 5s', '', '', '', ''],
        down: [0, 0, 1, 0, 0, 0, 0],
        found: [0, 1, 0, 0],
      ),
    );
    expect(find.bySemanticsLabel('카드 판'), findsOneWidget);
    expect(find.bySemanticsLabel('클로버 9'), findsOneWidget);
    expect(find.bySemanticsLabel('뒷면 카드'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^덱, \d+장$')), findsOneWidget);
    expect(find.bySemanticsLabel('하트 모으는 곳, 비어 있음'), findsOneWidget);
    expect(find.bySemanticsLabel('스페이드 모으는 곳, 스페이드 에이스'), findsOneWidget);
    expect(find.bySemanticsLabel('4열, 비어 있음'), findsOneWidget);
    // 시맨틱 탭으로 자동 이동.
    final node = tester.getSemantics(find.bySemanticsLabel('하트 에이스'));
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(engineOf(tester).foundationCount(Suit.heart), 1);
    // 덱 시맨틱 탭 → 넘김 → 버림 라벨.
    final stock = tester.getSemantics(find.bySemanticsLabel(RegExp(r'^덱, ')));
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      stock.id,
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('넘긴 카드'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('영어: 정보 줄 "Moves 0", 카드 라벨 "9 of clubs"', (tester) async {
    final handle = tester.ensureSemantics();
    final storage = MemoryStorage({
      'save.solitaire': saveJson(
        'solitaire',
        progress: null,
        state: solitaireState(cols: ['9c', 'Kh', '', '', '', '', '']),
      ),
    });
    await pumpGameApp(
      tester,
      storage: storage,
      games: solitaireGames(),
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const ValueKey('continue-card')));
    await tester.pumpAndSettle();
    expect(find.text('Moves 0'), findsOneWidget);
    expect(find.bySemanticsLabel('9 of clubs'), findsOneWidget);
    expect(find.bySemanticsLabel('King of hearts'), findsOneWidget);
    expect(find.text('Auto finish'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('카드 그림: 무늬 글자 없이 SuitPainter, 빨강/검정 색', (tester) async {
    await startSaved(
      tester,
      solitaireState(cols: ['9c', 'Kh', '', '', '', '', '']),
    );
    final red = tester.widget<CardView>(
      find.descendant(
        of: cardFinder(card('Kh')),
        matching: find.byType(CardView),
      ),
    );
    expect(red.faceUp, isTrue);
    expect(red.showBigSuit, isTrue);
    final painters = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: cardFinder(card('Kh')),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((p) => p.painter)
        .whereType<SuitPainter>()
        .toList();
    expect(painters.length, 2);
    expect(painters.every((p) => p.suit == Suit.heart), isTrue);
    expect(find.text('K'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    await unmount(tester);
  });

  group('크기·글자 크기·언어에서 넘침 없음', () {
    for (final size in const [Size(393, 852), Size(375, 667), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          for (final open in const [false, true]) {
            testWidgets('${size.width.toInt()}×${size.height.toInt()} ×$scale '
                '${locale.languageCode} ${open ? '자동 정리' : '긴 열'}', (
              tester,
            ) async {
              final state = open
                  ? solitaireState(
                      cols: ['Kh Qs Jh', '9c', '', '', '', '', 'Kc'],
                      waste: '8d',
                    )
                  : solitaireState(
                      cols: [
                        '',
                        '',
                        '',
                        '',
                        '',
                        '',
                        '2c 3c 4c 5c 6c 7c Kh Qs Jh 10s 9h 8s 7h 6s 5h 4s 3h 2s Ah',
                      ],
                      down: [0, 0, 0, 0, 0, 0, 6],
                    );
              await pumpGameApp(
                tester,
                storage: MemoryStorage({
                  'save.solitaire': saveJson(
                    'solitaire',
                    progress: null,
                    state: state,
                  ),
                }),
                games: solitaireGames(),
                locale: locale,
                textScale: scale,
              );
              tester.view.physicalSize = size * 3;
              await tester.pumpAndSettle();
              await tester.tap(find.byKey(const ValueKey('continue-card')));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              final board = tester.getRect(find.byType(SolitaireBoard));
              for (var id = 0; id < 52; id++) {
                final r = tester.getRect(cardFinder(id));
                if (r.isEmpty) continue;
                expect(r.right, lessThanOrEqualTo(size.width - 15.9));
                expect(r.bottom, lessThanOrEqualTo(board.bottom + 0.01));
              }
              final undo = tester.getRect(
                find.byKey(const ValueKey('solitaire-undo')),
              );
              expect(undo.bottom, lessThanOrEqualTo(size.height));
              if (open) {
                expect(
                  find.byKey(const ValueKey('solitaire-auto')),
                  findsOneWidget,
                );
              }
              await unmount(tester);
            });
          }
        }
      }
    }
  });
}
