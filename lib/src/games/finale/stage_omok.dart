import 'dart:math';

import 'finale_stage.dart';

class SlideStone {
  SlideStone(this.x, this.y);
  double x, y;
  double vx = 0, vy = 0;

  /// 판 밖으로 나간 뒤 흐른 시간(그림용). 판 위면 null.
  double? out;

  /// 놓인 뒤 흐른 시간(내려앉는 그림용).
  double age = 0;

  bool get still => vx * vx + vy * vy < 36;
}

/// 곧 돌이 놓일 자리.
class StoneTarget {
  StoneTarget(this.x, this.y, this.left);
  final double x, y;
  double left;

  /// 주인공이 이 자리 아래에 머문 시간.
  double under = 0;
}

/// 6. 오목: 다섯 개가 이어지기 전에 박치기로 돌을 판 밖으로 밀어낸다.
class OmokStage extends FinaleStage {
  OmokStage({required super.lap, required this._random}) {
    for (final (c, r) in const [
      (1, 4),
      (6, 3),
      (2, 9),
      (7, 11),
      (4, 6),
      (5, 12),
      (2, 2),
    ]) {
      stones.add(SlideStone(px(c), py(r))..age = 1);
    }
  }

  static const left = 16.0, top = 152.0, right = 377.0, bottom = 834.0;
  static const pitch = 40.1;
  static const cols = 9, rows = 17;
  static const stoneR = 17.5;
  static const heroR = 19.0;

  /// 돌이 놓이기 전 빨간 표시가 보이는 시간.
  static const warnTime = 1.3;

  static double px(int c) => left + 20 + c * pitch;
  static double py(int r) => top + 20 + r * pitch;

  final Random _random;

  @override
  StageId get id => StageId.omok;

  late final int goal = 4 + lap * 4;
  int knocked = 0;
  final List<SlideStone> stones = [];
  final List<StoneTarget> targets = [];

  double x = worldW / 2, y = 700;
  double vx = 0, vy = 0;
  double angle = 0;

  /// 당긴 만큼(놓으면 반대로 날아간다). 당기지 않으면 null.
  (double, double)? pull;

  /// 다섯 개가 이어진 줄(잡혔을 때).
  List<(double, double)> line = const [];

  /// 판이 기우는 방향(3바퀴).
  double tiltX = 0, tiltY = 0;
  double _tiltIn = 6;
  double _placeIn = 1.5;

  /// 주인공이 가만히 있은 시간. 너무 오래면 내 자리에 돌이 놓인다.
  double _rest = 0;
  static const restLimit = 8.0;
  double _aimAngle = -pi / 2;
  double _aimPower = 0.7;
  bool keyAim = false;

  bool get open => knocked >= goal;
  bool get ready => vx * vx + vy * vy < 40 * 40;

  static const maxPull = 120.0;
  static const maxSpeed = 860.0;
  static const _friction = 620.0;
  static const doorHalf = 24.0;

  @override
  double get progress => clampD(knocked / goal, 0, 1) * 0.95;

  @override
  double get focusY => y;

  @override
  (double, double) get heroAt => (x, y);

  /// 키보드로 겨눌 때의 당김.
  (double, double) get keyPull => (
    -cos(_aimAngle) * maxPull * _aimPower,
    -sin(_aimAngle) * maxPull * _aimPower,
  );

  /// 지금 보여 줄 당김.
  (double, double)? get aim => pull ?? (keyAim && ready ? keyPull : null);

  @override
  void step(double dt) {
    final wait = _queued;
    if (wait != null) {
      _queuedFor -= dt;
      if (ready) {
        _queued = null;
        launch(wait);
      } else if (_queuedFor <= 0) {
        _queued = null;
      }
    }
    if (lap == 3) _tilt(dt);
    _rest = ready ? _rest + dt : 0;
    _slide(dt);
    _bump();
    _leave(dt);
    if (!isPlaying) return;
    if (!open) {
      _place(dt);
    } else {
      targets.clear();
    }
    _findLine();
    if (isPlaying &&
        open &&
        y < top + heroR + 6 &&
        (x - worldW / 2).abs() < 34) {
      clear();
    }
  }

  void _tilt(double dt) {
    _tiltIn -= dt;
    if (_tiltIn > 0) return;
    _tiltIn = 4.5;
    final a = _random.nextDouble() * 2 * pi;
    tiltX = cos(a);
    tiltY = sin(a);
    cue(StageCue.place);
  }

  void _slide(double dt) {
    (double, double) drag(double vx, double vy) {
      final v = sqrt(vx * vx + vy * vy);
      if (v == 0) return (0, 0);
      final n = max(0, v - _friction * dt) / v;
      return (vx * n, vy * n);
    }

    final v0 = drag(vx, vy);
    vx = v0.$1;
    vy = v0.$2;
    if (!ready) {
      vx += tiltX * 220 * dt;
      vy += tiltY * 220 * dt;
    }
    x += vx * dt;
    y += vy * dt;
    if (vx.abs() + vy.abs() > 30) {
      angle += (vx / 900) * dt * 6;
    } else {
      angle = approach(angle, 0, 2 * dt);
    }
    // 주인공은 판 끝에서 튕긴다(문이 열리면 문으로 나갈 수 있다).
    if (x < left + heroR || x > right - heroR) {
      x = clampD(x, left + heroR, right - heroR);
      vx = -vx * 0.6;
    }
    if (y < top + heroR || y > bottom - heroR) {
      y = clampD(y, top + heroR, bottom - heroR);
      vy = -vy * 0.6;
    }
    for (final s in stones) {
      s.age += dt;
      final o = s.out;
      if (o != null) {
        s.out = o + dt;
        s.x += s.vx * dt;
        s.y += s.vy * dt;
        continue;
      }
      if (!s.still) {
        final v = drag(s.vx, s.vy);
        s.vx = v.$1 + tiltX * 220 * dt;
        s.vy = v.$2 + tiltY * 220 * dt;
      } else {
        // 기운 판에서는 멈춘 돌도 아주 천천히 미끄러진다.
        s.vx = tiltX * 5;
        s.vy = tiltY * 5;
      }
      s.x += s.vx * dt;
      s.y += s.vy * dt;
    }
  }

  void _bump() {
    for (final s in stones) {
      if (s.out != null) continue;
      final dx = s.x - x, dy = s.y - y;
      final d = sqrt(dx * dx + dy * dy);
      const reach = stoneR + heroR;
      if (d >= reach || d < 0.001) continue;
      final nx = dx / d, ny = dy / d;
      s.x = x + nx * reach;
      s.y = y + ny * reach;
      final rel = (vx - s.vx) * nx + (vy - s.vy) * ny;
      if (rel <= 0) continue;
      // 주인공이 조금 더 무거워 돌이 시원하게 밀린다.
      s.vx += nx * rel * 1.02;
      s.vy += ny * rel * 1.02;
      vx -= nx * rel * 0.55;
      vy -= ny * rel * 0.55;
      if (rel > 60) {
        cue(StageCue.place);
        final k = 2 + 7 * min(1, rel / maxSpeed);
        bump(nx * k, ny * k);
      }
    }
    for (var i = 0; i < stones.length; i++) {
      final a = stones[i];
      if (a.out != null) continue;
      for (var j = i + 1; j < stones.length; j++) {
        final b = stones[j];
        if (b.out != null) continue;
        final dx = b.x - a.x, dy = b.y - a.y;
        final d = sqrt(dx * dx + dy * dy);
        if (d >= stoneR * 2 || d < 0.001) continue;
        final nx = dx / d, ny = dy / d;
        final push = (stoneR * 2 - d) / 2;
        a.x -= nx * push;
        a.y -= ny * push;
        b.x += nx * push;
        b.y += ny * push;
        final rel = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny;
        if (rel <= 0) continue;
        a.vx -= nx * rel * 0.95;
        a.vy -= ny * rel * 0.95;
        b.vx += nx * rel * 0.95;
        b.vy += ny * rel * 0.95;
      }
    }
  }

  void _leave(double dt) {
    for (final s in stones) {
      if (s.out != null) continue;
      if (s.x < left || s.x > right || s.y < top || s.y > bottom) {
        s.out = 0;
        knocked += 1;
        bump(s.vx.sign * 2, s.vy.sign * 2);
        cue(StageCue.success);
        if (open) cue(StageCue.success);
      }
    }
    stones.removeWhere((s) => (s.out ?? 0) > 0.7);
  }

  void _place(double dt) {
    for (final t in List.of(targets)) {
      t.left -= dt;
      final near = (x - t.x).abs() < 18 && (y - t.y).abs() < 18;
      t.under = near ? t.under + dt : 0;
      if (t.left > 0) continue;
      targets.remove(t);
      // 표시를 보고도 오래 머물렀을 때만 깔린다. 막 지나가던 중이면 돌이 밀린다.
      if (near && t.under > 0.7 && fail()) return;
      final blocked = stones.any(
        (s) =>
            s.out == null &&
            (s.x - t.x).abs() < stoneR &&
            (s.y - t.y).abs() < stoneR,
      );
      if (!blocked) {
        stones.add(SlideStone(t.x, t.y));
        bump(0, 2);
        cue(StageCue.place);
      }
    }
    _placeIn -= dt;
    if (_placeIn > 0) return;
    _placeIn = switch (lap) {
      1 => 2.3,
      2 => 4.4,
      _ => 4.2,
    };
    if (_rest > restLimit && !inGrace) {
      targets.add(StoneTarget(x, y, warnTime));
      return;
    }
    final n = lap == 1 ? 1 : 2;
    for (var i = 0; i < n; i++) {
      if (stones.length + targets.length >= 18) return;
      final spot = _choose();
      if (spot != null) targets.add(StoneTarget(spot.$1, spot.$2, warnTime));
    }
  }

  /// 가장 가까운 교차점에 놓인 돌로 본 판. 많이 밀려난 돌은 세지 않는다.
  Map<(int, int), SlideStone> grid() {
    final out = <(int, int), SlideStone>{};
    for (final s in stones) {
      if (s.out != null) continue;
      final c = ((s.x - left - 20) / pitch).round();
      final r = ((s.y - top - 20) / pitch).round();
      if (c < 0 || r < 0 || c >= cols || r >= rows) continue;
      final dx = s.x - px(c), dy = s.y - py(r);
      if (dx * dx + dy * dy <= 13 * 13) out[(c, r)] = s;
    }
    return out;
  }

  static const _axes = [(1, 0), (0, 1), (1, 1), (1, -1)];

  (double, double)? _choose() {
    final g = grid();
    final spots = <(double, (int, int))>[];
    for (var c = 0; c < cols; c++) {
      for (var r = 1; r < rows; r++) {
        if (g.containsKey((c, r))) continue;
        final sx = px(c), sy = py(r);
        if (stones.any(
          (s) =>
              s.out == null && (s.x - sx).abs() < 26 && (s.y - sy).abs() < 26,
        )) {
          continue;
        }
        if (targets.any((t) => t.x == sx && t.y == sy)) continue;
        // 연습 시간에는 주인공 바로 위에 놓지 않는다.
        if (inGrace && (x - sx).abs() < 50 && (y - sy).abs() < 50) continue;
        var score = _random.nextDouble() * 2.2;
        var longest = 0;
        for (final (dx, dy) in _axes) {
          var n = 0;
          for (final sgn in const [1, -1]) {
            var k = 1;
            while (g.containsKey((c + dx * k * sgn, r + dy * k * sgn))) {
              n++;
              k++;
            }
          }
          score += n * n * 0.9;
          longest = max(longest, n);
        }
        // 처음에는 다섯 개를 완성하지 않는다(판을 읽을 시간을 준다).
        if (longest >= 4 && time < 12) continue;
        spots.add((score, (c, r)));
      }
    }
    if (spots.isEmpty) return null;
    spots.sort((a, b) => b.$1.compareTo(a.$1));
    final (c, r) = spots.first.$2;
    return (px(c), py(r));
  }

  void _findLine() {
    if (inGrace || stones.length < 5) return;
    final g = grid();
    for (final (c, r) in g.keys) {
      for (final (dx, dy) in _axes) {
        final five = [for (var k = 0; k < 5; k++) (c + dx * k, r + dy * k)];
        if (!five.every((p) => g[p]?.still ?? false)) continue;
        line = [for (final p in five) (g[p]!.x, g[p]!.y)];
        fail();
        return;
      }
    }
  }

  // ---- 입력: 당겼다 놓기 ----

  double _downX = 0, _downY = 0;

  @override
  void pointerDown(double px, double py) {
    _downX = px;
    _downY = py;
    keyAim = false;
    _queued = null;
    pull = (0, 0);
  }

  @override
  void pointerMove(double px, double py, double dx, double dy) {
    if (pull == null) return;
    final ux = px - _downX, uy = py - _downY;
    final d = sqrt(ux * ux + uy * uy);
    final k = d > maxPull ? maxPull / d : 1.0;
    pull = (ux * k, uy * k);
  }

  @override
  void pointerUp(double px, double py) {
    final p = pull;
    pull = null;
    if (p == null) return;
    if (ready) {
      launch(p);
    } else {
      // 멈추기 조금 전에 놓은 것은 버리지 않고, 멈추는 대로 날아간다.
      _queued = p;
      _queuedFor = 0.5;
    }
  }

  (double, double)? _queued;
  double _queuedFor = 0;

  @override
  void pointerCancel() => pull = _queued = null;

  /// 당긴 반대쪽으로 날아간다.
  void launch((double, double) p) {
    final d = sqrt(p.$1 * p.$1 + p.$2 * p.$2);
    if (!isPlaying || !ready || d < 12) return;
    final v = maxSpeed * d / maxPull;
    vx = -p.$1 / d * v;
    vy = -p.$2 / d * v;
    cue(StageCue.tap);
  }

  @override
  bool get keyRepeats => true;

  @override
  void keyDown(StageKey k) {
    keyAim = true;
    switch (k) {
      case StageKey.left:
        _aimAngle -= 0.12;
      case StageKey.right:
        _aimAngle += 0.12;
      case StageKey.up:
        _aimPower = min(1, _aimPower + 0.1);
      case StageKey.down:
        _aimPower = max(0.2, _aimPower - 0.1);
      case StageKey.action:
        launch(keyPull);
    }
  }
}
