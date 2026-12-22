import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('MemoryStorage', () {
    test('쓰고 읽고 지운다', () async {
      final s = MemoryStorage();
      expect(s.getString('a'), isNull);
      await s.setString('a', 'hello');
      expect(s.getString('a'), 'hello');
      await s.remove('a');
      expect(s.getString('a'), isNull);
    });

    test('처음 값을 받는다', () {
      final s = MemoryStorage({'k': 'v'});
      expect(s.getString('k'), 'v');
    });

    test('256KB를 넘는 값은 버린다', () {
      final big = 'x' * (maxStoredLength + 1);
      final ok = 'x' * maxStoredLength;
      final s = MemoryStorage({'big': big, 'ok': ok});
      expect(s.getString('big'), isNull);
      expect(s.getString('ok'), ok);
    });
  });

  group('PrefsStorage', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('쓰고 다시 열어도 남아 있다', () async {
      final a = await PrefsStorage.open();
      await a.setString('settings', '{"v":1}');
      final b = await PrefsStorage.open();
      expect(b.getString('settings'), '{"v":1}');
      await b.remove('settings');
      expect((await PrefsStorage.open()).getString('settings'), isNull);
    });

    test('글자가 아닌 값·너무 큰 값은 null', () async {
      SharedPreferences.setMockInitialValues({
        'num': 3,
        'big': 'x' * (maxStoredLength + 1),
      });
      final s = await PrefsStorage.open();
      expect(s.getString('num'), isNull);
      expect(s.getString('big'), isNull);
    });
  });

  group('openStorage', () {
    test('기기 저장소를 열지 못하면 메모리 저장소로 시작한다(앱이 멈추지 않음)', () async {
      final s = await openStorage(
        open: () async => throw StateError('플랫폼 오류 흉내'),
      );
      expect(s, isA<MemoryStorage>());
      await s.setString('a', 'b');
      expect(s.getString('a'), 'b');
    });

    test('열리면 그 저장소를 그대로 쓴다', () async {
      final mem = MemoryStorage({'k': 'v'});
      expect(await openStorage(open: () async => mem), same(mem));
    });

    test('기본은 기기 저장소(PrefsStorage)', () async {
      expect(await openStorage(), isA<PrefsStorage>());
    });
  });
}
