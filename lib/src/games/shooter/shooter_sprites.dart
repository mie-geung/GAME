import 'dart:math' as math;
import 'dart:ui';

import '../../theme/game_colors.dart';
import 'shooter_engine.dart';

/// 비행기 그림(Figma 41·42와 같은 좌표). 이미지 파일 없이 도형으로 그린다.
/// 판, 남은 비행기 줄, 홈 그림이 같이 쓴다. 모두 [center]가 가운데다.
abstract final class ShooterSprites {
  static Path _poly(List<(double, double)> points) {
    final path = Path()..moveTo(points.first.$1, points.first.$2);
    for (final (x, y) in points.skip(1)) {
      path.lineTo(x, y);
    }
    return path..close();
  }

  static final Path _wing = _poly(const [
    (22, 16),
    (42, 31),
    (42, 35),
    (22, 31),
    (2, 35),
    (2, 31),
  ]);
  static final Path _tail = _poly(const [
    (22, 37),
    (31, 43),
    (31, 46),
    (22, 44),
    (13, 46),
    (13, 43),
  ]);
  static final Path _small = _poly(const [(15, 24), (2, 4), (15, 9), (28, 4)]);
  static final Path _gunner = _poly(const [
    (28, 26),
    (54, 11),
    (54, 6),
    (28, 11),
    (2, 6),
    (2, 11),
  ]);
  static final Path _boss = _poly(const [
    (105, 110),
    (128, 78),
    (206, 50),
    (206, 26),
    (140, 26),
    (105, 6),
    (70, 26),
    (4, 26),
    (4, 50),
    (82, 78),
  ]);

  static void _at(
    Canvas canvas,
    Offset center,
    Size box,
    double scale,
    void Function() draw,
  ) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..translate(-box.width / 2, -box.height / 2);
    draw();
    canvas.restore();
  }

  /// 모서리가 살짝 둥근 채운 도형. 불투명한 색만 쓴다(겹친 곳이 진해지지 않게).
  static void _solid(Canvas canvas, Path path, Color color) {
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
  }

  static void _bar(Canvas canvas, Rect rect, Color color) => canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(rect.width / 2)),
    Paint()..color = color,
  );

  /// 내 비행기(44×48).
  static void player(
    Canvas canvas,
    Offset center, {
    double scale = 1,
    double bank = 0,
    Color color = GameColors.ink,
  }) => _at(canvas, center, const Size(44, 48), scale, () {
    if (bank != 0) {
      // 옆으로 갈 때 날개를 접으며 그쪽으로 기운다.
      canvas
        ..translate(22, 24)
        ..rotate(bank * 0.2)
        ..scale(1 - bank.abs() * 0.18, 1)
        ..translate(-22, -24);
    }
    _bar(canvas, const Rect.fromLTWH(18, 2, 8, 42), color);
    _solid(canvas, _wing, color);
    _solid(canvas, _tail, color);
  });

  static void foe(
    Canvas canvas,
    FoeKind kind,
    Offset center, {
    double scale = 1,
  }) {
    switch (kind) {
      case FoeKind.small:
        _at(canvas, center, const Size(30, 26), scale, () {
          _solid(canvas, _small, GameColors.foeSmall);
        });
      case FoeKind.gunner:
        _at(canvas, center, const Size(56, 42), scale, () {
          const color = GameColors.sub;
          _bar(canvas, const Rect.fromLTWH(24, 2, 8, 38), color);
          _solid(canvas, _gunner, color);
          canvas
            ..drawCircle(const Offset(14, 14), 5, Paint()..color = color)
            ..drawCircle(const Offset(42, 14), 5, Paint()..color = color);
        });
      case FoeKind.boss:
        _at(canvas, center, const Size(210, 116), scale, () {
          _solid(canvas, _boss, GameColors.sub);
          final ink = Paint()..color = GameColors.ink;
          canvas
            ..drawCircle(const Offset(46, 44), 11, ink)
            ..drawCircle(const Offset(164, 44), 11, ink)
            ..drawCircle(
              const Offset(105, 52),
              19,
              Paint()..color = GameColors.white,
            )
            ..drawCircle(const Offset(105, 52), 11, ink);
        });
    }
  }

  /// 내 총알(4×14, 위 끝이 [top]).
  static void shot(Canvas canvas, Offset top) =>
      _bar(canvas, Rect.fromLTWH(top.dx - 2, top.dy, 4, 14), GameColors.ink);

  /// 빨간 총알. 색만이 아니라 동그란 모양으로도 내 총알(막대)과 다르다.
  static void bullet(Canvas canvas, Offset center) =>
      canvas.drawCircle(center, foeBulletR, Paint()..color = GameColors.red);

  /// +
  static void item(Canvas canvas, Offset center) {
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 26, height: 26),
      const Radius.circular(8),
    );
    final line = Paint()
      ..color = GameColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawRRect(box, Paint()..color = GameColors.white)
      ..drawRRect(box.deflate(1), line)
      ..drawLine(center.translate(-5, 0), center.translate(5, 0), line)
      ..drawLine(center.translate(0, -5), center.translate(0, 5), line);
  }

  /// 구름. [topLeft]는 아래 긴 부분의 왼쪽 위.
  static void cloud(Canvas canvas, Offset topLeft, double w) {
    final paint = Paint()..color = GameColors.cloud;
    void puff(double x, double y, double pw, double ph) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(topLeft.dx + x, topLeft.dy + y, pw, ph),
        Radius.circular(math.min(pw, ph) / 2),
      ),
      paint,
    );
    puff(0, 0, w, 22);
    puff(w * .25, -12, w * .5, 24);
  }
}
