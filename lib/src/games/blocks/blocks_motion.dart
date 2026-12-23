/// 블록 그림의 움직임(순수 Dart). 규칙은 [BlocksEngine]이 바로 정하고,
/// 여기서는 그림만 바뀐 자리까지 짧게 미끄러지게 한다.
library;

import 'dart:math';

import 'blocks_engine.dart';

class BlocksMotion {
  /// 조각이 실제 자리에서 아직 떨어져 있는 거리(칸)와 덜 돈 각도.
  double dx = 0, dy = 0, turn = 0;

  /// 떨어뜨린 길(칸 x, 위, 아래)과 옅어지는 정도(1 → 0).
  List<(int, double, double)> path = const [];
  double streak = 0;

  /// 지워지는 줄(지우기 전 번호).
  List<int> rows = const [];
  double _clear = 1;

  /// 새 판의 줄마다, 지워지기 전에는 몇 칸 위에 있었는지.
  List<int> _lift = const [];

  /// 막 놓인 칸(지운 뒤 자리)과 식는 정도(1 → 0).
  Set<(int, int)> _warm = const {};
  double _warmth = 0;

  int _x = 0, _y = 0, _rotation = 0, _locks = 0;

  /// 움직임의 절반쯤은 누른 그 순간 보인다(반응이 늦어 보이지 않게).
  static const _first = 0.55;
  static const _clearSeconds = 0.26;

  void _see(BlocksEngine e) {
    _x = e.x;
    _y = e.y;
    _rotation = e.rotation;
    _locks = e.lockCount;
  }

  /// 움직임 없이 지금 판을 그대로 그린다.
  void reset(BlocksEngine e) {
    dx = dy = turn = streak = _warmth = 0;
    path = const [];
    rows = const [];
    _lift = const [];
    _warm = const {};
    _clear = 1;
    _see(e);
  }

  /// 엔진이 바뀐 뒤 부른다. 놓였으면 한 번에 떨어진 칸 수를 돌려준다.
  int follow(BlocksEngine e) {
    var dropped = 0;
    if (e.lockCount != _locks) {
      dropped = _land(e);
    } else {
      dx = _limit(dx + (_x - e.x) * _first);
      dy = _limit(dy + (_y - e.y) * _first);
      if (e.rotation != _rotation) turn = -pi / 2 * _first;
    }
    _see(e);
    return dropped;
  }

  static double _limit(double v) => v.clamp(-1.5, 1.5);

  int _land(BlocksEngine e) {
    dx = dy = turn = 0;
    final cells = e.lastPiece;
    final top = cells.map((c) => c.$2).reduce(min);
    // 마지막으로 본 높이에서 놓인 곳까지. 상자 위쪽 빈 줄만큼은 어림이다.
    final fell = max(0, top - _y);
    path = [
      if (fell > 1)
        for (final x in {for (final c in cells) c.$1})
          (
            x,
            max(0, top - fell).toDouble(),
            cells
                .where((c) => c.$1 == x)
                .map((c) => c.$2)
                .reduce(min)
                .toDouble(),
          ),
    ];
    streak = path.isEmpty ? 0 : 1;
    rows = List.of(e.lastRows);
    _clear = rows.isEmpty ? 1 : 0;
    // 지우기 전 줄 번호 → 지운 뒤 번호.
    int after(int y) => y + rows.where((r) => r > y).length;
    _lift = List.filled(BlocksEngine.rows, 0);
    for (var y = 0; y < BlocksEngine.rows; y++) {
      if (!rows.contains(y)) _lift[after(y)] = after(y) - y;
    }
    _warm = {
      for (final (x, y) in cells)
        if (!rows.contains(y)) (x, after(y)),
    };
    _warmth = 1;
    return fell;
  }

  /// 시간이 흐름. 그림이 바뀌었으면 true.
  bool advance(double seconds) {
    if (seconds <= 0) return false;
    final before = (dx, dy, turn, streak, _clear, _warmth);
    dx = _ease(dx, 26, seconds);
    dy = _ease(dy, 20, seconds);
    turn = _ease(turn, 28, seconds);
    streak = max(0, streak - seconds / 0.18);
    _warmth = max(0, _warmth - seconds / 0.22);
    _clear = min(1, _clear + seconds / _clearSeconds);
    if (_clear >= 1) rows = const [];
    return before != (dx, dy, turn, streak, _clear, _warmth);
  }

  static double _ease(double v, double rate, double seconds) {
    final n = v * exp(-rate * seconds);
    return n.abs() < 0.004 ? 0 : n;
  }

  /// 지운 줄 위의 칸이 아직 내려오지 않은 높이(칸).
  double liftOf(int y) {
    if (_clear >= 1 || _lift.isEmpty) return 0;
    // 앞 절반은 줄이 사라지고, 뒤 절반에 위 칸이 내려온다.
    final t = max(0.0, _clear * 2 - 1);
    return _lift[y] * (1 - t * t);
  }

  /// 지워지는 줄의 [x]번째 칸 크기(가운데부터 사라진다).
  double clearingScale(int x) {
    final far = (x - (BlocksEngine.cols - 1) / 2).abs() / BlocksEngine.cols;
    return (1 - (_clear * 2 - far) / 0.55).clamp(0.0, 1.0);
  }

  double warmth(int x, int y) => _warm.contains((x, y)) ? _warmth : 0;
}
