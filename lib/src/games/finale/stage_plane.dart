import 'dart:math';

import 'finale_stage.dart';

/// 나를 향해 오는 총알. [tx], [ty]는 내 자리에서 지나갈 곳.
class Bullet {
  Bullet(this.fromX, this.fromY, this.tx, this.ty, this.flight) : left = flight;
  final double fromX, fromY, tx, ty, flight;

  /// 닿기까지 남은 시간.
  double left;
}

class EnemyJet {
  EnemyJet(this.x, this.y, this.depth);
  double x, y, depth;
  double age = 0;
  double fireIn = 1;
  double locked = 0;

  /// 맞아서 떨어지는 중이면 흐른 시간.
  double? down;
}

/// 뒤에서 쫓아오는 큰 비행기의 조준(3·5바퀴).
class ChaserLock {
  ChaserLock(this.x, this.y);
  double x, y;
  double t = 0;
  static const aimTime = 1.7, fireTime = 2.4;
}

/// 7. 비행기: 조종석에서 기울여 총알을 피하며 빛나는 문까지 난다.
class PlaneStage extends FinaleStage {
  PlaneStage({required super.lap, required this._random});

  final Random _random;

  @override
  StageId get id => StageId.plane;

  /// 문까지 걸리는 시간(초).
  late final double length = switch (lap) {
    4 => 65,
    5 => 75,
    _ => 15.0 + lap * 15,
  };

  /// 적의 수와 빠르기를 정하는 값. 4바퀴부터는 천천히 오른다.
  late final double _heat = lap <= 3 ? lap + 0.0 : 3 + (lap - 3) * 0.3;

  /// 큰 비행기가 쫓아오는지. 5바퀴에는 쉬지 않고 쫓아온다.
  bool get chased => lap == 3 || lap == 5;

  /// 옆바람(4바퀴부터). -1이면 왼쪽, 1이면 오른쪽으로 민다. 0이면 잔잔하다.
  double wind = 0;
  double _windIn = 5;
  static const _windPush = 0.55;

  /// 비행기 자리(-1~1).
  double x = 0, y = 0;
  double _tx = 0, _ty = 0;
  double roll = 0;

  /// 남은 방어막. 0이 되면 끝.
  static const maxShield = 3;
  int shield = maxShield;

  /// 맞은 직후 잠깐은 다시 맞지 않는다.
  double safe = 0;
  final List<Bullet> bullets = [];
  final List<EnemyJet> jets = [];
  ChaserLock? chaser;
  double _chaserIn = 9;
  double _jetIn = 1;
  int downed = 0;
  final Set<StageKey> _keys = {};

  /// 구름(2바퀴부터): 총알이 이보다 멀면 흐리게 보인다(초).
  double? get cloud => lap >= 2 ? 1.15 : null;

  static const hitR = 0.17;

  @override
  double get progress => clampD(time / length, 0, 1);

  @override
  double get focusY => 420;

  double get _remaining => length - time;

  @override
  void step(double dt) {
    if (lap >= 4) _blow(dt);
    _steer(dt);
    safe = max(0, safe - dt);
    if (time >= length) {
      clear();
      return;
    }
    _fly(dt);
    _shots(dt);
    if (isPlaying && chased) _chase(dt);
  }

  /// 1.8초 불고 3초쯤 쉰다.
  void _blow(double dt) {
    _windIn -= dt;
    if (_windIn <= 0) {
      if (wind == 0) {
        wind = _random.nextBool() ? 1 : -1;
        _windIn = 1.8;
        cue(StageCue.place);
      } else {
        wind = 0;
        _windIn = 2.4 + _random.nextDouble() * 1.4;
      }
    }
    _tx = clampD(_tx + wind * _windPush * dt, -1, 1);
  }

  void _steer(double dt) {
    if (_keys.isNotEmpty) {
      double axis(StageKey a, StageKey b) =>
          (_keys.contains(b) ? 1.0 : 0.0) - (_keys.contains(a) ? 1.0 : 0.0);
      _tx = clampD(_tx + axis(StageKey.left, StageKey.right) * 2.4 * dt, -1, 1);
      _ty = clampD(_ty + axis(StageKey.up, StageKey.down) * 2.4 * dt, -1, 1);
    }
    final before = x;
    // 손가락을 바짝 따라간다(늦게 따라오면 반응이 느리게 느껴진다).
    x = lerpD(x, _tx, min(1, 15 * dt));
    y = lerpD(y, _ty, min(1, 15 * dt));
    final turn = clampD((x - before) / dt * 0.3 + (_tx - x) * 0.5, -0.5, 0.5);
    roll = lerpD(roll, turn, min(1, 9 * dt));
  }

  void _fly(double dt) {
    _jetIn -= dt;
    if (_jetIn <= 0 && jets.length < 1 + _heat.floor() && _remaining > 4) {
      _jetIn = 2.4 - _heat * 0.25;
      jets.add(
        EnemyJet(
          _random.nextDouble() * 1.7 - 0.85,
          _random.nextDouble() * 1.2 - 0.9,
          3.4,
        )..fireIn = 0.9,
      );
    }
    for (final j in List.of(jets)) {
      j.age += dt;
      final d = j.down;
      if (d != null) {
        j.down = d + dt;
        j.y += dt * 0.9;
        if (d > 1.2) jets.remove(j);
        continue;
      }
      j.depth = approach(j.depth, 1.7, 0.5 * dt);
      j.x += sin(j.age * 1.1 + j.y * 5) * 0.22 * dt;
      if (j.age > 9) {
        jets.remove(j);
        continue;
      }
      // 앞에 겨누고 있으면 저절로 쏜다.
      if ((j.x - x).abs() < 0.3 && (j.y - y).abs() < 0.42) {
        j.locked += dt;
        if (j.locked > 0.8) {
          j.down = 0;
          downed += 1;
          bump(0, -3);
          cue(StageCue.success);
          continue;
        }
      } else {
        j.locked = max(0, j.locked - dt);
      }
      j.fireIn -= dt;
      if (j.fireIn <= 0 && time > 2.5 && _remaining > 2) {
        j.fireIn = 2.1 - _heat * 0.22 + _random.nextDouble() * 0.6;
        _fire(j);
      }
    }
  }

  void _fire(EnemyJet j) {
    final flight = 1.75 - _heat * 0.08;
    void shoot(double tx, double ty) => bullets.add(
      Bullet(j.x, j.y, clampD(tx, -1.2, 1.2), clampD(ty, -1.2, 1.2), flight),
    );
    switch (_random.nextInt(3)) {
      case 0:
        // 지금 자리로 한 발.
        shoot(x, y);
      case 1:
        // 옆으로 늘어선 세 발.
        for (final d in const [-0.5, 0.0, 0.5]) {
          shoot(x + d, y);
        }
      default:
        // 세로로 늘어선 세 발.
        for (final d in const [-0.5, 0.0, 0.5]) {
          shoot(x, y + d);
        }
    }
  }

  void _shots(double dt) {
    for (final b in List.of(bullets)) {
      b.left -= dt;
      if (b.left > 0) continue;
      bullets.remove(b);
      final dx = b.tx - x, dy = b.ty - y;
      final d = sqrt(dx * dx + dy * dy);
      if (d < hitR) {
        _hurt();
        if (!isPlaying) return;
      } else if (d < hitR * 2) {
        cue(StageCue.tap);
      }
    }
  }

  void _hurt() {
    if (safe > 0 || inGrace) return;
    shield -= 1;
    safe = 1.2;
    bump(6, 8);
    cue(StageCue.danger);
    if (shield <= 0) fail();
  }

  void _chase(double dt) {
    final c = chaser;
    if (c == null) {
      _chaserIn -= dt;
      if (_chaserIn > 0 || _remaining < 4) return;
      _chaserIn = lap == 5 ? 1.2 : 3.4;
      chaser = ChaserLock(x, y);
      return;
    }
    c.t += dt;
    if (c.t < ChaserLock.aimTime) {
      c.x = lerpD(c.x, x, min(1, 3 * dt));
      c.y = lerpD(c.y, y, min(1, 3 * dt));
    } else if (c.t >= ChaserLock.fireTime) {
      chaser = null;
      final dx = c.x - x, dy = c.y - y;
      if (sqrt(dx * dx + dy * dy) < 0.3) _hurt();
    }
  }

  @override
  void pointerMove(double px, double py, double dx, double dy) {
    _tx = clampD(_tx + dx / 130, -1, 1);
    _ty = clampD(_ty + dy / 150, -1, 1);
  }

  @override
  void pointerCancel() => _keys.clear();

  @override
  void keyDown(StageKey k) => _keys.add(k);

  @override
  void keyUp(StageKey k) => _keys.remove(k);

  /// 테스트 봇용: 가려는 자리.
  void steerTo(double tx, double ty) {
    _tx = clampD(tx, -1, 1);
    _ty = clampD(ty, -1, 1);
  }
}
