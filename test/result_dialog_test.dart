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
  String subtitle = '스도쿠 · 보통',
  String? detail,
  String? newGameLabel,
  String? homeLabel,
  ResultAction backAction = ResultAction.home,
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
                    subtitle: subtitle,
                    headline: '04:48',
                    isNewBest: isNewBest,
                    detail: detail,
                    newGameLabel: newGameLabel,
                    homeLabel: homeLabel,
                    backAction: backAction,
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

  testWidgets('detail·newGameLabel이 없으면 기본(새 게임, 작은 줄 없음)', (tester) async {
    await _pump(tester, isNewBest: false);
    expect(find.text('새 게임'), findsOneWidget);
    expect(find.text('다시 하기'), findsNothing);
  });

  testWidgets('Figma 16: 부제 "점수", 작은 줄, "다시 하기" 순서', (tester) async {
    final results = await _pump(
      tester,
      isNewBest: false,
      subtitle: '점수',
      detail: '최고 점수 12,480 · 줄 64',
      newGameLabel: '다시 하기',
    );
    expect(find.text('점수'), findsOneWidget);
    expect(find.text('최고 점수 12,480 · 줄 64'), findsOneWidget);
    expect(find.text('새 게임'), findsNothing);
    double y(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(y('다 풀었어요'), lessThan(y('점수')));
    expect(y('점수'), lessThan(y('04:48')));
    expect(y('04:48'), lessThan(y('최고 점수 12,480 · 줄 64')));
    expect(y('최고 점수 12,480 · 줄 64'), lessThan(y('다시 하기')));
    await tester.tap(find.text('다시 하기'));
    await tester.pumpAndSettle();
    expect(results, [ResultAction.newGame]);
  });

  testWidgets('작은 줄과 최고 기록 알약이 함께 보이면 알약이 아래', (tester) async {
    await _pump(tester, isNewBest: true, detail: 'detail line');
    expect(
      tester.getTopLeft(find.text('detail line')).dy,
      lessThan(tester.getTopLeft(find.text('최고 기록')).dy),
    );
  });

  testWidgets('homeLabel: 아래 글자 버튼 글이 바뀌고 home을 돌려준다', (tester) async {
    final results = await _pump(
      tester,
      isNewBest: false,
      newGameLabel: '계속하기',
      homeLabel: '여기서 끝내기',
    );
    expect(find.text('목록으로'), findsNothing);
    await tester.tap(find.text('여기서 끝내기'));
    await tester.pumpAndSettle();
    expect(results, [ResultAction.home]);
  });

  testWidgets('backAction: 시스템 뒤로가 그 값을 돌려준다', (tester) async {
    final results = await _pump(
      tester,
      isNewBest: false,
      backAction: ResultAction.newGame,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(results, [ResultAction.newGame]);
  });

  testWidgets('backAction 기본값: 시스템 뒤로 = home', (tester) async {
    final results = await _pump(tester, isNewBest: false);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(results, [ResultAction.home]);
  });
}
