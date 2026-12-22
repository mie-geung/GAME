/// 난이도. 이름(`name`)은 저장 형식에 쓰이므로 바꾸지 않는다.
enum Difficulty {
  easy,
  normal,
  hard;

  /// 저장된 글자를 난이도로 바꾼다. 모르는 값이면 null.
  static Difficulty? tryParse(Object? value) {
    for (final d in values) {
      if (d.name == value) return d;
    }
    return null;
  }
}
