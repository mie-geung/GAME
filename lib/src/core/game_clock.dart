import 'dart:async';

import 'package:flutter/foundation.dart';

import 'save_store.dart' show maxElapsedMs;

/// 게임 시간. 벽시계가 아니라 [Stopwatch](단조 시간)로 재서
/// 기기 시계를 바꿔도 안전하다. 달리는 동안 1초마다 알린다.
class GameClock extends ChangeNotifier {
  GameClock({int initialMs = 0, Stopwatch Function()? stopwatch})
    : _baseMs = initialMs.clamp(0, maxElapsedMs),
      _watch = (stopwatch ?? Stopwatch.new)();

  int _baseMs;
  final Stopwatch _watch;
  Timer? _timer;
  bool _stopped = false;
  bool _disposed = false;

  /// 지금까지 흐른 시간(ms). 99:59:59에서 멈춘다.
  int get elapsedMs {
    final total = _baseMs + _watch.elapsedMilliseconds;
    return total > maxElapsedMs ? maxElapsedMs : total;
  }

  bool get isRunning => _watch.isRunning;

  /// 끝난 판이면 true. 이후 [start]는 무시된다.
  bool get isStopped => _stopped;

  void start() {
    if (_stopped || _disposed || _watch.isRunning) return;
    _watch.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      notifyListeners();
    });
    notifyListeners();
  }

  void pause() {
    if (!_watch.isRunning) return;
    _watch.stop();
    _baseMs = elapsedMs;
    _watch.reset();
    _timer?.cancel();
    _timer = null;
    if (!_disposed) notifyListeners();
  }

  /// 끝난 판: 멈추고 다시 시작하지 않는다.
  void stop() {
    pause();
    _stopped = true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _watch.stop();
    _disposed = true;
    super.dispose();
  }
}
