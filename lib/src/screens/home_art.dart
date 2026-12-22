import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/game_id.dart';
import '../games/finale/finale_draw.dart';
import '../games/shooter/shooter_engine.dart';
import '../games/shooter/shooter_sprites.dart';
import '../games/solitaire/cards.dart';
import '../games/solitaire/solitaire_board.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import '../widgets/game_icons.dart';

/// 홈 페이지 가운데의 큰 게임 그림(Figma 01 홈 v2).
/// 이미지 파일 없이 도형으로 그린다. 화면 읽기에는 보이지 않는다.
class HomeArt extends StatelessWidget {
  const HomeArt({super.key, required this.id, required this.size});

  final GameId id;

  /// 정사각형 한 변.
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: HomeArtPainter(id),
        ),
      ),
    );
  }
}

/// 그림의 기준 크기. 모든 좌표는 220×220 상자 기준이다.
const double homeArtBase = 220;

/// 게임 8개 그림을 그린다. 좌표는 Figma 그림 상자 왼쪽 위 기준.
class HomeArtPainter extends CustomPainter {
  const HomeArtPainter(this.id);

  final GameId id;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / homeArtBase;
    if (scale <= 0) return;
    canvas.save();
    canvas.scale(scale);
    switch (id) {
      case GameId.sudoku:
        _sudoku(canvas);
      case GameId.blocks:
        _blocks(canvas);
      case GameId.mines:
        _mines(canvas);
      case GameId.merge:
        _merge(canvas);
      case GameId.solitaire:
        _solitaire(canvas);
      case GameId.omok:
        _omok(canvas);
      case GameId.shooter:
        _shooter(canvas);
      case GameId.finale:
        _finale(canvas);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HomeArtPainter old) => old.id != id;

  /// 글자를 [rect] 가운데에 그린다. 글자 크기 설정과 상관없이 같은 크기.
  static void _text(
    Canvas canvas,
    String text,
    Rect rect, {
    required double fontSize,
    required FontWeight weight,
    required Color color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: GameText.family,
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
    tp.dispose();
  }

  // ---- 비행기 슈팅 (Figma 15:1074) ----
  static void _shooter(Canvas canvas) {
    // Figma 그림 높이가 242라 상자(220)에 들어오게 조금 줄인다.
    canvas
      ..save()
      ..translate(homeArtBase / 2, 0)
      ..scale(homeArtBase / 246)
      ..translate(-109, 23);
    ShooterSprites.foe(canvas, FoeKind.small, const Offset(39, 18), scale: 1.3);
    ShooterSprites.foe(
      canvas,
      FoeKind.small,
      const Offset(179, 34),
      scale: 1.3,
    );
    ShooterSprites.foe(
      canvas,
      FoeKind.gunner,
      const Offset(109, 4),
      scale: 1.2,
    );
    for (final (x, y) in const [(109.0, 54.0), (55.0, 78.0), (169.0, 90.0)]) {
      ShooterSprites.bullet(canvas, Offset(x, y));
    }
    for (final y in const [74.0, 100.0]) {
      ShooterSprites.shot(canvas, Offset(103, y));
      ShooterSprites.shot(canvas, Offset(115, y));
    }
    ShooterSprites.player(canvas, const Offset(109, 173), scale: 2);
    canvas.restore();
  }

  // ---- 마지막 게임 (Figma 34:32): 어둠 속 빛나는 문과 주인공 ----
  static void _finale(Canvas canvas) {
    const box = Rect.fromLTWH(0, 0, homeArtBase, homeArtBase);
    const cx = homeArtBase / 2;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(2)));
    final d = FinaleDraw(canvas, box)..background(GameColors.night);
    d.poly(const [
      Offset(cx - 19, 122),
      Offset(cx + 19, 122),
      Offset(cx + 80, homeArtBase),
      Offset(cx - 80, homeArtBase),
    ], GameColors.gray(206));
    d.door(const Rect.fromLTRB(cx - 19, 32, cx + 19, 123), outline: false);
    // 주인공의 긴 그림자
    d
      ..poly(const [
        Offset(cx - 15, 176),
        Offset(cx + 15, 176),
        Offset(cx + 29, homeArtBase),
        Offset(cx - 29, homeArtBase),
      ], GameColors.gray(120))
      ..heroSide(cx, 178, 32);
    canvas.restore();
  }

  // ---- 스도쿠 (Figma 8:2) ----
  static void _sudoku(Canvas canvas) {
    const box = Rect.fromLTWH(0, 0, homeArtBase, homeArtBase);
    final rbox = RRect.fromRectAndRadius(box, const Radius.circular(8));
    canvas.drawRRect(rbox, Paint()..color = GameColors.white);
    final line = Paint()..color = GameColors.ink;
    for (final p in const [72.6, 145.9]) {
      canvas
        ..drawRect(Rect.fromLTWH(p, 0, 1.5, homeArtBase), line)
        ..drawRect(Rect.fromLTWH(0, p, homeArtBase, 1.5), line);
    }
    canvas.drawRRect(
      rbox.deflate(1),
      Paint()
        ..color = GameColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    const cell = homeArtBase / 3;
    const digits = {(0, 0): 5, (2, 0): 3, (1, 1): 7, (0, 2): 9, (2, 2): 1};
    for (final MapEntry(key: (c, r), value: v) in digits.entries) {
      _text(
        canvas,
        '$v',
        Rect.fromLTWH(c * cell, r * cell, cell, cell),
        fontSize: 38,
        weight: FontWeight.w400,
        color: (c, r) == (1, 1) ? GameColors.blue : GameColors.ink,
      );
    }
  }

  // ---- 블록 내리기 (Figma 8:35): 우리 '플러스' 조각 + 쌓인 칸 ----
  static void _blocks(Canvas canvas) {
    void cell(double x, double y, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 32, 32),
          const Radius.circular(5),
        ),
        Paint()..color = color,
      );
    }

    const plus = [
      (94.0, 12.0),
      (58.0, 48.0),
      (94.0, 48.0),
      (130.0, 48.0),
      (94.0, 84.0),
    ];
    for (final (x, y) in plus) {
      cell(x, y, GameColors.ink);
    }
    for (final x in const [22.0, 58.0, 130.0, 166.0]) {
      cell(x, 150, GameColors.blockLanded);
    }
    for (final x in const [22.0, 58.0, 94.0, 130.0, 166.0]) {
      cell(x, 186, GameColors.blockLanded);
    }
  }

  // ---- 지뢰 찾기 (Figma 8:71) ----
  /// C = 닫힘, F = 깃발(닫힘), 숫자 = 열림, _ = 빈 열림.
  static const _minesLayout = ['CC1_', 'C21_', '1F1_', '111_'];

  static void _mines(Canvas canvas) {
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        final kind = _minesLayout[r][c];
        final rect = Rect.fromLTWH(1 + c * 56.0, r * 56.0, 50, 50);
        final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
        final closed = kind == 'C' || kind == 'F';
        if (closed) {
          canvas.drawRRect(rrect, Paint()..color = GameColors.surface2);
        } else {
          canvas
            ..drawRRect(rrect, Paint()..color = GameColors.white)
            ..drawRRect(
              rrect.deflate(0.5),
              Paint()
                ..color = GameColors.divider
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1,
            );
        }
        if (kind == 'F') {
          canvas.save();
          canvas.translate(rect.center.dx - 14, rect.center.dy - 14);
          const FlagPainter().paint(canvas, const Size.square(28));
          canvas.restore();
        } else if (kind != 'C' && kind != '_') {
          _text(
            canvas,
            kind,
            rect,
            fontSize: 22,
            weight: FontWeight.w600,
            color: GameColors.ink,
          );
        }
      }
    }
  }

  // ---- 숫자 합치기 (Figma 8:120): 2·4·16·128 회색 단계 ----
  static void _merge(Canvas canvas) {
    const tiles = [
      (4.0, 0.0, 2),
      (116.0, 0.0, 4),
      (4.0, 112.0, 16),
      (116.0, 112.0, 128),
    ];
    void tile(double x, double y, int v) {
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, 100, 100),
        const Radius.circular(12),
      );
      canvas.drawRRect(rrect, Paint()..color = GameColors.mergeTile(v));
      if (v <= 2) {
        canvas.drawRRect(
          rrect.deflate(0.5),
          Paint()
            ..color = GameColors.divider
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
      _text(
        canvas,
        '$v',
        rrect.outerRect,
        fontSize: v >= 100 ? 32 : 38,
        weight: FontWeight.w700,
        color: GameColors.mergeTileText(v),
      );
    }

    for (final (x, y, v) in tiles) {
      tile(x, y, v);
    }
  }

  // ---- 솔리테어 (Figma 8:150): K·A·7 세 장 ----
  static void _solitaire(Canvas canvas) {
    _card(canvas, const Offset(63, 126.9), -14, 'K', Suit.spade);
    _card(canvas, const Offset(62 + 48, 40 + 68), 0, 'A', Suit.heart);
    _card(canvas, const Offset(187, 126.9), 14, '7', Suit.spade);
  }

  /// 가운데 [center], [degrees]만큼 돌린 96×136 카드 한 장.
  static void _card(
    Canvas canvas,
    Offset center,
    double degrees,
    String rank,
    Suit suit,
  ) {
    final color = suit == Suit.heart || suit == Suit.diamond
        ? GameColors.cardRed
        : GameColors.ink;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.translate(-48, -68);
    final rrect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 96, 136),
      const Radius.circular(8),
    );
    canvas
      ..drawRRect(rrect, Paint()..color = GameColors.white)
      ..drawRRect(
        rrect.deflate(0.5),
        Paint()
          ..color = GameColors.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    final tp = TextPainter(
      text: TextSpan(
        text: rank,
        style: TextStyle(
          fontFamily: GameText.family,
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: color,
          height: 27 / 24,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    tp.paint(canvas, const Offset(10, 6));
    tp.dispose();
    canvas.translate(30, 54);
    SuitPainter(suit, color).paint(canvas, const Size.square(36));
    canvas.restore();
  }

  // ---- 오목 (Figma 8:181) ----
  static void _omok(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, homeArtBase, homeArtBase),
        const Radius.circular(12),
      ),
      Paint()..color = GameColors.surface,
    );
    final line = Paint()
      ..color = GameColors.border
      ..strokeWidth = 1;
    const first = 19.5, gap = 30.0, last = first + gap * 6;
    for (var i = 0; i < 7; i++) {
      final p = first + gap * i;
      canvas
        ..drawLine(Offset(p, first), Offset(p, last), line)
        ..drawLine(Offset(first, p), Offset(last, p), line);
    }
    Offset at(int col, int row) => Offset(first + gap * col, first + gap * row);
    final black = Paint()..color = GameColors.ink;
    for (final (c, r) in const [(2, 2), (3, 3), (4, 4)]) {
      canvas.drawCircle(at(c, r), 13, black);
    }
    final whiteFill = Paint()..color = GameColors.white;
    final whiteLine = Paint()
      ..color = GameColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final (c, r) in const [(4, 2), (2, 3), (5, 5)]) {
      canvas
        ..drawCircle(at(c, r), 13, whiteFill)
        ..drawCircle(at(c, r), 12.25, whiteLine);
    }
    // 마지막 수 빨간 점.
    canvas.drawCircle(at(5, 5), 4, Paint()..color = GameColors.red);
  }
}
