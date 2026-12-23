import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../core/screen_kick.dart';
import '../../theme/game_colors.dart';
import 'finale_draw.dart';
import 'finale_paint.dart';
import 'finale_stage.dart';

/// 화면의 단계.
enum FinalePhase { play, door, failed, lapDone, pick }

/// 393×852 세계를 화면에 놓는 자리.
@immutable
class WorldFit {
  const WorldFit(this.scale, this.dx, this.dy, this.size);

  /// 위 막대가 덮는 세계 높이. 이 아래부터가 노는 곳이다.
  static const headerWorld = 132.0;

  /// 노는 곳이 위 막대([header]) 아래에 다 들어오게 맞춘다. 바닥에 붙인다.
  factory WorldFit.of(Size size, double header) {
    final scale = max(
      0.05,
      min(size.width / worldW, (size.height - header) / (worldH - headerWorld)),
    );
    return WorldFit(
      scale,
      (size.width - worldW * scale) / 2,
      size.height - worldH * scale,
      size,
    );
  }

  final double scale, dx, dy;
  final Size size;

  Offset toWorld(Offset p) => Offset((p.dx - dx) / scale, (p.dy - dy) / scale);

  /// 화면에 보이는 세계 영역.
  Rect get view => Rect.fromPoints(
    toWorld(Offset.zero),
    toWorld(Offset(size.width, size.height)),
  );

  @override
  bool operator ==(Object other) =>
      other is WorldFit &&
      other.scale == scale &&
      other.dx == dx &&
      other.dy == dy &&
      other.size == size;

  @override
  int get hashCode => Object.hash(scale, dx, dy, size);
}

/// 그릴 것. 페이지가 매 프레임 값만 바꾸고 [notify]로 알린다.
class FinaleScene extends ChangeNotifier {
  FinalePhase phase = FinalePhase.play;
  FinaleStage? stage;

  /// 문을 지나는 동안의 앞 스테이지.
  FinaleStage? from;

  /// 문·잡힘 화면이 진행된 정도(0~1).
  double t = 0;

  /// 문마다 도는 방향이 바뀐다.
  int turn = 1;

  /// 움직임 줄이기: 돌지 않고 서서히 바뀐다.
  bool still = false;

  /// 뛰고 부딪힐 때 화면이 밀린 자리(세계 px).
  final ScreenKick kick = ScreenKick();

  void notify() => notifyListeners();
}

class FinalePainter extends CustomPainter {
  FinalePainter(this.scene, this.fit)
    : phase = scene.phase,
      super(repaint: scene);

  final FinaleScene scene;
  final WorldFit fit;

  /// 만들 때의 단계. 시간이 멈춘 화면(고르기)으로 바뀌어도 다시 그린다.
  final FinalePhase phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(fit.dx, fit.dy)
      ..scale(fit.scale);
    final view = fit.view;
    final stage = scene.stage;
    switch (scene.phase) {
      case FinalePhase.play:
        if (stage != null) {
          _kicked(canvas, view, stage);
          _headerShade(
            canvas,
            view,
            isDarkStage(stage.id) ? GameColors.night : GameColors.paper,
          );
        }
      case FinalePhase.door:
        _door(canvas, view);
      case FinalePhase.failed:
        if (stage != null) _failed(canvas, view, stage);
      case FinalePhase.lapDone:
        _lapDone(canvas, view);
      case FinalePhase.pick:
        FinaleDraw(canvas, view).background(GameColors.night);
    }
    canvas.restore();
  }

  /// 화면이 밀린 만큼 옮겨 그린다. 밀려도 가장자리가 비지 않게 넓게 칠한다.
  void _kicked(Canvas canvas, Rect view, FinaleStage stage) {
    final kick = scene.kick;
    if (!kick.moving) {
      paintStage(canvas, view, stage);
      return;
    }
    canvas
      ..save()
      ..translate(kick.x, kick.y);
    paintStage(canvas, view.inflate(kick.most), stage);
    canvas.restore();
  }

  /// 위 막대 글자 뒤에 옅은 막을 깔아, 무엇이 지나가도 안내가 읽히게 한다.
  void _headerShade(Canvas canvas, Rect view, Color color) {
    final top = Rect.fromLTRB(view.left, view.top, view.right, 146);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.55),
            color.withValues(alpha: 0.86),
            color.withValues(alpha: 0.86),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 0.86, 1],
        ).createShader(top),
    );
  }

  /// 문을 지난다: 화면이 반 바퀴 돌며 다음 스테이지가 된다.
  void _door(Canvas canvas, Rect view) {
    final d = FinaleDraw(canvas, view)..background(GameColors.night);
    final t = scene.t;
    final old = t < 0.5;
    final shown = old ? scene.from : scene.stage;
    if (shown == null) return;
    // 0 → 1 → 0: 가운데서 가장 작고 가장 많이 돌아 있다.
    final k = Curves.easeInOutCubic.transform(old ? t * 2 : (1 - t) * 2);
    if (scene.still) {
      paintStage(canvas, view, shown);
      canvas.drawRect(view, d.fill(GameColors.night.withValues(alpha: k)));
      return;
    }
    final angle = scene.turn * (old ? k : -k) * pi / 2;
    final c = view.center;
    // 지나간 각도의 테두리 잔상
    for (var i = 3; i >= 1; i--) {
      if (k < 0.05) break;
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(angle - scene.turn * i * 0.12 * k)
        ..scale(1 - k * 0.46)
        ..translate(-c.dx, -c.dy)
        ..drawRect(view, d.line(GameColors.gray(120, 0.5 - i * 0.12), 2))
        ..restore();
    }
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle)
      ..scale(1 - k * 0.46)
      ..translate(-c.dx, -c.dy)
      ..clipRect(view);
    paintStage(canvas, view, shown);
    canvas.restore();
    if (k < 0.25) return;
    // 도는 화면 앞을 달리는 주인공
    final alpha = clampD((k - 0.25) * 2, 0, 1);
    final x = lerpD(130, 263, t), y = c.dy + 96;
    canvas.saveLayer(view, Paint()..color = GameColors.gray(255, alpha));
    // 어두운 스테이지 위에서도 주인공이 보이게 빛을 받친다.
    final glow = Rect.fromCircle(center: Offset(x, y - 40), radius: 120);
    canvas.drawRect(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [GameColors.gray(255, 0.75), GameColors.gray(255, 0)],
        ).createShader(glow),
    );
    for (var i = 1; i < 4; i++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x - i * 17, y - 44 + i * 3),
          width: 54,
          height: 54,
        ),
        d.fill(GameColors.gray(120, 0.36 - i * 0.09)),
      );
    }
    d.heroSide(
      x,
      y,
      56,
      lean: -0.2 * scene.turn,
      stretch: 0.06,
      stride: t * 30,
    );
    canvas.restore();
  }

  /// 잡힌 순간의 장면을 위쪽에 남긴다. 아래는 어둠이 올라온다.
  void _failed(Canvas canvas, Rect view, FinaleStage stage) {
    final lift = min(0.0, 262 - stage.focusY) * scene.t;
    canvas
      ..save()
      ..translate(0, lift);
    _kicked(canvas, view.shift(Offset(0, -lift)), stage);
    canvas.restore();
    // 위 막대 글자가 어느 스테이지에서든 읽히게 어둡게 깐다.
    final top = Rect.fromLTRB(view.left, view.top, view.right, 200);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            GameColors.gray(22, 0.86),
            GameColors.gray(22, 0.8),
            GameColors.gray(22, 0),
          ],
          stops: const [0, 0.58, 1],
        ).createShader(top),
    );
  }

  void _lapDone(Canvas canvas, Rect view) {
    final d = FinaleDraw(canvas, view)..background(GameColors.gray(246));
    d.light(
      [
        const Offset(150, 118),
        const Offset(243, 118),
        Offset(330, view.bottom),
        Offset(63, view.bottom),
      ],
      const Offset(196, 118),
      Offset(196, view.bottom),
    );
    for (var i = 0; i < 40; i++) {
      final a = FinaleDraw.hash(i), b = FinaleDraw.hash(i + 31);
      final x = view.left + view.width * a;
      // 가운데 주인공과 글자 자리는 비운다.
      final y = 118 + b * 280 * (x - worldW / 2).abs() / 196;
      final s = 12 + FinaleDraw.hash(i + 77) * 32;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(a * 5)
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          d.fill(GameColors.gray(44, 1 - b * 0.85)),
        )
        ..restore();
    }
    d.heroSide(worldW / 2, 366, 45);
  }

  @override
  bool shouldRepaint(FinalePainter old) =>
      old.scene != scene || old.fit != fit || old.phase != phase;
}
