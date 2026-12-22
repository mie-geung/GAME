import 'package:game/src/games/omok/omok_engine.dart';

/// (행, 열) → 칸 번호.
int pt(int r, int c) => r * OmokEngine.size + c;

/// 흑·백 돌을 번갈아 둔 수 목록(흑 먼저). 흑은 백과 같거나 하나 많아야 한다.
List<int> interleave(List<int> black, List<int> white) {
  assert(black.length == white.length || black.length == white.length + 1);
  return [
    for (var k = 0; k < black.length; k++) ...[
      black[k],
      if (k < white.length) white[k],
    ],
  ];
}

/// 흑·백 돌로 판을 만든다(중간에 끝나면 예외).
OmokEngine position(List<int> black, List<int> white) {
  final e = OmokEngine();
  for (final m in interleave(black, white)) {
    if (!e.play(m)) throw StateError('둘 수 없는 수 $m');
  }
  return e;
}

/// 다섯 줄 없이 225칸을 채우는 무늬: ((열 ~/ 2) + 행)이 짝수면 흑(113), 홀수면 백(112).
List<int> drawFillMoves() {
  final black = <int>[], white = <int>[];
  for (var r = 0; r < OmokEngine.size; r++) {
    for (var c = 0; c < OmokEngine.size; c++) {
      ((c ~/ 2) + r).isEven ? black.add(pt(r, c)) : white.add(pt(r, c));
    }
  }
  return interleave(black, white);
}
