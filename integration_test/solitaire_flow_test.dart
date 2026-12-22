import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서: 솔리테어를 시작해 덱을 두 번 넘기고 나간 뒤,
/// 앱을 다시 띄워 홈의 START(이어서 줄)로 같은 판·이동 수가 돌아오는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  SolitairePageState page(WidgetTester tester) =>
      tester.state<SolitairePageState>(find.byType(SolitairePage));

  testWidgets('솔리테어: 시작 → 덱 2번 → 앱 다시 띄움 → 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    expect(find.byKey(const ValueKey('home-resume-solitaire')), findsNothing);
    await tapHomeStart(tester, GameId.solitaire);
    expect(find.byType(SolitairePage), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await tester.tapAt(tester.getCenter(find.byKey(const Key('pile-0'))));
      await tester.pumpAndSettle();
    }
    final e = page(tester).engine;
    expect(e.wasteCards.length, 2);
    expect(e.moves, 2);
    expect(find.text('이동 2'), findsOneWidget);
    final state = e.toJson().toString();

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(SolitairePage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-solitaire')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);

    expect(find.byKey(const ValueKey('home-resume-solitaire')), findsOneWidget);
    expect(find.textContaining('남은 카드 52장'), findsOneWidget);
    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.solitaire);
    await tapHomeResume(tester, GameId.solitaire);
    expect(page(tester).engine.moves, 2);
    expect(find.text('이동 2'), findsOneWidget);
    expect(page(tester).engine.toJson().toString(), state);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
