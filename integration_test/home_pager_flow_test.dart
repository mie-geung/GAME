import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서 새 첫 화면: 손가락으로 옆으로 밀어 지뢰 찾기로 가서
/// START → 쉬움 → 한 칸 열기 → 뒤로 → 앱 다시 띄우면 지뢰 찾기 페이지가 처음이고
/// "이어서 해요 · 쉬움 · …" 줄이 보이며 START로 같은 판이 돌아오는지 본다.
/// 그다음 오목 페이지까지 밀고 다시 띄워도 저장이 있는 지뢰 찾기가 처음(저장 우선).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  Future<void> relaunch(WidgetTester tester, SharedPreferences prefs) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);
  }

  /// 손가락으로 왼쪽으로 한 번 민다(다음 게임).
  Future<void> swipeLeft(WidgetTester tester) async {
    final pager = find.byKey(const ValueKey('home-pager'));
    final width = tester.getSize(pager).width;
    await tester.drag(pager, Offset(-width * 0.6, 0));
    await tester.pumpAndSettle();
  }

  MinesPageState page(WidgetTester tester) =>
      tester.state<MinesPageState>(find.byType(MinesPage));

  testWidgets('홈: 밀어서 지뢰 찾기 → START → 앱 다시 띄움 → 그 페이지에서 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    // 빈 저장: 첫 페이지는 Unknown, 이어서 줄 없음.
    expect(currentHomeGame(tester), GameId.finale);
    expect(find.textContaining('이어서 해요'), findsNothing);

    await swipeLeft(tester);
    expect(currentHomeGame(tester), GameId.sudoku);
    await swipeLeft(tester);
    expect(currentHomeGame(tester), GameId.blocks);
    await swipeLeft(tester);
    expect(currentHomeGame(tester), GameId.mines);
    expect(find.text('지뢰 찾기'), findsOneWidget);

    final start = find.byKey(const ValueKey('home-start-mines'));
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('쉬움'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(MinesPage), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('mines-cell-40')));
    await tester.pumpAndSettle();
    final cells = page(tester).engine.toJson()['cells'];
    expect(page(tester).engine.isOpen(40), isTrue);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    // 돌아오면 같은 페이지 + 이어서 줄.
    expect(currentHomeGame(tester), GameId.mines);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsOneWidget);

    await relaunch(tester, prefs);
    expect(currentHomeGame(tester), GameId.mines);
    expect(find.textContaining('이어서 해요 · 쉬움 · '), findsOneWidget);
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    expect(page(tester).engine.toJson()['cells'], cells);
    expect(page(tester).engine.isOpen(40), isTrue);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    // 오목까지 밀어 두고 다시 띄워도, 저장이 있는 지뢰 찾기가 처음.
    await swipeLeft(tester);
    await swipeLeft(tester);
    await swipeLeft(tester);
    expect(currentHomeGame(tester), GameId.omok);
    await relaunch(tester, prefs);
    expect(currentHomeGame(tester), GameId.mines);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
