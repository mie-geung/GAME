import 'package:flutter/widgets.dart';

import 'finale_draw.dart';
import 'finale_stage.dart';
import 'paint_deep.dart';
import 'paint_flat.dart';
import 'stage_blocks.dart';
import 'stage_cards.dart';
import 'stage_last.dart';
import 'stage_merge.dart';
import 'stage_mines.dart';
import 'stage_omok.dart';
import 'stage_plane.dart';
import 'stage_sudoku.dart';

/// 스테이지 하나를 그린다. [view]는 화면에 보이는 세계 영역.
void paintStage(Canvas canvas, Rect view, FinaleStage stage) {
  final d = FinaleDraw(canvas, view);
  switch (stage) {
    case BlocksStage():
      paintBlocks(d, stage);
    case SudokuStage():
      paintSudoku(d, stage);
    case MinesStage():
      paintMines(d, stage);
    case MergeStage():
      paintMerge(d, stage);
    case CardsStage():
      paintCards(d, stage);
    case OmokStage():
      paintOmok(d, stage);
    case PlaneStage():
      paintPlane(d, stage);
    case LastStage():
      paintLast(d, stage);
  }
}

/// 위 막대 글자를 흰색으로 쓰는 어두운 스테이지인지.
bool isDarkStage(StageId id) => switch (id) {
  StageId.cards || StageId.omok || StageId.last => true,
  _ => false,
};
