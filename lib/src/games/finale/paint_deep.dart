import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../theme/game_colors.dart';
import '../solitaire/solitaire_board.dart' show SuitPainter;
import 'finale_draw.dart';
import 'finale_stage.dart';
import 'stage_cards.dart';
import 'stage_last.dart';
import 'stage_mines.dart';
import 'stage_plane.dart';

// 원근으로 깊이가 느껴지는 스테이지 그림: 지뢰 찾기, 솔리테어, 비행기, 마지막 판.

const double _cx = worldW / 2;

void paintMines(FinaleDraw d, MinesStage s) {
  final view = d.view;
  final canvas = d.canvas;
  const horizon = MinesStage.horizon;
  d
    ..background(GameColors.gray(238))
    ..shade(Rect.fromLTRB(view.left, view.top, view.right, horizon), [
      GameColors.gray(200),
      GameColors.gray(242),
    ])
    ..shade(Rect.fromLTRB(view.left, horizon, view.right, view.bottom), [
      GameColors.gray(240),
      GameColors.gray(206),
    ]);
  final near = 900 / (view.bottom - horizon);
  // 바닥 격자
  for (var l = -14; l <= 18; l++) {
    final wx = l - 0.5;
    canvas.drawLine(
      Offset(s.screenX(wx, 24), s.screenY(24)),
      Offset(s.screenX(wx, near), s.screenY(near)),
      d.line(GameColors.gray(188), 1),
    );
  }
  final first = s.viewRow.floor() - 2;
  for (var r = first; r < first + 26; r++) {
    final z = s.depthOf(r.toDouble());
    if (z < near) continue;
    canvas.drawLine(
      Offset(view.left, s.screenY(z)),
      Offset(view.right, s.screenY(z)),
      d.line(GameColors.gray(188, clampD(1.3 - z / 24, 0.15, 1)), 1),
    );
  }
  // 문까지 이어지는 빛
  final doorZ = s.depthOf(s.rows.toDouble());
  final doorX = s.screenX(2, doorZ), doorY = s.screenY(doorZ);
  final doorH = min(420.0, 520 / doorZ), doorW = doorH * 0.5;
  d.light(
    [
      Offset(doorX - doorW / 2, doorY),
      Offset(doorX + doorW / 2, doorY),
      Offset(doorX + doorW / 2 + 90, view.bottom),
      Offset(doorX - doorW / 2 - 90, view.bottom),
    ],
    Offset(doorX, doorY),
    Offset(doorX, doorY + 330),
  );

  List<Offset> quad(int r, double l) {
    final z0 = max(near * 0.8, s.depthOf(r.toDouble()));
    final z1 = s.depthOf(r + 1.0);
    return [
      Offset(s.screenX(l - 0.5, z0), s.screenY(z0)),
      Offset(s.screenX(l + 0.5, z0), s.screenY(z0)),
      Offset(s.screenX(l + 0.5, z1), s.screenY(z1)),
      Offset(s.screenX(l - 0.5, z1), s.screenY(z1)),
    ];
  }

  // 확인한 칸
  final next = s.row + 1;
  for (var r = min(s.rows - 1, next + 4); r >= max(0, s.row - 1); r--) {
    if (s.depthOf(r + 1.0) < near) continue;
    for (var l = 0; l < MinesStage.lanes; l++) {
      if (!s.scanned.contains((r, l))) continue;
      final z = s.depthOf(r + 0.5);
      if (z < 1) continue;
      final at = Offset(s.screenX(l.toDouble(), z), s.screenY(z));
      if (s.isMine(r, l)) {
        d.poly(quad(r, l.toDouble()), GameColors.red.withValues(alpha: 0.2));
        final h = 240 / z;
        canvas.drawLine(
          at,
          at - Offset(0, h),
          d.line(GameColors.ink, max(1.2, 6 / z)),
        );
        d.rect(
          at.dx,
          at.dy - h,
          at.dx + h * 0.42,
          at.dy - h * 0.72,
          GameColors.red,
        );
      } else {
        d.poly(quad(r, l.toDouble()), GameColors.gray(255, 0.55));
        final n = s.around(r, l);
        if (n > 0) {
          canvas
            ..save()
            ..translate(at.dx, at.dy)
            ..scale(1, 0.5);
          d.text(
            '$n',
            Offset.zero,
            (150 / z).roundToDouble(),
            GameColors.gray(80),
          );
          canvas.restore();
        }
      }
    }
  }
  // 한 번에 갈 수 있는 세 칸
  if (next < s.rows && !s.stepping) {
    for (var l = 0; l < MinesStage.lanes; l++) {
      if (!s.canStep(l)) continue;
      final here = l == s.detectorLane;
      final hot = here && s.signal == 5;
      canvas.drawPath(
        Path()..addPolygon(quad(next, l.toDouble()), true),
        d.line(
          hot ? GameColors.red : (here ? GameColors.ink : GameColors.gray(140)),
          here ? 2 : 1.2,
        ),
      );
    }
  }
  final walk = s.walking;
  if (walk != null) {
    final z = s.depthOf(walk.row + 0.5);
    if (z > 1) {
      final l = lerpD(walk.from.toDouble(), walk.to.toDouble(), walk.t);
      final at = Offset(s.screenX(l, z), s.screenY(z));
      canvas
        ..drawOval(
          Rect.fromCenter(center: at, width: 130 / z, height: 60 / z),
          d.fill(GameColors.red.withValues(alpha: 0.35)),
        )
        ..drawOval(
          Rect.fromCenter(
            center: at - Offset(0, 14 / z * (1 + sin(walk.t * 20))),
            width: 80 / z,
            height: 56 / z,
          ),
          d.fill(GameColors.night),
        );
    }
  }
  // 안개
  final sight = s.sight;
  if (sight != null) {
    final y1 = s.screenY(2.9 + sight);
    d
      ..rect(
        view.left,
        horizon - 40,
        view.right,
        horizon + 60,
        GameColors.gray(240),
      )
      ..shade(Rect.fromLTRB(view.left, horizon + 60, view.right, y1 + 46), [
        GameColors.gray(240),
        GameColors.gray(240, 0),
      ]);
  }
  if (sight == null || doorZ < 2.9 + sight) {
    d.door(
      Rect.fromLTRB(doorX - doorW / 2, doorY - doorH, doorX + doorW / 2, doorY),
    );
  }
  // 뒤에서 오는 폭발
  final close = clampD(1 - (s.row - s.blast - 0.4) / 4.5, 0, 1);
  final heat = 0.12 + close * 0.72;
  d.shade(
    Rect.fromLTRB(view.left, 800 - close * 250, view.right, view.bottom),
    [
      GameColors.red.withValues(alpha: 0),
      GameColors.red.withValues(alpha: heat),
    ],
  );
  d.debris(
    Rect.fromLTRB(view.left, 330, view.right, view.bottom),
    s.time * (1 + close),
    count: 6 + (close * 22).round(),
    size: 15,
  );
  // 탐지기
  if (next <= s.rows && s.isPlaying) {
    const z = 3.4;
    final at = Offset(s.screenX(s.detector, z), s.screenY(z) - 14);
    final grip = Offset(lerpD(_cx + 26, at.dx, 0.25), view.bottom);
    canvas.drawLine(at, grip, d.line(GameColors.ink, 6));
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: at + const Offset(4, 12),
          width: 74,
          height: 22,
        ),
        d.fill(GameColors.gray(60, 0.28)),
      )
      ..drawOval(
        Rect.fromCenter(center: at, width: 74, height: 26),
        d.line(GameColors.ink, 5),
      )
      ..drawOval(
        Rect.fromCenter(center: at, width: 34, height: 11),
        d.line(GameColors.ink, 2),
      );
    final box = Rect.fromCenter(
      center: Offset(lerpD(at.dx, grip.dx, 0.55), 668),
      width: 136,
      height: 74,
    );
    final signal = s.signal;
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(3)),
      d.fill(GameColors.night),
    );
    if (signal == 5) {
      d.rect(box.left, box.top, box.right, box.top + 3, GameColors.red);
    }
    final l = s.detectorLane;
    final known = s.scanned.contains((next, l)) && !s.isMine(next, l);
    d.text(
      s.scanned.contains((next, l)) && s.isMine(next, l)
          ? '!'
          : (known ? '${s.around(next, l)}' : '–'),
      Offset(box.left + 36, box.center.dy + 1),
      36,
      GameColors.white,
    );
    for (var i = 0; i < 5; i++) {
      final h = 12.0 + i * 8;
      d.rect(
        box.left + 72 + i * 10,
        box.bottom - 15 - h,
        box.left + 77 + i * 10,
        box.bottom - 15,
        i < signal
            ? (signal >= 4 ? GameColors.red : GameColors.white)
            : GameColors.gray(78),
      );
    }
  }
}

void paintCards(FinaleDraw d, CardsStage s) {
  final view = d.view;
  final canvas = d.canvas;
  d.shade(view, [GameColors.ink, GameColors.night, GameColors.gray(12)]);
  final v = s.horizon, k = s.drop;
  double zOf(double r) =>
      CardsStage.frontDepth + (r - s.viewRow) * CardsStage.rowDepth;
  double sx(double wx, double z) => _cx + wx * 170 / z;

  // 문과 길을 비추는 빛
  final endZ = max(1.2, zOf(s.rows + 1.0));
  void lane(double drop, double sign) {
    final y = v + drop / endZ;
    final w = 90 / endZ;
    d.light(
      [
        Offset(_cx - w, y),
        Offset(_cx + w, y),
        Offset(sx(0.9, 0.75), v + drop / 0.75),
        Offset(sx(-0.9, 0.75), v + drop / 0.75),
      ],
      Offset(_cx, y),
      Offset(_cx, y + 330 * sign),
      0.32,
    );
  }

  lane(k, 1);
  if (s.lap == 3) lane(-k, -1);
  final dh = clampD(230 / endZ, 26, 260), dw = dh * 0.46;
  final doorBottom = s.lap == 3 ? v + dh / 2 : v + k / endZ;
  d.door(
    Rect.fromLTRB(_cx - dw / 2, doorBottom - dh, _cx + dw / 2, doorBottom),
    outline: false,
  );

  void row(int r, List<List<PathCard>> track, double drop) {
    final z0 = zOf(r.toDouble());
    if (z0 < 0.45 || z0 > 9) return;
    final here = r == s.row;
    for (var side = 0; side < 2; side++) {
      if (r == 0 && side != s.side && s.row == 0) continue;
      if (r < s.row || (here && side != s.side)) continue;
      final card = track[r][side];
      final wx = (side * 2 - 1) * CardsStage.lane;
      final slip = here ? s.slipAt : null;
      final fall = slip == null ? 0.0 : (s.time - slip) * 260;
      final worry = here && !s.inGrace
          ? clampD(s.stood / s.patience, 0, 1)
          : 0.0;
      final shake = worry > 0.6 ? sin(s.time * 60) * (worry - 0.6) * 5 : 0.0;
      canvas
        ..save()
        ..translate(shake, fall * drop.sign);
      // 카드 두께
      final fy = v + drop / z0;
      final edge = clampD(11 / z0, 2, 12) * drop.sign;
      d.rect(
        sx(wx - 0.45, z0),
        min(fy, fy + edge),
        sx(wx + 0.45, z0),
        max(fy, fy + edge),
        GameColors.gray(135),
      );
      if (worry > 0.35) {
        d.rect(
          sx(wx - 0.45, z0),
          min(fy, fy + 4 * drop.sign),
          sx(wx + 0.45, z0),
          max(fy, fy + 4 * drop.sign),
          GameColors.red.withValues(alpha: worry),
        );
      }
      d.perspective(_cx, 170, v, drop);
      final far = clampD(1.12 - z0 * 0.09, 0.45, 1);
      final body = Rect.fromLTRB(
        wx - 0.45,
        z0,
        wx + 0.45,
        z0 + CardsStage.cardDepth,
      );
      canvas.drawRect(
        body,
        d.fill(GameColors.gray(card.faceDown ? 60 : (255 * far).round())),
      );
      if (card.faceDown) {
        canvas.drawRect(
          body.deflate(0.05),
          d.line(GameColors.gray(150), 0.012),
        );
      } else {
        final color = card.red
            ? GameColors.red
            : GameColors.gray((40 * (2 - far)).round());
        // 무늬는 깊이 방향으로 눌리지 않게 카드 비율에 맞춘다.
        canvas
          ..save()
          ..translate(
            wx + (s.lap > 1 ? 0.14 : 0),
            z0 + CardsStage.cardDepth / 2,
          )
          ..scale(0.34, -0.21);
        canvas
          ..translate(-0.5, -0.5)
          ..drawPath(SuitPainter.unitPath(card.suit), d.fill(color))
          ..restore();
        if (s.lap > 1) {
          canvas
            ..save()
            ..translate(wx - 0.24, z0 + CardsStage.cardDepth / 2)
            ..scale(0.01, -0.0085);
          d.text(
            _rank(card.rank),
            Offset.zero,
            30,
            color,
            weight: FontWeight.w700,
          );
          canvas.restore();
        }
      }
      canvas.restore();
    }
  }

  for (var r = min(s.rows, s.row + 12); r >= s.row; r--) {
    row(r, s.track, k);
    if (s.lap == 3) row(r, s.mirror, -k);
  }
  // 떨어지는 카드
  for (final c in s.dropped) {
    final t = s.time - c.at;
    if (t < 0) continue;
    final x = _cx + (c.side * 2 - 1) * (95 + t * 60);
    final y = 700 + t * 60 + t * t * 420;
    canvas
      ..save()
      ..translate(x, y)
      ..rotate((c.side * 2 - 1) * (0.5 + t * 1.6))
      ..scale(1, 0.75);
    final a = clampD(0.7 - t * 0.42, 0, 1);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: 118, height: 118),
      d.fill(GameColors.gray(170, a)),
    );
    canvas
      ..translate(-22, -22)
      ..scale(44)
      ..drawPath(
        SuitPainter.unitPath(c.card.suit),
        d.fill(
          (c.card.red ? GameColors.red : GameColors.ink).withValues(alpha: a),
        ),
      )
      ..restore();
  }
  // 주인공
  final (hx, fy) = s.heroAt;
  final hopT = clampD((s.row - s.viewRow).abs(), 0, 1);
  final up = sin(hopT * pi) * 46;
  final slip = s.slipAt == null ? 0.0 : (s.time - s.slipAt!) * 300;
  void hero(double y, double sign) {
    canvas
      ..save()
      ..translate(hx, y + slip * sign)
      ..scale(1, sign);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 50 - up * 0.3, height: 12),
      d.fill(GameColors.gray(90, 0.4)),
    );
    if (up > 6) {
      for (var i = 1; i < 4; i++) {
        d.canvas.drawRect(
          Rect.fromCenter(
            center: Offset(
              (s.viewSide - s.side) * -14.0 * i,
              -up - 28 + i * 13,
            ),
            width: 36,
            height: 36,
          ),
          d.fill(GameColors.gray(110, 0.34 - i * 0.08)),
        );
      }
    }
    d.heroSide(
      0,
      -up,
      s.lap == 3 ? 32 : 38,
      facing: s.side == 0 ? -1 : 1,
      lean: up > 6 ? (s.side == 0 ? -0.2 : 0.2) : 0,
      // 내려앉는 순간 납작해졌다 펴진다.
      stretch: s.hopping || s.row == 0
          ? 0
          : 0.28 * clampD(1 - s.stood / 0.14, 0, 1),
      stride: up > 6 ? 1.2 : null,
    );
    canvas.restore();
  }

  hero(fy, 1);
  if (s.lap == 3) hero(v - k / 1.25, -1);
}

String _rank(int r) => switch (r) {
  1 => 'A',
  11 => 'J',
  12 => 'Q',
  13 => 'K',
  _ => '$r',
};

void paintPlane(FinaleDraw d, PlaneStage s) {
  final view = d.view;
  final canvas = d.canvas;
  const vp = Offset(_cx, 380);
  d.background(GameColors.gray(214));
  Offset at(double wx, double wy, double depth) =>
      vp + Offset((wx - s.x) * 220 / depth, (wy - s.y) * 220 / depth);

  canvas
    ..save()
    ..translate(vp.dx, vp.dy)
    ..rotate(-s.roll)
    ..translate(-vp.dx, -vp.dy - s.y * 46);
  final wide = Rect.fromLTRB(-700, -700, 1100, 1700);
  d
    ..shade(Rect.fromLTRB(wide.left, -300, wide.right, vp.dy), [
      GameColors.gray(178),
      GameColors.gray(240),
    ])
    ..shade(Rect.fromLTRB(wide.left, vp.dy, wide.right, 900), [
      GameColors.gray(238),
      GameColors.gray(190),
    ]);
  // 바닥 격자: 앞으로 달려온다
  final pen = d.line(GameColors.gray(150, 0.8), 1);
  for (var i = -16; i <= 16; i++) {
    canvas.drawLine(
      vp + Offset((i - s.x * 1.5) * 7, 6),
      vp + Offset((i - s.x * 1.5) * 120, 520),
      pen,
    );
  }
  final roll = (s.time * 2.2) % 1;
  for (var i = 0; i < 16; i++) {
    final z = i + 1 - roll;
    final y = vp.dy + 6 + 420 / z;
    canvas.drawLine(
      Offset(wide.left, y),
      Offset(wide.right, y),
      d.line(GameColors.gray(150, clampD(1.1 - z / 16, 0.1, 0.8)), 1),
    );
  }
  // 문
  final left = max(0.0, s.length - s.time);
  final dh = clampD(560 / (left + 1.1), 16, 640), dw = dh * 0.5;
  final dc = vp + Offset(-s.x * 40, -dh * 0.18);
  d.light(
    [
      dc + Offset(-dw / 2, dh / 2),
      dc + Offset(dw / 2, dh / 2),
      dc + Offset(130, 480),
      dc + const Offset(-130, 480),
    ],
    dc + Offset(0, dh / 2),
    dc + const Offset(0, 420),
  );
  d.door(Rect.fromCenter(center: dc, width: dw, height: dh));
  // 속도선
  for (var i = 0; i < 9; i++) {
    final a = FinaleDraw.hash(i + 5) * 2 * pi;
    final p = (s.time * 1.3 + FinaleDraw.hash(i + 40)) % 1;
    final from = Offset(cos(a), sin(a)) * (90 + p * p * 420);
    canvas.drawLine(
      vp + from,
      vp + from * (1 + 0.1 + p * 0.12),
      d.line(GameColors.gray(110, 0.5 * p), 1 + p),
    );
  }
  canvas.restore();

  for (final j in s.jets) {
    final p = at(j.x, j.y, j.depth);
    _jet(
      d,
      p,
      150 / j.depth,
      sin(j.age * 1.3) * 0.3 + (j.down ?? 0) * 2.4 - s.roll,
      GameColors.gray(j.depth > 2.6 ? 110 : 60, 1 - (j.down ?? 0) * 0.7),
    );
    if (j.locked > 0.1 && j.down == null) {
      canvas.drawCircle(p, 26 - j.locked * 12, d.line(GameColors.ink, 1.5));
    }
    final down = j.down;
    if (down != null && down < 0.25) {
      canvas.drawLine(const Offset(_cx, 560), p, d.line(GameColors.white, 3));
    }
  }
  // 구름
  if (s.cloud != null) {
    for (var i = 0; i < 6; i++) {
      final p = (s.time * 0.22 + i / 6) % 1;
      final a = FinaleDraw.hash(i + 90) * 2 * pi;
      final c = vp + Offset(cos(a) * p * 380, sin(a) * p * 330);
      final size = 60 + p * 460;
      final r = Rect.fromCenter(center: c, width: size, height: size * 0.62);
      canvas.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              GameColors.gray(250, 0.75 * sin(p * pi)),
              GameColors.gray(250, 0),
            ],
          ).createShader(r),
      );
    }
  }
  final far = [...s.bullets]..sort((a, b) => b.left.compareTo(a.left));
  for (final b in far) {
    final t = 1 - b.left / b.flight;
    Offset where(double u) {
      final k = clampD(u, 0, 1);
      return at(
        lerpD(b.fromX, b.tx, k),
        lerpD(b.fromY, b.ty, k),
        0.8 + (1 - k) * b.flight * 1.5,
      );
    }

    final head = where(t), tail = where(t - 0.13);
    final dir = head - tail;
    final n = dir.distance < 0.5
        ? const Offset(1, 0)
        : Offset(-dir.dy, dir.dx) / dir.distance;
    final w = 1.5 + t * t * 9;
    final hidden = s.cloud != null && b.left > s.cloud!;
    d.poly([
      head + n * w,
      head - n * w,
      tail,
    ], GameColors.red.withValues(alpha: hidden ? 0.16 : 1));
    canvas.drawCircle(
      head,
      w,
      d.fill(GameColors.red.withValues(alpha: hidden ? 0.16 : 1)),
    );
  }
  // 조준 괄호: 가운데로 오는 총알에 맞는다
  final frame = d.line(s.safe > 0 ? GameColors.red : GameColors.ink, 1.8);
  for (final (sx, sy) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
    final c = vp + Offset(sx * 44.0, sy * 36.0);
    canvas
      ..drawLine(c, c + Offset(-sx * 15.0, 0), frame)
      ..drawLine(c, c + Offset(0, -sy * 15.0), frame);
  }
  final chaser = s.chaser;
  if (chaser != null) {
    final p = at(chaser.x, chaser.y, 0.8);
    final hot = chaser.t > ChaserLock.aimTime;
    final r = 82 + max(0.0, ChaserLock.aimTime - chaser.t) * 60;
    if (hot) {
      canvas.drawCircle(p, r, d.fill(GameColors.red.withValues(alpha: 0.3)));
    }
    canvas.drawCircle(p, r, d.line(GameColors.red, hot ? 4 : 2));
  }
  _cockpit(d, s, view);
}

void _jet(FinaleDraw d, Offset at, double size, double tilt, Color c) {
  d.canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(tilt)
    ..scale(size);
  d.poly(const [
    Offset(-1, 0.1),
    Offset(-0.14, -0.07),
    Offset(0, -0.22),
    Offset(0.14, -0.07),
    Offset(1, 0.1),
    Offset(0.14, 0.1),
    Offset(0, 0.17),
    Offset(-0.14, 0.1),
  ], c);
  d.canvas.restore();
}

void _cockpit(FinaleDraw d, PlaneStage s, Rect view) {
  final canvas = d.canvas;
  const dark = GameColors.night;
  d.poly([
    view.topLeft,
    Offset(10, view.top),
    const Offset(44, 640),
    const Offset(120, 618),
    const Offset(273, 618),
    const Offset(349, 640),
    Offset(383, view.top),
    view.topRight,
    view.bottomRight,
    view.bottomLeft,
  ], dark);
  canvas.drawLine(
    const Offset(120, 618),
    const Offset(273, 618),
    d.line(GameColors.gray(110), 1.5),
  );
  // 맞은 순간 붉게
  if (s.safe > 0.9) {
    canvas.drawRect(
      view,
      d.fill(GameColors.red.withValues(alpha: (s.safe - 0.9) * 0.9)),
    );
  }
  const dial = Offset(_cx, 712);
  canvas
    ..drawCircle(dial, 46, d.line(GameColors.gray(110), 1.5))
    ..drawLine(
      dial + Offset(cos(-s.roll), sin(-s.roll)) * 46,
      dial - Offset(cos(-s.roll), sin(-s.roll)) * 46,
      d.line(GameColors.white, 1.5),
    )
    ..drawCircle(dial, 3, d.fill(GameColors.white));
  // 왼쪽: 문까지 온 거리, 오른쪽: 남은 방어막
  final done = (s.progress * 9).floor();
  for (var i = 0; i < 9; i++) {
    final y = 752.0 - i * 10;
    d.rect(
      58,
      y,
      i < done ? 86 : 74,
      y + 3,
      i < done ? GameColors.white : GameColors.gray(84),
    );
  }
  for (var i = 0; i < PlaneStage.maxShield; i++) {
    final y = 740.0 - i * 26;
    d.rect(
      307,
      y,
      335,
      y + 14,
      i < s.shield
          ? (s.shield == 1 ? GameColors.red : GameColors.white)
          : GameColors.gray(60),
    );
  }
}

void paintLast(FinaleDraw d, LastStage s) {
  final view = d.view;
  final canvas = d.canvas;
  const v = LastStage.horizon;
  double x(double c, double z) => LastStage.screenX(c, z);
  d
    ..background(GameColors.gray(236))
    ..shade(Rect.fromLTRB(view.left, v, view.right, view.bottom), [
      GameColors.gray(212),
      GameColors.gray(120),
    ]);
  // 바닥: 앞쪽은 화면 끝까지
  const front = -1.0, back = LastStage.rows + 0.0;
  const cols = LastStage.cols;
  d.poly([
    Offset(x(0, back), LastStage.floorY(back)),
    Offset(x(cols + 0.0, back), LastStage.floorY(back)),
    Offset(x(cols + 0.0, front), LastStage.floorY(front)),
    Offset(x(0, front), LastStage.floorY(front)),
  ], GameColors.gray(128));
  final pen = d.line(GameColors.gray(168), 1);
  for (var c = 0; c <= cols; c++) {
    canvas.drawLine(
      Offset(x(c + 0.0, back), LastStage.floorY(back)),
      Offset(x(c + 0.0, front), LastStage.floorY(front)),
      pen,
    );
  }
  for (var r = 0; r <= LastStage.rows; r++) {
    canvas.drawLine(
      Offset(x(0, r + 0.0), LastStage.floorY(r + 0.0)),
      Offset(x(cols + 0.0, r + 0.0), LastStage.floorY(r + 0.0)),
      pen,
    );
  }
  final broken = s.phase == BoardPhase.broken;
  final h = s.height;
  List<Offset> cell(int c, int r, double Function(double z) y) => [
    Offset(x(c + 0.0, r + 0.0), y(r + 0.0)),
    Offset(x(c + 1.0, r + 0.0), y(r + 0.0)),
    Offset(x(c + 1.0, r + 1.0), y(r + 1.0)),
    Offset(x(c + 0.0, r + 1.0), y(r + 1.0)),
  ];
  double ceil(double z) => LastStage.ceilY(z, h);

  void beam((int, int) hole, double alpha) {
    final (c, r) = hole;
    final f = cell(c, r, LastStage.floorY), top = cell(c, r, ceil);
    d.poly(f, GameColors.gray(255, alpha));
    canvas.drawPath(
      Path()..addPolygon([top[3], top[2], top[1], f[1], f[0], top[0]], true),
      d.fill(GameColors.gray(255, 0.32 * alpha)),
    );
  }

  final (hx, hy) = s.heroAt;
  final depth = LastStage.depthOf(s.z);
  final w = 86 / depth;
  void hero() {
    d.canvas.drawOval(
      Rect.fromCenter(center: Offset(hx, hy), width: w * 1.2, height: w * 0.26),
      d.fill(GameColors.gray(40, 0.35)),
    );
    final run = s.vx.abs() > 0.05;
    d
      ..ghosts(s, w, center: Offset(0, -w * 0.8))
      ..heroSide(
        hx,
        hy,
        w,
        facing: s.vx < -0.02 ? -1 : 1,
        lean: run ? 0.14 * s.vx.sign : 0,
        stride: run ? s.time * 20 : null,
      );
  }

  void board() {
    if (broken) {
      // 조각조각 흩어진다
      for (var i = 0; i < 46; i++) {
        final a = FinaleDraw.hash(i), b = FinaleDraw.hash(i + 50);
        final size = 14 + FinaleDraw.hash(i + 99) * 34;
        final p = Offset(
          view.left + view.width * a,
          470 - b * 420 - h * 160 + h * h * 60,
        );
        canvas
          ..save()
          ..translate(p.dx, p.dy)
          ..rotate((a - 0.5) * 2 + h * (b - 0.5) * 5)
          ..drawRect(
            Rect.fromCenter(center: Offset.zero, width: size, height: size),
            d.fill(GameColors.gray(44, clampD(1 - h * 0.8, 0, 1))),
          )
          ..restore();
      }
      return;
    }
    final below = ceil(0) > v;
    for (var r = LastStage.rows - 1; r >= 0; r--) {
      for (var c = 0; c < cols; c++) {
        if (s.isOpen(c, r)) continue;
        final q = cell(c, r, ceil);
        d.poly(q, GameColors.gray(below ? 60 : 44));
        canvas.drawPath(
          Path()..addPolygon(q, true),
          d.line(GameColors.night, max(1, 6 / LastStage.depthOf(r + 0.0))),
        );
        _mark(d, c, r, h);
      }
    }
    // 앞뒤로 더 이어진 판(화면 위쪽을 채운다)
    if (!below) {
      d.poly([
        Offset(x(0, 0) - 60, ceil(0)),
        Offset(x(cols + 0.0, 0) + 60, ceil(0)),
        Offset(view.right + 60, view.top - 40),
        Offset(view.left - 60, view.top - 40),
      ], GameColors.gray(38));
    }
    final edgeZ = below ? 0.0 : back;
    canvas.drawLine(
      Offset(x(0, edgeZ), ceil(edgeZ)),
      Offset(x(cols + 0.0, edgeZ), ceil(edgeZ)),
      d.line(GameColors.red, 3),
    );
  }

  if (!broken) {
    beam(s.hole, 1);
    final f = s.fake;
    if (f != null) beam(f, 1);
  }
  final (hc, hr) = s.hole;
  final inside =
      s.x > hc - 0.2 && s.x < hc + 1.2 && s.z > hr - 0.2 && s.z < hr + 1.2;
  if (h > 0.42 || inside || broken) {
    board();
    hero();
  } else {
    hero();
    board();
  }
}

/// 판 아랫면의 무늬: 지나온 게임들의 돌, 숫자, 마름모.
void _mark(FinaleDraw d, int c, int r, double h) {
  final kind = (c * 3 + r * 5) % 4;
  if (kind == 3) return;
  final z = LastStage.depthOf(r + 0.5);
  final drop = LastStage.ceilY(r + 0.5, h) - LastStage.horizon;
  d.canvas
    ..save()
    ..translate(LastStage.screenX(c + 0.5, r + 0.5), LastStage.horizon + drop)
    ..scale(1 / z, clampD(drop.abs() / 520, 0.05, 0.62));
  final color = GameColors.gray(214);
  switch (kind) {
    case 0:
      d.canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 46, height: 46),
        d.fill(color),
      );
    case 1:
      d.text(
        '${(c + r * 2) % 9 + 1}',
        Offset.zero,
        54,
        color,
        weight: FontWeight.w700,
      );
    default:
      d.poly(const [
        Offset(0, -30),
        Offset(22, 0),
        Offset(0, 30),
        Offset(-22, 0),
      ], color);
  }
  d.canvas.restore();
}
