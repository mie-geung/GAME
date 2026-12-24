import 'dart:math';

import 'finale_stage.dart';

/// 지뢰가 옆 칸으로 걸어가는 중(3바퀴부터).
class WalkingMine {
  WalkingMine(this.row, this.from, this.to);
  final int row, from, to;
  double t = 0;
}

/// 3. 지뢰 찾기: 주인공 바로 뒤에서 보며 탐지기를 들고, 뒤에서 터져 오는 폭발에 쫓기며 걷는다.
class MinesStage extends FinaleStage {
  MinesStage({required super.lap, required this._random}) {
    _lay();
  }

  /// 가로 칸 수. 4바퀴부터 판이 넓어진다.
  late final int lanes = lap >= 4 ? 7 : 5;

  /// 출발하는 가운데 칸. 문도 이 칸 끝에 있다.
  late final int middle = lanes ~/ 2;
  final Random _random;

  @override
  StageId get id => StageId.mines;

  /// 문까지 줄 수.
  late final int rows = switch (lap) {
    1 => 12,
    2 => 18,
    3 => 24,
    4 => 28,
    _ => 32,
  };

  /// 줄마다 지뢰가 있는 칸.
  late final List<List<bool>> mines;

  /// 확인한 칸.
  final Set<(int, int)> scanned = {};

  /// 5바퀴: 확인한 칸을 잊기까지 남은 시간.
  final Map<(int, int), double> _memory = {};
  static const memorySeconds = 2.5;

  /// 그 칸을 얼마나 또렷이 기억하는지(1 → 0). 5바퀴가 아니면 늘 1.
  double memoryOf(int r, int l) =>
      lap < 5 ? 1 : clampD((_memory[(r, l)] ?? 0) / memorySeconds, 0, 1);

  /// 지금 서 있는 칸. row -1이 출발선.
  int row = -1;
  late int lane = middle;

  /// 화면이 따라가는 자리(부드럽게).
  double viewRow = -1;
  late double viewLane = middle.toDouble();

  /// 탐지기의 가로 자리(칸).
  late double detector = middle.toDouble();
  double _dwell = 0;

  /// 폭발이 온 줄.
  double blast = -5;
  double _beepIn = 0;
  WalkingMine? walking;
  double _walkIn = 6;

  /// 안개(2바퀴부터): 몇 줄 앞까지 보이는지.
  double? get sight => lap >= 2 ? 3.2 : null;

  /// 걷는 중인지.
  bool get stepping => (viewRow - row).abs() > 0.08;

  @override
  double get progress => clampD((row + 1) / (rows + 1), 0, 1);

  @override
  double get focusY => 600;

  int get detectorLane => detector.round().clamp(0, lanes - 1);

  /// 한 번에 갈 수 있는 칸인지(바로 앞 줄의 세 칸).
  bool canStep(int l) => l >= 0 && l < lanes && (l - lane).abs() <= 1;

  bool isMine(int r, int l) =>
      r >= 0 && r < rows && l >= 0 && l < lanes && mines[r][l];

  /// 밟으면 터지는지. 걷고 있는 지뢰는 다 옮겨 갈 때까지 터지지 않는다.
  bool isDeadly(int r, int l) => isMine(r, l) && walking?.row != r;

  /// 둘레 여덟 칸의 지뢰 수.
  int around(int r, int l) {
    var n = 0;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dl = -1; dl <= 1; dl++) {
        if ((dr != 0 || dl != 0) && isMine(r + dr, l + dl)) n++;
      }
    }
    return n;
  }

  /// 탐지기 신호(0~5). 5면 바로 아래가 지뢰.
  int get signal {
    final r = row + 1;
    if (r >= rows) return 0;
    var best = 9.0;
    for (var l = 0; l < lanes; l++) {
      if (isMine(r, l)) best = min(best, (detector - l).abs());
    }
    if (best < 0.4) return 5;
    return max(0, (4.2 - best * 1.6).floor());
  }

  void _lay() {
    mines = List.generate(
      rows,
      (_) => List.generate(lanes, (_) => _random.nextDouble() < 0.46),
    );
    // 안전한 길 하나를 먼저 남긴다.
    var l = middle;
    for (var r = 0; r < rows; r++) {
      l = (l + _random.nextInt(3) - 1).clamp(0, lanes - 1);
      mines[r][l] = false;
    }
    _pruneDeadEnds();
    // 첫 줄은 연습: 지뢰 하나만.
    if (rows > 1 && mines[0].every((m) => !m)) mines[0][lanes - 1] = true;
  }

  /// 안전한 칸에서는 늘 다음 안전한 칸으로 갈 수 있게, 막다른 칸은 지뢰로 바꾼다.
  void _pruneDeadEnds() {
    for (var r = rows - 2; r >= 0; r--) {
      for (var l = 0; l < lanes; l++) {
        if (!mines[r][l] && !_hasNext(r, l)) mines[r][l] = true;
      }
    }
  }

  bool _hasNext(int r, int l) {
    if (r + 1 >= rows) return true;
    for (var d = -1; d <= 1; d++) {
      final n = l + d;
      if (n >= 0 && n < lanes && !mines[r + 1][n]) return true;
    }
    return false;
  }

  @override
  void step(double dt) {
    viewRow = approach(viewRow, row.toDouble(), 5.2 * dt);
    viewLane = approach(viewLane, lane.toDouble(), 5.2 * dt);
    if (_walking && !stepping) {
      // 발이 땅에 닿는 순간.
      _walking = false;
      bump(0, 5);
      final next = _next;
      _next = null;
      if (next != null) walkTo(next);
    }
    if (!inGrace) {
      blast += (0.36 + lap * 0.03) * dt;
      // 너무 멀리 떨어지면 조금 빨라진다.
      if (row - blast > 6) blast += 0.3 * dt;
      if (blast >= row - 0.4 && fail()) return;
    }
    if (lap >= 5) _forget(dt);
    _scan(dt);
    if (lap >= 3) _walk(dt);
    if (row >= rows && !stepping) clear();
  }

  void _forget(double dt) {
    _memory.updateAll((_, left) => left - dt);
    _memory.removeWhere((c, left) {
      if (left > 0) return false;
      scanned.remove(c);
      return true;
    });
  }

  void _scan(double dt) {
    final r = row + 1;
    if (r >= rows || stepping) return;
    final l = detectorLane;
    _beepIn -= dt;
    if (signal >= 4 && _beepIn <= 0) {
      _beepIn = signal == 5 ? 0.16 : 0.4;
      cue(StageCue.tap);
    }
    if ((detector - l).abs() > 0.42 || scanned.contains((r, l))) {
      // 훑고 있는 동안에는 잊지 않는다.
      if ((detector - l).abs() <= 0.42) _memory[(r, l)] = memorySeconds;
      _dwell = 0;
      return;
    }
    _dwell += dt;
    if (_dwell < 0.12) return;
    _dwell = 0;
    scanned.add((r, l));
    _memory[(r, l)] = memorySeconds;
    if (isMine(r, l)) cue(StageCue.danger);
  }

  void _walk(double dt) {
    final w = walking;
    if (w != null) {
      w.t += dt / 0.9;
      if (w.t < 1) return;
      walking = null;
      return;
    }
    _walkIn -= dt;
    if (_walkIn > 0) return;
    _walkIn = 2.6;
    final r = row + 1 + _random.nextInt(3);
    if (r < 1 || r >= rows) return;
    final l = _random.nextInt(lanes);
    final to = l + (_random.nextBool() ? 1 : -1);
    if (!isMine(r, l) || to < 0 || to >= lanes || isMine(r, to)) return;
    mines[r][l] = false;
    mines[r][to] = true;
    // 어느 안전한 칸에서도 길이 막히지 않을 때만 움직인다.
    var ok = _hasNext(r, l);
    for (var k = 0; k < lanes && ok; k++) {
      if (r > 0 && !mines[r - 1][k] && !_hasNext(r - 1, k)) ok = false;
    }
    if (r == row + 1 && !_hasNext(row, lane)) ok = false;
    if (!ok) {
      mines[r][l] = true;
      mines[r][to] = false;
      return;
    }
    scanned
      ..remove((r, l))
      ..remove((r, to));
    walking = WalkingMine(r, l, to);
    cue(StageCue.place);
  }

  /// [l] 칸으로 한 걸음.
  void walkTo(int l) {
    if (!isPlaying || !canStep(l)) return;
    if (stepping) {
      // 걸음이 끝나 갈 때 누른 것은 버리지 않고 이어서 걷는다.
      if (row - viewRow < 0.6) _next = l;
      return;
    }
    _next = null;
    _walking = true;
    final r = row + 1;
    row = r;
    lane = l;
    detector = l.toDouble();
    _dwell = 0;
    cue(StageCue.tap);
    if (!isDeadly(r, l)) return;
    if (!fail()) {
      // 연습 시간: 한 걸음 물러나고 그 칸을 알려 준다.
      scanned.add((r, l));
      _memory[(r, l)] = memorySeconds;
      row = r - 1;
      lane = _before;
      viewRow = row + 0.5;
      cue(StageCue.danger);
      return;
    }
  }

  /// 걷는 동안 미리 누른 칸.
  int? _next;
  bool _walking = false;

  @override
  void pointerCancel() => _next = null;

  int get _before => viewLane.round().clamp(0, lanes - 1);

  // ---- 화면 자리 ----

  static const horizon = 292.0;

  /// 탐지기 끝이 닿는 거리(바로 앞 줄의 안쪽).
  static const detectorDepth = 3.6;

  /// 줄 [r] 앞쪽 끝까지의 거리.
  double depthOf(double r) => 2.9 + (r - viewRow - 1);
  double screenY(double z) => horizon + 900 / z;
  double screenX(double l, double z) => worldW / 2 + (l - viewLane) * 300 / z;

  double _laneAt(double x, [double z = detectorDepth]) =>
      clampD(viewLane + (x - worldW / 2) * z / 300, 0, lanes - 1.0);

  @override
  void pointerDown(double px, double py) => detector = _laneAt(px);

  @override
  void pointerMove(double px, double py, double dx, double dy) =>
      detector = _laneAt(px);

  @override
  void tap(double px, double py) {
    // 누른 높이로 거리를 알아내, 그려진 칸과 밟는 칸이 같게 한다.
    final z = py > horizon + 1 ? clampD(900 / (py - horizon), 2.9, 3.9) : 3.9;
    final l = _laneAt(px, z).round();
    // 한 칸 밖을 눌러도 가장 가까운 칸으로 걷지는 않는다(잘못 밟지 않게).
    if (canStep(l)) walkTo(l);
  }

  @override
  void keyDown(StageKey k) {
    switch (k) {
      case StageKey.left:
        detector = max(0, detectorLane - 1).toDouble();
      case StageKey.right:
        detector = min(lanes - 1, detectorLane + 1).toDouble();
      case StageKey.up || StageKey.action:
        walkTo(detectorLane);
      case StageKey.down:
        break;
    }
  }
}
