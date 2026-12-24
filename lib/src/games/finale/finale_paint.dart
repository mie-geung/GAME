import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../theme/game_colors.dart';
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
///
/// 화면보다 큰 판은 화면이 옮겨 간 만큼 밀어서 그린다. 그림은 판의 자리로
/// 그리므로 스테이지마다 따로 셈하지 않는다.
void paintStage(Canvas canvas, Rect view, FinaleStage stage) {
  final cam = Offset(stage.camX, stage.camY);
  canvas
    ..save()
    ..translate(-cam.dx, -cam.dy);
  _paint(FinaleDraw(canvas, view.shift(cam)), stage);
  canvas.restore();
  final door = stage.doorAt;
  if (door != null) {
    _doorSign(FinaleDraw(canvas, view), Offset(door.$1, door.$2) - cam);
  }
}

/// 문이 화면 밖이면 그쪽 가장자리에 작은 문과 화살표를 그린다.
void _doorSign(FinaleDraw d, Offset door) {
  final left = max(d.view.left, 0);
  final right = min(d.view.right, worldW);
  final bottom = min(d.view.bottom, worldH);
  // 문이 위 막대 아래로 보이면 표지가 문을 가리지 않게 그리지 않는다.
  if (Rect.fromLTRB(left + 8, 124, right - 8, bottom - 36).contains(door)) {
    return;
  }
  // 위쪽은 막대 글자에 가리지 않는 곳까지, 옆은 화살표가 잘리지 않는 곳까지.
  final room = Rect.fromLTRB(left + 40, 184, right - 40, bottom - 60);
  final at = Offset(
    clampD(door.dx, room.left, room.right),
    clampD(door.dy, room.top, room.bottom),
  );
  final turn = (door - at).direction;
  d.canvas
    ..drawCircle(at, 24, d.fill(GameColors.white))
    ..drawCircle(at, 24, d.line(GameColors.ink, 1.5))
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(turn);
  // 어두운 판에서도 보이게 흰 화살표에 먹색 테두리를 두른다.
  const arrow = [Offset(34, 0), Offset(25, -7), Offset(25, 7)];
  d.poly(arrow, GameColors.white);
  d.canvas.drawPath(
    Path()..addPolygon(arrow, true),
    d.line(GameColors.ink, 1.5),
  );
  d.canvas.restore();
  d.door(Rect.fromCenter(center: at, width: 12, height: 22));
}

void _paint(FinaleDraw d, FinaleStage stage) {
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
