import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/storage.dart';

GameResult _r(
  GameOutcome o, {
  GameId game = GameId.sudoku,
  Difficulty? d = Difficulty.normal,
  int ms = 1000,
  int? score,
  int? tile,
  int? moves,
}) => GameResult(
  game: game,
  difficulty: d,
  outcome: o,
  elapsedMs: ms,
  score: score,
  maxTile: tile,
  moves: moves,
);

void main() {
  group('applyResult (갱신 규칙)', () {
    test('첫 승리는 played·wins를 올리고 최고 기록이다', () {
      final u = applyResult(
        RecordBucket.empty,
        _r(GameOutcome.won, ms: 252000),
      );
      expect(u.after.played, 1);
      expect(u.after.wins, 1);
      expect(u.after.bestMs, 252000);
      expect(u.isNewBest, isTrue);
    });

    test('더 빠르면 최고 기록, 같은 시간은 아니다', () {
      const before = RecordBucket(played: 1, wins: 1, bestMs: 5000);
      final faster = applyResult(before, _r(GameOutcome.won, ms: 4999));
      expect(faster.after.bestMs, 4999);
      expect(faster.isNewBest, isTrue);
      final same = applyResult(before, _r(GameOutcome.won, ms: 5000));
      expect(same.after.bestMs, 5000);
      expect(same.isNewBest, isFalse);
      final slower = applyResult(before, _r(GameOutcome.won, ms: 9000));
      expect(slower.after.bestMs, 5000);
      expect(slower.isNewBest, isFalse);
      expect(slower.after.played, 2);
    });

    test('진 판의 시간은 기록하지 않는다', () {
      final u = applyResult(RecordBucket.empty, _r(GameOutcome.lost, ms: 1));
      expect(u.after.losses, 1);
      expect(u.after.played, 1);
      expect(u.after.bestMs, isNull);
      expect(u.isNewBest, isFalse);
    });

    test('비긴 판', () {
      final u = applyResult(RecordBucket.empty, _r(GameOutcome.draw));
      expect(u.after.draws, 1);
      expect(u.after.wins, 0);
      expect(u.after.bestMs, isNull);
    });

    test('점수 게임 끝(ended): 승패 없이 최고 점수·가장 큰 수', () {
      final u = applyResult(
        RecordBucket.empty,
        _r(GameOutcome.ended, d: null, score: 8420, tile: 512),
      );
      expect(u.after.played, 1);
      expect(u.after.wins + u.after.losses + u.after.draws, 0);
      expect(u.after.bestScore, 8420);
      expect(u.after.bestTile, 512);
      expect(u.after.bestMs, isNull);
      expect(u.isNewBest, isTrue);
      final lower = applyResult(
        u.after,
        _r(GameOutcome.ended, d: null, score: 100, tile: 1024),
      );
      expect(lower.after.bestScore, 8420);
      expect(lower.after.bestTile, 1024);
      expect(lower.isNewBest, isFalse);
    });

    test('점수 0은 최고 기록이 아니다', () {
      final u = applyResult(
        RecordBucket.empty,
        _r(GameOutcome.ended, d: null, score: 0),
      );
      expect(u.after.bestScore, 0);
      expect(u.isNewBest, isFalse);
      final next = applyResult(
        u.after,
        _r(GameOutcome.ended, d: null, score: 10),
      );
      expect(next.isNewBest, isTrue);
    });

    test('진 판의 점수는 최고 점수에 들지 않는다', () {
      final u = applyResult(
        RecordBucket.empty,
        _r(GameOutcome.lost, score: 999),
      );
      expect(u.after.bestScore, isNull);
    });

    test('이긴 판만 가장 적은 이동 수', () {
      final won = applyResult(
        RecordBucket.empty,
        _r(GameOutcome.won, moves: 120),
      );
      expect(won.after.fewestMoves, 120);
      final more = applyResult(won.after, _r(GameOutcome.won, moves: 130));
      expect(more.after.fewestMoves, 120);
      final lost = applyResult(won.after, _r(GameOutcome.lost, moves: 10));
      expect(lost.after.fewestMoves, 120);
    });

    test('숫자는 2³¹-1로 자른다', () {
      const before = RecordBucket(played: maxRecordValue);
      final u = applyResult(
        before,
        _r(GameOutcome.ended, d: null, score: maxRecordValue * 4),
      );
      expect(u.after.played, maxRecordValue);
      expect(u.after.bestScore, maxRecordValue);
      final neg = applyResult(RecordBucket.empty, _r(GameOutcome.won, ms: -5));
      expect(neg.after.bestMs, 0);
    });
  });

  group('RecordsStore', () {
    late MemoryStorage storage;
    late RecordsStore store;

    setUp(() {
      storage = MemoryStorage();
      store = RecordsStore(storage);
    });

    test('난이도별 버킷과 last', () async {
      await store.submit(
        _r(GameOutcome.won, d: Difficulty.easy, ms: 171000),
        perDifficulty: true,
      );
      await store.submit(
        _r(GameOutcome.won, d: Difficulty.normal, ms: 252000),
        perDifficulty: true,
      );
      final rec = store.of(GameId.sudoku);
      expect(rec.last, Difficulty.normal);
      expect(rec.bucket(Difficulty.easy).bestMs, 171000);
      expect(rec.bucket(Difficulty.normal).bestMs, 252000);
      expect(rec.bucket(Difficulty.hard).isEmpty, isTrue);
      expect(rec.bucket(null).isEmpty, isTrue);
    });

    test('난이도가 있어도 perDifficulty가 false면 all 버킷(오목)', () async {
      await store.submit(
        _r(GameOutcome.won, game: GameId.omok, d: Difficulty.hard),
        perDifficulty: false,
      );
      await store.submit(
        _r(GameOutcome.lost, game: GameId.omok, d: Difficulty.easy),
        perDifficulty: false,
      );
      final rec = store.of(GameId.omok);
      expect(rec.bucket(null).wins, 1);
      expect(rec.bucket(null).losses, 1);
      expect(rec.bucket(null).played, 2);
      expect(rec.last, Difficulty.easy);
      final json = jsonDecode(storage.values['records.omok']!) as Map;
      expect((json['b'] as Map).keys, ['all']);
    });

    test('submit은 before·after·isNewBest를 돌려주고 알린다', () async {
      var count = 0;
      store.addListener(() => count++);
      final u = await store.submit(
        _r(GameOutcome.won, ms: 100),
        perDifficulty: true,
      );
      expect(u.before.isEmpty, isTrue);
      expect(u.after.wins, 1);
      expect(u.isNewBest, isTrue);
      expect(count, 1);
    });

    test('clearAll은 기록만 지우고 저장·설정은 그대로 둔다', () async {
      storage.values['save.sudoku'] = 'keep';
      storage.values['settings'] = 'keep';
      for (final id in GameId.values) {
        await store.submit(
          _r(GameOutcome.won, game: id, d: null),
          perDifficulty: false,
        );
      }
      expect(
        storage.values.keys.where((k) => k.startsWith('records.')),
        hasLength(GameId.values.length),
      );
      await store.clearAll();
      expect(
        storage.values.keys.where((k) => k.startsWith('records.')),
        isEmpty,
      );
      expect(storage.values['save.sudoku'], 'keep');
      expect(storage.values['settings'], 'keep');
      expect(store.of(GameId.sudoku).isEmpty, isTrue);
    });

    test('손상된 기록은 빈 기록으로 읽고 다음 결과로 고쳐진다', () async {
      for (final raw in ['{oops', '[1]', '{"v":2,"b":{}}', '{"v":1,"b":[]}']) {
        storage.values['records.sudoku'] = raw;
        expect(store.of(GameId.sudoku).isEmpty, isTrue, reason: raw);
      }
      await store.submit(_r(GameOutcome.won), perDifficulty: true);
      expect(store.of(GameId.sudoku).bucket(Difficulty.normal).wins, 1);
    });

    test('음수·형식 오류 버킷은 빈 버킷, 성한 버킷은 남는다', () {
      storage.values['records.sudoku'] = jsonEncode({
        'v': 1,
        'last': 'easy',
        'b': {
          'easy': {'wins': -1, 'losses': 0, 'draws': 0, 'played': 1},
          'normal': {
            'wins': 1,
            'losses': 0,
            'draws': 0,
            'played': 1,
            'bestMs': 'fast',
          },
          'hard': {
            'wins': 2,
            'losses': 1,
            'draws': 0,
            'played': 3,
            'bestMs': 90000,
          },
          'weird': {'wins': 1, 'losses': 0, 'draws': 0, 'played': 1},
        },
      });
      final rec = store.of(GameId.sudoku);
      expect(rec.last, Difficulty.easy);
      expect(rec.bucket(Difficulty.easy).isEmpty, isTrue);
      expect(rec.bucket(Difficulty.normal).isEmpty, isTrue);
      expect(rec.bucket(Difficulty.hard).bestMs, 90000);
      expect(rec.buckets.keys, ['hard']);
    });
  });
}
