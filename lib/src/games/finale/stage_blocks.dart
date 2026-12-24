import 'dart:math';

import '../blocks/blocks_pieces.dart';
import 'finale_stage.dart';

/// 떨어지는 블록 하나. [bottom]은 상자 맨 아래의 높이(칸, 바닥이 0).
class FallingPiece {
  FallingPiece(this.cells, this.col, this.bottom, this.landing);

  /// (칸, 바닥에서 위로 몇 번째) 상자 안 좌표.
  final List<(int, int)> cells;
  final int col;
  double bottom;

  /// 내려앉을 높이.
  final int landing;
}

/// 옆에서 날아오는 블록(2바퀴부터). 가로 두 칸.
class SideBlock {
  SideBlock(this.row, this.dir, this.x);
  final int row;

  /// 1이면 왼쪽에서 오른쪽으로.
  final int dir;

  /// 앞쪽 끝의 x(칸). 오른쪽에서는 문이 있는 선반 벽에서 튀어나온다.
  double x;

  /// 날아오기 전 빨간 선으로 알리는 시간.
  double warn = 1.8;
}

/// 1. 블록: 떨어지는 것을 피하고 쌓인 것을 타고 올라 오른쪽 위 문으로.
class BlocksStage extends FinaleStage {
  BlocksStage({required super.lap, required Random random})
    : _random = random,
      _bag = PieceBag(random);

  /// 화면에 한 번에 보이는 칸 수.
  static const viewCols = 10;
  static const cell = worldW / viewCols;

  /// 판이 화면보다 큰 바퀴인지(4바퀴부터).
  bool get big => lap >= 4;

  /// 판의 가로 칸 수. 4바퀴부터는 문이 더 멀리 있다.
  late final int cols = switch (lap) {
    4 => 16,
    5 => 22,
    _ => viewCols,
  };

  /// 블록이 떨어지는 칸 수(오른쪽 두 칸 위는 문이 있는 선반).
  late final int dropCols = cols - 2;

  /// 높이 0의 화면 y.
  static const floorY = 760.0;

  /// 문이 있는 선반의 윗면 높이(칸).
  late final int ledgeTop = switch (lap) {
    4 => 18,
    5 => 24,
    _ => _viewTop,
  };
  static const _viewTop = 12;

  /// [col] 칸이 쌓일 수 있는 높이. 큰 판은 문 쪽으로 갈수록 높아지는 계단이다.
  int capOf(int col) => ledgeTop - 1 - (big ? dropCols - 1 - col : 0);

  /// 한 번에 오를 수 있는 높이(칸).
  static const maxClimb = 2;

  final Random _random;
  final PieceBag _bag;

  @override
  StageId get id => StageId.blocks;

  /// 칸별 쌓인 높이. 8·9칸은 문이 있는 높은 선반이다.
  late final List<int> heights = [
    for (var x = 0; x < dropCols; x++) const [2, 1, 1, 1, 2, 1, 1, 2][x % 8],
    ledgeTop,
    ledgeTop,
  ];

  /// 쌓인 칸 (x, y).
  late final Set<(int, int)> settled = {
    for (var x = 0; x < cols; x++)
      for (var y = 0; y < heights[x]; y++) (x, y),
  };
  final List<FallingPiece> falling = [];
  SideBlock? side;

  double heroX = 1.5;
  double heroY = 1;
  double vy = 0;
  int facing = 1;
  bool moving = false;

  /// 내려앉은 뒤 납작해진 정도(1 → 0, 그림용).
  double squash = 0;

  /// 어둠의 높이(칸).
  double dark = -1.5;

  int _hold = 0;
  double _spawnIn = 0.8;
  double _sideIn = 9;

  double get _fallSpeed => 5.8 + lap * 0.6;

  @override
  double get progress => clampD(heroY / ledgeTop, 0, 1);

  @override
  double get focusY => _boardY - camY;

  double get _boardY => floorY - heroY * cell;

  @override
  (double, double)? get doorAt =>
      big ? ((cols - 0.9) * cell, floorY - (ledgeTop + 0.9) * cell) : null;

  @override
  (double, double) get heroAt => (heroX * cell, _boardY);

  /// 다 쌓였는지(가득 차면 그만 떨어진다).
  bool get piled => _spawnDone;
  bool _spawnDone = false;
  double _doneFor = 0;

  // ---- 땅 ----

  /// [from] 높이에서 [col] 칸으로 들어갈 때 설 높이. 못 오르면 null.
  int? floorFor(int col, double from) {
    final pile = heights[col];
    if (pile > from + maxClimb + 0.05) return null;
    return pile;
  }

  int _wrap(int col) => lap == 3 ? (col + cols) % cols : col;

  @override
  void step(double dt) {
    _moveHero(dt);
    _movePieces(dt);
    _moveSide(dt);
    if (big) _follow(dt);
    // 어둠: 천천히 오르지만, 쌓이기 전에는 낮은 곳까지만.
    if (!inGrace) {
      final sorted = [...heights.take(dropCols)]..sort();
      if (_spawnDone) _doneFor += dt;
      final cap = _doneFor > 8 ? 99.0 : sorted[dropCols ~/ 2 - 1] - 0.6;
      // 큰 판은 더 높이 올라야 하므로 어둠도 더 빨리 오른다.
      final speed = big ? 0.32 : 0.15 + lap * 0.02;
      if (dark < cap) dark = min(cap, dark + speed * dt);
      if (heroY < dark - 0.15) {
        fail();
        return;
      }
    }
    if (heroX >= cols - 1.4 &&
        heroX < cols - 0.5 &&
        (heroY - ledgeTop).abs() < 0.4) {
      clear();
    }
  }

  /// 앞(문 쪽)이 더 많이 보이게 따라간다. 판 밖은 보여 주지 않는다.
  void _follow(double dt) => follow(
    clampD(heroX * cell - worldW * 0.4, 0, (cols - viewCols) * cell),
    -clampD((heroY - 5.5) * cell, 0, (ledgeTop - _viewTop) * cell),
    dt,
  );

  void _moveHero(double dt) {
    moving = _hold != 0;
    squash = max(0, squash - 7 * dt);
    if (_hold != 0) {
      facing = _hold;
      var nx = heroX + _hold * 5.4 * dt;
      const half = 0.3;
      final edge = nx + _hold * half;
      final here = heroX.floor().clamp(0, cols - 1);
      final next = _wrap(edge.floor());
      if (next < 0 || next >= cols) {
        nx = heroX;
      } else if (next != here && floorFor(next, heroY) == null) {
        nx = _hold > 0 ? here + 1 - half : here + half;
      }
      if (lap == 3) {
        if (nx < 0) nx += cols;
        if (nx >= cols) nx -= cols;
      }
      heroX = clampD(nx, lap == 3 ? 0 : 0.35, cols - (lap == 3 ? 0.001 : 0.35));
    }
    // 앞 칸까지 미리 보고 오른다.
    final here = heroX.floor().clamp(0, cols - 1);
    var floor = floorFor(here, heroY)?.toDouble() ?? heights[here].toDouble();
    if (_hold != 0) {
      final ahead = _wrap((heroX + _hold * 0.42).floor());
      if (ahead >= 0 && ahead < cols) {
        final f = floorFor(ahead, heroY);
        if (f != null && f > floor) floor = f.toDouble();
      }
    }
    if (heroY < floor) {
      vy = 0;
      heroY = min(floor, heroY + 9 * dt);
    } else if (heroY > floor) {
      vy += 32 * dt;
      heroY = max(floor, heroY - vy * dt);
      if (heroY == floor) {
        // 높은 데서 내려앉을수록 크게.
        if (vy > 6) {
          bump(0, min(7, vy * 0.45));
          squash = 1;
        }
        vy = 0;
      }
    }
  }

  /// 주인공 칸 상자와 겹치는지. [pad]만큼 너그럽게.
  bool _touches(double l, double r, double b, double t) {
    const half = 0.26;
    return heroX + half > l &&
        heroX - half < r &&
        heroY + 0.62 > b &&
        heroY + 0.12 < t;
  }

  void _movePieces(double dt) {
    for (final p in List.of(falling)) {
      final before = p.bottom;
      p.bottom = max(p.landing.toDouble(), before - _fallSpeed * dt);
      final landed = p.bottom <= p.landing;
      for (final (cx, cy) in p.cells) {
        final l = (p.col + cx).toDouble();
        final b = p.bottom + cy;
        if (_touches(l, l + 1, b, b + 1) && fail()) return;
      }
      if (landed) {
        falling.remove(p);
        for (final (cx, cy) in p.cells) {
          final x = p.col + cx, y = p.landing + cy;
          settled.add((x, y));
          heights[x] = max(heights[x], y + 1);
          // 아래 빈틈은 메워진다(밟는 높이와 보이는 모양이 같게).
          for (var k = 0; k < y; k++) {
            settled.add((x, k));
          }
        }
        cue(StageCue.place);
        // 가까이 떨어질수록 크게 울린다.
        final far = (p.col + 1 - heroX).abs();
        bump(0, 3 + 4 * clampD(1 - far / 5, 0, 1));
      }
    }
    // 옆에서 날아오는 동안에는 위에서 새로 떨어뜨리지 않는다.
    if (side == null) _spawnIn -= dt;
    if (_spawnIn > 0 || falling.length >= (big ? lap : 2)) return;
    _spawnIn = lap == 5 ? 0.75 : 1.55 - lap * 0.12;
    if (!_spawnDone) _spawn();
  }

  /// 화면 위쪽 밖에서 떨어지기 시작하는 높이.
  double get _dropFrom => 20 - camY / cell;

  void _spawn() {
    final kind = _bag.take();
    final options = <(double, FallingPiece)>[];
    final busy = <int>{
      for (final p in falling)
        for (final (x, _) in p.cells) p.col + x,
    };
    final heroCol = heroX.floor();
    for (var rot = 0; rot < 4; rot++) {
      final raw = pieceCellsOf(kind, rot);
      final minX = raw.map((c) => c.$1).reduce(min);
      final maxY = raw.map((c) => c.$2).reduce(max);
      final cells = [for (final (x, y) in raw) (x - minX, maxY - y)];
      final w = cells.map((c) => c.$1).reduce(max) + 1;
      for (var col = 0; col + w <= dropCols; col++) {
        if (cells.any((c) => busy.contains(col + c.$1))) continue;
        // 연습 시간에는 주인공 가까이 떨어뜨리지 않는다.
        if (inGrace && heroCol >= col - 1 && heroCol <= col + w) continue;
        var landing = 0;
        for (final (x, y) in cells) {
          landing = max(landing, heights[col + x] - y);
        }
        final after = List.of(heights.take(dropCols));
        for (final (x, y) in cells) {
          after[col + x] = max(after[col + x], landing + y + 1);
        }
        if (cells.any((c) => after[col + c.$1] > capOf(col + c.$1))) continue;
        // 어디서든 오르내릴 수 있게 이웃 높이 차이를 두 칸까지로.
        var ok = true;
        for (var i = 0; i + 1 < dropCols; i++) {
          if ((after[i] - after[i + 1]).abs() > maxClimb) ok = false;
        }
        if (!ok) continue;
        var holes = 0;
        for (final (x, y) in cells) {
          if (!cells.contains((x, y - 1))) {
            holes += landing + y - heights[col + x];
          }
        }
        // 큰 판은 떨어진 자리만 본다(먼 곳이 높아도 여기를 채운다).
        final peak = big
            ? cells.map((c) => after[col + c.$1]).reduce(max)
            : after.reduce(max);
        final mid = peak * 1.2 + holes * 0.8;
        final near = (col + w / 2 - heroX).abs() < 1.6 ? -0.9 : 0.0;
        options.add((
          mid + near + _random.nextDouble() * 1.6,
          FallingPiece(cells, col, _dropFrom, landing),
        ));
      }
    }
    if (options.isEmpty) {
      if (falling.isNotEmpty) return;
      if (heights[dropCols - 1] >= ledgeTop - maxClimb) {
        _spawnDone = true;
        return;
      }
      // 맞는 조각이 없으면 덜 쌓인 가장 낮은 칸에 한 칸짜리를 떨어뜨린다.
      var col = -1;
      for (var x = 0; x < dropCols; x++) {
        if (heights[x] >= capOf(x)) continue;
        if (col < 0 || heights[x] < heights[col]) col = x;
      }
      if (col < 0) {
        _spawnDone = true;
        return;
      }
      falling.add(FallingPiece(const [(0, 0)], col, _dropFrom, heights[col]));
      return;
    }
    options.sort((a, b) => a.$1.compareTo(b.$1));
    falling.add(options.first.$2);
  }

  void _moveSide(double dt) {
    if (lap < 2) return;
    final s = side;
    if (s == null) {
      _sideIn -= dt;
      if (_sideIn > 0) return;
      _sideIn = switch (lap) {
        2 => 5.5,
        3 => 6.5,
        // 큰 판은 오래 걸리는 만큼 드물게 온다.
        4 => 10,
        _ => 15,
      };
      final row = _sideRow();
      if (row != null) side = _sideAt(row, _random.nextBool() ? 1 : -1);
      return;
    }
    if (s.warn > 0) {
      s.warn -= dt;
      return;
    }
    s.x += s.dir * 7 * dt;
    final l = s.dir > 0 ? s.x - 2 : s.x;
    if (_touches(l, l + 2, s.row.toDouble(), s.row + 1.0) && fail()) return;
    // 쌓인 것에 부딪히면 사라진다.
    final front = (s.dir > 0 ? s.x : s.x - 0.001).floor();
    final hit =
        front >= 0 && front < dropCols && settled.contains((front, s.row));
    if (hit || s.x < -3 || s.x > dropCols + 2) {
      if (hit) {
        cue(StageCue.place);
        bump(s.dir * 5, 0);
      }
      side = null;
    }
  }

  /// 화면 바로 밖에서 날아오게 한다. 큰 판에서 그쪽이 쌓인 것에 막혔으면
  /// 반대쪽에서 오고, 둘 다 막혔으면 오지 않는다.
  SideBlock? _sideAt(int row, int dir) {
    final seen = camX / cell;
    for (final d in [dir, -dir]) {
      final x = d > 0
          ? max(-3.0, seen.floor() - 3.0)
          : min(dropCols + 0.0, seen.ceil() + viewCols + 0.0);
      final block = SideBlock(row, d, x);
      if (!big || _openWay(block)) return block;
    }
    return null;
  }

  /// 옆 블록이 주인공까지 막히지 않고 오는지.
  bool _openWay(SideBlock s) {
    for (
      var c = s.dir > 0 ? s.x.floor() : s.x.floor() - 1;
      (heroX.floor() - c) * s.dir > 0;
      c += s.dir
    ) {
      if (settled.contains((c, s.row))) return false;
    }
    return true;
  }

  /// 옆 블록의 줄: 가까운 곳에 피할 높이가 있을 때만 주인공 줄로 온다.
  int? _sideRow() {
    final here = heroX.floor().clamp(0, cols - 1);
    final row = heroY.round();
    if (row >= ledgeTop - 1) return null;
    var canDodge = false;
    for (var c = max(0, here - 3); c <= min(dropCols - 1, here + 3); c++) {
      if (heights[c] != row) canDodge = true;
    }
    return canDodge ? row : row + 1;
  }

  // ---- 입력: 화면 왼쪽·오른쪽을 누르고 있는 동안 움직인다 ----

  @override
  bool get manyFingers => true;

  @override
  void pointerDown(double px, double py) => _hold = px < worldW / 2 ? -1 : 1;

  @override
  void pointerMove(double px, double py, double dx, double dy) {
    if (_hold != 0) _hold = px < worldW / 2 ? -1 : 1;
  }

  @override
  void pointerUp(double px, double py) => _hold = 0;

  @override
  void pointerCancel() {
    _hold = 0;
    _held.clear();
  }

  /// 누르고 있는 방향 키(나중에 누른 것이 뒤).
  final List<int> _held = [];

  @override
  void keyDown(StageKey k) {
    final d = Dir.ofKey(k)?.dx ?? 0;
    if (d == 0) return;
    _held
      ..remove(d)
      ..add(d);
    _hold = d;
  }

  @override
  void keyUp(StageKey k) {
    if (_held.remove(Dir.ofKey(k)?.dx ?? 0)) _hold = _held.lastOrNull ?? 0;
  }
}
