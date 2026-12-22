import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'storage.dart';

/// 소리·진동 설정. 키는 `settings`.
class GameSettings extends ChangeNotifier {
  GameSettings(this._storage) {
    _read();
  }

  static const key = 'settings';
  static const version = 1;

  final GameStorage _storage;

  bool _sound = true;
  bool _haptics = true;

  /// 소리(기본 켬).
  bool get sound => _sound;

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
      if (sound is bool) _sound = sound;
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

  Future<void> setHaptics(bool value) async {
    if (_haptics == value) return;
    _haptics = value;
    notifyListeners();
    await _write();
  }

  Future<void> _write() => _storage.setString(
    key,
    jsonEncode({'v': version, 'sound': _sound, 'haptics': _haptics}),
  );
}
