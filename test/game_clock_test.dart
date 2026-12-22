import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/format.dart';
import 'package:game/src/core/game_clock.dart';
import 'package:game/src/core/save_store.dart' show maxElapsedMs;

/// 손으로 시간을 넘기는 가짜 Stopwatch.
class FakeStopwatch implements Stopwatch {
  int _ms = 0;
  bool _running = false;

  void advance(int ms) {
    if (_running) _ms += ms;
  }

  @override
  int get elapsedMilliseconds => _ms;

  @override
  bool get isRunning => _running;

  @override
  void start() => _running = true;

  @override
  void stop() => _running = false;

  @override
  void reset() => _ms = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('GameClock', () {
    late FakeStopwatch sw;
    late GameClock clock;

    setUp(() {
      sw = FakeStopwatch();
      clock = GameClock(initialMs: 1000, stopwatch: () => sw);
    });

    tearDown(() => clock.dispose());

    test('시작·멈춤·다시 시작', () {
      expect(clock.elapsedMs, 1000);
      expect(clock.isRunning, isFalse);
      sw.advance(500); // 멈춰 있으면 흐르지 않는다
      expect(clock.elapsedMs, 1000);
      clock.start();
      sw.advance(2500);
      expect(clock.elapsedMs, 3500);
      clock.pause();
      expect(clock.isRunning, isFalse);
      sw.advance(9999);
      expect(clock.elapsedMs, 3500);
      clock.start();
      sw.advance(500);
      expect(clock.elapsedMs, 4000);
    });

    test('stop 뒤의 start는 무시한다', () {
      clock.start();
      sw.advance(100);
      clock.stop();
      expect(clock.isStopped, isTrue);
      clock.start();
      expect(clock.isRunning, isFalse);
      sw.advance(100);
      expect(clock.elapsedMs, 1100);
    });

    test('상한 99:59:59에서 멈춘다', () {
      final c = GameClock(initialMs: maxElapsedMs + 10, stopwatch: () => sw);
      expect(c.elapsedMs, maxElapsedMs);
      c.start();
      sw.advance(5000);
      expect(c.elapsedMs, maxElapsedMs);
      c.dispose();
      final neg = GameClock(initialMs: -5, stopwatch: FakeStopwatch.new);
      expect(neg.elapsedMs, 0);
      neg.dispose();
    });

    testWidgets('달리는 동안 1초마다 알리고, 멈추면 알리지 않는다', (tester) async {
      final c = GameClock(stopwatch: FakeStopwatch.new);
      var count = 0;
      c.addListener(() => count++);
      c.start();
      expect(count, 1);
      await tester.pump(const Duration(seconds: 3));
      expect(count, 4);
      c.pause();
      final afterPause = count;
      await tester.pump(const Duration(seconds: 5));
      expect(count, afterPause);
      c.dispose();
    });

    test('dispose 뒤에는 시작하지 않는다', () {
      final c = GameClock(stopwatch: () => sw);
      c.dispose();
      c.start();
      expect(sw.isRunning, isFalse);
    });
  });

  group('formatClock', () {
    test('경계 값', () {
      expect(formatClock(0), '00:00');
      expect(formatClock(59999), '00:59');
      expect(formatClock(60000), '01:00');
      expect(formatClock(288000), '04:48');
      expect(formatClock(3599999), '59:59');
      expect(formatClock(3600000), '1:00:00');
      expect(formatClock(3723000), '1:02:03');
      expect(formatClock(maxElapsedMs), '99:59:59');
      expect(formatClock(maxElapsedMs * 3), '99:59:59');
      expect(formatClock(-100), '00:00');
    });
  });
}
