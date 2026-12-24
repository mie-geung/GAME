import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import 'finale_stage.dart';

/// 스테이지 그림이 함께 쓰는 것: 주인공, 문, 빛, 어둠, 파편, 원근.
///
/// 좌표는 393×852 세계. [view]는 화면에 실제로 보이는 세계 영역이라
/// 바탕은 [view]까지 채워 어떤 화면 비율에서도 빈 곳이 없다.
class FinaleDraw {
  FinaleDraw(this.canvas, this.view);

  final Canvas canvas;
  final Rect view;

  static final Map<(String, double, Color, FontWeight), TextPainter> _texts =
      {};

  Paint fill(Color c) => Paint()..color = c;

  Paint line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;

  void rect(double l, double t, double r, double b, Color c) =>
      canvas.drawRect(Rect.fromLTRB(l, t, r, b), fill(c));

  void background(Color c) => canvas.drawRect(view, fill(c));

  void shade(Rect r, List<Color> colors, {bool horizontal = false}) =>
      canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: horizontal ? Alignment.centerLeft : Alignment.topCenter,
            end: horizontal ? Alignment.centerRight : Alignment.bottomCenter,
            colors: colors,
          ).createShader(r),
      );

  void poly(List<Offset> points, Color c) =>
      canvas.drawPath(Path()..addPolygon(points, true), fill(c));

  /// 가운데에 글자. 글자 크기 설정과 상관없이 그림의 일부로 그린다.
  void text(
    String s,
    Offset center,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w600,
  }) {
    final key = (s, size, color, weight);
    var tp = _texts[key];
    if (tp == null) {
      // 색이 계속 바뀌는 글자로 끝없이 쌓이지 않게 한다.
      if (_texts.length > 300) {
        for (final t in _texts.values) {
          t.dispose();
        }
        _texts.clear();
      }
      tp = _texts[key] = TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: GameText.family,
            fontSize: size,
            fontWeight: weight,
            color: color,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
    }
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  // ---- 주인공: 먹색 네모, 작은 두 눈, 가는 다리 ----

  /// 옆모습. ([x], [foot])은 발이 닿는 곳, [w]는 몸 크기.
  void heroSide(
    double x,
    double foot,
    double w, {
    int facing = 1,
    double lean = 0,
    double stretch = 0,
    double? stride,
    Color color = GameColors.ink,
  }) {
    final leg = w * 0.3;
    canvas
      ..save()
      ..translate(x, foot)
      ..rotate(lean)
      ..scale(facing.toDouble(), 1);
    final s = stride == null ? 0.0 : sin(stride) * w * 0.26;
    final pen = line(color, max(1.4, w * 0.07));
    canvas
      ..drawLine(Offset(-w * 0.18, -leg), Offset(-w * 0.18 + s, 0), pen)
      ..drawLine(Offset(w * 0.18, -leg), Offset(w * 0.18 - s, 0), pen);
    final bw = w * (1 + stretch), bh = w * (1 - stretch * 0.6);
    final body = Rect.fromLTWH(-bw / 2, -leg - bh, bw, bh);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(1.5)),
      fill(color),
    );
    final eye = fill(GameColors.white);
    final ey = body.center.dy - w * 0.14;
    canvas
      ..drawCircle(Offset(w * 0.1, ey), w * 0.062, eye)
      ..drawCircle(Offset(w * 0.33, ey), w * 0.062, eye)
      ..restore();
  }

  /// 뒷모습(눈이 보이지 않는다). [stride]가 있으면 걷는 중이다.
  void heroBack(double x, double foot, double w, {double? stride}) {
    final leg = w * 0.42;
    final lift = stride == null ? 0.0 : sin(stride) * w * 0.16;
    final pen = line(GameColors.night, w * 0.07);
    final top = foot - leg;
    canvas
      ..drawLine(Offset(x - w * 0.21, top), Offset(x - w * 0.21, foot), pen)
      ..drawLine(
        Offset(x + w * 0.21, top),
        Offset(x + w * 0.21, foot - lift),
        pen,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - w / 2, top - w, w, w),
          const Radius.circular(1.5),
        ),
        fill(GameColors.night),
      );
  }

  /// 위에서 본 모습.
  void heroTop(Offset at, double w, {double angle = 0, String? label}) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: w),
          const Radius.circular(1.5),
        ),
        fill(GameColors.ink),
      );
    final eye = fill(GameColors.white);
    final ey = label == null ? -w * 0.16 : -w * 0.3;
    canvas
      ..drawCircle(Offset(-w * 0.17, ey), w * 0.066, eye)
      ..drawCircle(Offset(w * 0.17, ey), w * 0.066, eye);
    if (label != null) {
      text(
        label,
        Offset(0, w * 0.12),
        w * (label.length > 3 ? 0.3 : (label.length > 2 ? 0.36 : 0.44)),
        GameColors.white,
      );
    }
    canvas.restore();
  }

  /// 달릴 때 뒤에 남는 네모 잔상. [center]는 자리에서 몸 가운데까지.
  void ghosts(FinaleStage s, double w, {Offset center = Offset.zero}) {
    final now = s.heroAt;
    if (now == null) return;
    for (final (i, (gx, gy)) in s.ghosts.indexed) {
      final d = (gx - now.$1).abs() + (gy - now.$2).abs();
      if (d < 3 || d > 220) continue;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(gx, gy) + center,
          width: w * (0.96 - i * 0.04),
          height: w * (0.96 - i * 0.04),
        ),
        fill(GameColors.gray(44, 0.3 - i * 0.065)),
      );
    }
  }

  /// 문: 흰 네모에 먹색 테두리.
  void door(Rect r, {bool outline = true, String? label}) {
    canvas.drawRect(r, fill(GameColors.white));
    if (outline) canvas.drawRect(r, line(GameColors.ink, 2));
    if (label != null) {
      text(label, r.center, r.width * 0.42, GameColors.ink);
    }
  }

  /// 문에서 퍼지는 빛.
  void light(List<Offset> points, Offset from, Offset to, [double alpha = 1]) {
    final path = Path()..addPolygon(points, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [
            GameColors.white.withValues(alpha: alpha),
            GameColors.white.withValues(alpha: 0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          transform: _Between(from, to),
        ).createShader(path.getBounds()),
    );
  }

  /// 흩날리는 네모 파편. 시간으로만 정해져서 저장할 것이 없다.
  void debris(
    Rect area,
    double t, {
    int count = 24,
    double size = 8,
    double rise = 0.35,
    Color color = GameColors.night,
  }) {
    for (var i = 0; i < count; i++) {
      final a = _hash(i), b = _hash(i + 71), c = _hash(i + 137);
      final life = (t * rise * (0.6 + b * 0.8) + c) % 1.0;
      final y = area.bottom - area.height * life * (0.5 + a * 0.5);
      final s = size * (0.35 + c * 0.75) * (1 - life * 0.6);
      canvas
        ..save()
        ..translate(area.left + area.width * a, y)
        ..rotate(life * 3 * (b - 0.5))
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          fill(color.withValues(alpha: 1 - life * 0.7)),
        )
        ..restore();
    }
  }

  static double _hash(int i) {
    final v = sin(i * 12.9898 + 4.1414) * 43758.5453;
    return v - v.floorToDouble();
  }

  static double hash(int i) => _hash(i);

  /// 원근 좌표로 바꾼다. 그 뒤 (옆으로 wx, 깊이 z)로 그리면
  /// 화면 x = [cx] + wx·[k]/z, y = [horizon] + [drop]/z 에 놓인다.
  void perspective(double cx, double k, double horizon, double drop) {
    canvas.transform(
      Float64List.fromList([
        k, 0, 0, 0, //
        cx, horizon, 0, 1, //
        0, 0, 1, 0, //
        0, drop, 0, 0, //
      ]),
    );
  }
}

/// 두 점 사이로 그라데이션을 놓는다.
class _Between extends GradientTransform {
  const _Between(this.from, this.to);
  final Offset from, to;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    // 기본은 위 가운데 → 아래 가운데. 그 선을 from → to 로 옮긴다.
    final a = bounds.topCenter, b = bounds.bottomCenter;
    final d = to - from, e = b - a;
    final scale = e.distance == 0 ? 1.0 : d.distance / e.distance;
    return Matrix4.identity()
      ..translateByDouble(from.dx, from.dy, 0, 1)
      ..rotateZ(d.direction - e.direction)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-a.dx, -a.dy, 0, 1);
  }
}
