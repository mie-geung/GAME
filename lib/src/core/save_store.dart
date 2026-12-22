import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'difficulty.dart';
import 'game_id.dart';
import 'storage.dart';

/// 저장 형식 버전.
const int saveVersion = 1;

/// 시간의 최댓값(99:59:59). 넘으면 이 값으로 자른다.
const int maxElapsedMs = 359999000;

/// 홈 이어 하기 카드 둘째 줄에 보일 작은 진행 요약의 종류.
enum ProgressKind {
  /// 스도쿠 "47칸 남음"
  cellsLeft,

  /// 블록·합치기 "8,420점"
  score,

  /// 지뢰 찾기 "지뢰 12개 남음"
  minesLeft,

  /// 솔리테어 "남은 카드 31장"
  cardsLeft,

  /// 오목 "23수"
  moves,

  /// 마지막 게임 "1바퀴, 스테이지 3"(바퀴×10 + 스테이지)
  stage;

  static ProgressKind? tryParse(Object? value) {
    for (final k in values) {
      if (k.name == value) return k;
    }
    return null;
  }
}

/// 진행 요약 한 개.
@immutable
class SaveProgress {
  const SaveProgress(this.kind, this.value);

  final ProgressKind kind;
  final int value;

  Map<String, Object?> toJson() => {'kind': kind.name, 'value': value};

  @override
  bool operator ==(Object other) =>
      other is SaveProgress && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);
}

/// 하던 게임 하나의 저장.
@immutable
class SavedGame {
  const SavedGame({
    required this.game,
    required this.difficulty,
    required this.elapsedMs,
    required this.state,
    this.savedAt = 0,
    this.progress,
  });

  final GameId game;

  /// 난이도. 난이도 없는 게임은 null.
  final Difficulty? difficulty;

  /// 지금까지 흐른 시간(ms).
  final int elapsedMs;

  /// 저장한 시각(ms). [SaveStore.save]가 채운다.
  final int savedAt;

  /// 홈 카드용 진행 요약(없어도 됨).
  final SaveProgress? progress;

  /// 게임 엔진의 `toJson()` 결과.
  final Map<String, Object?> state;

  SavedGame copyWith({int? savedAt}) => SavedGame(
    game: game,
    difficulty: difficulty,
    elapsedMs: elapsedMs,
    state: state,
    savedAt: savedAt ?? this.savedAt,
    progress: progress,
  );

  Map<String, Object?> toJson() => {
    'v': saveVersion,
    'game': game.name,
    'difficulty': difficulty?.name,
    'elapsedMs': elapsedMs,
    'savedAt': savedAt,
    if (progress != null) 'progress': progress!.toJson(),
    'state': state,
  };

  /// 저장 글자를 읽는다. 형식이 하나라도 틀리면 null.
  /// [expected]는 이 저장이 있던 키의 게임이다.
  static SavedGame? tryParse(String raw, GameId expected) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return null;
      if (json['v'] != saveVersion) return null;
      if (GameId.tryParse(json['game']) != expected) return null;

      final rawDifficulty = json['difficulty'];
      final difficulty = Difficulty.tryParse(rawDifficulty);
      if (expected.hasDifficulty) {
        if (difficulty == null) return null;
      } else if (rawDifficulty != null) {
        return null;
      }

      final elapsed = json['elapsedMs'];
      if (elapsed is! int || elapsed < 0) return null;

      final savedAt = json['savedAt'];
      if (savedAt is! int || savedAt < 0) return null;

      final state = json['state'];
      if (state is! Map<String, Object?>) return null;

      return SavedGame(
        game: expected,
        difficulty: difficulty,
        elapsedMs: elapsed > maxElapsedMs ? maxElapsedMs : elapsed,
        savedAt: savedAt,
        progress: _parseProgress(json['progress']),
        state: state,
      );
    } on Object {
      return null;
    }
  }

  /// 진행 요약은 틀려도 저장 전체를 버리지 않고 요약만 숨긴다.
  static SaveProgress? _parseProgress(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final kind = ProgressKind.tryParse(raw['kind']);
    final value = raw['value'];
    if (kind == null || value is! int || value < 0) return null;
    return SaveProgress(kind, value);
  }
}

/// 게임별 저장을 다루는 곳. 키는 `save.<gameId>`.
class SaveStore extends ChangeNotifier {
  SaveStore(this._storage, {int Function()? now})
    : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final GameStorage _storage;
  final int Function() _now;

  static String keyOf(GameId id) => 'save.${id.name}';

  /// 저장을 읽는다. 없거나 손상이면 null(손상된 값은 지운다).
  SavedGame? load(GameId id) {
    final raw = _storage.getString(keyOf(id));
    if (raw == null) return null;
    final save = SavedGame.tryParse(raw, id);
    if (save == null) {
      // 화면을 그리는 중에도 불릴 수 있어서 알림 없이 조용히 지운다.
      unawaited(_storage.remove(keyOf(id)));
    }
    return save;
  }

  /// 저장한다. 저장 시각은 지금으로 채운다.
  Future<void> save(SavedGame game) async {
    final elapsed = game.elapsedMs.clamp(0, maxElapsedMs);
    final stamped = SavedGame(
      game: game.game,
      difficulty: game.difficulty,
      elapsedMs: elapsed,
      state: game.state,
      savedAt: _now(),
      progress: game.progress,
    );
    try {
      await _storage.setString(keyOf(game.game), jsonEncode(stamped.toJson()));
    } on Object catch (e) {
      // 엔진 상태를 JSON으로 바꾸지 못해도 앱은 계속 간다.
      debugPrint('저장 실패: ${game.game.name} $e');
      return;
    }
    notifyListeners();
  }

  /// 저장을 지운다(끝난 판, 새 게임).
  Future<void> delete(GameId id) async {
    await _storage.remove(keyOf(id));
    notifyListeners();
  }

  /// [enabled] 게임의 올바른 저장 가운데 가장 최근 것.
  SavedGame? latest(Iterable<GameId> enabled) {
    SavedGame? best;
    for (final id in enabled) {
      final save = load(id);
      if (save == null) continue;
      if (best == null || save.savedAt > best.savedAt) best = save;
    }
    return best;
  }
}
