import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/home_memory.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/storage.dart';

/// 쓰기 횟수를 세는 저장소.
class _CountingStorage extends MemoryStorage {
  int writes = 0;

  @override
  Future<void> setString(String key, String value) {
    writes++;
    return super.setString(key, value);
  }
}

void main() {
  test('저장이 없으면 null', () {
    expect(HomeMemory(MemoryStorage()).lastViewed, isNull);
  });

  test('쓰고 새로 만들어 다시 읽으면 같은 값(게임 이름으로 저장)', () async {
    final storage = MemoryStorage();
    final memory = HomeMemory(storage);
    await memory.setLastViewed(GameId.solitaire);
    expect(memory.lastViewed, GameId.solitaire);
    expect(jsonDecode(storage.values['home']!), {'v': 1, 'page': 'solitaire'});
    expect(HomeMemory(storage).lastViewed, GameId.solitaire);
  });

  test('형식이 틀리면 null(v:2·JSON 아님·모르는 id·숫자·목록)', () {
    for (final raw in [
      jsonEncode({'v': 2, 'page': 'blocks'}),
      jsonEncode({'page': 'blocks'}),
      'not json',
      '',
      jsonEncode({'v': 1, 'page': 'chess'}),
      jsonEncode({'v': 1, 'page': 2}),
      jsonEncode({'v': 1}),
      jsonEncode(['blocks']),
      '3',
      'null',
    ]) {
      expect(
        HomeMemory(MemoryStorage({'home': raw})).lastViewed,
        isNull,
        reason: raw,
      );
    }
  });

  test('형식이 틀린 값은 다음 쓰기가 덮는다', () async {
    final storage = MemoryStorage({'home': 'broken'});
    await HomeMemory(storage).setLastViewed(GameId.omok);
    expect(HomeMemory(storage).lastViewed, GameId.omok);
  });

  test('같은 값을 두 번 쓰면 한 번만 쓴다', () async {
    final storage = _CountingStorage();
    final memory = HomeMemory(storage);
    await memory.setLastViewed(GameId.mines);
    await memory.setLastViewed(GameId.mines);
    expect(storage.writes, 1);
    await memory.setLastViewed(GameId.merge);
    expect(storage.writes, 2);
  });

  test('기록 지우기(clearAll)는 home 키를 건드리지 않는다', () async {
    final storage = MemoryStorage();
    await HomeMemory(storage).setLastViewed(GameId.blocks);
    await RecordsStore(storage).clearAll();
    expect(HomeMemory(storage).lastViewed, GameId.blocks);
  });
}
