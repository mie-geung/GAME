/// 비행기 슈팅 규칙(순수 Dart, 화면과 무관).
///
/// 판은 361×560 고정 세계이고(Figma 41과 1:1) 화면이 크기에 맞춰 늘린다.
/// 시간은 밖에서 [ShooterEngine.tick]으로 넣어 준다. 안에서는 1/60초씩 나아간다.
library;

import 'dart:math';

const double skyW = 361, skyH = 560;

/// 점수의 최댓값(2³¹-1).
const int maxShooterScore = 0x7FFFFFFF;

/// 1초의 걸음 수.
const int stepsPerSecond = 60;
const double _dt = 1 / stepsPerSecond;

/// 한 번의 [ShooterEngine.tick]에 넣을 수 있는 가장 긴 시간(ms).
const int maxShooterTickMs = 100;

const int maxPlanes = 3, maxPower = 3, maxBombs = 9;
const int startBombs = 2;

/// 대장이 나오기까지(초).
const double waveSeconds = 45;

/// 이 단계부터는 더 빨라지지 않는다.
const int hardestStage = 15;
const int maxStage = 9999;

/// 단계마다 늘어나는 대장의 힘.
const int bossHpPerStage = 25;

/// 맞은 뒤 다시 맞지 않는 시간, 이어 할 때 보호 시간(초).
const double hurtSafe = 2, resumeSafe = 1;

const double playerHitR = 7;
const double foeBulletR = 5;

/// 내 비행기가 갈 수 있는 끝(판 가장자리에서).
const double playerMarginX = 22, playerMarginY = 26;

/// 작은 적(내려오기만), 쏘는 적(머물며 쏨), 대장.
enum FoeKind {
  small(hp: 1, score: 50, halfW: 14, halfH: 12),
  gunner(hp: 6, score: 200, halfW: 26, halfH: 16),
  boss(hp: 140, score: 1000, halfW: 84, halfH: 34);

  const FoeKind({
    required this.hp,
    required this.score,
    required this.halfW,
    required this.halfH,
  });

  final int hp, score;

  /// 맞는 범위(가운데에서).
  final double halfW, halfH;
}

class Foe {
  Foe(
    this.kind,
    this.x,
    this.y, {
    required this.hp,
    required this.maxHp,
    this.homeX = 0,
    this.sway = 0,
    this.stopY = 0,
    this.age = 0,
    this.fireIn = 0,
    this.volley = 0,
  });

  final FoeKind kind;
  double x, y;

  /// 한 걸음 전 자리. 화면이 두 자리 사이를 이어 그린다.
  late double px = x, py = y;
  int hp;
  final int maxHp;

  /// 흔들림의 가운데 x와 폭.
  double homeX, sway;

  /// 쏘는 적·대장이 멈추는 높이.
  double stopY;
  double age;

  /// 다음에 쏘기까지(초).
  double fireIn;

  /// 지금까지 쏜 횟수(대장의 순서).
  int volley;
}

/// 내 총알.
class Shot {
  Shot(this.x, this.y);
  final double x;
  double y;
  late double py = y;
}

/// 빨간 총알.
class FoeBullet {
  FoeBullet(this.x, this.y, this.vx, this.vy);
  double x, y;
  late double px = x, py = y;
  final double vx, vy;
}

/// + (총알 한 줄 늘리기).
class PowerItem {
  PowerItem(this.x, this.y);
  final double x;
  double y;
  late double py = y;
}

/// 방금 맞아 사라지는 적(그림만, 저장하지 않음).
class Fading {
  Fading(this.kind, this.x, this.y);
  final FoeKind kind;
  final double x, y;
  double age = 0;
  static const life = 0.25;
}

/// 화면이 진동·저장에 쓰는 일.
///
/// [hit]은 쏘는 적을 떨어뜨린 것(화면이 살짝 흔들린다).
enum ShooterEvent { hurt, item, bomb, hit, bossIn, stageUp, over }

class ShooterEngine {
  ShooterEngine({required this._random});

  final Random _random;

  double x = skyW / 2, y = skyH - 104;
  int planes = maxPlanes;
  int bombs = startBombs;

  /// 총알 줄 수(1~3).
  int power = 1;
  int stage = 1;
  int score = 0;

  /// 남은 보호 시간(초).
  double safe = 0;

  /// 이 단계에서 흐른 시간(대장이 나오면 멈춤).
  double stageTime = 0;
  int gunnersDown = 0;
  bool isOver = false;

  final List<Foe> foes = [];
  final List<Shot> shots = [];
  final List<FoeBullet> bullets = [];
  final List<PowerItem> items = [];
  final List<Fading> fading = [];

  double _spawnIn = 1;
  double _shotIn = 0;
  int _acc = 0;

  /// 점수·남은 비행기·폭탄·단계·대장이 바뀔 때마다 커진다.
  int statsRevision = 0;

  final List<ShooterEvent> _events = [];

  /// 쌓인 일을 꺼내고 비운다.
  List<ShooterEvent> takeEvents() {
    if (_events.isEmpty) return const [];
    final out = List.of(_events);
    _events.clear();
    return out;
  }

  Foe? get boss {
    for (final f in foes) {
      if (f.kind == FoeKind.boss) return f;
    }
    return null;
  }

  /// 빠르기 단계(0~14).
  int get _hard => min(stage, hardestStage) - 1;

  // ---- 입력 ----

  /// 판 좌표로 [dx], [dy]만큼 움직인다.
  void moveBy(double dx, double dy) {
    if (isOver || !dx.isFinite || !dy.isFinite) return;
    x = (x + dx).clamp(playerMarginX, skyW - playerMarginX);
    y = (y + dy).clamp(playerMarginY, skyH - playerMarginY);
  }

  /// 폭탄: 빨간 총알이 모두 사라진다. 썼으면 true.
  bool bomb() {
    if (isOver || bombs <= 0) return false;
    bombs--;
    bullets.clear();
    statsRevision++;
    _events.add(ShooterEvent.bomb);
    return true;
  }

  // ---- 시간 ----

  void tick(int ms) => tickMicros(ms.clamp(0, maxShooterTickMs) * 1000);

  /// 화면은 1/1000ms까지 넣는다(ms로 자르면 프레임마다 움직임이 고르지 않다).
  void tickMicros(int us) {
    if (isOver) return;
    _acc += us.clamp(0, maxShooterTickMs * 1000) * stepsPerSecond;
    while (_acc >= _stepAcc && !isOver) {
      _acc -= _stepAcc;
      _step();
    }
  }

  static const _stepAcc = 1000000;

  /// 앞 걸음(0)과 지금 걸음(1) 사이 어디쯤인지. 화면이 걸음 사이를 이어
  /// 그려서, 60번·120번 어떤 화면에서도 끊기지 않는다.
  double get blend => isOver ? 1 : _acc / _stepAcc;

  void _keepLast() {
    for (final f in foes) {
      f
        ..px = f.x
        ..py = f.y;
    }
    for (final s in shots) {
      s.py = s.y;
    }
    for (final b in bullets) {
      b
        ..px = b.x
        ..py = b.y;
    }
    for (final i in items) {
      i.py = i.y;
    }
  }

  void _step() {
    _keepLast();
    safe = max(0, safe - _dt);
    _fire();
    _spawn();
    _moveAll();
    // 내 총알이 먼저다: 같은 걸음에 대장과 내가 함께 맞으면 대장이 쓰러진다.
    _hitFoes();
    _pickItems();
    _hitPlayer();
  }

  void _fire() {
    _shotIn -= _dt;
    if (_shotIn > 0) return;
    _shotIn += 0.16;
    for (var i = 0; i < power; i++) {
      shots.add(Shot(x + (i - (power - 1) / 2) * 12, y - 30));
    }
  }

  void _spawn() {
    if (boss != null) return;
    if (stageTime >= waveSeconds) {
      // 남은 적이 지나간 뒤 대장이 나온다.
      if (foes.isEmpty) _spawnBoss();
      return;
    }
    stageTime += _dt;
    _spawnIn -= _dt;
    if (_spawnIn > 0) return;
    _spawnIn += max(0.9, 2.5 - _hard * 0.13);
    final first = stageTime < 5 && stage == 1;
    switch (first ? 0 : _random.nextInt(5)) {
      case 0:
        // 비스듬히 세 대.
        final right = _random.nextBool();
        final x0 = 40 + _random.nextDouble() * 180;
        for (var i = 0; i < 3; i++) {
          _small(right ? x0 + i * 42 : skyW - x0 - i * 42, -16.0 - i * 32);
        }
      case 1:
        // 한 줄로 흔들리며.
        final x0 = 90 + _random.nextDouble() * (skyW - 180);
        for (var i = 0; i < 4; i++) {
          _small(x0, -16.0 - i * 44, sway: 50);
        }
      case 2:
        // 나란히 세 대.
        final x0 = 50 + _random.nextDouble() * (skyW - 220);
        for (var i = 0; i < 3; i++) {
          _small(x0 + i * 60, i == 1 ? -16 : -46);
        }
      default:
        final n = stage >= 3 && _random.nextInt(3) == 0 ? 2 : 1;
        for (var i = 0; i < n; i++) {
          _gunner(i);
        }
    }
  }

  void _small(double x, double y, {double sway = 0}) =>
      foes.add(Foe(FoeKind.small, x, y, hp: 1, maxHp: 1, homeX: x, sway: sway));

  void _gunner(int index) {
    // 머무는 자리가 서로 겹치지 않게 왼쪽·오른쪽을 번갈아 고른다.
    final here = foes.where((f) => f.kind == FoeKind.gunner).length;
    if (here >= 3) return;
    final half = (skyW - 80) / 2;
    final left = index == 0 ? _random.nextBool() : foes.last.homeX > skyW / 2;
    final gx = 40 + _random.nextDouble() * half + (left ? 0 : half);
    foes.add(
      Foe(
        FoeKind.gunner,
        gx,
        -24,
        hp: FoeKind.gunner.hp,
        maxHp: FoeKind.gunner.hp,
        homeX: gx,
        sway: 18,
        stopY: 60 + _random.nextDouble() * 110,
        fireIn: 1.2,
      ),
    );
  }

  void _spawnBoss() {
    final hp = FoeKind.boss.hp + _hard * bossHpPerStage;
    foes.add(
      Foe(
        FoeKind.boss,
        skyW / 2,
        -60,
        hp: hp,
        maxHp: hp,
        homeX: skyW / 2,
        sway: 66,
        stopY: 100,
        fireIn: 2.2,
      ),
    );
    statsRevision++;
    _events.add(ShooterEvent.bossIn);
  }

  double get _bulletSpeed => 135.0 + _hard * 15;

  void _aim(Foe f, double fromY, double turn, [double speed = 1]) {
    if (bullets.length >= maxFoeBullets) return;
    final a = atan2(y - fromY, x - f.x) + turn;
    final v = _bulletSpeed * speed;
    bullets.add(FoeBullet(f.x, fromY, cos(a) * v, sin(a) * v));
  }

  void _moveAll() {
    for (final s in shots) {
      s.y -= 540 * _dt;
    }
    shots.removeWhere((s) => s.y < -10);
    for (final b in bullets) {
      b
        ..x += b.vx * _dt
        ..y += b.vy * _dt;
    }
    bullets.removeWhere(
      (b) => b.x < -8 || b.x > skyW + 8 || b.y < -8 || b.y > skyH + 8,
    );
    for (final i in items) {
      i.y += 70 * _dt;
    }
    items.removeWhere((i) => i.y > skyH + 16);
    for (final f in fading) {
      f.age += _dt;
    }
    fading.removeWhere((f) => f.age >= Fading.life);
    for (final f in foes) {
      f.age += _dt;
      switch (f.kind) {
        case FoeKind.small:
          f.y += (125 + _hard * 14) * _dt;
          f.x = f.homeX + sin(f.age * 2.4) * f.sway;
        case FoeKind.gunner:
          _moveGunner(f);
        case FoeKind.boss:
          _moveBoss(f);
      }
    }
    foes.removeWhere((f) => f.y > skyH + 40);
  }

  void _moveGunner(Foe f) {
    // 내려와 6초쯤 머물다 아래로 지나간다.
    if (f.age > 7.5) {
      f.y += 150 * _dt;
    } else {
      f.y = min(f.stopY, f.y + 110 * _dt);
    }
    f.x = f.homeX + sin(f.age * 1.3) * f.sway;
    f.fireIn -= _dt;
    // 나보다 아래로 내려갔거나 나가는 중이면 쏘지 않는다.
    if (f.fireIn > 0 || f.age > 7.5 || f.y > y - 60) return;
    f.fireIn = max(0.9, 1.8 - _hard * 0.1);
    f.volley++;
    _aim(f, f.y + 18, 0);
    if (stage >= 3) {
      _aim(f, f.y + 18, 0.28);
      _aim(f, f.y + 18, -0.28);
    }
  }

  void _moveBoss(Foe f) {
    if (f.y < f.stopY) {
      f
        ..y = min(f.stopY, f.y + 90 * _dt)
        ..age = 0;
      return;
    }
    f.x = f.homeX + sin(f.age * 0.7) * f.sway;
    f.fireIn -= _dt;
    if (f.fireIn > 0) return;
    f.volley++;
    f.fireIn = max(0.75, 1.35 - _hard * 0.06);
    final from = f.y + 40;
    if (f.volley % 3 == 0) {
      // 나를 향해 빠른 세 발.
      for (final t in const [-0.12, 0.0, 0.12]) {
        _aim(f, from, t, 1.35);
      }
      return;
    }
    // 부채꼴. 두 가지 각도가 번갈아 나와 가만히 있을 수 없다.
    final n = 5 + min(_hard, 4) ~/ 2 * 2;
    const gap = 0.34;
    for (var i = 0; i < n; i++) {
      final turn = (i - (n - 1) / 2) * gap + (f.volley.isOdd ? gap / 2 : 0);
      _aim(f, from, turn);
    }
  }

  void _hitFoes() {
    for (final s in List.of(shots)) {
      for (final f in foes) {
        if (f.y < -f.kind.halfH) continue;
        if ((s.x - f.x).abs() > f.kind.halfW + 2 ||
            (s.y - f.y).abs() > f.kind.halfH + 7) {
          continue;
        }
        shots.remove(s);
        f.hp--;
        if (f.hp <= 0) _down(f);
        break;
      }
    }
  }

  void _down(Foe f) {
    foes.remove(f);
    fading.add(Fading(f.kind, f.x, f.y));
    switch (f.kind) {
      case FoeKind.small:
        _addScore(f.kind.score);
      case FoeKind.gunner:
        _addScore(f.kind.score);
        gunnersDown = (gunnersDown + 1) % 2;
        if (gunnersDown == 0) items.add(PowerItem(f.x, f.y));
        _events.add(ShooterEvent.hit);
      case FoeKind.boss:
        _addScore(f.kind.score * min(stage, 9));
        bullets.clear();
        bombs = min(maxBombs, bombs + 1);
        stage = min(maxStage, stage + 1);
        stageTime = 0;
        _spawnIn = 2;
        _events.add(ShooterEvent.stageUp);
    }
    statsRevision++;
  }

  void _pickItems() {
    for (final i in List.of(items)) {
      if ((i.x - x).abs() > 32 || (i.y - y).abs() > 34) continue;
      items.remove(i);
      if (power < maxPower) {
        power++;
      } else {
        _addScore(300);
      }
      statsRevision++;
      _events.add(ShooterEvent.item);
    }
  }

  void _hitPlayer() {
    if (safe > 0) return;
    const r = playerHitR + foeBulletR;
    var hit = bullets.any((b) {
      final dx = b.x - x, dy = b.y - y;
      return dx * dx + dy * dy < r * r;
    });
    hit =
        hit ||
        foes.any(
          (f) =>
              (f.x - x).abs() < f.kind.halfW * 0.8 + playerHitR &&
              (f.y - y).abs() < f.kind.halfH * 0.8 + playerHitR,
        );
    if (!hit) return;
    planes--;
    power = max(1, power - 1);
    safe = hurtSafe;
    bullets.removeWhere((b) {
      final dx = b.x - x, dy = b.y - y;
      return dx * dx + dy * dy < 90 * 90;
    });
    statsRevision++;
    if (planes <= 0) {
      planes = 0;
      isOver = true;
      _events.add(ShooterEvent.over);
    } else {
      _events.add(ShooterEvent.hurt);
    }
  }

  void _addScore(int v) => score = min(maxShooterScore, score + v);

  // ---- 저장 ----

  static const int maxFoeBullets = 200, _maxFoes = 60, _maxItems = 20;

  /// 소수 셋째 자리까지만 적는다.
  static double _r(double v) => (v * 1000).roundToDouble() / 1000;

  Map<String, Object?> toJson() => {
    'x': _r(x),
    'y': _r(y),
    'planes': planes,
    'bombs': bombs,
    'power': power,
    'stage': stage,
    'score': score,
    'safe': _r(safe),
    'time': _r(stageTime),
    'spawn': _r(_spawnIn),
    'down': gunnersDown,
    'foes': [
      for (final f in foes)
        {
          'k': f.kind.name,
          'x': _r(f.x),
          'y': _r(f.y),
          'hp': f.hp,
          'max': f.maxHp,
          'hx': _r(f.homeX),
          'sway': _r(f.sway),
          'stop': _r(f.stopY),
          'age': _r(f.age),
          'fire': _r(f.fireIn),
          'n': f.volley,
        },
    ],
    'bullets': [
      for (final b in bullets) [_r(b.x), _r(b.y), _r(b.vx), _r(b.vy)],
    ],
    'items': [
      for (final i in items) [_r(i.x), _r(i.y)],
    ],
  };

  /// 저장에서 되살린다. 형식이 틀리거나 말이 안 되는 상태면 null.
  /// 되살린 판은 잠깐 보호된다([resumeSafe]).
  static ShooterEngine? fromJson(Object? json, {required Random random}) {
    try {
      if (json is! Map) return null;
      final e = ShooterEngine(random: random)
        ..x = _num(json['x'], playerMarginX, skyW - playerMarginX)
        ..y = _num(json['y'], playerMarginY, skyH - playerMarginY)
        ..planes = _int(json['planes'], 1, maxPlanes)
        ..bombs = _int(json['bombs'], 0, maxBombs)
        ..power = _int(json['power'], 1, maxPower)
        ..stage = _int(json['stage'], 1, maxStage)
        ..score = _int(json['score'], 0, maxShooterScore)
        ..safe = max(resumeSafe, _num(json['safe'], 0, hurtSafe))
        ..stageTime = _num(json['time'], 0, waveSeconds + 1)
        .._spawnIn = _num(json['spawn'], -1, 5)
        ..gunnersDown = _int(json['down'], 0, 1);
      for (final raw in _list(json['foes'], _maxFoes)) {
        if (raw is! Map) return null;
        final kind = FoeKind.values.byName(raw['k'] as String);
        if (kind == FoeKind.boss && e.boss != null) return null;
        final most = kind == FoeKind.boss
            ? kind.hp + (hardestStage - 1) * bossHpPerStage
            : kind.hp;
        final maxHp = _int(raw['max'], 1, most);
        e.foes.add(
          Foe(
            kind,
            _num(raw['x'], -100, skyW + 100),
            _num(raw['y'], -200, skyH + 40),
            hp: _int(raw['hp'], 1, maxHp),
            maxHp: maxHp,
            homeX: _num(raw['hx'], -100, skyW + 100),
            sway: _num(raw['sway'], 0, 100),
            stopY: _num(raw['stop'], 0, 300),
            age: _num(raw['age'], 0, 1e6),
            fireIn: _num(raw['fire'], -1e6, 10),
            volley: _int(raw['n'], 0, maxShooterScore),
          ),
        );
      }
      for (final raw in _list(json['bullets'], maxFoeBullets)) {
        if (raw is! List || raw.length != 4) return null;
        e.bullets.add(
          FoeBullet(
            _num(raw[0], -20, skyW + 20),
            _num(raw[1], -20, skyH + 20),
            _num(raw[2], -500, 500),
            _num(raw[3], -500, 500),
          ),
        );
      }
      for (final raw in _list(json['items'], _maxItems)) {
        if (raw is! List || raw.length != 2) return null;
        e.items.add(
          PowerItem(_num(raw[0], -20, skyW + 20), _num(raw[1], -40, skyH + 20)),
        );
      }
      // 멈춰 있는 총알은 사라지지 않으므로 버린다.
      if (e.bullets.any((b) => b.vx.abs() + b.vy.abs() < 1)) return null;
      return e;
    } on Object {
      return null;
    }
  }

  static double _num(Object? v, double lo, double hi) {
    if (v is! num || !v.isFinite || v < lo || v > hi) {
      throw const FormatException('숫자');
    }
    return v.toDouble();
  }

  static int _int(Object? v, int lo, int hi) {
    if (v is! int || v < lo || v > hi) throw const FormatException('정수');
    return v;
  }

  static List<Object?> _list(Object? v, int most) {
    if (v is! List || v.length > most) throw const FormatException('목록');
    return v;
  }
}
