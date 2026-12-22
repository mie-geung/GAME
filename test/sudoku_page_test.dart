import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';
import 'package:game/src/games/sudoku/sudoku_page.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:game/src/widgets/result_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/sudoku_fixtures.dart';

/// 스도쿠만 켠 게임 목록. 퍼즐은 [make]로 고정한다.
List<GameInfo> sudokuGames(SudokuPuzzle Function() make) {
  final base = findGame(gameRegistry, GameId.sudoku)!;
  return [
    GameInfo(
      id: GameId.sudoku,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      difficultyHint: base.difficultyHint,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) =>
          SudokuPage(launch: launch, generate: fixedGenerator(make)),
    ),
  ];
}

/// 홈 → 스도쿠 → 05(보통) → 시작하기.
Future<void> openSudoku(WidgetTester tester) async {
  await tapHomeStart(tester, GameId.sudoku);
  await tester.pumpAndSettle();
  await tester.tap(find.text('시작하기'));
  await tester.pumpAndSettle();
}

Future<MemoryStorage> startGame(
  WidgetTester tester, {
  SudokuPuzzle Function() make = knownSudoku,
  MemoryStorage? storage,
}) async {
  final s = storage ?? MemoryStorage();
  await pumpGameApp(tester, storage: s, games: sudokuGames(make));
  await openSudoku(tester);
  return s;
}

SudokuPageState page(WidgetTester tester) =>
    tester.state<SudokuPageState>(find.byType(SudokuPage));

Finder cell(int i) => find.byKey(ValueKey('sudoku-cell-$i'));
Finder digit(int d) => find.byKey(ValueKey('sudoku-digit-$d'));

/// 칸 [i] 안의 큰 숫자 글자.
Text cellText(WidgetTester tester, int i, int d) => tester.widget<Text>(
  find.descendant(of: cell(i), matching: find.text('$d')),
);

int answer(int i) => int.parse(knownSolution[i]);

void main() {
  testWidgets('새 게임: 판·도구·숫자판·안내, 바로 저장된다', (tester) async {
    final storage = await startGame(tester);
    expect(find.byType(SudokuPage), findsOneWidget);
    expect(find.text('보통'), findsOneWidget);
    expect(find.text('칸을 누르고 숫자를 골라요'), findsOneWidget);
    expect(find.text('되돌리기'), findsOneWidget);
    expect(find.text('지우기'), findsOneWidget);
    expect(find.text('메모 켜기'), findsOneWidget);
    // 판 크기: 393 폭에서 360.
    expect(
      tester.getSize(find.byKey(const ValueKey('sudoku-cell-0'))),
      const Size(40, 40),
    );
    final save = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect(save['difficulty'], 'normal');
    expect(save['progress'], {'kind': 'cellsLeft', 'value': 51});
    await unmount(tester);
  });

  testWidgets('실제 생성기로도 열린다(기본 레지스트리)', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage());
    await openSudoku(tester);
    final e = page(tester).engine;
    expect(e.puzzle.givenCount, inInclusiveRange(32, 35));
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('칸 탭 → 선택 시맨틱과 바탕색', (tester) async {
    final handle = tester.ensureSemantics();
    await startGame(tester);
    await tester.tap(cell(40));
    await tester.pump();
    expect(page(tester).engine.selected, 40);
    final data = tester
        .getSemantics(find.bySemanticsLabel('5행 5열, 빈칸'))
        .getSemanticsData();
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    Color bg(int i) => (tester.widget<Container>(
      find.descendant(of: cell(i), matching: find.byType(Container)).first,
    )).color!;
    expect(bg(40), GameColors.divider);
    expect(bg(44), GameColors.surface); // 같은 줄
    expect(bg(4), GameColors.surface); // 같은 열
    expect(bg(30), GameColors.surface); // 같은 상자
    expect(bg(0), GameColors.white);
    // 같은 숫자 바탕 강조는 없다: 같은 줄이 아닌 다른 5 칸은 흰색.
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('숫자판 → 파란 숫자, 틀린 숫자 → 빨강 + "틀림"', (tester) async {
    final handle = tester.ensureSemantics();
    await startGame(tester);
    await tester.tap(cell(2));
    await tester.tap(digit(4));
    await tester.pump();
    expect(cellText(tester, 2, 4).style!.color, GameColors.blue);
    expect(find.bySemanticsLabel('1행 3열, 4'), findsOneWidget);
    await tester.tap(cell(3));
    await tester.tap(digit(1)); // 답은 6
    await tester.pump();
    expect(cellText(tester, 3, 1).style!.color, GameColors.red);
    expect(find.bySemanticsLabel('1행 4열, 1, 틀림'), findsOneWidget);
    // 처음 숫자는 먹색.
    expect(cellText(tester, 0, 5).style!.color, GameColors.ink);
    expect(find.bySemanticsLabel('1행 1열, 5, 처음 숫자'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('메모 켜기 → 작은 숫자 + toggled, 숫자판 라벨이 바뀐다', (tester) async {
    final handle = tester.ensureSemantics();
    await startGame(tester);
    SemanticsData notesData(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();
    expect(notesData('메모 켜기').flagsCollection.isToggled, Tristate.isFalse);
    expect(find.bySemanticsLabel('1 넣기'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
    await tester.pump();
    expect(find.text('메모 켜짐'), findsOneWidget);
    expect(notesData('메모 켜짐').flagsCollection.isToggled, Tristate.isTrue);
    expect(find.bySemanticsLabel('메모 1'), findsOneWidget);
    await tester.tap(cell(2));
    await tester.tap(digit(1));
    await tester.tap(digit(4));
    await tester.pump();
    final small = cellText(tester, 2, 1);
    expect(small.style!.fontSize, closeTo(9, 0.01));
    expect(small.style!.color, GameColors.sub);
    expect(find.bySemanticsLabel('1행 3열, 빈칸, 메모 1 4'), findsOneWidget);
    // 메모 켜짐 바탕은 surface.
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byKey(const ValueKey('sudoku-notes')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, GameColors.surface);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('되돌리기와 지우기', (tester) async {
    await startGame(tester);
    tapOf(WidgetTester t, String key) => t
        .widget<InkWell>(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(InkWell),
          ),
        )
        .onTap;
    expect(tapOf(tester, 'sudoku-undo'), isNull);
    expect(tapOf(tester, 'sudoku-erase'), isNull);
    await tester.tap(cell(2));
    await tester.tap(digit(4));
    await tester.pump();
    expect(tapOf(tester, 'sudoku-erase'), isNotNull);
    await tester.tap(find.byKey(const ValueKey('sudoku-erase')));
    await tester.pump();
    expect(page(tester).engine.valueAt(2), 0);
    await tester.tap(find.byKey(const ValueKey('sudoku-undo')));
    await tester.pump();
    expect(page(tester).engine.valueAt(2), 4);
    await tester.tap(find.byKey(const ValueKey('sudoku-undo')));
    await tester.pump();
    expect(page(tester).engine.valueAt(2), 0);
    expect(tapOf(tester, 'sudoku-undo'), isNull);
    await unmount(tester);
  });

  testWidgets('다 쓴 숫자는 흐리고 누를 수 없다', (tester) async {
    final handle = tester.ensureSemantics();
    await startGame(tester);
    for (var i = 0; i < 81; i++) {
      if (knownPuzzle[i] == '0' && answer(i) == 9) {
        await tester.tap(cell(i));
        await tester.tap(digit(9));
      }
    }
    await tester.pump();
    final nine = tester.widget<Text>(
      find.descendant(of: digit(9), matching: find.text('9')),
    );
    expect(nine.style!.color, GameColors.border);
    final data = tester
        .getSemantics(find.bySemanticsLabel('9 넣기'))
        .getSemanticsData();
    expect(data.flagsCollection.isEnabled, Tristate.isFalse);
    final empty = List.generate(
      81,
      (i) => i,
    ).firstWhere((i) => page(tester).engine.valueAt(i) == 0);
    await tester.tap(cell(empty));
    await tester.tap(digit(9));
    await tester.pump();
    expect(page(tester).engine.valueAt(empty), 0);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('마지막 칸 → 06 "다 풀었어요" + 기록 + 저장 삭제 → 처음으로', (tester) async {
    final storage = await startGame(
      tester,
      make: () => almostSolved(blanks: 1),
    );
    expect(storage.values['save.sudoku'], isNotNull);
    await tester.tap(digit(4)); // 칸 2의 답
    await tester.pumpAndSettle();
    expect(find.text('다 풀었어요'), findsOneWidget);
    expect(find.text('스도쿠 · 보통'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    expect(storage.values['save.sudoku'], isNull);
    final rec = jsonDecode(storage.values['records.sudoku']!) as Map;
    expect((rec['b'] as Map)['normal']['wins'], 1);
    expect((rec['b'] as Map)['normal']['bestMs'], isA<int>());
    expect(page(tester).isOver, isTrue);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(find.byType(SudokuPage), findsNothing);
    expect(
      find.byKey(const ValueKey('home-resume-sudoku')),
      findsNothing,
      reason: '끝난 판은 살아나지 않는다',
    );
    expect(storage.values['save.sudoku'], isNull);
    await unmount(tester);
  });

  testWidgets('결과 "새 게임" → 05 → 고른 난이도로 새 판', (tester) async {
    final storage = await startGame(
      tester,
      make: () => almostSolved(blanks: 1),
    );
    await tester.tap(digit(4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('어려움'));
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultCard), findsNothing);
    final p = page(tester);
    expect(p.isOver, isFalse);
    expect(p.difficulty.name, 'hard');
    expect(find.text('어려움'), findsOneWidget);
    expect(p.clock.isRunning, isTrue);
    final save = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect(save['difficulty'], 'hard');
    await unmount(tester);
  });

  testWidgets('뒤로 → 저장 → 홈 카드 "N칸 남음" → 이어 하기로 같은 판', (tester) async {
    final storage = await startGame(tester);
    await tester.tap(cell(2));
    await tester.tap(digit(4));
    await tester.tap(cell(3));
    await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
    await tester.tap(digit(2));
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    final save = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect(save['progress'], {'kind': 'cellsLeft', 'value': 50});
    final savedMs = save['elapsedMs'] as int;
    expect(find.byKey(const ValueKey('home-resume-sudoku')), findsOneWidget);
    expect(find.textContaining('50칸 남음'), findsOneWidget);

    await tapHomeResume(tester, GameId.sudoku);
    await tester.pumpAndSettle();
    final e = page(tester).engine;
    expect(e.valueAt(2), 4);
    expect(e.notesAt(3), 2);
    expect(e.selected, 3);
    expect(e.notesMode, isTrue);
    expect(page(tester).clock.elapsedMs, greaterThanOrEqualTo(savedMs));
    expect(e.canUndo, isTrue);
    await unmount(tester);
  });

  testWidgets('저장에서 이어 하기: 값·메모·선택·시간 복원', (tester) async {
    final e = SudokuEngine(knownSudoku())
      ..select(2)
      ..input(4)
      ..select(3)
      ..toggleNotesMode()
      ..input(6)
      ..select(40);
    final storage = MemoryStorage({
      'save.sudoku': saveJson(
        'sudoku',
        difficulty: 'easy',
        state: jsonDecode(jsonEncode(e.toJson())) as Map<String, Object?>,
      ),
    });
    await pumpGameApp(
      tester,
      storage: storage,
      games: sudokuGames(knownSudoku),
    );
    expect(find.textContaining('12:34'), findsOneWidget);
    await tapHomeResume(tester, GameId.sudoku);
    await tester.pumpAndSettle();
    final p = page(tester);
    expect(p.difficulty.name, 'easy');
    expect(find.text('쉬움'), findsOneWidget);
    expect(find.text('12:34'), findsOneWidget);
    expect(p.engine.valueAt(2), 4);
    expect(p.engine.notesAt(3), 32);
    expect(p.engine.selected, 40);
    expect(p.engine.notesMode, isTrue);
    expect(find.text('메모 켜짐'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('손상된 저장 → 같은 난이도 새 판, 옛 판은 지워진다', (tester) async {
    final storage = MemoryStorage({
      'save.sudoku': saveJson(
        'sudoku',
        difficulty: 'hard',
        state: const {'givens': 'broken'},
      ),
    });
    await pumpGameApp(
      tester,
      storage: storage,
      games: sudokuGames(knownSudoku),
    );
    await tapHomeResume(tester, GameId.sudoku);
    await tester.pumpAndSettle();
    expect(find.byType(SudokuPage), findsOneWidget);
    expect(page(tester).difficulty.name, 'hard');
    expect(page(tester).engine.emptyCount, 51);
    final save = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect((save['state'] as Map)['givens'], knownPuzzle);
    expect(save['elapsedMs'], lessThan(754000));
    await unmount(tester);
  });

  testWidgets('키보드: 숫자·Backspace·화살표(가장자리에서 멈춤)', (tester) async {
    await startGame(tester);
    final p = page(tester);
    expect(p.engine.selected, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(p.engine.valueAt(2), 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(p.engine.valueAt(2), 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad4);
    await tester.pump();
    expect(p.engine.valueAt(2), 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    expect(p.engine.valueAt(2), 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    expect(p.engine.selected, 2, reason: '맨 위 줄에서 멈춤');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(p.engine.selected, 11);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(p.engine.selected, 9, reason: '왼쪽 끝에서 멈춤');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(p.engine.selected, 10);
    await unmount(tester);
  });

  testWidgets('끝난 판에서는 칸·숫자판·키보드가 듣지 않는다', (tester) async {
    await startGame(tester, make: () => almostSolved(blanks: 1));
    await tester.tap(digit(4));
    await tester.pumpAndSettle();
    final p = page(tester);
    final before = p.engine.selected;
    // 대화상자 뒤라 직접 부른다: 끝난 판의 입력 무시.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(p.engine.selected, before);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    await unmount(tester);
  });

  testWidgets('칸 81개 모두 화면 읽기 라벨, 도구 버튼 라벨', (tester) async {
    final handle = tester.ensureSemantics();
    await startGame(tester);
    for (var i = 0; i < 81; i++) {
      final r = i ~/ 9 + 1, c = i % 9 + 1;
      expect(
        find.bySemanticsLabel(RegExp('^$r행 $c열, ')),
        findsOneWidget,
        reason: '칸 $i',
      );
    }
    expect(find.bySemanticsLabel('스도쿠 판'), findsOneWidget);
    expect(find.bySemanticsLabel('되돌리기'), findsOneWidget);
    expect(find.bySemanticsLabel('지우기'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('영어: 라벨과 도구 글자', (tester) async {
    final handle = tester.ensureSemantics();
    usePhoneSize(tester);
    await tester.pumpWidget(
      GameApp(
        storage: MemoryStorage(),
        games: sudokuGames(knownSudoku),
        locale: const Locale('en'),
        versionLoader: () async => '1.0.0',
      ),
    );
    await tester.pumpAndSettle();
    await tapHomeStart(tester, GameId.sudoku);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Tap a cell, then pick a number'), findsOneWidget);
    expect(find.bySemanticsLabel('Row 1, column 1, 5, given'), findsOneWidget);
    expect(find.bySemanticsLabel('Row 1, column 3, empty'), findsOneWidget);
    expect(find.bySemanticsLabel('Enter 1'), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  group('화면 크기·글자 크기에서 넘침 없음', () {
    for (final size in const [Size(393, 852), Size(375, 667), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()} × $scale', (
          tester,
        ) async {
          final storage = MemoryStorage();
          await pumpGameApp(
            tester,
            storage: storage,
            games: sudokuGames(knownSudoku),
            textScale: scale,
          );
          tester.view.physicalSize = size * 3;
          await tester.pumpAndSettle();
          await openSudoku(tester);
          // 메모를 켜서 가장 긴 도구 글자로.
          await tester.tap(find.byKey(const ValueKey('sudoku-notes')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final board = tester.getSize(cell(0)).width * 9;
          expect(board, lessThanOrEqualTo(size.width - 32 + 0.01));
          expect(board, greaterThan(150));
          // 숫자판이 화면 안에 있다.
          final pad = tester.getRect(digit(9));
          expect(pad.bottom, lessThanOrEqualTo(size.height));
          await unmount(tester);
        });
      }
    }
  });
}
