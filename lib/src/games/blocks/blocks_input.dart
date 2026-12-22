/// 누르고 있기 반복 계산(순수 Dart, 타이머 없음).
///
/// 버튼을 누르면 화면이 한 번 실행하고, 그 뒤로는 화면의 Ticker가
/// [AutoRepeat.advance]에 흐른 시간을 넣어 이번에 몇 번 더 실행할지 묻는다.
/// 170ms 뒤 첫 반복, 그 뒤 50ms마다. 한 번에 버튼 하나만 반복한다.
library;

/// 첫 반복까지(ms).
const int repeatDelayMs = 170;

/// 반복 간격(ms).
const int repeatIntervalMs = 50;

/// 한 번의 [AutoRepeat.advance]가 돌려주는 최대 횟수.
const int maxRepeatsPerAdvance = 5;

class AutoRepeat {
  Object? _current;
  int _heldMs = 0;

  /// 지금 반복 중인 버튼(없으면 null).
  Object? get current => _current;

  /// [id]를 눌렀다. 새로 누른 버튼이 이긴다.
  void press(Object id) {
    _current = id;
    _heldMs = 0;
  }

  /// [id]를 뗐다. 지금 반복 중인 버튼일 때만 멈춘다.
  void release(Object id) {
    if (_current == id) clear();
  }

  /// 모두 푼다(멈춤·끝).
  void clear() {
    _current = null;
    _heldMs = 0;
  }

  /// [dtMs]가 흐르는 동안 반복할 횟수(0~5).
  int advance(int dtMs) {
    if (_current == null || dtMs <= 0) return 0;
    final before = _count(_heldMs);
    // 아주 오래 누르고 있어도 넘치지 않게 위를 막는다.
    _heldMs = (_heldMs + dtMs).clamp(0, 1 << 30);
    final n = _count(_heldMs) - before;
    return n > maxRepeatsPerAdvance ? maxRepeatsPerAdvance : n;
  }

  static int _count(int t) =>
      t < repeatDelayMs ? 0 : 1 + (t - repeatDelayMs) ~/ repeatIntervalMs;
}
