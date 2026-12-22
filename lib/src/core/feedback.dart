import 'dart:async';

import 'package:flutter/services.dart';

import 'settings.dart';

/// 진동과 소리를 한 곳에서 낸다. 설정이 꺼져 있으면 아무것도 하지 않는다.
/// (옛 Material `Feedback` 클래스와 이름이 겹치지 않게 `GameFeedback`이다.)
class GameFeedback {
  GameFeedback(this._settings);

  final GameSettings _settings;

  /// 가벼운 누름(버튼, 칸 고르기).
  void tap() {
    if (_settings.haptics) unawaited(HapticFeedback.selectionClick());
    if (_settings.sound) unawaited(SystemSound.play(SystemSoundType.click));
  }

  /// 무언가를 놓았을 때(숫자 넣기, 블록 놓기, 돌 두기).
  void place() {
    if (_settings.haptics) unawaited(HapticFeedback.lightImpact());
  }

  /// 이겼거나 다 풀었을 때.
  void success() {
    if (_settings.haptics) unawaited(HapticFeedback.mediumImpact());
  }

  /// 틀렸거나 졌을 때.
  void error() {
    if (_settings.haptics) unawaited(HapticFeedback.heavyImpact());
  }
}
