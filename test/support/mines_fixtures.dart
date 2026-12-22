import 'dart:math';

import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/mines/mines_engine.dart';

/// 지뢰 판 state 만들기. [mines]는 지뢰 칸 번호, [open]은 열린 칸, [flags]는 깃발 칸.
Map<String, Object?> minesState(
  Difficulty d, {
  required Set<int> mines,
  Set<int> open = const {},
  Set<int> flags = const {},
  Object? flagMode = false,
}) {
  final c = MinesConfig.of(d);
  final n = c.rows * c.cols;
  return {
    'rows': c.rows,
    'cols': c.cols,
    'count': c.mines,
    'mines': [for (var i = 0; i < n; i++) mines.contains(i) ? '1' : '0'].join(),
    'cells': [
      for (var i = 0; i < n; i++)
        open.contains(i)
            ? 'o'
            : flags.contains(i)
            ? 'f'
            : 'c',
    ].join(),
    'flagMode': flagMode,
  };
}

/// state로 엔진 만들기(틀리면 테스트 실패).
MinesEngine minesFrom(
  Map<String, Object?> state,
  Difficulty d, {
  int seed = 0,
}) {
  final e = MinesEngine.fromJson(state, difficulty: d, random: Random(seed));
  if (e == null) throw StateError('잘못된 테스트 판');
  return e;
}

/// 쉬움 판에서 지뢰를 첫 두 줄 앞쪽(0~9)에 두고, 가장 아래 오른쪽 칸 하나만 연 판.
/// 열린 칸이 하나뿐이라 아직 진행 중이다.
Set<int> get easyTopMines => {0, 1, 2, 3, 4, 5, 6, 7, 8, 9};

/// 쉬움 판의 지뢰 아닌 칸 중 [keepClosed]만 남기고 모두 연 집합.
Set<int> easyOpenAllBut(Set<int> mines, Set<int> keepClosed) => {
  for (var i = 0; i < 81; i++)
    if (!mines.contains(i) && !keepClosed.contains(i)) i,
};
