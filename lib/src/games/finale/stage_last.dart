import 'dart:math';

import 'finale_stage.dart';

enum BoardPhase { falling, landed, rising, broken }

/// 바퀴의 끝, 마지막 판: 거대한 판이 내려온다. 빛이 드는 빈칸 아래로 세 번 피한다.
class LastStage extends FinaleStage {
  LastStage({required super.lap, required this._random}) {
    _nextHole();
  }

  /// 바닥 칸(가로 5, 앞뒤 4).
  static const cols = 5, rows = 4;

  /// 판이 내려오는 횟수.
  late final int rounds = max(3, lap);
  final Random _random;

  @override
  StageId get id => StageId.last;

  /// 주인공 자리(칸). z는 앞(0)에서 뒤(4)로.
  double x = 2.5, z = 1.5;
  double _tx = 2.5, _tz = 1.5;
  double get vx => _tx - x;
  int round = 0;
  BoardPhase phase = BoardPhase.falling;

  /// 판의 높이(1 맨 위 ~ 0 바닥).
  double height = 1;
  double _t = 0;

  /// 빛이 드는 빈칸들. 3바퀴부터는 둘 가운데 하나([fake])가 닫힌다.
  (int, int) hole = (2, 1);
  (int, int)? fake;

  /// 빈칸에 빛이 드는지. 5바퀴에는 내려오는 중에 꺼진다.
  bool lit = true;
  final Set<StageKey> _keys = {};

  /// 이번 판이 내려오는 시간.
  double get fallTime =>
      const [6.2, 4.4, 3.6, 3.5, 3.4][round.clamp(0, 4)] -
      (min(lap, 3) - 1) * 0.25;

  double get fallProgress => phase == BoardPhase.falling ? _t / fallTime : 1;

  @override
  double get progress => clampD((round + fallProgress * 0.5) / rounds, 0, 1);

  @override
  double get focusY => 620;

  @override
  (double, double) get heroAt => (screenX(x, z), floorY(z));

  bool isOpen(int c, int r) => (c, r) == hole || (c, r) == fake;

  void _nextHole() {
    final hc = x.floor().clamp(0, cols - 1), hr = z.floor().clamp(0, rows - 1);
    final cells = [
      for (var c = 0; c < cols; c++)
        for (var r = 0; r < rows; r++)
          if ((c - hc).abs() + (r - hr).abs() >= 2 && (c, r) != hole) (c, r),
    ]..shuffle(_random);
    hole = cells[0];
    fake = switch (lap) {
      3 => cells[1],
      // 옮겨 간 뒤에 닫히므로, 어느 쪽으로 갔어도 늦지 않게 가까이 둔다.
      >= 4 =>
        cells
            .skip(1)
            .firstWhere(
              (p) => (p.$1 - hole.$1).abs() + (p.$2 - hole.$2).abs() <= 2,
              orElse: () => cells[1],
            ),
      _ => null,
    };
    _moved = _closed = false;
    lit = true;
  }

  bool _moved = false, _closed = false;

  @override
  void step(double dt) {
    _walk(dt);
    _t += dt;
    switch (phase) {
      case BoardPhase.falling:
        final p = _t / fallTime;
        // 처음엔 천천히, 갈수록 빠르게.
        height = clampD(1 - pow(p, 1.8).toDouble(), 0, 1);
        if (!_moved && p > (lap >= 4 ? 0.34 : 0.45)) {
          _moved = true;
          if (lap == 2 || lap == 4) _slideHole();
          if (lap == 3 || lap == 5) _close();
        }
        if (!_closed && p > 0.54) {
          _closed = true;
          if (lap == 4) _close();
          if (lap == 5) {
            lit = false;
            cue(StageCue.danger);
          }
        }
        if (p >= 1) _land();
      case BoardPhase.landed:
        if (_t > 0.55) {
          round += 1;
          _t = 0;
          phase = round >= rounds ? BoardPhase.broken : BoardPhase.rising;
          if (phase == BoardPhase.broken) {
            cue(StageCue.success);
            bump(0, -8);
          }
        }
      case BoardPhase.rising:
        height = clampD(_t / 0.9, 0, 1);
        if (_t >= 0.9) {
          _t = 0;
          phase = BoardPhase.falling;
          _nextHole();
        }
      case BoardPhase.broken:
        height = clampD(_t / 1.4, 0, 1);
        if (_t >= 1.6) clear();
    }
  }

  void _land() {
    height = 0;
    _t = 0;
    final (c, r) = hole;
    const pad = 0.16;
    final under =
        x > c - pad && x < c + 1 + pad && z > r - pad && z < r + 1 + pad;
    if (!under && fail()) return;
    phase = BoardPhase.landed;
    bump(0, 11);
    cue(StageCue.place);
  }

  /// 가짜 빈칸이 닫힌다.
  void _close() {
    fake = null;
    cue(StageCue.danger);
  }

  /// 2·4바퀴: 내려오는 중에 빈칸이 옆 칸으로 옮겨 간다.
  void _slideHole() {
    hole = _beside(hole);
    final f = fake;
    if (f != null) fake = _beside(f);
    cue(StageCue.danger);
  }

  (int, int) _beside((int, int) from) {
    final (c, r) = from;
    final next = [
      for (final d in Dir.values)
        if (c + d.dx >= 0 &&
            c + d.dx < cols &&
            r + d.dy >= 0 &&
            r + d.dy < rows &&
            !isOpen(c + d.dx, r + d.dy))
          (c + d.dx, r + d.dy),
    ];
    return next[_random.nextInt(next.length)];
  }

  static const _speed = 3.4;

  void _walk(double dt) {
    // 판이 내려앉은 동안에는 빈칸 안에 서 있다.
    if (phase == BoardPhase.landed) return;
    if (_keys.isNotEmpty) {
      double axis(StageKey a, StageKey b) =>
          (_keys.contains(b) ? 1.0 : 0.0) - (_keys.contains(a) ? 1.0 : 0.0);
      _tx = x + axis(StageKey.left, StageKey.right) * 0.3;
      _tz = z + axis(StageKey.down, StageKey.up) * 0.3;
    }
    _tx = clampD(_tx, 0.3, cols - 0.3);
    _tz = clampD(_tz, 0.25, rows - 0.25);
    final dx = _tx - x, dz = _tz - z;
    final d = sqrt(dx * dx + dz * dz);
    if (d < 0.001) return;
    final s = min(d, _speed * dt);
    x += dx / d * s;
    z += dz / d * s;
  }

  // ---- 화면 자리: 소실점 높이 476 ----

  static const horizon = 476.0;

  /// 칸 앞뒤 [z]의 깊이.
  static double depthOf(double z) => 1.25 + z * 0.62;
  static double floorY(double z) => horizon + 410 / depthOf(z);
  static double ceilY(double z, double height) =>
      horizon + (410 - 1060 * (0.05 + 0.95 * height)) / depthOf(z);
  static double screenX(double x, double z) =>
      worldW / 2 + (x - cols / 2) * 100 / depthOf(z);

  /// 누른 바닥 자리로 걸어간다.
  void goTo(double sx, double sy) {
    final d = 410 / max(20, sy - horizon);
    final gz = clampD((d - 1.25) / 0.62, 0.25, rows - 0.25);
    _tz = gz;
    _tx = (sx - worldW / 2) * depthOf(gz) / 100 + cols / 2;
  }

  @override
  void pointerDown(double px, double py) => goTo(px, py);

  @override
  void pointerMove(double px, double py, double dx, double dy) => goTo(px, py);

  @override
  void pointerCancel() => _keys.clear();

  @override
  void keyDown(StageKey k) => _keys.add(k);

  @override
  void keyUp(StageKey k) {
    _keys.remove(k);
    if (_keys.isEmpty) {
      _tx = x;
      _tz = z;
    }
  }

  /// 테스트 봇용.
  void walkTo(double tx, double tz) {
    _tx = tx;
    _tz = tz;
  }
}
