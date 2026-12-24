import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'difficulty.dart';
import 'game_id.dart';
import 'storage.dart';

/// 기록 형식 버전.
const int recordsVersion = 1;

/// 기록 숫자의 최댓값(2³¹-1).
const int maxRecordValue = 0x7FFFFFFF;

/// 난이도별로 나누지 않는 게임의 버킷 이름.
const String allBucket = 'all';

/// 한 판이 어떻게 끝났는지.
enum GameOutcome {
  won,
  lost,
  draw,

  /// 점수 게임의 끝(승패 없음)
  ended,
}

/// 끝난 판 하나의 결과.
@immutable
class GameResult {
  const GameResult({
    required this.game,
    required this.outcome,
    required this.elapsedMs,
    this.difficulty,
    this.bucket,
    this.score,
    this.maxTile,
    this.moves,
  });

  final GameId game;
  final Difficulty? difficulty;

  /// 난이도 대신 쓸 버킷 이름(Unknown의 바퀴). null이면 난이도를 따른다.
  final String? bucket;
  final GameOutcome outcome;
  final int elapsedMs;
  final int? score;
  final int? maxTile;
  final int? moves;
}

int _clampValue(int v) => v < 0 ? 0 : (v > maxRecordValue ? maxRecordValue : v);

/// 한 난이도(또는 `all`)의 기록.
@immutable
class RecordBucket {
  const RecordBucket({
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.played = 0,
    this.bestMs,
    this.bestScore,
    this.bestTile,
    this.fewestMoves,
  });

  static const empty = RecordBucket();

  final int wins, losses, draws, played;
  final int? bestMs, bestScore, bestTile, fewestMoves;

  bool get isEmpty => played == 0;

  Map<String, Object?> toJson() => {
    'wins': wins,
    'losses': losses,
    'draws': draws,
    'played': played,
    'bestMs': bestMs,
    'bestScore': bestScore,
    'bestTile': bestTile,
    'fewestMoves': fewestMoves,
  };

  /// 버킷 하나를 읽는다. 음수·형식 오류면 null(빈 버킷으로 다룬다).
  static RecordBucket? tryParse(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    int? count(String key) {
      final v = raw[key];
      if (v is! int || v < 0) return null;
      return _clampValue(v);
    }

    // 없는 값(null)은 괜찮고, 있는데 틀린 값이면 버킷 전체를 버린다.
    bool bad = false;
    int? optional(String key) {
      final v = raw[key];
      if (v == null) return null;
      if (v is! int || v < 0) {
        bad = true;
        return null;
      }
      return _clampValue(v);
    }

    final wins = count('wins');
    final losses = count('losses');
    final draws = count('draws');
    final played = count('played');
    final bucket = RecordBucket(
      wins: wins ?? 0,
      losses: losses ?? 0,
      draws: draws ?? 0,
      played: played ?? 0,
      bestMs: optional('bestMs'),
      bestScore: optional('bestScore'),
      bestTile: optional('bestTile'),
      fewestMoves: optional('fewestMoves'),
    );
    if (wins == null || losses == null || draws == null || played == null) {
      return null;
    }
    return bad ? null : bucket;
  }

  @override
  bool operator ==(Object other) =>
      other is RecordBucket &&
      other.wins == wins &&
      other.losses == losses &&
      other.draws == draws &&
      other.played == played &&
      other.bestMs == bestMs &&
      other.bestScore == bestScore &&
      other.bestTile == bestTile &&
      other.fewestMoves == fewestMoves;

  @override
  int get hashCode => Object.hash(
    wins,
    losses,
    draws,
    played,
    bestMs,
    bestScore,
    bestTile,
    fewestMoves,
  );
}

/// 게임 하나의 기록 전체.
@immutable
class GameRecord {
  const GameRecord({this.last, this.buckets = const {}});

  static const empty = GameRecord();

  /// 마지막으로 결과가 난 난이도.
  final Difficulty? last;

  /// 버킷 이름(`easy|normal|hard|lap4|lap5|all`) → 기록.
  final Map<String, RecordBucket> buckets;

  /// [d]의 버킷. null이면 `all`. 없으면 빈 버킷.
  RecordBucket bucket(Difficulty? d) => named(d?.name ?? allBucket);

  /// 이름이 [name]인 버킷. 없으면 빈 버킷.
  RecordBucket named(String name) => buckets[name] ?? RecordBucket.empty;

  bool get isEmpty => buckets.values.every((b) => b.isEmpty);

  Map<String, Object?> toJson() => {
    'v': recordsVersion,
    'last': last?.name,
    'b': {for (final e in buckets.entries) e.key: e.value.toJson()},
  };

  static const _bucketNames = {
    'easy',
    'normal',
    'hard',
    'lap4',
    'lap5',
    allBucket,
  };

  /// 기록 글자를 읽는다. 손상이면 빈 기록.
  static GameRecord parse(String? raw) {
    if (raw == null) return empty;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return empty;
      if (json['v'] != recordsVersion) return empty;
      final b = json['b'];
      final buckets = <String, RecordBucket>{};
      if (b is Map<String, Object?>) {
        for (final e in b.entries) {
          if (!_bucketNames.contains(e.key)) continue;
          final bucket = RecordBucket.tryParse(e.value);
          if (bucket != null) buckets[e.key] = bucket;
        }
      }
      return GameRecord(
        last: Difficulty.tryParse(json['last']),
        buckets: buckets,
      );
    } on Object {
      return empty;
    }
  }
}

/// 기록을 하나 넣은 결과.
@immutable
class RecordUpdate {
  const RecordUpdate({
    required this.before,
    required this.after,
    required this.isNewBest,
  });

  final RecordBucket before, after;

  /// 가장 빠른 시간이나 최고 점수가 처음 생겼거나 더 좋아졌는지.
  final bool isNewBest;
}

/// 버킷에 결과 하나를 더한다(순수 함수, 단위 테스트로 고정).
RecordUpdate applyResult(RecordBucket before, GameResult r) {
  int inc(int v) => _clampValue(v + 1);
  int? minOf(int? a, int b) => a == null || b < a ? b : a;
  int? maxOf(int? a, int b) => a == null || b > a ? b : a;

  final elapsed = _clampValue(r.elapsedMs);
  final score = r.score == null ? null : _clampValue(r.score!);
  final tile = r.maxTile == null ? null : _clampValue(r.maxTile!);
  final moves = r.moves == null ? null : _clampValue(r.moves!);
  final won = r.outcome == GameOutcome.won;
  final scored = won || r.outcome == GameOutcome.ended;

  final after = RecordBucket(
    played: inc(before.played),
    wins: won ? inc(before.wins) : before.wins,
    losses: r.outcome == GameOutcome.lost ? inc(before.losses) : before.losses,
    draws: r.outcome == GameOutcome.draw ? inc(before.draws) : before.draws,
    bestMs: won ? minOf(before.bestMs, elapsed) : before.bestMs,
    fewestMoves: won && moves != null
        ? minOf(before.fewestMoves, moves)
        : before.fewestMoves,
    bestScore: scored && score != null
        ? maxOf(before.bestScore, score)
        : before.bestScore,
    bestTile: scored && tile != null
        ? maxOf(before.bestTile, tile)
        : before.bestTile,
  );

  final fasterTime =
      after.bestMs != null &&
      (before.bestMs == null || after.bestMs! < before.bestMs!);
  final higherScore =
      after.bestScore != null &&
      after.bestScore! > 0 &&
      (before.bestScore == null || after.bestScore! > before.bestScore!);

  return RecordUpdate(
    before: before,
    after: after,
    isNewBest: fasterTime || higherScore,
  );
}

/// 게임별 기록을 다루는 곳. 키는 `records.<gameId>`.
class RecordsStore extends ChangeNotifier {
  RecordsStore(this._storage);

  final GameStorage _storage;

  static String keyOf(GameId id) => 'records.${id.name}';

  /// 게임 하나의 기록. 없거나 손상이면 빈 기록.
  GameRecord of(GameId id) => GameRecord.parse(_storage.getString(keyOf(id)));

  /// 끝난 판의 결과를 넣는다.
  Future<RecordUpdate> submit(
    GameResult r, {
    required bool perDifficulty,
  }) async {
    final record = of(r.game);
    final name = perDifficulty
        ? r.bucket ?? r.difficulty?.name ?? allBucket
        : allBucket;
    final update = applyResult(record.buckets[name] ?? RecordBucket.empty, r);
    final next = GameRecord(
      last: r.difficulty ?? record.last,
      buckets: {...record.buckets, name: update.after},
    );
    await _storage.setString(keyOf(r.game), jsonEncode(next.toJson()));
    notifyListeners();
    return update;
  }

  /// 모든 게임의 기록을 지운다. 하던 게임(save.*)과 설정은 그대로 둔다.
  Future<void> clearAll() async {
    for (final id in GameId.values) {
      await _storage.remove(keyOf(id));
    }
    notifyListeners();
  }
}
