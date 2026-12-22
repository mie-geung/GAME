/// 오목 규칙(화면과 분리된 순수 Dart).
///
/// 15×15 판, 나는 흑(먼저), 컴퓨터는 백. 다섯 개 이상 이으면 이긴다
/// (여섯 이상도 이김, 금수 없음). 판이 다 차고 승자가 없으면 비김.
library;

/// 칸의 돌.
enum Stone { none, black, white }

/// 판의 상태.
enum OmokStatus { playing, blackWon, whiteWon, draw }

/// 네 방향(가로, 세로, ↘, ↗): (행 변화, 열 변화).
const List<(int, int)> omokDirections = [(0, 1), (1, 0), (1, 1), (-1, 1)];

class OmokEngine {
  /// 빈 판.
  OmokEngine()
    : _board = List.filled(cellCount, Stone.none),
      _moves = [],
      _status = OmokStatus.playing,
      _winLine = const [];

  OmokEngine._(this._board, this._moves, this._status, this._winLine);

  static const size = 15;
  static const cellCount = size * size;

  /// 가운데 칸(7행 7열).
  static const center = 7 * size + 7;

  final List<Stone> _board;
  final List<int> _moves;
  OmokStatus _status;
  List<int> _winLine;

  /// 같은 판의 복사본(AI가 놓아 보기 용).
  OmokEngine copy() => OmokEngine._(
    List.of(_board),
    List.of(_moves),
    _status,
    List.of(_winLine),
  );

  Stone at(int i) => _board[i];

  /// 둔 순서. 짝수 번째(0, 2, …)가 흑(나).
  List<int> get moves => List.unmodifiable(_moves);

  int get moveCount => _moves.length;

  int? get lastMove => _moves.isEmpty ? null : _moves.last;

  /// 지금 둘 차례의 돌.
  Stone get toPlay => _moves.length.isEven ? Stone.black : Stone.white;

  OmokStatus get status => _status;

  bool get isOver => _status != OmokStatus.playing;

  /// 이긴 줄의 돌(5개 이상). 끝나기 전엔 빈 목록.
  List<int> get winLine => List.unmodifiable(_winLine);

  /// 내 차례이고 내 수·컴퓨터 수가 하나씩 이상 있으면 한 쌍을 되돌릴 수 있다.
  bool get canUndoPair =>
      _status == OmokStatus.playing &&
      toPlay == Stone.black &&
      _moves.length >= 2;

  /// 지금 차례의 돌을 [i]에 둔다. 끝난 판·범위 밖·빈칸 아님이면 false.
  bool play(int i) {
    if (isOver || i < 0 || i >= cellCount || _board[i] != Stone.none) {
      return false;
    }
    final stone = toPlay;
    _board[i] = stone;
    _moves.add(i);
    final line = lineThrough(_board, i, stone);
    if (line != null) {
      _winLine = line;
      _status = stone == Stone.black
          ? OmokStatus.blackWon
          : OmokStatus.whiteWon;
    } else if (_moves.length == cellCount) {
      _status = OmokStatus.draw;
    }
    return true;
  }

  /// 마지막 두 수(컴퓨터 + 나)를 뺀다.
  bool undoPair() {
    if (!canUndoPair) return false;
    for (var k = 0; k < 2; k++) {
      _board[_moves.removeLast()] = Stone.none;
    }
    return true;
  }

  /// [i]를 지나는 [stone]의 다섯 이상 줄(가로→세로→↘→↗ 중 첫 방향). 없으면 null.
  static List<int>? lineThrough(List<Stone> board, int i, Stone stone) {
    final r0 = i ~/ size, c0 = i % size;
    for (final (dr, dc) in omokDirections) {
      final line = <int>[i];
      for (final sign in const [-1, 1]) {
        var r = r0 + dr * sign, c = c0 + dc * sign;
        while (r >= 0 &&
            r < size &&
            c >= 0 &&
            c < size &&
            board[r * size + c] == stone) {
          line.add(r * size + c);
          r += dr * sign;
          c += dc * sign;
        }
      }
      if (line.length >= 5) return line..sort();
    }
    return null;
  }

  Map<String, Object?> toJson() => {'moves': List.of(_moves)};

  /// 저장에서 되살린다. 형식이 틀리거나 끝난 판(다섯·꽉 참)이면 null.
  static OmokEngine? fromJson(Object? json) {
    if (json is! Map) return null;
    final raw = json['moves'];
    if (raw is! List || raw.length >= cellCount) return null;
    final e = OmokEngine();
    for (final m in raw) {
      if (m is! int || m < 0 || m >= cellCount) return null;
      if (!e.play(m)) return null; // 중복, 또는 앞에서 이미 끝난 판
      if (e.isOver) return null; // 다섯이 있는 판은 부활하지 않는다
    }
    return e;
  }
}
