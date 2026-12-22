import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 글자 값을 키로 저장하는 곳. 앱은 기기 안에만 저장한다.
abstract interface class GameStorage {
  /// 저장된 값을 바로 읽는다(시작 때 한 번 불러둔 값). 없거나 손상이면 null.
  String? getString(String key);

  /// 값을 쓴다. 실패해도 앱이 죽지 않는다.
  Future<void> setString(String key, String value);

  /// 값을 지운다. 실패해도 앱이 죽지 않는다.
  Future<void> remove(String key);
}

/// 값 하나의 최대 크기. 이보다 크면 손상으로 보고 버린다.
const int maxStoredLength = 256 * 1024;

/// 휴대폰의 설정 저장소(shared_preferences)를 쓰는 저장소.
class PrefsStorage implements GameStorage {
  PrefsStorage._(this._prefs);

  final SharedPreferences _prefs;

  /// 앱 시작 때 한 번 연다.
  static Future<PrefsStorage> open() async {
    final prefs = await SharedPreferences.getInstance();
    return PrefsStorage._(prefs);
  }

  @override
  String? getString(String key) {
    try {
      final value = _prefs.get(key);
      if (value is! String || value.length > maxStoredLength) return null;
      return value;
    } on Object catch (e) {
      debugPrint('저장소 읽기 실패: $key $e');
      return null;
    }
  }

  @override
  Future<void> setString(String key, String value) async {
    try {
      await _prefs.setString(key, value);
    } on Object catch (e) {
      debugPrint('저장소 쓰기 실패: $key $e');
    }
  }

  @override
  Future<void> remove(String key) async {
    try {
      await _prefs.remove(key);
    } on Object catch (e) {
      debugPrint('저장소 지우기 실패: $key $e');
    }
  }
}

/// 앱 시작 때 저장소를 연다. 기기 저장소를 열지 못하면(플랫폼 오류 등)
/// 흰 화면에서 멈추지 않도록 메모리 저장소로 시작한다(이번 실행 동안만 유지).
/// [open]은 테스트에서 바꿔 넣는다.
Future<GameStorage> openStorage({Future<GameStorage> Function()? open}) async {
  try {
    return await (open ?? PrefsStorage.open)();
  } on Object catch (e) {
    debugPrint('저장소 열기 실패, 메모리로 시작: $e');
    return MemoryStorage();
  }
}

/// 메모리에만 두는 저장소(테스트용).
class MemoryStorage implements GameStorage {
  MemoryStorage([Map<String, String>? initial]) : values = {...?initial};

  /// 지금 들어 있는 값(테스트에서 확인용).
  final Map<String, String> values;

  @override
  String? getString(String key) {
    final value = values[key];
    if (value == null || value.length > maxStoredLength) return null;
    return value;
  }

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}
