// M5 검정: 오목 쉬움(B-4)을 따로 짠 기준과 대조한다.
// 상대(흑) 다섯 위협이 있는 무작위 판 1,000개 × seed 하나씩:
// - nextBool 이 true 면 고른 수는 위협 칸(흑이 두면 다섯 이상) 중 하나.
// - false 면 위협 칸이 아니고, 위협 칸을 뺀 후보를 점수 순으로 놓은 위 3개 안.
// - 전체 막기 비율은 45~55%.
// 다섯 판정·후보·위협 칸은 엔진 코드를 쓰지 않고 판을 그대로 훑어 구한다.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/omok/omok_ai.dart';
import 'package:game/src/games/omok/omok_engine.dart';

const _n = OmokEngine.size;

/// 빈칸 [i]에 [p]를 두면 한 줄이 5개 이상인가(판 그대로 훑기).
bool _fiveIf(OmokEngine e, int i, Stone p) {
  final r = i ~/ _n, c = i % _n;
  for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (1, -1)]) {
    var count = 1;
    for (final s in const [1, -1]) {
      var rr = r + dr * s, cc = c + dc * s;
      while (rr >= 0 &&
          rr < _n &&
          cc >= 0 &&
          cc < _n &&
          e.at(rr * _n + cc) == p) {
        count++;
        rr += dr * s;
        cc += dc * s;
      }
    }
    if (count >= 5) return true;
  }
  return false;
}

Set<int> _threats(OmokEngine e, Stone p) => {
  for (var i = 0; i < _n * _n; i++)
    if (e.at(i) == Stone.none && _fiveIf(e, i, p)) i,
};

/// 후보: 어떤 돌과도 가로·세로 거리(체비셰프) 2 이내인 빈칸.
List<int> _cands(OmokEngine e) => [
  for (var i = 0; i < _n * _n; i++)
    if (e.at(i) == Stone.none &&
        [
          for (var j = 0; j < _n * _n; j++)
            if (e.at(j) != Stone.none &&
                max((i ~/ _n - j ~/ _n).abs(), (i % _n - j % _n).abs()) <= 2)
              j,
        ].isNotEmpty)
      i,
];

/// 흑 위협이 있고 백 다섯 칸은 없으며 백 차례인 무작위 판.
OmokEngine _threatBoard(Random r) {
  while (true) {
    final e = OmokEngine();
    var ok = true;
    // 무작위 돌 몇 개(짝수 개라 흑 차례로 끝남).
    final extra = 2 * r.nextInt(8);
    while (e.moveCount < extra) {
      final i = r.nextInt(_n * _n);
      if (e.at(i) != Stone.none) continue;
      e.play(i);
      if (e.isOver) {
        ok = false;
        break;
      }
    }
    if (!ok) continue;
    // 흑 넷을 한 줄에(빈 다섯 칸 중 하나는 비움), 백은 그 사이 무작위.
    final (dr, dc) = const [(0, 1), (1, 0), (1, 1), (1, -1)][r.nextInt(4)];
    final r0 = r.nextInt(_n), c0 = r.nextInt(_n);
    final line = [for (var k = 0; k < 5; k++) (r0 + dr * k, c0 + dc * k)];
    if (line.any((p) => p.$1 < 0 || p.$1 >= _n || p.$2 < 0 || p.$2 >= _n)) {
      continue;
    }
    final cells = [for (final p in line) p.$1 * _n + p.$2];
    if (cells.any((i) => e.at(i) != Stone.none)) continue;
    final gap = r.nextInt(5);
    for (var k = 0; k < 5 && ok; k++) {
      if (k == gap) continue;
      e.play(cells[k]); // 흑
      if (e.isOver) ok = false;
      if (!ok) break;
      // 백: 그 줄이 아닌 무작위 빈칸.
      while (true) {
        final w = r.nextInt(_n * _n);
        if (e.at(w) != Stone.none || cells.contains(w)) continue;
        e.play(w);
        break;
      }
      if (e.isOver) ok = false;
    }
    if (!ok) continue;
    // 마지막 백 수를 했으므로 지금은 흑 차례 → 흑 한 수 더(줄 밖)로 백 차례로.
    while (true) {
      final b = r.nextInt(_n * _n);
      if (e.at(b) != Stone.none || cells.contains(b)) continue;
      e.play(b);
      break;
    }
    if (e.isOver || e.toPlay != Stone.white) continue;
    if (_threats(e, Stone.black).isEmpty) continue;
    if (_threats(e, Stone.white).isNotEmpty) continue;
    return e;
  }
}

void main() {
  test('쉬움 막기 1,000판: 반반, 안 막을 때 위협 칸 피함, 위 3개 안', () {
    final r = Random(2026);
    var blocked = 0;
    for (var k = 0; k < 1000; k++) {
      final e = _threatBoard(r);
      final threats = _threats(e, Stone.black);
      final seed = r.nextInt(1 << 30);
      final m = chooseOmokMove(e, Difficulty.easy, Random(seed));
      expect(e.at(m), Stone.none, reason: '판 $k');
      if (Random(seed).nextBool()) {
        expect(threats, contains(m), reason: '판 $k 막기');
        blocked++;
      } else {
        final rest = [
          for (final i in _cands(e))
            if (!threats.contains(i)) i,
        ];
        if (rest.isEmpty) {
          expect(threats, contains(m), reason: '판 $k 남은 칸 없음');
          continue;
        }
        expect(threats, isNot(contains(m)), reason: '판 $k 안 막기');
        rest.sort((a, b) {
          final d = omokScore(
            e,
            b,
            Stone.white,
          ).compareTo(omokScore(e, a, Stone.white));
          return d != 0 ? d : a.compareTo(b);
        });
        expect(rest.take(3), contains(m), reason: '판 $k 위 3개');
      }
    }
    expect(blocked / 1000, inInclusiveRange(0.45, 0.55), reason: '$blocked');
  });
}
