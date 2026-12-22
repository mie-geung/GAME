import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/omok/omok_board.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서: 오목을 쉬움으로 시작해 가운데에 두고 컴퓨터 응수를 기다린 뒤
/// 나가고, 앱을 다시 띄워 홈의 START(이어서 줄)로 같은 돌이 돌아오는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  OmokPageState page(WidgetTester tester) =>
      tester.state<OmokPageState>(find.byType(OmokPage));

  testWidgets('오목: 시작(쉬움) → 가운데 → 컴퓨터 응수 → 앱 다시 띄움 → 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    expect(find.byKey(const ValueKey('home-resume-omok')), findsNothing);
    await tapHomeStart(tester, GameId.omok);
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('쉬움'));
    await tester.pump();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(OmokPage), findsOneWidget);
    expect(find.text('컴퓨터 · 쉬움'), findsOneWidget);

    // 판 가운데(7행 7열)를 누른다.
    final board = tester.getRect(find.byType(OmokBoard));
    final pitch = board.width / 15;
    final inset = pitch * 11.5 / 24;
    await tester.tapAt(
      board.topLeft + Offset(inset + 7 * pitch, inset + 7 * pitch),
    );
    await tester.pump();
    expect(page(tester).engine.at(OmokEngine.center), Stone.black);

    // 컴퓨터 응수를 기다린다.
    await tester.pump(omokThinkDelay);
    await tester.pumpAndSettle();
    final e = page(tester).engine;
    expect(e.moveCount, 2);
    expect(find.text('내 차례'), findsOneWidget);
    final moves = e.moves;

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(OmokPage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-omok')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);

    expect(find.byKey(const ValueKey('home-resume-omok')), findsOneWidget);
    expect(find.textContaining('이어서 해요 · 쉬움 · '), findsOneWidget);
    expect(find.textContaining('2수'), findsOneWidget);
    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.omok);
    await tapHomeResume(tester, GameId.omok);
    expect(page(tester).engine.moves, moves);
    expect(find.text('내 차례'), findsOneWidget);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
