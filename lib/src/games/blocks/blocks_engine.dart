/// 블록 내리기 규칙(순수 Dart, 화면과 무관).
///
/// 시간은 밖에서 [BlocksEngine.tick]으로 넣어 준다(화면의 Ticker).
/// 무작위는 [Random]을 받아 테스트에서 같은 순서를 다시 만들 수 있다.
library;

import 'dart:math';

import 'blocks_pieces.dart';

/// 점수·줄의 최댓값(2³¹-1).
const int maxBlocksValue = 0x7FFFFFFF;

/// 바닥에 닿은 뒤 놓이기까지(ms).
const int lockDelayMs = 400;

/// 놓임 지연을 다시 시작할 수 있는 최대 횟수(같은 높이에서).
const int maxLockResets = 15;

/// 한 번의 [BlocksEngine.tick]에 넣을 수 있는 가장 긴 시간(ms).
const int maxTickMs = 250;

/// 한 번에 지운 줄 수(0~4)별 점수(× 단계).
const List<int> lineScores = [0, 100, 300, 500, 800];

class BlocksEngine {
  /// 새 판. 지금 조각과 다음 2개를 가방에서 꺼낸다.
  BlocksEngine({required Random random})
    : _bag = PieceBag(random),
      _grid = List<bool>.filled(cols * rows, false) {
    _kind = _take();
    _next = [_take(), _take()];
    _placeNew(_kind);
  }

  BlocksEngine._restored({
    required Random random,
    required this._grid,
    required this._kind,
    required this._rotation,
    required this._x,
    required int y,
    required this._next,
    required List<PieceKind> bag,
    required this._score,
    required this._lines,
  }) : _bag = PieceBag(random, bag),
       _y = y,
       _lowestY = y;

  static const cols = boardCols, rows = boardRows;

  final PieceBag _bag;
  final List<bool> _grid;
  late List<PieceKind> _next;

  late PieceKind _kind;
  int _rotation = 0;
  int _x = 0;
  int _y = 0;

  int _score = 0;
  int _lines = 0;
  bool _isOver = false;

  int _fallAcc = 0;
  int _lockAcc = 0;
  int _resets = 0;

  /// 이 조각이 지금까지 닿은 가장 낮은 y(놓임 지연 횟수 초기화용).
  int _lowestY = 0;

  int _revision = 0;
  int _statsRevision = 0;
  int _lockCount = 0;
  int _lastCleared = 0;
  List<(int, int)> _lastPiece = const [];
  List<int> _lastRows = const [];

  // ---- 읽기 ----

  /// 쌓인 칸인지. 판 밖이면 false.
  bool isFilled(int x, int y) {
    if (x < 0 || x >= cols || y < 0 || y >= rows) return false;
    return _grid[y * cols + x];
  }

  PieceKind get kind => _kind;
  int get rotation => _rotation;
  int get x => _x;
  int get y => _y;

  /// 지금 조각의 판 좌표.
  Iterable<(int, int)> get pieceCells => _cellsAt(_kind, _rotation, _x, _y);

  /// 다음 조각 2개.
  List<PieceKind> get next => List.unmodifiable(_next);

  int get score => _score;
  int get lines => _lines;

  /// 단계 = 1 + 지운 줄 ÷ 10(최대 99).
  int get level => min(99, 1 + _lines ~/ 10);

  /// 한 칸 떨어지는 간격(ms).
  int get fallIntervalMs => max(100, 800 - (level - 1) * 70);

  bool get isOver => _isOver;

  /// 판·조각 그림이 바뀔 때마다 커진다.
  int get revision => _revision;

  /// 점수·줄·단계·다음이 바뀔 때마다 커진다.
  int get statsRevision => _statsRevision;

  /// 조각이 놓인 횟수.
  int get lockCount => _lockCount;

  /// 마지막으로 놓일 때 지운 줄 수(0~4).
  int get lastCleared => _lastCleared;

  /// 마지막으로 놓인 조각의 칸(줄을 지우기 전 자리, 그림용).
  List<(int, int)> get lastPiece => _lastPiece;

  /// 그때 꽉 차서 지워진 줄(지우기 전 번호, 아래부터, 그림용).
  List<int> get lastRows => _lastRows;

  /// 지금 조각이 바닥(한 칸 아래가 막힘)에 있는지.
  bool get isGrounded => !_fits(_kind, _rotation, _x, _y + 1);

  // ---- 입력 ----

  bool moveLeft() => _shift(-1);
  bool moveRight() => _shift(1);

  /// 한 칸 아래. 성공하면 점수 +1. 바닥이면 false(놓지 않는다).
  bool softDrop() {
    if (_isOver || !_fits(_kind, _rotation, _x, _y + 1)) return false;
    _y += 1;
    _fallAcc = 0;
    _afterDown();
    _addScore(1);
    _revision++;
    _statsRevision++;
    return true;
  }

  /// 바닥까지 내리고 바로 놓는다. 내린 칸 수를 돌려준다(점수 +2×칸).
  int hardDrop() {
    if (_isOver) return 0;
    var n = 0;
    while (_fits(_kind, _rotation, _x, _y + 1)) {
      _y += 1;
      n++;
    }
    _addScore(2 * n);
    _lock();
    return n;
  }

  /// 시계 방향으로 돌린다(벽 차기 포함). 돌렸으면 true.
  bool rotate() {
    if (_isOver || isSymmetric(_kind)) return false;
    final wasGrounded = isGrounded;
    final r = (_rotation + 1) & 3;
    for (final (dx, dy) in wallKicks) {
      final up = dy < 0;
      // 위로 차기는 횟수를 다 쓰면 막는다(무한히 오르기 방지).
      if (up && _resets >= maxLockResets) continue;
      if (_fits(_kind, r, _x + dx, _y + dy)) {
        _rotation = r;
        _x += dx;
        _y += dy;
        _afterMove(wasGrounded || up);
        // 아래로 차기는 한 칸 내려간 것과 같다(더 낮은 줄이면 놓임 지연 횟수 초기화).
        if (dy > 0) _afterDown();
        return true;
      }
    }
    return false;
  }

  /// 시간이 [dtMs]만큼 흐름(0~250으로 자른다).
  void tick(int dtMs) {
    if (_isOver) return;
    final dt = dtMs.clamp(0, maxTickMs);
    if (!isGrounded) {
      // 공중: 놓임 지연은 (횟수가 남았으면) 처음부터.
      if (_resets < maxLockResets) _lockAcc = 0;
      _fallAcc += dt;
      final interval = fallIntervalMs;
      while (_fallAcc >= interval) {
        _fallAcc -= interval;
        _y += 1;
        _afterDown();
        _revision++;
        if (isGrounded) {
          _fallAcc = 0;
          break;
        }
      }
      return;
    }
    _lockAcc += dt;
    if (_lockAcc >= lockDelayMs) _lock();
  }

  // ---- 안쪽 ----

  bool _shift(int dx) {
    if (_isOver) return false;
    if (!_fits(_kind, _rotation, _x + dx, _y)) return false;
    final wasGrounded = isGrounded;
    _x += dx;
    _afterMove(wasGrounded);
    return true;
  }

  /// 옆 이동·돌리기에 성공한 뒤: 바닥에 있었으면 놓임 지연을 다시 시작한다.
  void _afterMove(bool counts) {
    if (counts && _resets < maxLockResets) {
      _lockAcc = 0;
      _resets++;
    }
    _revision++;
  }

  /// 한 칸 내려간 뒤: 더 낮은 줄이면 놓임 지연 횟수를 초기화한다.
  void _afterDown() {
    if (_y > _lowestY) {
      _lowestY = _y;
      _resets = 0;
      _lockAcc = 0;
    }
  }

  void _lock() {
    final level0 = level;
    _lastPiece = pieceCells.toList();
    for (final (cx, cy) in _lastPiece) {
      _grid[cy * cols + cx] = true;
    }
    final cleared = _clearLines();
    _addScore(lineScores[cleared] * level0);
    _lines = min(maxBlocksValue, _lines + cleared);
    _lastCleared = cleared;
    _lockCount++;
    final kind = _next[0];
    _next = [_next[1], _take()];
    _placeNew(kind);
    _revision++;
    _statsRevision++;
  }

  /// 꽉 찬 줄을 지우고 위 줄을 내린다. 지운 줄 수.
  int _clearLines() {
    var write = rows - 1;
    var cleared = 0;
    _lastRows = [];
    for (var read = rows - 1; read >= 0; read--) {
      var full = true;
      for (var c = 0; c < cols; c++) {
        if (!_grid[read * cols + c]) {
          full = false;
          break;
        }
      }
      if (full) {
        cleared++;
        _lastRows.add(read);
        continue;
      }
      if (write != read) {
        for (var c = 0; c < cols; c++) {
          _grid[write * cols + c] = _grid[read * cols + c];
        }
      }
      write--;
    }
    for (var r = write; r >= 0; r--) {
      for (var c = 0; c < cols; c++) {
        _grid[r * cols + c] = false;
      }
    }
    return cleared;
  }

  void _placeNew(PieceKind kind) {
    final (sx, sy) = spawnOf(kind);
    _kind = kind;
    _rotation = 0;
    _x = sx;
    _y = sy;
    _lowestY = sy;
    _fallAcc = 0;
    _lockAcc = 0;
    _resets = 0;
    if (!_fits(kind, 0, sx, sy)) _isOver = true;
  }

  PieceKind _take() => _bag.take();

  void _addScore(int v) => _score = min(maxBlocksValue, _score + v);

  bool _fits(PieceKind k, int r, int px, int py) {
    for (final (cx, cy) in _cellsAt(k, r, px, py)) {
      if (cx < 0 || cx >= cols || cy < 0 || cy >= rows) return false;
      if (_grid[cy * cols + cx]) return false;
    }
    return true;
  }

  static Iterable<(int, int)> _cellsAt(PieceKind k, int r, int px, int py) =>
      pieceCellsOf(k, r).map((c) => (px + c.$1, py + c.$2));

  // ---- 저장 ----

  Map<String, Object?> toJson() => {
    'grid': [for (final f in _grid) f ? '1' : '0'].join(),
    'piece': {'k': _kind.name, 'r': _rotation, 'x': _x, 'y': _y},
    'next': [for (final k in _next) k.name],
    'bag': [for (final k in _bag.remaining) k.name],
    'score': _score,
    'lines': _lines,
  };

  /// 저장에서 되살린다. 형식이 틀리거나 말이 안 되는 상태면 null.
  static BlocksEngine? fromJson(Object? json, {required Random random}) {
    try {
      if (json is! Map) return null;
      final gridRaw = json['grid'];
      if (gridRaw is! String || gridRaw.length != cols * rows) return null;
      final grid = <bool>[];
      for (final ch in gridRaw.split('')) {
        if (ch == '1') {
          grid.add(true);
        } else if (ch == '0') {
          grid.add(false);
        } else {
          return null;
        }
      }
      for (var r = 0; r < rows; r++) {
        if (grid.sublist(r * cols, r * cols + cols).every((f) => f)) {
          return null;
        }
      }

      final piece = json['piece'];
      if (piece is! Map) return null;
      final kind = _kindOf(piece['k']);
      final rot = piece['r'];
      final px = piece['x'];
      final py = piece['y'];
      if (kind == null || rot is! int || px is! int || py is! int) return null;
      if (rot < 0 || rot > 3) return null;

      final nextRaw = json['next'];
      if (nextRaw is! List || nextRaw.length != 2) return null;
      final next = <PieceKind>[];
      for (final n in nextRaw) {
        final k = _kindOf(n);
        if (k == null) return null;
        next.add(k);
      }

      final bagRaw = json['bag'];
      if (bagRaw is! List || bagRaw.length > PieceKind.values.length - 1) {
        return null;
      }
      final bag = <PieceKind>[];
      for (final b in bagRaw) {
        final k = _kindOf(b);
        if (k == null || bag.contains(k)) return null;
        bag.add(k);
      }

      final score = json['score'];
      final lines = json['lines'];
      if (score is! int || lines is! int) return null;
      if (score < 0 || score > maxBlocksValue) return null;
      if (lines < 0 || lines > maxBlocksValue) return null;

      final engine = BlocksEngine._restored(
        random: random,
        grid: grid,
        kind: kind,
        rotation: rot,
        x: px,
        y: py,
        next: next,
        bag: bag,
        score: score,
        lines: lines,
      );
      if (!engine._fits(kind, rot, px, py)) return null;
      return engine;
    } on Object {
      return null;
    }
  }

  static PieceKind? _kindOf(Object? name) {
    if (name is! String) return null;
    for (final k in PieceKind.values) {
      if (k.name == name) return k;
    }
    return null;
  }
}
