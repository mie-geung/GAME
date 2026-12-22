import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서: 숫자 합치기를 시작해 두 번 밀고 나간 뒤,
/// 앱을 다시 띄워 홈의 START(이어서 줄)로 같은 판·점수가 돌아오는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  MergePageState page(WidgetTester tester) =>
      tester.state<MergePageState>(find.byType(MergePage));

  final board = find.byKey(const ValueKey('merge-board'));

  testWidgets('숫자 합치기: 시작 → 스와이프 2번 → 앱 다시 띄움 → 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    expect(find.byKey(const ValueKey('home-resume-merge')), findsNothing);
    await tapHomeStart(tester, GameId.merge);
    expect(find.byType(MergePage), findsOneWidget);
    final start = page(tester).engine.toJson()['grid'];

    // 왼쪽·위·오른쪽으로 밀어 적어도 두 수는 움직이게 한다.
    var moves = 0;
    for (final d in const [
      Offset(-120, 0),
      Offset(0, -120),
      Offset(120, 0),
      Offset(0, 120),
    ]) {
      if (moves == 2) break;
      final before = page(tester).engine.toJson()['grid'];
      await tester.drag(board, d);
      await tester.pumpAndSettle();
      if (page(tester).engine.toJson()['grid'].toString() !=
          before.toString()) {
        moves++;
      }
    }
    expect(moves, 2);
    final e = page(tester).engine;
    expect(e.toJson()['grid'].toString(), isNot(start.toString()));
    final state = e.toJson();
    final score = e.score;

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(MergePage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-merge')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);

    expect(find.byKey(const ValueKey('home-resume-merge')), findsOneWidget);
    expect(find.textContaining('$score점'), findsOneWidget);
    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.merge);
    await tapHomeResume(tester, GameId.merge);
    expect(page(tester).engine.score, score);
    expect(page(tester).engine.toJson().toString(), state.toString());

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
