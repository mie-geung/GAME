/// 앱에 들어 있는 게임. 이름(`name`)은 저장 키에 쓰이므로 바꾸지 않는다.
enum GameId {
  sudoku,
  blocks,
  mines,
  merge,
  solitaire,
  omok,
  shooter,

  /// 마지막 게임(Unknown)
  finale;

  /// 새 게임을 시작할 때 난이도를 고르는 게임인지.
  bool get hasDifficulty => this == sudoku || this == mines || this == omok;

  /// 기록을 난이도별로 따로 모으는 게임인지(스도쿠·지뢰 찾기).
  /// 오목은 난이도가 있어도 기록은 하나로 모은다.
  bool get recordsPerDifficulty => this == sudoku || this == mines;

  /// 저장된 글자를 게임으로 바꾼다. 모르는 값이면 null.
  static GameId? tryParse(Object? value) {
    for (final id in values) {
      if (id.name == value) return id;
    }
    return null;
  }
}
