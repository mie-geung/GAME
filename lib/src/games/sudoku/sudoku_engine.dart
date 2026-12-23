/// 스도쿠 규칙(순수 Dart, 화면과 무관).
///
/// 칸 번호 i = row*9 + col (0~80). 값 0 = 빈칸.
/// 메모는 칸마다 비트 묶음: 숫자 d는 비트 (d-1), 0~511.
library;

/// 메모 비트 묶음의 최댓값(1~9 모두).
const int allNotes = 511;

/// 되돌리기를 몇 번까지 기억하는지(저장 크기 제한 때문).
const int maxUndo = 200;

/// 칸 [i]가 속한 3×3 상자 번호(0~8).
int boxOf(int i) => (i ~/ 9) ~/ 3 * 3 + (i % 9) ~/ 3;

/// 같은 줄·열·상자의 칸 번호(자기 자신 빼고 20칸). 미리 한 번 계산한다.
final List<List<int>> sudokuPeers = List.unmodifiable([
  for (var i = 0; i < 81; i++) List<int>.unmodifiable(_peersOf(i)),
]);

List<int> _peersOf(int i) {
  final r = i ~/ 9, c = i % 9;
  final br = r ~/ 3 * 3, bc = c ~/ 3 * 3;
  final set = <int>{};
  for (var k = 0; k < 9; k++) {
    set.add(r * 9 + k);
    set.add(k * 9 + c);
    set.add((br + k ~/ 3) * 9 + bc + k % 3);
  }
  set.remove(i);
  return set.toList()..sort();
}

/// [grid]가 올바른 완성판인지(81칸, 모든 줄·열·상자에 1~9가 하나씩).
bool isValidSolution(List<int> grid) {
  if (grid.length != 81) return false;
  final rows = List<int>.filled(9, 0);
  final cols = List<int>.filled(9, 0);
  final boxes = List<int>.filled(9, 0);
  for (var i = 0; i < 81; i++) {
    final v = grid[i];
    if (v < 1 || v > 9) return false;
    final bit = 1 << v;
    final r = i ~/ 9, c = i % 9, b = boxOf(i);
    if ((rows[r] | cols[c] | boxes[b]) & bit != 0) return false;
    rows[r] |= bit;
    cols[c] |= bit;
    boxes[b] |= bit;
  }
  return true;
}

/// 퍼즐 하나: 처음 숫자와 해답(각 81칸, 바뀌지 않음).
class SudokuPuzzle {
  SudokuPuzzle({required List<int> givens, required List<int> solution})
    : givens = List.unmodifiable(givens),
      solution = List.unmodifiable(solution) {
    if (this.givens.length != 81 || this.solution.length != 81) {
      throw ArgumentError('스도쿠 판은 81칸이어야 해요.');
    }
  }

  final List<int> givens;
  final List<int> solution;

  /// 처음 숫자 칸 수.
  int get givenCount => givens.where((v) => v != 0).length;
}

/// 되돌리기 한 단위: 바뀐 칸들의 옛 값·옛 메모.
class _Change {
  _Change(this.cells, this.values, this.notes);

  final List<int> cells;
  final List<int> values;
  final List<int> notes;

  List<int> toJson() => [
    for (var k = 0; k < cells.length; k++) ...[cells[k], values[k], notes[k]],
  ];
}

/// 지금 판의 상태와 규칙.
class SudokuEngine {
  /// 새 판. 처음 선택은 첫 빈칸.
  SudokuEngine(this.puzzle)
    : _values = List<int>.of(puzzle.givens),
      _notes = List<int>.filled(81, 0) {
    _selected = _firstEmpty();
    _solved = _checkSolved();
  }

  SudokuEngine._restore(
    this.puzzle,
    this._values,
    this._notes,
    this._selected,
    this._notesMode,
    List<_Change> undo,
  ) {
    _undo.addAll(undo);
    _solved = _checkSolved();
  }

  final SudokuPuzzle puzzle;
  final List<int> _values;
  final List<int> _notes;
  final List<_Change> _undo = [];
  int _selected = 0;
  bool _notesMode = false;
  bool _solved = false;

  int valueAt(int i) => _values[i];
  int notesAt(int i) => _notes[i];
  bool isGiven(int i) => puzzle.givens[i] != 0;

  /// 내가 넣은 숫자가 해답과 다른지(처음 숫자는 절대 틀리지 않음).
  bool isWrong(int i) =>
      !isGiven(i) && _values[i] != 0 && _values[i] != puzzle.solution[i];

  int get selected => _selected;
  bool get notesMode => _notesMode;
  bool get isSolved => _solved;
  bool get canUndo => !_solved && _undo.isNotEmpty;

  /// 되돌리기 단위 수(테스트용).
  int get undoDepth => _undo.length;

  /// 선택한 칸에 지울 것(내 숫자나 메모)이 있는지.
  bool get canErase =>
      !_solved &&
      !isGiven(_selected) &&
      (_values[_selected] != 0 || _notes[_selected] != 0);

  /// 값이 없는 칸 수(이어 하기 "N칸 남음").
  int get emptyCount => _values.where((v) => v == 0).length;

  /// 해답과 같은 [d]가 9개 다 놓였는지.
  bool isDigitDone(int d) {
    var n = 0;
    for (var i = 0; i < 81; i++) {
      if (_values[i] == d && puzzle.solution[i] == d) n++;
    }
    return n == 9;
  }

  /// 칸 [i]가 든 가로줄이나 세로줄이 해답대로 다 찼는지.
  bool isLineDone(int i) {
    bool right(int c) => _values[c] == puzzle.solution[c];
    final row = i ~/ 9, col = i % 9;
    return Iterable<int>.generate(9).every((k) => right(row * 9 + k)) ||
        Iterable<int>.generate(9).every((k) => right(k * 9 + col));
  }

  void select(int i) {
    if (i < 0 || i > 80) return;
    _selected = i;
  }

  void toggleNotesMode() => _notesMode = !_notesMode;

  /// 선택한 칸에 숫자 [d](1~9)를 넣거나(메모 모드면 메모를 바꾼다).
  /// 바뀐 것이 있으면 true.
  bool input(int d) {
    if (_solved || d < 1 || d > 9) return false;
    final i = _selected;
    if (isGiven(i)) return false;
    if (_notesMode) {
      if (_values[i] != 0) return false;
      _push([i]);
      _notes[i] ^= 1 << (d - 1);
      return true;
    }
    if (isDigitDone(d)) return false;
    if (_values[i] == d) {
      _push([i]);
      _values[i] = 0;
      return true;
    }
    final bit = 1 << (d - 1);
    final changed = [
      i,
      for (final p in sudokuPeers[i])
        if (_notes[p] & bit != 0) p,
    ];
    _push(changed);
    _values[i] = d;
    _notes[i] = 0;
    for (final p in sudokuPeers[i]) {
      _notes[p] &= ~bit;
    }
    _solved = _checkSolved();
    return true;
  }

  /// 선택한 칸의 내 숫자를 지우고, 없으면 메모를 지운다.
  bool erase() {
    if (!canErase) return false;
    final i = _selected;
    _push([i]);
    if (_values[i] != 0) {
      _values[i] = 0;
    } else {
      _notes[i] = 0;
    }
    return true;
  }

  /// 마지막 한 단위를 되돌리고 그 칸을 선택한다.
  bool undo() {
    if (!canUndo) return false;
    final c = _undo.removeLast();
    for (var k = c.cells.length - 1; k >= 0; k--) {
      _values[c.cells[k]] = c.values[k];
      _notes[c.cells[k]] = c.notes[k];
    }
    _selected = c.cells.first;
    _solved = _checkSolved();
    return true;
  }

  void _push(List<int> cells) {
    _undo.add(
      _Change(
        cells,
        [for (final c in cells) _values[c]],
        [for (final c in cells) _notes[c]],
      ),
    );
    if (_undo.length > maxUndo) _undo.removeAt(0);
  }

  bool _checkSolved() {
    for (var i = 0; i < 81; i++) {
      if (_values[i] != puzzle.solution[i]) return false;
    }
    return true;
  }

  int _firstEmpty() {
    final i = _values.indexOf(0);
    return i < 0 ? 0 : i;
  }

  // ---- 저장 ----

  Map<String, Object?> toJson() => {
    'givens': puzzle.givens.join(),
    'solution': puzzle.solution.join(),
    'values': _values.join(),
    'notes': List<int>.of(_notes),
    'selected': _selected,
    'notesMode': _notesMode,
    'undo': [for (final c in _undo) c.toJson()],
  };

  /// 저장에서 되살린다. 판이 하나라도 틀리거나 이미 다 푼 판이면 null.
  /// 되돌리기 기록만 틀리면 기록만 비우고 판은 살린다.
  static SudokuEngine? fromJson(Object? json) {
    try {
      if (json is! Map<String, Object?>) return null;
      final givens = _digits(json['givens']);
      final solution = _digits(json['solution']);
      final values = _digits(json['values']);
      if (givens == null || solution == null || values == null) return null;
      if (!isValidSolution(solution)) return null;
      for (var i = 0; i < 81; i++) {
        if (givens[i] != 0) {
          if (givens[i] != solution[i] || values[i] != givens[i]) return null;
        }
      }
      final rawNotes = json['notes'];
      if (rawNotes is! List || rawNotes.length != 81) return null;
      final notes = <int>[];
      for (var i = 0; i < 81; i++) {
        final n = rawNotes[i];
        if (n is! int || n < 0 || n > allNotes) return null;
        // 값이 있는 칸의 메모는 보이지 않으므로 0으로 바로잡는다.
        notes.add(values[i] == 0 ? n : 0);
      }
      final puzzle = SudokuPuzzle(givens: givens, solution: solution);
      final rawSelected = json['selected'];
      final firstEmpty = values.indexOf(0);
      final selected =
          rawSelected is int && rawSelected >= 0 && rawSelected < 81
          ? rawSelected
          : (firstEmpty < 0 ? 0 : firstEmpty);
      final notesMode = json['notesMode'] == true;
      final engine = SudokuEngine._restore(
        puzzle,
        values,
        notes,
        selected,
        notesMode,
        _parseUndo(json['undo'], puzzle) ?? const [],
      );
      if (engine.isSolved) return null; // 끝난 판은 되살리지 않는다.
      return engine;
    } on Object {
      return null;
    }
  }

  /// 81자 숫자 글자를 정수 목록으로. 틀리면 null.
  static List<int>? _digits(Object? raw) {
    if (raw is! String || raw.length != 81) return null;
    final out = <int>[];
    for (final unit in raw.codeUnits) {
      final d = unit - 0x30; // '0'
      if (d < 0 || d > 9) return null;
      out.add(d);
    }
    return out;
  }

  /// 되돌리기 기록. 하나라도 틀리면 null(→ 비움).
  static List<_Change>? _parseUndo(Object? raw, SudokuPuzzle puzzle) {
    if (raw is! List) return null;
    final out = <_Change>[];
    // 너무 많으면 가장 최근 것만 남긴다.
    final start = raw.length > maxUndo ? raw.length - maxUndo : 0;
    for (var u = start; u < raw.length; u++) {
      final unit = raw[u];
      if (unit is! List || unit.isEmpty || unit.length % 3 != 0) return null;
      if (unit.length > 21 * 3) return null;
      final cells = <int>[], values = <int>[], notes = <int>[];
      for (var k = 0; k < unit.length; k += 3) {
        final c = unit[k], v = unit[k + 1], n = unit[k + 2];
        if (c is! int || v is! int || n is! int) return null;
        if (c < 0 || c > 80 || puzzle.givens[c] != 0) return null;
        if (v < 0 || v > 9 || n < 0 || n > allNotes) return null;
        cells.add(c);
        values.add(v);
        notes.add(v == 0 ? n : 0);
      }
      out.add(_Change(cells, values, notes));
    }
    return out;
  }
}
