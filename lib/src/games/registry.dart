import 'package:flutter/widgets.dart';

import '../core/difficulty.dart';
import '../core/format.dart';
import '../core/game_id.dart';
import '../core/records.dart';
import '../core/save_store.dart';
import '../l10n/app_localizations.dart';
import '../widgets/game_icons.dart';
import 'blocks/blocks_page.dart';
import 'finale/finale_page.dart';
import 'finale/finale_text.dart';
import 'merge/merge_page.dart';
import 'mines/mines_page.dart';
import 'omok/omok_page.dart';
import 'shooter/shooter_page.dart';
import 'solitaire/solitaire_page.dart';
import 'sudoku/sudoku_page.dart';

/// 게임 화면을 여는 방법.
sealed class GameLaunch {
  const GameLaunch();
}

/// 새 판. 난이도 없는 게임은 [difficulty]가 null.
class NewGame extends GameLaunch {
  const NewGame([this.difficulty]);
  final Difficulty? difficulty;
}

/// 저장된 판 이어 하기.
class ResumeGame extends GameLaunch {
  const ResumeGame(this.save);
  final SavedGame save;
}

/// 게임 하나의 정보(이름·아이콘·규칙·기록 요약·화면 만들기).
class GameInfo {
  GameInfo({
    required this.id,
    required this.name,
    required this.tagline,
    required this.rules,
    required this.buildPage,
    required this.homeSummary,
    required this.recordSummary,
    CustomPainter Function(Color color)? icon,
    this.enabled = false,
    List<Difficulty>? difficulties,
    bool? recordsPerDifficulty,
    String Function(AppLocalizations l, Difficulty d)? difficultyHint,
  }) : icon = icon ?? ((c) => LineIconPainter(iconOf(id), color: c)),
       difficulties =
           difficulties ?? (id.hasDifficulty ? Difficulty.values : const []),
       recordsPerDifficulty = recordsPerDifficulty ?? id.recordsPerDifficulty,
       difficultyHint = difficultyHint ?? ((_, _) => '');

  final GameId id;

  /// 목록에 보이는지. 아직 만들지 않은 게임은 false.
  final bool enabled;

  /// 고를 수 있는 난이도. 비면 난이도 없음.
  final List<Difficulty> difficulties;

  /// 기록을 난이도별로 모으는지(스도쿠·지뢰 찾기).
  final bool recordsPerDifficulty;

  /// 24×24 선 아이콘.
  final CustomPainter Function(Color color) icon;

  final String Function(AppLocalizations l) name;
  final String Function(AppLocalizations l) tagline;

  /// 규칙 시트의 세 줄.
  final List<String> Function(AppLocalizations l) rules;

  /// 난이도 시트(05) 오른쪽 글.
  final String Function(AppLocalizations l, Difficulty d) difficultyHint;

  /// 게임 화면 만들기.
  final Widget Function(GameLaunch launch) buildPage;

  /// 홈 목록 오른쪽 요약(빈 글자 가능).
  final String Function(AppLocalizations l, GameRecord r) homeSummary;

  /// 기록 화면(02) 둘째 줄.
  final String Function(AppLocalizations l, GameRecord r) recordSummary;

  bool get hasDifficulty => difficulties.isNotEmpty;
}

/// 난이도 이름.
String difficultyLabel(AppLocalizations l, Difficulty d) => switch (d) {
  Difficulty.easy => l.difficultyEasy,
  Difficulty.normal => l.difficultyNormal,
  Difficulty.hard => l.difficultyHard,
};

/// "스도쿠 · 보통"(난이도 없으면 이름만).
String nameWithDifficulty(AppLocalizations l, GameInfo game, Difficulty? d) {
  final name = game.name(l);
  if (d == null || !game.hasDifficulty) return name;
  return '$name$dotSeparator${difficultyLabel(l, d)}';
}

/// [games]에서 [id]를 찾는다. 없으면 null.
GameInfo? findGame(Iterable<GameInfo> games, GameId id) {
  for (final g in games) {
    if (g.id == id) return g;
  }
  return null;
}

// ---- 기록 요약 (게임별 표: 계획 B-7) ----

/// 홈: 마지막 난이도의 가장 빠른 시간 "최고 04:12".
String bestTimeSummary(AppLocalizations l, GameRecord r) {
  final ms = r.bucket(r.last).bestMs;
  return ms == null ? '' : l.summaryBest(formatClock(ms));
}

/// 기록 화면: "쉬움 02:51 · 보통 04:12 · 어려움 —".
String timesByLevel(AppLocalizations l, GameRecord r) => Difficulty.values
    .map((d) {
      final ms = r.bucket(d).bestMs;
      return l.recordLevelTime(
        difficultyLabel(l, d),
        ms == null ? l.noRecord : formatClock(ms),
      );
    })
    .join(dotSeparator);

/// 홈: 최고 점수 "최고 12,480".
String bestScoreSummary(AppLocalizations l, GameRecord r) {
  final score = r.bucket(null).bestScore;
  return score == null ? '' : l.summaryBest(formatNumber(score, l.localeName));
}

String _numberOrDash(AppLocalizations l, int? v) =>
    v == null ? l.noRecord : formatNumber(v, l.localeName);

/// 홈: "이긴 판 7".
String winsSummary(AppLocalizations l, GameRecord r) {
  final b = r.bucket(null);
  return b.isEmpty ? '' : l.summaryWins(formatNumber(b.wins, l.localeName));
}

/// 앱에 들어 있는 게임 8개. 홈과 기록 화면의 순서이고 Unknown이 맨 앞이다
/// (2026-12-23 사용자 결정). 저장과 기억은 게임 이름으로 하므로 순서를 바꿔도 된다.
/// M4부터 모두 켜져 있다(`enabled: true`).
final List<GameInfo> gameRegistry = [
  GameInfo(
    id: GameId.finale,
    name: (l) => l.finaleName,
    tagline: (l) => l.finaleTagline,
    rules: (l) => [l.finaleRule1, l.finaleRule2, l.finaleRule3],
    enabled: true,
    buildPage: (launch) => FinalePage(launch: launch),
    homeSummary: finaleHomeSummary,
    recordSummary: finaleRecordSummary,
  ),
  GameInfo(
    id: GameId.sudoku,
    name: (l) => l.sudokuName,
    tagline: (l) => l.sudokuTagline,
    rules: (l) => [l.sudokuRule1, l.sudokuRule2, l.sudokuRule3],
    difficultyHint: (l, d) => switch (d) {
      Difficulty.easy => l.sudokuHintEasy,
      Difficulty.normal => l.sudokuHintNormal,
      Difficulty.hard => l.sudokuHintHard,
    },
    enabled: true,
    buildPage: (launch) => SudokuPage(launch: launch),
    homeSummary: bestTimeSummary,
    recordSummary: timesByLevel,
  ),
  GameInfo(
    id: GameId.blocks,
    name: (l) => l.blocksName,
    tagline: (l) => l.blocksTagline,
    rules: (l) => [l.blocksRule1, l.blocksRule2, l.blocksRule3],
    enabled: true,
    buildPage: (launch) => BlocksPage(launch: launch),
    homeSummary: bestScoreSummary,
    recordSummary: (l, r) =>
        l.recordBestScore(_numberOrDash(l, r.bucket(null).bestScore)),
  ),
  GameInfo(
    id: GameId.mines,
    name: (l) => l.minesName,
    tagline: (l) => l.minesTagline,
    rules: (l) => [l.minesRule1, l.minesRule2, l.minesRule3],
    difficultyHint: (l, d) => switch (d) {
      Difficulty.easy => l.minesHintEasy,
      Difficulty.normal => l.minesHintNormal,
      Difficulty.hard => l.minesHintHard,
    },
    enabled: true,
    buildPage: (launch) => MinesPage(launch: launch),
    homeSummary: bestTimeSummary,
    recordSummary: timesByLevel,
  ),
  GameInfo(
    id: GameId.merge,
    name: (l) => l.mergeName,
    tagline: (l) => l.mergeTagline,
    rules: (l) => [l.mergeRule1, l.mergeRule2, l.mergeRule3],
    enabled: true,
    buildPage: (launch) => MergePage(launch: launch),
    homeSummary: bestScoreSummary,
    recordSummary: (l, r) {
      final b = r.bucket(null);
      return l.recordBestScoreTile(
        _numberOrDash(l, b.bestScore),
        _numberOrDash(l, b.bestTile),
      );
    },
  ),
  GameInfo(
    id: GameId.solitaire,
    name: (l) => l.solitaireName,
    tagline: (l) => l.solitaireTagline,
    rules: (l) => [l.solitaireRule1, l.solitaireRule2, l.solitaireRule3],
    enabled: true,
    buildPage: (launch) => SolitairePage(launch: launch),
    homeSummary: winsSummary,
    recordSummary: (l, r) {
      final b = r.bucket(null);
      if (b.isEmpty) return l.noRecord;
      return l.recordWinsFastest(
        formatNumber(b.wins, l.localeName),
        b.bestMs == null ? l.noRecord : formatClock(b.bestMs!),
      );
    },
  ),
  GameInfo(
    id: GameId.omok,
    name: (l) => l.omokName,
    tagline: (l) => l.omokTagline,
    rules: (l) => [l.omokRule1, l.omokRule2, l.omokRule3],
    difficultyHint: (l, d) => switch (d) {
      Difficulty.easy => l.omokHintEasy,
      Difficulty.normal => l.omokHintNormal,
      Difficulty.hard => l.omokHintHard,
    },
    enabled: true,
    buildPage: (launch) => OmokPage(launch: launch),
    homeSummary: winsSummary,
    recordSummary: (l, r) {
      final b = r.bucket(null);
      if (b.isEmpty) return l.noRecord;
      return l.recordWinsLosses(
        formatNumber(b.wins, l.localeName),
        formatNumber(b.losses, l.localeName),
      );
    },
  ),
  GameInfo(
    id: GameId.shooter,
    name: (l) => l.shooterName,
    tagline: (l) => l.shooterTagline,
    rules: (l) => [l.shooterRule1, l.shooterRule2, l.shooterRule3],
    enabled: true,
    buildPage: (launch) => ShooterPage(launch: launch),
    homeSummary: bestScoreSummary,
    recordSummary: (l, r) =>
        l.recordBestScore(_numberOrDash(l, r.bucket(null).bestScore)),
  ),
];

/// 이어 하기 카드 둘째 줄의 진행 글자("47칸 남음").
String progressLabel(AppLocalizations l, SaveProgress p) => switch (p.kind) {
  ProgressKind.cellsLeft => l.progressCellsLeft(p.value),
  ProgressKind.score => l.progressScore(formatNumber(p.value, l.localeName)),
  ProgressKind.minesLeft => l.progressMinesLeft(p.value),
  ProgressKind.cardsLeft => l.progressCardsLeft(p.value),
  ProgressKind.moves => l.progressMoves(p.value),
  ProgressKind.stage => finaleProgressLabel(l, p.value),
};
