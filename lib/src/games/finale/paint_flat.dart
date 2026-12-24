import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../theme/game_colors.dart';
import 'finale_draw.dart';
import 'stage_blocks.dart';
import 'stage_merge.dart';
import 'stage_omok.dart';
import 'stage_sudoku.dart';

// 옆이나 위에서 보는 스테이지 그림: 블록, 스도쿠, 숫자 합치기, 오목.

void paintBlocks(FinaleDraw d, BlocksStage s) {
  const c = BlocksStage.cell, floor = BlocksStage.floorY;
  final view = d.view;
  final canvas = d.canvas;
  double sy(double h) => floor - h * c;
  void cell(double x, double h, Color color) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x * c + 0.75, sy(h + 1) + 0.75, c - 1.5, c - 1.5),
      const Radius.circular(1.5),
    ),
    d.fill(color),
  );

  d.background(GameColors.paper);
  // 떨어지는 줄기와 그림자
  for (final p in s.falling) {
    final tops = <int, int>{}, lows = <int, int>{};
    for (final (x, y) in p.cells) {
      tops[x] = max(tops[x] ?? -1, y);
      lows[x] = min(lows[x] ?? 99, y);
    }
    for (final x in tops.keys) {
      final l = (p.col + x) * c;
      final top = sy(p.bottom + tops[x]! + 1);
      if (top > view.top) {
        d.shade(Rect.fromLTRB(l + 1, view.top, l + c - 1, top), [
          GameColors.gray(120, 0),
          GameColors.gray(120, 0.5),
        ]);
      }
      final land = sy(p.landing + lows[x]!.toDouble());
      d.shade(Rect.fromLTRB(l + 1, sy(p.bottom + lows[x]!), l + c - 1, land), [
        GameColors.gray(150, 0.22),
        GameColors.gray(150, 0.08),
      ]);
    }
  }
  // 문과 빛
  final doorR = Rect.fromLTRB(
    (s.cols - 1.38) * c,
    sy(s.ledgeTop + 1.86),
    (s.cols - 0.45) * c,
    sy(s.ledgeTop.toDouble()),
  );
  d.light(
    [
      doorR.topLeft,
      doorR.bottomLeft,
      Offset(doorR.left - 190, doorR.bottom + 130),
      Offset(doorR.left - 190, doorR.top + 10),
    ],
    doorR.centerLeft,
    doorR.centerLeft - const Offset(190, -50),
  );
  // 쌓인 칸: 아래로 갈수록 짙게
  for (final (x, y) in s.settled) {
    // 큰 판에서는 보이는 칸만 그린다.
    if ((x + 1) * c < view.left || x * c > view.right) continue;
    if (sy(y + 1.0) > view.bottom || sy(y + 0.0) < view.top) continue;
    final g = (178 + y * 5.0).clamp(178, 224).toInt();
    cell(x.toDouble(), y.toDouble(), GameColors.gray(g));
  }
  if (view.bottom > floor) {
    d.rect(view.left, floor, view.right, view.bottom, GameColors.gray(170));
  }
  // 내려앉을 자리: 빨간 선
  for (final p in s.falling) {
    final lows = <int, int>{};
    for (final (x, y) in p.cells) {
      lows[x] = min(lows[x] ?? 99, y);
    }
    lows.forEach((x, y) {
      final ly = sy((p.landing + y).toDouble());
      d.rect(
        (p.col + x) * c + 1,
        ly - 2,
        (p.col + x + 1) * c - 1,
        ly,
        GameColors.red,
      );
    });
  }
  for (final (i, p) in s.falling.indexed) {
    for (final (x, y) in p.cells) {
      cell(
        (p.col + x).toDouble(),
        p.bottom + y,
        GameColors.gray(i == 0 ? 72 : 120),
      );
    }
  }
  d.door(doorR);
  final side = s.side;
  if (side != null) {
    final y = sy(side.row + 0.5);
    if (side.warn > 0) {
      final on = (side.warn * 6).floor().isEven;
      d.rect(
        view.left,
        y - 1,
        view.right,
        y + 1,
        GameColors.red.withValues(alpha: on ? 0.8 : 0.3),
      );
    } else {
      final l = side.dir > 0 ? side.x - 2 : side.x;
      final tail = side.dir > 0
          ? Rect.fromLTRB((l - 5) * c, y - c / 2 + 1, l * c, y + c / 2 - 1)
          : Rect.fromLTRB(
              (l + 2) * c,
              y - c / 2 + 1,
              (l + 7) * c,
              y + c / 2 - 1,
            );
      final fade = [GameColors.gray(90, 0), GameColors.gray(90, 0.4)];
      // 오른쪽에서 오는 블록은 선반 벽 뒤에 가려졌다가 나온다.
      canvas
        ..save()
        ..clipRect(
          Rect.fromLTRB(view.left, view.top, s.dropCols * c, view.bottom),
        );
      d.shade(
        tail,
        side.dir > 0 ? fade : fade.reversed.toList(),
        horizontal: true,
      );
      cell(l, side.row.toDouble(), GameColors.gray(60));
      cell(l + 1, side.row.toDouble(), GameColors.gray(60));
      canvas.restore();
    }
  }
  final hx = s.heroX * c, hy = sy(s.heroY);
  const w = 29.0;
  d.ghosts(s, w, center: const Offset(0, -w * 0.8));
  final air = (s.heroY - s.heroY.roundToDouble()).abs() > 0.06;
  final lean = s.moving ? (air ? -0.38 : 0.12) * s.facing : 0.0;
  for (final off in s.lap == 3 ? const [-1, 0, 1] : const [0]) {
    d.heroSide(
      hx + off * s.cols * c,
      hy,
      w,
      facing: s.facing,
      lean: lean,
      stretch: (s.moving ? 0.08 : 0) + 0.26 * s.squash,
      stride: s.moving ? s.time * 22 : null,
    );
  }
  // 어둠
  final dy = sy(s.dark);
  if (dy < view.bottom) {
    d
      ..debris(
        Rect.fromLTRB(view.left, dy - 46, view.right, dy + 4),
        s.time,
        count: 44,
        size: 11,
      )
      ..rect(view.left, dy, view.right, view.bottom, GameColors.nightSoft)
      ..rect(view.left, dy - 1, view.right, dy + 2, GameColors.red);
  }
}

final Expando<(int, ui.Picture)> _mazePictures = Expando();

void paintSudoku(FinaleDraw d, SudokuStage s) {
  const c = SudokuStage.cell, left = SudokuStage.left, top = SudokuStage.top;
  final view = d.view;
  final canvas = d.canvas;
  Rect cellRect(Cell p) => Rect.fromLTWH(left + p.$1 * c, top + p.$2 * c, c, c);

  d.background(GameColors.paper);
  // 숫자 벽은 바뀔 때만 다시 그린다.
  var cached = _mazePictures[s];
  if (cached == null || cached.$1 != s.wallRevision) {
    cached?.$2.dispose();
    final recorder = ui.PictureRecorder();
    final p = FinaleDraw(Canvas(recorder), view);
    p.rect(left, top, left + s.cols * c, top + s.rows * c, GameColors.white);
    for (var y = 0; y < s.rows; y++) {
      for (var x = 0; x < s.cols; x++) {
        if (!s.isWall((x, y))) continue;
        final r = cellRect((x, y));
        p.canvas.drawRRect(
          RRect.fromRectAndRadius(r.deflate(0.75), const Radius.circular(2)),
          p.fill(GameColors.gray(226)),
        );
        p.text(
          '${s.digitAt((x, y))}',
          r.center,
          11.5,
          GameColors.gray(64),
          weight: FontWeight.w500,
        );
      }
    }
    cached = (s.wallRevision, recorder.endRecording());
    _mazePictures[s] = cached;
  }
  canvas.drawPicture(cached.$2);
  // 아래로 갈수록 어둑하게
  d.shade(Rect.fromLTRB(view.left, 430 + s.camY, view.right, view.bottom), [
    GameColors.gray(60, 0),
    GameColors.gray(60, 0.42),
  ]);
  // 바뀔 벽
  final shift = s.shift;
  if (shift != null) {
    final on = (shift.warn * 7).floor().isEven;
    canvas
      ..drawRect(
        cellRect(shift.close).deflate(1.5),
        d.line(GameColors.red.withValues(alpha: on ? 1 : 0.35), 2),
      )
      ..drawRect(
        cellRect(shift.open).deflate(1),
        d.fill(GameColors.white.withValues(alpha: on ? 0.9 : 0.4)),
      );
  }
  // 메워진 길
  for (final p in s.dark) {
    if (!view.overlaps(cellRect(p))) continue;
    canvas.drawRect(cellRect(p).inflate(0.3), d.fill(GameColors.night));
    d.text(
      '${s.digitAt(p)}',
      cellRect(p).center,
      11.5,
      GameColors.gray(130),
      weight: FontWeight.w500,
    );
  }
  final f = s.front.floor();
  if (f >= 0 && f + 1 < s.trail.length) {
    final a = s.trail[f], b = s.trail[f + 1];
    final r = cellRect(b);
    final t = s.front - f;
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    if (dx.abs() + dy.abs() == 1) {
      final part = dx != 0
          ? Rect.fromLTRB(
              dx > 0 ? r.left : r.right - c * t,
              r.top,
              dx > 0 ? r.left + c * t : r.right,
              r.bottom,
            )
          : Rect.fromLTRB(
              r.left,
              dy > 0 ? r.top : r.bottom - c * t,
              r.right,
              dy > 0 ? r.top + c * t : r.bottom,
            );
      canvas.drawRect(part, d.fill(GameColors.night));
      final edge = dx != 0
          ? Rect.fromCenter(
              center: Offset(dx > 0 ? part.right : part.left, r.center.dy),
              width: 3,
              height: c,
            )
          : Rect.fromCenter(
              center: Offset(r.center.dx, dy > 0 ? part.bottom : part.top),
              width: c,
              height: 3,
            );
      canvas.drawRect(edge, d.fill(GameColors.red));
    }
  }
  final (hx, hy) = s.heroAt;
  void drawDoor() {
    final r = cellRect(s.door);
    d.door(Rect.fromLTRB(r.left + 1, r.top - 12, r.right - 1, r.bottom));
  }

  d.ghosts(s, 14);
  // 지금 갈 수 있는 갈림길을 옅게 알린다.
  d.heroTop(Offset(hx, hy), 14.5);
  final sight = s.sight;
  if (sight != null) {
    final center = Offset(hx, hy);
    // 처음 연습 시간에는 판 전체가 보이다가 서서히 어두워진다.
    final k = s.inGrace ? (s.time / 5) : 1.0;
    d.shade(Rect.fromLTRB(view.left, top - 26, view.right, top), [
      GameColors.gray(22, 0),
      GameColors.gray(22, 0.985 * k),
    ]);
    canvas.drawRect(
      Rect.fromLTRB(view.left, top, view.right, view.bottom),
      Paint()
        ..shader = RadialGradient(
          colors: [
            GameColors.night.withValues(alpha: 0),
            GameColors.night.withValues(alpha: 0),
            GameColors.night.withValues(alpha: 0.985 * k),
          ],
          stops: const [0, 0.62, 1],
        ).createShader(Rect.fromCircle(center: center, radius: sight * c)),
    );
  }
  drawDoor();
}

void paintMerge(FinaleDraw d, MergeStage s) {
  final view = d.view;
  final canvas = d.canvas;
  d.background(GameColors.paper);
  final grid = d.line(GameColors.gray(224), 1);
  for (var x = 98.25; x < view.right; x += 98.25) {
    canvas.drawLine(Offset(x, view.top), Offset(x, view.bottom), grid);
  }
  for (var y = 58.0; y < view.bottom; y += 98.25) {
    canvas.drawLine(Offset(view.left, y), Offset(view.right, y), grid);
  }
  final door = Rect.fromCenter(
    center: Offset(s.doorX, MergeStage.doorY),
    width: 45,
    height: 73,
  );
  if (s.open) {
    d.light(
      [
        door.bottomLeft,
        door.bottomRight,
        Offset(door.right + 70, door.bottom + 260),
        Offset(door.left - 90, door.bottom + 260),
      ],
      door.bottomCenter,
      door.bottomCenter + const Offset(0, 260),
    );
    d.door(door);
  } else {
    canvas
      ..drawRect(door, d.fill(GameColors.gray(236)))
      ..drawRect(door, d.line(GameColors.gray(170), 1.5));
    d.text('${s.goal}', door.center, 19, GameColors.gray(90));
  }
  for (final (x, y) in s.halvers) {
    final r = Rect.fromCenter(
      center: Offset(x, y),
      width: MergeStage.halverSize,
      height: MergeStage.halverSize,
    );
    canvas
      ..drawRect(r, d.fill(GameColors.gray(214)))
      ..drawRect(r.deflate(4), d.line(GameColors.gray(120), 1.5));
    d.text('÷2', r.center, 20, GameColors.gray(70));
  }
  final sorted = [...s.tiles]..sort((a, b) => a.value.compareTo(b.value));
  for (final t in sorted) {
    final size = s.sizeOf(t);
    canvas
      ..save()
      ..translate(t.x, t.y)
      ..rotate(t.angle);
    final r = Rect.fromCenter(center: Offset.zero, width: size, height: size);
    if (t.value < s.value) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(1.5)),
        d.fill(GameColors.gray(224)),
      );
      d.text('${t.value}', Offset.zero, size * 0.4, GameColors.gray(110));
    } else if (t.value == s.value) {
      canvas
        ..drawRect(r, d.fill(GameColors.white))
        ..drawRect(r, d.line(GameColors.ink, 2));
      d.text(
        '${t.value}',
        Offset.zero,
        size * (t.value > 999 ? 0.34 : 0.42),
        GameColors.ink,
      );
    } else {
      canvas
        ..drawRect(
          r.shift(const Offset(6, 8)),
          d.fill(GameColors.gray(120, 0.18)),
        )
        ..drawRect(
          r,
          d.fill(GameColors.gray(t.value == s.value * 2 ? 134 : 74)),
        )
        // 쫓아오는 쪽 모서리의 빨간 선
        ..drawRect(
          t.vx.abs() > t.vy.abs()
              ? Rect.fromLTRB(
                  t.vx > 0 ? r.right - 3 : r.left,
                  r.top,
                  t.vx > 0 ? r.right : r.left + 3,
                  r.bottom,
                )
              : Rect.fromLTRB(
                  r.left,
                  t.vy > 0 ? r.bottom - 3 : r.top,
                  r.right,
                  t.vy > 0 ? r.bottom : r.top + 3,
                ),
          d.fill(GameColors.red),
        );
      final digits = '${t.value}'.length;
      d.text(
        '${t.value}',
        Offset.zero,
        size * (digits > 3 ? 0.36 : (digits > 2 ? 0.42 : 0.56)),
        GameColors.gray(240),
      );
    }
    canvas.restore();
  }
  final w = s.size * (1 + s.pop * 0.22);
  d
    ..ghosts(s, s.size)
    ..heroTop(Offset(s.x, s.y), w, angle: s.angle, label: '${s.value}');
}

void paintOmok(FinaleDraw d, OmokStage s) {
  final canvas = d.canvas;
  d.background(GameColors.night);
  const board = Rect.fromLTRB(
    OmokStage.left,
    OmokStage.top,
    OmokStage.right,
    OmokStage.bottom,
  );
  canvas.save();
  if (s.tilting) {
    // 기운 판은 살짝 비스듬하게 보인다(닿는 자리는 거의 그대로).
    canvas
      ..translate(board.center.dx, board.center.dy)
      ..skew(s.tiltX * 0.012, s.tiltY * 0.012)
      ..translate(-board.center.dx, -board.center.dy)
      ..drawRect(
        board.shift(Offset(s.tiltX * 7, s.tiltY * 7)),
        d.fill(GameColors.gray(96)),
      );
  }
  // 판의 두께. 여기 아래는 낭떠러지다.
  final side = Rect.fromLTWH(board.left, board.bottom, board.width, 22);
  canvas
    ..drawRect(
      side,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [GameColors.gray(138), GameColors.gray(58)],
        ).createShader(side),
    )
    ..drawRect(board, d.fill(GameColors.gray(243)));
  _omokEdge(d, s, board);
  final pen = d.line(GameColors.gray(190), 1);
  for (var c = 0; c < OmokStage.cols; c++) {
    final x = OmokStage.px(c);
    canvas.drawLine(
      Offset(x, OmokStage.py(0)),
      Offset(x, OmokStage.py(OmokStage.rows - 1)),
      pen,
    );
  }
  for (var r = 0; r < OmokStage.rows; r++) {
    final y = OmokStage.py(r);
    canvas.drawLine(
      Offset(OmokStage.px(0), y),
      Offset(OmokStage.px(OmokStage.cols - 1), y),
      pen,
    );
  }
  final door = Rect.fromLTWH(board.center.dx - 16, OmokStage.top - 1, 32, 54);
  if (s.open) {
    d.light(
      [
        door.bottomLeft,
        door.bottomRight,
        Offset(door.right + 60, door.bottom + 300),
        Offset(door.left - 60, door.bottom + 300),
      ],
      door.bottomCenter,
      door.bottomCenter + const Offset(0, 300),
    );
    canvas.drawRect(door.inflate(3), d.fill(GameColors.gray(214)));
    d.door(door);
  } else {
    canvas
      ..drawRect(door, d.fill(GameColors.gray(228)))
      ..drawRect(door, d.line(GameColors.gray(170), 1.5));
    d.text('${s.goal - s.knocked}', door.center, 17, GameColors.gray(80));
  }
  // 놓일 자리
  for (final t in s.targets) {
    final k = 1 - t.left / OmokStage.warnTime;
    final at = Offset(t.x, t.y);
    canvas
      ..drawCircle(
        at,
        OmokStage.stoneR + (1 - k) * 22,
        d.fill(GameColors.gray(60, 0.08 + k * 0.14)),
      )
      ..drawCircle(at, OmokStage.stoneR, d.line(GameColors.red, 2));
    // 내려오는 큰 돌
    _stone(
      d,
      at - Offset(0, (1 - k) * 90),
      OmokStage.stoneR * (1.9 - k * 0.9),
      0.25 + k * 0.6,
      heavy: t.heavy,
    );
  }
  final hunt = s.threat;
  if (hunt != null && !s.fell) _omokAim(d, s, hunt);
  for (final st in s.stones) {
    final o = st.out ?? 0;
    final red = st.charging || st == hunt?.stone;
    if (st.charging && st.out == null) {
      // 달려드는 뒤로 남는 잔상
      for (var k = 1; k <= 4; k++) {
        final back = Offset(st.x - st.vx * 0.035 * k, st.y - st.vy * 0.035 * k);
        if (!board.contains(back)) break;
        canvas.drawCircle(
          back,
          OmokStage.stoneR,
          d.fill(GameColors.gray(44, 0.24 - k * 0.05)),
        );
      }
    }
    _stone(
      d,
      Offset(st.x, st.y),
      OmokStage.stoneR * (1 - o * 0.7) * (1 + max(0, 0.12 - st.age) * 2),
      1 - o * 1.2,
      red: red,
      heavy: st.heavy,
    );
  }
  if (s.line.isNotEmpty) {
    final a = s.line.first, b = s.line.last;
    canvas.drawLine(
      Offset(a.$1, a.$2),
      Offset(b.$1, b.$2),
      d.line(GameColors.red, 3),
    );
  }
  final at = Offset(s.x, s.y);
  final pull = s.aim;
  if (pull != null && s.ready) {
    final (px, py) = pull;
    final len = sqrt(px * px + py * py);
    if (len > 8) {
      final end = at + Offset(px, py);
      canvas
        ..drawLine(at, end, d.line(GameColors.ink, 1.5))
        ..drawCircle(end, 9, d.fill(GameColors.gray(246)))
        ..drawCircle(end, 9, d.line(GameColors.ink, 1.5));
      // 날아가서 멈출 곳까지. 판을 벗어나면 그 끝에 빨간 표시.
      final (tx, ty) = s.landing(pull);
      final stop = Offset(tx, ty);
      final reach = (stop - at).distance;
      for (var k = 30.0; k < reach; k += 9) {
        canvas.drawCircle(
          Offset.lerp(at, stop, k / reach)!,
          1.2,
          d.fill(GameColors.ink),
        );
      }
      if (!board.contains(stop)) {
        const a = Offset(6, 6), b = Offset(6, -6);
        final red = d.line(GameColors.red, 3);
        canvas
          ..drawLine(stop - a, stop + a, red)
          ..drawLine(stop - b, stop + b, red);
      }
    }
  }
  if (s.fell) {
    // 밀려난 쪽으로 돌면서 작아진다.
    final t = min(s.after, OmokStage.fallSeconds);
    final k = 1 - t / OmokStage.fallSeconds;
    if (k > 0) {
      d.heroTop(
        at + Offset(s.vx, s.vy) * t * 0.15 + Offset(0, 160 * t * t),
        36 * k,
        angle: s.angle + t * 6 * (s.vx < 0 ? -1 : 1),
      );
    }
    canvas.restore();
    return;
  }
  d
    ..ghosts(s, 34)
    ..heroTop(at, 36, angle: s.angle);
  canvas.restore();
}

/// 떨어질 것 같은 가장자리를 빨갛게 칠한다.
void _omokEdge(FinaleDraw d, OmokStage s, Rect board) {
  final to = s.fell ? (s.x, s.y) : s.danger;
  if (to == null) return;
  final (x, y) = to;
  final pen = d.line(GameColors.red, 4)..strokeCap = StrokeCap.butt;
  const half = 95.0;
  if (x < board.left || x > board.right) {
    final ex = x < board.left ? board.left : board.right;
    d.canvas.drawLine(
      Offset(ex, max(board.top, y - half)),
      Offset(ex, min(board.bottom, y + half)),
      pen,
    );
  } else {
    final ey = y < board.top ? board.top : board.bottom;
    d.canvas.drawLine(
      Offset(max(board.left, x - half), ey),
      Offset(min(board.right, x + half), ey),
      pen,
    );
  }
}

/// 나를 노리는 돌의 빨간 선, 맞으면 밀려날 길의 빨간 점선.
void _omokAim(FinaleDraw d, OmokStage s, StoneAim t) {
  final canvas = d.canvas;
  final from = Offset(t.stone.x, t.stone.y), to = Offset(t.x, t.y);
  final gap = (to - from).distance;
  if (gap < 1) return;
  final dir = (to - from) / gap;
  final k = max(0.0, 1 - t.left / OmokStage.aimTime);
  // 방향이 굳으면 선이 굵어진다: 지금 비키면 피한다.
  final locked = t.left <= OmokStage.lockTime;
  if (gap > OmokStage.stoneR + 26) {
    canvas.drawLine(
      from + dir * OmokStage.stoneR,
      to - dir * 24,
      d.line(GameColors.red, locked ? 4 : 2.5),
    );
  }
  canvas.drawCircle(
    from,
    OmokStage.stoneR + 4 + (1 - k) * 16,
    d.line(GameColors.red.withValues(alpha: 0.5), 2),
  );
  final end = s.pushedTo;
  if (end == null) return;
  final stop = Offset(end.$1, end.$2);
  final reach = (stop - to).distance;
  final pen = d.line(GameColors.red, 2);
  for (var at = 26.0; at < reach; at += 11) {
    canvas.drawLine(
      Offset.lerp(to, stop, at / reach)!,
      Offset.lerp(to, stop, min(1, (at + 5) / reach))!,
      pen,
    );
  }
}

void _stone(
  FinaleDraw d,
  Offset at,
  double r,
  double alpha, {
  bool red = false,
  bool heavy = false,
}) {
  if (alpha <= 0 || r <= 0) return;
  final a = min(1.0, alpha);
  final box = Rect.fromCircle(center: at, radius: r);
  d.canvas
    ..drawCircle(
      at + Offset(r * 0.26, r * 0.32),
      r,
      d.fill(GameColors.gray(60, 0.2 * a)),
    )
    ..drawCircle(
      at,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: heavy
              ? [GameColors.gray(112, a), GameColors.gray(62, a)]
              : [GameColors.gray(255, a), GameColors.gray(222, a)],
        ).createShader(box),
    )
    ..drawCircle(
      at,
      r,
      red
          ? d.line(GameColors.red.withValues(alpha: a), 2.5)
          : d.line(GameColors.gray(44, a), 1.4),
    );
}
