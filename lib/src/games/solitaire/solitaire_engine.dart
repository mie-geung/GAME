import 'dart:math';

import 'cards.dart';

/// 자동 정리에서 카드 하나가 움직인 기록(화면 애니메이션용).
typedef SolitaireFly = ({int card, int from, int to});

/// 솔리테어 규칙(한 장 뒤집기, 화면과 분리된 순수 Dart).
///
/// 더미 번호: 0 덱(stock), 1 버림(waste), 2~5 모으는 곳(Suit.index + 2),
/// 6~12 열 0~6.
class SolitaireEngine {
  /// 새 판: [random]으로 섞어 나눈다.
  SolitaireEngine.deal(Random random) {
    final deck = List<int>.generate(cardCount, (i) => i);
    // Fisher–Yates를 직접 쓴다(SDK의 shuffle 순서가 바뀌어도 같은 판).
    for (var i = cardCount - 1; i >= 1; i--) {
      final j = random.nextInt(i + 1);
      final t = deck[i];
      deck[i] = deck[j];
      deck[j] = t;
    }
    var k = 0;
    for (var row = 0; row < columnCount; row++) {
      for (var col = row; col < columnCount; col++) {
        _cols[col].add(deck[k++]);
      }
    }
    for (var c = 0; c < columnCount; c++) {
      _down[c] = c;
    }
    _stock.addAll(deck.sublist(k));
  }

  SolitaireEngine._empty();

  static const int stock = 0;
  static const int waste = 1;
  static const int foundation0 = 2;
  static const int column0 = 6;
  static const int columnCount = 7;
  static const int pileCount = 13;
  static const int undoLimit = 1000;

  /// 이동 수 상한(2³¹ − 1).
  static const int maxMoves = 0x7FFFFFFF;

  final List<int> _stock = [];
  final List<int> _waste = [];
  final List<int> _found = List<int>.filled(4, 0);
  final List<List<int>> _cols = List.generate(columnCount, (_) => <int>[]);
  final List<int> _down = List<int>.filled(columnCount, 0);
  final List<int> _undo = [];
  int _moves = 0;

  // ---- 읽기 ----

  /// 마지막이 맨 위(다음에 넘길 카드).
  List<int> get stockCards => List.unmodifiable(_stock);

  /// 마지막이 맨 위(앞면).
  List<int> get wasteCards => List.unmodifiable(_waste);

  /// 그 무늬 모으는 곳의 장수(0~13).
  int foundationCount(Suit s) => _found[s.index];

  /// 열 [c]의 카드. 0번이 맨 아래.
  List<int> column(int c) => List.unmodifiable(_cols[c]);

  /// 열 [c] 아래쪽의 뒷면 장수.
  int faceDownCount(int c) => _down[c];

  int get moves => _moves;

  /// 아직 모으는 곳에 가지 않은 카드 수.
  int get cardsLeft => cardCount - _found.fold(0, (a, b) => a + b);

  bool get canUndo => !isWon && _undo.isNotEmpty;

  /// 되돌리기 스택 길이(테스트용).
  int get undoDepth => _undo.length;

  bool get isWon => _found.every((n) => n == ranksPerSuit);

  /// 열에 뒷면 카드가 하나도 없으면 자동 정리로 끝낼 수 있다.
  bool get canAutoFinish => !isWon && _down.every((d) => d == 0);

  static bool isFoundation(int pile) =>
      pile >= foundation0 && pile < foundation0 + 4;

  static bool isColumn(int pile) =>
      pile >= column0 && pile < column0 + columnCount;

  /// 더미 [pile]의 카드(모으는 곳은 A부터 차례로, 덱·버림·열은 저장 순서).
  List<int> pileCards(int pile) {
    if (pile == stock) return stockCards;
    if (pile == waste) return wasteCards;
    if (isFoundation(pile)) {
      final s = Suit.values[pile - foundation0];
      return [for (var r = 1; r <= _found[s.index]; r++) cardId(s, r)];
    }
    return column(pile - column0);
  }

  // ---- 덱 ----

  /// 덱 탭: 한 장 넘기기, 덱이 비었으면 버림을 다시 뒤집기.
  bool drawOrRecycle() {
    if (isWon) return false;
    final kind = _drawRaw();
    if (kind == null) return false;
    _push(kind);
    _addMove(1);
    return true;
  }

  /// 되돌리기·이동 수 없이 덱을 넘긴다. 0 넘김, 1 다시 뒤집기, null 아무 일 없음.
  int? _drawRaw() {
    if (_stock.isNotEmpty) {
      _waste.add(_stock.removeLast());
      return 0;
    }
    if (_waste.isNotEmpty) {
      _stock.addAll(_waste.reversed);
      _waste.clear();
      return 1;
    }
    return null;
  }

  // ---- 옮기기 ----

  /// [from]에서 옮길 카드들([index]부터 끝까지). 옮길 수 없는 출발이면 null.
  List<int>? _source(int from, int index) {
    if (from == waste) {
      if (_waste.isEmpty || index != _waste.length - 1) return null;
      return [_waste.last];
    }
    if (isFoundation(from)) {
      final s = Suit.values[from - foundation0];
      final n = _found[s.index];
      if (n == 0 || index != n - 1) return null;
      return [cardId(s, n)];
    }
    if (isColumn(from)) {
      final c = from - column0;
      final col = _cols[c];
      if (index < _down[c] || index >= col.length) return null;
      return col.sublist(index);
    }
    return null;
  }

  /// [cards] 묶음을 [to]에 놓을 수 있는지.
  bool _accepts(int to, List<int> cards) {
    final first = cards.first;
    if (isFoundation(to)) {
      final s = Suit.values[to - foundation0];
      return cards.length == 1 &&
          suitOf(first) == s &&
          rankOf(first) == _found[s.index] + 1;
    }
    if (isColumn(to)) {
      final col = _cols[to - column0];
      if (col.isEmpty) return rankOf(first) == ranksPerSuit;
      return stacksOn(first, col.last);
    }
    return false;
  }

  bool canMove(int from, int index, int to) {
    if (isWon || from == to || to < 0 || to >= pileCount) return false;
    final cards = _source(from, index);
    return cards != null && _accepts(to, cards);
  }

  /// [from]의 [index]부터 끝까지를 [to]로 옮긴다.
  bool move(int from, int index, int to) {
    if (!canMove(from, index, to)) return false;
    final count = _moveRaw(from, index, to);
    final flipped = _flipAfter(from);
    _push(2 | from << 2 | to << 6 | count << 10 | (flipped ? 1 << 15 : 0));
    _addMove(1);
    return true;
  }

  /// 검사 없이 옮긴다. 옮긴 장수.
  int _moveRaw(int from, int index, int to) {
    final cards = _source(from, index)!;
    if (from == waste) {
      _waste.removeLast();
    } else if (isFoundation(from)) {
      _found[from - foundation0]--;
    } else {
      _cols[from - column0].removeRange(index, _cols[from - column0].length);
    }
    if (isFoundation(to)) {
      _found[to - foundation0]++;
    } else {
      _cols[to - column0].addAll(cards);
    }
    return cards.length;
  }

  /// 열에서 카드를 뺀 뒤 맨 위가 뒷면이면 앞면으로. 뒤집었는지.
  bool _flipAfter(int from) {
    if (!isColumn(from)) return false;
    final c = from - column0;
    if (_cols[c].isNotEmpty && _down[c] == _cols[c].length) {
      _down[c]--;
      return true;
    }
    return false;
  }

  /// 탭 자동 이동 대상(없으면 null).
  /// 모으는 곳 → 카드가 있는 다른 열(왼쪽부터) → 빈 열(K 묶음, 이미 맨 아래 K가 아닐 때).
  int? autoTarget(int from, int index) {
    if (isWon) return null;
    if (from != waste && !isColumn(from)) return null;
    final cards = _source(from, index);
    if (cards == null) return null;
    if (cards.length == 1) {
      final f = foundation0 + suitOf(cards.first).index;
      if (_accepts(f, cards)) return f;
    }
    for (var c = 0; c < columnCount; c++) {
      final to = column0 + c;
      if (to == from || _cols[c].isEmpty) continue;
      if (_accepts(to, cards)) return to;
    }
    if (rankOf(cards.first) == ranksPerSuit &&
        !(isColumn(from) && index == 0)) {
      for (var c = 0; c < columnCount; c++) {
        if (column0 + c != from && _cols[c].isEmpty) return column0 + c;
      }
    }
    return null;
  }

  /// 탭: 자동 이동 대상이 있으면 옮긴다.
  bool tap(int from, int index) {
    final to = autoTarget(from, index);
    return to != null && move(from, index, to);
  }

  // ---- 자동 정리 ----

  /// 남은 카드를 모두 모으는 곳으로. 둔 카드들을 돌려준다(끝나면 [isWon]).
  List<SolitaireFly> autoFinish() {
    final flown = <SolitaireFly>[];
    if (!canAutoFinish) return flown;
    for (var guard = 0; guard < cardCount * 26 && !isWon; guard++) {
      // 남은 카드 중 (숫자, 무늬 순서)가 가장 작은 카드.
      int? m;
      for (final s in Suit.values) {
        final next = _found[s.index] + 1;
        if (next > ranksPerSuit) continue;
        final id = cardId(s, next);
        if (m == null || rankOf(id) < rankOf(m)) m = id;
      }
      if (m == null) break;
      final to = foundation0 + suitOf(m).index;
      int? from;
      if (_waste.isNotEmpty && _waste.last == m) {
        from = waste;
      } else {
        for (var c = 0; c < columnCount; c++) {
          if (_cols[c].isNotEmpty && _cols[c].last == m) from = column0 + c;
        }
      }
      if (from != null) {
        final index = from == waste
            ? _waste.length - 1
            : _cols[from - column0].length - 1;
        _moveRaw(from, index, to);
        _addMove(1);
        flown.add((card: m, from: from, to: to));
      } else if (_drawRaw() == null) {
        break;
      }
    }
    _undo.clear();
    return flown;
  }

  // ---- 되돌리기 ----

  void _push(int code) {
    _undo.add(code);
    if (_undo.length > undoLimit) _undo.removeAt(0);
  }

  void _addMove(int n) => _moves = min(maxMoves, _moves + n);

  bool undo() {
    if (!canUndo) return false;
    final code = _undo.last;
    if (!_applyUndo(code)) {
      // 맞지 않는 기록(일어나면 안 됨): 판은 그대로 두고 되돌리기만 비운다.
      _undo.clear();
      return false;
    }
    _undo.removeLast();
    return true;
  }

  /// 되돌리기 코드 하나를 거꾸로 적용한다. 맞지 않으면 아무것도 바꾸지 않고 false.
  bool _applyUndo(int code) {
    if (code < 0 || code >= 1 << 16) return false;
    final kind = code & 3;
    final from = code >> 2 & 15;
    final to = code >> 6 & 15;
    final count = code >> 10 & 31;
    final flipped = code >> 15 & 1 == 1;
    if (kind == 0 || kind == 1) {
      if (code != kind) return false;
      if (kind == 0) {
        if (_waste.isEmpty) return false;
        _stock.add(_waste.removeLast());
      } else {
        if (_stock.isEmpty || _waste.isNotEmpty) return false;
        _waste.addAll(_stock.reversed);
        _stock.clear();
      }
      return true;
    }
    if (kind != 2) return false;
    if (from == to || from == stock || to == stock || to == waste) return false;
    if (from >= pileCount || to >= pileCount) return false;
    if (count < 1 || count > ranksPerSuit) return false;
    if (flipped && !isColumn(from)) return false;

    // 옮겨 간 카드들(to의 맨 위 count장).
    List<int> moved;
    if (isFoundation(to)) {
      final s = Suit.values[to - foundation0];
      if (count != 1 || _found[s.index] == 0) return false;
      moved = [cardId(s, _found[s.index])];
    } else {
      final c = to - column0;
      final col = _cols[c];
      // 빼고 남은 열의 맨 위는 앞면이어야 한다(놓을 때 맨 위가 앞면이었으므로).
      // 남은 장수 == 뒷면 장수 > 0이면 맨 위가 뒷면이 되는 거짓 기록이다.
      final rest = col.length - count;
      if (rest < _down[c] || (rest == _down[c] && rest > 0)) return false;
      moved = col.sublist(col.length - count);
    }

    // 출발로 돌아갈 수 있는지.
    if (from == waste || isFoundation(from)) {
      if (count != 1) return false;
      if (isFoundation(from)) {
        final s = Suit.values[from - foundation0];
        if (moved.first != cardId(s, _found[s.index] + 1)) return false;
      }
    } else {
      final c = from - column0;
      final col = _cols[c];
      if (flipped) {
        if (col.isEmpty || _down[c] != col.length - 1) return false;
      } else if (col.isNotEmpty) {
        // 뒤집지 않았다면 출발 열 맨 위는 앞면이었고 묶음이 이어져야 한다.
        if (_down[c] >= col.length) return false;
        if (!stacksOn(moved.first, col.last)) return false;
      }
    }

    // 적용.
    if (isFoundation(to)) {
      _found[to - foundation0]--;
    } else {
      final col = _cols[to - column0];
      col.removeRange(col.length - count, col.length);
    }
    if (from == waste) {
      _waste.add(moved.first);
    } else if (isFoundation(from)) {
      _found[from - foundation0]++;
    } else {
      final c = from - column0;
      if (flipped) _down[c]++;
      _cols[c].addAll(moved);
    }
    return true;
  }

  // ---- 저장 ----

  Map<String, Object?> toJson() => {
    'stock': List<int>.of(_stock),
    'waste': List<int>.of(_waste),
    'found': List<int>.of(_found),
    'cols': [for (final c in _cols) List<int>.of(c)],
    'down': List<int>.of(_down),
    'moves': _moves,
    'undo': List<int>.of(_undo),
  };

  static List<int>? _ints(Object? raw) {
    if (raw is! List) return null;
    final out = <int>[];
    for (final v in raw) {
      if (v is! int) return null;
      out.add(v);
    }
    return out;
  }

  /// 저장을 읽는다. 하나라도 틀리면 null(되돌리기만 틀리면 되돌리기만 비움).
  static SolitaireEngine? fromJson(Object? json) {
    try {
      if (json is! Map) return null;
      final stockCards = _ints(json['stock']);
      final wasteCards = _ints(json['waste']);
      final found = _ints(json['found']);
      final down = _ints(json['down']);
      final rawCols = json['cols'];
      if (stockCards == null || wasteCards == null) return null;
      if (found == null || found.length != 4) return null;
      if (down == null || down.length != columnCount) return null;
      if (rawCols is! List || rawCols.length != columnCount) return null;
      final cols = <List<int>>[];
      for (final rc in rawCols) {
        final c = _ints(rc);
        if (c == null) return null;
        cols.add(c);
      }
      if (found.any((n) => n < 0 || n > ranksPerSuit)) return null;
      if (found.every((n) => n == ranksPerSuit)) return null;

      // 52장이 정확히 한 번씩.
      final seen = List<bool>.filled(cardCount, false);
      bool mark(int id) {
        if (id < 0 || id >= cardCount || seen[id]) return false;
        seen[id] = true;
        return true;
      }

      for (final id in [
        ...stockCards,
        ...wasteCards,
        ...cols.expand((c) => c),
      ]) {
        if (!mark(id)) return null;
      }
      for (final s in Suit.values) {
        for (var r = 1; r <= found[s.index]; r++) {
          if (!mark(cardId(s, r))) return null;
        }
      }
      if (seen.contains(false)) return null;

      for (var c = 0; c < columnCount; c++) {
        final col = cols[c];
        final d = down[c];
        if (d < 0 || d > col.length) return null;
        if (col.isNotEmpty && d >= col.length) return null;
        for (var i = d; i < col.length - 1; i++) {
          if (!stacksOn(col[i + 1], col[i])) return null;
        }
      }

      final e = SolitaireEngine._empty();
      e._stock.addAll(stockCards);
      e._waste.addAll(wasteCards);
      e._found.setAll(0, found);
      for (var c = 0; c < columnCount; c++) {
        e._cols[c].addAll(cols[c]);
      }
      e._down.setAll(0, down);
      final moves = json['moves'];
      e._moves = moves is int && moves >= 0 && moves <= maxMoves ? moves : 0;

      final undo = _ints(json['undo']);
      if (undo != null) {
        final kept = undo.length > undoLimit
            ? undo.sublist(undo.length - undoLimit)
            : undo;
        // 복사본에서 끝까지 되돌려 보아 모두 맞을 때만 살린다.
        final probe = e._copy();
        var ok = true;
        for (var i = kept.length - 1; i >= 0 && ok; i--) {
          ok = probe._applyUndo(kept[i]);
        }
        if (ok) e._undo.addAll(kept);
      }
      return e;
    } on Object {
      return null;
    }
  }

  SolitaireEngine _copy() {
    final e = SolitaireEngine._empty();
    e._stock.addAll(_stock);
    e._waste.addAll(_waste);
    e._found.setAll(0, _found);
    for (var c = 0; c < columnCount; c++) {
      e._cols[c].addAll(_cols[c]);
    }
    e._down.setAll(0, _down);
    e._moves = _moves;
    return e;
  }
}
