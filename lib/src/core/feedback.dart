import 'dart:async';

import 'package:flutter/services.dart';

import 'settings.dart';
import 'sound.dart';

/// 진동과 효과음을 한 곳에서 낸다. 설정이 꺼져 있으면 아무것도 하지 않는다.
/// (옛 Material `Feedback` 클래스와 이름이 겹치지 않게 `GameFeedback`이다.)
///
/// 부르는 쪽이 어울리는 [Sfx]를 고른다. null이면 진동만 한다.
class GameFeedback {
  GameFeedback(this._settings, this._player);

  final GameSettings _settings;
  final SoundPlayer _player;

  /// 가벼운 누름(버튼, 칸 고르기).
  void tap([Sfx? sfx = Sfx.tap]) {
    if (_settings.haptics) unawaited(HapticFeedback.selectionClick());
    sound(sfx);
  }

  /// 무언가를 놓았을 때(숫자 넣기, 블록 놓기, 돌 두기).
  void place(Sfx? sfx) {
    if (_settings.haptics) unawaited(HapticFeedback.lightImpact());
    sound(sfx);
  }

  /// 이겼거나 다 풀었을 때.
  void success([Sfx? sfx = Sfx.complete]) {
    if (_settings.haptics) unawaited(HapticFeedback.mediumImpact());
    sound(sfx);
  }

  /// 틀렸거나 졌을 때.
  void error([Sfx? sfx = Sfx.fail]) {
    if (_settings.haptics) unawaited(HapticFeedback.heavyImpact());
    sound(sfx);
  }

  /// 진동 없이 소리만.
  void sound(Sfx? sfx) {
    if (sfx != null && _settings.sound) _player.play(sfx);
  }
}
