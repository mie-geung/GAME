import 'dart:math';

import 'package:game/src/games/shooter/shooter_engine.dart';

/// 사람처럼 조금 늦게(0.15초마다) 보고 피하며 쏘는 봇.
/// 갈 만한 자리 몇 곳 가운데 앞으로 0.9초 동안 가장 안전한 곳을 고른다.
class ShooterBot {
  ShooterBot(this.e, {this.reactMs = 150, this.slip = 0, int seed = 0})
    : _random = Random(seed);

  /// 이 시간마다 다시 본다.
  final int reactMs;

  /// 손이 빗나가는 정도(판 좌표).
  final double slip;
  final Random _random;

  final ShooterEngine e;
  double _tx = skyW / 2, _ty = skyH - 104;
  int _ms = 0;

  static const speed = 260.0;

  void tick(int ms) {
    _ms += ms;
    if (_ms >= reactMs) {
      _ms = 0;
      _choose();
    }
    final dx = _tx - e.x, dy = _ty - e.y;
    final d = sqrt(dx * dx + dy * dy);
    final step = speed * ms / 1000;
    if (d > 1) e.moveBy(dx / d * min(d, step), dy / d * min(d, step));
    e.tick(ms);
  }

  void _choose() {
    var best = double.infinity;
    final at = (e.x, e.y);
    for (var i = -3; i <= 3; i++) {
      for (var j = -1; j <= 1; j++) {
        final tx = (at.$1 + i * 32).clamp(playerMarginX, skyW - playerMarginX);
        final ty = (at.$2 + j * 36).clamp(300.0, skyH - playerMarginY);
        final c = _cost(tx, ty);
        if (c < best) {
          best = c;
          _tx = tx;
          _ty = ty;
        }
      }
    }
    _tx += (_random.nextDouble() * 2 - 1) * slip;
    _ty += (_random.nextDouble() * 2 - 1) * slip;
    if (best > 60 && e.bullets.length > 8 && e.safe <= 0) e.bomb();
  }

  double _cost(double tx, double ty) {
    var cost = 0.0;
    final d = sqrt(pow(tx - e.x, 2) + pow(ty - e.y, 2));
    for (var t = 0.1; t < 0.9; t += 0.1) {
      final k = d < 1 ? 1.0 : min(1.0, speed * t / d);
      final px = e.x + (tx - e.x) * k, py = e.y + (ty - e.y) * k;
      for (final b in e.bullets) {
        final r = sqrt(
          pow(b.x + b.vx * t - px, 2) + pow(b.y + b.vy * t - py, 2),
        );
        if (r < 18) {
          cost += 100;
        } else if (r < 32) {
          cost += 8;
        }
      }
      for (final f in e.foes) {
        final fy = f.y + (f.kind == FoeKind.small ? 160 * t : 0);
        if ((f.x - px).abs() < f.kind.halfW + 16 &&
            (fy - py).abs() < f.kind.halfH + 18) {
          cost += 100;
        }
      }
    }
    // 겨눌 상대와 + 쪽으로.
    var aim = 200.0;
    for (final f in e.foes) {
      if (f.y > 0 && f.y < ty) aim = min(aim, (f.x - tx).abs());
    }
    for (final i in e.items) {
      aim = min(aim, (i.x - tx).abs() * 0.5);
    }
    return cost + aim * 0.1 + (ty - 456).abs() * 0.02;
  }
}
