import 'dart:math';

import 'package:flutter/widgets.dart';

import '../core/game_id.dart';
import '../theme/game_colors.dart';

/// Figma와 같은 선 아이콘을 직접 그린다(이미지·아이콘 글꼴 없음).
/// 모든 아이콘은 24×24 칸 기준 좌표로 그리고 크기에 맞춰 늘린다.
enum LineIcon {
  sudoku,
  blocks,
  mines,
  merge,
  solitaire,
  omok,

  /// 비행기 슈팅(위에서 본 비행기)
  shooter,

  /// 마지막 게임(빛이 새는 문)
  finale,

  /// 설정(슬라이더 두 줄)
  settings,

  /// 이어 하기 재생(채운 세모)
  play,

  /// 멈춤(가는 세로선 두 개)
  pause,

  /// 블록 떨어뜨리기(아래 꺾쇠 + 밑줄)
  drop,

  /// 지뢰 찾기 정보 줄의 선 깃발(Figma 12)
  flag,

  /// 비행기 슈팅의 폭탄 버튼(Figma 41)
  bomb,
}

/// 게임 → 아이콘.
LineIcon iconOf(GameId id) => switch (id) {
  GameId.sudoku => LineIcon.sudoku,
  GameId.blocks => LineIcon.blocks,
  GameId.mines => LineIcon.mines,
  GameId.merge => LineIcon.merge,
  GameId.solitaire => LineIcon.solitaire,
  GameId.omok => LineIcon.omok,
  GameId.shooter => LineIcon.shooter,
  GameId.finale => LineIcon.finale,
};

/// 선 아이콘 그리기.
class LineIconPainter extends CustomPainter {
  const LineIconPainter(this.icon, {this.color = GameColors.ink});

  final LineIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    RRect box(double l, double t, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));

    switch (icon) {
      case LineIcon.sudoku:
        // 둥근 네모 안에 3×3 칸
        canvas.drawRRect(box(4, 4, 16, 16, 3), stroke);
        for (final p in [9.33, 14.67]) {
          canvas.drawLine(Offset(p, 4), Offset(p, 20), stroke);
          canvas.drawLine(Offset(4, p), Offset(20, p), stroke);
        }
      case LineIcon.blocks:
        // 작은 블록 세 개(ㄴ 모양)
        canvas.drawRRect(box(4.5, 4.5, 6.5, 6.5, 1.5), stroke);
        canvas.drawRRect(box(4.5, 13, 6.5, 6.5, 1.5), stroke);
        canvas.drawRRect(box(13, 13, 6.5, 6.5, 1.5), stroke);
      case LineIcon.mines:
      case LineIcon.flag:
        // 깃발
        canvas.drawLine(const Offset(6.5, 4), const Offset(6.5, 20), stroke);
        final flag = Path()
          ..moveTo(6.5, 4.5)
          ..lineTo(17.5, 4.5)
          ..lineTo(14.5, 8.5)
          ..lineTo(17.5, 12.5)
          ..lineTo(6.5, 12.5);
        canvas.drawPath(flag, stroke);
      case LineIcon.merge:
        // 겹친 타일 두 개
        canvas.drawRRect(box(4, 4, 10, 10, 2.5), stroke);
        canvas.drawRRect(box(10, 10, 10, 10, 2.5), stroke);
      case LineIcon.solitaire:
        // 앞 카드와 뒤 카드
        canvas.drawRRect(box(4.5, 8, 10.5, 12.5, 2), stroke);
        final back = Path()
          ..moveTo(9, 8)
          ..lineTo(9, 5.5)
          ..arcToPoint(const Offset(11, 3.5), radius: const Radius.circular(2))
          ..lineTo(17.5, 3.5)
          ..arcToPoint(
            const Offset(19.5, 5.5),
            radius: const Radius.circular(2),
          )
          ..lineTo(19.5, 14)
          ..arcToPoint(const Offset(17.5, 16), radius: const Radius.circular(2))
          ..lineTo(15, 16);
        canvas.drawPath(back, stroke);
      case LineIcon.omok:
        // 바둑판 선 네 개와 돌 하나
        for (final p in [8.5, 15.5]) {
          canvas.drawLine(Offset(p, 3.5), Offset(p, 20.5), stroke);
          canvas.drawLine(Offset(3.5, p), Offset(20.5, p), stroke);
        }
        canvas.drawCircle(const Offset(15.5, 15.5), 3.2, fill);
      case LineIcon.shooter:
        // 위에서 본 비행기 한 대
        final plane = Path()
          ..moveTo(12, 3.5)
          ..lineTo(13.5, 9)
          ..lineTo(20.5, 13.5)
          ..lineTo(20.5, 15.5)
          ..lineTo(13.5, 14)
          ..lineTo(13.5, 17.5)
          ..lineTo(16, 20.5)
          ..lineTo(8, 20.5)
          ..lineTo(10.5, 17.5)
          ..lineTo(10.5, 14)
          ..lineTo(3.5, 15.5)
          ..lineTo(3.5, 13.5)
          ..lineTo(10.5, 9)
          ..close();
        canvas.drawPath(plane, stroke);
      case LineIcon.finale:
        // 문과 바닥으로 퍼지는 빛
        canvas.drawRRect(box(8, 3.5, 8, 11.5, 1), stroke);
        canvas.drawLine(const Offset(8, 15), const Offset(4.5, 20.5), stroke);
        canvas.drawLine(const Offset(16, 15), const Offset(19.5, 20.5), stroke);
      case LineIcon.bomb:
        // 동그란 몸과 짧은 심지(26 칸 기준 Figma 좌표를 24로 줄임)
        canvas.drawCircle(const Offset(10.2, 14.8), 6.5, stroke);
        final fuse = Path()
          ..moveTo(14.8, 10.2)
          ..lineTo(17.5, 7.4)
          ..cubicTo(18.5, 4.6, 20.3, 4.6, 21.2, 5.5);
        canvas.drawPath(fuse, stroke);
      case LineIcon.settings:
        // 슬라이더 두 줄
        canvas.drawLine(const Offset(3.5, 8), const Offset(20.5, 8), stroke);
        canvas.drawLine(const Offset(3.5, 16), const Offset(20.5, 16), stroke);
        final knob = Paint()
          ..color = GameColors.white
          ..style = PaintingStyle.fill;
        for (final c in [const Offset(15, 8), const Offset(9, 16)]) {
          canvas.drawCircle(c, 2.6, knob);
          canvas.drawCircle(c, 2.6, stroke);
        }
      case LineIcon.play:
        final tri = Path()
          ..moveTo(7, 4.5)
          ..lineTo(19, 12)
          ..lineTo(7, 19.5)
          ..close();
        canvas.drawPath(tri, fill);
      case LineIcon.pause:
        final bar = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(9, 6), const Offset(9, 18), bar);
        canvas.drawLine(const Offset(15, 6), const Offset(15, 18), bar);
      case LineIcon.drop:
        final chevron = Path()
          ..moveTo(6.5, 7)
          ..lineTo(12, 12.5)
          ..lineTo(17.5, 7);
        canvas.drawPath(chevron, stroke);
        canvas.drawLine(const Offset(6, 17.5), const Offset(18, 17.5), stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LineIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color;
}

/// 선 아이콘 위젯.
class GameIcon extends StatelessWidget {
  const GameIcon(this.icon, {super.key, this.size = 24, this.color});

  final LineIcon icon;
  final double size;

  /// 색. null이면 둘레의 [IconTheme] 색(없으면 먹색)을 따른다.
  /// 그래서 꺼진(disabled) IconButton 안에서는 흐린 색이 된다.
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: LineIconPainter(
        icon,
        color: color ?? IconTheme.of(context).color ?? GameColors.ink,
      ),
    ),
  );
}

/// 지뢰 판의 깃발: 깃대(먹색 선) + 삼각 깃발(빨강 채움).
class FlagPainter extends CustomPainter {
  const FlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 22, size.height / 22);
    final pole = Paint()
      ..color = GameColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(6, 3.5), const Offset(6, 18.5), pole);
    final flag = Path()
      ..moveTo(6.5, 3.5)
      ..lineTo(17, 7.5)
      ..lineTo(6.5, 11.5)
      ..close();
    canvas.drawPath(
      flag,
      Paint()
        ..color = GameColors.red
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlagPainter oldDelegate) => false;
}

/// 지뢰: 채운 원 + 짧은 가시 8개.
class MinePainter extends CustomPainter {
  const MinePainter({this.color = GameColors.ink});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.21;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(c, r, paint);
    final spike = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, size.shortestSide * 0.06)
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      final d = Offset(cos(a), sin(a));
      canvas.drawLine(c + d * r * 0.9, c + d * r * 1.45, spike);
    }
  }

  @override
  bool shouldRepaint(MinePainter oldDelegate) => oldDelegate.color != color;
}
