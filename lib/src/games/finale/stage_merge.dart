import 'dart:math';

import 'finale_stage.dart';

/// 숫자 하나.
class NumberTile {
  NumberTile(this.value, this.x, this.y, {this.vx = 0, this.vy = 0});
  int value;
  double x, y, vx, vy;
  double angle = 0;

  /// 반으로 줄인 뒤 잠깐은 다시 줄지 않는다.
  double halved = 0;
}

/// 4. 숫자 합치기: 내가 숫자가 되어 같은 숫자는 합치고 큰 숫자는 피한다.
class MergeStage extends FinaleStage {
  MergeStage({required super.lap, required this._random}) {
    for (var i = 0; i < 2; i++) {
      tiles.add(_spawnInside(value));
    }
  }

  static const top = 150.0, bottom = 836.0;
  final Random _random;

  @override
  StageId get id => StageId.merge;

  /// 문이 열리는 숫자.
  late final int goal = 32 << lap;

  int value = 2;
  double x = worldW / 2, y = 560;
  double vx = 0, vy = -1;
  bool _going = false;
  double angle = 0;

  /// 방금 합쳤을 때 커지는 느낌(1→0).
  double pop = 0;
  double halved = 0;
  final List<NumberTile> tiles = [];

  /// 반으로 줄이는 칸(3바퀴부터). 4바퀴부터는 천천히 돌아다닌다.
  List<(double, double)> get halvers {
    if (lap < 3) return const [];
    if (lap == 3) return const [(98, 330), (295, 640)];
    final a = time * 0.55;
    return [
      (196.5 - 110 * cos(a), 350 + 90 * sin(a)),
      (196.5 + 110 * cos(a), 650 - 90 * sin(a)),
    ];
  }

  static const halverSize = 62.0;

  /// 문의 자리. 5바퀴에서는 위쪽을 천천히 오간다.
  double get doorX => lap < 5 ? 322 : 196.5 + 125.5 * cos(time * 0.5);
  static const doorY = 186.0;
  bool get open => value >= goal;
  double _spawnIn = 0;

  @override
  double get progress =>
      clampD(log(value) / log(goal) * 0.9 + (open ? 0.1 : 0), 0, 1);

  @override
  double get focusY => y;

  @override
  (double, double) get heroAt => (x, y);

  double get size => 50 + min(14, log(value) / ln2 * 2);

  /// 숫자의 크기: 나보다 몇 배인지에 따라.
  double sizeOf(NumberTile t) {
    final ratio = t.value / value;
    if (ratio < 1) return 38;
    if (ratio == 1) return size + 4;
    if (ratio == 2) return 92;
    return ratio == 4 ? 150 : 190;
  }

  double speedOf(NumberTile t) {
    final ratio = t.value / value;
    if (ratio < 1) return 12;
    if (ratio == 1) return 26;
    return (ratio == 2 ? 78 : 52) + lap * 5;
  }

  static const heroSpeed = 185.0;

  @override
  void step(double dt) {
    if (_going) {
      x += vx * heroSpeed * dt;
      y += vy * heroSpeed * dt;
      final h = size / 2;
      if (x < h || x > worldW - h || y < top + h || y > bottom - h) {
        x = clampD(x, h, worldW - h);
        y = clampD(y, top + h, bottom - h);
      }
      angle = approach(angle, vx * 0.22, 2 * dt);
    }
    pop = max(0, pop - 3 * dt);
    halved = max(0, halved - dt);
    _moveTiles(dt);
    if (!isPlaying) return;
    _halve();
    _refill(dt);
    if (open && (x - doorX).abs() < 40 && (y - doorY).abs() < 62) clear();
  }

  void _moveTiles(double dt) {
    for (final t in List.of(tiles)) {
      if (!tiles.contains(t)) continue;
      final dx = x - t.x, dy = y - t.y;
      final d = max(1.0, sqrt(dx * dx + dy * dy));
      final s = speedOf(t);
      if (t.value > value) {
        if (time > 3) {
          t.vx = lerpD(t.vx, dx / d * s, min(1, 2.2 * dt));
          t.vy = lerpD(t.vy, dy / d * s, min(1, 2.2 * dt));
        } else {
          t.vx = t.vy = 0;
        }
      } else if (t.value == value && lap > 1 && d < 120) {
        // 2바퀴부터는 같은 숫자가 살짝 달아난다.
        t.vx = -dx / d * s * 1.6;
        t.vy = -dy / d * s * 1.6;
      } else if (t.vx == 0 && t.vy == 0) {
        final a = _random.nextDouble() * 2 * pi;
        t.vx = cos(a) * s;
        t.vy = sin(a) * s;
      }
      t.x += t.vx * dt;
      t.y += t.vy * dt;
      t.halved = max(0, t.halved - dt);
      if (t.value <= value) {
        final h = sizeOf(t) / 2;
        if (t.x < h || t.x > worldW - h) {
          t.vx = t.x < h ? t.vx.abs() : -t.vx.abs();
        }
        if (t.y < top + h || t.y > bottom - h) {
          t.vy = t.y < top + h ? t.vy.abs() : -t.vy.abs();
        }
        t.x = clampD(t.x, h, worldW - h);
        t.y = clampD(t.y, top + h, bottom - h);
        t.angle = approach(t.angle, 0, dt);
      } else {
        t.angle = approach(t.angle, clampD(-t.vx / 260, -0.3, 0.3), 0.6 * dt);
      }
      _meet(t, d);
      if (!isPlaying) return;
    }
    // 2바퀴부터: 큰 숫자끼리 부딪히면 합쳐져 더 커진다.
    if (lap >= 2 && !inGrace) {
      for (var i = 0; i < tiles.length; i++) {
        for (var j = i + 1; j < tiles.length; j++) {
          final a = tiles[i], b = tiles[j];
          if (a.value != b.value || a.value <= value) continue;
          if (a.value > value * 4) continue;
          final r = (sizeOf(a) + sizeOf(b)) / 2 * 0.75;
          if ((a.x - b.x).abs() < r && (a.y - b.y).abs() < r) {
            a.value *= 2;
            tiles.removeAt(j);
            bump(0, 3);
            cue(StageCue.place);
            break;
          }
        }
      }
    }
  }

  void _meet(NumberTile t, double d) {
    final reach = (sizeOf(t) + size) / 2;
    final hitX = (x - t.x).abs(), hitY = (y - t.y).abs();
    if (t.value == value) {
      if (hitX > reach || hitY > reach) return;
      tiles.remove(t);
      // 문이 열린 뒤에는 더 커지지 않는다(끝없이 커지는 것을 막는다).
      if (open) return;
      value *= 2;
      pop = 1;
      bump(vx * 6, vy * 6);
      _spawnIn = 1.3;
      cue(StageCue.success);
    } else if (t.value > value) {
      // 너그럽게: 겹친 정도가 뚜렷할 때만.
      // 내가 반으로 줄면 둘레 숫자가 갑자기 커 보이므로 0.5초 봐준다.
      if (halved > 1.5) return;
      if (hitX < reach * 0.8 && hitY < reach * 0.8) fail();
    } else if (hitX < reach * 0.9 && hitY < reach * 0.9) {
      // 작은 숫자는 밀려난다.
      t.x += (t.x - x) / d * 6;
      t.y += (t.y - y) / d * 6;
    }
  }

  void _halve() {
    for (final (hx, hy) in halvers) {
      bool inside(double px, double py) =>
          (px - hx).abs() < halverSize / 2 && (py - hy).abs() < halverSize / 2;
      if (halved == 0 && value > 2 && !open && inside(x, y)) {
        value ~/= 2;
        halved = 2;
        bump(0, 5);
        cue(StageCue.danger);
      }
      for (final t in tiles) {
        if (t.halved == 0 && t.value > value && inside(t.x, t.y)) {
          t.value ~/= 2;
          t.halved = 2;
          cue(StageCue.place);
        }
      }
    }
  }

  /// 같은 숫자 하나 이상, 큰 숫자는 두 배·네 배 하나씩 있게 채운다.
  void _refill(double dt) {
    _spawnIn -= dt;
    if (_spawnIn > 0) return;
    _spawnIn = 0.9;
    // 너무 작아진 숫자와 너무 멀리 앞선 숫자는 정리한다.
    final small = [
      for (final t in tiles)
        if (t.value < value) t,
    ];
    if (small.length > 2) tiles.remove(small.first);
    final mates = tiles.where((t) => t.value == value).length;
    // 문이 열린 뒤에는 같은 숫자는 필요 없지만 큰 숫자는 계속 쫓아온다.
    if (mates < 1 && !open) {
      tiles.add(_spawnInside(value));
      return;
    }
    if (time < 2) return;
    final wantTwice = lap >= 2 ? 2 : 1;
    if (tiles.where((t) => t.value == value * 2).length < wantTwice) {
      tiles.add(_spawnOutside(value * 2));
    } else if (tiles.where((t) => t.value >= value * 4).isEmpty) {
      tiles.add(_spawnOutside(value * 4));
    }
  }

  NumberTile _spawnInside(int v) {
    var best = NumberTile(v, 60, 300);
    var bestD = -1.0;
    for (var i = 0; i < 12; i++) {
      final tx = 50 + _random.nextDouble() * (worldW - 100);
      final ty = top + 60 + _random.nextDouble() * (bottom - top - 120);
      final near = [
        (x, y),
        for (final t in tiles)
          if (t.value > value) (t.x, t.y),
      ].map((p) => (p.$1 - tx).abs() + (p.$2 - ty).abs()).reduce(min);
      final d = min(near, 330.0) + _random.nextDouble() * 30;
      if (d > bestD) {
        bestD = d;
        best = NumberTile(v, tx, ty);
      }
    }
    return best;
  }

  /// 화면 밖에서 들어온다. 주인공에게서 먼 쪽 끝에서.
  NumberTile _spawnOutside(int v) {
    final fromLeft = x > worldW / 2;
    final ty = y > (top + bottom) / 2 ? top + 90 : bottom - 90;
    return NumberTile(v, fromLeft ? -110 : worldW + 110, ty);
  }

  void _go(double dx, double dy) {
    final d = sqrt(dx * dx + dy * dy);
    if (d < 0.001) return;
    vx = dx / d;
    vy = dy / d;
    _going = true;
  }

  double _dragX = 0, _dragY = 0;

  @override
  void pointerDown(double px, double py) => _dragX = _dragY = 0;

  /// 민 쪽으로 계속 달린다. 손가락을 떼지 않고 방향을 바꿀 수 있다.
  @override
  void pointerMove(double px, double py, double dx, double dy) {
    _dragX = _dragX * 0.8 + dx;
    _dragY = _dragY * 0.8 + dy;
    if (_dragX * _dragX + _dragY * _dragY > 64) _go(_dragX, _dragY);
  }

  @override
  void keyDown(StageKey k) {
    final d = Dir.ofKey(k);
    if (d != null) _go(d.dx.toDouble(), d.dy.toDouble());
  }
}
