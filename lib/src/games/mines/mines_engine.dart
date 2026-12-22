import 'dart:math';

import '../../core/difficulty.dart';

/// 난이도별 판 크기와 지뢰 수.
class MinesConfig {
  const MinesConfig(this.rows, this.cols, this.mines);

  final int rows;
  final int cols;
  final int mines;

  /// 쉬움 9×9/10, 보통 12×12/24, 어려움 14×14/36.
  static MinesConfig of(Difficulty d) => switch (d) {
    Difficulty.easy => const MinesConfig(9, 9, 10),
    Difficulty.normal => const MinesConfig(12, 12, 24),
    Difficulty.hard => const MinesConfig(14, 14, 36),
  };
}

/// 판의 상태.
enum MinesStatus { playing, won, lost }

/// 지뢰 찾기 규칙(화면과 분리된 순수 Dart).
///
/// 칸 번호 i = row * cols + col. 지뢰는 첫 열기 때 놓는다(그 칸과 둘레 8칸 제외).
class MinesEngine {
  /// 새 판. 지뢰는 아직 없다([started] false).
  MinesEngine(Difficulty difficulty, {required Random random})
    : this._(MinesConfig.of(difficulty), random);

  MinesEngine._(MinesConfig config, this._random)
    : rows = config.rows,
      cols = config.cols,
      mineCount = config.mines,
      _mines = List<bool>.filled(config.rows * config.cols, false),
      _state = List<int>.filled(config.rows * config.cols, _closed),
      _exploded = List<bool>.filled(config.rows * config.cols, false);

  static const int _closed = 0;
  static const int _open = 1;
  static const int _flag = 2;

  final Random _random;

  /// 행 수.
  final int rows;

  /// 열 수.
  final int cols;

  /// 지뢰 수.
  final int mineCount;

  final List<bool> _mines;
  final List<int> _state;
  final List<bool> _exploded;
  List<int>? _adjacent;

  bool _started = false;
  MinesStatus _status = MinesStatus.playing;
  bool _flagMode = false;
  int _openCount = 0;
  int _flagCount = 0;

  int get cellCount => rows * cols;

  /// 지뢰를 놓았는지(첫 열기 뒤 true).
  bool get started => _started;

  MinesStatus get status => _status;

  /// 판이 끝났는지(이김 또는 짐).
  bool get isOver => _status != MinesStatus.playing;

  bool _inRange(int i) => i >= 0 && i < cellCount;

  bool isOpen(int i) => _inRange(i) && _state[i] == _open;

  bool isFlagged(int i) => _inRange(i) && _state[i] == _flag;

  /// 지뢰인지. 지뢰를 놓기 전에는 늘 false. 화면은 끝난 판에서만 쓴다.
  bool isMine(int i) => _started && _inRange(i) && _mines[i];

  /// 졌을 때: 깃발인데 지뢰가 아닌 칸.
  bool isWrongFlag(int i) =>
      _status == MinesStatus.lost && isFlagged(i) && !_mines[i];

  /// 졌을 때: 이번에 밟은 지뢰(빨강).
  bool isExploded(int i) => _inRange(i) && _exploded[i];

  /// 둘레 8칸의 지뢰 수.
  int adjacent(int i) {
    if (!_started || !_inRange(i)) return 0;
    return (_adjacent ??= _countAll())[i];
  }

  int get flagCount => _flagCount;

  /// 남은 지뢰 = 지뢰 수 − 깃발 수(음수 가능).
  int get minesLeft => mineCount - _flagCount;

  /// 열린 칸 수.
  int get openedSafe => _openCount;

  bool get flagMode => _flagMode;

  void setFlagMode(bool on) => _flagMode = on;

  /// [i]의 둘레(판 안의 것만) 칸 번호.
  List<int> neighbors(int i) {
    final r = i ~/ cols, c = i % cols;
    return [
      for (var dr = -1; dr <= 1; dr++)
        for (var dc = -1; dc <= 1; dc++)
          if ((dr != 0 || dc != 0) &&
              r + dr >= 0 &&
              r + dr < rows &&
              c + dc >= 0 &&
              c + dc < cols)
            (r + dr) * cols + c + dc,
    ];
  }

  List<int> _countAll() => [
    for (var i = 0; i < cellCount; i++)
      neighbors(i).where((n) => _mines[n]).length,
  ];

  /// 첫 열기: [first]와 둘레를 뺀 칸에서 부분 Fisher–Yates로 지뢰를 고른다.
  void _place(int first) {
    final banned = {first, ...neighbors(first)};
    final pool = [
      for (var i = 0; i < cellCount; i++)
        if (!banned.contains(i)) i,
    ];
    for (var k = 0; k < mineCount; k++) {
      final j = k + _random.nextInt(pool.length - k);
      final t = pool[k];
      pool[k] = pool[j];
      pool[j] = t;
      _mines[pool[k]] = true;
    }
    _adjacent = null;
    _started = true;
  }

  /// 칸 열기. 바뀐 게 있으면 true.
  bool open(int i) {
    if (isOver || !_inRange(i) || _state[i] != _closed) return false;
    if (!_started) _place(i);
    if (_mines[i]) {
      _state[i] = _open;
      _exploded[i] = true;
      _status = MinesStatus.lost;
      return true;
    }
    _spread(i);
    _checkWin();
    return true;
  }

  /// 반복 BFS로 열기(재귀 없음). 깃발 칸은 열지 않는다.
  void _spread(int start) {
    final queue = <int>[start];
    final queued = List<bool>.filled(cellCount, false);
    queued[start] = true;
    for (var head = 0; head < queue.length; head++) {
      final i = queue[head];
      if (_state[i] != _closed) continue;
      _state[i] = _open;
      _openCount++;
      if (adjacent(i) != 0) continue;
      for (final n in neighbors(i)) {
        if (!queued[n] && _state[n] == _closed && !_mines[n]) {
          queued[n] = true;
          queue.add(n);
        }
      }
    }
  }

  /// 깃발 꽂기/뽑기. 닫힌 칸만.
  bool toggleFlag(int i) {
    if (isOver || !_inRange(i)) return false;
    switch (_state[i]) {
      case _closed:
        _state[i] = _flag;
        _flagCount++;
        return true;
      case _flag:
        _state[i] = _closed;
        _flagCount--;
        return true;
      default:
        return false;
    }
  }

  /// 코드: 열린 숫자 칸의 둘레 깃발 수가 숫자와 같으면 나머지 둘레를 연다.
  bool chord(int i) {
    if (isOver || !isOpen(i)) return false;
    final n = adjacent(i);
    if (n == 0) return false;
    final around = neighbors(i);
    if (around.where((a) => _state[a] == _flag).length != n) return false;
    final targets = [
      for (final a in around)
        if (_state[a] == _closed) a,
    ];
    if (targets.isEmpty) return false;
    var hit = false;
    for (final a in targets) {
      if (_mines[a]) {
        _state[a] = _open;
        _exploded[a] = true;
        hit = true;
      } else {
        _spread(a);
      }
    }
    if (hit) {
      _status = MinesStatus.lost;
    } else {
      _checkWin();
    }
    return true;
  }

  void _checkWin() {
    if (_status != MinesStatus.playing) return;
    if (_openCount != cellCount - mineCount) return;
    _status = MinesStatus.won;
    for (var i = 0; i < cellCount; i++) {
      if (_mines[i] && _state[i] != _flag) {
        _state[i] = _flag;
        _flagCount++;
      }
    }
    // 지뢰가 아닌 깃발은 이미 열린 칸이 될 수 없으므로 없다.
  }

  // ---- 저장 ----

  /// 저장 state.
  Map<String, Object?> toJson() => {
    'rows': rows,
    'cols': cols,
    'count': mineCount,
    'mines': [for (final m in _mines) m ? '1' : '0'].join(),
    'cells': [
      for (final s in _state)
        switch (s) {
          _open => 'o',
          _flag => 'f',
          _ => 'c',
        },
    ].join(),
    'flagMode': _flagMode,
  };

  /// 저장에서 되살린다. 형식이 틀리거나 끝난 판·시작 안 한 판이면 null.
  static MinesEngine? fromJson(
    Object? json, {
    required Difficulty difficulty,
    required Random random,
  }) {
    try {
      if (json is! Map) return null;
      final config = MinesConfig.of(difficulty);
      if (json['rows'] != config.rows ||
          json['cols'] != config.cols ||
          json['count'] != config.mines) {
        return null;
      }
      final mines = json['mines'];
      final cells = json['cells'];
      final n = config.rows * config.cols;
      if (mines is! String || cells is! String) return null;
      if (mines.length != n || cells.length != n) return null;
      final e = MinesEngine._(config, random);
      var mineTotal = 0;
      for (var i = 0; i < n; i++) {
        final m = mines[i];
        final c = cells[i];
        if (m != '0' && m != '1') return null;
        final isMine = m == '1';
        if (isMine) mineTotal++;
        e._mines[i] = isMine;
        switch (c) {
          case 'c':
            e._state[i] = _closed;
          case 'o':
            if (isMine) return null;
            e._state[i] = _open;
            e._openCount++;
          case 'f':
            e._state[i] = _flag;
            e._flagCount++;
          default:
            return null;
        }
      }
      if (mineTotal != config.mines) return null;
      if (e._openCount == 0) return null;
      if (e._openCount == n - config.mines) return null;
      e._started = true;
      final mode = json['flagMode'];
      e._flagMode = mode is bool && mode;
      return e;
    } on Object {
      return null;
    }
  }
}
