import 'dart:math';

import 'finale_stage.dart';

typedef Cell = (int, int);

/// 벽이 바뀌기 전 알림(2바퀴부터).
class WallShift {
  WallShift(this.open, this.close);

  /// 길이 될 벽, 벽이 될 길.
  final Cell open, close;
  double warn = 1.2;
}

/// 2. 스도쿠: 숫자가 벽인 큰 미로를 위에서 보며 빠져나간다.
/// 지나온 길은 어두운 숫자로 메워지며 뒤에서 쫓아온다.
class SudokuStage extends FinaleStage {
  SudokuStage({required super.lap, required this._random}) {
    // 여러 판을 만들어 문까지 가장 먼 미로를 고른다.
    Set<Cell> best = const {};
    var far = -1;
    // 큰 미로는 만드는 데 오래 걸려 덜 만든다.
    for (var i = 0; i < (big ? 3 : 8); i++) {
      _path.clear();
      _carve();
      final d = _distance(start)[door]!;
      if (d > far) {
        far = d;
        best = Set.of(_path);
      }
    }
    _path
      ..clear()
      ..addAll(best);
    trail.add(start);
    _follow(1);
  }

  /// 화면에 한 번에 들어오는 칸 수. 1~3바퀴는 이만한 판이다.
  static const viewCols = 21, viewRows = 33;

  /// 판이 화면보다 큰 바퀴인지(4바퀴부터).
  bool get big => lap >= 4;

  late final int cols = switch (lap) {
    4 => 29,
    5 => 35,
    _ => viewCols,
  };
  late final int rows = switch (lap) {
    4 => 45,
    5 => 53,
    _ => viewRows,
  };
  static const cell = 18.5;
  static const left = (worldW - viewCols * cell) / 2;
  static const top = 146.0;
  late final Cell start = (1, rows - 2);
  late final Cell door = (cols - 2, 1);

  final Random _random;
  final Set<Cell> _path = {};

  @override
  StageId get id => StageId.sudoku;

  /// 어둠으로 메워진 칸.
  final Set<Cell> dark = {};

  /// 걸은 순서.
  final List<Cell> trail = [];

  /// 어둠의 앞(걸은 순서의 자리, 소수).
  double front = -8;

  late Cell at = start;
  Dir? heading;

  /// 미리 민 방향(다음 갈림길에서 쓴다).
  Dir? queued;

  /// 다음 칸으로 간 정도(0~1).
  double between = 0;
  WallShift? shift;
  double _shiftIn = 7;
  int _digitSeed = 0;

  bool isWall(Cell c) => !_path.contains(c);

  /// 벽에 적힌 숫자(1~9). 스도쿠처럼 줄마다 밀려 간다.
  int digitAt(Cell c) => (c.$1 + c.$2 * 3 + c.$2 ~/ 3 + _digitSeed) % 9 + 1;

  bool canEnter(Cell c) => _path.contains(c) && !dark.contains(c);

  double get heroX =>
      left + (at.$1 + (heading?.dx ?? 0) * between + 0.5) * cell;
  double get heroY => top + (at.$2 + (heading?.dy ?? 0) * between + 0.5) * cell;

  /// 3·5바퀴는 둘레만 보인다(칸).
  double? get sight => switch (lap) {
    3 => 5.5,
    5 => 7,
    _ => null,
  };

  /// 주인공을 화면 가운데쯤에 두되, 판 밖은 보여 주지 않는다.
  void _follow(double dt) => follow(
    clampD(heroX - worldW / 2, 0, (cols - viewCols) * cell),
    clampD(heroY - 470, 0, (rows - viewRows) * cell),
    dt,
  );

  @override
  double get progress {
    final d = _distance(door)[at];
    return d == null ? 0 : clampD(1 - d / (big ? 240 : 120), 0, 1);
  }

  @override
  double get focusY => heroY - camY;

  @override
  (double, double)? get doorAt => big
      ? (left + (door.$1 + 0.5) * cell, top + (door.$2 + 0.5) * cell)
      : null;

  @override
  (double, double) get heroAt => (heroX, heroY);

  /// 벽이 바뀐 횟수(그림을 다시 만들 때).
  int wallRevision = 0;

  static Cell _to(Cell c, Dir d, [int n = 1]) =>
      (c.$1 + d.dx * n, c.$2 + d.dy * n);

  bool _inside(Cell c) =>
      c.$1 > 0 && c.$2 > 0 && c.$1 < cols - 1 && c.$2 < rows - 1;

  void _carve() {
    _digitSeed = _random.nextInt(9);
    final stack = [start];
    _path.add(start);
    while (stack.isNotEmpty) {
      final c = stack.last;
      final next = [
        for (final d in Dir.values)
          if (_inside(_to(c, d, 2)) && !_path.contains(_to(c, d, 2))) d,
      ];
      if (next.isEmpty) {
        stack.removeLast();
        continue;
      }
      final d = next[_random.nextInt(next.length)];
      _path
        ..add(_to(c, d))
        ..add(_to(c, d, 2));
      stack.add(_to(c, d, 2));
    }
    // 막다른 길의 일부를 뚫어 돌아 나갈 길을 만든다.
    for (var y = 1; y < rows; y += 2) {
      for (var x = 1; x < cols; x += 2) {
        final c = (x, y);
        if (c == start || c == door || exits(c).length != 1) continue;
        if (_random.nextDouble() > 0.4) continue;
        final walls = [
          for (final d in Dir.values)
            if (_inside(_to(c, d, 2)) && !_path.contains(_to(c, d))) d,
        ];
        if (walls.isEmpty) continue;
        _path.add(_to(c, walls[_random.nextInt(walls.length)]));
      }
    }
  }

  List<Dir> exits(Cell c) => [
    for (final d in Dir.values)
      if (canEnter(_to(c, d))) d,
  ];

  /// [from]에서 어둠을 피해 갈 수 있는 칸까지의 거리.
  Map<Cell, int> _distance(Cell from) {
    final dist = {from: 0};
    final queue = [from];
    for (var i = 0; i < queue.length; i++) {
      final c = queue[i];
      for (final d in Dir.values) {
        final n = _to(c, d);
        if (!canEnter(n) || dist.containsKey(n)) continue;
        dist[n] = dist[c]! + 1;
        queue.add(n);
      }
    }
    return dist;
  }

  /// 문까지 가장 짧은 길의 다음 방향(테스트 봇·도움에 쓴다). 막혔으면 null.
  Dir? hintFrom(Cell c) {
    final dist = _distance(door);
    Dir? best;
    var bestD = dist[c] ?? 1 << 30;
    for (final d in exits(c)) {
      final v = dist[_to(c, d)];
      if (v != null && v < bestD) {
        bestD = v;
        best = d;
      }
    }
    return best;
  }

  static const _runSpeed = 12.0;
  double get _darkSpeed => switch (lap) {
    1 => 2.6,
    2 => 2.5,
    3 => 1.9,
    4 => 2.6,
    _ => 2.1,
  };

  bool _cutOff = false;

  @override
  void step(double dt) {
    _run(dt);
    if (big) _follow(dt);
    if (!isPlaying) return;
    if (!inGrace) _chase(dt);
    if (lap >= 2 && isPlaying) _shiftWalls(dt);
  }

  void _run(double dt) {
    var d = heading;
    if (d == null) {
      final q = queued;
      if (q == null || !canEnter(_to(at, q))) return;
      d = heading = q;
      queued = null;
      between = 0;
    } else if (queued == d.back) {
      // 달리다가 되돌아 밀면 바로 돌아선다.
      final next = _to(at, d);
      trail.add(next);
      at = next;
      between = 1 - between;
      heading = d = d.back;
      queued = null;
    }
    between += _runSpeed * dt;
    if (between < 1) return;
    at = _to(at, d);
    trail.add(at);
    between -= 1;
    if (at == door) {
      between = 0;
      heading = null;
      clear();
      return;
    }
    _turn(d);
  }

  /// 칸에 닿았을 때: 미리 민 방향 → 굽은 길 따라가기 → 갈림길이면 멈춤.
  void _turn(Dir d) {
    final q = queued;
    if (q != null && canEnter(_to(at, q))) {
      heading = q;
      queued = null;
      return;
    }
    final ways = exits(at)..remove(d.back);
    if (ways.length == 1) {
      heading = ways.single;
      return;
    }
    heading = null;
    between = 0;
    queued = null;
    bump(d.dx * 2.5, d.dy * 2.5);
    if (ways.length > 1) cue(StageCue.tap);
  }

  void _chase(double dt) {
    // 너무 멀어지지 않게 따라붙고, 길이 끊겼으면 빠르게 온다.
    final gap = trail.length - 1 - front;
    final speed = _darkSpeed * (_cutOff ? 5 : (gap > 45 ? 1.8 : 1));
    final before = front.floor();
    front += speed * dt;
    // 이미 어두운 칸은 바로 지나간다.
    while (front.floor() + 1 < trail.length - 1 &&
        front.floor() >= 0 &&
        dark.contains(trail[front.floor() + 1])) {
      front += 1;
    }
    for (var i = max(0, before); i <= front.floor(); i++) {
      if (i >= trail.length - 1 || (trail[i] == at && i > 0)) {
        front = min(front, trail.length - 1.0);
        fail();
        return;
      }
      if (dark.add(trail[i])) {
        _cutOff = !_distance(at).containsKey(door);
        if (gap < 6) cue(StageCue.danger);
      }
    }
  }

  void _shiftWalls(double dt) {
    final s = shift;
    if (s == null) {
      _shiftIn -= dt;
      if (_shiftIn > 0) return;
      _shiftIn = 3.2;
      shift = _pickShift();
      return;
    }
    s.warn -= dt;
    if (s.warn > 0) return;
    shift = null;
    if (!_safeShift(s)) return;
    wallRevision++;
    _path
      ..add(s.open)
      ..remove(s.close);
    bump(0, 2);
    cue(StageCue.place);
  }

  bool _isLink(Cell c) => _inside(c) && (c.$1 + c.$2).isOdd;

  WallShift? _pickShift() {
    for (var i = 0; i < 24; i++) {
      final a = (1 + _random.nextInt(cols - 2), 1 + _random.nextInt(rows - 2));
      final b = (1 + _random.nextInt(cols - 2), 1 + _random.nextInt(rows - 2));
      if (!_isLink(a) || !_isLink(b) || !isWall(a) || isWall(b)) continue;
      final s = WallShift(a, b);
      if (_safeShift(s)) return s;
    }
    return null;
  }

  /// 주인공 가까이나 지나온 길은 바꾸지 않고, 문까지 길이 늘 남게.
  bool _safeShift(WallShift s) {
    if ((s.close.$1 - at.$1).abs() + (s.close.$2 - at.$2).abs() < 4) {
      return false;
    }
    if (trail.contains(s.close) || dark.contains(s.close)) return false;
    _path
      ..add(s.open)
      ..remove(s.close);
    final ok = _distance(at).containsKey(door);
    _path
      ..remove(s.open)
      ..add(s.close);
    return ok;
  }

  @override
  void swipe(Dir d) => queued = d;

  @override
  void keyDown(StageKey k) {
    final d = Dir.ofKey(k);
    if (d != null) queued = d;
  }
}
