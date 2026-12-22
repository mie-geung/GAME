import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/blocks/blocks_input.dart';

void main() {
  test('아무것도 안 누르면 0', () {
    final r = AutoRepeat();
    expect(r.advance(1000), 0);
    expect(r.current, isNull);
  });

  test('170ms 전 0번, 170에 1번, 그 뒤 50ms마다', () {
    final r = AutoRepeat()..press('left');
    expect(r.advance(169), 0);
    expect(r.advance(1), 1);
    expect(r.advance(49), 0);
    expect(r.advance(1), 1);
    expect(r.advance(50), 1);
    expect(r.advance(25), 0);
    expect(r.advance(25), 1);
  });

  test('프레임 단위(16ms)로 1초 누르면 1 + (1000-170)~/50 = 17번', () {
    final r = AutoRepeat()..press('left');
    var total = 0;
    for (var t = 0; t < 1000; t += 16) {
      total += r.advance(16);
    }
    // 1008ms 흐름: 1 + (1008-170)~/50 = 17
    expect(total, 17);
  });

  test('긴 dt는 최대 5번', () {
    final r = AutoRepeat()..press('down');
    expect(r.advance(10000), 5);
    expect(r.advance(50), 1);
  });

  test('0·음수 dt는 0', () {
    final r = AutoRepeat()..press('down');
    expect(r.advance(0), 0);
    expect(r.advance(-100), 0);
    expect(r.advance(170), 1);
  });

  test('다른 버튼을 누르면 그 버튼으로 바뀌고 시간은 처음부터', () {
    final r = AutoRepeat()..press('left');
    expect(r.advance(160), 0);
    r.press('right');
    expect(r.current, 'right');
    expect(r.advance(160), 0);
    expect(r.advance(10), 1);
  });

  test('다른 버튼을 떼도 계속, 지금 버튼을 떼면 멈춤', () {
    final r = AutoRepeat()..press('left');
    r.press('right');
    r.release('left');
    expect(r.current, 'right');
    expect(r.advance(170), 1);
    r.release('right');
    expect(r.current, isNull);
    expect(r.advance(500), 0);
  });

  test('clear는 모두 푼다', () {
    final r = AutoRepeat()..press('left');
    r.advance(300);
    r.clear();
    expect(r.current, isNull);
    expect(r.advance(500), 0);
    r.press('left');
    expect(r.advance(169), 0);
  });

  test('아주 오래 눌러도 넘치지 않는다', () {
    final r = AutoRepeat()..press('down');
    for (var i = 0; i < 1000; i++) {
      expect(r.advance(1 << 28), inInclusiveRange(0, 5));
    }
  });
}
