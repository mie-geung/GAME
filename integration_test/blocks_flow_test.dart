import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/harness.dart';

/// 실제 앱(Linux)에서: 블록 내리기를 시작해 두 번 떨어뜨리고 나간 뒤,
/// 앱을 다시 띄워 홈의 START(이어서 줄) → 멈춤 시트 → 계속하기로 같은 점수가 돌아오는지 본다.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    final storage = await PrefsStorage.open();
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), storage: storage, locale: const Locale('ko')),
    );
    await tester.pumpAndSettle();
  }

  /// 게임이 도는 동안은 pumpAndSettle 대신 시간을 조금씩 흘린다.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  BlocksPageState page(WidgetTester tester) =>
      tester.state<BlocksPageState>(find.byType(BlocksPage));

  testWidgets('블록 내리기: 시작 → 떨어뜨리기 2번 → 앱 다시 띄움 → 이어 하기', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await launch(tester);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsNothing);
    await tapHomeStart(tester, GameId.blocks, settle: false);
    await run(tester, 800);
    expect(find.byType(BlocksPage), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('blocks-hardDrop')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('blocks-hardDrop')));
    await tester.pump();
    final e = page(tester).engine;
    expect(e.lockCount, 2);
    final score = e.score;
    expect(score, greaterThan(0));
    final grid = e.toJson()['grid'];

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(BlocksPage), findsNothing);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);

    // 앱을 다시 띄운다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.reload();
    await launch(tester);

    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);
    expect(find.textContaining('$score점'), findsOneWidget);
    // 다시 띄우면 그 게임 페이지가 처음 → START로 같은 판.
    expect(currentHomeGame(tester), GameId.blocks);
    await tapHomeResume(tester, GameId.blocks);
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    expect(page(tester).engine.score, score);
    expect(page(tester).engine.toJson()['grid'], grid);
    await tester.tap(find.text('계속하기'));
    await run(tester, 600);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(page(tester).engine.score, score);
    expect(page(tester).clock.isRunning, isTrue);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
