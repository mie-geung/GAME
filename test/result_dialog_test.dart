import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:game/src/theme/game_theme.dart';
import 'package:game/src/widgets/result_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

/// 버튼을 누르면 결과 카드를 띄우는 작은 앱.
Future<List<ResultAction>> _pump(
  WidgetTester tester, {
  required bool isNewBest,
}) async {
  usePhoneSize(tester);
  final results = <ResultAction>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildGameTheme(),
      locale: const Locale('ko'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                results.add(
                  await showResultDialog(
                    context,
                    title: '다 풀었어요',
                    subtitle: '스도쿠 · 보통',
                    headline: '04:48',
                    isNewBest: isNewBest,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  testWidgets('최고 기록이면 알약을 보인다', (tester) async {
    await _pump(tester, isNewBest: true);
    expect(find.text('다 풀었어요'), findsOneWidget);
    expect(find.text('스도쿠 · 보통'), findsOneWidget);
    expect(find.text('04:48'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
  });

  testWidgets('최고 기록이 아니면 알약을 숨긴다', (tester) async {
    await _pump(tester, isNewBest: false);
    expect(find.text('최고 기록'), findsNothing);
  });

  testWidgets('새 게임 → newGame', (tester) async {
    final results = await _pump(tester, isNewBest: false);
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(results, [ResultAction.newGame]);
  });

  testWidgets('목록으로 → home', (tester) async {
    final results = await _pump(tester, isNewBest: false);
    await tester.tap(find.text('목록으로'));
    await tester.pumpAndSettle();
    expect(results, [ResultAction.home]);
  });

  testWidgets('바깥을 눌러도 닫히지 않는다', (tester) async {
    final results = await _pump(tester, isNewBest: false);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('다 풀었어요'), findsOneWidget);
    expect(results, isEmpty);
  });

  testWidgets('시스템 뒤로 = 목록으로', (tester) async {
    final results = await _pump(tester, isNewBest: false);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('다 풀었어요'), findsNothing);
    expect(results, [ResultAction.home]);
  });
}
