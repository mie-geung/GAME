import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/feedback.dart';
import 'package:game/src/core/settings.dart';
import 'package:game/src/core/storage.dart';

void main() {
  test('기본값은 소리·진동 모두 켬', () {
    final s = GameSettings(MemoryStorage());
    expect(s.sound, isTrue);
    expect(s.haptics, isTrue);
  });

  test('바꾼 값은 새로 읽어도 남는다', () async {
    final storage = MemoryStorage();
    final s = GameSettings(storage);
    var count = 0;
    s.addListener(() => count++);
    await s.setSound(false);
    await s.setHaptics(false);
    await s.setHaptics(false); // 같은 값은 알리지 않는다
    expect(count, 2);
    final again = GameSettings(storage);
    expect(again.sound, isFalse);
    expect(again.haptics, isFalse);
  });

  test('손상된 값은 기본값', () {
    for (final raw in [
      '{oops',
      '[]',
      '{"v":2,"sound":false}',
      '{"v":1,"sound":"no","haptics":0}',
    ]) {
      final s = GameSettings(MemoryStorage({'settings': raw}));
      expect(s.sound, isTrue, reason: raw);
      expect(s.haptics, isTrue, reason: raw);
    }
  });

  group('GameFeedback', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    test('켜져 있으면 진동·소리를 낸다', () async {
      final f = GameFeedback(GameSettings(MemoryStorage()));
      f.tap();
      f.place();
      f.success();
      f.error();
      await Future<void>.delayed(Duration.zero);
      final methods = calls.map((c) => c.method).toList();
      expect(methods.where((m) => m == 'HapticFeedback.vibrate'), hasLength(4));
      expect(methods, contains('SystemSound.play'));
    });

    test('꺼져 있으면 아무것도 하지 않는다', () async {
      final settings = GameSettings(MemoryStorage());
      await settings.setSound(false);
      await settings.setHaptics(false);
      final f = GameFeedback(settings);
      f.tap();
      f.place();
      f.success();
      f.error();
      await Future<void>.delayed(Duration.zero);
      expect(calls, isEmpty);
    });
  });
}
