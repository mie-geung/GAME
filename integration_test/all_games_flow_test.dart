import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:game/src/games/finale/finale_page.dart';
import 'package:game/src/games/finale/finale_scene.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:game/src/games/omok/omok_board.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:game/src/games/shooter/shooter_page.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:game/src/games/sudoku/sudoku_page.dart';
import 'package:game/src/screens/settings_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// M5: 실제 앱(Linux)에서 새 홈의 8개 게임을 차례로 다 해 본다.
/// 빈 저장 → 손가락으로 밀며 8게임을 홈 순서대로 한 판씩 시작해 몇 수 → 뒤로
/// → 앱 다시 띄움 → 처음 페이지는 가장 최근 저장(마지막 게임) → 거꾸로 6페이지 모두
/// "이어서 해요" 줄이 있고 START가 같은 판으로 들어감 → 마지막에 기록과 설정.
/// 블록 내리기 화면에 있는 동안은 Ticker 때문에 pumpAndSettle을 쓰지 않는다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  /// 블록 화면용: 50ms씩 [ms]만큼 프레임을 넘긴다.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// 손가락으로 한 번 민다(왼쪽 = 다음 게임, 오른쪽 = 이전 게임).
  Future<void> swipe(WidgetTester tester, {required bool next}) async {
    final pager = find.byKey(const ValueKey('home-pager'));
    final width = tester.getSize(pager).width;
    await tester.drag(pager, Offset((next ? -1 : 1) * width * 0.6, 0));
    await tester.pumpAndSettle();
  }

  Future<void> pressStart(WidgetTester tester, GameId id) async {
    expect(currentHomeGame(tester), id);
    final start = find.byKey(ValueKey('home-start-${id.name}'));
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
  }

  /// 05 시트에서 쉬움 → 시작하기.
  Future<void> pickEasy(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('쉬움'));
    await tester.pumpAndSettle();
    final start = find.text('시작하기');
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
  }

  /// 뒤로 → 홈 그 페이지에 이어서 줄.
  Future<void> backHome(WidgetTester tester, GameId id) async {
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-pager')), findsOneWidget);
    expect(currentHomeGame(tester), id);
    expect(
      find.byKey(ValueKey('home-resume-${id.name}')),
      findsOneWidget,
      reason: '${id.name} 이어서 줄',
    );
  }

  T stateOf<T extends State>(WidgetTester tester, Type page) =>
      tester.state<T>(find.byType(page));

  testWidgets('8게임을 홈에서 차례로 → 앱 다시 띄움 → 거꾸로 모두 이어 하기 → 기록과 설정', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final saved = <GameId, String>{};

    await launch(tester);
    expect(currentHomeGame(tester), GameId.sudoku);
    expect(find.textContaining('이어서 해요'), findsNothing);

    // ---- 1. 스도쿠: START → 쉬움 → 빈칸 하나에 맞는 숫자 ----
    await pressStart(tester, GameId.sudoku);
    await pickEasy(tester);
    final sudoku = stateOf<SudokuPageState>(tester, SudokuPage).engine;
    final cell = sudoku.selected;
    await tester.tap(
      find.byKey(ValueKey('sudoku-digit-${sudoku.puzzle.solution[cell]}')),
    );
    await tester.pumpAndSettle();
    expect(sudoku.valueAt(cell), sudoku.puzzle.solution[cell]);
    saved[GameId.sudoku] = sudoku.toJson().toString();
    final sudokuLeft = sudoku.emptyCount;
    await backHome(tester, GameId.sudoku);

    // ---- 2. 블록 내리기: 밀어서 → START → 떨어뜨리기 2번(pump만) ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.blocks);
    await run(tester, 800);
    expect(find.byType(BlocksPage), findsOneWidget);
    for (var k = 0; k < 2; k++) {
      await tester.tap(find.byKey(const ValueKey('blocks-hardDrop')));
      await tester.pump();
    }
    final blocks = stateOf<BlocksPageState>(tester, BlocksPage).engine;
    expect(blocks.lockCount, 2);
    final blocksScore = blocks.score;
    expect(blocksScore, greaterThan(0));
    final blocksGrid = blocks.toJson()['grid'].toString();
    await backHome(tester, GameId.blocks);

    // ---- 3. 지뢰 찾기: START → 쉬움 → 가운데 칸 열기 ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.mines);
    await pickEasy(tester);
    await tester.tap(find.byKey(const ValueKey('mines-cell-40')));
    await tester.pumpAndSettle();
    final mines = stateOf<MinesPageState>(tester, MinesPage).engine;
    expect(mines.isOpen(40), isTrue);
    saved[GameId.mines] = mines.toJson().toString();
    await backHome(tester, GameId.mines);

    // ---- 4. 숫자 합치기: START → 움직이는 밀기 2번 ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.merge);
    await tester.pumpAndSettle();
    final mergeBoard = find.byKey(const ValueKey('merge-board'));
    var moved = 0;
    for (final d in const [
      Offset(-120, 0),
      Offset(0, -120),
      Offset(120, 0),
      Offset(0, 120),
      Offset(-120, 0),
    ]) {
      if (moved == 2) break;
      final before = stateOf<MergePageState>(
        tester,
        MergePage,
      ).engine.toJson().toString();
      await tester.drag(mergeBoard, d);
      await tester.pumpAndSettle();
      final after = stateOf<MergePageState>(
        tester,
        MergePage,
      ).engine.toJson().toString();
      if (after != before) moved++;
    }
    expect(moved, 2);
    final merge = stateOf<MergePageState>(tester, MergePage).engine;
    saved[GameId.merge] = merge.toJson().toString();
    await backHome(tester, GameId.merge);

    // ---- 5. 솔리테어: START → 덱 탭 2번 ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.solitaire);
    await tester.pumpAndSettle();
    for (var k = 0; k < 2; k++) {
      await tester.tapAt(tester.getCenter(find.byKey(const Key('pile-0'))));
      await tester.pumpAndSettle();
    }
    final solitaire = stateOf<SolitairePageState>(tester, SolitairePage).engine;
    expect(solitaire.moves, 2);
    saved[GameId.solitaire] = solitaire.toJson().toString();
    await backHome(tester, GameId.solitaire);

    // ---- 6. 오목: START → 쉬움 → 가운데 → 컴퓨터 응수 ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.omok);
    await pickEasy(tester);
    final rect = tester.getRect(find.byType(OmokBoard));
    final pitch = rect.width / 15;
    final inset = pitch * 11.5 / 24;
    await tester.tapAt(
      rect.topLeft + Offset(inset + 7 * pitch, inset + 7 * pitch),
    );
    await tester.pump();
    final omok = stateOf<OmokPageState>(tester, OmokPage).engine;
    expect(omok.at(OmokEngine.center), Stone.black);
    await tester.pump(omokThinkDelay);
    await tester.pumpAndSettle();
    expect(omok.moveCount, 2);
    saved[GameId.omok] = omok.toJson().toString();
    await backHome(tester, GameId.omok);

    // ---- 7. 비행기 슈팅: START → 밀어서 움직이기 → 폭탄 → 뒤로 ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.shooter);
    await run(tester, 800);
    final shooter = stateOf<ShooterPageState>(tester, ShooterPage).engine;
    final planeX = shooter.x;
    await tester.drag(
      find.byKey(const ValueKey('shooter-sky')),
      const Offset(60, -40),
    );
    await run(tester, 300);
    expect(shooter.x, greaterThan(planeX + 20));
    await tester.tap(find.byKey(const ValueKey('shooter-bomb')));
    await run(tester, 100);
    expect(shooter.bombs, 1);
    await backHome(tester, GameId.shooter);
    final shooterX = shooter.x;

    // ---- 8. 마지막 게임: START → 첫 문 통과 → 둘째 스테이지에서 뒤로 ----
    await swipe(tester, next: true);
    await pressStart(tester, GameId.finale);
    await run(tester, 800);
    final finale = stateOf<FinalePageState>(tester, FinalePage);
    expect(finale.stage.id, StageId.blocks);
    finale.stage.clear();
    await run(tester, 2500);
    expect(finale.phase, FinalePhase.play);
    expect(finale.stage.id, StageId.sudoku);
    await backHome(tester, GameId.finale);

    // ---- 앱 다시 띄움 ----
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);
    // 가장 최근 저장 = 마지막 게임. 스테이지 처음부터 이어진다.
    expect(currentHomeGame(tester), GameId.finale);
    await pressStart(tester, GameId.finale);
    await run(tester, 800);
    expect(
      stateOf<FinalePageState>(tester, FinalePage).run.stage,
      StageId.sudoku,
    );
    await backHome(tester, GameId.finale);
    await swipe(tester, next: false);

    // ---- 거꾸로: 슈팅 → 오목 → 솔리테어 → 합치기 → 지뢰 → 블록 → 스도쿠 ----
    Future<void> resume(GameId id) async {
      expect(currentHomeGame(tester), id);
      expect(
        find.byKey(ValueKey('home-resume-${id.name}')),
        findsOneWidget,
        reason: '다시 띄운 뒤 ${id.name} 이어서 줄',
      );
      await pressStart(tester, id);
    }

    await resume(GameId.shooter);
    await run(tester, 800);
    expect(find.byKey(const ValueKey('shooter-sky')), findsOneWidget);
    final shooter2 = stateOf<ShooterPageState>(tester, ShooterPage).engine;
    expect(shooter2.bombs, 1);
    expect(shooter2.x, closeTo(shooterX, 0.01));
    // 실시간 게임은 멈춤 시트부터 뜬다.
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await tester.tap(find.text('계속하기'));
    await run(tester, 500);
    await backHome(tester, GameId.shooter);
    await swipe(tester, next: false);

    await resume(GameId.omok);
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    expect(
      stateOf<OmokPageState>(tester, OmokPage).engine.toJson().toString(),
      saved[GameId.omok],
    );
    await backHome(tester, GameId.omok);

    await swipe(tester, next: false);
    await resume(GameId.solitaire);
    await tester.pumpAndSettle();
    final sol2 = stateOf<SolitairePageState>(tester, SolitairePage).engine;
    expect(sol2.moves, 2);
    expect(sol2.toJson().toString(), saved[GameId.solitaire]);
    await backHome(tester, GameId.solitaire);

    await swipe(tester, next: false);
    await resume(GameId.merge);
    await tester.pumpAndSettle();
    expect(
      stateOf<MergePageState>(tester, MergePage).engine.toJson().toString(),
      saved[GameId.merge],
    );
    await backHome(tester, GameId.merge);

    await swipe(tester, next: false);
    await resume(GameId.mines);
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    expect(
      stateOf<MinesPageState>(tester, MinesPage).engine.toJson().toString(),
      saved[GameId.mines],
    );
    await backHome(tester, GameId.mines);

    // 블록 내리기는 이어 하면 멈춤 시트(04)부터(계획 M2) — 난이도 시트는 없음.
    await swipe(tester, next: false);
    expect(find.textContaining('$blocksScore점'), findsOneWidget);
    await resume(GameId.blocks);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    final blocks2 = stateOf<BlocksPageState>(tester, BlocksPage).engine;
    expect(blocks2.score, blocksScore);
    expect(blocks2.toJson()['grid'].toString(), blocksGrid);
    await tester.tap(find.text('계속하기'));
    await run(tester, 300);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    await backHome(tester, GameId.blocks);

    await swipe(tester, next: false);
    expect(find.textContaining('$sudokuLeft칸 남음'), findsOneWidget);
    await resume(GameId.sudoku);
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    expect(
      stateOf<SudokuPageState>(tester, SudokuPage).engine.toJson().toString(),
      saved[GameId.sudoku],
    );
    await backHome(tester, GameId.sudoku);

    // ---- 기록과 설정 ----
    await tester.tap(find.byTooltip('기록과 설정'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
