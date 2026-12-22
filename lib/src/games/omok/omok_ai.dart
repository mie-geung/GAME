/// 오목 컴퓨터(백)의 수 고르기(화면과 분리된 순수 Dart).
///
/// 시간이 아니라 '개수 예산'으로 끝난다: 후보는 돌 둘레 2칸 안 빈칸만,
/// 어려움도 위 12수 × 상대 응수 1번 평가뿐이다. 같은 판·같은 무작위면 늘 같은 수.
library;

import 'dart:math';

import '../../core/difficulty.dart';
import 'omok_engine.dart';

const int _n = OmokEngine.size;

/// 한 방향 값 표: [n][open]. n은 1~4, 5 이상은 [_five].
const List<List<int>> _table = [
  [0, 0, 0], // n = 0(쓰지 않음)
  [0, 2, 10],
  [0, 30, 200],
  [0, 300, 5000],
  [0, 10000, 100000],
];
const int _five = 1000000;

/// 쉬움에서 고르는 위 후보 수.
const int omokEasyTop = 3;

/// 어려움에서 상대 응수까지 보는 위 후보 수.
const int omokHardTop = 12;

Stone _other(Stone s) => s == Stone.black ? Stone.white : Stone.black;

/// 빈칸 [i]에 [p]를 놓았다고 볼 때 (r, c)에서 (dr, dc) 방향 값.
int _dirValue(OmokEngine e, int i, Stone p, int dr, int dc) {
  final r0 = i ~/ _n, c0 = i % _n;
  var count = 1;
  var open = 0;
  for (final sign in const [-1, 1]) {
    var r = r0 + dr * sign, c = c0 + dc * sign;
    while (r >= 0 && r < _n && c >= 0 && c < _n && e.at(r * _n + c) == p) {
      count++;
      r += dr * sign;
      c += dc * sign;
    }
    if (r >= 0 &&
        r < _n &&
        c >= 0 &&
        c < _n &&
        e.at(r * _n + c) == Stone.none) {
      open++;
    }
  }
  if (count >= 5) return _five;
  return _table[count][open];
}

/// [p]가 빈칸 [i]에 두면 다섯 이상이 되는지.
bool _makesFive(OmokEngine e, int i, Stone p) {
  for (final (dr, dc) in omokDirections) {
    if (_dirValue(e, i, p, dr, dc) >= _five) return true;
  }
  return false;
}

int _sideValue(OmokEngine e, int i, Stone p) {
  var sum = 0;
  for (final (dr, dc) in omokDirections) {
    sum += _dirValue(e, i, p, dr, dc);
  }
  return sum;
}

/// 빈칸 [i]의 점수([me] 입장): 10 × 내 값 + 9 × 상대 값 + 가운데 가까움.
int omokScore(OmokEngine e, int i, Stone me) {
  final r = i ~/ _n, c = i % _n;
  final int centre = 7 - max((r - 7).abs(), (c - 7).abs());
  return 10 * _sideValue(e, i, me) + 9 * _sideValue(e, i, _other(me)) + centre;
}

/// 후보: 어떤 돌과도 가로·세로 거리 2 이내인 빈칸(칸 번호 오름차순).
/// 판이 비었으면 가운데 하나.
List<int> omokCandidates(OmokEngine e) {
  if (e.moveCount == 0) return const [OmokEngine.center];
  final near = List.filled(OmokEngine.cellCount, false);
  for (final m in e.moves) {
    final r0 = m ~/ _n, c0 = m % _n;
    for (var r = max(0, r0 - 2); r <= min(_n - 1, r0 + 2); r++) {
      for (var c = max(0, c0 - 2); c <= min(_n - 1, c0 + 2); c++) {
        near[r * _n + c] = true;
      }
    }
  }
  final out = <int>[];
  for (var i = 0; i < OmokEngine.cellCount; i++) {
    if (near[i] && e.at(i) == Stone.none) out.add(i);
  }
  if (out.isEmpty) {
    // 생기지 않지만 늘 빈칸 하나를 돌려주려고 남겨 둔다.
    for (var i = 0; i < OmokEngine.cellCount; i++) {
      if (e.at(i) == Stone.none) out.add(i);
    }
  }
  return out;
}

/// 후보를 점수 큰 순(같으면 칸 번호 작은 순)으로.
List<(int, int)> _ranked(OmokEngine e, List<int> cands, Stone me) {
  final list = [for (final i in cands) (i, omokScore(e, i, me))];
  list.sort((a, b) {
    final d = b.$2.compareTo(a.$2);
    return d != 0 ? d : a.$1.compareTo(b.$1);
  });
  return list;
}

/// 컴퓨터(백)의 수. 백 차례에만 부른다. 엔진은 바꾸지 않고 늘 빈칸을 돌려준다.
int chooseOmokMove(OmokEngine e, Difficulty d, Random random) {
  const me = Stone.white;
  const opp = Stone.black;
  final cands = omokCandidates(e);
  final ranked = _ranked(e, cands, me);

  // ① 내가 바로 다섯을 만들 수 있으면 그 수(가장 점수 큰 것).
  for (final (i, _) in ranked) {
    if (_makesFive(e, i, me)) return i;
  }
  // ② 상대가 다음에 다섯을 만들 칸(점수 큰 순 첫 칸).
  int? block;
  for (final (i, _) in ranked) {
    if (_makesFive(e, i, opp)) {
      block = i;
      break;
    }
  }

  switch (d) {
    case Difficulty.easy:
      if (block != null) {
        // 상대 다섯을 막는 것은 정확히 반반.
        if (random.nextBool()) return block;
        // 막지 않기로 한 판: 상대가 다섯을 만드는 칸은 모두 뺀 뒤 위 3개 중 무작위.
        // (그냥 위 3개에서 고르면 막는 칸이 점수가 커서 자주 뽑혀 막기가 약 80%가 됨)
        final rest = [
          for (final (i, _) in ranked)
            if (!_makesFive(e, i, opp)) i,
        ];
        if (rest.isEmpty) return block;
        return rest[random.nextInt(min(omokEasyTop, rest.length))];
      }
      final k = min(omokEasyTop, ranked.length);
      return ranked[random.nextInt(k)].$1;
    case Difficulty.normal:
      return ranked.first.$1;
    case Difficulty.hard:
      if (block != null) return block;
      var best = ranked.first.$1;
      int? bestValue;
      for (final (m, s) in ranked.take(omokHardTop)) {
        final next = e.copy()..play(m);
        var reply = 0;
        for (final j in omokCandidates(next)) {
          final v = omokScore(next, j, opp);
          if (v > reply) reply = v;
        }
        final value = 5 * s - 4 * reply;
        if (bestValue == null ||
            value > bestValue ||
            (value == bestValue && m < best)) {
          bestValue = value;
          best = m;
        }
      }
      return best;
  }
}
