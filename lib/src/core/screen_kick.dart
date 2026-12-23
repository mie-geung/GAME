/// 화면이 살짝 밀렸다 돌아오는 움직임(순수 Dart).
///
/// 뛰고 내려앉고 부딪힐 때 [push]로 민다. 용수철처럼 한 번 넘쳤다가
/// 0.3초쯤 뒤 제자리에 선다. 단위는 부르는 쪽 좌표의 px.
library;

import 'dart:math';

class ScreenKick {
  ScreenKick({this.most = 12});

  /// 겹쳐 밀려도 이보다 멀리 가지 않는다.
  final double most;

  double x = 0, y = 0;
  double _vx = 0, _vy = 0;

  /// 떨림의 빠르기(rad/s)와 잦아드는 정도(1이면 넘치지 않음).
  static const _speed = 38.0, _damping = 0.5;
  static const _step = 1 / 240;

  /// 처음 속도 v가 만드는 가장 먼 거리는 v / [_speed] × 이 값.
  static const _reach = 0.546;

  double _left = 0;

  bool get moving => x != 0 || y != 0 || _vx != 0 || _vy != 0;

  /// 가장 멀 때 ([dx], [dy])만큼 가도록 민다.
  void push(double dx, double dy) {
    if (!dx.isFinite || !dy.isFinite) return;
    const k = _speed / _reach;
    _vx += dx * k;
    _vy += dy * k;
    final v = sqrt(_vx * _vx + _vy * _vy), limit = most * k;
    if (v > limit) {
      _vx *= limit / v;
      _vy *= limit / v;
    }
  }

  void advance(double seconds) {
    if (!moving || seconds <= 0) return;
    _left += min(seconds, 0.1);
    while (_left >= _step) {
      _left -= _step;
      _vx += (-_speed * _speed * x - 2 * _damping * _speed * _vx) * _step;
      _vy += (-_speed * _speed * y - 2 * _damping * _speed * _vy) * _step;
      x += _vx * _step;
      y += _vy * _step;
    }
    final far = sqrt(x * x + y * y);
    if (far > most) {
      x *= most / far;
      y *= most / far;
    }
    if (far < 0.05 && _vx.abs() + _vy.abs() < 4) stop();
  }

  void stop() => x = y = _vx = _vy = _left = 0;
}
