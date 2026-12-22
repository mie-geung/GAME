import 'dart:convert';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/omok/omok_ai.dart';
import 'package:game/src/games/omok/omok_board.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:game/src/games/registry.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/omok_fixtures.dart';

/// 컴퓨터 수를 정해 둔 순서대로 두는 가짜(다 쓰면 첫 빈 후보).
class ScriptedChooser {
  ScriptedChooser([List<int>? moves]) : moves = moves ?? [];

  final List<int> moves;
  int calls = 0;

  int call(OmokEngine e, Difficulty d, Random r) {
    calls++;
    while (moves.isNotEmpty) {
      final m = moves.removeAt(0);
      if (e.at(m) == Stone.none) return m;
    }
    return omokCandidates(e).first;
  }
}

/// 오목만 켠 게임 목록.
List<GameInfo> omokGames({OmokMoveChooser? chooser, int seed = 1}) {
  final base = findGame(gameRegistry, GameId.omok)!;
  return [
    GameInfo(
      id: GameId.omok,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      difficultyHint: base.difficultyHint,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) => OmokPage(
        launch: launch,
        random: Random(seed),
        chooseMove: chooser ?? chooseOmokMove,
      ),
    ),
  ];
}

OmokPageState page(WidgetTester tester) =>
    tester.state<OmokPageState>(find.byType(OmokPage));

OmokEngine engineOf(WidgetTester tester) => page(tester).engine;

final Finder boardFinder = find.byType(OmokBoard);

/// 판 위 (r, c) 교점의 화면 위치.
Offset pointOffset(WidgetTester tester, int r, int c) {
  final rect = tester.getRect(boardFinder);
  final pitch = rect.width / 15;
  final inset = pitch * 11.5 / 24;
  return rect.topLeft + Offset(inset + c * pitch, inset + r * pitch);
}

Future<void> tapPoint(WidgetTester tester, int r, int c) async {
  await tester.tapAt(pointOffset(tester, r, c));
  await tester.pump();
}

Map<String, Object?>? savedJson(MemoryStorage s) {
  final raw = s.values['save.omok'];
  if (raw == null) return null;
  return (jsonDecode(raw) as Map).cast<String, Object?>();
}

List<Object?>? savedMoves(MemoryStorage s) =>
    (savedJson(s)?['state'] as Map?)?['moves'] as List?;

Map<String, Object?> bucket(MemoryStorage s) {
  final rec = jsonDecode(s.values['records.omok']!) as Map;
  return ((rec['b'] as Map)['all'] as Map).cast<String, Object?>();
}

/// 05 시트를 거쳐 새 판.
Future<MemoryStorage> startNew(
  WidgetTester tester, {
  OmokMoveChooser? chooser,
  String level = '보통',
  Size? size,
  MemoryStorage? storage,
}) async {
  final s = storage ?? MemoryStorage();
  await pumpGameApp(
    tester,
    storage: s,
    games: omokGames(chooser: chooser),
  );
  if (size != null) {
    tester.view.physicalSize = size * 3;
    await tester.pumpAndSettle();
  }
  await tapHomeStart(tester, GameId.omok);
  await tester.pumpAndSettle();
  await tester.tap(find.text(level));
  await tester.pump();
  await tester.tap(find.text('시작하기'));
  await tester.pumpAndSettle();
  return s;
}

/// 저장 주입 후 이어 하기 카드로 연다.
Future<MemoryStorage> startSaved(
  WidgetTester tester,
  List<int> moves, {
  OmokMoveChooser? chooser,
  String difficulty = 'normal',
  Locale locale = const Locale('ko'),
  Size? size,
  double textScale = 1.0,
}) async {
  final storage = MemoryStorage({
    'save.omok': saveJson(
      'omok',
      difficulty: difficulty,
      elapsedMs: 61000,
      progress: {'kind': 'moves', 'value': moves.length},
      state: {'moves': moves},
    ),
  });
  await pumpGameApp(
    tester,
    storage: storage,
    games: omokGames(chooser: chooser),
    locale: locale,
    textScale: textScale,
  );
  if (size != null) {
    tester.view.physicalSize = size * 3;
    await tester.pumpAndSettle();
  }
  await tapHomeResume(tester, GameId.omok);
  await tester.pumpAndSettle();
  return storage;
}

void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

/// 흑 넷(7,3..6) + 흩어진 백 넷, 흑 차례: (7,7)이면 흑이 이긴다.
final List<int> blackFour = interleave(
  [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6)],
  [pt(0, 0), pt(0, 3), pt(0, 6), pt(0, 9)],
);

/// 백 넷(9,3..6) + 흩어진 흑 다섯, 흑 차례: 백이 (9,7)이면 백이 이긴다.
final List<int> whiteFour = interleave(
  [pt(0, 0), pt(0, 3), pt(0, 6), pt(0, 9), pt(0, 12)],
  [pt(9, 3), pt(9, 4), pt(9, 5), pt(9, 6)],
)..removeLast(); // 흑 차례로 맞추려고 마지막 흑을 뺀다

void main() {
  test('whiteFour 준비: 흑 차례, 안 끝난 판', () {
    final e = OmokEngine.fromJson({'moves': whiteFour})!;
    expect(e.toPlay, Stone.black);
    expect(e.at(pt(9, 6)), Stone.white);
  });

  testWidgets('새 판(05 시트 보통): 정보 줄 "나 · 컴퓨터 · 보통" + "내 차례", 시간 글자 없음, 저장', (
    tester,
  ) async {
    final storage = await startNew(tester);
    expect(find.byType(OmokPage), findsOneWidget);
    expect(find.text('나'), findsOneWidget);
    expect(find.text('컴퓨터 · 보통'), findsOneWidget);
    expect(find.text('내 차례'), findsOneWidget);
    expect(find.text('00:00'), findsNothing);
    expect(find.text('다섯 개를 먼저 한 줄로 이으면 이겨요'), findsOneWidget);
    expect(page(tester).difficulty, Difficulty.normal);
    expect(page(tester).clock.isRunning, isTrue);
    final save = savedJson(storage)!;
    expect(save['difficulty'], 'normal');
    expect(save['progress'], {'kind': 'moves', 'value': 0});
    // '최고 기록' 알약이 없는 결과 카드·되돌리기 꺼짐.
    final undo = tester.widget<InkWell>(
      find.descendant(
        of: find.byKey(const ValueKey('omok-undo')),
        matching: find.byType(InkWell),
      ),
    );
    expect(undo.onTap, isNull);
    await unmount(tester);
  });

  testWidgets(
    'Figma 15 크기(393): 판 x 16·한 변 361·간격 ≥ 24, 알약 76×30, 되돌리기 판 아래 38',
    (tester) async {
      await startNew(tester);
      final board = tester.getRect(boardFinder);
      expect(board.left, 16);
      expect(board.width, closeTo(361, 0.01));
      expect(board.height, board.width);
      expect(board.width / 15, greaterThanOrEqualTo(24));
      final pill = tester.getRect(find.byKey(const ValueKey('omok-turn')));
      expect(pill.width, greaterThanOrEqualTo(76));
      expect(pill.height, 30);
      expect(pill.right, closeTo(393 - 16, 0.01));
      expect(board.top, closeTo(pill.bottom + 16, 0.01));
      final undo = tester.getRect(find.byKey(const ValueKey('omok-undo')));
      expect(undo.top, closeTo(board.bottom + 38, 0.01));
      expect(page(tester).confirmMode, isFalse);
      await unmount(tester);
    },
  );

  testWidgets('탭 → 흑 + "생각 중" → 350ms 뒤 백 + 빨간 점 이동 + "내 차례" + 저장', (
    tester,
  ) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    final storage = await startNew(tester, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    expect(engineOf(tester).at(pt(7, 7)), Stone.black);
    expect(engineOf(tester).lastMove, pt(7, 7));
    expect(find.text('생각 중'), findsOneWidget);
    expect(find.text('내 차례'), findsNothing);
    expect(page(tester).thinking, isTrue);
    await tester.pump();
    expect(savedMoves(storage), [pt(7, 7)]);
    await tester.pump(omokThinkDelay - const Duration(milliseconds: 1));
    expect(chooser.calls, 0);
    expect(engineOf(tester).moveCount, 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(chooser.calls, 1);
    expect(engineOf(tester).at(pt(7, 8)), Stone.white);
    expect(engineOf(tester).lastMove, pt(7, 8));
    expect(find.text('내 차례'), findsOneWidget);
    final painter =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: boardFinder,
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as OmokBoardPainter;
    expect(painter.lastMove, pt(7, 8));
    await tester.pump();
    expect(savedMoves(storage), [pt(7, 7), pt(7, 8)]);
    expect(savedJson(storage)!['progress'], {'kind': 'moves', 'value': 2});
    await unmount(tester);
  });

  testWidgets('생각 중 탭·빈칸 아닌 곳 탭은 무시', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    await startNew(tester, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    await tapPoint(tester, 3, 3);
    expect(engineOf(tester).moveCount, 1);
    await tester.pump(omokThinkDelay);
    expect(engineOf(tester).moveCount, 2);
    await tapPoint(tester, 7, 7); // 이미 돌
    await tapPoint(tester, 7, 8);
    expect(engineOf(tester).moveCount, 2);
    expect(page(tester).thinking, isFalse);
    await unmount(tester);
  });

  testWidgets('생각 중 ‖ → 몇 초가 지나도 백 안 둠 → 계속하기 → 350ms 뒤 둠', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    await startNew(tester, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(chooser.calls, 0);
    expect(engineOf(tester).moveCount, 1);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    await tester.pump(omokThinkDelay);
    expect(chooser.calls, 1);
    expect(engineOf(tester).moveCount, 2);
    expect(find.text('내 차례'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('생각 중 ? 규칙 시트도 같다', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    await startNew(tester, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(chooser.calls, 0);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    await tester.pump(omokThinkDelay);
    expect(chooser.calls, 1);
    expect(engineOf(tester).moveCount, 2);
    await unmount(tester);
  });

  testWidgets('생각 중 앱 숨김 → 홀수 수 저장, 백 안 둠 → 이어 하면 생각부터', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    final storage = await startNew(tester, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    await tester.pump();
    expect(savedMoves(storage), [pt(7, 7)]);
    await tester.pump(const Duration(seconds: 2));
    expect(chooser.calls, 0);
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);

    // 저장(홀수 수)으로 다시 열면 생각 중부터 시작해 백이 둔다.
    final chooser2 = ScriptedChooser([pt(6, 6)]);
    await pumpGameApp(
      tester,
      storage: storage,
      games: omokGames(chooser: chooser2.call),
    );
    expect(find.textContaining('1수'), findsOneWidget);
    await tapHomeResume(tester, GameId.omok, settle: false);
    await tester.pump(); // 첫 프레임은 화면 전환 준비로 가려져 있다
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('생각 중'), findsOneWidget);
    expect(engineOf(tester).moveCount, 1);
    expect(chooser2.calls, 0);
    await tester.pumpAndSettle();
    await tester.pump(omokThinkDelay);
    expect(chooser2.calls, 1);
    expect(engineOf(tester).at(pt(6, 6)), Stone.white);
    expect(find.text('내 차례'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('되돌리기: 한 쌍을 빼고, 생각 중에는 꺼짐', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8), pt(6, 8)]);
    final storage = await startNew(tester, chooser: chooser.call);
    InkWell undo() => tester.widget<InkWell>(
      find.descendant(
        of: find.byKey(const ValueKey('omok-undo')),
        matching: find.byType(InkWell),
      ),
    );
    await tapPoint(tester, 7, 7);
    await tester.pump(omokThinkDelay);
    await tapPoint(tester, 6, 6);
    expect(undo().onTap, isNull); // 생각 중
    await tester.pump(omokThinkDelay);
    expect(engineOf(tester).moveCount, 4);
    expect(undo().onTap, isNotNull);
    await tester.tap(find.byKey(const ValueKey('omok-undo')));
    await tester.pump();
    expect(engineOf(tester).moves, [pt(7, 7), pt(7, 8)]);
    await tester.pump();
    expect(savedMoves(storage), [pt(7, 7), pt(7, 8)]);
    // 키보드 U로도 되돌린다.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyU);
    await tester.pump();
    expect(engineOf(tester).moves, isEmpty);
    expect(undo().onTap, isNull);
    await unmount(tester);
  });

  testWidgets('이김 → 이긴 줄 빨간 점 → 600ms 뒤 "이겼어요" + 이긴/진 판 + 최고 기록 알약 없음', (
    tester,
  ) async {
    final chooser = ScriptedChooser();
    final storage = await startSaved(tester, blackFour, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    expect(engineOf(tester).status, OmokStatus.blackWon);
    expect(page(tester).isOver, isTrue);
    expect(find.text('내 차례'), findsNothing);
    expect(find.text('생각 중'), findsNothing);
    final painter =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: boardFinder,
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as OmokBoardPainter;
    expect(painter.winLine, [for (var c = 3; c < 8; c++) pt(7, c)]);
    await tester.pump();
    expect(storage.values.containsKey('save.omok'), isFalse);
    expect(find.text('이겼어요'), findsNothing);
    await tester.pump(omokResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsOneWidget);
    expect(find.text('1판 이김 · 0판 짐'), findsOneWidget);
    expect(find.text('최고 기록'), findsNothing);
    expect(find.text('오목 · 보통'), findsOneWidget);
    expect(bucket(storage)['wins'], 1);
    expect(chooser.calls, 0);
    // 결과 '새 게임' → 05 시트(보통 미리 선택).
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('어려움'));
    await tester.pump();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(page(tester).difficulty, Difficulty.hard);
    expect(engineOf(tester).moveCount, 0);
    expect(page(tester).isOver, isFalse);
    expect(find.text('컴퓨터 · 어려움'), findsOneWidget);
    await tester.pump();
    expect(savedJson(storage)!['difficulty'], 'hard');
    await unmount(tester);
  });

  testWidgets('짐(컴퓨터 다섯) → "졌어요" + 진 판', (tester) async {
    final chooser = ScriptedChooser([pt(9, 7)]);
    final storage = await startSaved(tester, whiteFour, chooser: chooser.call);
    await tapPoint(tester, 12, 12);
    await tester.pump(omokThinkDelay);
    expect(engineOf(tester).status, OmokStatus.whiteWon);
    await tester.pump(omokResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('졌어요'), findsOneWidget);
    expect(find.text('0판 이김 · 1판 짐'), findsOneWidget);
    expect(bucket(storage)['losses'], 1);
    expect(storage.values.containsKey('save.omok'), isFalse);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-resume-omok')), findsNothing);
    await unmount(tester);
  });

  testWidgets('비김(224수 저장 → 마지막 칸) → "비겼어요" + 비긴 판', (tester) async {
    final moves = drawFillMoves();
    final last = moves.last;
    final storage = await startSaved(tester, moves.take(224).toList());
    await tapPoint(tester, last ~/ 15, last % 15);
    expect(engineOf(tester).status, OmokStatus.draw);
    await tester.pump(omokResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('비겼어요'), findsOneWidget);
    expect(bucket(storage)['draws'], 1);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    await unmount(tester);
  });

  testWidgets('결과 지연 중 뒤로 → 카드 없이 기록만, 끝난 판은 되살아나지 않음', (tester) async {
    final storage = await startSaved(tester, blackFour);
    await tapPoint(tester, 7, 7);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pump(omokResultDelay);
    await tester.pumpAndSettle();
    expect(find.byType(OmokPage), findsNothing);
    expect(find.text('이겼어요'), findsNothing);
    expect(bucket(storage)['wins'], 1);
    expect(storage.values.containsKey('save.omok'), isFalse);
    expect(find.byKey(const ValueKey('home-resume-omok')), findsNothing);
    await unmount(tester);
  });

  testWidgets('결과 지연 중 규칙 시트 → 닫힌 뒤 결과 카드', (tester) async {
    await startSaved(tester, blackFour);
    await tapPoint(tester, 7, 7);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    await tester.pump(omokResultDelay * 2);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsNothing);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    await tester.pump(omokResultDelay);
    await tester.pumpAndSettle();
    expect(find.text('이겼어요'), findsOneWidget);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    await unmount(tester);
  });

  testWidgets('생각 중 뒤로 → 저장(홀수) → 컴퓨터가 두지 않음', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    final storage = await startNew(tester, chooser: chooser.call);
    await tapPoint(tester, 7, 7);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(chooser.calls, 0);
    expect(savedMoves(storage), [pt(7, 7)]);
    expect(find.byKey(const ValueKey('home-resume-omok')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('뒤로 → 저장 → 홈 카드 "· N수" → 이어 하면 같은 돌', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8), pt(5, 5)]);
    await startNew(tester, chooser: chooser.call, level: '쉬움');
    await tapPoint(tester, 7, 7);
    await tester.pump(omokThinkDelay);
    await tapPoint(tester, 6, 6);
    await tester.pump(omokThinkDelay);
    final moves = engineOf(tester).moves;
    expect(moves.length, 4);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.textContaining('이어서 해요 · 쉬움 · '), findsOneWidget);
    expect(find.textContaining('· 4수'), findsOneWidget);
    await tapHomeResume(tester, GameId.omok);
    await tester.pumpAndSettle();
    expect(engineOf(tester).moves, moves);
    expect(page(tester).difficulty, Difficulty.easy);
    expect(page(tester).thinking, isFalse);
    expect(find.text('내 차례'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('손상된 저장 → 지우고 같은 난이도의 새 판', (tester) async {
    final storage = await startSaved(tester, [
      for (var c = 0; c < 5; c++) ...[pt(0, c), pt(5, c)],
    ], difficulty: 'hard');
    expect(find.byType(OmokPage), findsOneWidget);
    expect(engineOf(tester).moveCount, 0);
    expect(page(tester).difficulty, Difficulty.hard);
    await tester.pump();
    final save = savedJson(storage)!;
    expect(save['progress'], {'kind': 'moves', 'value': 0});
    expect(save['difficulty'], 'hard');
    expect(save['elapsedMs'], lessThan(61000));
    await unmount(tester);
  });

  testWidgets('320 폭: 두 번 눌러 두기(미리보기 → 옮김 → 같은 점 다시 탭 = 둠)', (tester) async {
    final chooser = ScriptedChooser([pt(7, 8)]);
    await startNew(tester, chooser: chooser.call, size: const Size(320, 568));
    expect(page(tester).confirmMode, isTrue);
    expect(tester.getRect(boardFinder).width / 15, lessThan(24));
    expect(find.text('한 번 더 누르면 돌을 놓아요'), findsOneWidget);
    await tapPoint(tester, 7, 7);
    expect(page(tester).preview, pt(7, 7));
    expect(engineOf(tester).moveCount, 0);
    await tapPoint(tester, 6, 6);
    expect(page(tester).preview, pt(6, 6));
    expect(engineOf(tester).moveCount, 0);
    await tapPoint(tester, 6, 6);
    expect(engineOf(tester).at(pt(6, 6)), Stone.black);
    expect(page(tester).preview, isNull);
    await tester.pump(omokThinkDelay);
    expect(engineOf(tester).moveCount, 2);
    await unmount(tester);
  });

  testWidgets('393 폭: 한 번 탭으로 둔다, 375 폭: 판 360·간격 24', (tester) async {
    await startNew(tester, chooser: ScriptedChooser().call);
    await tapPoint(tester, 3, 3);
    expect(engineOf(tester).at(pt(3, 3)), Stone.black);
    expect(page(tester).preview, isNull);
    await tester.pump(omokThinkDelay);
    await unmount(tester);

    await startNew(
      tester,
      chooser: ScriptedChooser().call,
      size: const Size(375, 667),
    );
    final board = tester.getRect(boardFinder);
    expect(board.width, closeTo(360, 0.01));
    expect(board.left, closeTo(7.5, 0.01));
    expect(page(tester).confirmMode, isFalse);
    expect(find.text('다섯 개를 먼저 한 줄로 이으면 이겨요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('화면 읽기: 칸 라벨, 시맨틱 onTap으로 바로 둔다(두 번 눌러 두기와 상관없이)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final chooser = ScriptedChooser([pt(7, 8)]);
    await startNew(tester, chooser: chooser.call, size: const Size(320, 568));
    expect(find.bySemanticsLabel('오목 판'), findsOneWidget);
    expect(find.bySemanticsLabel('8행 8열, 빈칸'), findsOneWidget);
    final node = tester.getSemantics(find.bySemanticsLabel('8행 8열, 빈칸'));
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.tap,
    );
    await tester.pump();
    expect(engineOf(tester).at(pt(7, 7)), Stone.black);
    expect(find.bySemanticsLabel('8행 8열, 흑돌, 마지막 수'), findsOneWidget);
    await tester.pump(omokThinkDelay);
    expect(find.bySemanticsLabel('8행 8열, 흑돌'), findsOneWidget);
    expect(find.bySemanticsLabel('8행 9열, 백돌, 마지막 수'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('영어: "You", "Computer · Normal", "Your turn", 칸 라벨', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await startSaved(tester, const [], locale: const Locale('en'));
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Computer · Normal'), findsOneWidget);
    expect(find.text('Your turn'), findsOneWidget);
    expect(find.text('Get five in a row first to win'), findsOneWidget);
    expect(find.bySemanticsLabel('Row 1, column 1, empty'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  group('크기·글자 크기·언어에서 넘침 없음', () {
    for (final size in const [Size(393, 852), Size(375, 667), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          testWidgets('${size.width.toInt()}×${size.height.toInt()} ×$scale '
              '${locale.languageCode}', (tester) async {
            await startSaved(
              tester,
              [pt(7, 7)],
              chooser: ScriptedChooser([pt(7, 8)]).call,
              locale: locale,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            final board = tester.getRect(boardFinder);
            expect(board.left, greaterThanOrEqualTo(4));
            expect(board.right, lessThanOrEqualTo(size.width - 4));
            final undo = tester.getRect(
              find.byKey(const ValueKey('omok-undo')),
            );
            expect(undo.top, greaterThanOrEqualTo(board.bottom));
            expect(undo.bottom, lessThanOrEqualTo(size.height));
            if (scale == 1.0) {
              final pitch = board.width / 15;
              if (size.width == 393) expect(pitch, greaterThanOrEqualTo(24));
              if (size.width == 375) expect(pitch, closeTo(24, 0.001));
              if (size.width == 320) expect(pitch, lessThan(24));
              expect(page(tester).confirmMode, size.width == 320);
            }
            await tester.pump(omokThinkDelay);
            expect(tester.takeException(), isNull);
            await unmount(tester);
          });
        }
      }
    }
  });
}
