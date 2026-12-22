// 검정(M1) 매트릭스 시험: 화면과 따로 만든 단순한 기준 구현과 대조한다.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';
import 'package:game/src/games/sudoku/sudoku_generator.dart';

import 'support/sudoku_fixtures.dart';

// ---- 기준 풀이기: 줄 순서대로 채우는 가장 단순한 백트래킹 ----

bool _fits(List<int> g, int i, int d) {
  final r = i ~/ 9, c = i % 9;
  for (var k = 0; k < 9; k++) {
    if (g[r * 9 + k] == d || g[k * 9 + c] == d) return false;
  }
  final br = r ~/ 3 * 3, bc = c ~/ 3 * 3;
  for (var y = br; y < br + 3; y++) {
    for (var x = bc; x < bc + 3; x++) {
      if (g[y * 9 + x] == d) return false;
    }
  }
  return true;
}

int naiveCount(List<int> grid, int limit) {
  final g = List<int>.of(grid);
  for (var i = 0; i < 81; i++) {
    if (g[i] == 0) continue;
    final d = g[i];
    g[i] = 0;
    final ok = _fits(g, i, d);
    g[i] = d;
    if (!ok) return 0;
  }
  var found = 0;
  void go(int i) {
    if (found >= limit) return;
    while (i < 81 && g[i] != 0) {
      i++;
    }
    if (i == 81) {
      found++;
      return;
    }
    for (var d = 1; d <= 9 && found < limit; d++) {
      if (_fits(g, i, d)) {
        g[i] = d;
        go(i + 1);
        g[i] = 0;
      }
    }
  }

  go(0);
  return found;
}

// ---- 기준 엔진: 되돌리기는 판 전체 사본으로 ----

class RefEngine {
  RefEngine(this.givens, this.solution)
    : values = List.of(givens),
      notes = List.filled(81, 0) {
    selected = values.contains(0) ? values.indexOf(0) : 0;
  }

  final List<int> givens, solution;
  List<int> values;
  List<int> notes;
  int selected = 0;
  bool notesMode = false;
  final List<(List<int>, List<int>, int)> stack = [];

  bool get solved {
    for (var i = 0; i < 81; i++) {
      if (values[i] != solution[i]) return false;
    }
    return true;
  }

  bool done(int d) {
    var n = 0;
    for (var i = 0; i < 81; i++) {
      if (values[i] == d && solution[i] == d) n++;
    }
    return n == 9;
  }

  bool peer(int a, int b) =>
      a != b &&
      (a ~/ 9 == b ~/ 9 ||
          a % 9 == b % 9 ||
          (a ~/ 27 == b ~/ 27 && (a % 9) ~/ 3 == (b % 9) ~/ 3));

  void snap() {
    stack.add((List.of(values), List.of(notes), selected));
    if (stack.length > 200) stack.removeAt(0);
  }

  bool get canErase =>
      !solved &&
      givens[selected] == 0 &&
      (values[selected] != 0 || notes[selected] != 0);

  bool input(int d) {
    if (solved) return false;
    final i = selected;
    if (givens[i] != 0) return false;
    if (notesMode) {
      if (values[i] != 0) return false;
      snap();
      notes[i] ^= 1 << (d - 1);
      return true;
    }
    if (done(d)) return false;
    snap();
    if (values[i] == d) {
      values[i] = 0;
      return true;
    }
    values[i] = d;
    notes[i] = 0;
    for (var p = 0; p < 81; p++) {
      if (peer(i, p)) notes[p] &= ~(1 << (d - 1));
    }
    return true;
  }

  bool erase() {
    if (!canErase) return false;
    snap();
    if (values[selected] != 0) {
      values[selected] = 0;
    } else {
      notes[selected] = 0;
    }
    return true;
  }

  bool undo() {
    if (solved || stack.isEmpty) return false;
    final s = stack.removeLast();
    values = s.$1;
    notes = s.$2;
    selected = s.$3;
    return true;
  }
}

void expectSame(SudokuEngine e, RefEngine r, String at) {
  for (var i = 0; i < 81; i++) {
    expect(e.valueAt(i), r.values[i], reason: '$at 값 $i');
    expect(e.notesAt(i), r.notes[i], reason: '$at 메모 $i');
    expect(
      e.isWrong(i),
      r.givens[i] == 0 && r.values[i] != 0 && r.values[i] != r.solution[i],
      reason: '$at 틀림 $i',
    );
  }
  expect(e.selected, r.selected, reason: '$at 선택');
  expect(e.notesMode, r.notesMode, reason: at);
  expect(e.isSolved, r.solved, reason: at);
  expect(e.canUndo, !r.solved && r.stack.isNotEmpty, reason: at);
  expect(e.canErase, r.canErase, reason: at);
  expect(e.emptyCount, r.values.where((v) => v == 0).length, reason: at);
  for (var d = 1; d <= 9; d++) {
    expect(e.isDigitDone(d), r.done(d), reason: '$at 다 씀 $d');
  }
}

SudokuEngine roundTrip(SudokuEngine e) =>
    SudokuEngine.fromJson(jsonDecode(jsonEncode(e.toJson())))!;

void main() {
  group('검정: countSolutions ↔ 단순 풀이기', () {
    test('무작위 판 300개(빈칸 20~58, 일부는 충돌 숫자) 결과가 같다', () {
      final random = Random(7);
      for (var n = 0; n < 300; n++) {
        final g = randomSolution(random);
        final blanks = 20 + random.nextInt(39);
        final order = List.generate(81, (i) => i)..shuffle(random);
        for (var k = 0; k < blanks; k++) {
          g[order[k]] = 0;
        }
        if (n % 5 == 0) g[order[0]] = 1 + random.nextInt(9); // 충돌일 수 있음
        for (final limit in const [1, 2, 3]) {
          expect(
            countSolutions(g, limit: limit),
            naiveCount(g, limit),
            reason: 'n=$n limit=$limit',
          );
        }
      }
    });

    test('입력 목록을 바꾸지 않는다', () {
      final g = digitsOf(knownPuzzle);
      final copy = List.of(g);
      countSolutions(g);
      expect(g, copy);
    });

    test('limit 0·음수, 80칸, 10·-1 값은 0', () {
      final g = digitsOf(knownPuzzle);
      expect(countSolutions(g, limit: 0), 0);
      expect(countSolutions(g, limit: -1), 0);
      expect(countSolutions(g.sublist(1)), 0);
      expect(countSolutions([...g.sublist(1), 10]), 0);
      expect(countSolutions([-1, ...g.sublist(1)]), 0);
    });
  });

  group('검정: generateSudoku seed 0~99 × 3난이도', () {
    for (final d in Difficulty.values) {
      test('${d.name}: 단순 풀이기로도 해가 하나, 범위·대칭·부분집합', () {
        final range = givensRange(d);
        var worst = 0;
        for (var seed = 0; seed < 100; seed++) {
          final sw = Stopwatch()..start();
          final p = generateSudoku(d, Random(seed));
          worst = max(worst, sw.elapsedMilliseconds);
          expect(isValidSolution(p.solution), isTrue);
          expect(naiveCount(p.givens, 2), 1, reason: 'seed $seed');
          expect(
            p.givenCount,
            inInclusiveRange(range.min, range.max),
            reason: 'seed $seed',
          );
          for (var i = 0; i < 81; i++) {
            if (p.givens[i] != 0) expect(p.givens[i], p.solution[i]);
            expect(p.givens[i] == 0, p.givens[80 - i] == 0);
          }
        }
        // 한 판 만들기가 예산(250ms) 안.
        expect(worst, lessThan(250));
      });
    }
  });

  group('검정: 엔진 ↔ 기준 엔진 무작위 대조', () {
    test('400판 × 120수: 상태·되돌리기·저장 왕복이 모두 같다', () {
      final random = Random(11);
      for (var game = 0; game < 400; game++) {
        final puzzle = game % 4 == 0
            ? almostSolved(blanks: 1 + random.nextInt(8))
            : knownSudoku();
        var e = SudokuEngine(puzzle);
        final r = RefEngine(puzzle.givens, puzzle.solution);
        final empties = [
          for (var i = 0; i < 81; i++)
            if (puzzle.givens[i] == 0) i,
        ];
        for (var step = 0; step < 120; step++) {
          final at = 'game $game step $step';
          final op = random.nextInt(10);
          if (op < 2) {
            // 빈칸 쪽을 더 자주 고른다(가끔 처음 숫자 칸, 가끔 범위 밖).
            final pick = random.nextInt(10);
            final i = pick == 0
                ? random.nextInt(81)
                : pick == 1
                ? 81 + random.nextInt(5) * (random.nextBool() ? 1 : -1) - 2
                : empties[random.nextInt(empties.length)];
            e.select(i);
            if (i >= 0 && i <= 80) r.selected = i;
          } else if (op < 6) {
            // 해답 숫자를 자주 넣어 '다 씀'·'다 풂'에 닿게 한다.
            final d = random.nextInt(3) > 0
                ? puzzle.solution[e.selected]
                : 1 + random.nextInt(9);
            expect(e.input(d), r.input(d), reason: at);
          } else if (op < 7) {
            expect(e.erase(), r.erase(), reason: at);
          } else if (op < 9) {
            expect(e.undo(), r.undo(), reason: at);
          } else {
            e.toggleNotesMode();
            r.notesMode = !r.notesMode;
          }
          expectSame(e, r, at);
          if (step % 10 == 0 || r.solved) {
            final j = SudokuEngine.fromJson(jsonDecode(jsonEncode(e.toJson())));
            if (r.solved) {
              expect(j, isNull, reason: '$at 다 푼 판은 되살리지 않음');
              break;
            }
            expect(j, isNotNull, reason: at);
            expectSame(j!, r, '$at (왕복)');
            expect(j.undoDepth, e.undoDepth, reason: at);
            e = j; // 되살린 엔진으로 계속해도 같아야 한다.
          }
        }
      }
    });

    test('200수 안이면 끝까지 되돌려 처음 판으로', () {
      final random = Random(3);
      for (var game = 0; game < 50; game++) {
        final e = SudokuEngine(knownSudoku());
        final start = e.toJson();
        final empties = [
          for (var i = 0; i < 81; i++)
            if (knownPuzzle[i] == '0') i,
        ];
        for (var k = 0; k < 150; k++) {
          e.select(empties[random.nextInt(empties.length)]);
          if (random.nextInt(4) == 0) e.toggleNotesMode();
          e.input(1 + random.nextInt(9));
        }
        while (e.undo()) {}
        expect(e.toJson()['values'], start['values']);
        expect(e.toJson()['notes'], start['notes']);
      }
    });
  });

  group('검정: fromJson 손상 퍼징', () {
    test('필드를 아무 값으로 바꿔도 던지지 않고, 살린 판은 규칙을 지킨다', () {
      final random = Random(5);
      final e = SudokuEngine(knownSudoku());
      for (final i in const [2, 3, 5, 6]) {
        e.select(i);
        e.input(4);
      }
      e.toggleNotesMode();
      e.select(7);
      e.input(1);
      e.input(9);
      final base = jsonEncode(e.toJson());
      final junk = <Object? Function()>[
        () => null,
        () => -1,
        () => 1 << 40,
        () => 1.5,
        () => double.nan,
        () => true,
        () => '',
        () => '9' * 81,
        () => '٣' * 81, // 다른 숫자 글자
        () => '0' * 80,
        () => '0' * 82,
        () => [],
        () => [null],
        () => List.filled(81, 0),
        () => List.filled(81, 512),
        () => List.filled(81, -1),
        () => {'a': 1},
        () => [
          [0, 0, 0],
        ],
        () => [
          [0, 0],
        ],
        () => [
          [80, 10, 0],
        ],
        () => [
          [0, 5, 0],
        ],
        () => [List.filled(66, 2)],
        () => List.filled(300, [2, 0, 0]),
      ];
      const keys = [
        'givens',
        'solution',
        'values',
        'notes',
        'selected',
        'notesMode',
        'undo',
      ];
      for (var n = 0; n < 6000; n++) {
        final json = jsonDecode(base) as Map<String, Object?>;
        final hits = 1 + random.nextInt(3);
        for (var h = 0; h < hits; h++) {
          final k = keys[random.nextInt(keys.length)];
          if (random.nextInt(8) == 0) {
            json.remove(k);
          } else if (random.nextInt(3) == 0 &&
              json[k] is String &&
              (json[k]! as String).isNotEmpty) {
            // 한 글자만 바꾸기.
            final s = json[k]! as String;
            final p = random.nextInt(s.length);
            json[k] =
                s.substring(0, p) +
                String.fromCharCode(0x2F + random.nextInt(12)) +
                s.substring(p + 1);
          } else {
            json[k] = junk[random.nextInt(junk.length)]();
          }
        }
        SudokuEngine? got;
        expect(() => got = SudokuEngine.fromJson(json), returnsNormally);
        final g = got;
        if (g == null) continue;
        expect(g.isSolved, isFalse);
        expect(g.selected, inInclusiveRange(0, 80));
        expect(isValidSolution(g.puzzle.solution), isTrue);
        for (var i = 0; i < 81; i++) {
          if (g.isGiven(i)) {
            expect(g.valueAt(i), g.puzzle.givens[i]);
            expect(g.puzzle.givens[i], g.puzzle.solution[i]);
          }
          expect(g.valueAt(i), inInclusiveRange(0, 9));
          expect(g.notesAt(i), inInclusiveRange(0, allNotes));
          if (g.valueAt(i) != 0) expect(g.notesAt(i), 0);
        }
        // 살린 판에서 되돌리기를 끝까지 해도 처음 숫자는 그대로.
        while (g.undo()) {}
        for (var i = 0; i < 81; i++) {
          if (g.isGiven(i)) expect(g.valueAt(i), g.puzzle.givens[i]);
          if (g.valueAt(i) != 0) expect(g.notesAt(i), 0);
        }
        expect(() => roundTrip(g), returnsNormally);
      }
    });

    test('맵이 아닌 것·빈 맵은 null', () {
      for (final j in <Object?>[null, 1, 'x', [], <String, Object?>{}]) {
        expect(SudokuEngine.fromJson(j), isNull);
      }
    });
  });

  test('검정: 81칸 모두 boxOf·sudokuPeers가 단순 정의와 같다', () {
    final r = RefEngine(digitsOf(knownPuzzle), digitsOf(knownSolution));
    for (var i = 0; i < 81; i++) {
      expect(boxOf(i), (i ~/ 27) * 3 + (i % 9) ~/ 3, reason: 'box $i');
      expect(sudokuPeers[i], [
        for (var p = 0; p < 81; p++)
          if (r.peer(i, p)) p,
      ], reason: 'peers $i');
    }
  });
}
