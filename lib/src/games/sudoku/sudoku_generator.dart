import 'dart:math';

import '../../core/difficulty.dart';
import 'sudoku_engine.dart';

/// 스도쿠 퍼즐 만들기와 풀이 개수 세기(순수 Dart, 화면과 무관).
///
/// 칸 번호 i = row*9 + col (0~80). 값 0 = 빈칸.

/// [grid]의 해를 [limit]개까지 센다(찾으면 바로 멈춤).
///
/// 판이 81칸이 아니거나, 0~9 밖의 값이 있거나, 같은 줄·열·상자에
/// 같은 숫자가 있으면 0을 돌려준다.
int countSolutions(List<int> grid, {int limit = 2}) {
  if (grid.length != 81 || limit < 1) return 0;
  final rows = List<int>.filled(9, 0);
  final cols = List<int>.filled(9, 0);
  final boxes = List<int>.filled(9, 0);
  final cells = List<int>.of(grid);
  final empty = <int>[];
  for (var i = 0; i < 81; i++) {
    final v = cells[i];
    if (v < 0 || v > 9) return 0;
    if (v == 0) {
      empty.add(i);
      continue;
    }
    final bit = 1 << v;
    final r = i ~/ 9, c = i % 9, b = boxOf(i);
    if ((rows[r] | cols[c] | boxes[b]) & bit != 0) return 0;
    rows[r] |= bit;
    cols[c] |= bit;
    boxes[b] |= bit;
  }

  var found = 0;
  // 깊이 = 남은 빈칸 수(≤ 81). 남은 칸 중 후보가 가장 적은 칸부터(MRV).
  void search(int remaining) {
    if (remaining == 0) {
      found++;
      return;
    }
    var bestPos = -1;
    var bestMask = 0;
    var bestCount = 10;
    for (var k = 0; k < remaining; k++) {
      final i = empty[k];
      final mask =
          ~(rows[i ~/ 9] | cols[i % 9] | boxes[boxOf(i)]) & 0x3FE; // 비트 1~9
      final n = _bitCount(mask);
      if (n < bestCount) {
        bestCount = n;
        bestPos = k;
        bestMask = mask;
        if (n <= 1) break;
      }
    }
    if (bestCount == 0) return;
    // 고른 칸을 남은 목록 끝으로 옮긴다(되돌릴 때 다시 바꿈).
    final last = remaining - 1;
    final cell = empty[bestPos];
    empty[bestPos] = empty[last];
    empty[last] = cell;
    final r = cell ~/ 9, c = cell % 9, b = boxOf(cell);
    var mask = bestMask;
    while (mask != 0 && found < limit) {
      final bit = mask & -mask;
      mask ^= bit;
      rows[r] |= bit;
      cols[c] |= bit;
      boxes[b] |= bit;
      search(last);
      rows[r] &= ~bit;
      cols[c] &= ~bit;
      boxes[b] &= ~bit;
    }
    empty[last] = empty[bestPos];
    empty[bestPos] = cell;
  }

  search(empty.length);
  return found < limit ? found : limit;
}

int _bitCount(int x) {
  var n = 0;
  while (x != 0) {
    x &= x - 1;
    n++;
  }
  return n;
}

/// 퍼즐 만들기 함수의 모양(테스트에서 고정 퍼즐로 바꿔 끼운다).
typedef SudokuGenerator = SudokuPuzzle Function(Difficulty d, Random random);

/// 난이도별 처음 숫자(남길 칸) 수의 범위.
({int min, int max}) givensRange(Difficulty d) => switch (d) {
  Difficulty.easy => (min: 40, max: 45),
  Difficulty.normal => (min: 32, max: 35),
  Difficulty.hard => (min: 26, max: 29),
};

/// 무작위 완성판(모든 칸이 1~9로 채워진 올바른 판).
List<int> randomSolution(Random random) {
  final grid = List<int>.filled(81, 0);
  final rows = List<int>.filled(9, 0);
  final cols = List<int>.filled(9, 0);
  final boxes = List<int>.filled(9, 0);
  // 칸 0부터 차례로, 숫자 순서를 섞어 넣는다. 빈 판은 항상 채울 수 있어
  // 반드시 성공한다.
  bool fill(int i) {
    if (i == 81) return true;
    final r = i ~/ 9, c = i % 9, b = boxOf(i);
    final digits = [1, 2, 3, 4, 5, 6, 7, 8, 9]..shuffle(random);
    for (final d in digits) {
      final bit = 1 << d;
      if ((rows[r] | cols[c] | boxes[b]) & bit != 0) continue;
      rows[r] |= bit;
      cols[c] |= bit;
      boxes[b] |= bit;
      grid[i] = d;
      if (fill(i + 1)) return true;
      rows[r] &= ~bit;
      cols[c] &= ~bit;
      boxes[b] &= ~bit;
    }
    grid[i] = 0;
    return false;
  }

  fill(0);
  return grid;
}

/// [d] 난이도의 퍼즐을 만든다. 해는 항상 하나다.
///
/// 완성판에서 180° 회전 대칭 쌍(i, 80-i)으로 칸을 지우며, 지울 때마다
/// 해가 하나인지 확인한다. 한 완성판으로 범위에 못 들면 새 완성판으로
/// 다시 한다. [budget]을 넘으면 지금까지 칸이 가장 적은 퍼즐을 돌려준다.
/// 결과는 항상 `min ≤ 처음 숫자 수`이고, 예산 안이면 `≤ max`이다.
SudokuPuzzle generateSudoku(
  Difficulty d,
  Random random, {
  Duration budget = const Duration(milliseconds: 250),
  Stopwatch Function()? stopwatch,
}) {
  final range = givensRange(d);
  final watch = (stopwatch ?? Stopwatch.new)()..start();
  SudokuPuzzle? best;
  var bestCount = 82;
  // 시도 횟수 상한: 시간을 잴 수 없는 경우(가짜 Stopwatch)에도 반드시 끝난다.
  for (var attempt = 0; attempt < 200; attempt++) {
    final solution = randomSolution(random);
    final target = range.min + random.nextInt(range.max - range.min + 1);
    final givens = List<int>.of(solution);
    var count = 81;
    final order = List<int>.generate(41, (i) => i)..shuffle(random);
    for (final i in order) {
      if (count <= target) break;
      final j = 80 - i;
      final n = i == j ? 1 : 2;
      if (count - n < range.min) continue;
      final a = givens[i], b = givens[j];
      givens[i] = 0;
      givens[j] = 0;
      if (countSolutions(givens, limit: 2) == 1) {
        count -= n;
      } else {
        givens[i] = a;
        givens[j] = b;
      }
    }
    if (count < bestCount) {
      bestCount = count;
      best = SudokuPuzzle(givens: givens, solution: solution);
    }
    if (count <= range.max) break;
    if (watch.elapsed >= budget) break;
  }
  return best!;
}
