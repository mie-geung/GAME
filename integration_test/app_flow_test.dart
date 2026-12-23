import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/screens/settings_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/fake_game.dart';
import '../test/support/harness.dart';

/// 실제 앱(Linux 데스크톱)에서: 설정을 바꾸고, 가짜 게임을 몇 수 두고,
/// 앱을 다시 띄우면(저장소를 다시 열면) 그대로 남아 있는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester, FakeGames fakes) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(
        key: UniqueKey(), // 새 앱처럼 처음부터 다시 만든다
        storage: storage,
        games: fakes.both,
        locale: const Locale('ko'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('설정과 하던 게임이 앱을 다시 띄워도 남는다', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    final fakes = FakeGames();
    await launch(tester, fakes);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsNothing);

    // 설정에서 효과음을 끈다.
    await tester.tap(find.byTooltip('기록과 설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('효과음'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    // 가짜 게임(블록 내리기 자리)을 열고 두 수를 둔 뒤 뒤로.
    await tapHomeStart(tester, GameId.blocks);
    await tester.tap(find.byKey(const ValueKey('fake-move')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fake-move')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    final again = FakeGames();
    await launch(tester, again);

    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);
    expect(find.textContaining('2수'), findsOneWidget);

    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.blocks);
    await tapHomeResume(tester, GameId.blocks);
    expect(find.text('moves 2'), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('기록과 설정'));
    await tester.pumpAndSettle();
    final storage = await PrefsStorage.open();
    expect(storage.getString('settings'), contains('"sound":false'));
    // 화면의 효과음 스위치도 꺼져 있다.
    expect(
      tester.widget<GameSwitch>(find.byType(GameSwitch).first).value,
      isFalse,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
