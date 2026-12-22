import 'dart:math';

import 'finale_stage.dart';
import 'stage_blocks.dart';
import 'stage_cards.dart';
import 'stage_last.dart';
import 'stage_merge.dart';
import 'stage_mines.dart';
import 'stage_omok.dart';
import 'stage_plane.dart';
import 'stage_sudoku.dart';

/// 바퀴 수.
const int finaleLaps = 3;

/// 위 막대 진행 줄에 보이는 스테이지 수(마지막 판은 빼고 센다).
const int finaleDoors = 7;

/// 스테이지를 새로 만든다.
FinaleStage createStage(StageId id, int lap, Random random) => switch (id) {
  StageId.blocks => BlocksStage(lap: lap, random: random),
  StageId.sudoku => SudokuStage(lap: lap, random: random),
  StageId.mines => MinesStage(lap: lap, random: random),
  StageId.merge => MergeStage(lap: lap, random: random),
  StageId.cards => CardsStage(lap: lap, random: random),
  StageId.omok => OmokStage(lap: lap, random: random),
  StageId.plane => PlaneStage(lap: lap, random: random),
  StageId.last => LastStage(lap: lap, random: random),
};

/// 어디까지 왔는지. 저장은 스테이지 단위라 이어 하면 그 스테이지 처음부터다.
class FinaleRun {
  const FinaleRun({
    this.lap = 1,
    this.stage = StageId.blocks,
    this.fails = 0,
    this.lapStart = false,
  });

  final int lap;
  final StageId stage;

  /// 이 스테이지에서 이어서 잡힌 횟수.
  final int fails;

  /// 한 바퀴를 막 끝내고 다음 바퀴를 기다리는 중인지.
  final bool lapStart;

  /// 두 번 이어서 잡히면 조금 느리게.
  double get pace => fails >= 4 ? 0.8 : (fails >= 2 ? 0.88 : 1);

  /// 1바퀴 스테이지 3 → 13. 가장 멀리 간 곳 비교에 쓴다. 마지막 판은 8.
  int get reached => lap * 10 + stage.index + 1;

  bool get isLast => stage == StageId.last;

  FinaleRun failed() => FinaleRun(lap: lap, stage: stage, fails: fails + 1);

  /// 문을 지나 다음 스테이지. 마지막 판 다음은 다음 바퀴의 처음.
  FinaleRun next() => isLast
      ? FinaleRun(lap: min(finaleLaps, lap + 1), lapStart: true)
      : FinaleRun(lap: lap, stage: StageId.values[stage.index + 1]);

  Map<String, Object?> toJson() => {
    'lap': lap,
    'stage': stage.name,
    'fails': fails,
  };

  /// 저장을 읽는다. 틀리면 null.
  static FinaleRun? fromJson(Map<String, Object?> json) {
    final lap = json['lap'], fails = json['fails'];
    if (lap is! int || lap < 1 || lap > finaleLaps) return null;
    if (fails is! int || fails < 0) return null;
    for (final s in StageId.values) {
      if (s.name == json['stage']) {
        return FinaleRun(lap: lap, stage: s, fails: min(fails, 99));
      }
    }
    return null;
  }
}
