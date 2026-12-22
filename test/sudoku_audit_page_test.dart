// 검정(M1) 화면 매트릭스: 크기·글자 크기·언어, 빠른 연타, 생명주기, 키보드.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/sudoku_fixtures.dart';
import 'sudoku_page_test.dart' show sudokuGames, openSudoku, page;

Finder cell(int i) => find.byKey(ValueKey('sudoku-cell-$i'));
Finder digit(int d) => find.byKey(ValueKey('sudoku-digit-$d'));

Future<void> setLifecycle(
  WidgetTester tester,
  List<AppLifecycleState> s,
) async {
  for (final state in s) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
}

void main() {
  group('크기 × 글자 × 언어 매트릭스: 넘침 없음, 판이 화면 안', () {
    const sizes = [
      Size(360, 640),
      Size(412, 915),
      Size(768, 1024),
      Size(1024, 768),
      Size(852, 393), // 가로 폰
      Size(667, 375),
    ];
    for (final size in sizes) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          testWidgets('${size.width.toInt()}×${size.height.toInt()} × $scale × '
              '${locale.languageCode}', (tester) async {
            await pumpGameApp(
              tester,
              storage: MemoryStorage(),
              games: sudokuGames(knownSudoku),
              textScale: scale,
              locale: locale,
            );
            tester.view.physicalSize = size * 3;
            await tester.pumpAndSettle();
            expect(
              find.text(locale.languageCode == 'ko' ? '스도쿠' : 'Sudoku'),
              findsWidgets,
            );
            await tapHomeStart(tester, GameId.sudoku);
            await tester.pumpAndSettle();
            // 글자가 크면 05 시트는 스크롤된다.
            final start = find.text(
              locale.languageCode == 'ko' ? '시작하기' : 'Start',
            );
            await tester.ensureVisible(start);
            await tester.pumpAndSettle();
            await tester.tap(start);
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final board = tester.getSize(cell(0)).width * 9;
            expect(board, lessThanOrEqualTo(size.width - 32 + 0.01));
            expect(
              tester.getRect(cell(80)).bottom,
              lessThanOrEqualTo(size.height),
            );
            expect(
              tester.getRect(digit(9)).bottom,
              lessThanOrEqualTo(size.height),
            );
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
          });
        }
      }
    }
  });

  testWidgets('Figma 10 배치(393×852): 판 x 16.5·폭 360, 도구·숫자판 순서', (
    tester,
  ) async {
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      games: sudokuGames(knownSudoku),
    );
    await openSudoku(tester);
    final c0 = tester.getRect(cell(0));
    final c80 = tester.getRect(cell(80));
    expect(c0.left, closeTo(16.5, 0.6));
    expect(c80.right - c0.left, closeTo(360, 0.01));
    final undo = tester.getRect(find.byKey(const ValueKey('sudoku-undo')));
    expect(undo.top - c80.bottom, closeTo(22, 0.6));
    final pad = tester.getRect(digit(1));
    expect(pad.top - undo.bottom, closeTo(29, 0.6));
    expect(pad.height, 56);
    expect(pad.width, closeTo(40, 0.01));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('빠른 연타: pump 없이 숫자 40번 → 마지막 저장 = 엔진 상태', (tester) async {
    final storage = MemoryStorage();
    await pumpGameApp(
      tester,
      storage: storage,
      games: sudokuGames(knownSudoku),
    );
    await openSudoku(tester);
    for (var k = 0; k < 40; k++) {
      await tester.tap(digit(1 + k % 9), warnIfMissed: false);
    }
    await tester.pump();
    final e = page(tester).engine;
    final saved = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect((saved['state'] as Map)['values'], e.toJson()['values']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('앱 숨김 → 저장(메모 포함), 돌아오면 멈춤 시트', (tester) async {
    final storage = MemoryStorage();
    await pumpGameApp(
      tester,
      storage: storage,
      games: sudokuGames(knownSudoku),
    );
    await openSudoku(tester);
    await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
    await tester.tap(cell(2));
    await tester.tap(digit(7));
    await tester.pump();
    await setLifecycle(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]);
    final saved = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect(((saved['state'] as Map)['notes'] as List)[2], 1 << 6);
    expect((saved['state'] as Map)['selected'], 2);
    expect(page(tester).clock.isRunning, isFalse);
    await setLifecycle(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pumpAndSettle();
    expect(find.text('계속하기'), findsOneWidget);
    // 멈춤 시트가 떠 있는 동안 키보드는 판에 닿지 않는다.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(page(tester).engine.valueAt(2), 0);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    expect(page(tester).clock.isRunning, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('결과 카드가 떠 있을 때 앱을 숨겨도 저장이 되살아나지 않는다', (tester) async {
    final storage = MemoryStorage();
    await pumpGameApp(
      tester,
      storage: storage,
      games: sudokuGames(() => almostSolved(blanks: 1)),
    );
    await openSudoku(tester);
    await tester.tap(digit(4));
    await tester.pumpAndSettle();
    expect(find.text('다 풀었어요'), findsOneWidget);
    await setLifecycle(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pumpAndSettle();
    expect(storage.values['save.sudoku'], isNull);
    expect(find.text('계속하기'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('멈춤 시트 "새 게임" → 05 → 쉬움: 새 판·새 저장·시계 0부터', (tester) async {
    final storage = MemoryStorage();
    await pumpGameApp(
      tester,
      storage: storage,
      games: sudokuGames(knownSudoku),
    );
    await openSudoku(tester);
    await tester.tap(cell(2));
    await tester.tap(digit(4));
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('쉬움'));
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    final p = page(tester);
    expect(p.difficulty.name, 'easy');
    expect(p.engine.valueAt(2), 0);
    expect(p.clock.elapsedMs, lessThan(1000));
    final saved = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect(saved['difficulty'], 'easy');
    expect(((saved['state'] as Map)['values'] as String)[2], '0');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('키보드: 메모 모드에서 숫자 = 메모, 키 반복은 숫자를 두 번 넣지 않는다', (tester) async {
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      games: sudokuGames(knownSudoku),
    );
    await openSudoku(tester);
    final p = page(tester);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(p.engine.valueAt(2), 0, reason: '반복 이벤트는 무시');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    expect(p.engine.valueAt(2), 4);
    await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(p.engine.notesAt(3), 1 << 1);
    // 도구 버튼을 누른 뒤에도 판이 키를 받는다.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    expect(p.engine.notesAt(3), (1 << 1) | (1 << 4));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('키보드 화살표: 81칸 × 4방향 모두 한 칸 이동, 가장자리에서 멈춤', (tester) async {
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      games: sudokuGames(knownSudoku),
    );
    await openSudoku(tester);
    final p = page(tester);
    final keys = {
      LogicalKeyboardKey.arrowUp: (-1, 0),
      LogicalKeyboardKey.arrowDown: (1, 0),
      LogicalKeyboardKey.arrowLeft: (0, -1),
      LogicalKeyboardKey.arrowRight: (0, 1),
    };
    for (var i = 0; i < 81; i++) {
      for (final entry in keys.entries) {
        p.engine.select(i);
        await tester.sendKeyEvent(entry.key);
        final r = (i ~/ 9 + entry.value.$1).clamp(0, 8);
        final c = (i % 9 + entry.value.$2).clamp(0, 8);
        expect(p.engine.selected, r * 9 + c, reason: '$i ${entry.key}');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
