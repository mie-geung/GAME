import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 짧은 효과음. 파일은 `assets/audio/sfx/<이름>.wav`(출처: assets/audio/CREDITS.txt).
enum Sfx {
  // 모든 게임
  tap,
  complete,
  fail,
  back,
  // 스도쿠
  number,
  wrong,
  line,
  // 블록 내리기
  rotate,
  land,
  clear,
  // 지뢰 찾기
  open,
  flag,
  mine,
  // 숫자 합치기
  slide,
  merge,
  // 솔리테어
  card,
  deal,
  shuffle,
  // 오목
  stone,
  // 비행기 슈팅
  foe(volume: 0.55),
  bomb,
  power,
  hurt,
  // 마지막 게임
  door,
  caught;

  const Sfx({this.volume = 1});

  /// 자주 겹쳐 나는 소리는 조금 작게.
  final double volume;

  String get asset => 'assets/audio/sfx/$name.wav';
}

/// 배경 음악. 파일은 `assets/audio/music/`.
enum Track {
  contemplation('contemplation'),
  novemberSnow('november_snow'),
  outThere('out_there'),
  chase('chase');

  const Track(this.file);

  final String file;

  String get asset => 'assets/audio/music/$file.m4a';
}

/// 소리를 실제로 내는 곳. 테스트는 가짜를 넣는다.
abstract interface class SoundPlayer {
  /// 효과음을 미리 읽어 두어 누르자마자 나게 한다.
  void prepare();

  void play(Sfx sfx);

  /// [tracks]를 차례로 되풀이해 튼다. 틀고 있던 곡은 그친다.
  void startMusic(List<Track> tracks);

  void pauseMusic();

  void resumeMusic();

  void stopMusic();
}

/// 휴대폰의 소리 기능을 부른다(iOS: GameSound.swift, Android: GameSound.kt).
/// 그 기능이 없는 곳(Linux 테스트 등)에서는 조용히 넘어간다.
class DeviceSoundPlayer implements SoundPlayer {
  DeviceSoundPlayer({@visibleForTesting this.channel = defaultChannel});

  static const defaultChannel = MethodChannel('app.mie.game/sound');

  /// 음악은 효과음보다 뒤에서 작게 들린다.
  static const musicVolume = 0.3;

  final MethodChannel channel;

  @override
  void prepare() => _call('prepare', {
    'sounds': {for (final s in Sfx.values) s.name: s.asset},
  });

  @override
  void play(Sfx sfx) => _call('play', {'name': sfx.name, 'volume': sfx.volume});

  @override
  void startMusic(List<Track> tracks) => _call('startMusic', {
    'tracks': [for (final t in tracks) t.asset],
    'volume': musicVolume,
  });

  @override
  void pauseMusic() => _call('pauseMusic');

  @override
  void resumeMusic() => _call('resumeMusic');

  @override
  void stopMusic() => _call('stopMusic');

  void _call(String method, [Object? arguments]) =>
      unawaited(_send(method, arguments));

  Future<void> _send(String method, Object? arguments) async {
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // 소리 기능이 없는 기기.
    } on PlatformException catch (e) {
      debugPrint('소리 오류: $method ${e.message}');
    }
  }
}
