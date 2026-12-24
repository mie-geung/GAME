import '../../core/format.dart';
import '../../core/records.dart';
import '../../l10n/app_localizations.dart';
import 'finale_run.dart';
import 'finale_stage.dart';
import 'stage_cards.dart';
import 'stage_last.dart';
import 'stage_merge.dart';
import 'stage_mines.dart';
import 'stage_omok.dart';
import 'stage_plane.dart';

/// 스테이지 이름(위 막대).
String stageName(AppLocalizations l, StageId id) => switch (id) {
  StageId.blocks => l.finaleBlocks,
  StageId.sudoku => l.finaleSudoku,
  StageId.mines => l.finaleMines,
  StageId.merge => l.finaleMerge,
  StageId.cards => l.finaleCards,
  StageId.omok => l.finaleOmok,
  StageId.plane => l.finalePlane,
  StageId.last => l.finaleLast,
};

/// 조작 안내 한 줄.
String stageGuide(AppLocalizations l, StageId id) => switch (id) {
  StageId.blocks => l.finaleBlocksGuide,
  StageId.sudoku => l.finaleSudokuGuide,
  StageId.mines => l.finaleMinesGuide,
  StageId.merge => l.finaleMergeGuide,
  StageId.cards => l.finaleCardsGuide,
  StageId.omok => l.finaleOmokGuide,
  StageId.plane => l.finalePlaneGuide,
  StageId.last => l.finaleLastGuide,
};

/// 그 바퀴에 새로 생긴 규칙. 1바퀴는 없음.
String? stageLapRule(AppLocalizations l, StageId id, int lap) =>
    switch ((id, lap)) {
      (StageId.blocks, 2) => l.finaleBlocksLap2,
      (StageId.blocks, 3) => l.finaleBlocksLap3,
      (StageId.blocks, 4) => l.finaleBlocksLap4,
      (StageId.blocks, 5) => l.finaleBlocksLap5,
      (StageId.sudoku, 2) => l.finaleSudokuLap2,
      (StageId.sudoku, 3) => l.finaleSudokuLap3,
      (StageId.sudoku, 4) => l.finaleSudokuLap4,
      (StageId.sudoku, 5) => l.finaleSudokuLap5,
      (StageId.mines, 2) => l.finaleMinesLap2,
      (StageId.mines, 3) => l.finaleMinesLap3,
      (StageId.mines, 4) => l.finaleMinesLap4,
      (StageId.mines, 5) => l.finaleMinesLap5,
      (StageId.merge, 2) => l.finaleMergeLap2,
      (StageId.merge, 3) => l.finaleMergeLap3,
      (StageId.merge, 4) => l.finaleMergeLap4,
      (StageId.merge, 5) => l.finaleMergeLap5,
      (StageId.cards, 2) => l.finaleCardsLap2,
      (StageId.cards, 3) => l.finaleCardsLap3,
      (StageId.cards, 4) => l.finaleCardsLap4,
      (StageId.cards, 5) => l.finaleCardsLap5,
      (StageId.omok, 2) => l.finaleOmokLap2,
      (StageId.omok, 3) => l.finaleOmokLap3,
      (StageId.omok, 4) => l.finaleOmokLap4,
      (StageId.omok, 5) => l.finaleOmokLap5,
      (StageId.plane, 2) => l.finalePlaneLap2,
      (StageId.plane, 3) => l.finalePlaneLap3,
      (StageId.plane, 4) => l.finalePlaneLap4,
      (StageId.plane, 5) => l.finalePlaneLap5,
      (StageId.last, 2) => l.finaleLastLap2,
      (StageId.last, 3) => l.finaleLastLap3,
      (StageId.last, 4) => l.finaleLastLap4,
      (StageId.last, 5) => l.finaleLastLap5,
      _ => null,
    };

/// 지금 얼마나 남았는지 한 줄.
String stageStatus(AppLocalizations l, FinaleStage s) => switch (s) {
  MinesStage() => l.finaleMinesStatus((s.rows - s.row - 1).clamp(1, 99)),
  MergeStage() => s.open ? l.finaleOpenStatus : l.finaleMergeStatus(s.goal),
  CardsStage() => l.finaleCardsStatus(s.rows - s.row),
  OmokStage() =>
    s.open ? l.finaleOpenStatus : l.finaleOmokStatus(s.knocked, s.goal),
  PlaneStage() => l.finalePlaneStatus((s.length - s.time).ceil().clamp(0, 99)),
  LastStage() => l.finaleLastStatus((s.round + 1).clamp(1, s.rounds), s.rounds),
  _ => s.id == StageId.sudoku ? l.finaleSudokuStatus : l.finaleBlocksStatus,
};

/// 위 막대 아래 글: 처음엔 안내(2바퀴부터는 새 규칙), 그 뒤엔 남은 것.
String stageLine(AppLocalizations l, FinaleStage s) => s.time < 8
    ? (stageLapRule(l, s.id, s.lap) ?? stageGuide(l, s.id))
    : stageStatus(l, s);

/// 바퀴×10 + 스테이지를 (바퀴, 스테이지)로. 틀린 값은 가까운 값으로.
(int, int) splitReached(int value) => (
  (value ~/ 10).clamp(1, finaleLaps),
  (value % 10).clamp(1, StageId.values.length),
);

String finaleProgressLabel(AppLocalizations l, int value) {
  final (lap, stage) = splitReached(value);
  return stage > finaleDoors
      ? l.progressStageLast(lap)
      : l.progressStage(lap, stage);
}

String finaleFarthest(AppLocalizations l, int value) {
  final (lap, stage) = splitReached(value);
  return stage > finaleDoors
      ? l.finaleFarthestLast(lap)
      : l.finaleFarthest(lap, stage);
}

/// 홈: "2바퀴, 스테이지 5까지 갔어요".
String finaleHomeSummary(AppLocalizations l, GameRecord r) {
  final value = r.bucket(null).bestScore;
  if (value == null) return '';
  final (lap, stage) = splitReached(value);
  return stage > finaleDoors
      ? l.finaleReachedLast(lap)
      : l.finaleReached(lap, stage);
}

/// 기록 화면: "1바퀴 06:10 · 2바퀴 — · 3바퀴 —".
String finaleRecordSummary(AppLocalizations l, GameRecord r) => [
  for (var lap = 1; lap <= finaleLaps; lap++)
    l.finaleLapTime(lap, switch (r.named(lapBucket(lap)).bestMs) {
      final ms? => formatClock(ms),
      null => l.noRecord,
    }),
].join(dotSeparator);

/// 바퀴별 시간을 넣는 기록 칸. 1~3바퀴는 전부터 쓰던 난이도 칸 이름이라
/// 바꾸지 않는다.
String lapBucket(int lap) =>
    const ['easy', 'normal', 'hard', 'lap4', 'lap5'][lap - 1];

/// 고르기 화면에서 이어서 시작할 바퀴. 고르기가 열리는 3바퀴 뒤로 아직
/// 끝내지 않은 첫 바퀴이고, 다 끝냈으면 null.
int? nextNewLap(GameRecord r) {
  for (var lap = finalePickLaps + 1; lap <= finaleLaps; lap++) {
    if (r.named(lapBucket(lap)).bestMs == null) return lap;
  }
  return null;
}
