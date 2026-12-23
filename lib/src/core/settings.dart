import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'storage.dart';

/// 효과음·음악·진동 설정. 키는 `settings`.
class GameSettings extends ChangeNotifier {
  GameSettings(this._storage) {
    _read();
  }

  static const key = 'settings';
  static const version = 1;

  final GameStorage _storage;

  bool _sound = true;
  bool _music = true;
  bool _haptics = true;

  /// 효과음(기본 켬).
  bool get sound => _sound;

  /// 배경 음악(기본 켬).
  bool get music => _music;

  /// 진동(기본 켬).
  bool get haptics => _haptics;

  void _read() {
    final raw = _storage.getString(key);
    if (raw == null) return;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?> || json['v'] != version) return;
      final sound = json['sound'];
      final haptics = json['haptics'];
      final music = json['music'];
      if (sound is bool) _sound = sound;
      // 음악 설정이 없던 때 소리를 껐다면 음악도 끈 채로 둔다.
      _music = music is bool ? music : _sound;
      if (haptics is bool) _haptics = haptics;
    } on Object {
      // 형식 오류면 기본값을 쓴다.
    }
  }

  Future<void> setSound(bool value) async {
    if (_sound == value) return;
    _sound = value;
    notifyListeners();
    await _write();
  }

  Future<void> setMusic(bool value) async {
    if (_music == value) return;
    _music = value;
    notifyListeners();
    await _write();
  }

  Future<void> setHaptics(bool value) async {
    if (_haptics == value) return;
    _haptics = value;
    notifyListeners();
    await _write();
  }

  Future<void> _write() => _storage.setString(
    key,
    jsonEncode({
      'v': version,
      'sound': _sound,
      'music': _music,
      'haptics': _haptics,
    }),
  );
}
