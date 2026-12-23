import '../../core/sound.dart';
import 'finale_stage.dart';

/// 스테이지 안에서 난 일에 어울리는 소리. 원래 게임의 소리를 다시 쓴다.
/// null이면 진동만 한다.
Sfx? cueSound(StageId stage, StageCue cue) => switch ((stage, cue)) {
  (StageId.blocks || StageId.last, StageCue.place) => Sfx.land,
  (StageId.last, StageCue.success) => Sfx.clear,
  // 어둠이 한 칸씩 쫓아올 때마다 울리므로 진동만.
  (StageId.sudoku, StageCue.danger) => null,
  (StageId.sudoku, StageCue.place) => Sfx.land,
  // 탐지기: 가까울수록 빨라지는 짧은 소리, 찾으면 깃발.
  (StageId.mines, StageCue.tap) => Sfx.rotate,
  (StageId.mines, StageCue.danger) => Sfx.flag,
  (StageId.mines, StageCue.place) => Sfx.land,
  (StageId.merge, StageCue.place || StageCue.success) => Sfx.merge,
  (StageId.merge, StageCue.danger) => Sfx.hurt,
  (StageId.cards, StageCue.tap) => Sfx.card,
  (StageId.omok, StageCue.place || StageCue.success) => Sfx.stone,
  (StageId.plane, StageCue.tap) => Sfx.slide,
  (StageId.plane, StageCue.success) => Sfx.foe,
  (StageId.plane, StageCue.danger) => Sfx.hurt,
  (_, StageCue.tap) => Sfx.tap,
  (_, StageCue.place) => Sfx.land,
  (_, StageCue.success) => Sfx.complete,
  (_, StageCue.danger) => Sfx.wrong,
};
