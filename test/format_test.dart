import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/format.dart';

void main() {
  test('버전 글자: 끝이 .0이면 줄인다', () {
    expect(shortVersion('1.0.0'), '1.0');
    expect(shortVersion('1.2.0'), '1.2');
    expect(shortVersion('1.0.2'), '1.0.2');
    expect(shortVersion('2.10.0+17'), '2.10');
    expect(shortVersion('1.0'), '1.0');
    expect(shortVersion(''), '');
  });

  test('숫자 쉼표(en/ko)', () {
    expect(formatNumber(12480, 'en'), '12,480');
    expect(formatNumber(12480, 'ko'), '12,480');
    expect(formatNumber(0, 'en'), '0');
    expect(formatNumber(1234567, 'ko'), '1,234,567');
  });
}
