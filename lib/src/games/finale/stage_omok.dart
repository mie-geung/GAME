import 'dart:math';

import 'finale_stage.dart';

class SlideStone {
  SlideStone(this.x, this.y, {this.heavy = false});

  /// 무거운 돌(4바퀴부터). 덜 밀리고, 부딪히면 내가 더 밀린다.
  final bool heavy;
  double x, y;
  double vx = 0, vy = 0;

  /// 판 밖으로 나간 뒤 흐른 시간(그림용). 판 위면 null.
  double? out;

  /// 놓인 뒤 흐른 시간(내려앉는 그림용).
  double age = 0;

  /// 나를 향해 달려드는 중인지. 나나 다른 돌에 닿거나 멈추면 끝난다.
  bool charging = false;

  bool get still => vx * vx + vy * vy < 36;
}

/// 곧 돌이 놓일 자리.
class StoneTarget {
  StoneTarget(this.x, this.y, this.left, {this.heavy = false});
  final double x, y;
  final bool heavy;
  double left;
}

/// 나를 노리는 돌. 빨간 선을 보여 준 뒤 그 방향으로 달려든다.
class StoneAim {
  StoneAim(this.stone, this.left);
  final SlideStone stone;

  /// 달려들기까지 남은 시간.
  double left;

  /// 향하는 곳. [OmokStage.lockTime]이 남으면 더는 나를 따라오지 않는다.
  double x = 0, y = 0;
}

/// 6. 오목: 떨어지지 않고, 다섯 개가 이어지기 전에 박치기로 돌을 판 밖으로
/// 밀어낸다. 돌도 하나씩 나를 노려 달려든다.
class OmokStage extends FinaleStage {
  OmokStage({required super.lap, required this._random}) {
    for (final (c, r) in const [
      (1, 4),
      (6, 3),
      (2, 9),
      (7, 11),
      (4, 6),
      (5, 14),
      (2, 2),
    ]) {
      stones.add(SlideStone(px(c), py(r), heavy: _nextHeavy())..age = 1);
    }
  }

  static const left = 30.0, top = 166.0, right = 363.0, bottom = 804.0;
  static const pitch = 37.0;
  static const cols = 9, rows = 17;
  static const stoneR = 17.5;
  static const heroR = 19.0;

  /// 돌이 놓이기 전 빨간 표시가 보이는 시간.
  static const warnTime = 1.3;

  static double px(int c) => left + 18.5 + c * pitch;
  static double py(int r) => top + 18.5 + r * pitch;

  final Random _random;

  @override
  StageId get id => StageId.omok;

  late final int goal = 4 + lap * 4;

  /// 판이 기우는지(3·5바퀴).
  bool get tilting => lap == 3 || lap == 5;

  /// 4바퀴부터는 세 개에 하나가 무거운 돌이다.
  bool _nextHeavy() => lap >= 4 && ++_made % 3 == 0;
  int _made = 0;
  int knocked = 0;
  final List<SlideStone> stones = [];
  final List<StoneTarget> targets = [];

  double x = worldW / 2, y = 600;
  double vx = 0, vy = 0;
  double angle = 0;

  /// 당긴 만큼(놓으면 반대로 날아간다). 당기지 않으면 null.
  (double, double)? pull;

  /// 다섯 개가 이어진 줄(잡혔을 때).
  List<(double, double)> line = const [];

  /// 판이 기우는 방향(3·5바퀴).
  double tiltX = 0, tiltY = 0;
  double _tiltIn = 6;
  double _placeIn = 1.5;

  /// 나를 노리는 돌. 없으면 null.
  StoneAim? threat;
  double _aimIn = 2.2;

  /// 노릴 돌을 못 찾은 채 흐른 시간. 돌로 둘러싸여 숨는 것을 막는다.
  double _aimFor = 0;

  /// 노리는 시간과, 그 끝에 방향이 굳는 시간(이때 비키면 피한다).
  static const aimTime = 1.3;
  static const lockTime = 0.35;

  /// 내게 닿을 때의 빠르기. 바퀴가 오를수록 멀리 밀린다.
  late final double hitSpeed = 370 + min(lap, 3) * 20.0;

  /// 판 밖으로 떨어졌는지(다섯 개가 이어진 것과 다르다).
  bool fell = false;

  /// 떨어지는 그림이 끝나는 시간.
  static const fallSeconds = 0.7;

  @override
  bool get settling => fell && after < fallSeconds;

  double _aimAngle = -pi / 2;
  double _aimPower = 0.7;
  bool keyAim = false;

  bool get open => knocked >= goal;
  bool get ready => vx * vx + vy * vy < 40 * 40;

  static const maxPull = 120.0;
  static const maxSpeed = 860.0;
  static const _friction = 620.0;

  /// 기운 판에서 미끄러지는 것이 쏠리는 세기.
  static const _tiltPull = 170.0;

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
    if (tilting) _tilt(dt);
    _slide(dt);
    _bump();
    _leave(dt);
    if (!isPlaying) return;
    if (!open) {
      _place(dt);
    } else {
      targets.clear();
    }
    if (_atDoor(x, y)) {
      clear();
      return;
    }
    if (!_onBoard(x, y)) {
      fell = true;
      if (fail()) return;
      fell = false;
    }
    _hunt(dt);
    _findLine();
  }

  static bool _onBoard(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;

  /// 열린 문에 닿았는지.
  bool _atDoor(double x, double y) =>
      open && y < top + heroR + 6 && (x - worldW / 2).abs() < 34;

  // ---- 나를 노리는 돌 ----

  void _hunt(double dt) {
    final t = threat;
    if (t == null) {
      _aimIn -= dt;
      if (_aimIn > 0 || stones.any((s) => s.charging)) return;
      final s = _pickHunter() ?? (_aimFor > 3 ? _nearest() : null);
      if (s == null) {
        _aimFor += 0.4;
        _aimIn = 0.4;
        return;
      }
      threat = StoneAim(s, aimTime)
        ..x = x
        ..y = y;
      cue(StageCue.tap);
      return;
    }
    final s = t.stone;
    // 먼저 쳐서 움직이게 하면 노리던 것을 멈춘다.
    if (s.out != null || !s.still) {
      _rearm();
      return;
    }
    t.left -= dt;
    if (t.left > lockTime) {
      t
        ..x = x
        ..y = y;
    }
    if (t.left > 0) return;
    final v = _chargeOf(t);
    s
      ..vx = v.$1
      ..vy = v.$2
      ..charging = true;
    cue(StageCue.place);
    _rearm();
  }

  void _rearm() {
    threat = null;
    _aimFor = 0;
    _aimIn = switch (lap) {
      1 => 2.6,
      5 => 1.0,
      _ => 2.4,
    };
  }

  /// 가까이 있고 사이가 막히지 않은 돌 가운데 하나.
  SlideStone? _pickHunter() {
    final can = <SlideStone>[];
    for (final s in stones) {
      if (s.out != null || !s.still || s.age < 0.5) continue;
      final dx = x - s.x, dy = y - s.y;
      final d = sqrt(dx * dx + dy * dy);
      if (d < 80 || d > 430) continue;
      final blocked = stones.any((o) {
        if (o == s || o.out != null) return false;
        final along = ((o.x - s.x) * dx + (o.y - s.y) * dy) / d;
        if (along < 0 || along > d) return false;
        final off = ((o.x - s.x) * dy - (o.y - s.y) * dx).abs() / d;
        return off < stoneR * 2;
      });
      if (!blocked) can.add(s);
    }
    return can.isEmpty ? null : can[_random.nextInt(can.length)];
  }

  /// 가장 가까운 돌. 사이가 막혀 있어도 고른다.
  SlideStone? _nearest() {
    SlideStone? best;
    var least = double.infinity;
    for (final s in stones) {
      if (s.out != null || !s.still) continue;
      final dx = x - s.x, dy = y - s.y;
      final d = dx * dx + dy * dy;
      if (d >= least) continue;
      least = d;
      best = s;
    }
    return best;
  }

  /// 노린 곳에 [hitSpeed]로 닿는 처음 속도.
  (double, double) _chargeOf(StoneAim t) {
    final dx = t.x - t.stone.x, dy = t.y - t.stone.y;
    final d = max(1.0, sqrt(dx * dx + dy * dy));
    final gap = max(0.0, d - stoneR - heroR);
    final v = sqrt(hitSpeed * hitSpeed + 2 * _friction * gap);
    return (dx / d * v, dy / d * v);
  }

  /// 노리는 돌에 맞으면 내가 멈출 곳. 판 밖이면 떨어지는 곳이다.
  (double, double)? get pushedTo {
    final t = threat;
    if (t == null) return null;
    final dx = t.x - t.stone.x, dy = t.y - t.stone.y;
    final d = max(1.0, sqrt(dx * dx + dy * dy));
    final v = hitSpeed * _shareOf(t.stone);
    return stopAt(t.x, t.y, dx / d * v, dy / d * v);
  }

  /// ([x], [y])에서 이 속도로 밀리면 멈추는 곳. 판을 벗어나면 벗어난 곳에서
  /// 끝난다(돌에 막히는 것은 세지 않는다).
  (double, double) stopAt(double x, double y, double vx, double vy) {
    const dt = stepSeconds;
    for (var i = 0; i < 400; i++) {
      final v = _drag(vx, vy, dt);
      vx = v.$1;
      vy = v.$2;
      final n = vx * vx + vy * vy;
      if (n == 0) break;
      if (n >= 40 * 40) {
        vx += tiltX * _tiltPull * dt;
        vy += tiltY * _tiltPull * dt;
      }
      x += vx * dt;
      y += vy * dt;
      if (!_onBoard(x, y) || _atDoor(x, y)) break;
    }
    return (x, y);
  }

  /// 당긴 만큼 날아가면 멈출 곳. 미끄러지는 중이면 멈춘 뒤에 날아간다.
  (double, double) landing((double, double) p) {
    const v = maxSpeed / maxPull;
    final from = ready ? (x, y) : stopAt(x, y, vx, vy);
    return stopAt(from.$1, from.$2, -p.$1 * v, -p.$2 * v);
  }

  /// 곧 떨어질 가장자리의 자리. 없으면 null.
  (double, double)? get danger {
    if (inGrace && time < graceSeconds - 1) return null;
    if (!ready) {
      final p = stopAt(x, y, vx, vy);
      if (!_onBoard(p.$1, p.$2)) return p;
    }
    final p = pushedTo;
    return p == null || _onBoard(p.$1, p.$2) ? null : p;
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

  /// 미끄러지며 느려진 속도.
  static (double, double) _drag(double vx, double vy, double dt) {
    final v = sqrt(vx * vx + vy * vy);
    if (v == 0) return (0, 0);
    final n = max(0, v - _friction * dt) / v;
    return (vx * n, vy * n);
  }

  void _slide(double dt) {
    final v0 = _drag(vx, vy, dt);
    vx = v0.$1;
    vy = v0.$2;
    if (!ready) {
      vx += tiltX * _tiltPull * dt;
      vy += tiltY * _tiltPull * dt;
    }
    x += vx * dt;
    y += vy * dt;
    if (vx.abs() + vy.abs() > 30) {
      angle += (vx / 900) * dt * 6;
    } else {
      angle = approach(angle, 0, 2 * dt);
    }
    // 연습 시간에는 판 끝에서 튕긴다. 그 뒤로는 떨어진다.
    if (inGrace) _bounce();
    for (final s in stones) {
      _slideStone(s, dt);
    }
  }

  void _bounce() {
    if (x < left + heroR || x > right - heroR) {
      x = clampD(x, left + heroR, right - heroR);
      vx = -vx * 0.6;
    }
    if (y < top + heroR || y > bottom - heroR) {
      y = clampD(y, top + heroR, bottom - heroR);
      vy = -vy * 0.6;
    }
  }

  void _slideStone(SlideStone s, double dt) {
    s.age += dt;
    final o = s.out;
    if (o != null) {
      s.out = o + dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      return;
    }
    if (!s.still) {
      // 달려드는 돌은 기울어도 휘지 않는다. 빨간 선 그대로 온다.
      final pull = s.charging ? 0.0 : _tiltPull * dt;
      final v = _drag(s.vx, s.vy, dt);
      s.vx = v.$1 + tiltX * pull;
      s.vy = v.$2 + tiltY * pull;
    } else {
      // 기운 판에서는 멈춘 돌도 아주 천천히 미끄러진다.
      s
        ..vx = tiltX * 5
        ..vy = tiltY * 5
        ..charging = false;
    }
    s.x += s.vx * dt;
    s.y += s.vy * dt;
  }

  /// 달려든 돌의 빠르기 가운데 내가 받는 몫.
  static double _shareOf(SlideStone s) => s.heavy ? 1.05 : 0.95;

  /// 내가 부딪혔을 때 돌이 받는 몫과 내가 잃는 몫.
  static double pushOf(SlideStone s) => s.heavy ? 0.74 : 1.02;
  static double recoilOf(SlideStone s) => s.heavy ? 0.75 : 0.55;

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
      // 주인공이 조금 더 무거워 돌이 시원하게 밀린다. 달려든 돌에는 그
      // 돌의 빠르기만큼 내가 밀린다. 마주 받아치면 돌이 튕겨 나간다.
      final hit = s.charging ? clampD(-(s.vx * nx + s.vy * ny), 0, rel) : 0.0;
      s.charging = false;
      s.vx += nx * rel * pushOf(s);
      s.vy += ny * rel * pushOf(s);
      final back = (rel - hit) * recoilOf(s) + hit * _shareOf(s);
      vx -= nx * back;
      vy -= ny * back;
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
        a.charging = b.charging = false;
        // 무거운 돌은 덜 움직이고 가벼운 돌을 더 민다.
        final ma = a.heavy ? 1.6 : 1.0, mb = b.heavy ? 1.6 : 1.0;
        final ka = 1.9 * mb / (ma + mb), kb = 1.9 * ma / (ma + mb);
        a.vx -= nx * rel * ka;
        a.vy -= ny * rel * ka;
        b.vx += nx * rel * kb;
        b.vy += ny * rel * kb;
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
      if (t.left > 0) continue;
      targets.remove(t);
      // 다른 돌이나 내가 그 자리에 있으면 놓지 못한다.
      final blocked =
          ((x - t.x).abs() < heroR && (y - t.y).abs() < heroR) ||
          stones.any(
            (s) =>
                s.out == null &&
                (s.x - t.x).abs() < stoneR &&
                (s.y - t.y).abs() < stoneR,
          );
      if (!blocked) {
        stones.add(SlideStone(t.x, t.y, heavy: t.heavy));
        bump(0, 2);
        cue(StageCue.place);
      }
    }
    _placeIn -= dt;
    if (_placeIn > 0) return;
    _placeIn = switch (lap) {
      1 => 2.3,
      2 => 4.4,
      3 => 4.2,
      _ => 3.8,
    };
    final n = lap == 1 ? 1 : 2;
    for (var i = 0; i < n; i++) {
      if (stones.length + targets.length >= 18) return;
      final spot = _choose();
      if (spot != null) {
        targets.add(
          StoneTarget(spot.$1, spot.$2, warnTime, heavy: _nextHeavy()),
        );
      }
    }
  }

  /// 가장 가까운 교차점에 놓인 돌로 본 판. 많이 밀려난 돌은 세지 않는다.
  Map<(int, int), SlideStone> grid() {
    final out = <(int, int), SlideStone>{};
    for (final s in stones) {
      if (s.out != null) continue;
      final c = ((s.x - left - 18.5) / pitch).round();
      final r = ((s.y - top - 18.5) / pitch).round();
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
        // 주인공 바로 위에는 놓지 않는다.
        if ((x - sx).abs() < 50 && (y - sy).abs() < 50) continue;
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
