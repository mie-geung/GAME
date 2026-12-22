import 'dart:math';

import 'package:game/src/games/blocks/blocks_engine.dart';

/// 판 글자 만들기. [rows]는 행 번호 → 9자('1' 쌓임, 그 밖 빈칸).
String blocksGrid([Map<int, String> rows = const {}]) {
  final b = StringBuffer();
  for (var y = 0; y < 16; y++) {
    final row = rows[y] ?? '000000000';
    assert(row.length == 9);
    for (final ch in row.split('')) {
      b.write(ch == '1' ? '1' : '0');
    }
  }
  return b.toString();
}

/// 저장 state 하나.
Map<String, Object?> blocksState({
  Map<int, String> rows = const {},
  String kind = 'plus',
  int r = 0,
  int x = 3,
  int y = 0,
  List<String> next = const ['l3', 'o'],
  List<String> bag = const ['t', 's', 'u'],
  int score = 0,
  int lines = 0,
}) => {
  'grid': blocksGrid(rows),
  'piece': {'k': kind, 'r': r, 'x': x, 'y': y},
  'next': next,
  'bag': bag,
  'score': score,
  'lines': lines,
};

/// 저장 state로 엔진 만들기(틀리면 테스트 실패).
BlocksEngine blocksFrom(Map<String, Object?> state, {int seed = 0}) {
  final e = BlocksEngine.fromJson(state, random: Random(seed));
  if (e == null) throw StateError('잘못된 테스트 판');
  return e;
}

/// 판의 쌓인 칸을 행 글자로(확인용).
String blocksRow(BlocksEngine e, int y) =>
    [for (var x = 0; x < 9; x++) e.isFilled(x, y) ? '1' : '0'].join();

/// 바로 놓이도록 바닥까지 내리고 [lockDelayMs]만큼 흘린다.
void dropAndWait(BlocksEngine e) {
  while (e.softDrop()) {}
  e.tick(lockDelayMs);
}

/// [ms]만큼 시간을 흘린다(한 번에 250 넘지 않게 나눠서).
void run(BlocksEngine e, int ms) {
  var left = ms;
  while (left > 0) {
    final dt = left > maxTickMs ? maxTickMs : left;
    e.tick(dt);
    left -= dt;
  }
}
