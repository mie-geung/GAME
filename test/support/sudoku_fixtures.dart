import 'dart:math';

import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';

/// 테스트용 고정 스도쿠(널리 알려진 예제 퍼즐, 해가 하나).
const String knownPuzzle =
    '530070000600195000098000060800060003400803001700020006060000280000419005000080079';

/// [knownPuzzle]의 해답.
const String knownSolution =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

List<int> digitsOf(String s) => [for (final c in s.split('')) int.parse(c)];

SudokuPuzzle knownSudoku() => SudokuPuzzle(
  givens: digitsOf(knownPuzzle),
  solution: digitsOf(knownSolution),
);

/// 빈칸이 [blanks]개뿐인 퍼즐(해답에서 앞쪽 빈칸만 남김). 끝내기 시험용.
SudokuPuzzle almostSolved({int blanks = 1}) {
  final solution = digitsOf(knownSolution);
  final givens = List<int>.of(solution);
  var left = blanks;
  final puzzle = digitsOf(knownPuzzle);
  for (var i = 0; i < 81 && left > 0; i++) {
    if (puzzle[i] == 0) {
      givens[i] = 0;
      left--;
    }
  }
  return SudokuPuzzle(givens: givens, solution: solution);
}

/// 페이지에 넣을 고정 생성기(난이도와 무작위는 무시).
SudokuPuzzle Function(Difficulty, Random) fixedGenerator(
  SudokuPuzzle Function() make,
) =>
    (_, _) => make();
