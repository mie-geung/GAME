import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/mines/mines_board.dart';
import 'package:game/src/games/mines/mines_engine.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/mines_fixtures.dart';

/// 지뢰 찾기만 켠 게임 목록. 지뢰 배치는 [seed]로 고정한다.
List<GameInfo> minesGames({int seed = 1}) {
  final base = findGame(gameRegistry, GameId.mines)!;
  return [
    GameInfo(
      id: GameId.mines,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      difficultyHint: base.difficultyHint,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) => MinesPage(launch: launch, random: Random(seed)),
    ),
  ];
}

/// 홈 → 지뢰 찾기 → 05에서 [level] → 시작하기.
Future<void> openMines(
  WidgetTester tester, {
  String level = '쉬움',
  String name = '지뢰 찾기',
  String start = '시작하기',
}) async {
  // 이름은 그 언어로 보이고, 가운데 START로 연다.
  await showHomeGame(tester, GameId.mines);
  expect(find.text(name), findsWidgets);
  await tapHomeStart(tester, GameId.mines);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(level));
  await tester.tap(find.text(level));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(start));
  await tester.pumpAndSettle();
  await tester.tap(find.text(start));
  await tester.pumpAndSettle();
}

Future<MemoryStorage> startGame(
  WidgetTester tester, {
  int seed = 1,
  MemoryStorage? storage,
  String level = '쉬움',
}) async {
  final s = storage ?? MemoryStorage();
  await pumpGameApp(
    tester,
    storage: s,
    games: minesGames(seed: seed),
  );
  await openMines(tester, level: level);
  return s;
}

MinesPageState page(WidgetTester tester) =>
    tester.state<MinesPageState>(find.byType(MinesPage));

MinesEngine engineOf(WidgetTester tester) => page(tester).engine;

Finder cell(int i) => find.byKey(ValueKey('mines-cell-$i'));

Map<String, Object?>? savedJson(MemoryStorage s) {
  final raw = s.values['save.mines'];
  if (raw == null) return null;
  return (jsonDecode(raw) as Map).cast<String, Object?>();
}

void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

/// 쉬움 저장(지뢰 0~9, [open] 열림, [flags] 깃발).
String easySave({
  Set<int>? open,
  Set<int> flags = const {},
  bool flagMode = false,
  int elapsedMs = 61000,
}) => saveJson(
  'mines',
  difficulty: 'easy',
  elapsedMs: elapsedMs,
  progress: {'kind': 'minesLeft', 'value': 10 - flags.length},
  state: minesState(
    Difficulty.easy,
    mines: easyTopMines,
    open: open ?? {80},
    flags: flags,
    flagMode: flagMode,
  ),
);

/// 홈의 이어 하기 카드로 들어간다.
Future<void> resume(WidgetTester tester) async {
  await tapHomeResume(tester, GameId.mines);
  await tester.pumpAndSettle();
}

/// 결과 카드가 뜰 때까지 기다린다.
Future<void> waitResult(WidgetTester tester) async {
  await tester.pump(minesResultDelay);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('새 판: Figma 12 구성, 첫 탭 전에는 시간 00:00·저장 없음', (tester) async {
    final storage = await startGame(tester);
    expect(find.byType(MinesPage), findsOneWidget);
    expect(find.text('남은 지뢰 10'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('열기'), findsOneWidget);
    expect(find.text('깃발'), findsOneWidget);
    expect(find.text('길게 누르면 깃발을 꽂아요. 첫 칸은 언제나 안전해요.'), findsOneWidget);
    expect(page(tester).clock.isRunning, isFalse);
    expect(engineOf(tester).started, isFalse);
    // 393 폭 쉬움: 판 361, 칸 ≈38, 간격 2.4.
    final s0 = tester.getSize(cell(0));
    expect(s0.width, closeTo(37.98, 0.05));
    final gap = tester.getTopLeft(cell(1)).dx - tester.getTopRight(cell(0)).dx;
    expect(gap, closeTo(2.4, 0.01));
    expect(tester.getTopLeft(cell(0)).dx, 16);
    expect(
      tester.getSize(find.byKey(const ValueKey('mines-board'))).width,
      361,
    );
    await tester.pump(const Duration(seconds: 2));
    expect(page(tester).clock.elapsedMs, 0);
    expect(storage.values.containsKey('save.mines'), isFalse);
    await unmount(tester);
  });

  testWidgets('실제 레지스트리로도 열린다', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage());
    await openMines(tester, level: '어려움');
    expect(engineOf(tester).cellCount, 196);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('첫 탭 → 퍼지기 + 시계 시작 + 저장(progress minesLeft)', (tester) async {
    final storage = await startGame(tester);
    await tester.tap(cell(40));
    await tester.pump();
    final e = engineOf(tester);
    expect(e.started, isTrue);
    expect(e.isOpen(40), isTrue);
    expect(e.openedSafe, greaterThan(1));
    expect(page(tester).clock.isRunning, isTrue);
    final save = savedJson(storage)!;
    expect(save['difficulty'], 'easy');
    expect(save['progress'], {'kind': 'minesLeft', 'value': 10});
    expect((save['state'] as Map)['cells'], e.toJson()['cells']);
    // 열린 칸은 흰 바탕 + divider 테두리, 숫자는 모두 먹색.
    final open = [
      for (var i = 0; i < 81; i++)
        if (e.isOpen(i) && e.adjacent(i) > 0) i,
    ];
    expect(open, isNotEmpty);
    for (final i in open) {
      final t = tester.widget<Text>(
        find.descendant(of: cell(i), matching: find.byType(Text)),
      );
      expect(t.style!.color, GameColors.ink);
      expect(t.data, '${e.adjacent(i)}');
    }
    final box =
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: cell(40),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect(box.color, GameColors.white);
    await unmount(tester);
  });

  testWidgets('길게 누르기 → 깃발 + 정보 줄 숫자 감소, 다시 길게 → 뽑기', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.longPress(cell(40));
    await tester.pump();
    expect(engineOf(tester).isFlagged(40), isTrue);
    expect(find.text('남은 지뢰 9'), findsOneWidget);
    expect(savedJson(storage)!['progress'], {'kind': 'minesLeft', 'value': 9});
    // 깃발 칸은 열기 탭을 무시한다.
    await tester.tap(cell(40));
    await tester.pump();
    expect(engineOf(tester).isOpen(40), isFalse);
    expect(engineOf(tester).isFlagged(40), isTrue);
    await tester.longPress(cell(40));
    await tester.pump();
    expect(engineOf(tester).isFlagged(40), isFalse);
    expect(find.text('남은 지뢰 10'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('깃발 모드: 탭 = 깃발, 길게 = 열기, 안내 글 바뀜, 저장 유지', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(find.byKey(const ValueKey('mines-mode-flag')));
    await tester.pump();
    expect(engineOf(tester).flagMode, isTrue);
    expect(find.text('누르면 깃발, 길게 누르면 열어요.'), findsOneWidget);
    expect((savedJson(storage)!['state'] as Map)['flagMode'], isTrue);
    await tester.tap(cell(40));
    await tester.pump();
    expect(engineOf(tester).isFlagged(40), isTrue);
    // 깃발 칸을 길게 눌러도 열지 않는다.
    await tester.longPress(cell(40));
    await tester.pump();
    expect(engineOf(tester).isOpen(40), isFalse);
    await tester.longPress(cell(50));
    await tester.pump();
    expect(engineOf(tester).isOpen(50), isTrue);
    await tester.tap(find.byKey(const ValueKey('mines-mode-open')));
    await tester.pump();
    expect(engineOf(tester).flagMode, isFalse);
    expect(find.text('길게 누르면 깃발을 꽂아요. 첫 칸은 언제나 안전해요.'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('열린 숫자 칸 탭 = 코드(깃발 수가 같을 때)', (tester) async {
    final storage = MemoryStorage({
      'save.mines': easySave(
        open: easyOpenAllBut(easyTopMines, {11, 12}),
        flags: {0, 1, 2, 9},
      ),
    });
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(cell(10));
    await tester.pump();
    expect(engineOf(tester).isOpen(11), isTrue);
    expect(engineOf(tester).isOpen(12), isFalse);
    expect(page(tester).isOver, isFalse);
    await unmount(tester);
  });

  testWidgets('짐 → 판 보여 줌 → 600ms 뒤 "졌어요" + losses 1 + 저장 삭제', (tester) async {
    final handle = tester.ensureSemantics();
    final storage = MemoryStorage({
      'save.mines': easySave(flags: {1, 40}),
    });
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(cell(0));
    await tester.pump();
    expect(page(tester).isOver, isTrue);
    expect(page(tester).clock.isRunning, isFalse);
    // 저장은 바로 지워진다(그 사이 나가도 살아나지 않음).
    await tester.pump();
    expect(storage.values.containsKey('save.mines'), isFalse);
    expect(find.text('졌어요'), findsNothing);
    // 모든 지뢰·밟은 지뢰·틀린 깃발 라벨, 밟은 칸은 빨강.
    expect(find.bySemanticsLabel('1행 1열, 밟은 지뢰'), findsOneWidget);
    expect(find.bySemanticsLabel('1행 3열, 지뢰'), findsOneWidget);
    expect(find.bySemanticsLabel('1행 2열, 깃발'), findsOneWidget);
    expect(find.bySemanticsLabel('5행 5열, 잘못 꽂은 깃발'), findsOneWidget);
    final red =
        tester
                .widget<Container>(
                  find
                      .descendant(of: cell(0), matching: find.byType(Container))
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect(red.color, GameColors.red);
    // 끝난 판은 입력을 받지 않는다.
    await tester.tap(cell(50));
    await tester.pump();
    expect(engineOf(tester).isOpen(50), isFalse);
    await waitResult(tester);
    expect(find.text('졌어요'), findsOneWidget);
    expect(find.text('지뢰 찾기 · 쉬움'), findsOneWidget);
    final rec = jsonDecode(storage.values['records.mines']!) as Map;
    expect(((rec['b'] as Map)['easy'] as Map)['losses'], 1);
    expect(((rec['b'] as Map)['easy'] as Map)['bestMs'], isNull);
    // 생명주기·뒤로에 저장이 살아나지 않는다.
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    await tester.pump();
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(storage.values.containsKey('save.mines'), isFalse);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(find.byType(MinesPage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsNothing);
    expect(storage.values.containsKey('save.mines'), isFalse);
    handle.dispose();
  });

  testWidgets('이김(한 칸 남김) → "이겼어요" + bestMs(쉬움) + 최고 기록', (tester) async {
    final storage = MemoryStorage({
      'save.mines': easySave(open: easyOpenAllBut(easyTopMines, {44})),
    });
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(cell(44));
    await tester.pump();
    expect(engineOf(tester).status, MinesStatus.won);
    expect(find.text('남은 지뢰 0'), findsOneWidget);
    await waitResult(tester);
    expect(find.text('이겼어요'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    final rec = jsonDecode(storage.values['records.mines']!) as Map;
    final easy = (rec['b'] as Map)['easy'] as Map;
    expect(easy['wins'], 1);
    expect(easy['bestMs'], greaterThanOrEqualTo(61000));
    expect(rec['last'], 'easy');
    expect(storage.values.containsKey('save.mines'), isFalse);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(find.textContaining('최고 01:0'), findsOneWidget);
  });

  testWidgets('결과 "새 게임" → 05 → 고른 난이도로 새 판(시계 멈춤, 저장 없음)', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(cell(0));
    await tester.pump();
    await waitResult(tester);
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('보통'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    final p = page(tester);
    expect(p.isOver, isFalse);
    expect(p.difficulty, Difficulty.normal);
    expect(p.engine.cellCount, 144);
    expect(p.engine.started, isFalse);
    expect(p.clock.isRunning, isFalse);
    expect(find.text('남은 지뢰 24'), findsOneWidget);
    expect(storage.values.containsKey('save.mines'), isFalse);
    await tester.tap(cell(70));
    await tester.pump();
    expect(p.clock.isRunning, isTrue);
    expect(savedJson(storage)!['difficulty'], 'normal');
    await unmount(tester);
  });

  testWidgets('멈춤 → 새 게임 → 옛 저장 삭제', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(engineOf(tester).started, isFalse);
    expect(storage.values.containsKey('save.mines'), isFalse);
    expect(page(tester).clock.isRunning, isFalse);
    expect(find.text('00:00'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('이어 하기 복원: 열린 칸·깃발·모드·시간, 홈 카드 "지뢰 N개 남음"', (tester) async {
    final storage = MemoryStorage({
      'save.mines': easySave(flags: {0, 3}, flagMode: true, elapsedMs: 754000),
    });
    await pumpGameApp(tester, storage: storage, games: minesGames());
    expect(find.textContaining('지뢰 8개 남음'), findsOneWidget);
    await resume(tester);
    final p = page(tester);
    expect(p.difficulty, Difficulty.easy);
    expect(p.engine.isOpen(80), isTrue);
    expect(p.engine.isFlagged(0), isTrue);
    expect(p.engine.isFlagged(3), isTrue);
    expect(p.engine.flagMode, isTrue);
    expect(find.text('12:34'), findsOneWidget);
    expect(find.text('남은 지뢰 8'), findsOneWidget);
    expect(p.clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('뒤로 → 저장 → 홈 카드 → 이어 하기로 같은 판', (tester) async {
    final storage = await startGame(tester);
    await tester.tap(cell(40));
    await tester.pump();
    final cells = engineOf(tester).toJson()['cells'];
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(MinesPage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsOneWidget);
    expect(find.textContaining('지뢰 10개 남음'), findsOneWidget);
    expect((savedJson(storage)!['state'] as Map)['cells'], cells);
    await resume(tester);
    expect(engineOf(tester).toJson()['cells'], cells);
    await unmount(tester);
  });

  testWidgets('첫 탭 전에 뒤로 → 저장 없음, 이어 하기 카드 없음', (tester) async {
    final storage = await startGame(tester);
    await tester.longPress(cell(3));
    await tester.pump();
    expect(engineOf(tester).isFlagged(3), isTrue);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(storage.values.containsKey('save.mines'), isFalse);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsNothing);
  });

  testWidgets('손상된 저장 → 같은 난이도 새 판 + 키 삭제', (tester) async {
    final storage = MemoryStorage({
      'save.mines': saveJson(
        'mines',
        difficulty: 'hard',
        progress: {'kind': 'minesLeft', 'value': 3},
        state: {'rows': 'bad'},
      ),
    });
    await pumpGameApp(tester, storage: storage, games: minesGames());
    expect(find.byKey(const ValueKey('home-resume-mines')), findsOneWidget);
    await resume(tester);
    expect(page(tester).difficulty, Difficulty.hard);
    expect(engineOf(tester).cellCount, 196);
    expect(engineOf(tester).started, isFalse);
    expect(storage.values.containsKey('save.mines'), isFalse);
    await unmount(tester);
  });

  testWidgets('첫 탭 전 ? 시트를 열고 닫아도 시계가 돌지 않는다', (tester) async {
    await startGame(tester);
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(page(tester).clock.isRunning, isFalse);
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    await tester.pump();
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(page(tester).clock.isRunning, isFalse);
    await unmount(tester);
  });

  testWidgets('결과 전(600ms 안)에 뒤로 나가도 기록은 남고 저장은 없다', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(cell(0));
    await tester.pump();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(MinesPage), findsNothing);
    await tester.pump(minesResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('졌어요'), findsNothing);
    expect(storage.values.containsKey('save.mines'), isFalse);
    final rec = jsonDecode(storage.values['records.mines']!) as Map;
    expect(((rec['b'] as Map)['easy'] as Map)['losses'], 1);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsNothing);
  });

  testWidgets('결과 전에 규칙 시트를 열면 시트를 닫은 뒤 결과 카드가 뜬다', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.tap(cell(0));
    await tester.pump();
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    await tester.pump(minesResultDelay * 3);
    await tester.pumpAndSettle();
    expect(find.text('졌어요'), findsNothing);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    await waitResult(tester);
    expect(find.text('졌어요'), findsOneWidget);
    final rec = jsonDecode(storage.values['records.mines']!) as Map;
    expect(((rec['b'] as Map)['easy'] as Map)['losses'], 1);
  });

  testWidgets('키보드 Esc → 멈춤 시트', (tester) async {
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('화면 읽기: 칸 라벨, 누르기·길게 누르기 동작, 모드 반쪽 selected', (tester) async {
    final handle = tester.ensureSemantics();
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    expect(find.bySemanticsLabel('9행 9열, 빈칸'), findsOneWidget);
    expect(find.bySemanticsLabel('5행 5열, 닫힌 칸'), findsOneWidget);
    expect(find.bySemanticsLabel('지뢰 판'), findsOneWidget);
    final node = tester.getSemantics(find.bySemanticsLabel('5행 5열, 닫힌 칸'));
    final data = node.getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.hasAction(SemanticsAction.longPress), isTrue);
    // 길게 누르기 동작 = 깃발.
    tester.semantics.longPress(find.semantics.byLabel('5행 5열, 닫힌 칸'));
    await tester.pump();
    expect(engineOf(tester).isFlagged(40), isTrue);
    expect(find.bySemanticsLabel('5행 5열, 깃발'), findsOneWidget);
    // 누르기 동작 = 열기.
    tester.semantics.tap(find.semantics.byLabel('6행 6열, 닫힌 칸'));
    await tester.pump();
    expect(engineOf(tester).isOpen(50), isTrue);
    final open = tester
        .getSemantics(find.bySemanticsLabel('열기'))
        .getSemanticsData();
    expect(open.flagsCollection.isSelected, Tristate.isTrue);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('M5 B-6: 화면 읽기 동작은 실제로 무언가 할 때만(깃발 칸·열린 칸)', (tester) async {
    final handle = tester.ensureSemantics();
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(tester, storage: storage, games: minesGames());
    await resume(tester);
    SemanticsData cell(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();
    // 길게 누르기 힌트는 '덮어쓴 동작'(custom action)으로 들어간다.
    bool longHint(SemanticsData d, String hint) =>
        d.customSemanticsActionIds?.contains(
          CustomSemanticsAction.getIdentifier(
            CustomSemanticsAction.overridingAction(
              hint: hint,
              action: SemanticsAction.longPress,
            ),
          ),
        ) ??
        false;

    // 열기 모드에서 깃발을 꽂는다(길게 누르기).
    tester.semantics.longPress(find.semantics.byLabel('5행 5열, 닫힌 칸'));
    await tester.pump();
    expect(engineOf(tester).isFlagged(40), isTrue);
    // 열기 모드 깃발 칸: 탭은 아무 일도 안 해서 동작 없음, 길게 누르기(깃발 뽑기)는 있음.
    var d = cell('5행 5열, 깃발');
    expect(d.hasAction(SemanticsAction.tap), isFalse);
    expect(d.hasAction(SemanticsAction.longPress), isTrue);
    expect(longHint(d, '깃발'), isTrue);
    // 열린 칸(코드): 탭 있음, 길게 누르기 없음.
    d = cell('9행 9열, 빈칸');
    expect(d.hasAction(SemanticsAction.tap), isTrue);
    expect(d.hasAction(SemanticsAction.longPress), isFalse);

    // 깃발 모드로 바꾼다.
    await tester.tap(find.byKey(const ValueKey('mines-mode-flag')));
    await tester.pump();
    expect(engineOf(tester).flagMode, isTrue);
    // 깃발 모드 깃발 칸: 탭(깃발 뽑기) 있음, 길게 누르기(열기 안 됨) 없음.
    d = cell('5행 5열, 깃발');
    expect(d.hasAction(SemanticsAction.tap), isTrue);
    expect(d.hasAction(SemanticsAction.longPress), isFalse);
    // 깃발 모드 닫힌 칸: 길게 누르기 힌트는 '열기'.
    d = cell('6행 6열, 닫힌 칸');
    expect(d.hasAction(SemanticsAction.tap), isTrue);
    expect(d.hasAction(SemanticsAction.longPress), isTrue);
    expect(longHint(d, '열기'), isTrue);
    // 열린 칸은 모드와 상관없이 길게 누르기 없음.
    d = cell('9행 9열, 빈칸');
    expect(d.hasAction(SemanticsAction.tap), isTrue);
    expect(d.hasAction(SemanticsAction.longPress), isFalse);
    // 실제로 탭하면 깃발이 뽑힌다(동작과 결과가 같음).
    tester.semantics.tap(find.semantics.byLabel('5행 5열, 깃발'));
    await tester.pump();
    expect(engineOf(tester).isFlagged(40), isFalse);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('영어: 정보 줄·모드·라벨', (tester) async {
    final handle = tester.ensureSemantics();
    final storage = MemoryStorage({'save.mines': easySave()});
    await pumpGameApp(
      tester,
      storage: storage,
      games: minesGames(),
      locale: const Locale('en'),
    );
    await resume(tester);
    expect(find.text('Mines left 10'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Flag'), findsOneWidget);
    expect(find.bySemanticsLabel('Row 5, column 5, closed'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  test('칸 크기 계산: 393 폭 쉬움 38/2.4, 어려움 ≈23.6', () {
    final easy = minesGeometry(361, 9);
    expect(easy.gap, closeTo(2.4, 0.01));
    expect(easy.cell, closeTo(37.98, 0.01));
    final hard = minesGeometry(361, 14);
    expect(hard.cell, closeTo(23.56, 0.01));
    final tiny = minesGeometry(100, 14);
    expect(tiny.gap, 1);
  });

  group('크기·글자 크기·언어·난이도에서 넘침 없음', () {
    for (final size in const [Size(393, 852), Size(375, 667), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          for (final d in Difficulty.values) {
            testWidgets(
              '${size.width.toInt()}×${size.height.toInt()} ×$scale ${locale.languageCode} ${d.name}',
              (tester) async {
                final ko = locale.languageCode == 'ko';
                await pumpGameApp(
                  tester,
                  storage: MemoryStorage(),
                  games: minesGames(),
                  locale: locale,
                  textScale: scale,
                );
                tester.view.physicalSize = size * 3;
                await tester.pumpAndSettle();
                await openMines(
                  tester,
                  name: ko ? '지뢰 찾기' : 'Mines',
                  start: ko ? '시작하기' : 'Start',
                  level: switch (d) {
                    Difficulty.easy => ko ? '쉬움' : 'Easy',
                    Difficulty.normal => ko ? '보통' : 'Normal',
                    Difficulty.hard => ko ? '어려움' : 'Hard',
                  },
                );
                expect(tester.takeException(), isNull);
                final board = tester.getRect(
                  find.byKey(const ValueKey('mines-board')),
                );
                expect(board.width, board.height);
                expect(board.right, lessThanOrEqualTo(size.width));
                final toggle = tester.getRect(
                  find.byKey(const ValueKey('mines-mode-flag')),
                );
                expect(toggle.bottom, lessThanOrEqualTo(size.height));
                await tester.tap(cell(0));
                await tester.pump();
                expect(tester.takeException(), isNull);
                await unmount(tester);
              },
            );
          }
        }
      }
    }
  });

  // M5 검정 매트릭스(B-6): 칸 4종 × 모드 2 × 동작 2 = 16가지.
  // 닫힌 칸·깃발 칸은 "화면 읽기 동작이 있다 ⟺ 실제 동작이 판을 바꾼다"를 실제로 눌러 대조한다.
  // 열린 칸의 탭은 코드(깃발 수가 맞을 때만 열림)라 계획 B-6대로 늘 있음.
  group('M5 검정: 지뢰 칸 화면 읽기 동작 = 실제 결과', () {
    const kinds = {'닫힌 칸': 44, '깃발 칸': 50, '열린 숫자 칸': 10, '열린 빈칸': 80};
    for (final kind in kinds.entries) {
      for (final flagMode in [false, true]) {
        for (final long in [false, true]) {
          final name =
              '${kind.key} · ${flagMode ? '깃발' : '열기'} 모드 · ${long ? '길게 누르기' : '탭'}';
          testWidgets(name, (tester) async {
            final handle = tester.ensureSemantics();
            final storage = MemoryStorage({
              'save.mines': easySave(
                open: easyOpenAllBut(easyTopMines, {44, 50}),
                flags: {50},
                flagMode: flagMode,
              ),
            });
            await pumpGameApp(tester, storage: storage, games: minesGames());
            await resume(tester);
            final i = kind.value;
            final e = engineOf(tester);
            expect(e.flagMode, flagMode);
            final data = tester.getSemantics(cell(i)).getSemanticsData();
            final has = data.hasAction(
              long ? SemanticsAction.longPress : SemanticsAction.tap,
            );
            final before = jsonEncode(e.toJson());
            if (long) {
              page(tester).longPressCell(i);
            } else {
              page(tester).tapCell(i);
            }
            await tester.pump();
            final changed = jsonEncode(engineOf(tester).toJson()) != before;
            if (kind.key.startsWith('열린') && !long) {
              // 열린 칸 탭(코드): 깃발 수가 모자라면 아무 일도 없지만 동작은 알림(계획 B-6).
              expect(has, isTrue, reason: name);
            } else {
              expect(has, changed, reason: name);
            }
            handle.dispose();
            await tester.pump(minesResultDelay);
            await unmount(tester);
          });
        }
      }
    }
  });
}
