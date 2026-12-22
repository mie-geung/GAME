import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/save_store.dart';
import 'package:game/src/core/storage.dart';

Map<String, Object?> _raw({
  Object? v = 1,
  Object? game = 'sudoku',
  Object? difficulty = 'normal',
  Object? elapsedMs = 754000,
  Object? savedAt = 1766400000000,
  Object? progress = const {'kind': 'cellsLeft', 'value': 47},
  Object? state = const {'cells': 'abc'},
}) => {
  'v': v,
  'game': game,
  'difficulty': difficulty,
  'elapsedMs': elapsedMs,
  'savedAt': savedAt,
  'progress': progress,
  'state': state,
};

void main() {
  late MemoryStorage storage;
  late SaveStore store;
  var now = 1000;

  setUp(() {
    storage = MemoryStorage();
    now = 1000;
    store = SaveStore(storage, now: () => now);
  });

  test('저장하고 다시 읽는다(왕복)', () async {
    await store.save(
      const SavedGame(
        game: GameId.sudoku,
        difficulty: Difficulty.hard,
        elapsedMs: 12345,
        progress: SaveProgress(ProgressKind.cellsLeft, 47),
        state: {
          'a': [1, 2, 3],
          'b': 'x',
        },
      ),
    );
    final s = store.load(GameId.sudoku)!;
    expect(s.game, GameId.sudoku);
    expect(s.difficulty, Difficulty.hard);
    expect(s.elapsedMs, 12345);
    expect(s.savedAt, 1000);
    expect(s.progress, const SaveProgress(ProgressKind.cellsLeft, 47));
    expect(s.state['a'], [1, 2, 3]);
    final json = jsonDecode(storage.values['save.sudoku']!) as Map;
    expect(json['v'], 1);
    expect(json['game'], 'sudoku');
  });

  test('저장하면 알린다', () async {
    var count = 0;
    store.addListener(() => count++);
    await store.save(
      const SavedGame(
        game: GameId.blocks,
        difficulty: null,
        elapsedMs: 0,
        state: {},
      ),
    );
    await store.delete(GameId.blocks);
    expect(count, 2);
    expect(store.load(GameId.blocks), isNull);
  });

  test('난이도 없는 게임은 difficulty가 null로 저장된다', () async {
    await store.save(
      const SavedGame(
        game: GameId.merge,
        difficulty: null,
        elapsedMs: 5,
        state: {},
      ),
    );
    expect(store.load(GameId.merge)!.difficulty, isNull);
  });

  final broken = <String, String>{
    '깨진 JSON': '{"v":1,',
    'JSON 배열': '[1,2]',
    'v가 2': jsonEncode(_raw(v: 2)),
    'v가 없음': jsonEncode(_raw(v: null)),
    '다른 게임': jsonEncode(_raw(game: 'mines')),
    '모르는 게임': jsonEncode(_raw(game: 'chess')),
    '모르는 난이도': jsonEncode(_raw(difficulty: 'expert')),
    '난이도 게임인데 난이도 없음': jsonEncode(_raw(difficulty: null)),
    '음수 시간': jsonEncode(_raw(elapsedMs: -1)),
    '정수 아닌 시간': jsonEncode(_raw(elapsedMs: 1.5)),
    '글자 시간': jsonEncode(_raw(elapsedMs: '10')),
    'savedAt 없음': jsonEncode(_raw(savedAt: null)),
    'state가 배열': jsonEncode(_raw(state: [1, 2])),
    'state 없음': jsonEncode(_raw(state: null)),
  };
  for (final e in broken.entries) {
    test('손상된 저장은 null이고 키를 지운다: ${e.key}', () async {
      storage.values['save.sudoku'] = e.value;
      expect(store.load(GameId.sudoku), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(storage.values.containsKey('save.sudoku'), isFalse);
    });
  }

  test('난이도 없는 게임에 난이도가 있으면 버린다', () {
    storage.values['save.blocks'] = jsonEncode(
      _raw(game: 'blocks', difficulty: 'easy'),
    );
    expect(store.load(GameId.blocks), isNull);
  });

  test('시간이 상한을 넘으면 99:59:59로 자른다', () async {
    storage.values['save.sudoku'] = jsonEncode(
      _raw(elapsedMs: maxElapsedMs + 5000),
    );
    expect(store.load(GameId.sudoku)!.elapsedMs, maxElapsedMs);
    await store.save(
      const SavedGame(
        game: GameId.blocks,
        difficulty: null,
        elapsedMs: maxElapsedMs * 2,
        state: {},
      ),
    );
    expect(store.load(GameId.blocks)!.elapsedMs, maxElapsedMs);
  });

  test('모르는 진행 종류·음수 진행은 진행만 숨긴다(저장은 유지)', () {
    storage.values['save.sudoku'] = jsonEncode(
      _raw(progress: {'kind': 'laps', 'value': 3}),
    );
    final a = store.load(GameId.sudoku);
    expect(a, isNotNull);
    expect(a!.progress, isNull);
    storage.values['save.sudoku'] = jsonEncode(
      _raw(progress: {'kind': 'score', 'value': -3}),
    );
    expect(store.load(GameId.sudoku)!.progress, isNull);
    storage.values['save.sudoku'] = jsonEncode(_raw(progress: 'x'));
    expect(store.load(GameId.sudoku)!.progress, isNull);
  });

  test('latest는 켜진 게임 가운데 savedAt이 가장 큰 것', () async {
    now = 100;
    await store.save(
      const SavedGame(
        game: GameId.sudoku,
        difficulty: Difficulty.easy,
        elapsedMs: 1,
        state: {},
      ),
    );
    now = 300;
    await store.save(
      const SavedGame(
        game: GameId.blocks,
        difficulty: null,
        elapsedMs: 2,
        state: {},
      ),
    );
    now = 200;
    await store.save(
      const SavedGame(
        game: GameId.merge,
        difficulty: null,
        elapsedMs: 3,
        state: {},
      ),
    );
    expect(store.latest(GameId.values)!.game, GameId.blocks);
    expect(store.latest([GameId.sudoku, GameId.merge])!.game, GameId.merge);
    expect(store.latest([GameId.sudoku])!.game, GameId.sudoku);
    expect(store.latest([GameId.omok]), isNull);
    expect(store.latest(const []), isNull);
  });

  test('latest는 손상된 저장을 건너뛴다', () async {
    now = 100;
    await store.save(
      const SavedGame(
        game: GameId.blocks,
        difficulty: null,
        elapsedMs: 2,
        state: {},
      ),
    );
    storage.values['save.merge'] = '{oops';
    expect(store.latest(GameId.values)!.game, GameId.blocks);
  });

  test('JSON으로 바꿀 수 없는 상태는 저장하지 않고 앱이 죽지 않는다', () async {
    await store.save(
      SavedGame(
        game: GameId.blocks,
        difficulty: null,
        elapsedMs: 2,
        state: {'bad': Object()},
      ),
    );
    expect(store.load(GameId.blocks), isNull);
  });
}
