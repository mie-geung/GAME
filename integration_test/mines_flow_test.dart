import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서: 지뢰 찾기 쉬움을 시작해 가운데를 열고 나간 뒤,
/// 앱을 다시 띄워 홈의 START(이어서 줄)로 같은 열린 칸이 돌아오는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  MinesPageState page(WidgetTester tester) =>
      tester.state<MinesPageState>(find.byType(MinesPage));

  testWidgets('지뢰 찾기: 쉬움 → 가운데 열기 → 앱 다시 띄움 → 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsNothing);
    await tapHomeStart(tester, GameId.mines);
    await tester.tap(find.text('쉬움'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(MinesPage), findsOneWidget);
    expect(page(tester).engine.started, isFalse);

    await tester.tap(find.byKey(const ValueKey('mines-cell-40')));
    await tester.pumpAndSettle();
    final e = page(tester).engine;
    expect(e.started, isTrue);
    expect(e.isOpen(40), isTrue);
    final cells = e.toJson()['cells'];
    final left = e.minesLeft;

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(MinesPage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-mines')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);

    expect(find.byKey(const ValueKey('home-resume-mines')), findsOneWidget);
    expect(find.textContaining('지뢰 $left개 남음'), findsOneWidget);
    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.mines);
    await tapHomeResume(tester, GameId.mines);
    expect(page(tester).engine.toJson()['cells'], cells);
    expect(page(tester).engine.isOpen(40), isTrue);
    expect(page(tester).clock.isRunning, isTrue);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
