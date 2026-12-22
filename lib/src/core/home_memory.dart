import 'dart:convert';

import 'game_id.dart';
import 'storage.dart';

/// 홈에서 마지막으로 본 게임 페이지를 기억한다(키 `home`).
/// 값: `{"v":1,"page":"blocks"}`. 번호가 아니라 게임 이름이라
/// 게임 순서가 바뀌어도 안전하다. 기록이 아니므로 기록 지우기와 상관없다.
class HomeMemory {
  /// 만들 때 저장소에서 한 번 읽는다.
  HomeMemory(this._storage) : _lastViewed = _read(_storage);

  static const key = 'home';
  static const version = 1;

  final GameStorage _storage;
  GameId? _lastViewed;

  /// 마지막으로 본 게임. 없거나 형식이 틀리면 null.
  GameId? get lastViewed => _lastViewed;

  static GameId? _read(GameStorage storage) {
    final raw = storage.getString(key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['v'] != version) return null;
      return GameId.tryParse(json['page']);
    } on Object {
      return null;
    }
  }

  /// 본 게임을 기억한다. 같은 값이면 쓰지 않는다.
  Future<void> setLastViewed(GameId id) async {
    if (_lastViewed == id) return;
    _lastViewed = id;
    await _storage.setString(key, jsonEncode({'v': version, 'page': id.name}));
  }
}
