import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import '../../widgets/game_icons.dart';
import 'shooter_engine.dart';
import 'shooter_sprites.dart';

/// 판을 다시 그리라고 알리는 신호(매 프레임 setState 대신).
class SkyRepaint extends ChangeNotifier {
  /// 구름이 흐른 거리(판 좌표).
  double drift = 0;

  /// 옆으로 움직일 때 내 비행기가 기우는 정도(-1~1).
  double bank = 0;
  double? _lastX;

  /// 폭탄이 퍼지는 고리: 가운데와 진행(0~1). 없으면 null.
  Offset ringAt = Offset.zero;
  double? ringT;

  static const _ringSeconds = 0.45;

  void ring(double x, double y) {
    ringAt = Offset(x, y);
    ringT = 0;
  }

  /// 새 판: 하던 그림 효과를 지운다.
  void calm() {
    bank = 0;
    _lastX = ringT = null;
  }

  /// 그림만 흐르는 시간. [x]는 내 비행기 자리.
  void advance(double seconds, double x) {
    if (seconds <= 0) return;
    drift += seconds * 30;
    final speed = (x - (_lastX ?? x)) / seconds;
    _lastX = x;
    final want = (speed / 420).clamp(-1.0, 1.0);
    bank += (want - bank) * (1 - exp(-14 * seconds));
    final t = ringT;
    if (t != null) {
      final next = t + seconds / _ringSeconds;
      ringT = next >= 1 ? null : next;
    }
  }

  void notify() => notifyListeners();
}

/// 하늘(판) 그림. 엔진 상태를 그릴 때 직접 읽는다.
class ShooterBoardPainter extends CustomPainter {
  ShooterBoardPainter({required this.engine, required this.sky})
    : super(repaint: sky);

  final ShooterEngine engine;
  final SkyRepaint sky;

  /// 구름 자리(Figma 41): x, y, 폭.
  static const _clouds = [
    (24.0, 120.0, 92.0),
    (236.0, 250.0, 104.0),
    (60.0, 430.0, 80.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas
      ..save()
      ..scale(size.width / skyW, size.height / skyH);
    const loop = skyH + 60;
    for (final (x, y, w) in _clouds) {
      ShooterSprites.cloud(
        canvas,
        Offset(x, (y + 30 + sky.drift) % loop - 30),
        w,
      );
    }
    final e = engine;
    // 엔진의 두 걸음 사이를 이어 그린다. 내 비행기는 손가락 자리 그대로.
    final k = e.blend;
    double mix(double a, double b) => a + (b - a) * k;
    for (final f in e.fading) {
      // 맞은 적은 번쩍이지 않고 작아지며 사라지고, 조각이 흩어진다.
      _pieces(canvas, f);
      ShooterSprites.foe(
        canvas,
        f.kind,
        Offset(f.x, f.y),
        scale: 1 - f.age / Fading.life,
      );
    }
    for (final f in e.foes) {
      ShooterSprites.foe(
        canvas,
        f.kind,
        Offset(mix(f.px, f.x), mix(f.py, f.y)),
      );
    }
    for (final i in e.items) {
      ShooterSprites.item(canvas, Offset(i.x, mix(i.py, i.y)));
    }
    for (final s in e.shots) {
      ShooterSprites.shot(canvas, Offset(s.x, mix(s.py, s.y) - 7));
    }
    if (!e.isOver) {
      final at = Offset(e.x, e.y);
      // 보호받는 동안은 깜빡이지 않고 옅게.
      ShooterSprites.player(
        canvas,
        at,
        bank: sky.bank,
        color: e.safe > 0 ? GameColors.foeSmall : GameColors.ink,
      );
    }
    final ring = sky.ringT;
    if (ring != null) {
      final out = Curves.easeOutCubic.transform(ring);
      canvas.drawCircle(
        sky.ringAt,
        20 + out * 420,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 * (1 - ring) + 1
          ..color = GameColors.gray(120, 0.5 * (1 - ring)),
      );
    }
    // 피해야 할 것은 맨 위에.
    for (final b in e.bullets) {
      ShooterSprites.bullet(canvas, Offset(mix(b.px, b.x), mix(b.py, b.y)));
    }
    final boss = e.boss;
    if (boss != null) {
      RRect bar(double w) => RRect.fromRectAndRadius(
        Rect.fromLTWH(16, 16, w, 6),
        const Radius.circular(3),
      );
      canvas
        ..drawRRect(bar(329), Paint()..color = GameColors.border)
        ..drawRRect(
          bar(329 * boss.hp / boss.maxHp),
          Paint()..color = GameColors.ink,
        );
    }
    canvas.restore();
  }

  /// 떨어진 적에서 흩어지는 네모 조각. 자리로만 정해져 저장할 것이 없다.
  static void _pieces(Canvas canvas, Fading f) {
    final t = f.age / Fading.life;
    final out = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final n = f.kind == FoeKind.small ? 5 : (f.kind == FoeKind.boss ? 18 : 9);
    final paint = Paint()
      ..color = GameColors.sub.withValues(alpha: (1 - t).clamp(0.0, 1.0));
    for (var i = 0; i < n; i++) {
      final a = i * 2 * pi / n + f.x;
      final far = (i.isEven ? 1.5 : 1.0) * (f.kind.halfW * 0.6 + 12) * out;
      final size = (i % 3 + 3) * (1 - t * 0.6);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(f.x + cos(a) * far, f.y + sin(a) * far),
          width: size,
          height: size,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(ShooterBoardPainter old) =>
      old.engine != engine || old.sky != sky;
}

/// 남은 비행기 세 대(잃은 것은 옅게).
class PlanesLeft extends StatelessWidget {
  const PlanesLeft({super.key, required this.count, required this.label});

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _small, maxLines: 1, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 6),
      CustomPaint(size: const Size(91, 29), painter: _PlanesPainter(count)),
    ],
  );
}

class _PlanesPainter extends CustomPainter {
  const _PlanesPainter(this.count);
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < maxPlanes; i++) {
      ShooterSprites.player(
        canvas,
        Offset(13.2 + i * 32, size.height / 2),
        scale: 0.6,
        color: i < count ? GameColors.ink : GameColors.border,
      );
    }
  }

  @override
  bool shouldRepaint(_PlanesPainter old) => old.count != count;
}

/// 폭탄 버튼(60). 누르는 순간 쓴다.
class BombButton extends StatefulWidget {
  const BombButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onPressed,
    required this.onPointer,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  /// 이 버튼을 누른 손가락(운전에서 뺀다).
  final void Function(int pointer) onPointer;

  static const double size = 60;

  @override
  State<BombButton> createState() => _BombButtonState();
}

class _BombButtonState extends State<BombButton> {
  int? _pointer;

  void _down(PointerDownEvent e) {
    widget.onPointer(e.pointer);
    if (!widget.enabled || _pointer != null) return;
    setState(() => _pointer = e.pointer);
    widget.onPressed();
  }

  void _up(PointerEvent e) {
    if (_pointer == e.pointer) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: widget.enabled,
    label: widget.label,
    onTap: widget.enabled ? widget.onPressed : null,
    child: ExcludeSemantics(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: SizedBox(
          width: BombButton.size + 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: _pointer == null ? 1 : 0.92,
                duration: const Duration(milliseconds: 70),
                child: Container(
                  width: BombButton.size,
                  height: BombButton.size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _pointer == null
                        ? GameColors.surface
                        : GameColors.divider,
                    shape: BoxShape.circle,
                  ),
                  child: GameIcon(
                    LineIcon.bomb,
                    size: 26,
                    color: widget.enabled ? GameColors.ink : GameColors.border,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(widget.label, style: _small, maxLines: 1),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

const _small = TextStyle(
  fontFamily: GameText.family,
  fontSize: 12,
  height: 15 / 12,
  color: GameColors.sub,
);
