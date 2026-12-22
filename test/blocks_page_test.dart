import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_board.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:game/src/games/blocks/blocks_pieces.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/widgets/game_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'support/blocks_fixtures.dart';
import 'support/harness.dart';

/// 블록 내리기만 켠 게임 목록. 조각 순서는 [seed]로 고정한다.
List<GameInfo> blocksGames({int seed = 1}) {
  final base = findGame(gameRegistry, GameId.blocks)!;
  return [
    GameInfo(
      id: GameId.blocks,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) => BlocksPage(launch: launch, random: Random(seed)),
    ),
  ];
}

/// 프레임(16ms)씩 [ms]만큼 시간을 흘린다. Ticker가 도는 동안
/// `pumpAndSettle`은 끝나지 않으므로 이것을 쓴다.
Future<void> advance(WidgetTester tester, int ms) async {
  var left = ms;
  while (left > 0) {
    final step = min(16, left);
    await tester.pump(Duration(milliseconds: step));
    left -= step;
  }
}

/// 홈 → 블록 내리기(새 판 또는 이어 하기).
Future<void> openBlocks(WidgetTester tester, {String name = '블록 내리기'}) async {
  // 이름은 그 언어로 보이고, 가운데 START로 연다.
  await showHomeGame(tester, GameId.blocks);
  expect(find.text(name), findsWidgets);
  // 새 판은 바로 시간이 흐르므로 pumpAndSettle 없이 START만 누른다.
  final start = find.byKey(const ValueKey('home-start-blocks'));
  await tester.ensureVisible(start);
  await tester.pumpAndSettle();
  await tester.tap(start);
  await tester.pump();
  await advance(tester, 600);
}

Future<MemoryStorage> startGame(
  WidgetTester tester, {
  int seed = 1,
  MemoryStorage? storage,
}) async {
  final s = storage ?? MemoryStorage();
  await pumpGameApp(
    tester,
    storage: s,
    games: blocksGames(seed: seed),
  );
  await openBlocks(tester);
  return s;
}

void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

BlocksPageState page(WidgetTester tester) =>
    tester.state<BlocksPageState>(find.byType(BlocksPage));

BlocksEngine engineOf(WidgetTester tester) => page(tester).engine;

Finder button(String name) => find.byKey(ValueKey('blocks-$name'));

final Finder board = find.byKey(const ValueKey('blocks-board'));

/// 저장된 state.
Map<String, Object?>? savedState(MemoryStorage s) {
  final raw = s.values['save.blocks'];
  if (raw == null) return null;
  return ((jsonDecode(raw) as Map)['state'] as Map).cast<String, Object?>();
}

/// 떨어뜨리기를 눌러 새 조각(떨어짐 누적 0)으로 맞춘다.
Future<void> freshPiece(WidgetTester tester) async {
  await tester.tap(button('hardDrop'));
  await tester.pump();
}

/// 돌릴 수 있는 조각(o·plus 아님)이 나올 때까지 떨어뜨린다.
Future<void> rotatablePiece(WidgetTester tester) async {
  await freshPiece(tester);
  while (isSymmetric(engineOf(tester).kind)) {
    await freshPiece(tester);
  }
}

/// 게임이 바로 끝나는 저장(다음 조각 o가 나올 자리가 막힘).
String overSave() => saveJson(
  'blocks',
  elapsedMs: 5000,
  progress: {'kind': 'score', 'value': 0},
  state: blocksState(
    kind: 'i3',
    r: 1,
    x: 7,
    next: ['o', 't'],
    rows: {1: '000100000'},
  ),
);

/// 이어 하기 → 04 시트 → 계속하기.
Future<void> resumeAndContinue(WidgetTester tester) async {
  await tapHomeStart(tester, GameId.blocks);
  await tester.pumpAndSettle();
  expect(find.text('잠시 멈췄어요'), findsOneWidget);
  await tester.tap(find.text('계속하기'));
  await tester.pump();
  await advance(tester, 400);
}

void main() {
  testWidgets('새 게임: Figma 11 구성, 정보 줄(시간) 없음, 바로 저장', (tester) async {
    final storage = await startGame(tester);
    expect(find.byType(BlocksPage), findsOneWidget);
    for (final t in [
      '다음',
      '점수',
      '줄',
      '단계',
      '왼쪽',
      '돌리기',
      '오른쪽',
      '내리기',
      '떨어뜨리기',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('판을 밀거나 눌러도 움직여요'), findsOneWidget);
    expect(find.text('00:00'), findsNothing);
    // 393 폭에서 칸 30: 판 270×480, 위 막대 아래 20(y 68), x 16.
    expect(tester.getSize(board), const Size(270, 480));
    expect(tester.getTopLeft(board), const Offset(16, 68));
    // 버튼: 지름 60, 판 아래 48.
    final left = find.descendant(
      of: button('left'),
      matching: find.byType(Container),
    );
    expect(tester.getSize(left.first), const Size(60, 60));
    expect(tester.getTopLeft(left.first).dy, 68 + 480 + 48);
    expect(tester.getTopLeft(button('left')).dx, 16);
    expect(tester.getTopRight(button('hardDrop')).dx, 393 - 16);
    final save = jsonDecode(storage.values['save.blocks']!) as Map;
    expect(save['difficulty'], isNull);
    expect(save['progress'], {'kind': 'score', 'value': 0});
    expect(engineOf(tester).isOver, isFalse);
    await unmount(tester);
  });

  testWidgets('실제 레지스트리로도 열린다', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage());
    await openBlocks(tester);
    expect(find.byType(BlocksPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('중력: 새 조각은 800ms 뒤 한 칸 내려간다', (tester) async {
    await startGame(tester);
    await freshPiece(tester);
    final y0 = engineOf(tester).y;
    await advance(tester, 784);
    expect(engineOf(tester).y, y0);
    await advance(tester, 16);
    expect(engineOf(tester).y, y0 + 1);
    await unmount(tester);
  });

  testWidgets('왼쪽 1번 = 한 칸, 누르고 있으면 170ms 뒤 반복, 떼면 멈춤', (tester) async {
    await startGame(tester);
    await freshPiece(tester);
    final x0 = engineOf(tester).x;
    await tester.tap(button('left'));
    await tester.pump();
    expect(engineOf(tester).x, x0 - 1);
    final g = await tester.startGesture(tester.getCenter(button('right')));
    await tester.pump();
    expect(engineOf(tester).x, x0);
    await advance(tester, 160);
    expect(engineOf(tester).x, x0);
    await advance(tester, 16); // 176ms
    expect(engineOf(tester).x, x0 + 1);
    await advance(tester, 48); // 224ms
    expect(engineOf(tester).x, x0 + 2);
    await g.up();
    await advance(tester, 300);
    expect(engineOf(tester).x, x0 + 2);
    await unmount(tester);
  });

  testWidgets('내리기 누르고 있기: 반복하고 점수가 칸마다 1', (tester) async {
    await startGame(tester);
    await freshPiece(tester);
    final e = engineOf(tester);
    final y0 = e.y;
    final s0 = e.score;
    final g = await tester.startGesture(tester.getCenter(button('softDrop')));
    await advance(tester, 224);
    await g.up();
    await tester.pump();
    expect(e.y, y0 + 3);
    expect(e.score, s0 + 3);
    expect(find.text('${s0 + 3}'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('돌리기 버튼, 떨어뜨리기 버튼(점수 표시)', (tester) async {
    await startGame(tester);
    await rotatablePiece(tester);
    final e = engineOf(tester);
    final r0 = e.rotation;
    await tester.tap(button('rotate'));
    await tester.pump();
    expect(e.rotation, (r0 + 1) % 4);
    final locks = e.lockCount;
    final s0 = e.score;
    await tester.tap(button('hardDrop'));
    await tester.pump();
    expect(e.lockCount, locks + 1);
    expect(e.score, greaterThan(s0));
    expect(find.text('${e.score}'), findsOneWidget);
    // 놓일 때 저장된다.
    await unmount(tester);
  });

  testWidgets('놓일 때마다 저장된다(progress score)', (tester) async {
    final storage = await startGame(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    final e = engineOf(tester);
    final save = jsonDecode(storage.values['save.blocks']!) as Map;
    expect(save['progress'], {'kind': 'score', 'value': e.score});
    expect(savedState(storage), e.toJson());
    await unmount(tester);
  });

  testWidgets('판 탭 = 돌리기, 가로 끌기 = 칸 이동, 아래로 빠르게 = 떨어뜨리기', (tester) async {
    await startGame(tester);
    await rotatablePiece(tester);
    final e = engineOf(tester);
    final r0 = e.rotation;
    await tester.tap(board);
    await tester.pump();
    expect(e.rotation, (r0 + 1) % 4);
    final x0 = e.x;
    await tester.drag(board, const Offset(-65, 0));
    await tester.pump();
    expect(e.x, x0 - 2);
    await tester.drag(board, const Offset(35, 4));
    await tester.pump();
    expect(e.x, x0 - 1);
    // 느리게 아래로 끌기는 무시.
    final y0 = e.y;
    final locks = e.lockCount;
    await tester.timedDrag(
      board,
      const Offset(0, 100),
      const Duration(seconds: 1),
    );
    await tester.pump();
    expect(e.lockCount, locks);
    expect(e.y, greaterThanOrEqualTo(y0));
    await tester.fling(board, const Offset(0, 200), 2000);
    await tester.pump();
    expect(e.lockCount, locks + 1);
    await unmount(tester);
  });

  testWidgets('키보드: ←/→ 이동, ↑·X 돌리기, ↓ 내리기, Space 떨어뜨리기, Esc 멈춤', (
    tester,
  ) async {
    await startGame(tester);
    await rotatablePiece(tester);
    final e = engineOf(tester);
    final x0 = e.x;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(e.x, x0 - 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(e.x, x0 + 1);
    final r0 = e.rotation;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(e.rotation, (r0 + 1) % 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.pump();
    expect(e.rotation, (r0 + 2) % 4);
    final y0 = e.y;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(e.y, y0 + 1);
    final locks = e.lockCount;
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(e.lockCount, locks + 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    await advance(tester, 400);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  group('M5 B-3: 위 막대 버튼에 포커스가 있어도 키는 게임으로', () {
    /// 위 막대 버튼([tooltip])에 키보드 포커스를 둔다(Tab으로 옮긴 것과 같음).
    Future<void> focusBar(WidgetTester tester, String tooltip) async {
      final icon = find.descendant(
        of: find.byTooltip(tooltip),
        matching: find.byWidgetPredicate((w) => w is Icon || w is GameIcon),
      );
      final node = Focus.of(tester.element(icon.first));
      node.requestFocus();
      await tester.pump();
      expect(node.hasPrimaryFocus, isTrue, reason: '$tooltip 버튼에 포커스');
    }

    testWidgets('멈춤 버튼 포커스 + Space → 떨어뜨리기(시트 없음), Enter → 멈춤 시트', (
      tester,
    ) async {
      await startGame(tester);
      await freshPiece(tester);
      final e = engineOf(tester);
      await focusBar(tester, '멈춤');
      final locks = e.lockCount;
      final score = e.score;
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(e.lockCount, locks + 1);
      expect(e.score, greaterThan(score));
      expect(find.text('잠시 멈췄어요'), findsNothing);
      // Enter는 게임이 쓰지 않으므로 포커스된 버튼이 눌린다.
      await focusBar(tester, '멈춤');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsOneWidget);
      // 시트 안의 Space는 시트 버튼(게임 키가 아님): 포커스된 '계속하기'.
      final locks2 = e.lockCount;
      final cont = Focus.of(tester.element(find.text('계속하기')));
      cont.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      // 다시 달리므로 pumpAndSettle 대신 시트가 닫히는 시간만 흘린다.
      await tester.pump();
      expect(e.lockCount, locks2, reason: '시트의 Space는 조각을 떨어뜨리지 않음');
      await advance(tester, 400);
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expect(e.lockCount, locks2, reason: '시트의 Space는 조각을 떨어뜨리지 않음');
      await unmount(tester);
    });

    testWidgets('규칙 버튼 포커스 + 화살표 → 조각 이동(규칙 시트 안 열림)', (tester) async {
      await startGame(tester);
      await rotatablePiece(tester);
      final e = engineOf(tester);
      await focusBar(tester, '규칙 보기');
      final x0 = e.x;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(e.x, x0 - 1);
      final r0 = e.rotation;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(e.rotation, (r0 + 1) % 4);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('알겠어요'), findsNothing, reason: '규칙 시트(03)가 열리지 않음');
      await focusBar(tester, '뒤로');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      // 뒤로 버튼이 눌리지 않았다(아직 블록 화면).
      expect(find.byType(BlocksPage), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('‖ → 04 시트 동안 조각이 그대로, 계속하기 → 다시 떨어진다', (tester) async {
    await startGame(tester);
    final e = engineOf(tester);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    final y0 = e.y;
    final rev = e.revision;
    await advance(tester, 3000);
    expect(e.y, y0);
    expect(e.revision, rev);
    expect(page(tester).clock.isRunning, isFalse);
    // 버튼·키도 먹지 않는다(시트가 덮고 있지만 키는 확인).
    page(tester).act(BlocksAction.left);
    expect(e.revision, rev);
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    await advance(tester, 1200);
    expect(e.revision, greaterThan(rev));
    await unmount(tester);
  });

  testWidgets('‖ → 새 게임 → 새 판이 바로 달린다(난이도 시트 없음)', (tester) async {
    final storage = await startGame(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    final old = engineOf(tester);
    expect(old.score, greaterThan(0));
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pump();
    await advance(tester, 400);
    expect(find.text('난이도를 골라요'), findsNothing);
    final fresh = engineOf(tester);
    expect(fresh, isNot(same(old)));
    expect(fresh.score, 0);
    expect(page(tester).clock.isRunning, isTrue);
    expect(savedState(storage)!['score'], 0);
    final rev = fresh.revision;
    await advance(tester, 900);
    expect(fresh.revision, greaterThan(rev));
    await unmount(tester);
  });

  testWidgets('? 규칙 시트 동안에도 멈춘다', (tester) async {
    await startGame(tester);
    final e = engineOf(tester);
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    expect(find.text('블록 내리기 규칙'), findsOneWidget);
    final rev = e.revision;
    await advance(tester, 2000);
    expect(e.revision, rev);
    await tester.tap(find.text('알겠어요'));
    await tester.pump();
    await advance(tester, 1200);
    expect(e.revision, greaterThan(rev));
    await unmount(tester);
  });

  testWidgets('생명주기 inactive만 → 멈춤 + 저장 → resumed → 04 시트', (tester) async {
    final storage = await startGame(tester);
    final e = engineOf(tester);
    await tester.tap(button('left'));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(page(tester).clock.isRunning, isFalse);
    expect(savedState(storage), e.toJson());
    final rev = e.revision;
    await advance(tester, 2000);
    expect(e.revision, rev);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('생명주기 hidden → 저장, 돌아오면 04 시트', (tester) async {
    final storage = await startGame(tester);
    final e = engineOf(tester);
    await tester.tap(button('right'));
    await tester.pump();
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    await tester.pump();
    expect(savedState(storage), e.toJson());
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('뒤로 → 저장 → 홈 카드 "· N점" → 이어 하기는 04 시트부터, 같은 판', (tester) async {
    final storage = await startGame(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    await tester.tap(button('hardDrop'));
    await tester.pump();
    await tester.tap(button('left'));
    await tester.pump();
    final before = engineOf(tester).toJson();
    final score = engineOf(tester).score;
    final y0 = engineOf(tester).y;
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(BlocksPage), findsNothing);
    expect(savedState(storage), before);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);
    expect(find.textContaining('$score점'), findsOneWidget);

    await tapHomeResume(tester, GameId.blocks);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    expect(engineOf(tester).toJson(), before);
    // 시트 동안 떨어지지 않는다.
    await advance(tester, 2000);
    expect(engineOf(tester).toJson(), before);
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    await advance(tester, 1000);
    expect(engineOf(tester).y, greaterThan(y0));
    await unmount(tester);
  });

  testWidgets('손상된 저장 → 새 판 + 옛 키 덮어씀(시트 없이 바로 시작)', (tester) async {
    final storage = MemoryStorage({
      'save.blocks': saveJson(
        'blocks',
        progress: {'kind': 'score', 'value': 10},
        state: {'grid': 'bad'},
      ),
    });
    await pumpGameApp(tester, storage: storage, games: blocksGames());
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);
    await openBlocks(tester);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    final e = engineOf(tester);
    expect(e.score, 0);
    expect(page(tester).clock.isRunning, isTrue);
    expect(savedState(storage), isNotNull);
    expect(
      BlocksEngine.fromJson(savedState(storage), random: Random(0)),
      isNotNull,
    );
    await unmount(tester);
  });

  testWidgets('저장이 느려도 끝난 판에서는 규칙이 열리지 않아 다시 하기가 가려지지 않는다', (tester) async {
    await pumpGameApp(
      tester,
      storage: SlowStorage({'save.blocks': overSave()}),
      games: blocksGames(),
    );
    await resumeAndContinue(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    expect(page(tester).isOver, isTrue);
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    expect(find.text('블록 내리기 규칙'), findsNothing);
    await tester.tap(find.text('다시 하기'));
    await advance(tester, 600);
    expect(find.text('블록 내리기 규칙'), findsNothing);
    expect(page(tester).isOver, isFalse);
    await unmount(tester);
  });

  testWidgets('게임 끝 → 16 카드, 기록, 저장 삭제, 부활 없음, 다시 하기', (tester) async {
    final storage = MemoryStorage({'save.blocks': overSave()});
    await pumpGameApp(tester, storage: storage, games: blocksGames());
    await resumeAndContinue(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    final e = engineOf(tester);
    expect(e.isOver, isTrue);
    expect(page(tester).isOver, isTrue);
    await tester.pumpAndSettle();
    final score = e.score;
    expect(score, greaterThan(0));
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    expect(find.text('점수'), findsNWidgets(2)); // 옆 칸 + 카드 부제
    expect(find.text('최고 점수 $score · 줄 0'), findsOneWidget);
    expect(find.text('다시 하기'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    expect(storage.values.containsKey('save.blocks'), isFalse);
    final records = jsonDecode(storage.values['records.blocks']!) as Map;
    expect(((records['b'] as Map)['all'] as Map)['bestScore'], score);
    // 끝난 판은 생명주기·저장으로 살아나지 않는다.
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    await tester.pump();
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(storage.values.containsKey('save.blocks'), isFalse);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    // 다시 하기 → 새 판이 달린다.
    await tester.tap(find.text('다시 하기'));
    await tester.pump();
    await advance(tester, 400);
    final fresh = engineOf(tester);
    expect(fresh, isNot(same(e)));
    expect(fresh.isOver, isFalse);
    expect(page(tester).isOver, isFalse);
    expect(page(tester).clock.isRunning, isTrue);
    expect(storage.values.containsKey('save.blocks'), isTrue);
    final rev = fresh.revision;
    await advance(tester, 900);
    expect(fresh.revision, greaterThan(rev));
    await unmount(tester);
  });

  testWidgets('게임 끝 → 처음으로 → 홈에 이어 하기 없음, 기록 요약', (tester) async {
    final storage = MemoryStorage({'save.blocks': overSave()});
    await pumpGameApp(tester, storage: storage, games: blocksGames());
    await resumeAndContinue(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    await tester.pumpAndSettle();
    final score = engineOf(tester).score;
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(find.byType(BlocksPage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsNothing);
    expect(find.text('최고 $score'), findsOneWidget);
    expect(storage.values.containsKey('save.blocks'), isFalse);
  });

  testWidgets('같은 점수(동점)면 최고 기록 알약이 없다', (tester) async {
    final first = MemoryStorage({'save.blocks': overSave()});
    await pumpGameApp(tester, storage: first, games: blocksGames());
    await resumeAndContinue(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    await tester.pumpAndSettle();
    final score = engineOf(tester).score;
    await unmount(tester);
    // 같은 점수 기록이 있는 상태에서 같은 판을 다시 끝낸다.
    final second = MemoryStorage({
      'save.blocks': overSave(),
      'records.blocks': first.values['records.blocks']!,
    });
    await pumpGameApp(tester, storage: second, games: blocksGames());
    await resumeAndContinue(tester);
    await tester.tap(button('hardDrop'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(engineOf(tester).score, score);
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    expect(find.text('최고 기록'), findsNothing);
    await unmount(tester);
  });

  testWidgets('조각이 떨어지기만 하면 페이지 build가 늘지 않는다', (tester) async {
    await startGame(tester);
    await freshPiece(tester);
    final e = engineOf(tester);
    final builds = page(tester).buildCount;
    final rev = e.revision;
    await advance(tester, 3000);
    expect(e.revision, greaterThan(rev));
    expect(e.lockCount, lessThanOrEqualTo(1));
    expect(page(tester).buildCount, builds);
    await unmount(tester);
  });

  testWidgets('화면 읽기: 버튼 5개 라벨과 누르기 동작, 판 라벨, 옆 칸 값', (tester) async {
    final handle = tester.ensureSemantics();
    await startGame(tester);
    await freshPiece(tester);
    final e = engineOf(tester);
    for (final l in ['왼쪽', '돌리기', '오른쪽', '내리기', '떨어뜨리기']) {
      expect(find.semantics.byLabel(l), findsOne, reason: l);
    }
    expect(find.semantics.byLabel('블록 판'), findsOne);
    expect(find.semantics.byLabel('점수, ${e.score}'), findsOne);
    expect(find.semantics.byLabel('줄, 0'), findsOne);
    expect(find.semantics.byLabel('단계, 1'), findsOne);
    final x0 = e.x;
    tester.semantics.tap(find.semantics.byLabel('왼쪽'));
    await tester.pump();
    expect(e.x, x0 - 1);
    final locks = e.lockCount;
    tester.semantics.tap(find.semantics.byLabel('떨어뜨리기'));
    await tester.pump();
    expect(e.lockCount, locks + 1);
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
                storage: MemoryStorage(),
                games: blocksGames(),
                locale: locale,
                textScale: scale,
              );
              tester.view.physicalSize = size * 3;
              await tester.pumpAndSettle();
              await openBlocks(
                tester,
                name: locale.languageCode == 'ko' ? '블록 내리기' : 'Block Drop',
              );
              expect(tester.takeException(), isNull);
              final boardSize = tester.getSize(board);
              expect(boardSize.width * 16, boardSize.height * 9);
              expect(boardSize.width / 9, greaterThanOrEqualTo(8));
              // 판·버튼이 화면 안에 있다.
              expect(
                tester.getBottomLeft(button('left')).dy,
                lessThanOrEqualTo(size.height),
              );
              expect(
                tester.getTopRight(button('hardDrop')).dx,
                lessThanOrEqualTo(size.width),
              );
              await tester.tap(
                find.byTooltip(locale.languageCode == 'ko' ? '멈춤' : 'Pause'),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              await unmount(tester);
            },
          );
        }
      }
    }
  });

  // M5 검정 매트릭스(B-3): 포커스 자리 4곳 × 키 10개 = 40가지.
  // 게임 키는 어디에 포커스가 있든 게임 동작, Enter는 포커스된 버튼만, Tab은 그대로 포커스 이동.
  group('M5 검정: 포커스 × 키 매트릭스', () {
    const targets = ['판', '뒤로', '규칙 보기', '멈춤'];
    final keys = <String, LogicalKeyboardKey>{
      'left': LogicalKeyboardKey.arrowLeft,
      'right': LogicalKeyboardKey.arrowRight,
      'down': LogicalKeyboardKey.arrowDown,
      'up': LogicalKeyboardKey.arrowUp,
      'x': LogicalKeyboardKey.keyX,
      'space': LogicalKeyboardKey.space,
      'esc': LogicalKeyboardKey.escape,
      'p': LogicalKeyboardKey.keyP,
      'enter': LogicalKeyboardKey.enter,
      'tab': LogicalKeyboardKey.tab,
    };
    for (final target in targets) {
      for (final entry in keys.entries) {
        testWidgets('$target 포커스 + ${entry.key}', (tester) async {
          await startGame(tester);
          await rotatablePiece(tester);
          final e = engineOf(tester);
          // 가운데쯤에 두어 좌우 이동이 막히지 않게.
          FocusNode node;
          if (target == '판') {
            node = Focus.of(tester.element(board));
          } else {
            final icon = find.descendant(
              of: find.byTooltip(target),
              matching: find.byWidgetPredicate(
                (w) => w is Icon || w is GameIcon,
              ),
            );
            node = Focus.of(tester.element(icon.first));
          }
          node.requestFocus();
          await tester.pump();
          final x0 = e.x, r0 = e.rotation, locks0 = e.lockCount;
          final rev0 = e.revision;
          await tester.sendKeyEvent(entry.value);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          final paused = find.text('잠시 멈췄어요').evaluate().isNotEmpty;
          final rules = find.text('알겠어요').evaluate().isNotEmpty;
          final onPage = find.byType(BlocksPage).evaluate().isNotEmpty;
          final r = '$target+${entry.key}';
          switch (entry.key) {
            case 'left':
              expect(e.x, x0 - 1, reason: r);
            case 'right':
              expect(e.x, x0 + 1, reason: r);
            case 'down':
              expect(e.revision, isNot(rev0), reason: r);
            case 'up' || 'x':
              expect(e.rotation, (r0 + 1) % 4, reason: r);
            case 'space':
              expect(e.lockCount, locks0 + 1, reason: r);
            case 'esc' || 'p':
              expect(paused, isTrue, reason: r);
            case 'enter':
              // 판(버튼 아님)에서는 아무 일도 없음, 버튼이면 그 버튼이 눌림.
              switch (target) {
                case '판':
                  expect(paused || rules || !onPage, isFalse, reason: r);
                case '뒤로':
                  await tester.pumpAndSettle();
                  expect(find.byType(BlocksPage), findsNothing, reason: r);
                case '규칙 보기':
                  expect(rules, isTrue, reason: r);
                case '멈춤':
                  expect(paused, isTrue, reason: r);
              }
            case 'tab':
              // 게임 동작 없음, 시트 없음, 포커스만 옮겨 감.
              expect(e.lockCount, locks0, reason: r);
              expect(e.x, x0, reason: r);
              expect(paused || rules, isFalse, reason: r);
          }
          // 게임 키는 버튼을 누르지 않는다(시트·나가기 없음).
          if (entry.key != 'enter' && entry.key != 'esc' && entry.key != 'p') {
            expect(paused || rules || !onPage, isFalse, reason: r);
          }
          await unmount(tester);
        });
      }
    }
  });
}
