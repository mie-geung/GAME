import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/sudoku/sudoku_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서: 스도쿠를 시작해 숫자를 넣고 나간 뒤, 앱을 다시 띄워
/// 홈의 START(이어서 줄)로 같은 판이 돌아오는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  SudokuPageState page(WidgetTester tester) =>
      tester.state<SudokuPageState>(find.byType(SudokuPage));

  testWidgets('스도쿠: 시작 → 숫자 두 개 → 앱 다시 띄움 → 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    expect(find.byKey(const ValueKey('home-resume-sudoku')), findsNothing);
    await tapHomeStart(tester, GameId.sudoku);
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    // 선택된 칸에 맞는 숫자, 다음 빈칸에 메모 하나.
    final e = page(tester).engine;
    final first = e.selected;
    final right = e.puzzle.solution[first];
    await tester.tap(find.byKey(ValueKey('sudoku-digit-$right')));
    await tester.pumpAndSettle();
    final second = List.generate(
      81,
      (i) => i,
    ).firstWhere((i) => e.valueAt(i) == 0);
    await tester.tap(find.byKey(ValueKey('sudoku-cell-$second')));
    await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
    await tester.tap(find.byKey(const ValueKey('sudoku-digit-1')));
    await tester.pumpAndSettle();
    final left = e.emptyCount;
    final givens = List.of(e.puzzle.givens);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-resume-sudoku')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);

    expect(find.byKey(const ValueKey('home-resume-sudoku')), findsOneWidget);
    expect(find.textContaining('이어서 해요 · 보통 · '), findsOneWidget);
    expect(find.textContaining('$left칸 남음'), findsOneWidget);
    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.sudoku);
    await tapHomeResume(tester, GameId.sudoku);

    final back = page(tester).engine;
    expect(back.puzzle.givens, givens);
    expect(back.valueAt(first), right);
    expect(back.notesAt(second), 1);
    expect(back.selected, second);
    expect(back.notesMode, isTrue);
    expect(find.text('메모 켜짐'), findsOneWidget);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
