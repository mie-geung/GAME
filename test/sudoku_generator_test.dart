import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';
import 'package:game/src/games/sudoku/sudoku_generator.dart';

import 'support/sudoku_fixtures.dart';

/// 시간이 늘 [ms]인 가짜 Stopwatch(예산 시험용).
class _FixedWatch implements Stopwatch {
  _FixedWatch(this.ms);
  final int ms;

  @override
  Duration get elapsed => Duration(milliseconds: ms);

  @override
  void start() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 비교용 느리고 단순한 풀이기(첫 빈칸부터 1~9 모두 시도).
int slowCount(List<int> grid, int limit) {
  final g = List<int>.of(grid);
  bool ok(int i, int d) {
    final r = i ~/ 9, c = i % 9;
    for (var k = 0; k < 9; k++) {
      if (g[r * 9 + k] == d || g[k * 9 + c] == d) return false;
      final br = r ~/ 3 * 3 + k ~/ 3, bc = c ~/ 3 * 3 + k % 3;
      if (g[br * 9 + bc] == d) return false;
    }
    return true;
  }

  // 처음부터 중복이 있으면 0.
  for (var i = 0; i < 81; i++) {
    final d = g[i];
    if (d == 0) continue;
    g[i] = 0;
    final good = ok(i, d);
    g[i] = d;
    if (!good) return 0;
  }
  var found = 0;
  void go() {
    if (found >= limit) return;
    final i = g.indexOf(0);
    if (i < 0) {
      found++;
      return;
    }
    for (var d = 1; d <= 9 && found < limit; d++) {
      if (!ok(i, d)) continue;
      g[i] = d;
      go();
      g[i] = 0;
    }
  }

  go();
  return found;
}

void main() {
  group('countSolutions', () {
    test('빈 판은 해가 많다(limit 2 → 2)', () {
      expect(countSolutions(List.filled(81, 0)), 2);
    });

    test('완성판은 1', () {
      expect(countSolutions(digitsOf(knownSolution)), 1);
    });

    test('같은 줄에 같은 숫자가 있으면 0', () {
      final g = digitsOf(knownPuzzle);
      g[2] = 5; // 0행에 5가 이미 있음
      expect(countSolutions(g), 0);
    });

    test('같은 열·상자 중복도 0', () {
      final col = List<int>.filled(81, 0)
        ..[0] = 4
        ..[72] = 4;
      expect(countSolutions(col), 0);
      final box = List<int>.filled(81, 0)
        ..[0] = 4
        ..[20] = 4;
      expect(countSolutions(box), 0);
    });

    test('길이·값 범위가 틀리면 0', () {
      expect(countSolutions(List.filled(80, 0)), 0);
      expect(countSolutions(List.filled(81, 0)..[3] = 10), 0);
      expect(countSolutions(List.filled(81, 0)..[3] = -1), 0);
    });

    test('알려진 유일해 퍼즐은 1', () {
      expect(countSolutions(digitsOf(knownPuzzle)), 1);
      expect(countSolutions(digitsOf(knownPuzzle), limit: 5), 1);
    });

    test('해가 2개인 퍼즐은 2', () {
      // 완성판에서 직사각형 네 칸(두 줄·두 열·두 상자, 숫자 두 개가 엇갈림)을 비우면 해가 2개.
      final g = digitsOf(knownSolution);
      // 그런 네 칸을 완성판에서 찾는다.
      List<int>? pair;
      for (var r1 = 0; r1 < 9 && pair == null; r1++) {
        for (var r2 = r1 + 1; r2 < 9 && pair == null; r2++) {
          if (r1 ~/ 3 != r2 ~/ 3) continue;
          for (var c1 = 0; c1 < 9 && pair == null; c1++) {
            for (var c2 = c1 + 1; c2 < 9 && pair == null; c2++) {
              if (c1 ~/ 3 == c2 ~/ 3) continue;
              final a = g[r1 * 9 + c1], b = g[r1 * 9 + c2];
              if (g[r2 * 9 + c1] == b && g[r2 * 9 + c2] == a) {
                pair = [r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2];
              }
            }
          }
        }
      }
      expect(pair, isNotNull);
      for (final i in pair!) {
        g[i] = 0;
      }
      expect(countSolutions(g), 2);
      expect(slowCount(g, 3), 2);
    });

    test('무작위 200판에서 느린 풀이기와 같다', () {
      final random = Random(7);
      for (var n = 0; n < 200; n++) {
        final g = randomSolution(random);
        // 칸을 25~55개 지운다.
        final blanks = 25 + random.nextInt(31);
        final order = List<int>.generate(81, (i) => i)..shuffle(random);
        for (var k = 0; k < blanks; k++) {
          g[order[k]] = 0;
        }
        // 가끔 숫자 하나를 바꿔 해가 없거나 중복인 판도 섞는다.
        if (n % 4 == 0) g[order[blanks]] = 1 + random.nextInt(9);
        expect(countSolutions(g), slowCount(g, 2), reason: 'board $n');
      }
    });
  });

  group('randomSolution', () {
    test('올바른 완성판이고 seed가 같으면 같다', () {
      for (var s = 0; s < 20; s++) {
        final a = randomSolution(Random(s));
        expect(isValidSolution(a), isTrue);
        expect(randomSolution(Random(s)), a);
      }
    });
  });

  group('generateSudoku', () {
    for (final d in Difficulty.values) {
      test('${d.name}: seed 0~29 — 유일해·범위·대칭·재현', () {
        final range = givensRange(d);
        for (var seed = 0; seed < 30; seed++) {
          final p = generateSudoku(d, Random(seed));
          expect(isValidSolution(p.solution), isTrue);
          for (var i = 0; i < 81; i++) {
            if (p.givens[i] != 0) expect(p.givens[i], p.solution[i]);
            expect(p.givens[i] == 0, p.givens[80 - i] == 0, reason: '대칭 $i');
          }
          expect(countSolutions(p.givens), 1, reason: 'seed $seed');
          expect(p.givenCount, inInclusiveRange(range.min, range.max));
          final again = generateSudoku(d, Random(seed));
          expect(again.givens, p.givens);
          expect(again.solution, p.solution);
        }
      });
    }

    test('예산 0이어도 유일해 퍼즐을 돌려준다', () {
      for (final d in Difficulty.values) {
        final p = generateSudoku(
          d,
          Random(3),
          budget: Duration.zero,
          stopwatch: () => _FixedWatch(0),
        );
        expect(countSolutions(p.givens), 1);
        expect(p.givenCount, greaterThanOrEqualTo(givensRange(d).min));
      }
    });

    test('시간이 이미 다 지났어도(가짜 시계) 한 판은 만든다', () {
      final p = generateSudoku(
        Difficulty.hard,
        Random(11),
        stopwatch: () => _FixedWatch(100000),
      );
      expect(countSolutions(p.givens), 1);
      expect(p.givenCount, greaterThanOrEqualTo(26));
    });

    test('난이도마다 30판 총 시간 < 3초', () {
      for (final d in Difficulty.values) {
        final w = Stopwatch()..start();
        for (var s = 100; s < 130; s++) {
          generateSudoku(d, Random(s));
        }
        expect(w.elapsedMilliseconds, lessThan(3000), reason: d.name);
      }
    });

    test('givensRange 값', () {
      expect(givensRange(Difficulty.easy), (min: 40, max: 45));
      expect(givensRange(Difficulty.normal), (min: 32, max: 35));
      expect(givensRange(Difficulty.hard), (min: 26, max: 29));
    });
  });
}
