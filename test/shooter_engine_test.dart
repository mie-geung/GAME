import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/shooter/shooter_engine.dart';

import 'support/shooter_bot.dart';

ShooterEngine newEngine([int seed = 1]) => ShooterEngine(random: Random(seed));

/// [seconds]초를 16ms씩 흘린다.
void run(ShooterEngine e, double seconds) {
  for (var ms = 0; ms < seconds * 1000 && !e.isOver; ms += 16) {
    e.tick(16);
  }
}

/// 적이 새로 나오지 않는 판(대장 시간도 아님).
ShooterEngine quiet() {
  final json = newEngine().toJson()..['spawn'] = 5;
  return ShooterEngine.fromJson(json, random: Random(1))!..safe = 0;
}

Foe foe(FoeKind kind, double x, double y, {int? hp}) => Foe(
  kind,
  x,
  y,
  hp: hp ?? kind.hp,
  maxHp: kind.hp,
  homeX: x,
  stopY: y,
  fireIn: 5,
);

/// 말이 되는 상태인지.
void sane(ShooterEngine e) {
  expect(e.x, inInclusiveRange(playerMarginX, skyW - playerMarginX));
  expect(e.y, inInclusiveRange(playerMarginY, skyH - playerMarginY));
  expect(e.planes, inInclusiveRange(0, maxPlanes));
  expect(e.isOver, e.planes == 0);
  expect(e.bombs, inInclusiveRange(0, maxBombs));
  expect(e.power, inInclusiveRange(1, maxPower));
  expect(e.score, greaterThanOrEqualTo(0));
  expect(e.foes.length, lessThan(60));
  expect(e.bullets.length, lessThanOrEqualTo(ShooterEngine.maxFoeBullets));
  expect(e.foes.where((f) => f.kind == FoeKind.boss).length, lessThan(2));
  for (final f in e.foes) {
    expect(f.x.isFinite && f.y.isFinite && f.hp > 0, isTrue);
  }
  for (final b in e.bullets) {
    expect(b.x.isFinite && b.y.isFinite, isTrue);
  }
}

void main() {
  group('내 비행기', () {
    test('처음: 3대, 폭탄 2개, 총알 한 줄, 1단계', () {
      final e = newEngine();
      expect([e.planes, e.bombs, e.power, e.stage, e.score], [3, 2, 1, 1, 0]);
    });

    test('민 만큼 움직이고 판 밖으로 나가지 않는다', () {
      final e = newEngine();
      final x = e.x, y = e.y;
      e.moveBy(10, -20);
      expect([e.x, e.y], [x + 10, y - 20]);
      e.moveBy(1e9, 1e9);
      sane(e);
      e.moveBy(-1e9, -1e9);
      sane(e);
      e.moveBy(double.nan, double.infinity);
      sane(e);
    });

    test('총알은 저절로, 줄 수만큼 나간다', () {
      for (final p in [1, 2, 3]) {
        final e = quiet()..power = p;
        e.tick(17);
        expect(e.shots, hasLength(p));
        final mean = e.shots.map((s) => s.x).reduce((a, b) => a + b) / p;
        expect(mean, closeTo(e.x, 1e-9));
      }
    });

    test('빨간 총알에 맞으면 1대·한 줄 줄고 2초 동안 안 맞는다', () {
      final e = quiet()..power = 3;
      e.bullets.add(FoeBullet(e.x, e.y, 0, 1));
      e.tick(17);
      expect([e.planes, e.power], [2, 2]);
      expect(e.bullets, isEmpty);
      expect(e.takeEvents(), [ShooterEvent.hurt]);
      for (var i = 0; i < 100; i++) {
        e.bullets
          ..clear()
          ..add(FoeBullet(e.x, e.y, 0, 1));
        e.tick(17);
      }
      expect(e.planes, 2);
      run(e, 0.6);
      e.bullets.add(FoeBullet(e.x, e.y, 0, 1));
      e.tick(17);
      expect(e.planes, 1);
    });

    test('가까이 스치면 맞지 않는다(맞는 범위는 그림보다 작다)', () {
      final e = quiet();
      e.bullets.add(FoeBullet(e.x + 14, e.y, 0, 1));
      e.tick(17);
      expect(e.planes, 3);
      e.bullets.add(FoeBullet(e.x + 10, e.y, 0, 1));
      e.tick(17);
      expect(e.planes, 2);
    });

    test('적과 부딪혀도 맞은 것이다', () {
      final e = quiet();
      e.foes.add(foe(FoeKind.gunner, e.x, e.y));
      e.tick(17);
      expect(e.planes, 2);
    });

    test('3대를 다 잃으면 끝나고 그 뒤로는 아무것도 바뀌지 않는다', () {
      final e = quiet()..planes = 1;
      e.bullets.add(FoeBullet(e.x, e.y, 0, 1));
      e.tick(17);
      expect(e.isOver, isTrue);
      expect(e.takeEvents(), [ShooterEvent.over]);
      final before = jsonEncode(e.toJson());
      e
        ..tick(1000)
        ..moveBy(30, 30);
      expect(e.bomb(), isFalse);
      expect(jsonEncode(e.toJson()), before);
    });
  });

  group('적과 점수', () {
    test('작은 적은 한 발에 50점, 쏘는 적은 여섯 발에 200점', () {
      final e = quiet();
      e.foes.add(foe(FoeKind.small, e.x, 200));
      run(e, 1);
      expect([e.foes.length, e.score], [0, 50]);
      final g = quiet();
      g.foes.add(foe(FoeKind.gunner, g.x, 200));
      g.shots.addAll([for (var i = 0; i < 5; i++) Shot(g.x, 205.0 + i)]);
      g.tick(17);
      expect(g.foes.single.hp, 1);
      g.shots.add(Shot(g.x, 205));
      g.tick(17);
      expect([g.foes.length, g.score], [0, 200]);
    });

    test('쏘는 적 2대마다 + 하나, 먹으면 한 줄, 3줄이면 300점', () {
      final e = quiet();
      for (var i = 0; i < 2; i++) {
        expect(e.items, isEmpty);
        e.foes.add(foe(FoeKind.gunner, 60, 200, hp: 1));
        e.shots.add(Shot(60, 205));
        e.tick(17);
      }
      expect(e.items, hasLength(1));
      e
        ..items.single.y = e.y
        ..moveBy(60 - e.x, 0)
        ..tick(17);
      expect([e.power, e.items.length], [2, 0]);
      e.power = 3;
      final score = e.score;
      e.items.add(PowerItem(e.x, e.y));
      e.tick(17);
      expect([e.power, e.score], [3, score + 300]);
    });

    test('판 위쪽 밖의 적은 맞지 않는다', () {
      final e = quiet();
      e.foes.add(foe(FoeKind.gunner, 100, -30)..stopY = 0);
      e.shots.add(Shot(100, -9));
      e.tick(1);
      e.tick(16);
      expect(e.foes.single.hp, FoeKind.gunner.hp);
    });

    test('쏘는 적은 나를 향해 쏘고, 3단계부터는 세 발', () {
      for (final (stage, n) in [(1, 1), (3, 3)]) {
        final e = quiet()..stage = stage;
        e.foes.add(foe(FoeKind.gunner, 60, 120)..fireIn = 0.01);
        e.tick(17);
        expect(e.bullets, hasLength(n));
        final b = e.bullets.first;
        final f = e.foes.single;
        final want = atan2(e.y - (f.y + 18), e.x - f.x);
        expect(atan2(b.vy, b.vx), closeTo(want, 0.05));
      }
    });
  });

  group('폭탄', () {
    test('빨간 총알만 모두 사라지고 하나 준다. 없으면 못 쓴다', () {
      final e = quiet();
      e.foes.add(foe(FoeKind.gunner, 60, 200));
      e.bullets.addAll([FoeBullet(10, 10, 0, 9), FoeBullet(90, 90, 0, 9)]);
      expect(e.bomb(), isTrue);
      expect([e.bullets.length, e.foes.length, e.bombs], [0, 1, 1]);
      expect(e.bomb(), isTrue);
      expect(e.bomb(), isFalse);
      expect(e.bombs, 0);
    });
  });

  group('단계와 대장', () {
    test('45초 뒤 적이 지나가면 대장이 나오고, 그동안 다른 적은 안 나온다', () {
      final e = newEngine();
      while (e.boss == null) {
        e
          ..safe = 1
          ..tick(16);
        expect(e.stageTime, lessThan(waveSeconds + 0.1));
      }
      expect(e.stageTime, greaterThanOrEqualTo(waveSeconds));
      expect(e.takeEvents(), contains(ShooterEvent.bossIn));
      for (var i = 0; i < 1200; i++) {
        e
          ..safe = 1
          ..x = 30
          ..tick(16);
        expect(e.foes, hasLength(1));
      }
    });

    test('대장을 이기면 다음 단계, 폭탄 +1, 총알 사라짐, 1000×단계', () {
      final e = quiet()..stage = 2;
      e.foes.add(foe(FoeKind.boss, 180, 100, hp: 1));
      e.bullets.add(FoeBullet(10, 300, 0, 9));
      e.shots.add(Shot(180, 105));
      e.tick(17);
      expect(
        [e.stage, e.bombs, e.score, e.bullets.length, e.stageTime],
        [3, 3, 2000, 0, 0],
      );
      expect(e.takeEvents(), [ShooterEvent.stageUp]);
    });

    test('같은 걸음에 대장과 내가 함께 맞으면 대장이 먼저', () {
      final e = quiet()..planes = 1;
      e.foes.add(foe(FoeKind.boss, 180, 100, hp: 1));
      e.bullets.add(FoeBullet(e.x, e.y, 0, 9));
      e.shots.add(Shot(180, 105));
      e.tick(17);
      expect([e.isOver, e.stage], [false, 2]);
    });

    test('폭탄은 9개, 점수는 2³¹-1을 넘지 않는다', () {
      final e = quiet()
        ..bombs = maxBombs
        ..score = maxShooterScore - 5;
      e.foes.add(foe(FoeKind.boss, 180, 100, hp: 1));
      e.shots.add(Shot(180, 105));
      e.tick(17);
      expect([e.bombs, e.score], [maxBombs, maxShooterScore]);
    });
  });

  group('시간', () {
    test('잘게 나눠도 한꺼번에 넣어도 같다', () {
      final a = newEngine(), b = newEngine();
      for (var i = 0; i < 300; i++) {
        a.tick(40);
        for (var k = 0; k < 40; k++) {
          b.tick(1);
        }
      }
      expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));
    });

    test('음수·아주 긴 시간은 잘라서 받는다', () {
      final a = newEngine(), b = newEngine();
      a
        ..tick(-500)
        ..tick(1 << 40);
      b.tick(maxShooterTickMs);
      expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));
    });
  });

  group('난이도(봇)', () {
    test('느린 봇도 20판 중 16판 이상 1단계를 깬다', () {
      var ok = 0;
      for (var s = 0; s < 20; s++) {
        final e = newEngine(s);
        final bot = ShooterBot(e, reactMs: 600, slip: 40, seed: s);
        for (var ms = 0; ms < 120000 && !e.isOver && e.stage == 1; ms += 16) {
          bot.tick(16);
        }
        if (e.stage > 1) ok++;
      }
      expect(ok, greaterThanOrEqualTo(16));
    });

    test('가만히 있으면 1분 안에 끝난다', () {
      for (var s = 0; s < 40; s++) {
        final e = newEngine(s);
        run(e, 60);
        expect(e.isOver, isTrue, reason: '$s');
      }
    });

    test('총알을 쏘는 적이 없는 처음 5초에는 작은 적만 나온다', () {
      for (var s = 0; s < 40; s++) {
        final e = newEngine(s);
        for (var ms = 0; ms < 5000; ms += 16) {
          e.tick(16);
          expect(e.bullets, isEmpty);
        }
      }
    });

    test('무작위로 밀고 폭탄을 눌러도 값이 깨지지 않고, 언제든 저장이 되살아난다', () {
      for (var s = 0; s < 30; s++) {
        final e = newEngine(s)..stage = 1 + s;
        final r = Random(s);
        for (var i = 0; i < 4000 && !e.isOver; i++) {
          e
            ..moveBy(r.nextDouble() * 60 - 30, r.nextDouble() * 60 - 30)
            ..tick(r.nextInt(50));
          if (s.isEven) e.safe = 1;
          if (r.nextInt(400) == 0) e.bomb();
          if (i % 50 == 0 && !e.isOver) {
            sane(e);
            final json = jsonDecode(jsonEncode(e.toJson()));
            final back = ShooterEngine.fromJson(json, random: Random(0));
            expect(back, isNotNull, reason: '$s $i');
            expect(
              jsonEncode(back!.toJson()..remove('safe')),
              jsonEncode(e.toJson()..remove('safe')),
            );
            expect(back.safe, greaterThanOrEqualTo(resumeSafe));
          }
        }
      }
    });
  });

  group('손상된 저장은 버린다', () {
    Map<String, Object?> good() {
      final e = quiet();
      e.foes.add(foe(FoeKind.gunner, 60, 200));
      e.bullets.add(FoeBullet(50, 50, 0, 100));
      e.items.add(PowerItem(80, 80));
      return jsonDecode(jsonEncode(e.toJson())) as Map<String, Object?>;
    }

    bool ok(Object? json) =>
        ShooterEngine.fromJson(json, random: Random(1)) != null;

    test('멀쩡한 것은 읽는다', () => expect(ok(good()), isTrue));

    test('값마다 빠짐·틀린 타입·범위 밖', () {
      for (final key in good().keys) {
        for (final bad in [null, 'x', true, -99999, 1e12, double.nan, {}]) {
          expect(ok(good()..[key] = bad), isFalse, reason: '$key=$bad');
        }
        expect(ok(good()..remove(key)), isFalse, reason: key);
      }
      for (final key in (good()['foes']! as List).cast<Map>().single.keys) {
        for (final bad in [null, 'x', double.infinity, <int>[]]) {
          final json = good();
          ((json['foes']! as List).single as Map)[key] = bad;
          expect(ok(json), isFalse, reason: 'foes.$key=$bad');
        }
      }
      for (final bad in [null, 3, 'a', <Object?>[]]) {
        expect(ok(bad), isFalse);
      }
    });

    test('0대, 대장 둘, 멈춘 총알, 너무 긴 목록', () {
      expect(ok(good()..['planes'] = 0), isFalse);
      final two = quiet();
      two.foes
        ..add(foe(FoeKind.boss, 100, 100))
        ..add(foe(FoeKind.boss, 200, 100));
      expect(ok(two.toJson()), isFalse);
      expect(
        ok(
          good()
            ..['bullets'] = [
              [5, 5, 0, 0],
            ],
        ),
        isFalse,
      );
      expect(
        ok(
          good()
            ..['bullets'] = [
              for (var i = 0; i < 201; i++) [5, 5, 0, 50],
            ],
        ),
        isFalse,
      );
    });
  });
}
