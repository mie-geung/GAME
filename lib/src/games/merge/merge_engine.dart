import 'dart:math';

/// 미는 방향.
enum MergeDirection { left, right, up, down }

/// 판 위 타일 하나. [id]는 화면 애니메이션용이고 저장하지 않는다.
class MergeTile {
  const MergeTile(this.id, this.value);
  final int id;
  final int value;
}

/// 한 수의 결과(화면 애니메이션·피드백용).
class MergeMove {
  const MergeMove({
    required this.slides,
    required this.merged,
    required this.spawned,
    required this.gained,
    required this.reachedTarget,
    required this.isOver,
  });

  /// 움직인(또는 제자리인) 모든 옛 타일.
  final List<({int id, int from, int to})> slides;

  /// 새로 생긴 합친 타일.
  final List<({int id, int at, int value})> merged;

  /// 새로 나온 타일.
  final ({int id, int at, int value})? spawned;

  /// 이번 수로 얻은 점수.
  final int gained;

  /// 이번 수에 처음 목표 숫자에 닿았는지.
  final bool reachedTarget;

  /// 이번 수 뒤에 판이 끝났는지.
  final bool isOver;
}

/// 숫자 합치기 규칙(화면과 분리된 순수 Dart). 4×4 판, 칸 번호 i = row * 4 + col.
class MergeEngine {
  /// 새 판: 타일 2개를 놓고 시작한다.
  MergeEngine({required this._random}) {
    _spawn();
    _spawn();
  }

  MergeEngine._empty(this._random);

  static const int size = 4;
  static const int cells = size * size;

  /// 목표 숫자.
  static const int target = 2048;

  /// 4×4 판에서 나올 수 있는 가장 큰 수(2^17).
  static const int maxValue = 131072;

  /// 점수 상한(2^31 − 1).
  static const int maxScore = 2147483647;

  final Random _random;
  final List<MergeTile?> _grid = List<MergeTile?>.filled(cells, null);
  int _nextId = 1;
  int _score = 0;
  bool _target = false;
  bool _over = false;

  /// 되돌리기 상태(이 수 전의 판·점수·목표).
  ({List<int> grid, int score, bool target})? _prev;

  MergeTile? tileAt(int i) => _grid[i];

  /// 칸의 값(빈칸 0).
  int valueAt(int i) => _grid[i]?.value ?? 0;

  int get score => _score;

  /// 판에서 가장 큰 값.
  int get maxTile => _grid.fold(0, (m, t) => max(m, t?.value ?? 0));

  bool get targetReached => _target;

  bool get isOver => _over;

  bool get canUndo => _prev != null && !_over;

  List<int> get _values => [for (final t in _grid) t?.value ?? 0];

  ({int id, int at, int value})? _spawn() {
    final empties = [
      for (var i = 0; i < cells; i++)
        if (_grid[i] == null) i,
    ];
    if (empties.isEmpty) return null;
    final at = empties[_random.nextInt(empties.length)];
    final value = _random.nextInt(10) == 0 ? 4 : 2;
    final id = _nextId++;
    _grid[at] = MergeTile(id, value);
    return (id: id, at: at, value: value);
  }

  /// 미는 방향으로 읽는 줄 4개(각 줄은 칸 번호 4개, 미는 쪽 끝부터).
  static List<List<int>> lines(MergeDirection d) => [
    for (var k = 0; k < size; k++)
      [
        for (var j = 0; j < size; j++)
          switch (d) {
            MergeDirection.left => k * size + j,
            MergeDirection.right => k * size + (size - 1 - j),
            MergeDirection.up => j * size + k,
            MergeDirection.down => (size - 1 - j) * size + k,
          },
      ],
  ];

  /// 한 수 두기. 아무것도 안 움직이면 null(새 타일·되돌리기 그대로).
  MergeMove? move(MergeDirection d) {
    if (_over) return null;
    final before = _values;
    final next = List<MergeTile?>.filled(cells, null);
    final slides = <({int id, int from, int to})>[];
    final merged = <({int id, int at, int value})>[];
    var gained = 0;
    var moved = false;
    for (final line in lines(d)) {
      var place = -1; // 이 줄에서 마지막으로 놓은 자리(줄 안 번호)
      var lastMerged = false;
      for (var j = 0; j < size; j++) {
        final tile = _grid[line[j]];
        if (tile == null) continue;
        final prev = place >= 0 ? next[line[place]] : null;
        if (prev != null && !lastMerged && prev.value == tile.value) {
          // 앞 타일과 합친다.
          final at = line[place];
          final value = min(tile.value * 2, maxValue);
          final id = _nextId++;
          slides.add((id: tile.id, from: line[j], to: at));
          next[at] = MergeTile(id, value);
          merged.add((id: id, at: at, value: value));
          gained += value;
          lastMerged = true;
          moved = true;
        } else {
          place++;
          final at = line[place];
          next[at] = tile;
          slides.add((id: tile.id, from: line[j], to: at));
          lastMerged = false;
          if (at != line[j]) moved = true;
        }
      }
    }
    if (!moved) return null;
    _prev = (grid: before, score: _score, target: _target);
    for (var i = 0; i < cells; i++) {
      _grid[i] = next[i];
    }
    _score = min(maxScore, _score + gained);
    var reached = false;
    if (!_target && merged.any((m) => m.value >= target)) {
      _target = true;
      reached = true;
    }
    final spawned = _spawn();
    _over = !_canMove();
    return MergeMove(
      slides: slides,
      merged: merged,
      spawned: spawned,
      gained: gained,
      reachedTarget: reached,
      isOver: _over,
    );
  }

  /// 둘 수 있는 수가 있는지(빈칸 또는 붙은 같은 값).
  bool _canMove() => canMoveGrid(_values);

  /// 값 16개 판에서 움직일 수 있는지.
  static bool canMoveGrid(List<int> g) {
    for (var i = 0; i < cells; i++) {
      if (g[i] == 0) return true;
      final r = i ~/ size, c = i % size;
      if (c + 1 < size && g[i] == g[i + 1]) return true;
      if (r + 1 < size && g[i] == g[i + size]) return true;
    }
    return false;
  }

  /// 직전 한 수 되돌리기.
  bool undo() {
    final p = _prev;
    if (p == null || _over) return false;
    _setGrid(p.grid);
    _score = p.score;
    _target = p.target;
    _prev = null;
    return true;
  }

  void _setGrid(List<int> values) {
    for (var i = 0; i < cells; i++) {
      _grid[i] = values[i] == 0 ? null : MergeTile(_nextId++, values[i]);
    }
  }

  // ---- 저장 ----

  Map<String, Object?> toJson() => {
    'grid': _values,
    'score': _score,
    'target': _target,
    if (_prev != null)
      'prev': {
        'grid': _prev!.grid,
        'score': _prev!.score,
        'target': _prev!.target,
      },
  };

  static bool _validValue(Object? v) =>
      v is int && (v == 0 || (v >= 2 && v <= maxValue && (v & (v - 1)) == 0));

  static List<int>? _parseGrid(Object? raw) {
    if (raw is! List || raw.length != cells) return null;
    final out = <int>[];
    for (final v in raw) {
      if (!_validValue(v)) return null;
      out.add(v as int);
    }
    if (out.every((v) => v == 0)) return null;
    return out;
  }

  static int? _parseScore(Object? raw) =>
      raw is int && raw >= 0 && raw <= maxScore ? raw : null;

  /// 저장에서 되살린다. 형식이 틀리거나 끝난(움직일 수 없는) 판이면 null.
  static MergeEngine? fromJson(Object? json, {required Random random}) {
    try {
      if (json is! Map) return null;
      final grid = _parseGrid(json['grid']);
      final score = _parseScore(json['score']);
      if (grid == null || score == null) return null;
      if (!canMoveGrid(grid)) return null;
      final e = MergeEngine._empty(random);
      e._setGrid(grid);
      e._score = score;
      final t = json['target'];
      e._target = (t is bool && t) || grid.any((v) => v >= target);
      final p = json['prev'];
      if (p is Map) {
        final pg = _parseGrid(p['grid']);
        final ps = _parseScore(p['score']);
        if (pg != null && ps != null) {
          final pt = p['target'];
          e._prev = (
            grid: pg,
            score: ps,
            target: (pt is bool && pt) || pg.any((v) => v >= target),
          );
        }
      }
      return e;
    } on Object {
      return null;
    }
  }
}
